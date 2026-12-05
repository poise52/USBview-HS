import SwiftUI

struct InspectorPreferences: DynamicProperty {
    @AppStorage("interfaceLanguage") var language: InterfaceLanguage = .english
    @AppStorage("autoRefresh") var live = true
    @AppStorage("refreshInterval") var interval = 2
    @AppStorage("showMenuBarItem") var showsMenu = true
    @AppStorage("simpleMode") var simpleMode = false
    @AppStorage("hideUnusedPorts") var hideUnusedPorts = false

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
    private var preferences = InspectorPreferences()

    init() {}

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
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .navigationTitle(s("Настройки"))
    }
}
