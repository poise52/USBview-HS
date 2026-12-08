<script setup lang="ts">
import { SITE } from '~/data/site'

const { t } = useSiteLocale()
</script>

<template>
  <footer class="border-t" style="border-color: var(--border);">
    <div class="mx-auto flex max-w-6xl flex-col items-start justify-between gap-4 px-4 py-8 text-xs sm:flex-row sm:items-center sm:px-6" style="color: var(--muted);">
      <div class="flex items-center gap-3">
        <span class="font-mono-code text-[11px] uppercase tracking-wider" style="color: var(--fg);">{{ SITE.name }}</span>
        <span aria-hidden="true">·</span>
        <p>{{ t.footer.tagline }}</p>
      </div>
      <div class="flex flex-wrap items-center gap-5 font-medium">
        <a :href="SITE.githubUrl" target="_blank" rel="noopener noreferrer" class="nav-link">
          GitHub
        </a>
        <a :href="SITE.releasesUrl" target="_blank" rel="noopener noreferrer" class="nav-link">
          {{ t.footer.releases }}
        </a>
        <NuxtLink to="/docs" class="nav-link">
          {{ t.footer.docs }}
        </NuxtLink>
        <a :href="SITE.lavaTopUrl" target="_blank" rel="noopener noreferrer" class="nav-link-active transition-opacity hover:opacity-80">
          {{ t.footer.support }}
        </a>
      </div>
    </div>
  </footer>
</template>
