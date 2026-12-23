
<script setup>
import { ref, computed } from 'vue'

import { intlLocale, t, weekdayNames } from '../../i18n'
import { profile } from '../../states/profile'
import '../../assets/css/business/reservations.css'

const requests = ref([
  {
    code: 'QT-2026-0182',
    customer: 'Mario R.',
    date: '2026-11-22',
    time: '10:00',
    status: 'pending',
    items: [
      { id: 'miele', name: 'Miele di castagno', qty: 2, picked: true },
      { id: 'confettura', name: 'Confettura di mirtilli', qty: 1, picked: true },
      { id: 'olio', name: 'Olio extravergine d’oliva', qty: 1, picked: true },
    ],
  },
  {
    code: 'QT-2026-0180',
    customer: 'Giulia P.',
    date: '2026-11-22',
    time: '09:30',
    status: 'confirmed',
    items: [{ id: 'miele', name: 'Miele di castagno', qty: 1, picked: true }],
  },
])

const today = new Date()

// Calendario inizializzato sul mese della prima prenotazione.
// In produzione puoi usare: new Date(today.getFullYear(), today.getMonth(), 1)
const viewDate = ref(
  requests.value.length
    ? new Date(
        Number(requests.value[0].date.slice(0, 4)),
        Number(requests.value[0].date.slice(5, 7)) - 1,
        1
      )
    : new Date(today.getFullYear(), today.getMonth(), 1)
)

const selectedDate = ref(
  requests.value[0]?.date || formatDate(today)
)

const weekdays = computed(() => weekdayNames('short'))

function formatDate(date) {
  const year = date.getFullYear()
  const month = String(date.getMonth() + 1).padStart(2, '0')
  const day = String(date.getDate()).padStart(2, '0')

  return `${year}-${month}-${day}`
}

const monthLabel = computed(() => {
  return viewDate.value.toLocaleDateString(intlLocale(), {
    month: 'long',
    year: 'numeric'
  })
})

const calendarDays = computed(() => {
  const year = viewDate.value.getFullYear()
  const month = viewDate.value.getMonth()

  const firstDay = new Date(year, month, 1)
  const totalDays = new Date(year, month + 1, 0).getDate()

  // Lunedì = 0, domenica = 6
  const offset = (firstDay.getDay() + 6) % 7

  const days = []

  for (let i = 0; i < offset; i++) {
    days.push(null)
  }

  for (let day = 1; day <= totalDays; day++) {
    const date = formatDate(new Date(year, month, day))

    const dayRequests = requests.value.filter(
      request => request.date === date
    )

    days.push({
      day,
      date,
      count: dayRequests.length,
      hasPending: dayRequests.some(
        request => request.status === 'pending'
      ),
    })
  }

  return days
})

const selectedRequests = computed(() => {
  return requests.value
    .filter(request => request.date === selectedDate.value)
    .sort((a, b) => a.time.localeCompare(b.time))
})

const selectedLabel = computed(() => {
  const date = new Date(`${selectedDate.value}T12:00:00`)

  return date.toLocaleDateString(intlLocale(), {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric'
  })
})

function changeMonth(direction) {
  viewDate.value = new Date(
    viewDate.value.getFullYear(),
    viewDate.value.getMonth() + direction,
    1
  )
}

function selectDay(day) {
  if (!day) return
  selectedDate.value = day.date
}

const isOpen = (request) => request.status === 'pending' || request.status === 'confirmed'
const pickedCount = (request) => request.items.filter((item) => item.picked).length

/** Itineranti: la tappa dipende dal giorno della settimana del ritiro. */
function pickupPlace(request) {
  if (!profile.itinerante) return ''
  const weekday = (new Date(`${request.date}T12:00:00`).getDay() + 6) % 7
  const day = profile.hours[weekday]
  return day && !day.closed ? day.place : ''
}

/** Conferma solo i prodotti spuntati; gli altri restano segnati come non ritirati. */
function markDone(request) {
  if (!pickedCount(request)) return
  request.status = 'completed'
}

function noShow(request) {
  request.status = 'missed'
}

function goToToday() {
  const now = new Date()

  viewDate.value = new Date(
    now.getFullYear(),
    now.getMonth(),
    1
  )

  selectedDate.value = formatDate(now)
}
</script>


