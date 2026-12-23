export type SiteLocale = 'en' | 'ru'

export const COPY = {
  en: {
    nav: {
      overview: 'Overview',
      mcp: 'MCP',
      goals: 'Goals',
      docs: 'Docs',
      support: 'Support',
      download: 'Download',
    },
    hero: {
      eyebrow: 'macOS 15+ · Apple Silicon · SwiftUI + Haskell',
      titleStart: 'Inspect every USB lane,',
      titleEmphasis: 'without crawling under the desk.',
      subtitle:
        'A native macOS USB inspector backed by a Haskell IORegistry engine. Explore live bus topology, read configuration descriptors, reset frozen peripherals in one click, or connect local AI agents over MCP.',
      downloadCta: 'Download',
      githubCta: 'View on GitHub',
      docsCta: 'Read Docs',
      metaZip: '~5.8 MB zip · MIT License · Free & Open Source',
      quarantineLabel: 'First launch (ad-hoc signed):',
    },
    showcase: {
      eyebrow: 'Interface',
      title: 'Built for clarity at every zoom level',
      subtitle:
        'Use the full topology tree when debugging hubs and ports, hide empty lanes, or switch to a single-column overview in Settings.',
      tabs: {
        overview: {
          label: 'Full Topology',
          caption: 'All xHCI controllers, merged USB 2/3 companion ports, and paired physical USB 3 hubs.',
        },
        pruned: {
          label: 'Hide Unused Ports',
          caption: 'Opt-in setting that strips idle controllers and empty hub ports from the sidebar tree.',
        },
        simple: {
          label: 'Simple Mode',
          caption: 'Single-column Overview without the topology sidebar, with search and quick controls in the toolbar.',
        },
        device: {
          label: 'Device Details',
          caption: 'VID:PID, negotiated speed, drivers, storage/network fields, descriptors, and safe Reconnect.',
        },
      },
    },
    features: {
      eyebrow: 'Capabilities',
      title: 'Hardware-level truth, zero Electron bloat',
      items: [
        {
          tag: '01 · IORegistry',
          title: 'Live USB Topology & Pairing',
          body: 'Reads macOS IOKit directly via a compiled Haskell CLI engine. Merges USB 2.0 and USB 3.x companion lanes and recognizes dual-bus physical hubs.',
        },
        {
          tag: '02 · IOUSBHostDevice',
          title: 'Safe One-Click Reconnect',
          body: 'Resets a stuck keyboard, mic, or dongle via IOUSBHostDevice.reset() from the main window or menu bar. Blocks hubs/owned drivers and warns before resetting mounted BSD disks.',
        },
        {
          tag: '03 · IOUSBLib',
          title: 'Descriptors & Polling Rates',
          body: 'Decodes live configuration descriptors on demand: alternate settings, endpoints, actual Interrupt/Isochronous polling rates in µs/ms & Hz, high-bandwidth packets, and bMaxPower in mA.',
        },
        {
          tag: '04 · Port Telemetry',
          title: 'Power Limits & Link Counters',
          body: 'Inspect wake/sleep current limits, overcurrent events, link errors, enumeration/address failures, and catch silent drops in the 200-event Connection Log or --watch.',
        },
        {
          tag: '05 · Menu Bar',
          title: 'Menu Bar Popover & Mini Window',
          body: 'Keep an always-on-top floating mini window or quick menu bar list for instant reconnects without leaving your editor or terminal.',
        },
        {
          tag: '06 · Four Locales',
          title: 'English, 中文, Русский, فارسی',
          body: 'Instant runtime language switching in Settings, including full right-to-left (RTL) layout support for Persian.',
        },
      ],
    },
    mcp: {
      eyebrow: 'AI Agent Access',
      title: 'Connect Claude Code, Codex, or Cursor over MCP',
      subtitle:
        'USBview HS ships with a zero-dependency stdio MCP server inside the app bundle. Off by default in Settings → Agent access (MCP), with a separate opt-in toggle for device reconnect.',
      toolsHeading: 'Exposed MCP tools',
      readBadge: 'read-only',
      optInBadge: 'separate opt-in',
      note: 'Tip: Enable Agent access in Settings → Agent access (MCP) to copy commands with your real app path and a ready-to-paste setup prompt.',
    },
    goals: {
      eyebrow: 'Funding Goals',
      title: 'Support independent macOS tooling',
      subtitle:
        'USBview HS is free and MIT-licensed. Contributions go directly toward Apple Developer notarization so everyone can install signed .dmg builds with zero terminal commands.',
      activeBadge: 'Active goal',
      plannedBadge: 'Up next',
      raisedLabel: 'raised',
      goalLabel: 'goal',
      supportCta: 'Support on Lava.top',
      redirectNote: 'Redirects directly to Lava.top · Any tip helps',
      unlocksHeading: 'What this unlocks',
    },
    docs: {
      title: 'Documentation',
      subtitle: 'Installation, display settings, safe reconnect, MCP agent access, and CLI reference.',
      tocTitle: 'On this page',
      sections: [
        { id: 'install', label: 'Installation & Gatekeeper' },
        { id: 'modes', label: 'Display Modes' },
        { id: 'reconnect', label: 'Device Reconnect & Safety' },
        { id: 'mcp', label: 'AI Agent Access (MCP)' },
        { id: 'cli', label: 'Terminal CLI Reference' },
        { id: 'build', label: 'Building from Source' },
        { id: 'faq', label: 'FAQ' },
      ],
      install: {
        heading: 'Installation & Gatekeeper',
        p1: 'Download the latest Apple Silicon archive from GitHub Releases, unzip it, and move USBviewHS.app into /Applications. Requires macOS 15 (Sequoia) or newer.',
        p2: 'Release builds are currently ad-hoc signed (not notarized by Apple). If macOS warns that the developer cannot be verified on first launch, clear the quarantine attribute once:',
      },
      modes: {
        heading: 'Display Modes',
        p1: 'Open Settings (⌘,) → Display to customize how the window looks. Both options are off by default:',
        items: [
          'Simple mode — collapses the topology sidebar into a single-column Overview with toolbar search, Back navigation (⌘[), Mini window, and Settings shortcuts.',
          'Hide unused ports — omits empty ports (including empty USB 2.1 / USB 3.1 hub slots) and idle controllers from the USB tree.',
        ],
      },
      reconnect: {
        heading: 'Device Reconnect & Safety',
        p1: 'Select a peripheral in the main window or click the reconnect icon in the menu bar / mini window. USBview HS calls IOUSBHostDevice.reset() and monitors the bus until the device reappears on the same port.',
        warning:
          'Never reconnect an external drive while writing files. Eject its volumes in Finder first — USBview HS refuses to reset a drive while its volumes are mounted, and does not reset hubs or devices held by an exclusive driver. Port power stays on during a reset.',
      },
      mcp: {
        heading: 'AI Agent Access (MCP)',
        p1: 'Enable Settings → Agent access (MCP) → Allow MCP access to let local AI agents query live USB topology, search devices, and decode configuration descriptors over stdio.',
        p2: 'Device resets via reconnect_usb_device require a second explicit toggle (Allow device reconnect). When disabled, MCP clients still connect cleanly to initialize and tools/list, and tools/call returns an explanatory error.',
      },
      cli: {
        heading: 'Terminal CLI Reference',
        p1: 'Every inspection mode works headlessly from the terminal using either Makefile targets or the executable inside USBviewHS.app:',
      },
      build: {
        heading: 'Building from Source',
        p1: 'Requires macOS 15+, Xcode (macOS SDK + Swift 6), GHC 9.10, cabal-install, and Make:',
      },
      faq: {
        heading: 'FAQ',
        items: [
          {
            q: 'Why does one physical USB 3 hub appear as both USB2.1 Hub and USB3.1 Hub?',
            a: 'USB 3.x hardware runs two independent electrical buses (USB 2.0 and SuperSpeed USB 3.x) inside one cable. macOS exposes both logical hubs; USBview HS pairs them in Overview and lets you hide empty slots via Settings → Display → Hide unused ports.',
          },
          {
            q: 'Where are port link errors and overcurrent counters shown?',
            a: 'Select the upstream Port node directly above your device in the USB topology tree (root Mac ports report the most telemetry from IORegistry).',
          },
          {
            q: 'Why Haskell + SwiftUI?',
            a: 'Modeling recursive IORegistry trees, merging companion ports, and unit-testing pure topology transformations in Haskell is fast and reliable, while SwiftUI delivers a native macOS UI.',
          },
        ],
      },
    },
    donate: {
      title: 'Redirecting to Lava.top…',
      subtitle: 'Thank you for supporting USBview HS! If you are not redirected automatically, use the button below.',
      button: 'Open Lava.top',
      back: 'Back to USBview HS',
    },
    footer: {
      tagline: 'Native macOS USB inspector · SwiftUI + Haskell · MIT License',
      releases: 'Releases',
      docs: 'Docs',
      support: 'Support on Lava.top',
    },
  },
  ru: {
    nav: {
      overview: 'Обзор',
      mcp: 'MCP',
      goals: 'Цели',
      docs: 'Документация',
      support: 'Поддержать',
      download: 'Скачать',
    },
    hero: {
      eyebrow: 'macOS 15+ · Apple Silicon · SwiftUI + Haskell',
      titleStart: 'Вся топология USB под рукой,',
      titleEmphasis: 'без перетыкания проводов под столом.',
      subtitle:
        'Нативный инспектор USB для macOS с движком на Haskell, читающим IORegistry напрямую. Смотрите дерево шин, декодируйте дескрипторы, переподключайте зависшие устройства в один клик и подключайте ИИ-агентов по MCP.',
      downloadCta: 'Скачать',
      githubCta: 'GitHub',
      docsCta: 'Документация',
      metaZip: '~5.8 МБ zip · Лицензия MIT · Бесплатно и Open Source',
      quarantineLabel: 'Первый запуск (ad-hoc подпись):',
    },
    showcase: {
      eyebrow: 'Интерфейс',
      title: 'Понятно на любом уровне детализации',
      subtitle:
        'Используйте полное дерево для отладки хабов и портов, скрывайте пустые линии или включайте одноколоночный простой режим в Настройках.',
      tabs: {
        overview: {
          label: 'Полная топология',
          caption: 'Все контроллеры xHCI, объединённые линии USB 2/3 и распознавание парных USB 3 хабов.',
        },
        pruned: {
          label: 'Без пустых портов',
          caption: 'Опция в Настройках убирает пустые порты хабов и незанятые контроллеры из дерева.',
        },
        simple: {
          label: 'Простой режим',
          caption: 'Одна колонка с обзором устройств без боковой панели, поиск и настройки прямо в тулбаре.',
        },
        device: {
          label: 'Карточка устройства',
          caption: 'VID:PID, скорость, драйверы, накопители и сеть, дескрипторы и безопасный Reconnect.',
        },
      },
    },
    features: {
      eyebrow: 'Возможности',
      title: 'Честная диагностика железа без Electron',
      items: [
        {
          tag: '01 · IORegistry',
          title: 'Живое дерево USB и парные хабы',
          body: 'Читает macOS IOKit напрямую через скомпилированный движок на Haskell. Объединяет линии USB 2.0 и USB 3.x одного разъёма и корректно считает физические хабы.',
        },
        {
          tag: '02 · IOUSBHostDevice',
          title: 'Безопасный Reconnect в один клик',
          body: 'Сбрасывает зависшую клавиатуру, микрофон или донгл через IOUSBHostDevice.reset() из окна или меню-бара. Блокирует хабы/эксклюзивные драйверы и предупреждает о BSD-дисках.',
        },
        {
          tag: '03 · IOUSBLib',
          title: 'Дескрипторы и частота опроса',
          body: 'Декодирует конфигурации по запросу: интерфейсы, конечные точки, реальный polling rate (Interrupt/Isochronous) в мкс/мс и Гц, пакеты и bMaxPower в мА.',
        },
        {
          tag: '04 · Телеметрия портов',
          title: 'Лимиты тока и счётчики ошибок',
          body: 'Показывает лимиты питания при работе и во сне, перегрузки по току, ошибки линии и перечисления, а также ловит отвалы в журнале (200 событий) и --watch.',
        },
        {
          tag: '05 · Меню-бар',
          title: 'Меню-бар и плавающее мини-окно',
          body: 'Быстрый список устройств прямо в строке меню или поверх всех окон — переподключайте периферию, не отвлекаясь от работы.',
        },
        {
          tag: '06 · 4 языка',
          title: 'English, 中文, Русский, فارسی',
          body: 'Мгновенное переключение языка в Настройках без перезапуска, включая полную поддержку RTL для персидского.',
        },
      ],
    },
    mcp: {
      eyebrow: 'Доступ для ИИ-агентов',
      title: 'Подключайте Claude Code, Codex или Cursor по MCP',
      subtitle:
        'Внутри бандла встроен stdio MCP-сервер без внешних зависимостей. По умолчанию он выключен в Настройки → Доступ агентов (MCP), а переподключение устройств защищено отдельным тумблером.',
      toolsHeading: 'Инструменты MCP',
      readBadge: 'только чтение',
      optInBadge: 'отдельный тумблер',
      note: 'Совет: включите доступ в Настройки → Доступ агентов (MCP), чтобы в один клик скопировать команды с реальным путём к приложению и готовый промпт настройки.',
    },
    goals: {
      eyebrow: 'Цели проекта',
      title: 'Поддержите развитие USBview HS',
      subtitle:
        'Приложение бесплатно и открыто под лицензией MIT. Поддержка идёт на подписку Apple Developer для нотаризации сборок, чтобы каждый мог ставить подписанный .dmg без команд в терминале.',
      activeBadge: 'Текущая цель',
      plannedBadge: 'Далее в планах',
      raisedLabel: 'собрано',
      goalLabel: 'цель',
      supportCta: 'Поддержать на Lava.top',
      redirectNote: 'Прямой переход на Lava.top · Любая сумма помогает',
      unlocksHeading: 'Что это откроет',
    },
    docs: {
      title: 'Документация',
      subtitle: 'Установка, режимы отображения, безопасный Reconnect, MCP для ИИ-агентов и CLI.',
      tocTitle: 'На этой странице',
      sections: [
        { id: 'install', label: 'Установка и Gatekeeper' },
        { id: 'modes', label: 'Режимы отображения' },
        { id: 'reconnect', label: 'Переподключение и безопасность' },
        { id: 'mcp', label: 'Доступ агентов (MCP)' },
        { id: 'cli', label: 'Команды терминала (CLI)' },
        { id: 'build', label: 'Сборка из исходников' },
        { id: 'faq', label: 'Частые вопросы' },
      ],
      install: {
        heading: 'Установка и Gatekeeper',
        p1: 'Скачайте последний архив для Apple Silicon из GitHub Releases, распакуйте и перенесите USBviewHS.app в папку «Программы» (/Applications). Требуется macOS 15 или новее.',
        p2: 'Сейчас релизы подписываются локальной ad-hoc подписью (без нотаризации Apple). Если при первом запуске macOS блокирует приложение, выполните один раз в Терминале:',
      },
      modes: {
        heading: 'Режимы отображения',
        p1: 'Откройте Настройки (⌘,) → Отображение, чтобы настроить интерфейс под себя. Обе опции выключены по умолчанию:',
        items: [
          'Простой режим — убирает боковую панель топологии и оставляет одну колонку Обзора с поиском, кнопкой Назад (⌘[), Мини-окном и Настройками в тулбаре.',
          'Скрывать неиспользуемые порты — убирает из дерева пустые порты (включая свободные слоты USB 2.1 / USB 3.1 хабов) и пустые контроллеры.',
        ],
      },
      reconnect: {
        heading: 'Переподключение и безопасность',
        p1: 'Выберите устройство в главном окне или нажмите иконку переподключения в меню-баре / мини-окне. USBview HS вызывает IOUSBHostDevice.reset() и отслеживает возврат устройства на том же порту.',
        warning:
          'Не переподключайте внешний накопитель во время записи файлов. Сначала извлеките тома в Finder — приложение не сбросит накопитель, пока его тома смонтированы, а также блокирует сброс хабов и устройств с эксклюзивным драйвером. Питание порта при сбросе не отключается.',
      },
      mcp: {
        heading: 'Доступ агентов (MCP)',
        p1: 'Включите Настройки → Доступ агентов (MCP) → Разрешить доступ по MCP, чтобы локальные ИИ-агенты могли читать живую топологию USB, искать устройства и декодировать дескрипторы по stdio.',
        p2: 'Сброс устройств через reconnect_usb_device требует отдельного тумблера (Разрешить переподключение устройств). Когда доступ выключен, MCP-клиент подключается штатно, а вызов инструмента возвращает понятную подсказку.',
      },
      cli: {
        heading: 'Команды терминала (CLI)',
        p1: 'Все режимы инспекции работают в терминале без открытия графического окна — через Makefile или напрямую через бинарник внутри USBviewHS.app:',
      },
      build: {
        heading: 'Сборка из исходников',
        p1: 'Понадобятся macOS 15+, Xcode (macOS SDK + Swift 6), GHC 9.10, cabal-install и Make:',
      },
      faq: {
        heading: 'Частые вопросы',
        items: [
          {
            q: 'Почему один физический USB 3 хаб отображается как USB2.1 Hub и USB3.1 Hub?',
            a: 'Внутри USB 3.x идут две независимые шины (USB 2.0 и SuperSpeed USB 3.x), и macOS всегда показывает два логических хаба. USBview HS объединяет их в счётчике Обзора и позволяет скрыть пустые слоты в Настройки → Отображение → Скрывать неиспользуемые порты.',
          },
          {
            q: 'Где смотреть ошибки линии и перегрузки по току?',
            a: 'Выберите в дереве узел Порта непосредственно над устройством (корневые порты Mac отдают больше всего счётчиков из IORegistry).',
          },
          {
            q: 'Почему Haskell + SwiftUI?',
            a: 'Моделировать рекурсивное дерево IORegistry, сливать линии портов и покрывать чистую логику тестами на Haskell удобно и надёжно, а SwiftUI даёт лёгкий нативный интерфейс macOS.',
          },
        ],
      },
    },
    donate: {
      title: 'Перенаправляем на Lava.top…',
      subtitle: 'Спасибо за поддержку USBview HS! Если переход не сработал автоматически, нажмите кнопку ниже.',
      button: 'Открыть Lava.top',
      back: 'Вернуться на сайт',
    },
    footer: {
      tagline: 'Нативный инспектор USB для macOS · SwiftUI + Haskell · Лицензия MIT',
      releases: 'Релизы',
      docs: 'Документация',
      support: 'Поддержать на Lava.top',
    },
  },
} as const
