<script setup>
import { ref } from 'vue'

import { intlLocale, t } from '../../i18n'

const reports = ref([
  {
    id: 'NEG-041',
    shop: 'Orto di Casa',
    reasonKey: 'operator.shop.reason1',
    date: '2026-11-19',
    status: 'pending',
    detailKey: 'operator.shop.detail1',
  },
  {
    id: 'NEG-038',
    shop: 'Bottega Verde',
    reasonKey: 'operator.shop.reason2',
    date: '2026-11-17',
    status: 'pending',
    detailKey: 'operator.shop.detail2',
  },
])

const feedback = ref('')

const formatDate = (value) => new Date(`${value}T12:00:00`).toLocaleDateString(intlLocale())

function act(report, action) {
  report.status = action
  feedback.value = t('operator.shop.feedback', { id: report.id, action: t(`operator.status.${action}`).toLowerCase() })
}
</script>
<template>
<main class="page-shell">
  <header class="page-heading">
    <div>
      <h1>{{ t('operator.shop.title') }}</h1>
      <p>{{ t('operator.shop.lead') }}</p>
    </div>
  </header>

  <section class="panel">
    <article
      v-for="report in reports"
      :key="report.id"
      class="report-card"
    >
      <div class="report-head">
        <strong>{{ report.id }} · {{ report.shop }}</strong>
        <span
          class="status"
          :class="{ warning: report.status === 'pending' }"
        >
          {{ t(`operator.status.${report.status}`) }}
        </span>
      </div>

      <p><strong>{{ t(report.reasonKey) }}</strong> · {{ formatDate(report.date) }}</p>
      <p>{{ t(report.detailKey) }}</p>

      <div class="actions">
        <button
          type="button"
          class="button-small"
          @click="act(report, 'reviewed')"
        >
          {{ t('operator.markReviewed') }}
        </button>
        <button
          type="button"
          class="button-small button-secondary"
          @click="act(report, 'reminded')"
        >
          {{ t('operator.sendReminder') }}
        </button>
        <button
          type="button"
          class="button-small danger-button"
          @click="act(report, 'shopSuspended')"
        >
          {{ t('operator.limitSuspend') }}
        </button>
      </div>
    </article>
  </section>

  <p v-if="feedback" class="feedback" role="status">
    {{ feedback }}
  </p>
</main>
</template>
