<script setup lang="ts">
import { ArrowRight, BookOpen, Download, Github, Terminal } from 'lucide-vue-next'
import { FUNDING_GOALS } from '~/data/goals'
import { MCP_TABS, MCP_TOOLS, SITE } from '~/data/site'

const { t } = useSiteLocale()
const release = useLatestRelease()
const baseURL = useRuntimeConfig().app.baseURL

type ShowcaseTab = 'overview' | 'pruned' | 'simple' | 'device'
const activeShowcase = ref<ShowcaseTab>('overview')
const activeMcpTab = ref<string>(MCP_TABS[0].id)

const showcaseImages: Record<ShowcaseTab, string> = {
  overview: `${baseURL}images/app-overview.png`,
  pruned: `${baseURL}images/app-pruned.png`,
  simple: `${baseURL}images/app-simple.png`,
  device: `${baseURL}images/app-device.png`,
}

const showcaseKeys: ShowcaseTab[] = ['overview', 'pruned', 'simple', 'device']

const currentMcpTab = computed(
  () => MCP_TABS.find((tab) => tab.id === activeMcpTab.value) ?? MCP_TABS[0],
)

function splitTag(tag: string) {
  const parts = tag.split('·').map((s) => s.trim())
  return {
    num: parts[0] ?? tag,
    label: parts[1] ?? '',
  }
}
</script>

