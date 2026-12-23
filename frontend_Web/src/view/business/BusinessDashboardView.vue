
<script setup>
import { computed, ref } from 'vue'
import { RouterLink } from 'vue-router'

import { intlLocale, t, weekdayNames } from '../../i18n'
import { profile } from '../../states/profile'
import '../../assets/css/business/dashboard.css'


// Ricerca prodotti
const search = ref('')

// Metriche
const metrics = [
  {
    label: 'dash.metric.visits',
    value: '1.248',
    note: 'dash.metric.visitsNote',
    tone: 'positive',
    mark: '↗'
  },
  {
    label: 'dash.metric.bookings',
    value: '42',
    note: 'dash.metric.bookingsNote',
    tone: 'neutral',
    mark: '▤'
  },
  {
    label: 'dash.metric.products',
    value: '128',
    note: 'dash.metric.productsNote',
    tone: 'warning',
    mark: '◇'
  },
  {
    label: 'dash.metric.promos',
    value: '3',
    note: 'dash.metric.promosNote',
    tone: 'neutral',
    mark: '%'
  }
]

// Visite settimanali
const weeklyValues = [145, 171, 158, 210, 186, 232, 190]
const weeklyViews = computed(() =>
  weekdayNames('short').map((day, index) => ({ day, value: weeklyValues[index] })),
)

// Generazione dinamica del grafico
const chartPoints = computed(() => {
  return weeklyViews.value.map((item, index) => ({
    x: (index / (weeklyViews.value.length - 1)) * 700,
    y: 190 - (item.value / 250) * 170
  }))
})

const chartLine = computed(() => {
  return chartPoints.value
    .map((point, index) =>
      `${index === 0 ? 'M' : 'L'} ${point.x} ${point.y}`
    )
    .join(' ')
})

const chartArea = computed(() => {
  const points = chartPoints.value

  if (!points.length) return ''

  return `${chartLine.value} L 700 190 L 0 190 Z`
})

// Prodotti
const topProducts = [
  {
    name: 'Miele di castagno',
    orders: 38,
    category: 'Conserve e miele',
    symbol: 'M'
  },
  {
    name: 'Confettura di pere',
    orders: 29,
    category: 'Confetture',
    symbol: 'P'
  },
  {
    name: 'Latte crudo di mucca',
    orders: 24,
    category: 'Latticini',
    symbol: 'L'
  },
  {
    name: 'Pane di segale',
    orders: 19,
    category: 'Panetteria',
    symbol: 'S'
  },
  {
    name: 'Olio extravergine',
    orders: 11,
    category: 'Oli e condimenti',
    symbol: 'O'
  }
]

const filteredProducts = computed(() => {
  const query = search.value.trim().toLowerCase()

  if (!query) return topProducts

  return topProducts.filter(product =>
    `${product.name} ${product.category}`
      .toLowerCase()
      .includes(query)
  )
})

// Promozioni
const promotions = [
  {
    name: 'dash.promo.autumn',
    detail: 'dash.promo.autumnDetail',
    status: 'dash.status.active',
    active: true
  },
  {
    name: 'dash.promo.honey',
    detail: 'dash.promo.honeyDetail',
    status: 'dash.status.active',
    active: true
  },
  {
    name: 'dash.promo.apples',
    detail: 'dash.promo.applesDetail',
    status: 'dash.status.ending',
    active: false
  }
]

// Attività recenti
const recentActivity = [
  {
    initials: 'MR',
    name: 'Maria Rossi',
    item: 'Miele di castagno',
    time: '10:50',
    status: 'dash.status.toConfirm',
    kind: 'warning'
  },
  {
    initials: 'LB',
    name: 'Luca Bianchi',
    item: 'Confettura di pere',
    time: '09:30',
    status: 'dash.status.confirmed',
    kind: 'success'
  },
  {
    initials: 'AF',
    name: 'Anna Ferri',
    item: 'Pane di segale',
    time: 'dash.yesterday',
    status: 'dash.status.missed',
    kind: 'warning'
  }
]

// Saluto in base all'ora, con il nome dell'attività se disponibile
const greeting = computed(() => {
  const hour = new Date().getHours()
  const key = hour < 12 ? 'dash.goodMorning' : hour < 18 ? 'dash.goodAfternoon' : 'dash.goodEvening'
  return t(key, { name: profile.owner || profile.businessName || t('dash.defaultName') })
})

