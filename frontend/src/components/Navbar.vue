<script setup>
import { computed } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import LanguageSelector from './LanguageSelector.vue'

const props = defineProps({ role: { type: String, default: null } })
const emit = defineEmits(['logout'])
const route = useRoute()
const router = useRouter()
const isOperator = computed(() => props.role === 'operatore')
const links = computed(() => isOperator.value
  ? [
      { label: 'Panoramica', to: '/operatori/dashboard' },
      { label: 'Segnalazioni utenti', to: '/operatori/utenti' },
      { label: 'Segnalazioni negozi', to: '/operatori/negozi' },
      { label: 'Cambia password', to: '/operatori/cambio-password' },
    ]
  : [
      { label: 'Panoramica', to: '/business/dashboard' },
      { label: 'Catalogo', to: '/business/catalogo' },
      { label: 'Inserisci prodotti', to: '/business/prodotti' },
      { label: 'Promozioni', to: '/business/promozioni' },
      { label: 'Prenotazioni', to: '/business/prenotazioni' },
      { label: 'Cambia password', to: '/business/cambio-password' },
    ])
function logout() { emit('logout'); }
</script>

<template>
  <header class="qualit-navbar">
    <RouterLink class="qualit-brand" :to="isOperator ? '/operatori/dashboard' : '/business/dashboard'"><img src="../assets/logo.svg" alt="Quali.t"></RouterLink>
    <nav class="qualit-nav" :aria-label="isOperator ? 'Navigazione amministratore' : 'Navigazione negoziante'">
      <RouterLink v-for="link in links" :key="link.to" :to="link.to" :class="{ selected: route.path === link.to }">{{ link.label }}</RouterLink>
    </nav>
    <div class="qualit-nav-actions">
      <span class="role-label">{{ isOperator ? 'Operatore comunale' : 'Area negoziante' }}</span>
      <LanguageSelector />
      <button class="logout-button" type="button" @click="logout">Esci</button>
    </div>
  </header>
</template>
