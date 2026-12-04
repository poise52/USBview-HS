import SwiftUI

struct MenuPanel: View {
    private let deviceRowHeight: CGFloat = 44
    let model: Inspector
    let surface: Inspector.Surface
    @Environment(\.appStrings) private var s
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss
    @State private var target: USBNode?

    init(model: Inspector, surface: Inspector.Surface) {
        self.model = model
        self.surface = surface
    }

    private func closeIfMenuBar() {
        guard surface == .menuBar else { return }
        let panel = NSApp.keyWindow
        dismiss()
        if let panel, panel.isVisible {
            let id = panel.identifier?.rawValue ?? ""
            let cls = NSStringFromClass(type(of: panel))
            if cls.contains("MenuBarExtra") || cls.contains("StatusBar") ||
               (panel is NSPanel && !id.contains("Settings") && !id.hasPrefix("inspector") && !id.hasPrefix("compact")) {
                panel.close()
            }
        }
    }

    private func openInspector(_ id: String) {
        model.selectAndReveal(id)
        closeIfMenuBar()
        NSApp.activate()
        openWindow(id: "inspector")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("USBview HS", systemImage: "cable.connector").font(.headline)
                Spacer()
                Button { Task { await model.refresh() } } label: {
                    Label(s("Обновить"), systemImage: "arrow.clockwise")
                }.labelStyle(.iconOnly).help(s("Обновить"))
                Button {
                    closeIfMenuBar()
                    NSApp.activate()
                    openSettings()
                } label: {
                    Label(s("Настройки"), systemImage: "gearshape")
                }.labelStyle(.iconOnly).help(s("Настройки"))
            }
            Divider()
            if model.reconnectingID == nil, let error = model.error {
                Label(s.error(error), systemImage: "exclamationmark.triangle")
                    .font(.callout).foregroundStyle(.secondary)
            }
            if let snapshot = model.snapshot {
                let devices = snapshot.nodes.filter { $0.kind.isDevice }
                if devices.isEmpty {
                    Text(s("Нет подключённых устройств")).foregroundStyle(.secondary)
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(devices) { node in
                                let blockedReason = node.reconnectBlockedReason(s)
                                HStack(spacing: 8) {
                                    Button { openInspector(node.id) } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: node.kind.symbol).frame(width: 20).accessibilityHidden(true)
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(node.title).lineLimit(1).help(node.title)
                                                Text(node.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                            }
                                            Spacer()
                                        }.contentShape(Rectangle())
                                    }.buttonStyle(.plain)
                                    Button { target = node } label: {
                                        Label(s.format("Переподключить %@", node.title), systemImage: "arrow.triangle.2.circlepath")
                                    }
                                    .labelStyle(.iconOnly)
                                    .help(blockedReason ?? s("Переподключить…"))
                                    .disabled(model.reconnectingID != nil || blockedReason != nil)
                                }.frame(minHeight: deviceRowHeight)
                            }
                        }
                        .padding(.trailing, 16)
                    }
                    .frame(height: CGFloat(min(devices.count, 5)) * deviceRowHeight)
                    .clipped()
                    .padding(.vertical, 4)
                }
            } else if model.error == nil {
                ProgressView(s("Чтение IORegistry…")).controlSize(.small)
            }
            if let pending = target, model.reconnectingID == nil,
               model.snapshot?.nodes.contains(where: { $0.id == pending.id }) == true {
                let disks = pending.storageBSDNames
                VStack(alignment: .leading, spacing: 8) {
                    Text(s.format("Переподключить «%@»?", pending.title))
                        .font(.callout.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(disks.isEmpty
                         ? s("macOS кратко отключит это USB-устройство и попробует подключить его заново.")
                         : s.format("Сначала извлеките тома этого накопителя (%@) в Finder. Сброс прерывает операции с диском.",
                                    disks.joined(separator: ", ")))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Spacer()
                        Button(s("Отмена")) { target = nil }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        Button(s("Переподключить"), role: .destructive) {
                            let node = pending
                            target = nil
                            Task { await model.reconnect(node) }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                        .controlSize(.small)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            }
            if let message = model.reconnectMessage {
                HStack(alignment: .top, spacing: 8) {
                    if model.reconnectingID != nil { ProgressView().controlSize(.small) }
                    Text(message.text(s)).font(.callout).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    if model.reconnectingID == nil {
                        Button { model.reconnectMessage = nil } label: {
                            Label(s("Закрыть сообщение"), systemImage: "xmark")
                        }.buttonStyle(.borderless).labelStyle(.iconOnly)
                    }
                }
            }
            Divider()
            Button(s("Открыть USB-инспектор")) { openInspector("overview") }
        }
        .buttonStyle(.borderless)
        .padding(16)
        .frame(width: 340)
        .navigationTitle(s("Мини-окно USB"))
        .onChange(of: model.reconnectingID) { _, id in
            if id != nil { target = nil }
        }
    }
}

struct ConfirmReconnect: ViewModifier {
    @Binding var target: USBNode?
    let model: Inspector
    @Environment(\.appStrings) private var s

    func body(content: Content) -> some View {
        let presented = Binding(get: { target != nil }, set: { if !$0 { target = nil } })
        content.alert(s.format("Переподключить «%@»?", target?.title ?? ""), isPresented: presented, presenting: target) { node in
            Button(s("Отмена"), role: .cancel) {}
            Button(s("Переподключить"), role: .destructive) {
                Task { await model.reconnect(node) }
            }
        } message: { node in
            let disks = node.storageBSDNames
            if !disks.isEmpty {
                Text(s.format("Сначала извлеките тома этого накопителя (%@) в Finder. Сброс прерывает операции с диском.",
                              disks.joined(separator: ", ")))
            } else {
                Text(s("macOS кратко отключит это USB-устройство и попробует подключить его заново."))
            }
        }
    }
}
