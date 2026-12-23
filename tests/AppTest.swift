import Foundation
import os

@main
struct AppTest {
    static func check(_ condition: Bool, _ description: String) throws {
        if !condition { throw InspectorError(description) }
    }

    @MainActor static func main() async throws {
        let valid: [UInt8] = [9, 2, 25, 0, 1, 1, 0, 128, 50, 9, 4, 0, 0, 1, 3, 1, 2, 0, 7, 5, 129, 3, 64, 0, 10]
        let executable = URL(fileURLWithPath: CommandLine.arguments[1])
        let appURL = executable.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        if CommandLine.arguments.dropFirst(2).first == "--reconnect" {
            try await reconnectLive(CommandLine.arguments.last ?? "", engine: appURL.appendingPathComponent("Contents/Helpers/usbview-hs"))
            return
        }
        guard let bundle = Bundle(url: appURL) else { throw InspectorError("Missing app bundle") }
        let english = AppStrings(.english, bundle: bundle)
        let chinese = AppStrings(.chinese, bundle: bundle)
        let russian = AppStrings(.russian, bundle: bundle)
        let persian = AppStrings(.persian, bundle: bundle)
        try check(InterfaceLanguage.persian.isRTL, "Persian must be RTL")
        try check(!InterfaceLanguage.english.isRTL && !InterfaceLanguage.chinese.isRTL && !InterfaceLanguage.russian.isRTL,
                  "Non-Persian languages must be LTR")
        for key in ["Обзор", "Настройки", "Переподключить", "Отображение", "Простой режим", "Скрывать неиспользуемые порты"] {
            let en = english(key), zh = chinese(key), ru = russian(key), fa = persian(key)
            try check(!en.isEmpty && !zh.isEmpty && !ru.isEmpty && !fa.isEmpty, "Empty localization for \(key)")
            try check(en != ru && zh != ru && fa != ru && en != zh && en != fa && zh != fa,
                      "Expected distinct translations for \(key): en=\(en) zh=\(zh) ru=\(ru) fa=\(fa)")
        }
        let savedLanguage = UserDefaults.standard.object(forKey: "interfaceLanguage")
        let savedSimpleMode = UserDefaults.standard.object(forKey: "simpleMode")
        let savedHideUnusedPorts = UserDefaults.standard.object(forKey: "hideUnusedPorts")
        UserDefaults.standard.removeObject(forKey: "interfaceLanguage")
        UserDefaults.standard.removeObject(forKey: "simpleMode")
        UserDefaults.standard.removeObject(forKey: "hideUnusedPorts")
        defer {
            if let savedLanguage {
                UserDefaults.standard.set(savedLanguage, forKey: "interfaceLanguage")
            } else {
                UserDefaults.standard.removeObject(forKey: "interfaceLanguage")
            }
            if let savedSimpleMode {
                UserDefaults.standard.set(savedSimpleMode, forKey: "simpleMode")
            } else {
                UserDefaults.standard.removeObject(forKey: "simpleMode")
            }
            if let savedHideUnusedPorts {
                UserDefaults.standard.set(savedHideUnusedPorts, forKey: "hideUnusedPorts")
            } else {
                UserDefaults.standard.removeObject(forKey: "hideUnusedPorts")
            }
        }
        try check(AppStrings.preferred(bundle: bundle).language == .english, "Default preferred language must be English")
        try check((UserDefaults.standard.object(forKey: "simpleMode") as? Bool ?? false) == false,
                  "simpleMode must default to false")
        try check((UserDefaults.standard.object(forKey: "hideUnusedPorts") as? Bool ?? false) == false,
                  "hideUnusedPorts must default to false")

        try check(Descriptors.parseBcdUSB("2.1") == 0x0210, "parseBcdUSB 2.1 failed")
        try check(Descriptors.parseBcdUSB("3.2") == 0x0320, "parseBcdUSB 3.2 failed")
        try check(Descriptors.parseBcdUSB("2.10") == 0x0210, "parseBcdUSB 2.10 failed")
        try check(Descriptors.parseBcdUSB("100.00") == nil, "parseBcdUSB 100.00 must be nil")
        try check(USBSpeed.parse("1.5 Mb/s") == .low, "USBSpeed.parse 1.5 Mb/s failed")
        try check(USBSpeed.parse("12 Mb/s") == .full, "USBSpeed.parse 12 Mb/s failed")
        try check(USBSpeed.parse("480 Mb/s") == .high, "USBSpeed.parse 480 Mb/s failed")
        try check(USBSpeed.parse("5 Gb/s") == .superSpeed, "USBSpeed.parse 5 Gb/s failed")
        try check(USBSpeed.parse("0 Mb/s") == nil && USBSpeed.parse("-1 Mb/s") == nil &&
                  USBSpeed.parse("0 Gb/s") == nil && USBSpeed.parse("bad Gb/s") == nil,
                  "USBSpeed.parse accepted invalid or zero speed")

        let translated = try Descriptors.decode(valid, strings: english)
        try check(translated.contains("EP 0x81 · Interrupt · packet 64 B"), "English descriptor resource missing")
        try check(english.section("Интерфейс 2") == "Interface 2", "Interface number lost in translation")
        let vendor = Field(key: "vendor", section: "Устройство", label: "Custom Label", value: "Контроллер")
        try check(english.value(vendor) == vendor.value, "Translation changed hardware data")
        let writable = Field(key: "writable", section: "Media", label: "Custom Writable", value: "Да")
        try check(english.value(writable) == "Yes", "Key-based localization failed")
        let report = try Descriptors.decode(valid)
        try check(report.contains("EP 0x81 · Interrupt · пакет 64 B") && report.contains("bMaxPower 100 mA"), "Invalid endpoint or power")

        let fullInt = try Descriptors.decode([9, 2, 25, 0, 1, 1, 0, 128, 50, 9, 4, 0, 0, 1, 3, 1, 2, 0, 7, 5, 129, 3, 64, 0, 1],
                                             speed: .full, bcdUSB: 0x0200)
        try check(fullInt.contains("EP 0x81 · Interrupt · пакет 64 B · bInterval 1 (1 ms · 1000 Hz)"), "Full speed bInterval 1 mismatch: \(fullInt)")

        let highInt1 = try Descriptors.decode([9, 2, 25, 0, 1, 1, 0, 128, 50, 9, 4, 0, 0, 1, 3, 1, 2, 0, 7, 5, 129, 3, 64, 0, 1],
                                              speed: .high, bcdUSB: 0x0200)
        try check(highInt1.contains("EP 0x81 · Interrupt · пакет 64 B · bInterval 1 (125 µs · 8000 Hz)"), "High speed bInterval 1 mismatch: \(highInt1)")

        let highInt12 = try Descriptors.decode([9, 2, 25, 0, 1, 1, 0, 128, 50, 9, 4, 0, 0, 1, 3, 1, 2, 0, 7, 5, 129, 3, 1, 0, 12],
                                               speed: .high, bcdUSB: 0x0210)
        try check(highInt12.contains("bInterval 12 (256 ms · "), "High speed bInterval 12 mismatch: \(highInt12)")

        let fullIso = try Descriptors.decode([9, 2, 25, 0, 1, 1, 0, 128, 50, 9, 4, 0, 0, 1, 1, 2, 0, 0, 7, 5, 129, 1, 200, 0, 2],
                                             speed: .full, bcdUSB: 0x0110)
        try check(fullIso.contains("Isochronous · пакет 200 B · bInterval 2 (2 ms · 500 Hz)"), "Full speed iso mismatch: \(fullIso)")

        let highBwBulk = try Descriptors.decode([9, 2, 25, 0, 1, 1, 0, 128, 23, 9, 4, 0, 0, 1, 255, 0, 0, 0, 7, 5, 129, 5, 0, 20, 1],
                                                speed: .high, bcdUSB: 0x0200)
        try check(highBwBulk.contains("Isochronous · пакет 3×1024 B · bInterval 1 (125 µs · 8000 Hz)"), "High-bandwidth packet mismatch: \(highBwBulk)")

        let bulkNoRate = try Descriptors.decode([9, 2, 25, 0, 1, 1, 0, 128, 23, 9, 4, 0, 0, 1, 255, 0, 0, 0, 7, 5, 129, 2, 0, 4, 0],
                                                speed: .superSpeed, bcdUSB: 0x0320)
        try check(bulkNoRate.contains("bMaxPower 184 mA") && bulkNoRate.contains("Bulk · пакет 1024 B · bInterval 0\n".dropLast()),
                  "SuperSpeed power or Bulk mismatch: \(bulkNoRate)")
        try check(!bulkNoRate.contains("Hz"), "Bulk endpoint must not show Hz")

        let partialConfigs = Descriptors.decodeAll([[9, 2, 11, 0, 1, 1, 0, 128, 50, 9, 4], valid], speed: .high, bcdUSB: 0x0200)
        try check(partialConfigs.contains("Индекс 0 · ") && partialConfigs.contains("Конфигурация 1 · интерфейсов 1"),
                  "Partial config decode failed: \(partialConfigs)")
        for bytes in [Array(valid.dropLast()), [9, 2, 11, 0, 1, 1, 0, 128, 50, 0, 4],
                      [9, 2, 11, 0, 1, 1, 0, 128, 50, 9, 4], [9, 2, 10, 0, 1, 1, 0, 128, 50, 1]] {
            try check((try? Descriptors.decode(bytes)) == nil, "Accepted invalid descriptor")
        }

        func device(_ id: String, fields: [Field] = []) -> USBNode {
            USBNode(id: id, kind: .device, title: "Test", subtitle: "1234:ABCD", fields: fields, children: [])
        }
        func snapshot(_ child: USBNode) -> Snapshot {
            Snapshot(schema: 2, controllers: [USBNode(id: "1", kind: .controller, title: "xHCI",
                subtitle: "", fields: [], children: [child])])
        }
        let first = snapshot(device("10", fields: [Field(key: "vendor", section: "S", label: "Custom", value: "Acme")]))
        try check(first.controllers[0].filtered(by: "   ") == first.controllers[0], "Whitespace-only search must return node unchanged")
        try check(first.controllers[0].filtered(by: "abcd")?.children.count == 1, "Search lost ancestry")
        try check(first.controllers[0].filtered(by: "acme")?.children.count == 1, "Key-based search failed")
        try check(first.controllers[0].filtered(by: "absent") == nil, "Search retained unrelated nodes")
        try check(first.controllers[0].children[0].matches(query: "  ") == true, "matches must accept whitespace query")
        try check(first.controllers[0].children[0].matches(query: "acme") == true, "matches failed for field value")
        try check(first.controllers[0].children[0].matches(query: "absent") == false, "matches accepted unrelated query")
        try check(first.nodes.map(\.id) == ["1", "10"], "Cached Snapshot.nodes mismatch")

        let idEmptyPath = DeviceIdentity(path: "", locationID: 4, vendorProduct: "1234:ABCD", serial: "S1")
        let idWithPath = DeviceIdentity(path: "/bus/port4/dev", locationID: 4, vendorProduct: "1234:ABCD", serial: "S1")
        try check(!idEmptyPath.matches(idWithPath) && !idWithPath.matches(idEmptyPath),
                  "DeviceIdentity.matches must be symmetric when one path is empty")

        let deepChild = device("d1")
        let deepHub = USBNode(id: "h1", kind: .hub, title: "Hub", subtitle: "", fields: [], children: [deepChild])
        let deepPort = USBNode(id: "p1", kind: .port, title: "Порт 1", subtitle: "", fields: [], children: [deepHub])
        let deepCtrl = USBNode(id: "c1", kind: .controller, title: "xHCI", subtitle: "", fields: [], children: [deepPort])
        let revealModel = Inspector()
        revealModel.apply(Snapshot(schema: 2, controllers: [deepCtrl]), at: Date())
        revealModel.expanded.removeAll()
        revealModel.selectAndReveal("d1")
        try check(revealModel.selection == "d1" && revealModel.expanded.isSuperset(of: ["c1", "p1", "h1"]),
                  "selectAndReveal did not expand collapsed ancestor branches")
        let model = Inspector()
        model.apply(first, at: Date())
        try check(model.events.isEmpty, "Initial snapshot reported attached devices")
        model.selection = "10"
        model.expanded.remove("1")
        model.apply(first, at: Date())
        try check(model.events.isEmpty && !model.expanded.contains("1"), "Refresh reset expansion or emitted events")
        model.apply(snapshot(device("11")), at: Date())
        try check(model.selection == "overview" && model.events.count == 2, "Replug handling failed")
        try check(model.events[0].attached && !model.events[1].attached, "Wrong event directions")

        var keyboard = device("20")
        keyboard.identity = DeviceIdentity(path: "/bus/hub/port4/keyboard", locationID: 4,
                                           vendorProduct: "1234:ABCD", serial: nil)
        let target = keyboard
        var replugged = device("30")
        replugged.identity = target.identity
        var other = device("31")
        other.identity = DeviceIdentity(path: "/bus/hub/port3/keyboard", locationID: 3,
                                        vendorProduct: "1234:ABCD", serial: nil)
        let baseline = snapshot(target)
        let returned = snapshot(replugged)
        let wrongPort = snapshot(other)
        let resetSelected: @Sendable (UInt64) throws -> Void = { id in
            try check(id == 20, "Reset must target the selected keyboard")
        }
        let recover = Inspector()
        recover.apply(baseline, at: Date())
        recover.selection = target.id
        await recover.reconnect(target, reset: resetSelected, capture: { (wrongPort, Data()) }, timeout: .zero)
        try check(recover.reconnectMessage?.text(.russian).contains("подтвердить не удалось") == true, "Wrong port confirmed")
        recover.apply(baseline, at: Date())
        recover.selection = target.id
        await recover.reconnect(target, reset: resetSelected, capture: { (baseline, Data()) }, timeout: .zero)
        try check(recover.reconnectMessage?.text(.russian).contains("подтвердить не удалось") == true, "Original ID confirmed")
        await recover.reconnect(target, reset: resetSelected, capture: { (returned, Data()) }, timeout: .zero)
        try check(recover.selection == replugged.id && recover.reconnectMessage?.text(.russian).contains("снова подключено") == true,
                  "Reconnected device selection or status lost")
        await recover.reconnect(target, reset: { _ in fatalError("Stale selection issued reset") })
        try check(recover.reconnectMessage?.text(.russian).contains("недоступно") == true, "Stale device reported success")
        await recover.reconnect(replugged, reset: { _ in throw InspectorError("driver busy") },
                                capture: { fatalError("Refused reset started polling") })
        try check(recover.reconnectingID == nil && recover.reconnectMessage?.text(.russian).contains("driver busy") == true,
                  "Driver refusal lost or retry disabled")

        let hubNode = USBNode(id: "40", kind: .hub, title: "USB2.1 Hub", subtitle: "",
                              fields: [Field(key: "driver", section: "Устройство", label: "Драйвер", value: "AppleUSB20Hub")],
                              children: [])
        let hubWithoutDriver = USBNode(id: "41", kind: .hub, title: "Hub", subtitle: "", fields: [], children: [])
        let ownedDevice = USBNode(id: "42", kind: .device, title: "Owned", subtitle: "",
                                  fields: [Field(key: "driver", section: "Устройство", label: "Драйвер", value: "CustomDriver")],
                                  children: [])
        let normalWithInterfaceDriver = USBNode(id: "43", kind: .device, title: "Mouse", subtitle: "",
                                                fields: [Field(key: "interfaceDriver", section: "Интерфейс 0", label: "Драйвер", value: "AppleUserUSBHostHIDDevice")],
                                                children: [])
        try check(hubNode.reconnectBlockedReason(.russian)?.contains("AppleUSB20Hub") == true, "Hub driver reason missing")
        try check(hubNode.reconnectBlockedReason(english)?.contains("AppleUSB20Hub") == true, "English hub driver reason missing")
        try check(hubWithoutDriver.reconnectBlockedReason(.russian) != nil, "Hub without driver must be blocked")
        try check(ownedDevice.reconnectBlockedReason(.russian)?.contains("CustomDriver") == true, "Owned device reason missing")
        try check(normalWithInterfaceDriver.reconnectBlockedReason(.russian) == nil, "Interface driver must not block device reconnect")

        let diskChild = USBNode(id: "51", kind: .device, title: "Part", subtitle: "",
                                fields: [Field(key: "bsdName", section: "Накопитель · disk4s1", label: "BSD-имя", value: "disk4s1")],
                                children: [])
        let diskNode = USBNode(id: "50", kind: .device, title: "SSD", subtitle: "",
                               fields: [Field(key: "bsdName", section: "Накопитель · disk4", label: "BSD-имя", value: "disk4"),
                                        Field(key: "bsdName", section: "Накопитель · disk4", label: "BSD-имя", value: "disk4")],
                               children: [diskChild])
        try check(diskNode.storageBSDNames == ["disk4", "disk4s1"], "Storage BSD names mismatch: \(diskNode.storageBSDNames)")

        try check(diskNode.reconnectWarning(english).contains("disk4, disk4s1"), "Storage warning must list volumes")
        let receiver = device("52", fields: [
            Field(key: "interfaceClass", section: "Интерфейс 0", label: "Класс", value: "HID · 0x03"),
            Field(key: "interfaceProtocol", section: "Интерфейс 0", label: "Протокол", value: "2"),
        ])
        let headset = device("53", fields: [
            Field(key: "interfaceClass", section: "Интерфейс 0", label: "Класс", value: "HID · 0x03"),
            Field(key: "interfaceProtocol", section: "Интерфейс 0", label: "Протокол", value: "0"),
            Field(key: "interfaceClass", section: "Интерфейс 1", label: "Класс", value: "Audio · 0x01"),
            Field(key: "interfaceProtocol", section: "Интерфейс 1", label: "Протокол", value: "1"),
        ])
        let adapter = device("54", fields: [Field(key: "networkInterface", section: "Сеть · en7", label: "Интерфейс", value: "en7")])
        try check(receiver.reconnectWarning(english).contains("keyboard or mouse"), "Input device warning missing")
        try check(!headset.reconnectWarning(english).contains("keyboard or mouse"), "Audio device reported as input device")
        try check(adapter.reconnectWarning(english).contains("en7"), "Network warning missing")

        recover.apply(baseline, at: Date())
        recover.selection = target.id
        await recover.reconnect(target, reset: resetSelected,
                                capture: { throw InspectorError("transient registry failure") },
                                timeout: .zero)
        try check(recover.error == nil, "Capture failure during reconnect must not set model.error")

        let hubBlockedModel = Inspector()
        hubBlockedModel.apply(snapshot(hubNode), at: Date())
        await hubBlockedModel.reconnect(hubNode, reset: { _ in fatalError("Hub reset must not run") })
        try check(hubBlockedModel.reconnectMessage?.text(.russian).contains("недоступно") == true, "Hub reconnect should be refused")

        let (stream, continuation) = AsyncStream<Int>.makeStream()
        let callCount = OSAllocatedUnfairLock(initialState: 0)
        let pollSnapshot = snapshot(device("60"))
        let pollModel = Inspector()
        let mockCapture: @Sendable () throws -> (Snapshot, Data) = {
            let count = callCount.withLock { state -> Int in
                state += 1
                return state
            }
            continuation.yield(count)
            return (pollSnapshot, Data())
        }
        var iterator = stream.makeAsyncIterator()
        pollModel.observe(.inspector, every: 60, using: mockCapture)
        let firstCall = await iterator.next()
        try check(firstCall == 1, "Initial observe did not trigger capture")
        pollModel.observe(.inspector, every: nil, using: mockCapture)
        try await Task.sleep(for: .milliseconds(50))
        try check(callCount.withLock { $0 } == 1, "Disabling auto-refresh triggered a spurious extra capture")
        pollModel.observe(.menuBar, every: 60, using: mockCapture)
        let secondCall = await iterator.next()
        try check(secondCall == 2, "New surface during active polling did not trigger immediate refresh")
        pollModel.stopObserving(.inspector)
        pollModel.stopObserving(.menuBar)
        continuation.finish()

        let (pauseStream, pauseContinuation) = AsyncStream<Void>.makeStream()
        var pauseIter = pauseStream.makeAsyncIterator()
        let pauseSnap0 = snapshot(device("70"))
        let pauseModel = Inspector()
        let pauseMock: @Sendable () throws -> (Snapshot, Data) = {
            pauseContinuation.yield(())
            return (pauseSnap0, Data())
        }
        pauseModel.observe(.inspector, every: nil, using: pauseMock)
        _ = await pauseIter.next()
        await Task.yield()
        pauseModel.observe(.compact, every: nil, using: pauseMock)
        _ = await pauseIter.next()
        await Task.yield()
        pauseModel.stopObserving(.compact)
        pauseModel.apply(snapshot(device("71")), at: Date())
        try check(pauseModel.events.count == 2, "Closing one of two surfaces should keep recording events")
        pauseModel.stopObserving(.inspector)
        pauseModel.apply(snapshot(device("72")), at: Date())
        try check(pauseModel.events.count == 2 && pauseModel.snapshot?.nodes.contains(where: { $0.id == "72" }) == true,
                  "First snapshot after full pause must not record events")
        pauseModel.apply(snapshot(device("73")), at: Date())
        try check(pauseModel.events.count == 4, "Subsequent snapshot after pause should resume recording events")
        pauseContinuation.finish()

        let cancelModel = Inspector()
        cancelModel.apply(snapshot(device("74")), at: Date())
        let cancelSnap75 = snapshot(device("75"))
        let cancelSnap76 = snapshot(device("76"))
        let (enteredStream, enteredCont) = AsyncStream<Void>.makeStream()
        var enteredIter = enteredStream.makeAsyncIterator()
        let gate = DispatchSemaphore(value: 0)
        let slowCapture: @Sendable () throws -> (Snapshot, Data) = {
            enteredCont.yield(())
            gate.wait()
            return (cancelSnap75, Data())
        }
        cancelModel.observe(.inspector, every: nil, using: slowCapture)
        _ = await enteredIter.next()
        cancelModel.stopObserving(.inspector)
        gate.signal()
        enteredCont.finish()
        _ = await cancelModel.refresh(using: { (cancelSnap76, Data()) })
        try check(cancelModel.events.isEmpty && cancelModel.snapshot?.nodes.contains(where: { $0.id == "76" }) == true,
                  "Cancelled in-flight refresh emitted events or failed to preserve wasPaused")

        let hub2 = USBNode(id: "81", kind: .hub, title: "USB2.1 Hub", subtitle: "05E3:0610 · 480 Mb/s",
                           fields: [Field(key: "vidPid", section: "Устройство", label: "VID:PID", value: "05E3:0610"),
                                    Field(key: "usbSpeed", section: "Устройство", label: "Скорость USB", value: "480 Mb/s"),
                                    Field(key: "usbVersion", section: "Устройство", label: "Версия USB", value: "2.10")],
                           children: [])
        let hub3 = USBNode(id: "82", kind: .hub, title: "USB3.1 Hub", subtitle: "05E3:0626 · 5 Gb/s",
                           fields: [Field(key: "vidPid", section: "Устройство", label: "VID:PID", value: "05E3:0626"),
                                    Field(key: "usbSpeed", section: "Устройство", label: "Скорость USB", value: "5 Gb/s"),
                                    Field(key: "usbVersion", section: "Устройство", label: "Версия USB", value: "3.20")],
                           children: [])
        let standaloneHub = USBNode(id: "83", kind: .hub, title: "USB2.0 Hub", subtitle: "1A40:0101 · 480 Mb/s",
                                    fields: [Field(key: "vidPid", section: "Устройство", label: "VID:PID", value: "1A40:0101"),
                                             Field(key: "usbSpeed", section: "Устройство", label: "Скорость USB", value: "480 Mb/s"),
                                             Field(key: "usbVersion", section: "Устройство", label: "Версия USB", value: "2.00")],
                                    children: [])
        let portPaired = USBNode(id: "80", kind: .port, title: "Порт 3", subtitle: "USB 2.0 + USB 3.x",
                                 fields: [], children: [hub2, hub3])
        let portOther = USBNode(id: "84", kind: .port, title: "Порт 4", subtitle: "USB 2.0",
                                fields: [], children: [standaloneHub])
        let hubSnapshot = Snapshot(schema: 2, controllers: [
            USBNode(id: "85", kind: .controller, title: "xHCI", subtitle: "", fields: [], children: [portPaired, portOther])
        ])
        let summary = hubSnapshot.hubSummary()
        try check(summary.physicalCount == 2 && summary.pairedIDs == Set(["81", "82"]),
                  "USB3 hub pairing summary mismatch: \(summary)")

        let emptyPort = USBNode(id: "p-empty", kind: .port, title: "Порт 1", subtitle: "", fields: [], children: [])
        let emptyController = USBNode(id: "c-empty", kind: .controller, title: "AppleT8132USBXHCI",
                                      subtitle: "", fields: [], children: [emptyPort])
        try check(emptyController.pruningUnusedPorts() == nil, "Empty controller must be pruned")

        let hubChildDevice = device("d-hub")
        let occupiedHubPort = USBNode(id: "hp-used", kind: .port, title: "Порт 2", subtitle: "", fields: [], children: [hubChildDevice])
        let emptyHubPort = USBNode(id: "hp-empty", kind: .port, title: "Порт 1", subtitle: "", fields: [], children: [])
        let usb2HubWithDevices = USBNode(id: "h-usb2", kind: .hub, title: "USB2.1 Hub", subtitle: "",
                                         fields: [], children: [emptyHubPort, occupiedHubPort])
        let emptyUsb3HubPort = USBNode(id: "h3p-empty", kind: .port, title: "Порт 1", subtitle: "", fields: [], children: [])
        let emptyUsb3Hub = USBNode(id: "h-usb3", kind: .hub, title: "USB3.1 Hub", subtitle: "",
                                   fields: [], children: [emptyUsb3HubPort])
        let rootPortUsed = USBNode(id: "rp-used", kind: .port, title: "Порт 3", subtitle: "",
                                   fields: [], children: [usb2HubWithDevices, emptyUsb3Hub])
        let usedController = USBNode(id: "c-used", kind: .controller, title: "AppleT8132USBXHCI",
                                     subtitle: "", fields: [], children: [emptyPort, rootPortUsed])
        let prunedTree = usedController.pruningUnusedPorts()
        try check(prunedTree?.children.map(\.id) == ["rp-used"], "Unused root port was not pruned")
        let prunedHubs = prunedTree?.children.first?.children ?? []
        try check(prunedHubs.map(\.id) == ["h-usb2", "h-usb3"], "Connected hubs must remain after pruning")
        try check(prunedHubs[0].children.map(\.id) == ["hp-used"], "Empty hub port was not pruned")
        try check(prunedHubs[1].children.isEmpty, "Empty standalone hub port must be pruned while keeping hub")
        let searchedAfterPrune = prunedTree?.filtered(by: "USB3.1")
        try check(searchedAfterPrune?.children.first?.children.map(\.id) == ["h-usb3"] &&
                  searchedAfterPrune?.children.first?.children.first?.children.isEmpty == true,
                  "Filtering after pruning must not resurrect empty ports")

        do {
            try USBReconnect.reset(entryID: 0)
            throw InspectorError("Missing service accepted")
        } catch let error as InspectorError {
            try check(error.message.contains("отключилось"), "Unexpected missing-service result")
        }

        do {
            try USBReconnect.bounded(by: 0.1) { Thread.sleep(forTimeInterval: 1) }
            throw InspectorError("Reset timeout did not fire")
        } catch let error as InspectorError {
            try check(error.message.contains("вовремя"), "Unexpected reset timeout error: \(error.message)")
        }
        do {
            try USBReconnect.bounded(by: 5) { throw InspectorError("driver busy") }
            throw InspectorError("Reset failure lost")
        } catch let error as InspectorError {
            try check(error.message == "driver busy", "Unexpected reset failure: \(error.message)")
        }

        var root = statfs()
        try check(statfs("/", &root) == 0, "statfs failed")
        let rootDisk = withUnsafeBytes(of: root.f_mntfromname) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            .replacingOccurrences(of: "/dev/", with: "")
        try check(try USBReconnect.mountedVolumes(among: [rootDisk, "disk9999"]) == [rootDisk], "Mounted volume check failed for \(rootDisk)")

        let sh = URL(fileURLWithPath: "/bin/sh")
        let okWithStderr = try Engine.capture(
            executableURL: sh,
            arguments: ["-c", "echo 'warn on stderr' >&2; printf '{\"schema\":2,\"controllers\":[]}'"]
        )
        try check(okWithStderr.0.schema == 2 && okWithStderr.0.nodes.isEmpty, "Stderr broke successful capture")

        do {
            _ = try Engine.capture(executableURL: sh, arguments: ["-c", "printf '{\"schema\":1,\"controllers\":[]}'"])
            throw InspectorError("Unknown schema accepted")
        } catch let error as InspectorError {
            try check(error.message.contains("Неизвестная версия формата снимка"), "Unexpected schema error: \(error.message)")
        }

        do {
            _ = try Engine.capture(executableURL: sh, arguments: ["-c", "echo 'boom stderr' >&2; exit 2"])
            throw InspectorError("Non-zero exit accepted")
        } catch let error as InspectorError {
            try check(error.message.contains("boom stderr"), "Stderr missing on non-zero exit")
        }

        do {
            _ = try Engine.capture(executableURL: URL(fileURLWithPath: "/bin/sleep"), arguments: ["10"], timeout: 0.25)
            throw InspectorError("Timeout did not fire")
        } catch let error as InspectorError {
            try check(error.message.contains("время ожидания"), "Unexpected timeout error: \(error.message)")
        }

        let task = Process()
        task.executableURL = executable
        task.arguments = ["--dump-json"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try task.run()
        let bytes = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        try check(task.terminationStatus == 0, "Packaged engine failed")
        let real = try JSONDecoder().decode(Snapshot.self, from: bytes)
        try check(real.schema == 2 && Set(real.nodes.map(\.id)).count == real.nodes.count, "Invalid live snapshot")

        let link = FileManager.default.temporaryDirectory.appendingPathComponent("usbview-\(UUID().uuidString)")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: executable.absoluteURL)
        defer { try? FileManager.default.removeItem(at: link) }
        let linked = try Engine.capture(executableURL: link)
        try check(linked.0.schema == 2, "Symlinked CLI failed")

        try testMCP(english: english, executable: executable)
        print("OK · descriptor bounds, search, selection, events, MCP, packaged CLI (\(real.controllers.count) controllers)")
    }

