import Foundation
import IOKit
import IOKit.usb

enum USBSpeed: Sendable, Equatable {
    case low, full, high, superSpeed

    static func parse(_ text: String) -> USBSpeed? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasSuffix(" Gb/s"), let gbps = Double(trimmed.dropLast(5)), gbps.isFinite, gbps > 0 {
            return .superSpeed
        }
        if trimmed.hasSuffix(" Mb/s"), let mbps = Double(trimmed.dropLast(5)), mbps.isFinite, mbps > 0 {
            if mbps < 2 { return .low }
            if mbps < 100 { return .full }
            if mbps < 1000 { return .high }
            return .superSpeed
        }
        if trimmed.hasSuffix(" bit/s"), let bps = Int64(trimmed.dropLast(6)) {
            return fromLinkSpeed(bps)
        }
        return nil
    }

    static func fromLinkSpeed(_ bps: Int64) -> USBSpeed? {
        guard bps > 0 else { return nil }
        if bps < 2_000_000 { return .low }
        if bps < 100_000_000 { return .full }
        if bps < 1_000_000_000 { return .high }
        return .superSpeed
    }

    static func fromUSBSpeedCode(_ code: Int64) -> USBSpeed? {
        switch code {
        case 1: .full
        case 2: .low
        case 3: .high
        case 4, 5, 6: .superSpeed
        default: nil
        }
    }
}

extension USBNode {
    var usbSpeed: USBSpeed? {
        fields.first(where: { $0.key == "usbSpeed" }).flatMap { USBSpeed.parse($0.value) }
    }

    var bcdUSB: UInt16? {
        fields.first(where: { $0.key == "usbVersion" }).flatMap { Descriptors.parseBcdUSB($0.value) }
    }
}

