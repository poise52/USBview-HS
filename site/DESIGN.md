# USBview HS — Web Design System (`DESIGN.md`)

## 1. Discovery & Strategy
- **Artifact:** Product landing page, documentation hub (`/docs`), and funding redirect (`/donate`) for **USBview HS** (native macOS 15+ SwiftUI + Haskell USB inspector).
- **Audience:** macOS power users, hardware/embedded engineers, mechanical keyboard enthusiasts, and developers using local AI agents (MCP).
- **Brand adjectives:** Precise, hardware-honest, restrained, tactile, editorial.
- **Aesthetic essence:** `shadcn precision × Nous/Hermes dark editorial`.
- **Signature move:** Real anonymized macOS SwiftUI app views framed in crisp hairline hardware chrome alongside moody editorial hardware artwork, paired with an interactive MCP setup switcher and a transparent Apple Developer notarization goal tracker.

## 2. Typography
- **Display:** `Instrument Serif` (selective editorial emphasis) / `Space Grotesk` (structural headings, tight tracking `-0.025em`).
- **Body:** `Plus Jakarta Sans` (clean legibility, `15px–16px` base, `1.6` line-height).
- **Monospace:** `JetBrains Mono` (CLI flags, VID:PID, JSON, MCP commands, `tabular-nums` for metrics & goal counters).
- **Scale (1.25 ratio, 16px base):** `12px` (micro/mono), `14px` (ui/caption), `16px` (body), `20px` (card title), `28px` (section), `44px–56px` (hero).

## 3. Color System (OKLCH, 60-30-10)
### Dark Mode (default)
- `--bg`: `oklch(0.13 0.006 285)` (near-black obsidian, not pure `#000`)
- `--surface`: `oklch(0.17 0.008 285)` (elevated card surface via lightness)
- `--surface-2`: `oklch(0.21 0.01 285)` (subtle recessed/hover surface)
- `--fg`: `oklch(0.96 0.005 285)` (off-white primary text)
- `--muted`: `oklch(0.68 0.012 285)` (secondary text, AA contrast)
- `--border`: `oklch(0.27 0.012 285)` (crisp 1px hairline border)
- `--accent`: `oklch(0.66 0.19 302)` (USBview HS violet, used sparingly on primary CTA, active tab, progress fill)
- `--accent-fg`: `oklch(0.98 0.005 302)`
- `--success`: `oklch(0.72 0.15 155)`
- `--warning`: `oklch(0.78 0.14 75)`

### Light Mode
- `--bg`: `oklch(0.985 0.003 285)`
- `--surface`: `oklch(1.0 0 0)`
- `--surface-2`: `oklch(0.955 0.005 285)`
- `--fg`: `oklch(0.16 0.008 285)`
- `--muted`: `oklch(0.46 0.012 285)`
- `--border`: `oklch(0.89 0.008 285)`
- `--accent`: `oklch(0.54 0.21 302)`
- `--accent-fg`: `oklch(0.99 0.003 302)`

## 4. Spacing, Radius & Elevation
- **Spacing base:** `4px`; tight within groups (`8px–12px`), generous between sections (`80px–112px`).
- **Radius:** Max two values — `8px` (`--radius-sm` for buttons, badges, inputs) and `12px` (`--radius-md` for cards, code blocks, window frames).
- **Elevation:** Defined 1px hairline borders only (never stack borders with diffuse drop shadows on cards).

## 5. Craft & Accessibility Rules
- Zero gradient text on headings, zero decorative radial spotlight blobs, zero pulsing fake live dots.
- Motion: `150ms–220ms ease-out` on `transform`/`opacity` only, respecting `prefers-reduced-motion`.
- Full keyboard focus rings (`outline: 2px solid var(--accent); outline-offset: 2px`), `>= 24px` interactive hit targets, semantic landmarks (`header`, `main`, `nav`, `footer`).
