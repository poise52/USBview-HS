# <img src="assets/logo.png" alt="USBview HS" width="40" align="absmiddle"> USBview HS

**English** · [简体中文](docs/README.zh-CN.md) · [Русский](docs/README.ru.md) · [فارسی](docs/README.fa.md)

<a href="https://app.lava.top/553174570"><img src="assets/support-lava.svg" alt="Support on Lava.top" height="36"></a>

USBview HS is a USB inspector for macOS. It shows how devices connect through ports and hubs and lets you reconnect a device from the USB tree.

The app pairs a SwiftUI window with a Haskell command-line tool. Both read the same USB topology from the macOS I/O Registry. The interface opens in English by default. Choose **English**, **简体中文**, **Русский**, or **فارسی** in **Settings → Interface language** to switch immediately.

![USBview HS overview](assets/overview.png)

## Install on Apple Silicon

On macOS 15 or later, download the archive ending in `-macos-arm64.zip` from [GitHub Releases](https://github.com/poise52/USBview-HS/releases), unzip it, and move `USBviewHS.app` to Applications. Release builds use an ad hoc signature and are not notarized by Apple.

If macOS blocks the first launch because it cannot verify the developer, run this command in Terminal, then open USBviewHS again:

```sh
xattr -dr com.apple.quarantine "/Applications/USBviewHS.app"
```

## Build and launch

You need macOS 15 or later, Xcode with the macOS SDK and a Swift 6 compiler, GHC, cabal-install, and Make. From the repository root, run

```sh
make run
```

This builds and opens `build/USBviewHS.app`. The bundle includes the Haskell executable and is signed locally for the architecture of the Mac that built it. Use `make build` to build the bundle on its own. If Xcode is installed in a custom location, set `DEVELOPER_DIR` to its `Contents/Developer` directory.

## Menu bar and settings

Click the USB connector in the macOS menu bar to see connected devices, and use the reconnect button beside a device to reset it (confirmation is required). Use **Open USB inspector** at the bottom of the panel to open the main window. For a panel that stays above other windows, choose **USB mini window** at the bottom of the sidebar (or from the toolbar in simple mode). It opens in the upper-left corner and can be moved.

Open **Settings** from the bottom of the sidebar (or from the toolbar in simple mode), from the gear in the compact panel, or with **⌘,** while USBview HS is active. You can switch languages (English, 简体中文, Русский, فارسی), hide the menu bar icon, enable **Simple mode** (single column without the topology tree) or **Hide unused ports** (omit empty ports and controllers from the tree) under **Display**, and set auto-refresh to 1, 2, 5, or 10 seconds. These preferences carry over to the next launch.

<p>
  <img src="assets/mini-window.png" alt="USBview HS mini window" width="360">
  <img src="assets/settings.png" alt="USBview HS settings" width="360">
</p>

## Reconnect a device

Select the device in the sidebar or overview, click **Reconnect…**, and confirm. USBview HS asks macOS to reset the device and reports whether it reappears on the same port.

![Reconnecting a USB device in USBview HS](assets/reconnect-demo.gif)

A drive with mounted volumes is refused until you eject them in Finder. Before resetting a keyboard, mouse, or network adapter, the confirmation tells you what will stop working.

Reconnect resets a device, not the port: port power stays on. Hubs, devices held by an exclusive driver, and devices that macOS never enumerated (they are missing from the tree) cannot be reset this way.

## Inspect the USB tree

| Select | What you can see |
| --- | --- |
| Controller or hub | The devices below it, including nested hubs and empty ports. The tree groups the USB 2 and USB 3 sides of a connector when the registry links them. |
| Port | Current limits while awake and asleep, per-link error counters, and USB-C transport information when available. |
| Device | Vendor and product IDs, serial number, negotiated speed, active configuration, interfaces, and drivers. **Configuration descriptors…** reads configuration descriptors on demand, including alternate settings and endpoints. |
| Ethernet adapter or drive | BSD interface name, MAC address, MTU, and link state for adapters. Media and partition names, sizes, and write capability for drives. Available fields depend on the driver. |

Search by name, manufacturer, `VID:PID`, serial number, BSD name, or network interface. Press **⌘R** to take a new snapshot, or enable **Auto-refresh** to take snapshots periodically (every two seconds by default). The log keeps the last 200 attach and detach events observed between snapshots. A device attached and removed within one interval may go unrecorded.

## Use from the terminal

| Command | Output |
| --- | --- |
| `make tree` | One snapshot as an indented USB tree |
| `make dump > topology.json` | The same topology and its properties as JSON, including serial numbers when available |
| `make watch` | The initial tree, then timestamped attach and detach events until you press Ctrl+C |
| `make descriptors` | Configuration descriptors for connected devices and hubs |

To inspect one category, run the executable inside the built app. Each command works without opening a window and prints in the interface language chosen in Settings. JSON keeps the source labels, so match fields by `key`.

```sh
app=./build/USBviewHS.app/Contents/MacOS/USBviewHS
"$app" --help
"$app" --network
"$app" --storage
"$app" --details
```

## Use with an AI agent (MCP)

USBview HS includes a local stdio [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) server so AI agents (Claude Code, Codex, Cursor, Claude Desktop) can inspect your USB topology directly.

Agent access is **off by default**. Enable it in **Settings → Agent access (MCP)** (turning on **Allow MCP access**). Device reset/reconnect via MCP is controlled by a separate opt-in toggle (**Allow device reconnect**), also off by default.

| Tool | Description |
| --- | --- |
| `get_usb_topology` | Return the current USB topology snapshot (controllers, hubs, ports, and connected devices) |
| `find_usb_devices` | Search connected USB devices by name, manufacturer, `VID:PID`, serial number, BSD name, or interface |
| `get_device_descriptors` | Read configuration descriptors, alternate settings, and endpoints for a device |
| `reconnect_usb_device` | Reset a USB device and report whether it returned: `reconnected` with the new `entry_id`, or `unconfirmed` (requires **Allow device reconnect** to be enabled) |

Once enabled, you can copy ready-to-use setup commands (or a setup prompt) directly from **Settings → Agent access (MCP)**, or configure your client manually:

**Claude Code:**

```sh
claude mcp add --scope user usbview-hs -- /Applications/USBviewHS.app/Contents/MacOS/USBviewHS mcp
```

**Codex:**

```sh
codex mcp add usbview-hs -- /Applications/USBviewHS.app/Contents/MacOS/USBviewHS mcp
```

**Cursor / Claude Desktop (generic stdio MCP client):**

```json
{
  "mcpServers": {
    "usbview-hs": {
      "command": "/Applications/USBviewHS.app/Contents/MacOS/USBviewHS",
      "args": ["mcp"]
    }
  }
}
```

Check whether agent access and reconnect permissions are currently enabled from the terminal:

```sh
/Applications/USBviewHS.app/Contents/MacOS/USBviewHS agent status
```

## Development

The [Cabal manifest](usbview-hs.cabal) defines the Haskell executable, dependencies, and topology tests. The [Haskell source](engine/) reads IOKit and builds the tree. The [Swift source](app/) displays snapshots, reads configuration descriptors through IOUSBLib, and reconnects devices through `IOUSBHostDevice.reset()`.

```sh
cabal build
cabal test
cabal run usbview-hs -- --dump-tree
cabal repl exe:usbview-hs
```

Run `make test` to check both languages together. It runs the topology and Swift tests, decodes a live snapshot from the bundled executable, and verifies the app signature. It never resets hardware. To check a real reconnect before a release, pick a device that is safe to interrupt:

```sh
make test-reconnect DEVICE=1234:ABCD
```

To publish a release, push a tag in the form `v1.2.3`. GitHub Actions uses the tag for the app version, runs `make test`, and publishes the Apple Silicon ZIP and its SHA-256 checksum.

Every push to `main` and every pull request targeting it also runs `make test`. Download the tested app from the CI run’s **Artifacts** section. To build a release for an existing tag, open **Actions → Release for Apple Silicon → Run workflow**, select `main`, and enter the tag.

## Support

If USBview HS saves you time, you can leave a tip to support further development (and help fund an Apple Developer account for notarized releases):

<a href="https://app.lava.top/553174570"><img src="assets/support-lava.svg" alt="Support on Lava.top" height="40"></a>

## License

USBview HS is distributed under the [MIT License](LICENSE).
