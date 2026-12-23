
<script setup>
import '../../assets/css/business/promotions.css'
import { onBeforeUnmount, reactive, ref } from 'vue'

import { intlLocale, t } from '../../i18n'

const form = reactive({
  title: '',
  type: 'percentuale',
  value: '',
  start: '',
  end: '',
})

const offers = ref([
  {
    titleKey: 'promotions.demoTitle',
    type: '-15%',
    end: '2026-11-30',
  },
])

const message = ref('')
let messageTimer = null

function formatDate(value) {
  const date = new Date(`${value}T12:00:00`)
  return Number.isNaN(date.getTime()) ? value : date.toLocaleDateString(intlLocale())
}

function create() {
  const promotionType =
    form.type === 'percentuale'
      ? `-${form.value}%`
      : form.type === '2x1'
        ? '2x1'
        : `€ ${form.value}`

  offers.value.push({
    title: form.title,
    type: promotionType,
    end: form.end,
  })

  message.value = t('promotions.added')
  clearTimeout(messageTimer)
  messageTimer = setTimeout(() => (message.value = ''), 5000)

  form.title = ''
  form.type = 'percentuale'
  form.value = ''
  form.start = ''
  form.end = ''
}

onBeforeUnmount(() => clearTimeout(messageTimer))
</script>

<template>
  <main class="page-shell">

    <!-- INTESTAZIONE -->
    <header class="dashboard-topbar">
      <div class="dashboard-breadcrumb">
        <span>{{ t('nav.businessArea') }}</span>
        <span class="breadcrumb-separator">/</span>
        <strong>{{ t('nav.promotions') }}</strong>
      </div>
    </header>

    <!-- TITOLO PAGINA -->
    <div class="business-page-header page-heading">
      <div>
        <h1>{{ t('promotions.title') }}</h1>
        <p>{{ t('promotions.lead') }}</p>
      </div>
    </div>

    <!-- LAYOUT PRINCIPALE -->
    <div class="promotions-layout">

      <!-- FORM NUOVA PROMOZIONE -->
      <section class="panel promotion-editor">
        <h2>{{ t('promotions.new') }}</h2>

        <form class="form-grid" @submit.prevent="create">

          <div class="field full">
            <label for="title">{{ t('promotions.fieldTitle') }}</label>
            <input
              id="title"
              v-model="form.title"
              :placeholder="t('promotions.titlePlaceholder')"
              required
            />
          </div>

          <div class="field">
            <label for="type">{{ t('promotions.type') }}</label>
            <select id="type" v-model="form.type">
              <option value="percentuale">{{ t('promotions.typePercent') }}</option>
              <option value="2x1">2x1</option>
              <option value="fisso">{{ t('promotions.typeFixed') }}</option>
            </select>
          </div>

          <div class="field">
            <label for="value">{{ t('promotions.value') }}</label>
            <input
              id="value"
              v-model="form.value"
              type="number"
              min="0"
              step="0.01"
              :required="form.type !== '2x1'"
              :disabled="form.type === '2x1'"
              :placeholder="form.type === '2x1' ? t('promotions.notNeeded') : t('promotions.valuePlaceholder')"
            />
          </div>

          <div class="field">
            <label for="start">{{ t('promotions.start') }}</label>
            <input
              id="start"
              v-model="form.start"
              type="date"
            />
          </div>

          <div class="field">
            <label for="end">{{ t('promotions.end') }}</label>
            <input
              id="end"
              v-model="form.end"
              type="date"
              :min="form.start || undefined"
              required
            />
          </div>

          <div class="field full">
            <button type="submit">{{ t('promotions.create') }}</button>
          </div>

        </form>

        <!-- FEEDBACK -->
        <p v-if="message" role="status">
          {{ message }}
        </p>
      </section>

      <!-- OFFERTE ATTIVE -->
      <section class="panel promotion-list">
        <h2>{{ t('promotions.active') }}</h2>

        <div class="data-grid">

          <article
            v-for="(offer, index) in offers"
            :key="index"
            class="data-card"
          >
            <span class="eyebrow">
              {{ offer.type }}
            </span>

            <h2>{{ offer.titleKey ? t(offer.titleKey) : offer.title }}</h2>

            <p>{{ t('promotions.expires', { date: formatDate(offer.end) }) }}</p>
          </article>

          <!-- STATO VUOTO -->
          <div
            v-if="offers.length === 0"
            class="empty-offers"
          >
            <span aria-hidden="true">✦</span>
            <h3>{{ t('promotions.emptyTitle') }}</h3>
            <p>{{ t('promotions.emptyText') }}</p>
          </div>

        </div>
      </section>

    </div>
  </main>
</template>