// Data corrente
const today = computed(() => {
  return new Date().toLocaleDateString(intlLocale(), {
    weekday: 'long',
    day: 'numeric',
    month: 'long'
  })
})
</script>

<template>
  <main class="page-shell">

    <!-- HEADER -->
    <header class="dashboard-topbar">

      <div class="dashboard-breadcrumb">
        <span>{{ t('nav.businessArea') }}</span>
        <span class="breadcrumb-separator">/</span>
        <strong>{{ t('nav.overview') }}</strong>
      </div>
    </header>

    <!-- BENVENUTO -->
    <section class="business-page-header dashboard-welcome">
      <div>
        <h1>
          {{ greeting }} <span>☘︎</span>
        </h1>
      </div>

      <div class="welcome-date">
        <span class="date-icon">▦</span>

        <span>
          <small>{{ t('dash.today') }}</small>
          <strong>{{ today }}</strong>
        </span>
      </div>

    </section>

    <!-- METRICHE -->
    <section
      class="dashboard-metrics"
      :aria-label="t('dash.summary')"
    >

      <article
        v-for="(metric, index) in metrics"
        :key="metric.label"
        class="metric-card"
      >

        <div class="metric-card-top">
          <span>{{ t(metric.label) }}</span>

          <span
            class="metric-icon"
            :class="`metric-icon--${metric.tone}`"
          >
            {{ metric.mark }}
          </span>
        </div>

        <strong class="metric-value">
          {{ metric.value }}
        </strong>

        <p
          :class="[
            'metric-note',
            `metric-note--${metric.tone}`
          ]"
        >
          <span v-if="metric.tone === 'positive'">↗</span>
          {{ t(metric.note) }}
        </p>

        <div
          class="metric-accent"
          :class="`metric-accent--${index + 1}`"
        ></div>

      </article>
    </section>

    <!-- GRIGLIA PRINCIPALE -->
    <div class="dashboard-main-grid">

      <!-- GRAFICO -->
      <section class="dashboard-panel trend-panel">

        <div class="panel-heading">

          <div>
            <p class="panel-eyebrow">{{ t('dash.trend') }}</p>
            <h2>{{ t('dash.visitsTitle') }}</h2>

            <p class="panel-description">
              {{ t('dash.visitsLead') }}
            </p>
          </div>

          <RouterLink
            class="panel-link"
            to="/business/catalogo"
          >
            {{ t('dash.openCatalog') }} <span>↗</span>
          </RouterLink>

        </div>

        <div class="trend-summary">
          <strong>1.248</strong>
          <span class="trend-positive">↗ 18,4%</span>
          <small>{{ t('dash.vsPrevious') }}</small>
        </div>

        <div
          class="chart"
          role="img"
          :aria-label="t('dash.chartLabel')"
        >

          <div class="chart-scale">
            <span>250</span>
            <span>200</span>
            <span>150</span>
            <span>100</span>
            <span>50</span>
            <span>0</span>
          </div>

          <div class="chart-plot">

            <div class="chart-gridlines">
              <i v-for="line in 6" :key="line"></i>
            </div>

            <svg
              class="chart-line"
              viewBox="0 0 700 190"
              preserveAspectRatio="none"
              aria-hidden="true"
            >

              <defs>
                <linearGradient
                  id="visitFill"
                  x1="0"
                  x2="0"
                  y1="0"
                  y2="1"
                >
                  <stop
                    offset="0%"
                    stop-color="var(--green)"
                    stop-opacity=".24"
                  />
                  <stop
                    offset="100%"
                    stop-color="var(--green)"
                    stop-opacity="0"
                  />
                </linearGradient>
              </defs>

              <path
                :d="chartArea"
                fill="url(#visitFill)"
              />

              <path
                :d="chartLine"
                fill="none"
                stroke="var(--green)"
                stroke-width="3.5"
                stroke-linecap="round"
                stroke-linejoin="round"
              />


            </svg>

            <div class="chart-labels">
              <span
                v-for="item in weeklyViews"
                :key="item.day"
              >
                {{ item.day }}
              </span>
            </div>

          </div>
        </div>
      </section>

      <!-- PRODOTTI -->
      <section class="dashboard-panel insights-panel">

        <div class="panel-heading">

          <div>
            <p class="panel-eyebrow">{{ t('dash.yourShop') }}</p>
            <h2>{{ t('dash.topProducts') }}</h2>
          </div>

          <RouterLink
            class="icon-link"
            to="/business/catalogo"
            :aria-label="t('dash.goCatalog')"
          >
            ↗
          </RouterLink>

        </div>

        <!-- RICERCA -->
        <div class="product-search">
          <input
            v-model="search"
            type="search"
            :placeholder="t('catalog.search')"
            :aria-label="t('catalog.search')"
          />
        </div>

        <div
          v-if="search"
          class="product-search-hint"
        >
          {{ t('dash.resultsFor', { q: search }) }}
        </div>

        <ol class="top-products-list">

          <li
            v-for="(product, index) in filteredProducts"
            :key="product.name"
          >

            <span
              class="product-thumb"
              :class="`product-thumb--${index + 1}`"
            >
              {{ product.symbol }}
            </span>

            <span class="product-info">
              <strong>{{ product.name }}</strong>
              <small>{{ product.category }}</small>
            </span>

            <span class="product-orders">
              <strong>{{ product.orders }}</strong>
              <small>{{ t('dash.orders') }}</small>
            </span>

          </li>

          <li
            v-if="!filteredProducts.length"
            class="empty-search"
          >
            {{ t('catalog.emptyTitle') }}
          </li>

        </ol>

        <RouterLink
          class="text-link"
          to="/business/catalogo"
        >
          {{ t('dash.viewAll') }} <span>→</span>
        </RouterLink>

      </section>
    </div>

    <!-- GRIGLIA INFERIORE -->
    <div class="dashboard-bottom-grid">

      <!-- ATTIVITÀ -->
      
