import Darwin
import Foundation
import os

enum NodeKind: String, Codable {
    case controller, port, hub, device

    var isDevice: Bool { self == .hub || self == .device }

    var symbol: String {
        switch self {
        case .controller: "cpu"
        case .port: "cable.connector"
        case .hub: "point.3.connected.trianglepath.dotted"
        case .device: "externaldrive.connected.to.line.below"
        }
    }

    var caption: String {
        switch self {
        case .controller: "Контроллер"
        case .port: "Порт USB"
        case .hub: "USB-хаб"
        case .device: "USB-устройство"
        }
    }
}

struct Field: Codable, Equatable, Sendable {
    let key: String
    let section: String
    let label: String
    let value: String
}

struct DeviceIdentity: Codable, Equatable, Sendable {
    let path: String
    let locationID: Int64?
    let vendorProduct: String?
    let serial: String?

    func matches(_ other: Self) -> Bool {
        guard vendorProduct == other.vendorProduct, serial == other.serial else { return false }
        if !path.isEmpty || !other.path.isEmpty { return path == other.path }
        return locationID != nil && locationID == other.locationID && vendorProduct != nil
    }
}

struct USBNode: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let kind: NodeKind
    let title: String
    let subtitle: String
    let fields: [Field]
    var children: [USBNode]
    var identity: DeviceIdentity? = nil

    var all: [USBNode] { [self] + children.flatMap(\.all) }

    var exclusiveOwner: String? {
        fields.first(where: { $0.key == "driver" })?.value
    }

    func reconnectBlockedReason(_ strings: AppStrings) -> String? {
        if let owner = exclusiveOwner {
            if kind == .hub {
                return strings.format("USB-хабы нельзя переподключить: устройство занято драйвером %@.", owner)
            }
            return strings.format("Устройство занято драйвером %@.", owner)
        }
        if kind == .hub {
            return strings("USB-хабы нельзя переподключить.")
        }
        return nil
    }

    func reconnectWarning(_ strings: AppStrings) -> String {
        let disks = storageBSDNames
        if !disks.isEmpty {
            return strings.format("Сначала извлеките тома этого накопителя (%@) в Finder. Сброс прерывает операции с диском.",
                                  disks.joined(separator: ", "))
        }
        var lines = [strings("macOS кратко отключит это USB-устройство и попробует подключить его заново.")]
        if isKeyboardOrMouse {
            lines.append(strings("Клавиатура или мышь не будет отвечать, пока устройство не вернётся."))
        }
        let interfaces = fields.filter { $0.key == "networkInterface" }.map(\.value)
        if !interfaces.isEmpty {
            lines.append(strings.format("Соединения через сетевой интерфейс %@ прервутся.", interfaces.joined(separator: ", ")))
        }
        return lines.joined(separator: " ")
    }

    private var isKeyboardOrMouse: Bool {
        let hidSections = Set(fields.filter { $0.key == "interfaceClass" && $0.value.hasPrefix("HID") }.map(\.section))
        return fields.contains {
            $0.key == "interfaceProtocol" && ["1", "2"].contains($0.value) && hidSections.contains($0.section)
        }
    }

    var storageBSDNames: [String] {
        var seen = Set<String>()
        var names: [String] = []
        for item in all {
            for field in item.fields where field.key == "bsdName" {
                if seen.insert(field.value).inserted {
                    names.append(field.value)
                }
            }
        }
        return names
    }

    var vendorID: String? {
        let vidPid = fields.first(where: { $0.key == "vidPid" })?.value ?? identity?.vendorProduct
        guard let vidPid, let colon = vidPid.firstIndex(of: ":") else { return nil }
        return String(vidPid[..<colon]).uppercased()
    }

    var isUSB3: Bool {
        usbSpeed == .superSpeed || (bcdUSB.map { $0 >= 0x0300 } ?? false)
    }

    func matches(query: String, strings: AppStrings = .russian) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || [strings.title(self), subtitle, id].contains(where: { $0.localizedCaseInsensitiveContains(trimmed) }) {
            return true
        }
        return fields.contains(where: { ["vendor", "serial", "bsdName", "networkInterface"].contains($0.key)
                && $0.value.localizedCaseInsensitiveContains(trimmed) })
    }

    func filtered(by query: String, strings: AppStrings = .russian) -> USBNode? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if matches(query: trimmed, strings: strings) { return self }
        var copy = self
        copy.children = children.compactMap { $0.filtered(by: trimmed, strings: strings) }
        return copy.children.isEmpty ? nil : copy
    }

    func pruningUnusedPorts() -> USBNode? {
        var copy = self
        copy.children = children.compactMap { $0.pruningUnusedPorts() }
        switch kind {
        case .controller, .port:
            return copy.children.isEmpty ? nil : copy
        case .hub, .device:
            return copy
        }
    }
}

struct HubSummary: Equatable, Sendable {
    let physicalCount: Int
    let pairedIDs: Set<String>
}

struct Snapshot: Codable, Sendable {
    let schema: Int
    let controllers: [USBNode]
    let nodes: [USBNode]

    enum CodingKeys: String, CodingKey { case schema, controllers }