    @MainActor static func reconnectLive(_ vendorProduct: String, engine: URL) async throws {
        let capture: @Sendable () throws -> (Snapshot, Data) = { try Engine.capture(executableURL: engine) }
        let before = try capture().0
        let matches = before.nodes.filter { $0.kind == .device && $0.identity?.vendorProduct == vendorProduct.uppercased() }
        guard matches.count == 1, let target = matches.first else {
            throw InspectorError("Expected one device with VID:PID \(vendorProduct), found \(matches.count)")
        }
        let model = Inspector()
        model.apply(before, at: Date())
        await model.reconnect(target, capture: capture)
        let status = model.reconnectMessage?.text(.russian) ?? ""
        guard case .returned = model.reconnectMessage else { throw InspectorError(status) }
        let ids = model.events.map(\.device.id)
        try check(ids.count == 2 && ids.contains(target.id), "Unexpected events: \(ids)")
        print("OK · \(target.title) \(target.id) → \(ids.first { $0 != target.id } ?? "")")
    }

    static func testMCP(english: AppStrings, executable: URL) throws {
        let savedAccess = UserDefaults.standard.object(forKey: MCPServer.agentAccessKey)
        let savedReconnect = UserDefaults.standard.object(forKey: MCPServer.agentAllowReconnectKey)
        UserDefaults.standard.removeObject(forKey: MCPServer.agentAccessKey)
        UserDefaults.standard.removeObject(forKey: MCPServer.agentAllowReconnectKey)
        defer {
            if let savedAccess {
                UserDefaults.standard.set(savedAccess, forKey: MCPServer.agentAccessKey)
            } else {
                UserDefaults.standard.removeObject(forKey: MCPServer.agentAccessKey)
            }
            if let savedReconnect {
                UserDefaults.standard.set(savedReconnect, forKey: MCPServer.agentAllowReconnectKey)
            } else {
                UserDefaults.standard.removeObject(forKey: MCPServer.agentAllowReconnectKey)
            }
        }

        let suiteName = "local.usbviewhs.mcptest.\(UUID().uuidString)"
        guard let testDefaults = UserDefaults(suiteName: suiteName) else {
            throw InspectorError("Failed to create isolated UserDefaults suite")
        }
        defer { testDefaults.removePersistentDomain(forName: suiteName) }

        let ssd = USBNode(
            id: "101",
            kind: .device,
            title: "Portable SSD",
            subtitle: "1234:5678 · 5 Gb/s",
            fields: [
                Field(key: "vendor", section: "Устройство", label: "Производитель", value: "Acme Storage"),
                Field(key: "usbSpeed", section: "Устройство", label: "Скорость USB", value: "5 Gb/s"),
                Field(key: "usbVersion", section: "Устройство", label: "Версия USB", value: "3.20"),
                Field(key: "bsdName", section: "Накопитель · disk4", label: "BSD-имя", value: "disk4"),
            ],
            children: [],
            identity: DeviceIdentity(path: "/bus/port1/ssd", locationID: 1, vendorProduct: "1234:5678", serial: "S1")
        )
        let owned = USBNode(
            id: "102",
            kind: .device,
            title: "Exclusive Dongle",
            subtitle: "AAAA:BBBB · 480 Mb/s",
            fields: [
                Field(key: "driver", section: "Устройство", label: "Драйвер", value: "CustomKernelDriver"),
            ],
            children: []
        )
        let hub = USBNode(
            id: "103",
            kind: .hub,
            title: "USB2.1 Hub",
            subtitle: "05E3:0610 · 480 Mb/s",
            fields: [
                Field(key: "vidPid", section: "Устройство", label: "VID:PID", value: "05E3:0610"),
                Field(key: "usbSpeed", section: "Устройство", label: "Скорость USB", value: "480 Mb/s"),
                Field(key: "usbVersion", section: "Устройство", label: "Версия USB", value: "2.10"),
            ],
            children: []
        )
        let usedPort = USBNode(id: "201", kind: .port, title: "Порт 1", subtitle: "", fields: [], children: [ssd, owned, hub])
        let emptyPort = USBNode(id: "202", kind: .port, title: "Порт 2", subtitle: "", fields: [], children: [])
        let activeController = USBNode(id: "301", kind: .controller, title: "xHCI-1", subtitle: "", fields: [], children: [usedPort, emptyPort])
        let idleController = USBNode(id: "302", kind: .controller, title: "xHCI-2", subtitle: "", fields: [], children: [
            USBNode(id: "203", kind: .port, title: "Порт 1", subtitle: "", fields: [], children: []),
        ])
        let mockSnapshot = Snapshot(schema: 2, controllers: [activeController, idleController])

        var returnedSSD = USBNode(id: "111", kind: .device, title: ssd.title, subtitle: ssd.subtitle, fields: ssd.fields, children: [])
        returnedSSD.identity = ssd.identity
        let returnedSnapshot = Snapshot(schema: 2, controllers: [returnedSSD])

        let deviceReturns = OSAllocatedUnfairLock(initialState: false)
        let resetCalls = OSAllocatedUnfairLock(initialState: [UInt64]())
        let descriptorCalls = OSAllocatedUnfairLock(initialState: [(UInt64, USBSpeed?, UInt16?)]())

        let server = MCPServer(
            defaults: testDefaults,
            strings: english,
            serverVersion: "1.3.0-test",
            capture: { (deviceReturns.withLock { $0 } && resetCalls.withLock { !$0.isEmpty } ? returnedSnapshot : mockSnapshot, Data()) },
            readDescriptors: { id, speed, bcdUSB, _ in
                descriptorCalls.withLock { $0.append((id, speed, bcdUSB)) }
                return "Configuration 1 · 1 interfaces\n  EP 0x81 · Bulk · packet 1024 B"
            },
            reset: { id in
                resetCalls.withLock { $0.append(id) }
            },
            returnTimeout: .zero
        )

        func send(_ request: [String: Any]) throws -> [String: Any]? {
            let data = try JSONSerialization.data(withJSONObject: request, options: [])
            guard let responseData = server.handleLine(String(decoding: data, as: UTF8.self)) else { return nil }
            return try JSONSerialization.jsonObject(with: responseData) as? [String: Any]
        }

        // Empty lines and notifications produce no response
        try check(server.handleLine("   \t ") == nil, "MCP must ignore whitespace lines")
        try check(try send(["jsonrpc": "2.0", "method": "notifications/initialized"]) == nil,
                  "MCP notifications/initialized must not emit a response")

        // initialize
        let initResp = try send(["jsonrpc": "2.0", "id": 1, "method": "initialize", "params": [:]])
        let initResult = initResp?["result"] as? [String: Any]
        let serverInfo = initResult?["serverInfo"] as? [String: Any]
        try check(initResult?["protocolVersion"] as? String == MCPServer.protocolVersion, "MCP initialize protocolVersion mismatch")
        try check(serverInfo?["name"] as? String == "usbview-hs" && serverInfo?["version"] as? String == "1.3.0-test",
                  "MCP initialize serverInfo mismatch")
        try check((initResult?["capabilities"] as? [String: Any])?["tools"] != nil, "MCP initialize missing tools capability")

        // ping
        let pingResp = try send(["jsonrpc": "2.0", "id": "p1", "method": "ping"])
        try check(pingResp?["id"] as? String == "p1" && (pingResp?["result"] as? [String: Any])?.isEmpty == true,
                  "MCP ping response mismatch")

        // tools/list
        let listResp = try send(["jsonrpc": "2.0", "id": 2, "method": "tools/list"])
        let tools = (listResp?["result"] as? [String: Any])?["tools"] as? [[String: Any]] ?? []
        let toolNames = tools.compactMap { $0["name"] as? String }
        try check(toolNames == MCPServer.toolNames, "MCP tools/list mismatch: \(toolNames)")

        // tools/call refused when agentAccessEnabled == false (default)
        try check(!server.isAgentAccessEnabled && !server.isReconnectAllowed, "MCP flags must default to false")
        let deniedResp = try send([
            "jsonrpc": "2.0",
            "id": 3,
            "method": "tools/call",
            "params": ["name": "get_usb_topology", "arguments": [:]],
        ])
        let deniedResult = deniedResp?["result"] as? [String: Any]
        let deniedText = ((deniedResult?["content"] as? [[String: Any]])?.first)?["text"] as? String ?? ""
        try check(deniedResult?["isError"] as? Bool == true && deniedText.contains("Agent access is disabled"),
                  "MCP tools/call must refuse when agentAccessEnabled is false: \(deniedText)")

        // Enable agentAccessEnabled (keep agentAllowReconnect == false)
        testDefaults.set(true, forKey: MCPServer.agentAccessKey)

        // get_usb_topology without pruning
        let topoRawResp = try send([
            "jsonrpc": "2.0",
            "id": 4,
            "method": "tools/call",
            "params": ["name": "get_usb_topology", "arguments": [:]],
        ])
        let topoRawResult = topoRawResp?["result"] as? [String: Any]
        try check(topoRawResult?["isError"] == nil, "get_usb_topology failed unexpectedly")
        let topoRawText = ((topoRawResult?["content"] as? [[String: Any]])?.first)?["text"] as? String ?? ""
        let topoRawJSON = try JSONSerialization.jsonObject(with: Data(topoRawText.utf8)) as? [String: Any]
        try check(topoRawJSON?["controller_count"] as? Int == 2 && topoRawJSON?["device_count"] as? Int == 2,
                  "get_usb_topology full counts mismatch")
        try check(topoRawText.contains("\"Port 1\"") && topoRawText.contains("\"Manufacturer\"")
                  && topoRawText.range(of: "[А-Яа-я]", options: .regularExpression) == nil,
                  "get_usb_topology must be localized: \(topoRawText)")

        // get_usb_topology with hide_unused_ports: true
        let topoPrunedResp = try send([
            "jsonrpc": "2.0",
            "id": 5,
            "method": "tools/call",
            "params": ["name": "get_usb_topology", "arguments": ["hide_unused_ports": true]],
        ])
        let topoPrunedText = (((topoPrunedResp?["result"] as? [String: Any])?["content"] as? [[String: Any]])?.first)?["text"] as? String ?? ""
        let topoPrunedJSON = try JSONSerialization.jsonObject(with: Data(topoPrunedText.utf8)) as? [String: Any]
        try check(topoPrunedJSON?["controller_count"] as? Int == 1 && topoPrunedJSON?["hide_unused_ports"] as? Bool == true,
                  "get_usb_topology hide_unused_ports did not prune idle controller")

        // find_usb_devices
        let findResp = try send([
            "jsonrpc": "2.0",
            "id": 6,
            "method": "tools/call",
            "params": ["name": "find_usb_devices", "arguments": ["query": "acme"]],
        ])
        let findText = (((findResp?["result"] as? [String: Any])?["content"] as? [[String: Any]])?.first)?["text"] as? String ?? ""
        let findJSON = try JSONSerialization.jsonObject(with: Data(findText.utf8)) as? [String: Any]
        let foundDevices = findJSON?["devices"] as? [[String: Any]] ?? []
        try check(foundDevices.count == 1
                  && foundDevices[0]["id"] as? String == "101"
                  && foundDevices[0]["kind"] as? String == "device"
                  && (foundDevices[0]["storage_bsd_names"] as? [String]) == ["disk4"],
                  "find_usb_devices mismatch: \(findText)")

        // get_device_descriptors
        let descResp = try send([
            "jsonrpc": "2.0",
            "id": 7,
            "method": "tools/call",
            "params": ["name": "get_device_descriptors", "arguments": ["entry_id": "101"]],
        ])
        let descResult = descResp?["result"] as? [String: Any]
        let descText = ((descResult?["content"] as? [[String: Any]])?.first)?["text"] as? String ?? ""
        try check(descResult?["isError"] == nil && descText.contains("EP 0x81"),
                  "get_device_descriptors failed: \(descText)")
        let recordedDescCalls = descriptorCalls.withLock { $0 }
        try check(recordedDescCalls.count == 1 && recordedDescCalls[0].0 == 101
                  && recordedDescCalls[0].1 == .superSpeed && recordedDescCalls[0].2 == 0x0320,
                  "get_device_descriptors passed wrong speed/bcdUSB")

        // reconnect_usb_device refused when agentAllowReconnect == false
        let reconnectOffResp = try send([
            "jsonrpc": "2.0",
            "id": 8,
            "method": "tools/call",
            "params": ["name": "reconnect_usb_device", "arguments": ["entry_id": "101"]],
        ])
        let reconnectOffResult = reconnectOffResp?["result"] as? [String: Any]
        try check(reconnectOffResult?["isError"] as? Bool == true && resetCalls.withLock { $0.isEmpty },
                  "reconnect_usb_device must be refused when agentAllowReconnect is false")

        // Enable agentAllowReconnect
        testDefaults.set(true, forKey: MCPServer.agentAllowReconnectKey)

        // Hub must be blocked
        let reconnectHubResp = try send([
            "jsonrpc": "2.0",
            "id": 9,
            "method": "tools/call",
            "params": ["name": "reconnect_usb_device", "arguments": ["entry_id": "103"]],
        ])
        try check((reconnectHubResp?["result"] as? [String: Any])?["isError"] as? Bool == true
                  && resetCalls.withLock { $0.isEmpty },
                  "reconnect_usb_device must block hubs")

        // Exclusively-owned device must be blocked
        let reconnectOwnedResp = try send([
            "jsonrpc": "2.0",
            "id": 10,
            "method": "tools/call",
            "params": ["name": "reconnect_usb_device", "arguments": ["entry_id": "102"]],
        ])
        try check((reconnectOwnedResp?["result"] as? [String: Any])?["isError"] as? Bool == true
                  && resetCalls.withLock { $0.isEmpty },
                  "reconnect_usb_device must block exclusively-owned devices")

        // Missing device must be blocked
        let reconnectMissingResp = try send([
            "jsonrpc": "2.0",
            "id": 11,
            "method": "tools/call",
            "params": ["name": "reconnect_usb_device", "arguments": ["entry_id": "999"]],
        ])
        try check((reconnectMissingResp?["result"] as? [String: Any])?["isError"] as? Bool == true
                  && resetCalls.withLock { $0.isEmpty },
                  "reconnect_usb_device must reject missing entry_id")

        // Eligible device succeeds
        let reconnectOKResp = try send([
            "jsonrpc": "2.0",
            "id": 12,
            "method": "tools/call",
            "params": ["name": "reconnect_usb_device", "arguments": ["entry_id": "101"]],
        ])
        let reconnectOKResult = reconnectOKResp?["result"] as? [String: Any]
        let reconnectOKText = ((reconnectOKResult?["content"] as? [[String: Any]])?.first)?["text"] as? String ?? ""
        try check(reconnectOKResult?["isError"] == nil
                  && reconnectOKText.contains("\"status\":\"unconfirmed\"")
                  && resetCalls.withLock { $0 } == [101],
                  "reconnect_usb_device must report an unconfirmed return: \(reconnectOKText)")

        resetCalls.withLock { $0.removeAll() }
        deviceReturns.withLock { $0 = true }
        let returnedResp = try send([
            "jsonrpc": "2.0",
            "id": 13,
            "method": "tools/call",
            "params": ["name": "reconnect_usb_device", "arguments": ["entry_id": "101"]],
        ])
        let returnedText = (((returnedResp?["result"] as? [String: Any])?["content"] as? [[String: Any]])?.first)?["text"] as? String ?? ""
        try check(returnedText.contains("\"status\":\"reconnected\"")
                  && returnedText.contains("\"entry_id\":\"111\"")
                  && returnedText.contains("\"previous_entry_id\":\"101\""),
                  "reconnect_usb_device must report the returned device: \(returnedText)")

        // Status report check
        let statusText = MCPServer.statusReport(defaults: testDefaults, executablePath: "/Applications/USBviewHS.app/Contents/MacOS/USBviewHS")
        try check(statusText.contains("Agent access: enabled")
                  && statusText.contains("MCP reconnect: enabled")
                  && statusText.contains("get_usb_topology"),
                  "MCPServer.statusReport output mismatch: \(statusText)")

        // Packaged CLI `agent status`
        let statusTask = Process()
        statusTask.executableURL = executable
        statusTask.arguments = ["agent", "status"]
        let statusPipe = Pipe()
        statusTask.standardOutput = statusPipe
        try statusTask.run()
        let statusBytes = statusPipe.fileHandleForReading.readDataToEndOfFile()
        statusTask.waitUntilExit()
        let cliStatus = String(decoding: statusBytes, as: UTF8.self)
        try check(statusTask.terminationStatus == 0 && cliStatus.contains("Agent access:")
                  && cliStatus.contains("reconnect_usb_device"),
                  "Packaged `agent status` CLI failed: \(cliStatus)")
    }
}
