<script setup lang="ts">
import { Check, Copy } from 'lucide-vue-next'

const props = defineProps<{
  code: string
  label?: string
  compact?: boolean
}>()

const copied = ref(false)
let timer: ReturnType<typeof setTimeout> | null = null

async function copyCode() {
  if (!import.meta.client) return
  try {
    await navigator.clipboard.writeText(props.code)
    copied.value = true
    if (timer) clearTimeout(timer)
    timer = setTimeout(() => {
      copied.value = false
    }, 1600)
  } catch {
    copied.value = false
  }
}

onBeforeUnmount(() => {
  if (timer) clearTimeout(timer)
})
</script>

<template>
  <div
    class="overflow-hidden rounded-[var(--radius-sm)] border"
    style="border-color: var(--border); background-color: var(--surface);"
  >
    <div
      v-if="label"
      class="flex items-center justify-between border-b px-3.5 py-2"
      style="border-color: var(--border); background-color: var(--surface-2);"
    >
      <span class="font-mono-code text-[11px] tracking-wide" style="color: var(--muted);">{{ label }}</span>
      <button
        type="button"
        class="btn-secondary inline-flex h-6 items-center gap-1.5 rounded px-2 font-mono-code text-[11px] font-medium"
        @click="copyCode"
      >
        <Check v-if="copied" class="h-3 w-3" style="color: var(--success);" :stroke-width="2.2" />
        <Copy v-else class="h-3 w-3" :stroke-width="1.75" />
        <span>{{ copied ? 'Copied' : 'Copy' }}</span>
      </button>
    </div>
    <div class="flex items-center justify-between gap-3" :class="compact ? 'px-3 py-2' : 'p-4'">
      <pre class="m-0 overflow-x-auto font-mono-code text-xs leading-relaxed sm:text-[13px]" style="color: var(--fg);"><code>{{ code }}</code></pre>
      <button
        v-if="!label"
        type="button"
        class="btn-secondary inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-md"
        :aria-label="copied ? 'Copied' : 'Copy command'"
        @click="copyCode"
      >
        <Check v-if="copied" class="h-3.5 w-3.5" style="color: var(--success);" :stroke-width="2.2" />
        <Copy v-else class="h-3.5 w-3.5" :stroke-width="1.75" />
      </button>
    </div>
  </div>
</template>