<template>
  <main class="page-shell reservation-page">

    <div class="booking-frame">

      <!-- HEADER -->
      <header class="dashboard-topbar">
        <div class="dashboard-breadcrumb">
          <span>{{ t('nav.businessArea') }}</span>
          <span class="breadcrumb-separator">/</span>
          <strong>{{ t('nav.reservations') }}</strong>
        </div>

      </header>

      <!-- MAIN TITLE -->
      <section class="business-page-header reservation-hero">

        <div class="hero-title business-page-header__content">
          <h1>{{ t('reservations.title') }}</h1>
          <p>{{ t('reservations.lead') }}</p>
        </div>
      </section>

      <!-- PROGRESS -->
      <nav class="booking-progress" aria-label="Reservation sections">
        <span class="progress-step is-active">
          <b>1.</b> Calendario
        </span>

        <span class="progress-line"></span>

        <span class="progress-step is-active">
          <b>2.</b> Prenotazioni
        </span>

        <span class="progress-line"></span>

        <span class="progress-step">
          <b>3.</b> Gestione
        </span>
      </nav>

      <!-- CONTENT -->
      <section class="reservation-layout">

        <!-- CALENDAR -->
        <section class="reservation-card calendar-panel">

          <div class="card-heading">
            <div>
              <span class="panel-eyebrow">01 — CALENDARIO</span>
              <h2>Seleziona una data</h2>
            </div>

            <span class="card-icon" aria-hidden="true">▦</span>
          </div>

          <div class="calendar-header">

            <button
              type="button"
              class="today-button"
              @click="goToToday"
            >
              {{ t('reservations.today') }}
            </button>

            <div class="calendar-navigation">

              <button
                type="button"
                :aria-label="t('reservations.prevMonth')"
                @click="changeMonth(-1)"
              >
                ‹
              </button>

              <strong>{{ monthLabel }}</strong>

              <button
                type="button"
                :aria-label="t('reservations.nextMonth')"
                @click="changeMonth(1)"
              >
                ›
              </button>

            </div>
          </div>

          <div class="calendar-grid">

            <div
              v-for="weekday in weekdays"
              :key="weekday"
              class="calendar-weekday"
            >
              {{ weekday }}
            </div>

            <button
              v-for="(day, index) in calendarDays"
              :key="day?.date || `empty-${index}`"
              type="button"
              class="calendar-day"
              :class="{
                'is-empty': !day,
                'is-selected': day?.date === selectedDate,
                'has-bookings': day?.count > 0,
                'has-pending': day?.hasPending
              }"
              :disabled="!day"
              @click="selectDay(day)"
            >
              <span v-if="day">{{ day.day }}</span>

              <span
                v-if="day?.count"
                class="booking-indicator"
              >
                {{ day.count }}
              </span>
            </button>

          </div>

          <div class="calendar-legend">
            <span>
              <i class="legend-dot legend-dot--booking"></i>
              {{ t('reservations.legendBookings') }}
            </span>

            <span>
              <i class="legend-dot legend-dot--pending"></i>
              {{ t('reservations.status.pending') }}
            </span>

            <span>
              <i class="legend-dot legend-dot--selected"></i>
              {{ t('reservations.legendSelected') }}
            </span>
          </div>

        </section>

        <!-- DAILY RESERVATIONS -->
        <section class="reservation-card agenda-panel">

          <div class="card-heading">
            <div>
              <span class="panel-eyebrow">02 — AGENDA</span>
              <h2>{{ t('reservations.bookingsFor') }}</h2>
              <p class="selected-date">{{ selectedLabel }}</p>
            </div>

            <span class="agenda-count">
              {{ t('reservations.count', {
                n: selectedRequests.length
              }) }}
            </span>
          </div>

          <div v-if="selectedRequests.length" class="agenda-list">

            <article
              v-for="request in selectedRequests"
              :key="request.code"
              class="agenda-item"
            >

              <div class="agenda-time">
                {{ request.time }}
              </div>

              <div class="agenda-content">

                <strong>{{ request.customer }}</strong>

                <small>{{ request.code }}</small>

                <span v-if="pickupPlace(request)" class="agenda-product">
                  {{ t('reservations.place', { place: pickupPlace(request) }) }}
                </span>

                <fieldset class="agenda-items">
                  <legend class="agenda-items__legend">
                    {{ t(request.status === 'completed' ? 'reservations.handed' : 'reservations.picked', { n: pickedCount(request), m: request.items.length }) }}
                  </legend>
                  <label
                    v-for="item in request.items"
                    :key="item.id"
                    class="agenda-line"
                    :class="{ 'is-skipped': !item.picked }"
                  >
                    <input v-model="item.picked" type="checkbox" :disabled="!isOpen(request)" />
                    <span>{{ item.name }} × {{ item.qty }}</span>
                  </label>
                </fieldset>

                <span
                  class="status"
                  :class="{
                    warning: request.status === 'pending',
                    confirmed: request.status === 'confirmed',
                    completed: request.status === 'completed',
                    missed: request.status === 'missed'
                  }"
                >
                  {{ t(`reservations.status.${request.status}`) }}
                </span>

              </div>

              <div class="agenda-actions">

                <button
                  v-if="request.status !== 'completed'"
                  type="button"
                  class="button-small"
                  :disabled="!pickedCount(request)"
                  @click="markDone(request)"
                >
                  {{ t('reservations.confirmPickup') }}
                </button>

                <button
                  v-if="
                    request.status !== 'missed' &&
                    request.status !== 'completed'
                  "
                  type="button"
                  class="button-small button-secondary"
                  @click="noShow(request)"
                >
                  {{ t('reservations.status.missed') }}
                </button>

              </div>

            </article>

          </div>

          <div v-else class="agenda-empty">
            <span aria-hidden="true">✧</span>
            <strong>{{ t('reservations.emptyTitle') }}</strong>
            <p>{{ t('reservations.emptyText') }}</p>
          </div>

          <div class="agenda-footer">
            <span>DATA SELEZIONATA</span>
            <strong>{{ selectedLabel }}</strong>
          </div>

        </section>

      </section>

      <!-- FOOTER -->
      <footer class="reservation-footer">
        <span>YOUR BUSINESS · YOUR APPOINTMENTS</span>
        <span>✦</span>
      </footer>

    </div>
  </main>
</template>

