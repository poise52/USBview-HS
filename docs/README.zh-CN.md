# <img src="../assets/logo.png" alt="USBview HS" width="40" align="absmiddle"> USBview HS

[English](../README.md) · **简体中文** · [Русский](README.ru.md) · [فارسی](README.fa.md)

<a href="https://app.lava.top/553174570"><img src="../assets/support-lava.svg" alt="在 Lava.top 支持作者" height="36"></a>

USBview HS 是一款适用于 macOS 的 USB 检查工具。它可以展示设备如何通过端口和集线器连接，并支持直接从 USB 拓扑树中重新连接设备。

该应用由 SwiftUI 界面和 Haskell 命令行工具组成，两者从 macOS I/O Registry 读取同一套 USB 拓扑信息。界面默认以英文打开，可在 **Settings → Interface language** 中随时切换为 **English**、**简体中文**、**Русский** 或 **فارسی**。

![USBview HS 概览](../assets/zh-CN/overview.png)

## 在 Apple Silicon 上安装

在 macOS 15 或更高版本上，从 [GitHub Releases](https://github.com/poise52/USBview-HS/releases) 下载以 `-macos-arm64.zip` 结尾的压缩包，解压后将 `USBviewHS.app` 移动到「应用程序」文件夹。发布版本使用 ad-hoc 签名，未经过 Apple 公证。

如果 macOS 因无法验证开发者而阻止首次启动，请在终端中运行以下命令，然后重新打开 USBviewHS：

```sh
xattr -dr com.apple.quarantine "/Applications/USBviewHS.app"
```

## 构建与运行

需要 macOS 15 或更高版本、包含 macOS SDK 与 Swift 6 编译器的 Xcode、GHC、cabal-install 以及 Make。在仓库根目录运行：

```sh
make run
```

该命令会构建并打开 `build/USBviewHS.app`。应用包内包含 Haskell 可执行文件，并针对当前 Mac 的架构进行本地签名。若仅构建不启动，请运行 `make build`。如果 Xcode 安装在自定义路径，请将 `DEVELOPER_DIR` 设置为其 `Contents/Developer` 目录。

## 菜单栏与设置

点击 macOS 菜单栏中的 USB 接口图标即可查看已连接的设备，并可点击设备右侧的重新连接按钮进行重置（重置前会弹出确认提示）。点击面板底部的 **打开 USB 检查器** 即可打开主窗口。如需始终浮在其他窗口之上的面板，可点击侧边栏底部（或简洁模式工具栏中）的 **USB 迷你窗口**，它默认位于左上角且可自由拖动。

可通过侧边栏底部按钮（或简洁模式工具栏）、迷你窗口右上角齿轮图标或在应用激活时按 **⌘,** 打开 **设置**。你可以在其中切换界面语言（English、简体中文、Русский、فارسی）、隐藏菜单栏图标、在 **显示** 中开启 **简洁模式**（单栏视图，不显示拓扑树）或 **隐藏未使用的端口**（从树中省略空端口和空控制器），并将自动刷新间隔设为 1、2、5 或 10 秒。这些偏好设置会在下次启动时保留。

<p>
  <img src="../assets/zh-CN/mini-window.png" alt="USBview HS 迷你窗口" width="360">
  <img src="../assets/zh-CN/settings.png" alt="USBview HS 设置" width="360">
</p>

## 重新连接设备

在侧边栏或概览页中选择设备，点击 **重新连接…** 并确认。USBview HS 会请求 macOS 重置该设备，并反馈设备是否在同一端口重新上线。

![在 USBview HS 中重新连接 USB 设备的演示](../assets/zh-CN/reconnect-demo.gif)

如果存储设备仍有已挂载的宗卷，应用会拒绝重置，直到你在访达中将其推出。重置键盘、鼠标或网络适配器前，确认窗口会提示哪些功能将中断。

重新连接重置的是设备而非端口，端口供电不会断开。集线器、被驱动程序独占的设备，以及 macOS 未能枚举的设备（不会出现在拓扑树中）无法通过此方式重置。

## 查看 USB 拓扑树

| 选择项 | 可查看的信息 |
| --- | --- |
| 控制器或集线器 | 下级所有设备，包括嵌套集线器与空闲端口。当 IORegistry 将同一物理接口的 USB 2 与 USB 3 线路关联时，拓扑树会自动合并显示。 |
| 端口 | 工作与睡眠状态下的电流上限、各条线路的错误计数，以及可用的 USB-C 传输模式信息。 |
| 设备 | VID 与 PID、序列号、协商速度、当前配置、接口及驱动程序。点击 **配置描述符…** 可按需读取配置描述符、备用设置及端点详情。 |
| 以太网适配器或存储设备 | 适配器可查看 BSD 接口名称、MAC 地址、MTU 和链路状态；存储设备可查看介质与分区名称、容量和可写状态。具体字段取决于驱动程序。 |

支持按名称、制造商、`VID:PID`、序列号、BSD 名称或网络接口名搜索。按 **⌘R** 可手动刷新快照，或开启 **自动刷新**（默认每 2 秒一次）定期获取快照。连接日志会保留最近 200 条在快照之间检测到的设备连接和断开事件；如果在单次刷新间隔内完成插拔，可能不会被记录。

## 终端命令行用法

| 命令 | 输出 |
| --- | --- |
| `make tree` | 以缩进树形结构输出一次 USB 快照 |
| `make dump > topology.json` | 以 JSON 输出相同拓扑及属性（含可用的序列号） |
| `make watch` | 先输出初始拓扑树，随后持续输出带时间戳的连接/断开事件，按 Ctrl+C 退出 |
| `make descriptors` | 输出所有已连接设备与集线器的配置描述符 |

如需单独查看某一类别，可直接运行已构建应用内的可执行文件（无需打开图形界面）。输出使用设置中选择的界面语言；JSON 保留原始标签，请通过 `key` 匹配字段：

```sh
app=./build/USBviewHS.app/Contents/MacOS/USBviewHS
"$app" --help
"$app" --network
"$app" --storage
"$app" --details
```

## 配合 AI 代理使用 (MCP)

USBview HS 内置本地 stdio [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) 服务器，可让 AI 代理（Claude Code、Codex、Cursor、Claude Desktop）直接查看 USB 拓扑信息。

代理访问**默认关闭**。请在 **设置 → 代理访问 (MCP)** 中开启 **允许 MCP 访问**。通过 MCP 重置/重新连接设备由独立开关 **允许重新连接设备** 控制，同样默认关闭。

| 工具 | 说明 |
| --- | --- |
| `get_usb_topology` | 返回当前 USB 拓扑快照（控制器、集线器、端口及已连接设备） |
| `find_usb_devices` | 按名称、制造商、`VID:PID`、序列号、BSD 名称或网络接口搜索已连接的 USB 设备 |
| `get_device_descriptors` | 读取设备的配置描述符、备用设置及端点信息 |
| `reconnect_usb_device` | 重置 USB 设备并报告其是否恢复：`reconnected`（附新的 `entry_id`）或 `unconfirmed`（需先开启 **允许重新连接设备**） |

开启后，你可以直接在 **设置 → 代理访问 (MCP)** 中一键复制配置命令或配置提示词，也可以手动配置客户端：

**Claude Code：**

```sh
claude mcp add --scope user usbview-hs -- /Applications/USBviewHS.app/Contents/MacOS/USBviewHS mcp
```

**Codex：**

```sh
codex mcp add usbview-hs -- /Applications/USBviewHS.app/Contents/MacOS/USBviewHS mcp
```

**Cursor / Claude Desktop（通用 stdio MCP 客户端）：**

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

在终端中检查当前的代理访问与重新连接权限状态：

```sh
/Applications/USBviewHS.app/Contents/MacOS/USBviewHS agent status
```

## 开发与测试

[Cabal 清单](../usbview-hs.cabal) 定义了 Haskell 可执行文件、依赖项和拓扑测试套件。[Haskell 源码](../engine/) 负责读取 IOKit 并构建拓扑树；[Swift 源码](../app/) 负责展示快照、通过 IOUSBLib 读取配置描述符以及调用 `IOUSBHostDevice.reset()` 重新连接设备。

```sh
cabal build
cabal test
cabal run usbview-hs -- --dump-tree
cabal repl exe:usbview-hs
```

运行 `make test` 可同时验证两部分代码：它会运行 Haskell 拓扑测试与 Swift 测试、解码打包后可执行文件输出的实时快照，并校验应用签名。该命令不会重置任何硬件。如需在发布前验证真实的重新连接，请指定一个可以安全中断的设备：

```sh
make test-reconnect DEVICE=1234:ABCD
```

如需发布新版本，请推送形如 `v1.2.3` 的标签。GitHub Actions 会使用该标签作为应用版本号，运行 `make test`，并发布 Apple Silicon ZIP 压缩包及其 SHA-256 校验文件。

每次向 `main` 分支推送或提交指向 `main` 的 Pull Request 时，CI 也会自动运行 `make test`，可在对应 CI 运行页面的 **Artifacts** 中下载测试构建产物。若要为已有标签触发发布构建，请在 **Actions → Release for Apple Silicon → Run workflow** 中选择 `main` 并输入标签名。

## 支持项目

如果 USBview HS 对你有帮助，欢迎打赏支持项目持续开发（以及未来的 Apple Developer 公证构建）：

<a href="https://app.lava.top/553174570"><img src="../assets/support-lava.svg" alt="在 Lava.top 支持作者" height="40"></a>

## 许可证

USBview HS 基于 [MIT 许可证](../LICENSE) 发布。
