import Foundation

struct MCPServer {
    static let agentAccessKey = "agentAccessEnabled"
    static let agentAllowReconnectKey = "agentAllowReconnect"
    static let protocolVersion = "2024-11-05"
    static let serverName = "usbview-hs"
    static let toolNames = [
        "get_usb_topology",
        "find_usb_devices",
        "get_device_descriptors",
        "reconnect_usb_device",
    ]

    typealias CaptureHandler = () throws -> (Snapshot, Data)
    typealias DescriptorHandler = (UInt64, USBSpeed?, UInt16?, AppStrings) throws -> String
    typealias ResetHandler = (UInt64) throws -> Void

    let defaults: UserDefaults
    let strings: AppStrings
    let serverVersion: String
    let capture: CaptureHandler
    let readDescriptors: DescriptorHandler
    let reset: ResetHandler
    let returnTimeout: Duration

    init(defaults: UserDefaults = .standard,
         strings: AppStrings = .english,
         serverVersion: String = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3.0",
         capture: @escaping CaptureHandler = { try Engine.capture() },
         readDescriptors: @escaping DescriptorHandler = { try Descriptors.read($0, speed: $1, bcdUSB: $2, strings: $3) },
         reset: @escaping ResetHandler = { try USBReconnect.reset(entryID: $0) },
         returnTimeout: Duration = .seconds(10)) {
        self.defaults = defaults
        self.strings = strings
        self.serverVersion = serverVersion
        self.capture = capture
        self.readDescriptors = readDescriptors
        self.reset = reset
        self.returnTimeout = returnTimeout
    }

    var isAgentAccessEnabled: Bool {
        defaults.object(forKey: Self.agentAccessKey) as? Bool ?? false
    }

    var isReconnectAllowed: Bool {
        defaults.object(forKey: Self.agentAllowReconnectKey) as? Bool ?? false
    }

    static func statusReport(defaults: UserDefaults = .standard,
                             executablePath: String = Bundle.main.executablePath
                                 ?? CommandLine.arguments.first
                                 ?? "/Applications/USBviewHS.app/Contents/MacOS/USBviewHS") -> String {
        let accessEnabled = defaults.object(forKey: agentAccessKey) as? Bool ?? false
        let reconnectEnabled = defaults.object(forKey: agentAllowReconnectKey) as? Bool ?? false
        let quotedPath = executablePath.contains(" ") ? "\"\(executablePath)\"" : executablePath
        let accessLine = accessEnabled
            ? "enabled"
            : "disabled (enable in USBview HS -> Settings -> Agent access)"
        let reconnectLine = reconnectEnabled
            ? "enabled"
            : "disabled"
        return """
        USBview HS Agent Access (MCP)
          Agent access: \(accessLine)
          MCP reconnect: \(reconnectLine)
          Executable: \(executablePath)
          Stdio command: \(quotedPath) mcp
          MCP tools: \(toolNames.joined(separator: ", "))
        """
    }

    func runStdio() {
        let stdout = FileHandle.standardOutput
        let newline = Data("\n".utf8)
        while let line = readLine(strippingNewline: true) {
            if let response = handleLine(line) {
                stdout.write(response)
                stdout.write(newline)
            }
        }
    }