enum Descriptors {
    static func parseBcdUSB(_ text: String) -> UInt16? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("0x") || trimmed.hasPrefix("0X") {
            return UInt16(trimmed.dropFirst(2), radix: 16)
        }
        let parts = trimmed.split(separator: ".", maxSplits: 1)
        guard parts.count == 2,
              let major = UInt16(parts[0], radix: 16), major <= 0xFF,
              var minor = UInt16(parts[1], radix: 16),
              parts[1].count <= 2 else {
            return nil
        }
        if parts[1].count == 1 { minor <<= 4 }
        return (major << 8) | minor
    }

    private static func registryNumber(_ service: io_service_t, key: String) -> Int64? {
        guard let value = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue(),
              let number = value as? NSNumber else {
            return nil
        }
        return number.int64Value
    }

    static func read(_ entry: UInt64, speed: USBSpeed? = nil, bcdUSB: UInt16? = nil, strings: AppStrings = .russian) throws -> String {
        guard let match = IORegistryEntryIDMatching(entry) else {
            throw InspectorError("Устройство отключено.")
        }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, match)
        guard service != 0 else { throw InspectorError("Устройство отключено.") }
        defer { IOObjectRelease(service) }
        guard IOObjectConformsTo(service, "IOUSBHostDevice") != 0 else {
            throw InspectorError("Выбранная запись не является USB-устройством.")
        }
        let resolvedSpeed = speed
            ?? registryNumber(service, key: "UsbLinkSpeed").flatMap(USBSpeed.fromLinkSpeed)
            ?? registryNumber(service, key: "USBSpeed").flatMap(USBSpeed.fromUSBSpeedCode)
        let resolvedBcdUSB = bcdUSB
            ?? registryNumber(service, key: "bcdUSB").map { UInt16(truncatingIfNeeded: $0) }
        func uuid(_ value: String) -> CFUUID { CFUUIDCreateFromString(nil, value as CFString) }
        var plugin: UnsafeMutablePointer<UnsafeMutablePointer<IOCFPlugInInterface>?>?
        var score: Int32 = 0
        let status = IOCreatePlugInInterfaceForService(service, uuid("9DC7B780-9EC0-11D4-A54F-000A27052861"),
            uuid("C244E858-109C-11D4-91D4-0050E4C6426F"), &plugin, &score)
        guard status == kIOReturnSuccess, let plugin else {
            throw failure("IOCreatePlugInInterfaceForService", status)
        }
        defer { _ = IODestroyPlugInInterface(plugin) }
        guard let table = plugin.pointee else {
            throw InspectorError("Пустой интерфейс IOUSBLib.")
        }
        var raw: UnsafeMutableRawPointer?
        let result = table.pointee.QueryInterface(plugin,
            CFUUIDGetUUIDBytes(uuid("5C8187D0-9EF3-11D4-8B45-000A27052861")), &raw)
        guard result == S_OK, let raw else { throw failure("QueryInterface", result) }
        let slot = raw.assumingMemoryBound(to: UnsafeMutablePointer<IOUSBDeviceInterface>?.self)
        guard let api = slot.pointee else { throw InspectorError("Пустой интерфейс IOUSBLib.") }
        defer { _ = api.pointee.Release(raw) }

        var count: UInt8 = 0
        let countStatus = api.pointee.GetNumberOfConfigurations(raw, &count)
        guard countStatus == kIOReturnSuccess else { throw failure("GetNumberOfConfigurations", countStatus) }
        guard count > 0 else { throw InspectorError("Устройство сообщило ноль конфигураций.") }
        var sections: [String] = []
        for index in 0..<count {
            var descriptor: IOUSBConfigurationDescriptorPtr?
            let rc = api.pointee.GetConfigurationDescriptorPtr(raw, index, &descriptor)
            guard rc == kIOReturnSuccess, let descriptor else {
                sections.append(strings.format("Индекс %u · ", index) + failure("GetConfigurationDescriptorPtr", rc).message)
                continue
            }
            let length = Int(UInt16(littleEndian: descriptor.pointee.wTotalLength))
            let bytes: [UInt8] = length >= 9 ? Array(UnsafeRawBufferPointer(start: descriptor, count: length)) : []
            do {
                sections.append(try decode(bytes, speed: resolvedSpeed, bcdUSB: resolvedBcdUSB, strings: strings))
            } catch {
                sections.append(strings.format("Индекс %u · ", index) + strings.error(error))
            }
        }
        return sections.joined(separator: "\n\n")
    }

    static func decodeAll(_ configs: [[UInt8]], speed: USBSpeed? = nil, bcdUSB: UInt16? = nil, strings: AppStrings = .russian) -> String {
        configs.enumerated().map { index, bytes in
            do {
                return try decode(bytes, speed: speed, bcdUSB: bcdUSB, strings: strings)
            } catch {
                return strings.format("Индекс %u · ", index) + strings.error(error)
            }
        }.joined(separator: "\n\n")
    }

    private static func pollingSummary(transferCode: Int, bInterval: UInt8, speed: USBSpeed?) -> String? {
        guard let speed, bInterval >= 1, transferCode == 1 || transferCode == 3 else { return nil }
        let periodUs: UInt64
        switch (speed, transferCode) {
        case (.low, 3), (.full, 3):
            periodUs = UInt64(bInterval) * 1000
        case (.full, 1):
            guard bInterval <= 16 else { return nil }
            periodUs = (UInt64(1) << (bInterval - 1)) * 1000
        case (.high, _), (.superSpeed, _):
            guard bInterval <= 16 else { return nil }
            periodUs = (UInt64(1) << (bInterval - 1)) * 125
        default:
            return nil
        }
        let periodText = periodUs < 1000 ? "\(periodUs) µs" : "\(periodUs / 1000) ms"
        let hzText: String
        if 1_000_000 % periodUs == 0 {
            hzText = "\(1_000_000 / periodUs) Hz"
        } else {
            let hz = 1_000_000.0 / Double(periodUs)
            hzText = hz >= 1 ? String(format: "%.1f Hz", hz) : String(format: "%.2f Hz", hz)
        }
        return " (\(periodText) · \(hzText))"
    }

    static func decode(_ bytes: [UInt8], speed: USBSpeed? = nil, bcdUSB: UInt16? = nil, strings: AppStrings = .russian) throws -> String {
        func invalid(_ offset: Int) -> InspectorError { InspectorError(strings.format("Повреждённый дескриптор, смещение %d.", offset)) }
        guard bytes.count >= 9, bytes[0] >= 9, bytes[1] == 2,
              Int(bytes[2]) + Int(bytes[3]) * 256 == bytes.count else { throw invalid(0) }
        let powerUnit = (bcdUSB.map { $0 >= 0x0300 } ?? (speed == .superSpeed)) ? 8 : 2
        var lines: [String] = []
        var offset = 0
        while offset < bytes.count {
            guard bytes.count - offset >= 2 else { throw invalid(offset) }
            let length = Int(bytes[offset])
            guard length >= 2, length <= bytes.count - offset else { throw invalid(offset) }
            let record = Array(bytes[offset..<(offset + length)])
            switch record[1] {
            case 2:
                guard length >= 9 else { throw invalid(offset) }
                lines.append(strings.format("Конфигурация %u · интерфейсов %u", record[5], record[4]))
                lines.append(String(format: "  bmAttributes 0x%02X · bMaxPower %d mA", record[7], Int(record[8]) * powerUnit))
            case 4:
                guard length >= 9 else { throw invalid(offset) }
                lines.append(strings.format("  Интерфейс %u · alt %u · класс %02X/%02X/%02X · точек %u",
                                    record[2], record[3], record[5], record[6], record[7], record[4]))
            case 5:
                guard length >= 7 else { throw invalid(offset) }
                let transferCode = Int(record[3] & 3)
                let transfer = ["Control", "Isochronous", "Bulk", "Interrupt"][transferCode]
                let rawPacket = Int(record[4]) + Int(record[5]) * 256
                let packet = rawPacket & 0x7ff
                let additional = (rawPacket >> 11) & 0x3
                let allowsHighBandwidth = (speed == .high || speed == nil) && (transferCode == 1 || transferCode == 3)
                let packetText = (allowsHighBandwidth && (additional == 1 || additional == 2)) ? "\(additional + 1)×\(packet) B" : "\(packet) B"
                let suffix = pollingSummary(transferCode: transferCode, bInterval: record[6], speed: speed) ?? ""
                lines.append(String(format: "    EP 0x%02X", record[2])
                    + strings.format(" · %@ · пакет %@ · bInterval %u", transfer, packetText, record[6])
                    + suffix)
            default:
                let hex = record.map { String(format: "%02X", $0) }.joined(separator: " ")
                lines.append(strings.format("    Тип 0x%02X", record[1]) + " · \(hex)")
            }
            offset += length
        }
        return lines.joined(separator: "\n")
    }

    private static func failure(_ operation: String, _ code: Int32) -> InspectorError {
        InspectorError(operation + String(format: " (0x%08X)", UInt32(bitPattern: code)))
    }
}
