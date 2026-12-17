<script setup>
import { computed, reactive, ref } from 'vue'
import { useRoute, RouterLink } from 'vue-router'
import { cambiaPassword } from '../../api/business.js'

// US-01 / T-12: cambio password autenticato negozio/operatore (spec §8.2/§8.3).
// Superficie forzata dal percorso; a successo l'API layer sostituisce
// `qualit-token` con la nuova SessioneResponse 200 (S13), nessun re-login.
const route = useRoute()
const isOperatore = computed(() => route.meta.surface === 'operatore')
const dashboardPath = computed(() => (isOperatore.value ? '/operatori/dashboard' : '/business/dashboard'))

const form = reactive({ attuale: '', nuova: '', conferma: '' })
const message = ref('')
const errorMessage = ref('')
const loading = ref(false)

async function submit() {
  if (loading.value) return
  if (!form.attuale || !form.nuova || !form.conferma) {
    errorMessage.value = 'Compila tutti i campi.'
    return
  }
  if (form.nuova !== form.conferma) {
    errorMessage.value = 'Le password non coincidono.'
    return
  }
  loading.value = true
  message.value = ''
  errorMessage.value = ''
  try {
    await cambiaPassword(form.attuale, form.nuova, { operatore: isOperatore.value })
    message.value = 'Password aggiornata: la sessione è stata rinnovata automaticamente.'
    form.attuale = ''
    form.nuova = ''
    form.conferma = ''
  } catch (error) {
    errorMessage.value = error?.message
      ? `Cambio password non riuscito: ${error.message}`
      : 'Cambio password non riuscito. Riprova più tardi.'
  } finally {
    loading.value = false
  }
}
</script>
<template>
  <main class="page-shell">
    <header class="page-heading">
      <div>
        <span class="eyebrow">{{ isOperatore ? 'Area operatore · Comune' : 'Area negoziante' }}</span>
        <h1>Cambia password</h1>
        <p>Le sessioni precedenti vengono invalidate: resti collegato con la nuova password.</p>
      </div>
    </header>
    <section class="panel">
      <form @submit.prevent="submit">
        <div class="field">
          <label for="password-attuale">Password attuale</label>
          <input id="password-attuale" v-model="form.attuale" type="password" autocomplete="current-password" required>
        </div>
        <div class="field">
          <label for="nuova-password">Nuova password</label>
          <input id="nuova-password" v-model="form.nuova" type="password" autocomplete="new-password" required>
        </div>
        <div class="field">
          <label for="conferma-password">Conferma password</label>
          <input id="conferma-password" v-model="form.conferma" type="password" autocomplete="new-password" required>
        </div>
        <div class="actions">
          <button class="main-button" type="submit" :disabled="loading">{{ loading ? 'Aggiornamento in corso…' : 'Cambia password' }}</button>
          <RouterLink class="inline-link" :to="dashboardPath">Torna alla dashboard</RouterLink>
        </div>
      </form>
      <p v-if="errorMessage" class="feedback feedback--error" role="alert">{{ errorMessage }}</p>
      <p v-else-if="message" class="feedback" role="status">{{ message }}</p>
    </section>
  </main>
</template>
