import DiskArbitration
import Foundation
import IOKit
import IOUSBHost
import os

enum USBReconnect {
    static func reset(entryID: UInt64) throws {
        try bounded(by: 10) { try perform(entryID: entryID) }
    }

    static func bounded(by timeout: TimeInterval, _ work: @escaping @Sendable () throws -> Void) throws {
        let finished = DispatchSemaphore(value: 0)
        let outcome = OSAllocatedUnfairLock<Result<Void, any Error>?>(initialState: nil)
        Thread.detachNewThread {
            let result = Result(catching: work)
            outcome.withLock { $0 = result }
            finished.signal()
        }
        guard finished.wait(timeout: .now() + timeout) == .success, let result = outcome.withLock({ $0 }) else {
            throw InspectorError("macOS не ответила на запрос сброса вовремя.")
        }
        try result.get()
    }

    private static func perform(entryID: UInt64) throws {
        guard let match = IORegistryEntryIDMatching(entryID) else {
            throw InspectorError("Не удалось найти выбранную запись USB.")
        }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, match)
        guard service != 0 else { throw InspectorError("Устройство уже отключилось.") }
        defer { IOObjectRelease(service) }
        guard IOObjectConformsTo(service, "IOUSBHostDevice") != 0 else {
            throw InspectorError("Выбранная запись не является USB-устройством.")
        }
        let mounted = try mountedVolumes(among: mediaNames(under: service))
        guard mounted.isEmpty else {
            throw InspectorError("Сначала извлеките тома накопителя в Finder.", detail: " (\(mounted.joined(separator: ", ")))")
        }
        do {
            let device = try IOUSBHostDevice(__ioService: service, options: [], queue: nil, interestHandler: nil)
            defer { device.destroy() }
            try device.reset()
        } catch {
            let error = error as NSError
            let code = Int32(truncatingIfNeeded: error.code)
            let reason: String
            switch code {
            case kIOReturnExclusiveAccess, kIOReturnBusy: reason = "Устройство занято другим клиентом."
            case kIOReturnNotPermitted, kIOReturnNotPrivileged: reason = "macOS отказала в доступе к устройству."
            case kIOReturnNoDevice: reason = "Устройство уже отключилось."
            default: reason = error.localizedDescription
            }
            throw InspectorError(reason, detail: " (\(error.domain), \(String(format: "0x%08X", UInt32(bitPattern: code))))")
        }
    }

    private static func mediaNames(under service: io_service_t) throws -> [String] {
        var iterator: io_iterator_t = 0
        let status = IORegistryEntryCreateIterator(service, kIOServicePlane, IOOptionBits(kIORegistryIterateRecursively), &iterator)
        guard status == kIOReturnSuccess else { throw InspectorError("Не удалось проверить тома накопителя.") }
        defer { IOObjectRelease(iterator) }
        var names: [String] = []
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            guard IOObjectConformsTo(entry, "IOMedia") != 0,
                  let name = IORegistryEntryCreateCFProperty(entry, "BSD Name" as CFString, kCFAllocatorDefault, 0)?
                      .takeRetainedValue() as? String else { continue }
            names.append(name)
        }
        guard IOIteratorIsValid(iterator) != 0 else { throw InspectorError("Не удалось проверить тома накопителя.") }
        return names
    }

    static func mountedVolumes(among names: [String]) throws -> [String] {
        guard !names.isEmpty else { return [] }
        guard let session = DASessionCreate(kCFAllocatorDefault) else {
            throw InspectorError("Не удалось проверить тома накопителя.")
        }
        return names.filter { name in
            guard let disk = DADiskCreateFromBSDName(kCFAllocatorDefault, session, name),
                  let description = DADiskCopyDescription(disk) as? [CFString: Any] else { return false }
            return description[kDADiskDescriptionVolumePathKey] != nil
        }
    }

    static func awaitReturn(of original: USBNode, excluding previousIDs: Set<String>, timeout: Duration,
                            capture: () throws -> (Snapshot, Data)) -> USBNode? {
        let deadline = ContinuousClock.now + timeout
        while true {
            if let (current, _) = try? capture(),
               let returned = replacement(for: original, in: current, excluding: previousIDs) {
                return returned
            }
            guard ContinuousClock.now < deadline else { return nil }
            Thread.sleep(forTimeInterval: 0.25)
        }
    }

    static func replacement(for original: USBNode, in snapshot: Snapshot, excluding previousIDs: Set<String>) -> USBNode? {
        let nodes = snapshot.nodes
        guard let identity = original.identity, !nodes.contains(where: { $0.id == original.id }) else { return nil }
        let matches = nodes.filter { node in
            node.kind == original.kind && !previousIDs.contains(node.id) && node.identity.map(identity.matches) == true
        }
        return matches.count == 1 ? matches.first : nil
    }
}
