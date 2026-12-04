import AppKit
import Observation
import UniformTypeIdentifiers

struct BusEvent: Identifiable {
    let id = UUID()
    let time: Date
    let attached: Bool
    let device: USBNode
}

@MainActor @Observable
final class Inspector {
    var snapshot: Snapshot?
    var events: [BusEvent] = []
    var updated: Date?
    var error: (any Error)?
    var selection: String? = "overview"
    var expanded = Set<String>()
    private(set) var reconnectingID: String?
    var reconnectMessage: ReconnectNotice?
    private var exportData: Data?
    private var knownBranches = Set<String>()

    enum Surface: Hashable { case inspector, menuBar, compact }
    private var visibleSurfaces = Set<Surface>()
    private var pollTask: Task<Void, Never>?
    private var inFlightRefresh: Task<Snapshot?, Never>?
    private var interval: Int?
    private var wasPaused = false
    private var isSleeping = false
    private var lastCapture: (@Sendable () throws -> (Snapshot, Data))?
    @ObservationIgnored private nonisolated(unsafe) var sleepObserver: (any NSObjectProtocol)?
    @ObservationIgnored private nonisolated(unsafe) var wakeObserver: (any NSObjectProtocol)?

    init() {
        let center = NSWorkspace.shared.notificationCenter
        sleepObserver = center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.handleWillSleep() }
        }
        wakeObserver = center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.handleDidWake() }
        }
    }

    deinit {
        let center = NSWorkspace.shared.notificationCenter
        if let sleepObserver { center.removeObserver(sleepObserver) }
        if let wakeObserver { center.removeObserver(wakeObserver) }
    }

    private func handleWillSleep() {
        isSleeping = true
        pollTask?.cancel()
        pollTask = nil
        inFlightRefresh?.cancel()
        inFlightRefresh = nil
        wasPaused = true
    }

    private func handleDidWake() {
        isSleeping = false
        guard !visibleSurfaces.isEmpty else { return }
        startPolling(every: interval, using: lastCapture ?? Engine.capture, initialDelay: .seconds(1))
    }

    private func startPolling(every seconds: Int?,
                              using capture: @escaping @Sendable () throws -> (Snapshot, Data),
                              initialDelay: Duration? = nil) {
        pollTask?.cancel()
        pollTask = Task {
            if let initialDelay {
                do { try await Task.sleep(for: initialDelay) } catch { return }
            }
            repeat {
                if reconnectingID == nil {
                    await refresh(using: capture)
                }
                guard let seconds, !Task.isCancelled else { return }
                do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            } while !Task.isCancelled
        }
    }

    func observe(_ surface: Surface, every seconds: Int?,
                 using capture: @escaping @Sendable () throws -> (Snapshot, Data) = Engine.capture) {
        let wasIdle = visibleSurfaces.isEmpty
        let inserted = visibleSurfaces.insert(surface).inserted
        guard wasIdle || inserted || interval != seconds else { return }
        interval = seconds
        lastCapture = capture
        pollTask?.cancel()
        pollTask = nil
        if isSleeping { return }
        if seconds == nil && !wasIdle && !inserted { return }
        if inserted {
            inFlightRefresh?.cancel()
            inFlightRefresh = nil
        }
        startPolling(every: seconds, using: capture)
    }

    func stopObserving(_ surface: Surface) {
        visibleSurfaces.remove(surface)
        if visibleSurfaces.isEmpty {
            pollTask?.cancel()
            pollTask = nil
            inFlightRefresh?.cancel()
            inFlightRefresh = nil
            wasPaused = true
        }
    }

    @discardableResult
    func refresh(using capture: @escaping @Sendable () throws -> (Snapshot, Data) = Engine.capture,
                 coalesce: Bool = true) async -> Snapshot? {
        if !coalesce {
            do {
                let (next, data) = try await Engine.read(capture)
                guard !Task.isCancelled else { return nil }
                apply(next, at: Date())
                exportData = data
                error = nil
                return next
            } catch {
                if !Task.isCancelled && reconnectingID == nil { self.error = error }
                return nil
            }
        }
        if let existing = inFlightRefresh {
            return await existing.value
        }
        let task = Task<Snapshot?, Never> {
            do {
                let (next, data) = try await Engine.read(capture)
                guard !Task.isCancelled else { return nil }
                apply(next, at: Date())
                exportData = data
                error = nil
                return next
            } catch {
                if !Task.isCancelled && reconnectingID == nil { self.error = error }
                return nil
            }
        }
        inFlightRefresh = task
        let result = await task.value
        if inFlightRefresh == task { inFlightRefresh = nil }
        return result
    }

    func selectAndReveal(_ id: String) {
        selection = id
        guard id != "overview", let controllers = snapshot?.controllers else { return }
        func ancestors(of target: String, in nodes: [USBNode]) -> [String]? {
            for node in nodes {
                if node.id == target { return [] }
                if let path = ancestors(of: target, in: node.children) {
                    return [node.id] + path
                }
            }
            return nil
        }
        if let branchIDs = ancestors(of: id, in: controllers) {
            expanded.formUnion(branchIDs)
        }
    }

    func reconnect(_ target: USBNode,
                   reset: @escaping @Sendable (UInt64) throws -> Void = USBReconnect.reset,
                   capture: @escaping @Sendable () throws -> (Snapshot, Data) = Engine.capture,
                   timeout: Duration = .seconds(10)) async {
        guard reconnectingID == nil else { return }
        guard target.kind == .device, target.exclusiveOwner == nil,
              let entryID = UInt64(target.id), let snapshot,
              snapshot.nodes.contains(where: { $0.id == target.id && $0.kind == target.kind }) else {
            reconnectMessage = .unavailable(target.title)
            return
        }
        let previousIDs = Set(snapshot.nodes.map(\.id))
        error = nil
        reconnectingID = target.id
        reconnectMessage = .resetting(target.title)
        defer {
            reconnectingID = nil
            if selection == target.id, self.snapshot?.nodes.contains(where: { $0.id == target.id }) == false {
                selection = "overview"
            }
        }
        do {
            try await Engine.read(on: Engine.deviceQueue) { try reset(entryID) }
            let deadline = ContinuousClock.now + timeout
            repeat {
                if let current = await refresh(using: capture, coalesce: false),
                   let returned = USBReconnect.replacement(for: target, in: current, excluding: previousIDs) {
                    if selection == target.id || selection == nil { selection = returned.id }
                    reconnectMessage = .returned(returned.title)
                    return
                }
                try Task.checkCancellation()
                guard ContinuousClock.now < deadline else { break }
                try await Task.sleep(for: .milliseconds(250))
            } while true
            reconnectMessage = .unconfirmed(target.title)
        } catch is CancellationError {
            reconnectMessage = nil
        } catch {
            reconnectMessage = .failed(target.title, error)
        }
    }

    func apply(_ next: Snapshot, at time: Date) {
        let nodes = next.nodes
        let ids = Set(nodes.map(\.id))
        if wasPaused {
            wasPaused = false
        } else if let previous = snapshot {
            let before = previous.nodes.filter { $0.kind.isDevice }
            let after = nodes.filter { $0.kind.isDevice }
            let oldIDs = Set(before.map(\.id))
            let newIDs = Set(after.map(\.id))
            let added = after.filter { !oldIDs.contains($0.id) }.map { BusEvent(time: time, attached: true, device: $0) }
            let removed = before.filter { !newIDs.contains($0.id) }.map { BusEvent(time: time, attached: false, device: $0) }
            if !(added.isEmpty && removed.isEmpty) { events = Array((added + removed + events).prefix(200)) }
        }
        let branches = Set(nodes.filter { !$0.children.isEmpty }.map(\.id))
        expanded.formIntersection(branches)
        expanded.formUnion(branches.subtracting(knownBranches))
        knownBranches = branches
        if let selection, selection != "overview", selection != reconnectingID, !ids.contains(selection) {
            self.selection = "overview"
        }
        if snapshot?.controllers != next.controllers { snapshot = next }
        updated = time
    }

    func save() {
        guard let exportData else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "usb-topology.json"
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            do { try exportData.write(to: url, options: .atomic) }
            catch { NSAlert(error: error).runModal() }
        }
    }
}
