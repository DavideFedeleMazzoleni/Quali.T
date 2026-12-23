import { reactive } from 'vue'

import { normalizeHours } from '../utils/hours'

const PROFILE_KEY = 'qualit-profile'
const LEGACY_DRAFT_KEY = 'qualit-registration-draft'

function emptyProfile() {
  return {
    businessName: '',
    owner: '',
    vat: '',
    phone: '',
    street: '',
    number: '',
    city: 'Trento',
    itinerante: false,
    email: '',
    hours: normalizeHours(null),
    google: null, // { email, name } quando l'account Google è collegato
  }
}

function readStorage() {
  try {
    const current = localStorage.getItem(PROFILE_KEY)
    if (current) return JSON.parse(current)

    // Migrazione della vecchia bozza di registrazione (orari come testo libero).
    const legacy = localStorage.getItem(LEGACY_DRAFT_KEY)
    if (legacy) return JSON.parse(legacy)
  } catch {
    /* dati corrotti: si riparte da zero */
  }
  return {}
}

function load() {
  const base = emptyProfile()
  const stored = readStorage()
  const merged = { ...base, ...stored }
  merged.hours = normalizeHours(stored.hours)
  return merged
}

export const profile = reactive(load())

export function saveProfile(patch = {}) {
  Object.assign(profile, patch)
  try {
    localStorage.setItem(PROFILE_KEY, JSON.stringify(profile))
    localStorage.removeItem(LEGACY_DRAFT_KEY)
    if (profile.email && localStorage.getItem('qualit-role') === 'negoziante') {
      localStorage.setItem('qualit-email', profile.email)
    }
  } catch {
    /* quota piena o storage disabilitato */
  }
  window.dispatchEvent(new Event('qualit:session-change'))
}

export const hasBusinessProfile = () => Boolean(profile.businessName)

/** Identità Google in attesa di completare la registrazione dell'attività. */
export const pendingGoogle = reactive({ email: '', name: '', active: false })

export function setPendingGoogle(identity) {
  Object.assign(pendingGoogle, { email: identity.email, name: identity.name || '', active: true })
}

export function clearPendingGoogle() {
  Object.assign(pendingGoogle, { email: '', name: '', active: false })
}

export function startSession(role, email) {
  localStorage.setItem('qualit-role', role)
  localStorage.setItem('qualit-email', email)
}
