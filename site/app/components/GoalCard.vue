<script setup lang="ts">
import { Check, ExternalLink, Heart } from 'lucide-vue-next'
import type { FundingGoal } from '~/data/goals'
import { SITE } from '~/data/site'

const props = defineProps<{
  goal: FundingGoal
}>()

const { locale, t } = useSiteLocale()

const percent = computed(() => {
  if (props.goal.targetUsd <= 0) return 0
  return Math.min(100, Math.round((props.goal.currentUsd / props.goal.targetUsd) * 100))
})

const title = computed(() => (locale.value === 'ru' ? props.goal.titleRu : props.goal.titleEn))
const summary = computed(() => (locale.value === 'ru' ? props.goal.summaryRu : props.goal.summaryEn))
const period = computed(() => (locale.value === 'ru' ? props.goal.periodRu : props.goal.periodEn))
const unlocks = computed(() => (locale.value === 'ru' ? props.goal.unlocksRu : props.goal.unlocksEn))
</script>

<template>
  <article
    class="relative flex flex-col justify-between overflow-hidden rounded-[var(--radius-md)] border p-6 sm:p-7"
    :style="{
      borderColor: goal.status === 'active' ? 'var(--border-strong)' : 'var(--border)',
      backgroundColor: 'var(--surface)',
    }"
  >
    <div
      v-if="goal.status === 'active'"
      class="pointer-events-none absolute inset-x-0 top-0 h-px"
      style="background: linear-gradient(90deg, transparent, var(--accent), transparent);"
      aria-hidden="true"
    />

    <div>
      <div class="flex items-center justify-between gap-3">
        <span
          class="inline-flex items-center gap-1.5 rounded-md border px-2 py-0.5 font-mono-code text-[11px] font-medium uppercase tracking-wider"
          :style="
            goal.status === 'active'
              ? { borderColor: 'var(--accent)', backgroundColor: 'var(--accent-soft)', color: 'var(--fg)' }
              : { borderColor: 'var(--border)', backgroundColor: 'var(--surface-2)', color: 'var(--muted)' }
          "
        >
          <span
            v-if="goal.status === 'active'"
            class="h-1.5 w-1.5 rounded-full"
            style="background-color: var(--accent);"
            aria-hidden="true"
          />
          {{ goal.status === 'active' ? t.goals.activeBadge : t.goals.plannedBadge }}
        </span>

        <div v-if="goal.targetUsd > 0" class="font-mono-code text-sm tabular-nums">
          <span class="font-semibold" style="color: var(--fg);">${{ goal.currentUsd }}</span>
          <span style="color: var(--muted);"> / ${{ goal.targetUsd }}{{ period ? ` ${period}` : '' }}</span>
        </div>
      </div>

      <h3 class="mt-5 font-display text-xl font-medium tracking-tight">{{ title }}</h3>
      <p class="mt-2 text-sm leading-relaxed" style="color: var(--muted);">{{ summary }}</p>

      <div v-if="goal.targetUsd > 0" class="mt-6">
        <div class="mb-2 flex items-center justify-between font-mono-code text-[11px] tabular-nums" style="color: var(--muted);">
          <span>{{ percent }}% {{ t.goals.raisedLabel }}</span>
          <span>${{ goal.targetUsd }} {{ t.goals.goalLabel }}</span>
        </div>
        <div
          class="h-1.5 w-full overflow-hidden rounded-full"
          style="background-color: var(--surface-2);"
          role="progressbar"
          :aria-valuenow="percent"
          aria-valuemin="0"
          aria-valuemax="100"
        >
          <div
            class="h-full rounded-full transition-all duration-300"
            :style="{ width: `${Math.max(percent, 2)}%`, backgroundColor: 'var(--accent)' }"
          />
        </div>
      </div>

      <div class="mt-6 border-t pt-5" style="border-color: var(--border);">
        <p class="font-mono-code text-[11px] uppercase tracking-wider" style="color: var(--muted);">
          {{ t.goals.unlocksHeading }}
        </p>
        <ul class="mt-3 space-y-2.5 text-sm">
          <li v-for="item in unlocks" :key="item" class="flex items-start gap-2.5">
            <Check class="mt-0.5 h-4 w-4 shrink-0" style="color: var(--accent);" :stroke-width="2" />
            <span>{{ item }}</span>
          </li>
        </ul>
      </div>
    </div>

    <div v-if="goal.status === 'active'" class="mt-7 border-t pt-5" style="border-color: var(--border);">
      <a
        :href="SITE.lavaTopUrl"
        target="_blank"
        rel="noopener noreferrer"
        class="btn-primary inline-flex h-10 w-full items-center justify-center gap-2 rounded-[var(--radius-sm)] px-4 text-sm font-semibold"
      >
        <Heart class="h-4 w-4 fill-current" :stroke-width="1.75" />
        <span>{{ t.goals.supportCta }}</span>
        <ExternalLink class="h-3.5 w-3.5 opacity-75" :stroke-width="1.75" />
      </a>
      <p class="mt-2.5 text-center font-mono-code text-[11px]" style="color: var(--muted);">
        {{ t.goals.redirectNote }}
      </p>
    </div>
  </article>
</template>
