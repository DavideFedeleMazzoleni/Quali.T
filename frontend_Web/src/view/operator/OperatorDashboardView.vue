<script setup>
import { RouterLink } from 'vue-router'

import { t } from '../../i18n'

const metrics = [
  { label: 'operator.metric.citizens', value: '2.480' },
  { label: 'operator.metric.shops', value: '146' },
  { label: 'operator.metric.reports', value: '12' },
  { label: 'operator.metric.reviews', value: '7' },
]
</script>

<template>
<main class="page-shell">
    <header class="page-heading">
        <div>
            <h3>{{ t('operator.eyebrow') }}</h3>
            <h1>{{ t('operator.title') }}</h1>
            <p>{{ t('operator.lead') }}</p>
        </div>
        <span class="status">{{ t('profile.operator') }}</span>
    </header>
    <div class="data-grid">
        <article v-for="m in metrics" :key="m.label" class="data-card">
            <p>{{ t(m.label) }}</p>
            <div class="metric">{{ m.value }}</div>
            </article>
    </div>
    <section class="panel">
        <h2>{{ t('operator.toReview') }}</h2>
        <div class="data-row">
            <div>
                <strong>{{ t('nav.userReports') }}</strong>
                <p>{{ t('operator.userReportsText') }}</p>
            </div>
            <RouterLink class="inline-link" to="/operatori/utenti">{{ t('common.open') }} →</RouterLink>
        </div>
        <div class="data-row">
            <div>
                <strong>{{ t('nav.shopReports') }}</strong>
                <p>{{ t('operator.shopReportsText') }}</p>
            </div>
            <RouterLink class="inline-link" to="/operatori/negozi">{{ t('common.open') }} →</RouterLink>
        </div>
    </section>
</main>
</template>
