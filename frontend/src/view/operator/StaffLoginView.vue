<script setup>
import { reactive, ref, computed } from 'vue'
import { useRoute, useRouter, RouterLink } from 'vue-router'
import { accediNegoziante } from '../../api/business.js'
const route = useRoute()
const router = useRouter()
const forcedRole = computed(() => route.meta.roleChoice || '')
const form = reactive({ email: '', password: '', role: forcedRole.value || 'negoziante' })
const message = ref('')
const loading = ref(false)
const ruoloEffettivo = computed(() => forcedRole.value || form.role)
async function submit() {
  if (!form.email || !form.password) return
  // Operatore: accesso ancora dimostrativo (backend in US-01/US-10); resta
  // locale ma la schermata lo dichiara, niente silenzio.
  if (ruoloEffettivo.value === 'operatore') {
    localStorage.setItem('qualit-role', 'operatore')
    localStorage.setItem('qualit-email', form.email)
    router.push('/operatori/dashboard')
    return
  }
  // Negoziante: login reale contro POST /negozi/login (JWT, D15).
  loading.value = true
  message.value = ''
  try {
    const esito = await accediNegoziante(form.email, form.password)
    localStorage.setItem('qualit-token', esito.token)
    localStorage.setItem('qualit-role', 'negoziante')
    localStorage.setItem('qualit-email', form.email)
    router.push('/business/dashboard')
  } catch (error) {
    message.value = error?.message
      ? `Accesso non riuscito: ${error.message}`
      : 'Accesso non riuscito. Riprova più tardi.'
    form.password = ''
  } finally {
    loading.value = false
  }
}
</script>
<template>
  <main class="auth-wrap">
    <section class="auth-card">
      <a href="/home.html" class="back-home">← Torna alla home</a>
      <span class="eyebrow">Quali.T · Accesso riservato</span>
      <h1>Entra nella tua area.</h1>
      <p>Accedi al pannello dedicato alla gestione del negozio o alla moderazione comunale.</p>
      <form @submit.prevent="submit">
        <div v-if="!forcedRole" class="field">
          <label for="role">Tipo di account</label>
          <select id="role" v-model="form.role"><option value="negoziante">Negoziante</option><option value="operatore">Operatore / amministratore</option></select>
        </div>
        <div v-else class="role-note">{{ forcedRole === 'operatore' ? 'Accesso operatore comunale' : 'Accesso negoziante' }}</div>
        <div class="field"><label for="email">E-mail</label><input id="email" v-model="form.email" type="email" autocomplete="username" required></div>
        <div class="field"><label for="password">Password</label><input id="password" v-model="form.password" type="password" autocomplete="current-password" required></div>
        <button class="main-button" type="submit" :disabled="loading">{{ loading ? 'Accesso in corso…' : 'Accedi' }}</button>
      </form>
      <p v-if="message" role="status">{{ message }}</p>
      <p v-else-if="ruoloEffettivo === 'operatore'" role="status">Accesso dimostrativo: il login operatore non è ancora collegato al backend (US-01/US-10).</p>
      <p v-if="!forcedRole" class="register-hint">Non hai ancora una vetrina? <RouterLink to="/business/registrazione">Registra il negozio</RouterLink></p>
    </section>
  </main>
</template>
