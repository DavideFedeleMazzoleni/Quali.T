<script setup>
import '../../assets/css/operator/user-moderation.css'
import { ref } from 'vue'

import { intlLocale, t } from '../../i18n'

const reports = ref([
  {
    id: 'SEG-102',
    user: 'account_•••42',
    reasonKey: 'operator.user.reason1',
    date: '2026-11-20',
    status: 'pending',
    detailKey: 'operator.user.detail1',
  },
  {
    id: 'SEG-099',
    user: 'account_•••18',
    reasonKey: 'operator.user.reason2',
    date: '2026-11-18',
    status: 'pending',
    detailKey: 'operator.user.detail2',
  },
])

const feedback = ref('')

const formatDate = (value) => new Date(`${value}T12:00:00`).toLocaleDateString(intlLocale())

function act(report, action) {
  report.status = action
  feedback.value = t('operator.user.feedback', { id: report.id, action: t(`operator.status.${action}`).toLowerCase() })
}
</script>
<template>
<main class="page-shell">
  <header class="page-heading">
    <div>
      <h1>{{ t('operator.user.title') }}</h1>
      <p>{{ t('operator.user.lead') }}</p>
    </div>
  </header>

  <section class="data-grid">
    <article class="data-card">
      <p>{{ t('operator.metric.reports') }}</p>
      <div class="metric">
        {{ reports.filter((report) => report.status === 'pending').length }}
      </div>
    </article>

    <article class="data-card">
      <p>{{ t('operator.user.toVerify') }}</p>
      <div class="metric">{{ reports.length }}</div>
    </article>

    <article class="data-card">
      <p>{{ t('operator.user.privacy') }}</p>
      <div class="metric">OK</div>
      <p>{{ t('operator.user.masked') }}</p>
    </article>
  </section>

  <section class="panel">
    <h2>{{ t('operator.user.received') }}</h2>

    <article
      v-for="report in reports"
      :key="report.id"
      class="report-card"
    >
      <div class="report-head">
        <strong>{{ report.id }} · {{ report.user }}</strong>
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
          @click="act(report, 'accountSuspended')"
        >
          {{ t('operator.suspendAccount') }}
        </button>
      </div>
    </article>
  </section>

  <p v-if="feedback" class="feedback" role="status">
    {{ feedback }}
  </p>
</main>
</template>
