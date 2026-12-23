<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterView, useRoute, useRouter } from 'vue-router'

import CustomScrollbar from './components/CustomScrollbar.vue'
import Navbar from './components/Navbar.vue'
import NavbarGuest from './components/Navbar-home.vue'
import { clearLoggedUser } from './states/loggedUser'

const route = useRoute()
const router = useRouter()

const role = ref(localStorage.getItem('qualit-role'))
const email = ref(localStorage.getItem('qualit-email') || '')

function syncSession() {
  role.value = localStorage.getItem('qualit-role')
  email.value = localStorage.getItem('qualit-email') || ''
}

watch(() => route.fullPath, syncSession)
onMounted(() => window.addEventListener('qualit:session-change', syncSession))
onBeforeUnmount(() => window.removeEventListener('qualit:session-change', syncSession))

const isGuest = computed(() => !role.value || route.meta.guest)
const isPublicHome = computed(() => route.name === 'home' && !role.value)
const showSidebar = computed(() => !isGuest.value)

function logout() {
  localStorage.removeItem('qualit-role')
  localStorage.removeItem('qualit-email')
  clearLoggedUser()
  role.value = null
  email.value = ''
  router.replace('/')
}
</script>

<template>
  <div class="backoffice">
    <NavbarGuest v-if="isPublicHome" />
    <Navbar v-else-if="!isGuest" :role="role" :email="email" @logout="logout" />

    <div class="app-content" :class="{ 'app-content--sidebar': showSidebar }">
      <RouterView />
    </div>
    <CustomScrollbar />
  </div>
</template>
