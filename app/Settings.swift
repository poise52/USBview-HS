import AppKit
import SwiftUI

struct InspectorPreferences: DynamicProperty {
    @AppStorage("interfaceLanguage") var language: InterfaceLanguage = .english
    @AppStorage("autoRefresh") var live = true
    @AppStorage("refreshInterval") var interval = 2
    @AppStorage("showMenuBarItem") var showsMenu = true
    @AppStorage("simpleMode") var simpleMode = false
    @AppStorage("hideUnusedPorts") var hideUnusedPorts = false
    @AppStorage("agentAccessEnabled") var agentAccess = false
    @AppStorage("agentAllowReconnect") var agentAllowReconnect = false

    static let intervals = [1, 2, 5, 10]
    var seconds: Int { Self.intervals.contains(interval) ? interval : 2 }
}

extension EnvironmentValues {
    @Entry var appStrings = AppStrings.english
}

struct InterfaceLocale: ViewModifier {
    @AppStorage("interfaceLanguage") private var language: InterfaceLanguage = .english

    init() {}

    func body(content: Content) -> some View {
        content
            .environment(\.locale, Locale(identifier: language.rawValue))
            .environment(\.layoutDirection, language.isRTL ? .rightToLeft : .leftToRight)
            .environment(\.appStrings, AppStrings.cached(language))
    }
}

struct ObserveUSB: ViewModifier {
    let model: Inspector
    let surface: Inspector.Surface
    private var preferences = InspectorPreferences()
    private var interval: Int? { preferences.live ? preferences.seconds : nil }

    init(model: Inspector, surface: Inspector.Surface) {
        self.model = model
        self.surface = surface
    }

    func body(content: Content) -> some View {
        content
            .onAppear { model.observe(surface, every: interval) }
            .onChange(of: interval) { _, seconds in model.observe(surface, every: seconds) }
            .onDisappear { model.stopObserving(surface) }
    }
}

struct InspectorSettings: View {
    @Environment(\.appStrings) private var s
    @State private var copiedID: String?
    @State private var clearCopiedTask: Task<Void, Never>?
    private var preferences = InspectorPreferences()

    init() {}

    private var executablePath: String {
        Bundle.main.executablePath ?? "/Applications/USBviewHS.app/Contents/MacOS/USBviewHS"
    }

    private var shellExecutablePath: String {
        let path = executablePath
        guard path.contains(where: \.isWhitespace) else { return path }
        let escaped = path
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    private var claudeCodeCommand: String {
        "claude mcp add --scope user usbview-hs -- \(shellExecutablePath) mcp"
    }

    private var codexCommand: String {
        "codex mcp add usbview-hs -- \(shellExecutablePath) mcp"
    }

    private var stdioCommand: String {
        "\(shellExecutablePath) mcp"
    }

    private var setupPrompt: String {
        s.format(
            "Настрой USBview HS как локальный stdio MCP-сервер с именем `usbview-hs`, используя команду `%@` с аргументом `mcp`. После настройки проверь подключение, вызвав инструмент `get_usb_topology`.",
            executablePath
        )
    }

    var body: some View {
        Form {
            Section {
                Picker(s("Язык интерфейса"), selection: preferences.$language) {
                    ForEach(InterfaceLanguage.allCases, id: \.self) { lang in
                        Text(verbatim: lang.displayName).tag(lang)
                    }
                }
                Toggle(s("Показывать USB в строке меню"), isOn: preferences.$showsMenu)
            }
            Section(s("Отображение")) {
                Toggle(isOn: preferences.$simpleMode) {
                    Text(s("Простой режим"))
                    Text(s("Одна колонка без дерева топологии"))
                }
                Toggle(isOn: preferences.$hideUnusedPorts) {
                    Text(s("Скрывать неиспользуемые порты"))
                    Text(s("Убирать пустые порты и контроллеры из дерева"))
                }
            }
            Section(s("Обновление снимка")) {
                Toggle(s("Автообновление"), isOn: preferences.$live)
                Picker(s("Интервал"), selection: preferences.$interval) {
                    ForEach(InspectorPreferences.intervals, id: \.self) { seconds in
                        Text(s.format("%d с", seconds)).tag(seconds)
                    }
                }
                .disabled(!preferences.live)
            }
            Section(s("Доступ агентов (MCP)")) {
                Toggle(isOn: preferences.$agentAccess) {
                    Text(s("Разрешить доступ по MCP"))
                    Text(s("Локальные ИИ-агенты (Claude Code, Codex, Cursor, Claude Desktop) смогут инспектировать USB-устройства через MCP. По умолчанию выключено."))
                }
                Toggle(isOn: preferences.$agentAllowReconnect) {
                    Text(s("Разрешить переподключение устройств"))
                    Text(s("Разрешить MCP-клиентам сбрасывать и переподключать USB-устройства"))
                }
                .disabled(!preferences.agentAccess)
                if preferences.agentAccess {
                    commandRow(title: "Claude Code", command: claudeCodeCommand, id: "claude")
                    commandRow(title: "Codex", command: codexCommand, id: "codex")
                    commandRow(title: s("Команда stdio MCP"), command: stdioCommand, id: "stdio")
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s("Промпт для настройки"))
                            Text(s("Скопируйте и вставьте в чат с ИИ-агентом"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        copyButton(value: setupPrompt, id: "prompt")
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(s("Настройки"))
        .onDisappear {
            clearCopiedTask?.cancel()
            clearCopiedTask = nil
        }
    }

    private func commandRow(title: String, command: String, id: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(verbatim: title)
                    .font(.callout)
                Spacer()
                copyButton(value: command, id: id)
            }
            Text(verbatim: command)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .environment(\.layoutDirection, .leftToRight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    }

    private func copyButton(value: String, id: String) -> some View {
        let copied = copiedID == id
        return Button {
            copy(value, id: id)
        } label: {
            Label(copied ? s("Скопировано") : s("Скопировать"), systemImage: copied ? "checkmark" : "doc.on.doc")
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    private func copy(_ value: String, id: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
        copiedID = id
        clearCopiedTask?.cancel()
        clearCopiedTask = Task {
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled, copiedID == id else { return }
            copiedID = nil
        }
    }
}
