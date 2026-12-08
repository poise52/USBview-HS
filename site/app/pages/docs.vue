<script setup lang="ts">
import { AlertTriangle, Download } from 'lucide-vue-next'
import { CLI_COMMANDS, MCP_TABS, SITE } from '~/data/site'

const { locale, t } = useSiteLocale()
const release = useLatestRelease()

useHead({
  title: 'Docs — USBview HS',
})

const buildCommands = `make run
make test`
</script>

<template>
  <SiteHeader />

  <main class="flex-1">
    <div class="hero-atmosphere border-b" style="border-color: var(--border);">
      <div class="mx-auto max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
        <p class="font-mono-code text-[11px] uppercase tracking-widest" style="color: var(--accent);">
          {{ SITE.name }} · {{ release.tag }}
        </p>
        <h1 class="mt-2 font-display text-3xl font-medium tracking-tight sm:text-4xl">
          {{ t.docs.title }}
        </h1>
        <p class="mt-2.5 max-w-2xl text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
          {{ t.docs.subtitle }}
        </p>
      </div>
    </div>

    <div class="mx-auto max-w-6xl px-4 py-12 sm:px-6 sm:py-16">
      <div class="grid gap-12 lg:grid-cols-12">
        <aside class="lg:col-span-3">
          <div class="sticky top-20">
            <p class="font-mono-code text-[11px] uppercase tracking-widest" style="color: var(--muted);">
              {{ t.docs.tocTitle }}
            </p>
            <nav
              class="mt-4 flex flex-col border-l pl-4 text-[13px]"
              style="border-color: var(--border);"
              aria-label="Documentation sections"
            >
              <a
                v-for="sec in t.docs.sections"
                :key="sec.id"
                :href="`#${sec.id}`"
                class="nav-link py-1.5"
              >
                {{ sec.label }}
              </a>
            </nav>
          </div>
        </aside>

        <div class="space-y-14 lg:col-span-9">
          <section id="install" class="scroll-mt-20">
            <h2 class="font-display text-2xl font-medium tracking-tight">
              {{ t.docs.install.heading }}
            </h2>
            <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.install.p1 }}
            </p>
            <div class="mt-5">
              <a
                :href="release.downloadUrl"
                class="btn-primary inline-flex h-9 items-center gap-2 rounded-[var(--radius-sm)] px-4 text-xs font-semibold"
              >
                <Download class="h-3.5 w-3.5" :stroke-width="2" />
                <span>{{ t.hero.downloadCta }} {{ release.tag }} ({{ release.zipSize }})</span>
              </a>
            </div>
            <p class="mt-5 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.install.p2 }}
            </p>
            <div class="mt-3">
              <CodeCopy :code="SITE.quarantineCmd" label="Terminal" />
            </div>
          </section>

          <section id="modes" class="scroll-mt-20 border-t pt-12" style="border-color: var(--border);">
            <h2 class="font-display text-2xl font-medium tracking-tight">
              {{ t.docs.modes.heading }}
            </h2>
            <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.modes.p1 }}
            </p>
            <ul class="mt-5 space-y-3 text-sm leading-relaxed sm:text-base">
              <li
                v-for="(item, idx) in t.docs.modes.items"
                :key="item"
                class="flex items-start gap-3.5 rounded-[var(--radius-sm)] border p-4"
                style="border-color: var(--border); background-color: var(--surface);"
              >
                <span class="mt-0.5 font-mono-code text-xs" style="color: var(--accent);">0{{ idx + 1 }}</span>
                <span>{{ item }}</span>
              </li>
            </ul>
          </section>

          <section id="reconnect" class="scroll-mt-20 border-t pt-12" style="border-color: var(--border);">
            <h2 class="font-display text-2xl font-medium tracking-tight">
              {{ t.docs.reconnect.heading }}
            </h2>
            <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.reconnect.p1 }}
            </p>
            <div
              class="mt-5 flex items-start gap-3 rounded-[var(--radius-sm)] border p-4 text-sm leading-relaxed"
              style="border-color: var(--warning); background-color: var(--warning-soft);"
            >
              <AlertTriangle class="mt-0.5 h-4 w-4 shrink-0" style="color: var(--warning);" :stroke-width="2" />
              <p>{{ t.docs.reconnect.warning }}</p>
            </div>
          </section>

          <section id="mcp" class="scroll-mt-20 border-t pt-12" style="border-color: var(--border);">
            <h2 class="font-display text-2xl font-medium tracking-tight">
              {{ t.docs.mcp.heading }}
            </h2>
            <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.mcp.p1 }}
            </p>
            <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.mcp.p2 }}
            </p>
            <div class="mt-5 space-y-3">
              <CodeCopy v-for="tab in MCP_TABS" :key="tab.id" :code="tab.code" :label="tab.label" />
            </div>
          </section>

          <section id="cli" class="scroll-mt-20 border-t pt-12" style="border-color: var(--border);">
            <h2 class="font-display text-2xl font-medium tracking-tight">
              {{ t.docs.cli.heading }}
            </h2>
            <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.cli.p1 }}
            </p>
            <div class="mt-5 overflow-x-auto rounded-[var(--radius-sm)] border" style="border-color: var(--border);">
              <table class="w-full border-collapse text-left text-sm">
                <thead>
                  <tr class="border-b" style="border-color: var(--border); background-color: var(--surface-2);">
                    <th class="px-4 py-2.5 font-mono-code text-[11px] font-medium uppercase tracking-wider" style="color: var(--muted);">
                      Command
                    </th>
                    <th class="px-4 py-2.5 font-mono-code text-[11px] font-medium uppercase tracking-wider" style="color: var(--muted);">
                      Output
                    </th>
                  </tr>
                </thead>
                <tbody>
                  <tr
                    v-for="row in CLI_COMMANDS"
                    :key="row.cmd"
                    class="border-b last:border-b-0"
                    style="border-color: var(--border); background-color: var(--surface);"
                  >
                    <td class="whitespace-nowrap px-4 py-3 font-mono-code text-xs">{{ row.cmd }}</td>
                    <td class="px-4 py-3 text-xs sm:text-sm" style="color: var(--muted);">
                      {{ locale === 'ru' ? row.descRu : row.descEn }}
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </section>

          <section id="build" class="scroll-mt-20 border-t pt-12" style="border-color: var(--border);">
            <h2 class="font-display text-2xl font-medium tracking-tight">
              {{ t.docs.build.heading }}
            </h2>
            <p class="mt-3 text-sm leading-relaxed sm:text-base" style="color: var(--muted);">
              {{ t.docs.build.p1 }}
            </p>
            <div class="mt-4">
              <CodeCopy :code="buildCommands" label="Shell" />
            </div>
          </section>

          <section id="faq" class="scroll-mt-20 border-t pt-12" style="border-color: var(--border);">
            <h2 class="font-display text-2xl font-medium tracking-tight">
              {{ t.docs.faq.heading }}
            </h2>
            <div class="mt-5 space-y-4">
              <article
                v-for="item in t.docs.faq.items"
                :key="item.q"
                class="rounded-[var(--radius-md)] border p-5"
                style="border-color: var(--border); background-color: var(--surface);"
              >
                <h3 class="font-display text-base font-medium tracking-tight">{{ item.q }}</h3>
                <p class="mt-2 text-sm leading-relaxed" style="color: var(--muted);">{{ item.a }}</p>
              </article>
            </div>
          </section>
        </div>
      </div>
    </div>
  </main>

  <SiteFooter />
</template>
