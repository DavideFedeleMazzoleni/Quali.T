import { ref } from 'vue'

import it from './locales/it.js'
import en from './locales/en.js'
import de from './locales/de.js'

export const LANGUAGES = [
  { code: 'it', label: 'Italiano', short: 'IT', intl: 'it-IT' },
  { code: 'en', label: 'English', short: 'EN', intl: 'en-GB' },
  { code: 'de', label: 'Deutsch', short: 'DE', intl: 'de-DE' },
]

const STORAGE_KEY = 'qualit-language'

function flatten(source, prefix = '', out = {}) {
  for (const [key, value] of Object.entries(source)) {
    const path = prefix ? `${prefix}.${key}` : key
    if (value && typeof value === 'object') flatten(value, path, out)
    else out[path] = value
  }
  return out
}

const messages = { it: flatten(it), en: flatten(en), de: flatten(de) }

function detectLocale() {
  try {
    const saved = localStorage.getItem(STORAGE_KEY)
    if (saved && messages[saved]) return saved
  } catch {
    /* storage non disponibile */
  }
  const browser = (navigator.language || 'it').slice(0, 2).toLowerCase()
  return messages[browser] ? browser : 'it'
}

export const locale = ref(detectLocale())

if (typeof document !== 'undefined') document.documentElement.lang = locale.value

/** Traduce una chiave. Parametri: t('chiave', { n: 3 }) sostituisce {n}. */
export function t(key, params) {
  let message = messages[locale.value]?.[key] ?? messages.it[key] ?? key
  if (params) message = message.replace(/\{(\w+)\}/g, (_, name) => params[name] ?? '')
  return message
}

export function setLocale(code) {
  if (!messages[code]) return
  locale.value = code
  try {
    localStorage.setItem(STORAGE_KEY, code)
  } catch {
    /* ignorato */
  }
  document.documentElement.lang = code
  window.dispatchEvent(new CustomEvent('qualit:language-change', { detail: code }))
}

/** Codice BCP-47 per Intl / toLocaleDateString. */
export function intlLocale() {
  return LANGUAGES.find((language) => language.code === locale.value)?.intl || 'it-IT'
}

/** Nomi dei giorni, da lunedì a domenica, nella lingua corrente. */
export function weekdayNames(style = 'short') {
  const formatter = new Intl.DateTimeFormat(intlLocale(), { weekday: style })
  // 1 gennaio 2024 era un lunedì
  return Array.from({ length: 7 }, (_, index) => formatter.format(new Date(2024, 0, 1 + index)))
}

export default {
  install(app) {
    app.config.globalProperties.$t = t
  },
}
