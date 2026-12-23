import Darwin
import SwiftUI

private final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !(UserDefaults.standard.object(forKey: "showMenuBarItem") as? Bool ?? true)
    }
}

struct USBInspectorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = Inspector()
    @AppStorage("interfaceLanguage") private var language: InterfaceLanguage = .english
    @AppStorage("showMenuBarItem") private var showsMenu = true

    var body: some Scene {
        Window("USBview HS", id: "inspector") {
            ContentView(model: model)
                .modifier(ObserveUSB(model: model, surface: .inspector))
                .modifier(InterfaceLocale())
        }
        .defaultSize(width: 1030, height: 720)

        Window(AppStrings.cached(language)("Мини-окно USB"), id: "compact") {
            MenuPanel(model: model, surface: .compact)
                .modifier(ObserveUSB(model: model, surface: .compact))
                .modifier(InterfaceLocale())
        }
        .windowLevel(.floating)
        .windowResizability(.contentSize)
        .defaultPosition(.topLeading)
        .defaultLaunchBehavior(.suppressed)

        Settings { InspectorSettings().modifier(InterfaceLocale()) }

        MenuBarExtra("USBview HS", systemImage: "cable.connector", isInserted: $showsMenu) {
            MenuPanel(model: model, surface: .menuBar)
                .modifier(ObserveUSB(model: model, surface: .menuBar))
                .modifier(InterfaceLocale())
        }
        .menuBarExtraStyle(.window)
    }
}

private func cliUsage(_ strings: AppStrings) -> String {
    """
    USBviewHS [--dump-tree | --dump-json | --details | --descriptors | --storage | --network | --watch | mcp | --mcp | agent status]
    \(strings("Без аргументов открывает окно. --watch отслеживает изменения каждые 2 секунды."))
    \(strings("mcp / --mcp запускает stdio JSON-RPC 2.0 MCP-сервер. agent status показывает статус доступа агентов."))
    """
}

private func replaceProcess(with path: String, arguments: [String]) throws -> Never {
    let argv = ([path] + arguments).map { strdup($0) } + [nil]
    defer { argv.forEach { free($0) } }
    guard !argv.dropLast().contains(where: { $0 == nil }) else { throw InspectorError("Недостаточно памяти.") }
    _ = argv.withUnsafeBufferPointer { execv(path, $0.baseAddress!) }
    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
}

private func symlinkedExecutable() -> String? {
    guard let path = Bundle.main.executablePath,
          (try? FileManager.default.destinationOfSymbolicLink(atPath: path)) != nil,
          let resolved = realpath(path, nil) else { return nil }
    defer { free(resolved) }
    return String(cString: resolved)
}

private func isCLICommand(_ args: [String]) -> Bool {
    guard let first = args.first else { return false }
    return first == "-h"
        || first.hasPrefix("--")
        || first == "mcp"
        || first == "agent"
}

private func runCLI(_ args: [String]) throws -> Int32 {
    let strings = AppStrings.preferred()
    if args == ["--help"] || args == ["-h"] {
        print(cliUsage(strings))
        return 0
    }
    if args == ["mcp"] || args == ["--mcp"] {
        MCPServer().runStdio()
        return 0
    }
    if args == ["agent", "status"] {
        print(MCPServer.statusReport())
        return 0
    }
    if args == ["--descriptors"] {
        let (snapshot, _) = try Engine.capture()
        let devices = snapshot.nodes.filter { $0.kind.isDevice }
        if devices.isEmpty { print(strings("USB-устройства не обнаружены.")) }
        var status: Int32 = 0
        for device in devices {
            guard let id = UInt64(device.id) else { throw InspectorError("Некорректный Entry ID.") }
            print(device.title.unicodeScalars.map { CharacterSet.controlCharacters.contains($0) ? " " : String($0) }.joined())
            do { print(try Descriptors.read(id, speed: device.usbSpeed, bcdUSB: device.bcdUSB, strings: strings)) }
            catch { print(strings.error(error)); status = 1 }
            print()
        }
        return status
    }
    let engineArgs = ["--dump-tree", "--dump-json", "--details", "--storage", "--network", "--watch"]
    guard args.count == 1, engineArgs.contains(args[0]) else {
        FileHandle.standardError.write(Data((cliUsage(strings) + "\n").utf8))
        return 1
    }
    if let catalog = strings.catalogPath { setenv("USBVIEW_STRINGS", catalog, 1) }
    try replaceProcess(with: Engine.executable.path, arguments: args)
}

let arguments = Array(CommandLine.arguments.dropFirst())
let symlinked = symlinkedExecutable()
if symlinked != nil || isCLICommand(arguments) {
    do {
        if let symlinked { try replaceProcess(with: symlinked, arguments: arguments) }
        exit(try runCLI(arguments))
    }
    catch {
        let strings = AppStrings.preferred()
        FileHandle.standardError.write(Data((strings.error(error) + "\n").utf8))
        exit(1)
    }
} else {
    USBInspectorApp.main()
}