<section class="dashboard-panel activity-panel">

  <div class="panel-heading">
    <div>
      <p class="panel-eyebrow">{{ t('dash.updates') }}</p>
      <h2>{{ t('dash.recentBookings') }}</h2>
    </div>

    <RouterLink
      class="panel-link"
      to="/business/prenotazioni"
    >
      {{ t('dash.seeAll') }} <span>↗</span>
    </RouterLink>
  </div>

  <div class="activity-table">

    <div class="activity-row activity-row--head">
      <span>{{ t('dash.col.customer') }}</span>
      <span>{{ t('dash.col.product') }}</span>
      <span>{{ t('dash.col.time') }}</span>
      <span>{{ t('dash.col.status') }}</span>
    </div>

    <div
      v-for="activity in recentActivity"
      :key="activity.name"
      class="activity-row"
    >

      <span class="activity-customer">
        <i>{{ activity.initials }}</i>
        <strong>{{ activity.name }}</strong>
      </span>

      <span class="activity-item">
        {{ activity.item }}
      </span>

      <span class="activity-time">
        {{ activity.time.startsWith('dash.') ? t(activity.time) : activity.time }}
      </span>

      <span class="activity-status-cell">
        <em
          :class="[
            'activity-status',
            `activity-status--${activity.kind}`
          ]"
        >
          {{ t(activity.status) }}
        </em>
      </span>

    </div>

  </div>
</section>


      <!-- PROMOZIONI -->
      <section class="dashboard-panel promotions-panel">

        <div class="panel-heading">

          <div>
            <p class="panel-eyebrow">{{ t('dash.featured') }}</p>
            <h2>{{ t('dash.yourPromos') }}</h2>
          </div>

          <RouterLink
            class="icon-link"
            to="/business/promozioni"
            :aria-label="t('dash.managePromos')"
          >
            ↗
          </RouterLink>

        </div>

        <div class="promotion-list">

          <div
            v-for="promotion in promotions"
            :key="promotion.name"
            class="promotion-row"
          >

            <span class="promotion-symbol">%</span>

            <div class="promotion-copy">
              <strong>{{ t(promotion.name) }}</strong>
              <small>{{ t(promotion.detail) }}</small>
            </div>

            <span
              :class="[
                'promotion-status',
                {
                  'promotion-status--ending': !promotion.active
                }
              ]"
            >
              {{ t(promotion.status) }}
            </span>

          </div>

        </div>

        <RouterLink
          class="text-link"
          to="/business/promozioni"
        >
          {{ t('dash.managePromos') }} <span>→</span>
        </RouterLink>

      </section>
    </div>

  </main>
</template>
