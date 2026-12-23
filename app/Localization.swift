import Foundation

enum InterfaceLanguage: String, CaseIterable, Sendable {
    case english = "en"
    case chinese = "zh-Hans"
    case russian = "ru"
    case persian = "fa"

    var displayName: String {
        switch self {
        case .english: "English"
        case .chinese: "简体中文"
        case .russian: "Русский"
        case .persian: "فارسی"
        }
    }

    var isRTL: Bool { self == .persian }
}

struct AppStrings: Sendable {
    let language: InterfaceLanguage
    private let translations: Bundle?

    init(_ language: InterfaceLanguage, bundle: Bundle = .main) {
        self.language = language
        translations = bundle.url(forResource: language.rawValue, withExtension: "lproj").flatMap(Bundle.init(url:))
    }

    static let english = AppStrings(.english)
    static let chinese = AppStrings(.chinese)
    static let russian = AppStrings(.russian)
    static let persian = AppStrings(.persian)

    static func cached(_ language: InterfaceLanguage) -> AppStrings {
        switch language {
        case .english: english
        case .chinese: chinese
        case .russian: russian
        case .persian: persian
        }
    }

    static func preferred(bundle: Bundle = .main) -> AppStrings {
        let language = UserDefaults.standard.string(forKey: "interfaceLanguage")
            .flatMap(InterfaceLanguage.init(rawValue:)) ?? .english
        return bundle == .main ? cached(language) : AppStrings(language, bundle: bundle)
    }

    var catalogPath: String? {
        translations?.path(forResource: "Localizable", ofType: "strings")
    }

    func callAsFunction(_ key: String) -> String {
        translations?.localizedString(forKey: key, value: key, table: nil) ?? key
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: self(key), arguments: arguments)
    }

    func title(_ node: USBNode) -> String {
        guard node.kind == .port else { return node.title }
        if node.title.hasPrefix("Порт ") { return format("Порт %@", String(node.title.dropFirst(5))) }
        return self(node.title)
    }

    func section(_ name: String) -> String {
        for (prefix, formatKey) in [("Интерфейс ", "Интерфейс %@"), ("Накопитель · ", "Накопитель · %@"),
                                    ("Сеть · ", "Сеть · %@")] where name.hasPrefix(prefix) {
            return format(formatKey, String(name.dropFirst(prefix.count)))
        }
        return self(name)
    }

    func value(_ field: Field) -> String {
        switch field.key {
        case "connectionActive", "writable", "linkStatus", "linkErrors",
             "transportsActive", "transportsProvisioned", "transportsSupported":
            return self(field.value)
        case "deviceClass", "interfaceClass":
            if field.value.hasPrefix("По интерфейсам · ") {
                return format("По интерфейсам · %@", String(field.value.dropFirst("По интерфейсам · ".count)))
            }
        default: break
        }
        return field.value
    }

    func localized(_ field: Field) -> Field {
        Field(key: field.key, section: section(field.section), label: self(field.label), value: value(field))
    }

    func localized(_ node: USBNode) -> USBNode {
        USBNode(id: node.id, kind: node.kind, title: title(node), subtitle: node.subtitle,
                fields: node.fields.map(localized), children: node.children.map(localized), identity: node.identity)
    }

    func error(_ error: any Error) -> String {
        if let error = error as? InspectorError { return self(error.message) + error.detail }
        return error.localizedDescription
    }
}

enum ReconnectNotice {
    case unavailable(String), resetting(String), returned(String), unconfirmed(String), failed(String, any Error)

    func text(_ strings: AppStrings) -> String {
        switch self {
        case .unavailable(let name): strings.format("«%@» уже недоступно для переподключения.", name)
        case .resetting(let name): strings.format("Переподключение «%@»…", name)
        case .returned(let name): strings.format("«%@» снова подключено.", name)
        case .unconfirmed(let name): strings.format("macOS приняла запрос. Повторное появление «%@» подтвердить не удалось.", name)
        case .failed(let name, let error): strings.format("Не удалось переподключить «%@». %@", name, strings.error(error))
        }
    }
}
