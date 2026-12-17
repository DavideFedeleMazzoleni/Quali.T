<script setup>
import { computed } from 'vue'
import { useRoute, useRouter, RouterView } from 'vue-router'
import Navbar from './components/Navbar.vue'
import CustomScrollbar from './components/CustomScrollbar.vue'
import NavbarGuest from './components/Navbar-home.vue'

const route = useRoute()
const router = useRouter()
const role = computed(() => { route.fullPath; return localStorage.getItem('qualit-role') })
const isGuest = computed(() => !role.value || route.meta.guest)
function logout() {
  // US-01 / T-12: il logout torna al login della superficie del ruolo uscito.
  const eraOperatore = localStorage.getItem('qualit-role') === 'operatore'
  localStorage.removeItem('qualit-token')
  localStorage.removeItem('qualit-role')
  localStorage.removeItem('qualit-email')
  router.push(eraOperatore ? '/operatori/login' : '/business/login')
}
</script>

<template>
  <div class="backoffice">
    <Navbar v-if="!isGuest" :role="role" @logout="logout" />
    <div class="app-content"><RouterView /></div>
    <footer v-if="!isGuest" class="backoffice-footer"></footer>
    <CustomScrollbar />
  </div>
</template>
