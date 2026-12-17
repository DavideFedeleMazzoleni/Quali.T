<script setup>
import { reactive, ref, computed } from 'vue'
import { useRoute, useRouter, RouterLink } from 'vue-router'
import { accediNegoziante, accediOperatore, salvaSessione } from '../../api/business.js'

// US-01 / T-12 (spec §8.3, C-02): superfici separate per percorso su questo
// stesso componente visivo. /business/login forza `negoziante`,
// /operatori/login forza `operatore`: nessun selettore di ruolo nel form e
// nessun bypass dimostrativo locale — entrambi i login chiamano il backend
// e salvano il JWT (pattern D15). Scostamento da MU-Fig.25 in MOCKUP-REVIEW.
const route = useRoute()
const router = useRouter()
const ruoloEffettivo = computed(() => route.meta.surface === 'operatore' ? 'operatore' : 'negoziante')
const isOperatore = computed(() => ruoloEffettivo.value === 'operatore')
const form = reactive({ email: '', password: '' })
const message = ref('')
const loading = ref(false)

async function submit() {
  if (!form.email || !form.password || loading.value) return
  loading.value = true
  message.value = ''
  try {
    const esito = isOperatore.value
      ? await accediOperatore(form.email, form.password)
      : await accediNegoziante(form.email, form.password)
    salvaSessione({
      ...esito,
      ruolo: esito?.ruolo ?? ruoloEffettivo.value,
    })
    router.push(isOperatore.value ? '/operatori/dashboard' : '/business/dashboard')
  } catch (error) {
    // US-01 / F-09: la distinzione usa il campo `codice` della risposta API
    // (forma { error, codice }, business.js) oltre al testo libero. I testi
    // restano in italiano e non rivelano piu' di quanto il server gia'
    // distingua (ACCOUNT_SOSPESO solo a password corretta, spec §4.5).
    const MESSAGGI_PER_CODICE = {
      CREDENZIALI_NON_VALIDE: 'Accesso non riuscito: email o password non valide.',
      ACCOUNT_SOSPESO: 'Accesso non riuscito: questo account è sospeso.',
      EMAIL_NON_CONFERMATA: 'Accesso non riuscito: email da confermare prima di accedere.',
    }
    message.value = MESSAGGI_PER_CODICE[error?.codice]
      ?? (error?.message
        ? `Accesso non riuscito: ${error.message}`
        : 'Accesso non riuscito. Riprova più tardi.')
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
      <p>{{ isOperatore ? 'Accedi al pannello di moderazione comunale.' : 'Accedi al pannello dedicato alla gestione del negozio.' }}</p>
      <form @submit.prevent="submit">
        <div class="role-note">{{ isOperatore ? 'Accesso operatore comunale' : 'Accesso negoziante' }}</div>
        <div class="field"><label for="email">E-mail</label><input id="email" v-model="form.email" type="email" autocomplete="username" required></div>
        <div class="field"><label for="password">Password</label><input id="password" v-model="form.password" type="password" autocomplete="current-password" required></div>
        <button class="main-button" type="submit" :disabled="loading">{{ loading ? 'Accesso in corso…' : 'Accedi' }}</button>
      </form>
      <p v-if="message" role="status">{{ message }}</p>
      <p class="register-hint">
        <RouterLink :to="isOperatore ? '/operatori/reset-password' : '/business/reset-password'">Password dimenticata?</RouterLink>
      </p>
      <p v-if="!isOperatore" class="register-hint">Non hai ancora una vetrina? <RouterLink to="/business/registrazione">Registra il negozio</RouterLink></p>
    </section>
  </main>
</template>
