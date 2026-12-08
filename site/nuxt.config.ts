import { execFileSync } from 'node:child_process'
import tailwindcss from '@tailwindcss/vite'

function detectReleaseTag(): string {
  if (process.env.NUXT_PUBLIC_RELEASE_TAG) {
    return process.env.NUXT_PUBLIC_RELEASE_TAG
  }
  try {
    const tags = execFileSync('git', ['tag', '--sort=-v:refname'], { encoding: 'utf8' })
      .split(/\r?\n/)
      .map((t) => t.trim())
    return tags.find((t) => /^v\d+\.\d+\.\d+$/.test(t)) ?? ''
  } catch {
    return ''
  }
}

export default defineNuxtConfig({
  compatibilityDate: '2025-03-01',
  future: {
    compatibilityVersion: 4,
  },
  devtools: { enabled: false },
  ssr: true,
  runtimeConfig: {
    public: {
      releaseTag: detectReleaseTag(),
    },
  },
  css: ['~/assets/css/main.css'],
  vite: {
    plugins: [tailwindcss()],
  },
  app: {
    baseURL: process.env.NUXT_APP_BASE_URL || '/',
    head: {
      htmlAttrs: { lang: 'en', class: 'dark' },
      title: 'USBview HS — Native macOS USB Inspector',
      meta: [
        { charset: 'utf-8' },
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        {
          name: 'description',
          content:
            'Open-source macOS 15+ USB inspector pairing a native SwiftUI app with a Haskell IORegistry engine, one-click device reconnect, and built-in MCP server.',
        },
        { name: 'theme-color', content: '#05041a' },
      ],
      link: [
        { rel: 'icon', type: 'image/png', href: `${process.env.NUXT_APP_BASE_URL || '/'}images/logo.png` },
        { rel: 'preconnect', href: 'https://fonts.googleapis.com' },
        { rel: 'preconnect', href: 'https://fonts.gstatic.com', crossorigin: '' },
        {
          rel: 'stylesheet',
          href: 'https://fonts.googleapis.com/css2?family=Instrument+Serif:ital@0;1&family=JetBrains+Mono:wght@400;500&family=Plus+Jakarta+Sans:wght@400;500;600;700&family=Space+Grotesk:wght@500;600;700&display=swap',
        },
      ],
    },
  },
  nitro: {
    prerender: {
      routes: ['/', '/docs', '/donate'],
    },
  },
})
