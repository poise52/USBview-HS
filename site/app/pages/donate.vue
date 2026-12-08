<script setup lang="ts">
import { ArrowLeft, ExternalLink, Heart } from 'lucide-vue-next'
import { SITE } from '~/data/site'

const { t } = useSiteLocale()

useHead({
  title: 'Support — USBview HS',
  meta: [
    { 'http-equiv': 'refresh', content: `0; url=${SITE.lavaTopUrl}` },
  ],
})

onMounted(() => {
  window.location.replace(SITE.lavaTopUrl)
})
</script>

<template>
  <SiteHeader />

  <main class="hero-atmosphere flex flex-1 items-center justify-center px-4 py-24">
    <div
      class="w-full max-w-md rounded-[var(--radius-md)] border p-8 text-center"
      style="border-color: var(--border-strong); background-color: var(--surface);"
    >
      <div
        class="mx-auto inline-flex h-11 w-11 items-center justify-center rounded-full border"
        style="border-color: var(--accent); background-color: var(--accent-soft); color: var(--accent);"
      >
        <Heart class="h-5 w-5 fill-current" :stroke-width="1.75" />
      </div>

      <h1 class="mt-5 font-display text-2xl font-medium tracking-tight">
        {{ t.donate.title }}
      </h1>
      <p class="mt-2 text-sm leading-relaxed" style="color: var(--muted);">
        {{ t.donate.subtitle }}
      </p>

      <div class="mt-6 flex flex-col gap-3">
        <a
          :href="SITE.lavaTopUrl"
          class="btn-primary inline-flex h-10 items-center justify-center gap-2 rounded-[var(--radius-sm)] px-4 text-sm font-semibold"
        >
          <span>{{ t.donate.button }}</span>
          <ExternalLink class="h-4 w-4" :stroke-width="1.75" />
        </a>

        <NuxtLink
          to="/"
          class="btn-ghost inline-flex h-9 items-center justify-center gap-1.5 rounded-[var(--radius-sm)] px-4 text-xs font-medium"
        >
          <ArrowLeft class="h-3.5 w-3.5" :stroke-width="1.75" />
          <span>{{ t.donate.back }}</span>
        </NuxtLink>
      </div>
    </div>
  </main>

  <SiteFooter />
</template>