    func handleLine(_ line: String) -> Data? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return handleRequest(Data(trimmed.utf8))
    }

    func handleRequest(_ data: Data) -> Data? {
        let raw: Any
        do {
            raw = try JSONSerialization.jsonObject(with: data, options: [])
        } catch {
            return encodeJSONRPCError(id: NSNull(), code: -32700, message: "Parse error")
        }

        guard let object = raw as? [String: Any] else {
            return encodeJSONRPCError(id: NSNull(), code: -32600, message: "Invalid Request: expected JSON object.")
        }

        let hasID = object.keys.contains("id")
        let requestID: Any = object["id"] ?? NSNull()

        guard let method = object["method"] as? String, !method.isEmpty else {
            return hasID ? encodeJSONRPCError(id: requestID, code: -32600, message: "Invalid Request: missing method.") : nil
        }

        if method == "notifications/initialized" || !hasID {
            return nil
        }

        let params = object["params"] as? [String: Any] ?? [:]

        switch method {
        case "initialize":
            let result: [String: Any] = [
                "protocolVersion": Self.protocolVersion,
                "capabilities": [
                    "tools": [String: Any](),
                ],
                "serverInfo": [
                    "name": Self.serverName,
                    "version": serverVersion,
                ],
            ]
            return encodeJSONRPCResult(id: requestID, result: result)

        case "ping":
            return encodeJSONRPCResult(id: requestID, result: [String: Any]())

        case "tools/list":
            return encodeJSONRPCResult(id: requestID, result: ["tools": Self.toolDefinitions])

        case "tools/call":
            guard let name = params["name"] as? String, !name.isEmpty else {
                return encodeJSONRPCError(id: requestID, code: -32602, message: "Invalid params: missing tool name.")
            }
            let arguments = params["arguments"] as? [String: Any] ?? [:]
            let result = callTool(name: name, arguments: arguments)
            return encodeJSONRPCResult(id: requestID, result: result)

        default:
            return encodeJSONRPCError(id: requestID, code: -32601, message: "Method not found: \(method)")
        }
    }

    private func callTool(name: String, arguments: [String: Any]) -> [String: Any] {
        guard isAgentAccessEnabled else {
            return toolError("Agent access is disabled. Enable it in USBview HS -> Settings -> Agent access.")
        }

        switch name {
        case "get_usb_topology":
            return handleGetUSBTopology(arguments: arguments)
        case "find_usb_devices":
            return handleFindUSBDevices(arguments: arguments)
        case "get_device_descriptors":
            return handleGetDeviceDescriptors(arguments: arguments)
        case "reconnect_usb_device":
            return handleReconnectUSBDevice(arguments: arguments)
        default:
            return toolError("Unknown tool: \(name)")
        }
    }

    private func handleGetUSBTopology(arguments: [String: Any]) -> [String: Any] {
        let hideUnusedPorts = arguments["hide_unused_ports"] as? Bool ?? false
        do {
            let (snapshot, _) = try capture()
            let controllers = hideUnusedPorts
                ? snapshot.controllers.compactMap { $0.pruningUnusedPorts() }
                : snapshot.controllers
            let summary = snapshot.hubSummary()
            let payload = TopologyPayload(
                schema: snapshot.schema,
                hideUnusedPorts: hideUnusedPorts,
                controllerCount: controllers.count,
                deviceCount: snapshot.nodes.filter { $0.kind == .device }.count,
                hubs: TopologyPayload.HubSummaryPayload(
                    physicalCount: summary.physicalCount,
                    logicalCount: snapshot.nodes.filter { $0.kind == .hub }.count,
                    pairedIDs: summary.pairedIDs.sorted()
                ),
                controllers: controllers.map(strings.localized)
            )
            return try toolJSON(payload)
        } catch {
            return toolError(strings.error(error))
        }
    }

    private func handleFindUSBDevices(arguments: [String: Any]) -> [String: Any] {
        guard let query = arguments["query"] as? String else {
            return toolError("Missing required argument: query.")
        }
        do {
            let (snapshot, _) = try capture()
            let matches = snapshot.nodes
                .filter { $0.kind.isDevice && $0.matches(query: query, strings: strings) }
                .map { node in
                    DeviceMatchPayload(
                        id: node.id,
                        kind: node.kind.rawValue,
                        title: strings.title(node),
                        subtitle: node.subtitle,
                        fields: node.fields.map(strings.localized),
                        reconnectBlockedReason: node.reconnectBlockedReason(strings),
                        storageBSDNames: node.storageBSDNames
                    )
                }
            let payload = FindDevicesPayload(query: query, count: matches.count, devices: matches)
            return try toolJSON(payload)
        } catch {
            return toolError(strings.error(error))
        }
    }

    private func handleGetDeviceDescriptors(arguments: [String: Any]) -> [String: Any] {
        guard let rawEntryID = arguments["entry_id"] as? String else {
            return toolError("Missing required argument: entry_id.")
        }
        let entryID = rawEntryID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let numericID = UInt64(entryID) else {
            return toolError("Invalid entry_id: \(entryID). Expected an unsigned 64-bit integer.")
        }
        do {
            let (snapshot, _) = try capture()
            guard let node = snapshot.nodes.first(where: { $0.id == entryID }) else {
                return toolError("USB device with entry_id \(entryID) not found.")
            }
            guard node.kind.isDevice else {
                return toolError("Entry \(entryID) (\(node.kind.rawValue)) is not a USB device or hub.")
            }
            let descriptors = try readDescriptors(numericID, node.usbSpeed, node.bcdUSB, strings)
            let payload = DescriptorsPayload(
                entryID: node.id,
                title: strings.title(node),
                subtitle: node.subtitle,
                descriptors: descriptors
            )
            return try toolJSON(payload)
        } catch {
            return toolError(strings.error(error))
        }
    }

    private func handleReconnectUSBDevice(arguments: [String: Any]) -> [String: Any] {
        guard isAgentAccessEnabled && isReconnectAllowed else {
            return toolError("USB device reconnect via MCP is disabled. Enable it in USBview HS -> Settings -> Agent access.")
        }
        guard let rawEntryID = arguments["entry_id"] as? String else {
            return toolError("Missing required argument: entry_id.")
        }
        let entryID = rawEntryID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let numericID = UInt64(entryID) else {
            return toolError("Invalid entry_id: \(entryID). Expected an unsigned 64-bit integer.")
        }
        do {
            let (snapshot, _) = try capture()
            guard let node = snapshot.nodes.first(where: { $0.id == entryID }) else {
                return toolError("USB device with entry_id \(entryID) not found.")
            }
            guard node.kind.isDevice else {
                return toolError("Entry \(entryID) (\(node.kind.rawValue)) cannot be reconnected.")
            }
            if let blockedReason = node.reconnectBlockedReason(strings) {
                return toolError(blockedReason)
            }
            try reset(numericID)
            let returned = USBReconnect.awaitReturn(of: node, excluding: Set(snapshot.nodes.map(\.id)),
                                                    timeout: returnTimeout, capture: capture)
            let current = returned ?? node
            let payload = ReconnectPayload(
                status: returned == nil ? "unconfirmed" : "reconnected",
                entryID: current.id,
                previousEntryID: node.id,
                title: strings.title(current),
                subtitle: current.subtitle,
                message: (returned == nil ? ReconnectNotice.unconfirmed(node.title) : .returned(current.title)).text(strings)
            )
            return try toolJSON(payload)
        } catch {
            return toolError(strings.error(error))
        }
    }

    private func toolJSON<T: Encodable>(_ payload: T) throws -> [String: Any] {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(payload)
        let text = String(decoding: data, as: UTF8.self)
        return [
            "content": [
                ["type": "text", "text": text],
            ],
        ]
    }

    private func toolError(_ message: String) -> [String: Any] {
        [
            "content": [
                ["type": "text", "text": message],
            ],
            "isError": true,
        ]
    }

    private func encodeJSONRPCResult(id: Any, result: [String: Any]) -> Data? {
        encodeJSONObject([
            "jsonrpc": "2.0",
            "id": id,
            "result": result,
        ])
    }

    private func encodeJSONRPCError(id: Any, code: Int, message: String) -> Data? {
        encodeJSONObject([
            "jsonrpc": "2.0",
            "id": id,
            "error": [
                "code": code,
                "message": message,
            ],
        ])
    }

    private func encodeJSONObject(_ object: [String: Any]) -> Data? {
        do {
            return try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
        } catch {
            FileHandle.standardError.write(Data("USBviewHS MCP serialization error: \(error.localizedDescription)\n".utf8))
            return nil
        }
    }

    private static var toolDefinitions: [[String: Any]] {
        [
            [
                "name": "get_usb_topology",
                "description": "Capture the live macOS USB topology snapshot including controllers, ports, hubs, and connected devices.",
                "inputSchema": [
                    "type": "object",
                    "properties": [
                        "hide_unused_ports": [
                            "type": "boolean",
                            "description": "When true, prune empty USB ports and controllers with no connected devices or hubs.",
                        ],
                    ],
                    "additionalProperties": false,
                ],
            ],
            [
                "name": "find_usb_devices",
                "description": "Search connected USB devices and hubs by name, VID:PID, entry ID, vendor, serial number, storage BSD name, or network interface.",
                "inputSchema": [
                    "type": "object",
                    "properties": [
                        "query": [
                            "type": "string",
                            "description": "Case-insensitive search query.",
                        ],
                    ],
                    "required": ["query"],
                    "additionalProperties": false,
                ],
            ],
            [
                "name": "get_device_descriptors",
                "description": "Read live decoded USB configuration, interface, and endpoint descriptors for a connected USB device or hub by IORegistry entry ID.",
                "inputSchema": [
                    "type": "object",
                    "properties": [
                        "entry_id": [
                            "type": "string",
                            "description": "IORegistry entry ID of the USB device or hub.",
                        ],
                    ],
                    "required": ["entry_id"],
                    "additionalProperties": false,
                ],
            ],
            [
                "name": "reconnect_usb_device",
                "description": "Reset a connected USB device by IORegistry entry ID and wait for it to return on the same port. The status is reconnected (with the new entry_id) or unconfirmed. Hubs, exclusively owned devices, and drives with mounted volumes are refused. Requires both Agent access and MCP reconnect to be enabled in USBview HS Settings.",
                "inputSchema": [
                    "type": "object",
                    "properties": [
                        "entry_id": [
                            "type": "string",
                            "description": "IORegistry entry ID of the USB device to reset/reconnect.",
                        ],
                    ],
                    "required": ["entry_id"],
                    "additionalProperties": false,
                ],
            ],
        ]
    }
}

