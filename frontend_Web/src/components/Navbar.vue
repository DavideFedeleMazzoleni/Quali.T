<script setup>
import { computed } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import LanguageSelector from './LanguageSelector.vue'
import ProfileCard from './ProfileCard.vue'
import { t } from '../i18n'

const props = defineProps({
  role: { type: String, default: null },
  email: { type: String, default: '' },
})
const emit = defineEmits(['logout'])
const route = useRoute()
const isOperator = computed(() => props.role === 'operatore')
const links = computed(() => isOperator.value
  ? [
      { label: t('nav.overview'), to: '/operatori/dashboard', icon: '▦' },
      { label: t('nav.userReports'), to: '/operatori/utenti', icon: '☺︎' },
      { label: t('nav.shopReports'), to: '/operatori/negozi', icon: '🏷' },
      { label: t('nav.account'), to: '/account', icon: '⚙' },
    ]
  : [
      { label: t('nav.overview'), to: '/business/dashboard', icon: '▦' },
      { label: t('nav.catalog'), to: '/business/catalogo', icon: '⸙' },
      { label: t('nav.addProducts'), to: '/business/prodotti', icon: '+' },
      { label: t('nav.promotions'), to: '/business/promozioni', icon: '%' },
      { label: t('nav.reservations'), to: '/business/prenotazioni', icon: '🗓' },
      { label: t('nav.account'), to: '/account', icon: '⚙' },
    ])
</script>

<template>
  <aside class="qualit-navbar">
    <RouterLink class="qualit-brand" :to="isOperator ? '/operatori/dashboard' : '/business/dashboard'">
      <img src="../assets/logo.svg" alt="Quali.t">
    </RouterLink>
    <div class="sidebar-caption">{{ t('nav.menuCaption') }}</div>
    <nav class="qualit-nav" :aria-label="isOperator ? t('nav.adminNav') : t('nav.businessNav')">
      <RouterLink v-for="link in links" :key="link.to" :to="link.to"
        :class="{ selected: route.path === link.to }"
        :aria-current="route.path === link.to ? 'page' : undefined">
        <span class="nav-icon" aria-hidden="true">{{ link.icon }}</span>
        <span>{{ link.label }}</span>
        <span v-if="route.path === link.to" class="nav-current" aria-hidden="true"></span>
      </RouterLink>
    </nav>
    <div class="sidebar-bottom">
      <div class="sidebar-language"><LanguageSelector /></div>
      <ProfileCard :role="role" :email="email" @logout="emit('logout')" />
    </div>
  </aside>
</template>

<style scoped>
.qualit-navbar {
  position: fixed;
  inset: 0 auto 0 0;
  z-index: 1000;
  display: flex;
  flex-direction: column;
  width: 224px;
  min-height: 100vh;
  padding: var(--space-6) var(--space-4) var(--space-5);
  background: var(--green);
  border-right: 1px solid var(--border);
}
.qualit-brand {
  display: flex;
  align-items: center;
  min-height: 42px;
  margin: 0 var(--space-3) var(--space-10);
  text-decoration: none;
}
.qualit-brand img {
  width: 132px;
  max-height: 44px;
  object-fit: contain;
  object-position: left center;
}
.sidebar-caption {
  margin: 0 var(--space-3) var(--space-3);
  color: var(--cream);
  font-size: 0.58rem;
  font-weight: 750;
  letter-spacing: 0.13em;
}
.qualit-nav {
  display: grid;
  gap: var(--space-1);
}
.qualit-nav a {
  position: relative;
  display: flex;
  align-items: center;
  gap: var(--space-3);
  min-height: 44px;
  padding: 0 var(--space-3);
  border-radius: 14px 28px 14px 28px;
  color: var(--cream);
  font-size: 0.78rem;
  text-decoration: none;
  isolation: isolate;
  transition:
    background-color var(--transition),
    color var(--transition),
    border-radius 0.55s cubic-bezier(0.2, 0.7, 0.3, 1),
    transform var(--transition);
}
.qualit-nav a:hover {
  background: var(--cream-light);
  color: var(--green-dark);
  border-radius: 999px;
  transform: translateX(2px);
}
.qualit-nav a.selected {
  overflow: visible;
  background: var(--cream-light);
  color: var(--green-dark);
  font-weight: 750;
  border-radius: 5px;
  box-shadow: 0 5px 16px color-mix(in srgb, var(--green-dark) 12%, transparent);
  animation: nav-bubble-in 480ms cubic-bezier(0.2, 0.7, 0.3, 1) both;
}

@keyframes nav-bubble-in {
  0% { border-radius: 18px 999px 18px 999px; transform: scale(0.96); }
  55% { border-radius: 999px 24px 999px 24px; transform: scale(1.025); }
  100% { border-radius: 999px 18px 999px 18px; transform: scale(1); }
}
@keyframes nav-bubble-pop {
  0% { opacity: 0; transform: translateY(-50%) scale(0); }
  65% { opacity: 1; transform: translateY(-50%) scale(1.2); }
  100% { opacity: 1; transform: translateY(-50%) scale(1); }
}
.nav-icon {
  display: grid;
  place-items: center;
  width: 21px;
  font-size: 1rem;
}
.nav-current {
  position: absolute;
  right: 0;
  width: 3px;
  height: 22px;
  border-radius: 4px 0 0 4px;
  background: var(--terracotta);
  opacity: 0;
}
.sidebar-bottom {
  display: grid;
  gap: var(--space-4);
  margin-top: auto;
}

.sidebar-language {
  padding-left: var(--space-2);
  color: var(--white);
}
:global(.app-content--sidebar) {
  min-height: 100vh;
  
  margin-left: 224px;
}
@media (prefers-reduced-motion: reduce) {
  .qualit-nav a,
  .qualit-nav a.selected,
  .qualit-nav a.selected::after {
    animation: none;
    transition: none;
  }
}
@media (max-width: 850px) {
  .qualit-navbar {
    position: sticky;
    inset: auto;
    display: grid;
    grid-template-columns: 1fr auto;
    align-items: center;
    row-gap: var(--space-2);
    width: 100%;
    min-height: 0;
    padding: var(--space-3) var(--space-5);
    border-right: 0;
    border-bottom: 1px solid var(--border);
  }
  .qualit-brand {
    grid-area: 1 / 1;
    min-height: 30px;
    margin: 0;
  }
  .qualit-brand img {
    width: 112px;
    max-height: 32px;
  }
  .sidebar-caption,
  .sidebar-help,
  .sidebar-language {
    display: none;
  }
  .sidebar-bottom {
    grid-area: 1 / 2;
    display: flex;
    margin: 0;
  }
  .qualit-nav {
    grid-area: 2 / 1 / 3 / 3;
    display: flex;
    gap: var(--space-1);
    overflow-x: auto;
    padding-bottom: 2px;
  }
  .qualit-nav a {
    flex: none;
    min-height: 38px;
    padding: 0 var(--space-3);
    font-size: 0.7rem;
  }
  .nav-current {
    display: none;
  }
  :global(.app-content--sidebar) {
    margin-left: 0;
  }
}
</style>
