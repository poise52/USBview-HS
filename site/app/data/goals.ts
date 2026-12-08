export interface FundingGoal {
  id: string
  status: 'active' | 'planned'
  currentUsd: number
  targetUsd: number
  periodEn?: string
  periodRu?: string
  titleEn: string
  titleRu: string
  summaryEn: string
  summaryRu: string
  unlocksEn: string[]
  unlocksRu: string[]
}

export const FUNDING_GOALS: FundingGoal[] = [
  {
    id: 'apple-notarization',
    status: 'active',
    currentUsd: 0,
    targetUsd: 99,
    periodEn: '/ year',
    periodRu: '/ год',
    titleEn: 'Apple Developer Program & Notarization',
    titleRu: 'Подписка Apple Developer и нотаризация',
    summaryEn:
      'Enables Developer ID signing and Apple notarization so macOS opens USBview HS immediately without running xattr.',
    summaryRu:
      'Позволит подписывать релизы сертификатом Developer ID и проходить нотаризацию Apple, чтобы приложение открывалось сразу без команды xattr.',
    unlocksEn: [
      'Zero Gatekeeper quarantine warning on first launch',
      'Signed drag-to-Applications .dmg installer',
      'Eligibility for official Homebrew Cask submission',
    ],
    unlocksRu: [
      'Запуск без предупреждения Gatekeeper и снятия карантина',
      'Подписанный установщик .dmg с перетаскиванием в Applications',
      'Возможность попасть в официальный каталог Homebrew Cask',
    ],
  },
  {
    id: 'homebrew-and-dmg',
    status: 'planned',
    currentUsd: 0,
    targetUsd: 0,
    titleEn: 'Signed DMG & Homebrew Cask',
    titleRu: 'Подписанный DMG и Homebrew Cask',
    summaryEn:
      'Automated .dmg builds in GitHub Actions plus one-command updates via Homebrew once notarization is active.',
    summaryRu:
      'Автосборка .dmg в GitHub Actions и обновление одной командой через Homebrew после подключения нотаризации.',
    unlocksEn: [
      'brew install --cask usbview-hs',
      'Direct .dmg download from this site',
    ],
    unlocksRu: [
      'brew install --cask usbview-hs',
      'Прямое скачивание .dmg прямо с этого сайта',
    ],
  },
]
