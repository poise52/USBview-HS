import { COPY, type SiteLocale } from '~/data/content'

export function useSiteLocale() {
  const locale = useState<SiteLocale>('site-locale', () => 'en')

  onMounted(() => {
    const saved = window.localStorage.getItem('usbviewhs-site-locale')
    if (saved === 'en' || saved === 'ru') {
      locale.value = saved
    }
  })

  function setLocale(next: SiteLocale) {
    locale.value = next
    if (import.meta.client) {
      window.localStorage.setItem('usbviewhs-site-locale', next)
      document.documentElement.lang = next
    }
  }

  function toggleLocale() {
    setLocale(locale.value === 'en' ? 'ru' : 'en')
  }

  const t = computed(() => COPY[locale.value])

  return { locale, t, setLocale, toggleLocale }
}