private struct TopologyPayload: Encodable {
    struct HubSummaryPayload: Encodable {
        let physicalCount: Int
        let logicalCount: Int
        let pairedIDs: [String]

        enum CodingKeys: String, CodingKey {
            case physicalCount = "physical_count"
            case logicalCount = "logical_count"
            case pairedIDs = "paired_ids"
        }
    }

    let schema: Int
    let hideUnusedPorts: Bool
    let controllerCount: Int
    let deviceCount: Int
    let hubs: HubSummaryPayload
    let controllers: [USBNode]

    enum CodingKeys: String, CodingKey {
        case schema
        case hideUnusedPorts = "hide_unused_ports"
        case controllerCount = "controller_count"
        case deviceCount = "device_count"
        case hubs
        case controllers
    }
}

private struct DeviceMatchPayload: Encodable {
    let id: String
    let kind: String
    let title: String
    let subtitle: String
    let fields: [Field]
    let reconnectBlockedReason: String?
    let storageBSDNames: [String]

    enum CodingKeys: String, CodingKey {
        case id, kind, title, subtitle, fields
        case reconnectBlockedReason = "reconnect_blocked_reason"
        case storageBSDNames = "storage_bsd_names"
    }
}

private struct FindDevicesPayload: Encodable {
    let query: String
    let count: Int
    let devices: [DeviceMatchPayload]
}

private struct DescriptorsPayload: Encodable {
    let entryID: String
    let title: String
    let subtitle: String
    let descriptors: String

    enum CodingKeys: String, CodingKey {
        case entryID = "entry_id"
        case title, subtitle, descriptors
    }
}

private struct ReconnectPayload: Encodable {
    let status: String
    let entryID: String
    let previousEntryID: String
    let title: String
    let subtitle: String
    let message: String

    enum CodingKeys: String, CodingKey {
        case status
        case entryID = "entry_id"
        case previousEntryID = "previous_entry_id"
        case title, subtitle, message
    }
}
