<script setup lang="ts">
import { Github, Heart } from 'lucide-vue-next'
import { SITE } from '~/data/site'

const { locale, t, toggleLocale } = useSiteLocale()
const release = useLatestRelease()
const route = useRoute()
const baseURL = useRuntimeConfig().app.baseURL
</script>

<template>
  <header
    class="sticky top-0 z-40 border-b backdrop-blur-md"
    style="background-color: color-mix(in srgb, var(--bg) 82%, transparent); border-color: var(--border);"
  >
    <div class="mx-auto flex h-14 max-w-6xl items-center justify-between gap-4 px-4 sm:px-6">
      <NuxtLink to="/" class="flex items-center gap-2.5 text-sm font-semibold tracking-tight">
        <img :src="`${baseURL}images/logo.png`" alt="USBview HS" class="h-7 w-7 rounded-md ring-1 ring-white/10" width="28" height="28">
        <span class="font-display text-[15px] tracking-tight">{{ SITE.name }}</span>
        <span
          class="hidden rounded-md border px-1.5 py-0.5 font-mono-code text-[10px] tracking-wide sm:inline-block"
          style="border-color: var(--border); background-color: var(--surface); color: var(--muted);"
        >
          {{ release.tag }}
        </span>
      </NuxtLink>

      <nav class="hidden items-center gap-7 text-[13px] font-medium md:flex" aria-label="Main navigation">
        <NuxtLink
          to="/#showcase"
          class="nav-link"
          :class="{ 'nav-link-active': route.path === '/' }"
        >
          {{ t.nav.overview }}
        </NuxtLink>
        <NuxtLink to="/#mcp" class="nav-link">
          {{ t.nav.mcp }}
        </NuxtLink>
        <NuxtLink to="/#goals" class="nav-link">
          {{ t.nav.goals }}
        </NuxtLink>
        <NuxtLink
          to="/docs"
          class="nav-link"
          :class="{ 'nav-link-active': route.path === '/docs' }"
        >
          {{ t.nav.docs }}
        </NuxtLink>
      </nav>

      <div class="flex items-center gap-1.5">
        <button
          type="button"
          class="btn-secondary inline-flex h-8 items-center justify-center rounded-md px-2.5 font-mono-code text-[11px] font-medium"
          :aria-label="locale === 'en' ? 'Switch language to Russian' : 'Переключить язык на английский'"
          @click="toggleLocale"
        >
          {{ locale === 'en' ? 'EN' : 'RU' }}
        </button>

        <a
          :href="SITE.githubUrl"
          target="_blank"
          rel="noopener noreferrer"
          class="btn-secondary hidden h-8 w-8 items-center justify-center rounded-md sm:inline-flex"
          aria-label="GitHub"
        >
          <Github class="h-3.5 w-3.5" :stroke-width="1.75" />
        </a>

        <a
          :href="SITE.lavaTopUrl"
          target="_blank"
          rel="noopener noreferrer"
          class="btn-primary ml-1 inline-flex h-8 items-center gap-1.5 rounded-md px-3 text-xs font-semibold"
        >
          <Heart class="h-3.5 w-3.5 fill-current" :stroke-width="1.75" />
          <span>{{ t.nav.support }}</span>
        </a>
      </div>
    </div>
  </header>
</template>