<template>
  <SiteHeader />

  <main class="flex-1">
    <section class="hero-atmosphere border-b" style="border-color: var(--border);">
      <div class="mx-auto max-w-6xl px-4 py-16 sm:px-6 sm:py-24">
        <div class="grid items-center gap-12 lg:grid-cols-12">
          <div class="lg:col-span-7">
            <p
              class="inline-flex items-center gap-2 rounded-full border px-3 py-1 font-mono-code text-[11px] tracking-wide"
              style="border-color: var(--border); background-color: var(--surface); color: var(--muted);"
            >
              <span class="h-1.5 w-1.5 rounded-full" style="background-color: var(--accent);" aria-hidden="true" />
              <span>{{ t.hero.eyebrow }}</span>
            </p>

            <h1 class="mt-6 font-display text-4xl font-semibold leading-[1.06] tracking-tight sm:text-5xl lg:text-[54px]">
              {{ t.hero.titleStart }}
              <span class="font-serif-editorial mt-1 block font-normal italic" style="color: var(--muted);">
                {{ t.hero.titleEmphasis }}
              </span>
            </h1>

            <p class="mt-6 max-w-xl text-base leading-relaxed sm:text-[17px]" style="color: var(--muted);">
              {{ t.hero.subtitle }}
            </p>

            <div class="mt-8 flex flex-wrap items-center gap-2.5">
              <a
                :href="release.downloadUrl"
                class="btn-primary inline-flex h-10 items-center gap-2 rounded-[var(--radius-sm)] px-5 text-sm font-semibold"
              >
                <Download class="h-4 w-4" :stroke-width="2" />
                <span>{{ t.hero.downloadCta }} {{ release.tag }}</span>
              </a>

              <a
                :href="SITE.githubUrl"
                target="_blank"
                rel="noopener noreferrer"
                class="btn-secondary inline-flex h-10 items-center gap-2 rounded-[var(--radius-sm)] px-4 text-sm font-medium"
              >
                <Github class="h-4 w-4" :stroke-width="1.75" />
                <span>{{ t.hero.githubCta }}</span>
              </a>

              <NuxtLink
                to="/docs"
                class="btn-ghost inline-flex h-10 items-center gap-2 rounded-[var(--radius-sm)] px-4 text-sm font-medium"
              >
                <BookOpen class="h-4 w-4" :stroke-width="1.75" />
                <span>{{ t.hero.docsCta }}</span>
              </NuxtLink>
            </div>

            <p class="mt-4 font-mono-code text-xs" style="color: var(--muted);">
              {{ t.hero.metaZip }}
            </p>

            <div class="mt-6 max-w-xl">
              <p class="mb-2 font-mono-code text-[11px] uppercase tracking-wider" style="color: var(--muted);">
                {{ t.hero.quarantineLabel }}
              </p>
              <CodeCopy :code="SITE.quarantineCmd" compact />
            </div>
          </div>

          <div class="hidden lg:col-span-5 lg:block" aria-hidden="true">
            <div class="flex flex-col">
              <div
                class="mb-2 flex items-center justify-between border-b pb-2 font-mono-code text-[10px] uppercase tracking-widest"
                style="border-color: var(--border); color: var(--muted);"
              >
                <span>IORegistry · AppleUSBXHCI</span>
                <span>schema v2</span>
              </div>

              <div class="nous-plate">
                <img
                  :src="`${baseURL}images/nous-hero.png`"
                  alt=""
                  width="840"
                  height="580"
                  class="block w-full object-cover"
                >
              </div>

              <div
                class="mt-2 flex items-center justify-between border-t pt-2 font-mono-code text-[10px] tracking-wider"
                style="border-color: var(--border); color: var(--muted);"
              >
                <span>IOUSBHostDevice.reset()</span>
                <span>10 Gb/s · stdio MCP</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>

    <section id="showcase" class="border-b" style="border-color: var(--border);">
      <div class="mx-auto max-w-6xl px-4 py-20 sm:px-6">
        <div class="flex flex-col justify-between gap-6 md:flex-row md:items-end">
          <div class="max-w-2xl">
            <p class="font-mono-code text-[11px] uppercase tracking-widest" style="color: var(--accent);">
              {{ t.showcase.eyebrow }}
            </p>
            <h2 class="mt-2 font-display text-2xl font-medium tracking-tight sm:text-3xl">
              {{ t.showcase.title }}
            </h2>
            <p class="mt-2 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.showcase.subtitle }}
            </p>
          </div>

          <div
            class="inline-flex flex-wrap gap-1 rounded-[var(--radius-sm)] border p-1"
            style="border-color: var(--border); background-color: var(--surface);"
            role="tablist"
          >
            <button
              v-for="key in showcaseKeys"
              :key="key"
              type="button"
              role="tab"
              :aria-selected="activeShowcase === key"
              class="rounded-md px-3 py-1.5 text-xs font-medium transition-colors"
              :style="
                activeShowcase === key
                  ? { backgroundColor: 'var(--primary-bg)', color: 'var(--primary-fg)' }
                  : { backgroundColor: 'transparent', color: 'var(--muted)' }
              "
              @click="activeShowcase = key"
            >
              {{ t.showcase.tabs[key].label }}
            </button>
          </div>
        </div>

        <div
          class="showcase-stage mt-8 overflow-hidden rounded-[var(--radius-md)] border"
          style="border-color: var(--border);"
        >
          <div class="flex justify-center px-3 py-5 sm:px-8 sm:py-8">
            <img
              :src="showcaseImages[activeShowcase]"
              :alt="t.showcase.tabs[activeShowcase].label"
              class="max-h-[580px] w-auto rounded-lg object-contain"
              loading="lazy"
            >
          </div>
          <div
            class="flex items-center justify-between gap-4 border-t px-4 py-3 sm:px-6"
            style="border-color: var(--border); background-color: var(--surface);"
          >
            <span class="font-mono-code text-[11px] uppercase tracking-wider" style="color: var(--accent);">
              {{ t.showcase.tabs[activeShowcase].label }}
            </span>
            <p class="text-right text-xs sm:text-[13px]" style="color: var(--muted);">
              {{ t.showcase.tabs[activeShowcase].caption }}
            </p>
          </div>
        </div>
      </div>
    </section>

    <section class="border-b" style="border-color: var(--border);">
      <div class="mx-auto max-w-6xl px-4 py-20 sm:px-6 sm:py-24">
        <div class="max-w-2xl">
          <p class="font-mono-code text-[11px] uppercase tracking-widest" style="color: var(--accent);">
            {{ t.features.eyebrow }}
          </p>
          <h2 class="mt-2 font-display text-3xl font-medium tracking-tight sm:text-4xl">
            {{ t.features.title }}
          </h2>
        </div>

        <div class="mt-14 grid gap-x-14 gap-y-14 lg:grid-cols-2 lg:gap-y-20">
          <article class="flex flex-col justify-between gap-6">
            <div>
              <div class="flex items-center gap-2 font-mono-code text-[11px] tracking-wider" style="color: var(--muted);">
                <span>{{ splitTag(t.features.items[0].tag).num }}</span>
                <span aria-hidden="true">/</span>
                <span class="uppercase">{{ splitTag(t.features.items[0].tag).label }}</span>
              </div>
              <h3 class="mt-2.5 font-display text-lg font-medium tracking-tight sm:text-xl">
                {{ t.features.items[0].title }}
              </h3>
              <p class="mt-2 max-w-lg text-sm leading-relaxed" style="color: var(--muted);">
                {{ t.features.items[0].body }}
              </p>
            </div>
            <div class="nous-plate">
              <img
                :src="`${baseURL}images/nous-01.png`"
                :alt="t.features.items[0].title"
                width="1200"
                height="320"
                class="block w-full object-cover"
                loading="lazy"
              >
            </div>
          </article>

          <article class="flex flex-col justify-between gap-6">
            <div class="nous-plate order-2 lg:order-1">
              <img
                :src="`${baseURL}images/nous-02.png`"
                :alt="t.features.items[1].title"
                width="1200"
                height="320"
                class="block w-full object-cover"
                loading="lazy"
              >
            </div>
            <div class="order-1 lg:order-2">
              <div class="flex items-center gap-2 font-mono-code text-[11px] tracking-wider" style="color: var(--muted);">
                <span>{{ splitTag(t.features.items[1].tag).num }}</span>
                <span aria-hidden="true">/</span>
                <span class="uppercase">{{ splitTag(t.features.items[1].tag).label }}</span>
              </div>
              <h3 class="mt-2.5 font-display text-lg font-medium tracking-tight sm:text-xl">
                {{ t.features.items[1].title }}
              </h3>
              <p class="mt-2 max-w-lg text-sm leading-relaxed" style="color: var(--muted);">
                {{ t.features.items[1].body }}
              </p>
            </div>
          </article>

          <article class="flex flex-col justify-between gap-6">
            <div>
              <div class="flex items-center gap-2 font-mono-code text-[11px] tracking-wider" style="color: var(--muted);">
                <span>{{ splitTag(t.features.items[2].tag).num }}</span>
                <span aria-hidden="true">/</span>
                <span class="uppercase">{{ splitTag(t.features.items[2].tag).label }}</span>
              </div>
              <h3 class="mt-2.5 font-display text-lg font-medium tracking-tight sm:text-xl">
                {{ t.features.items[2].title }}
              </h3>
              <p class="mt-2 max-w-lg text-sm leading-relaxed" style="color: var(--muted);">
                {{ t.features.items[2].body }}
              </p>
            </div>
            <div class="nous-plate">
              <img
                :src="`${baseURL}images/nous-03.png`"
                :alt="t.features.items[2].title"
                width="1200"
                height="320"
                class="block w-full object-cover"
                loading="lazy"
              >
            </div>
          </article>

          <article class="flex flex-col justify-between gap-6">
            <div class="nous-plate order-2 lg:order-1">
              <img
                :src="`${baseURL}images/nous-04.png`"
                :alt="t.features.items[3].title"
                width="1200"
                height="320"
                class="block w-full object-cover"
                loading="lazy"
              >
            </div>
            <div class="order-1 lg:order-2">
              <div class="flex items-center gap-2 font-mono-code text-[11px] tracking-wider" style="color: var(--muted);">
                <span>{{ splitTag(t.features.items[3].tag).num }}</span>
                <span aria-hidden="true">/</span>
                <span class="uppercase">{{ splitTag(t.features.items[3].tag).label }}</span>
              </div>
              <h3 class="mt-2.5 font-display text-lg font-medium tracking-tight sm:text-xl">
                {{ t.features.items[3].title }}
              </h3>
              <p class="mt-2 max-w-lg text-sm leading-relaxed" style="color: var(--muted);">
                {{ t.features.items[3].body }}
              </p>
            </div>
          </article>
        </div>

        <div class="mt-16 grid gap-8 border-t pt-12 sm:grid-cols-2 lg:gap-14" style="border-color: var(--border);">
          <article v-for="item in t.features.items.slice(4)" :key="item.tag">
            <div class="flex items-center gap-2 font-mono-code text-[11px] tracking-wider" style="color: var(--muted);">
              <span>{{ splitTag(item.tag).num }}</span>
              <span aria-hidden="true">/</span>
              <span class="uppercase">{{ splitTag(item.tag).label }}</span>
            </div>
            <h3 class="mt-2.5 font-display text-lg font-medium tracking-tight">{{ item.title }}</h3>
            <p class="mt-2 text-sm leading-relaxed" style="color: var(--muted);">
              {{ item.body }}
            </p>
          </article>
        </div>
      </div>
    </section>

    <section id="mcp" class="border-b" style="border-color: var(--border);">
      <div class="nous-banner-strip">
        <img
          :src="`${baseURL}images/nous-banner.png`"
          alt=""
          width="1600"
          height="220"
          class="pointer-events-none absolute inset-0 h-full w-full object-cover opacity-80"
          aria-hidden="true"
          loading="lazy"
        >
        <div
          class="pointer-events-none absolute inset-0"
          style="background: linear-gradient(90deg, rgba(5, 4, 26, 0.88) 0%, rgba(5, 4, 26, 0.45) 55%, rgba(5, 4, 26, 0.78) 100%);"
          aria-hidden="true"
        />
        <div class="relative mx-auto flex max-w-6xl flex-col justify-between gap-4 px-4 py-10 sm:flex-row sm:items-end sm:px-6 sm:py-12">
          <div>
            <p class="font-mono-code text-[11px] uppercase tracking-widest text-[#9f99ff]">
              {{ t.mcp.eyebrow }}
            </p>
            <h2 class="mt-2 font-display text-2xl font-medium tracking-tight text-[#f4f5ff] sm:text-3xl">
              {{ t.mcp.title }}
            </h2>
          </div>
          <div class="hidden items-center gap-6 font-mono-code text-[11px] tracking-widest text-[#9b9ec9] md:flex">
            <span>01 · STDIO</span>
            <span>02 · LOCAL</span>
            <span>03 · OPT-IN</span>
          </div>
        </div>
      </div>

      <div class="mx-auto max-w-6xl px-4 py-16 sm:px-6 sm:py-20">
        <div class="grid gap-10 lg:grid-cols-12">
          <div class="lg:col-span-5">
            <p class="text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.mcp.subtitle }}
            </p>

            <div class="mt-7">
              <p class="font-mono-code text-[11px] uppercase tracking-wider" style="color: var(--muted);">
                {{ t.mcp.toolsHeading }}
              </p>
              <ul
                class="mt-3 divide-y overflow-hidden rounded-[var(--radius-sm)] border"
                style="border-color: var(--border); background-color: var(--surface);"
              >
                <li
                  v-for="tool in MCP_TOOLS"
                  :key="tool.name"
                  class="flex items-center justify-between px-3.5 py-2.5"
                  style="border-color: var(--border);"
                >
                  <span class="inline-flex items-center gap-2 font-mono-code text-xs">
                    <Terminal class="h-3.5 w-3.5" style="color: var(--accent);" :stroke-width="1.75" />
                    {{ tool.name }}
                  </span>
                  <span
                    class="rounded border px-1.5 py-0.5 font-mono-code text-[10px] uppercase tracking-wider"
                    :style="
                      tool.mode === 'opt-in'
                        ? { borderColor: 'var(--accent)', backgroundColor: 'var(--accent-soft)', color: 'var(--fg)' }
                        : { borderColor: 'var(--border)', backgroundColor: 'var(--surface-2)', color: 'var(--muted)' }
                    "
                  >
                    {{ tool.mode === 'opt-in' ? t.mcp.optInBadge : t.mcp.readBadge }}
                  </span>
                </li>
              </ul>
            </div>
          </div>

          <div class="lg:col-span-7">
            <div
              class="rounded-[var(--radius-md)] border p-4 sm:p-5"
              style="border-color: var(--border); background-color: var(--surface);"
            >
              <div
                class="mb-4 inline-flex flex-wrap gap-1 rounded-[var(--radius-sm)] border p-1"
                style="border-color: var(--border); background-color: var(--bg);"
                role="tablist"
              >
                <button
                  v-for="tab in MCP_TABS"
                  :key="tab.id"
                  type="button"
                  role="tab"
                  :aria-selected="activeMcpTab === tab.id"
                  class="rounded-md px-3 py-1.5 text-xs font-medium transition-colors"
                  :style="
                    activeMcpTab === tab.id
                      ? { backgroundColor: 'var(--primary-bg)', color: 'var(--primary-fg)' }
                      : { backgroundColor: 'transparent', color: 'var(--muted)' }
                  "
                  @click="activeMcpTab = tab.id"
                >
                  {{ tab.label }}
                </button>
              </div>

              <CodeCopy :code="currentMcpTab.code" :label="currentMcpTab.label" />

              <p class="mt-4 text-xs leading-relaxed" style="color: var(--muted);">
                {{ t.mcp.note }}
              </p>

              <div class="mt-4">
                <NuxtLink
                  to="/docs#mcp"
                  class="inline-flex items-center gap-1.5 text-xs font-medium transition-opacity hover:opacity-80"
                  style="color: var(--accent);"
                >
                  <span>{{ t.hero.docsCta }}</span>
                  <ArrowRight class="h-3.5 w-3.5" :stroke-width="2" />
                </NuxtLink>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>

    <section id="goals">
      <div class="mx-auto max-w-6xl px-4 py-20 sm:px-6 sm:py-24">
        <div class="max-w-2xl">
          <p class="font-mono-code text-[11px] uppercase tracking-widest" style="color: var(--accent);">
            {{ t.goals.eyebrow }}
          </p>
          <h2 class="mt-2 font-display text-2xl font-medium tracking-tight sm:text-3xl">
            {{ t.goals.title }}
          </h2>
          <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
            {{ t.goals.subtitle }}
          </p>
        </div>

        <div class="mt-10 grid gap-6 md:grid-cols-2">
          <GoalCard v-for="goal in FUNDING_GOALS" :key="goal.id" :goal="goal" />
        </div>
      </div>
    </section>
  </main>

  <SiteFooter />
</template>