    init(schema: Int, controllers: [USBNode]) {
        self.schema = schema
        self.controllers = controllers
        self.nodes = controllers.flatMap(\.all)
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let schema = try container.decode(Int.self, forKey: .schema)
        let controllers = try container.decode([USBNode].self, forKey: .controllers)
        self.init(schema: schema, controllers: controllers)
    }

    func hubSummary() -> HubSummary {
        let totalHubs = nodes.filter { $0.kind == .hub }.count
        var pairCount = 0
        var pairedIDs = Set<String>()
        for port in nodes where port.kind == .port {
            let grouped = Dictionary(grouping: port.children.filter { $0.kind == .hub && $0.vendorID != nil }) {
                $0.vendorID!
            }
            for hubs in grouped.values {
                let usb2 = hubs.filter { !$0.isUSB3 }
                let usb3 = hubs.filter(\.isUSB3)
                let pairs = min(usb2.count, usb3.count)
                guard pairs > 0 else { continue }
                pairCount += pairs
                pairedIDs.formUnion(usb2.prefix(pairs).map(\.id))
                pairedIDs.formUnion(usb3.prefix(pairs).map(\.id))
            }
        }
        return HubSummary(physicalCount: totalHubs - pairCount, pairedIDs: pairedIDs)
    }
}

struct InspectorError: LocalizedError {
    let message: String
    let detail: String
    init(_ message: String, detail: String = "") { self.message = message; self.detail = detail }
    var errorDescription: String? { message + detail }
}

enum Engine {
    static var executable: URL {
        Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/usbview-hs")
    }

    static func capture() throws -> (Snapshot, Data) {
        try capture(executableURL: executable)
    }

    static func capture(executableURL: URL,
                        arguments: [String] = ["--dump-json"],
                        timeout: TimeInterval = 5) throws -> (Snapshot, Data) {
        let task = Process()
        task.executableURL = executableURL
        task.arguments = arguments
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        task.standardOutput = stdoutPipe
        task.standardError = stderrPipe

        let exited = DispatchSemaphore(value: 0)
        task.terminationHandler = { _ in exited.signal() }
        try task.run()

        let stdoutHandle = stdoutPipe.fileHandleForReading
        let stderrHandle = stderrPipe.fileHandleForReading
        let stdoutBox = OSAllocatedUnfairLock(initialState: Data())
        let stderrBox = OSAllocatedUnfairLock(initialState: Data())
        let readGroup = DispatchGroup()

        func drain(_ handle: FileHandle, into box: OSAllocatedUnfairLock<Data>) {
            readGroup.enter()
            DispatchQueue.global(qos: .utility).async {
                defer { readGroup.leave() }
                let data = (try? handle.readToEnd()) ?? Data()
                box.withLock { $0 = data }
            }
        }
        drain(stdoutHandle, into: stdoutBox)
        drain(stderrHandle, into: stderrBox)

        if exited.wait(timeout: .now() + timeout) == .timedOut {
            task.terminate()
            if exited.wait(timeout: .now() + 0.5) == .timedOut {
                let pid = task.processIdentifier
                if pid > 0 { _ = kill(pid, SIGKILL) }
                _ = exited.wait(timeout: .now() + 0.5)
            }
            _ = readGroup.wait(timeout: .now() + 0.5)
            try? stdoutHandle.close()
            try? stderrHandle.close()
            throw InspectorError("Превышено время ожидания чтения IORegistry.")
        }

        _ = readGroup.wait(timeout: .now() + 2)
        try? stdoutHandle.close()
        try? stderrHandle.close()
        let stdoutData = stdoutBox.withLock { $0 }
        let stderrData = stderrBox.withLock { $0 }

        guard task.terminationStatus == 0 else {
            let errText = String(decoding: stderrData.prefix(4096), as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !errText.isEmpty {
                throw InspectorError(errText)
            }
            let outText = String(decoding: stdoutData.prefix(4096), as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !outText.isEmpty {
                throw InspectorError(outText)
            }
            throw InspectorError("Ошибка чтения IORegistry.", detail: " (exit \(task.terminationStatus))")
        }

        let snapshot = try JSONDecoder().decode(Snapshot.self, from: stdoutData)
        guard snapshot.schema == 2 else { throw InspectorError("Неизвестная версия формата снимка.") }
        return (snapshot, stdoutData)
    }

    static let queue = DispatchQueue(label: "local.usbviewhs.capture", qos: .utility)
    static let deviceQueue = DispatchQueue(label: "local.usbviewhs.device", qos: .userInitiated)

    static func read<T: Sendable>(on queue: DispatchQueue = Engine.queue,
                                  _ work: @escaping @Sendable () throws -> T) async throws -> T {
        try Task.checkCancellation()
        let cancelled = OSAllocatedUnfairLock(initialState: false)
        return try await withTaskCancellationHandler {
            let result: T = try await withCheckedThrowingContinuation { continuation in
                queue.async {
                    if cancelled.withLock({ $0 }) {
                        continuation.resume(throwing: CancellationError())
                        return
                    }
                    continuation.resume(with: Result(catching: work))
                }
            }
            try Task.checkCancellation()
            return result
        } onCancel: {
            cancelled.withLock { $0 = true }
        }
    }
}
