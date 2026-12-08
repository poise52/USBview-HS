export const SITE = {
  name: 'USBview HS',
  githubUrl: 'https://github.com/poise52/USBview-HS',
  releasesUrl: 'https://github.com/poise52/USBview-HS/releases',
  latestReleaseApiUrl: 'https://api.github.com/repos/poise52/USBview-HS/releases/latest',
  downloadUrl: 'https://github.com/poise52/USBview-HS/releases/latest',
  lavaTopUrl: 'https://app.lava.top/553174570',
  appPath: '/Applications/USBviewHS.app/Contents/MacOS/USBviewHS',
  quarantineCmd: 'xattr -dr com.apple.quarantine "/Applications/USBviewHS.app"',
  zipSize: '~5.8 MB',
  minMacOS: 'macOS 15+',
} as const

export const MCP_TABS = [
  {
    id: 'claude',
    label: 'Claude Code',
    code: `claude mcp add --scope user usbview-hs -- ${SITE.appPath} mcp`,
  },
  {
    id: 'codex',
    label: 'Codex',
    code: `codex mcp add usbview-hs -- ${SITE.appPath} mcp`,
  },
  {
    id: 'cursor',
    label: 'Cursor / Claude Desktop',
    code: `{
  "mcpServers": {
    "usbview-hs": {
      "command": "${SITE.appPath}",
      "args": ["mcp"]
    }
  }
}`,
  },
  {
    id: 'status',
    label: 'Terminal Check',
    code: `${SITE.appPath} agent status`,
  },
] as const

export const MCP_TOOLS = [
  { name: 'get_usb_topology', mode: 'read' as const },
  { name: 'find_usb_devices', mode: 'read' as const },
  { name: 'get_device_descriptors', mode: 'read' as const },
  { name: 'reconnect_usb_device', mode: 'opt-in' as const },
] as const

export const CLI_COMMANDS = [
  { cmd: 'make tree', descEn: 'Print an indented USB topology snapshot', descRu: 'Вывести дерево топологии USB' },
  { cmd: 'make dump > topology.json', descEn: 'Export full schema v2 topology as JSON', descRu: 'Экспортировать топологию (schema v2) в JSON' },
  { cmd: 'make watch', descEn: 'Stream live attach and detach events with timestamps', descRu: 'Отслеживать подключения и отключения в реальном времени' },
  { cmd: 'make descriptors', descEn: 'Decode configuration descriptors and polling rates', descRu: 'Прочитать дескрипторы конфигураций и частоты опроса' },
  { cmd: 'USBviewHS --storage', descEn: 'Inspect attached USB drives, BSD names, and writability', descRu: 'Показать накопители, BSD-имена и доступность записи' },
  { cmd: 'USBviewHS --network', descEn: 'Inspect USB Ethernet adapters, MAC, MTU, and link state', descRu: 'Показать USB Ethernet-адаптеры, MAC, MTU и линк' },
  { cmd: 'USBviewHS agent status', descEn: 'Check MCP agent access and reconnect permissions', descRu: 'Проверить статус доступа ИИ-агентов (MCP)' },
] as const
