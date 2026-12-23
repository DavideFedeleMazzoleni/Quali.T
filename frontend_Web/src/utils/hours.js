import { t, weekdayNames } from '../i18n'

/** Giorni da lunedì (0) a domenica (6). Ogni giorno: chiuso oppure 1-2 fasce orarie. */
export const MAX_SLOTS = 2

export function createDefaultHours() {
  return Array.from({ length: 7 }, (_, index) => ({
    closed: index === 6,
    slots: [{ from: '08:00', to: '19:00' }],
    place: '', // tappa del giorno, usata solo dalle attività itineranti
  }))
}

/** Accetta il formato attuale, quello vecchio (stringa libera) o dati mancanti. */
export function normalizeHours(value) {
  if (!Array.isArray(value) || value.length !== 7) return createDefaultHours()

  return value.map((day) => {
    const slots = Array.isArray(day?.slots)
      ? day.slots
          .slice(0, MAX_SLOTS)
          .map((slot) => ({ from: String(slot?.from || ''), to: String(slot?.to || '') }))
      : []
    return {
      closed: Boolean(day?.closed),
      place: String(day?.place || ''),
      slots: slots.length ? slots : [{ from: '08:00', to: '19:00' }],
    }
  })
}

function toMinutes(time) {
  const match = /^(\d{2}):(\d{2})$/.exec(time || '')
  return match ? Number(match[1]) * 60 + Number(match[2]) : null
}

/**
 * Controlla gli orari. Restituisce null se validi, altrimenti
 * { day, slot, key } con la chiave di traduzione dell'errore.
 */
export function validateHours(hours, itinerant = false) {
  for (let day = 0; day < hours.length; day++) {
    if (hours[day].closed) continue
    if (itinerant && !hours[day].place?.trim()) return { day, slot: 0, key: 'hours.errorPlace' }
    let previousEnd = -1
    for (let slot = 0; slot < hours[day].slots.length; slot++) {
      const from = toMinutes(hours[day].slots[slot].from)
      const to = toMinutes(hours[day].slots[slot].to)
      if (from === null || to === null) return { day, slot, key: 'hours.errorMissing' }
      if (to <= from) return { day, slot, key: 'hours.errorOrder' }
      if (from < previousEnd) return { day, slot, key: 'hours.errorOverlap' }
      previousEnd = to
    }
  }
  if (hours.every((day) => day.closed)) return { day: 0, slot: 0, key: 'hours.errorAllClosed' }
  return null
}

function scheduleKey(day, itinerant) {
  if (day.closed) return 'closed'
  const times = day.slots.map((slot) => `${slot.from}-${slot.to}`).join(' · ')
  return itinerant ? `${times} @ ${day.place?.trim() || ''}` : times
}

/** "Lun–Sab 08:00–19:00 · Dom chiuso": raggruppa i giorni consecutivi uguali. */
export function summarizeHours(hours, itinerant = false) {
  const names = weekdayNames('short')
  const groups = []

  hours.forEach((day, index) => {
    const key = scheduleKey(day, itinerant)
    const last = groups[groups.length - 1]
    if (last && last.key === key) last.end = index
    else groups.push({ key, start: index, end: index, day })
  })

  return groups
    .map((group) => {
      const label = group.start === group.end ? names[group.start] : `${names[group.start]}–${names[group.end]}`
      const value = group.day.closed
        ? t('hours.closed').toLowerCase()
        : group.day.slots.map((slot) => `${slot.from}–${slot.to}`).join(', ')
      const place = itinerant && !group.day.closed ? group.day.place?.trim() : ''
      return place ? `${label} ${value} (${place})` : `${label} ${value}`
    })
    .join(' · ')
}
