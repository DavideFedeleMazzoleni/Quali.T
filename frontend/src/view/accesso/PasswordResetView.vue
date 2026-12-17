<script setup>
import { computed, reactive, ref } from 'vue'
import { useRoute, RouterLink } from 'vue-router'
import { richiediResetPassword, confermaResetPassword } from '../../api/business.js'

// US-01 / T-12: reset password web per negoziante e operatore (spec §8.2/§8.3).
// Superficie forzata dal percorso (meta.surface): nessun selettore di ruolo.
// Senza token: form richiesta (202 uniforme, messaggio generico sempre).
// Con token nel link (?token=...): form conferma; il token e' POSTato nel
// body e mai mostrato in UI. A successo si torna al login, nessun auto-login.
const route = useRoute()
const isOperatore = computed(() => route.meta.surface === 'operatore')
const loginPath = computed(() => (isOperatore.value ? '/operatori/login' : '/business/login'))
// US-01 / F-10: con hash history il token del link email sta solo dopo il
// `#` (es. #/business/reset-password?token=..., link assoluti da
// FRONTEND_BASE_URL, round c104dac) ed e' esposto da route.query. Nessun
// fallback su window.location.search: quella stringa e' prima del `#` e
// con questo router non contiene mai il token.
const tokenDalLink = computed(() => (typeof route.query.token === 'string' ? route.query.token : ''))
const inConferma = computed(() => !!tokenDalLink.value)

const form = reactive({ email: '', nuovaPassword: '', confermaPassword: '' })
const message = ref('')
const errorMessage = ref('')
const loading = ref(false)
const completato = ref(false)

async function submitRichiesta() {
  if (!form.email || loading.value) return
  loading.value = true
  message.value = ''
  errorMessage.value = ''
  try {
    await richiediResetPassword(form.email, { operatore: isOperatore.value })
    // Messaggio identico per email nota, ignota, non attiva o in cooldown.
    message.value = "Se l'indirizzo è registrato, riceverai un'email per reimpostare la password."
    completato.value = true
  } catch (error) {
    errorMessage.value = error?.message
      ? `Richiesta non riuscita: ${error.message}`
      : 'Richiesta non riuscita. Riprova più tardi.'
  } finally {
    loading.value = false
  }
}

async function submitConferma() {
  if (loading.value) return
  if (!form.nuovaPassword || !form.confermaPassword) {
    errorMessage.value = 'Inserisci la nuova password e la sua conferma.'
    return
  }
  if (form.nuovaPassword !== form.confermaPassword) {
    errorMessage.value = 'Le password non coincidono.'
    return
  }
  loading.value = true
  message.value = ''
  errorMessage.value = ''
  try {
    const esito = await confermaResetPassword(tokenDalLink.value, form.nuovaPassword, {
      operatore: isOperatore.value,
    })
    message.value = esito?.message ?? 'Password aggiornata, accedi con la nuova password.'
    completato.value = true
    form.nuovaPassword = ''
    form.confermaPassword = ''
  } catch (error) {
    errorMessage.value = error?.message
      ? `Reimpostazione non riuscita: ${error.message}`
      : 'Reimpostazione non riuscita. Riprova più tardi.'
  } finally {
    loading.value = false
  }
}

function submit() {
  return inConferma.value ? submitConferma() : submitRichiesta()
}
</script>
<template>
  <main class="auth-wrap">
    <section class="auth-card">
      <RouterLink class="back-home" :to="loginPath">← Torna al login</RouterLink>
      <span class="eyebrow">Quali.T · Recupero password</span>
      <h1>{{ inConferma ? 'Reimposta la password.' : 'Password dimenticata?' }}</h1>
      <p v-if="inConferma">Scegli una nuova password per il tuo account.</p>
      <p v-else>Inserisci la tua email: se è registrata, riceverai un messaggio per reimpostare la password.</p>
      <form @submit.prevent="submit">
        <template v-if="inConferma">
          <div class="field">
            <label for="nuova-password">Nuova password</label>
            <input id="nuova-password" v-model="form.nuovaPassword" type="password" autocomplete="new-password" required>
          </div>
          <div class="field">
            <label for="conferma-password">Conferma password</label>
            <input id="conferma-password" v-model="form.confermaPassword" type="password" autocomplete="new-password" required>
          </div>
          <button class="main-button" type="submit" :disabled="loading">{{ loading ? 'Aggiornamento in corso…' : 'Reimposta password' }}</button>
        </template>
        <template v-else>
          <div class="field">
            <label for="email">E-mail</label>
            <input id="email" v-model="form.email" type="email" autocomplete="username" required>
          </div>
          <button class="main-button" type="submit" :disabled="loading">{{ loading ? 'Invio in corso…' : 'Invia email per reimpostare la password' }}</button>
        </template>
      </form>
      <p v-if="errorMessage" class="feedback feedback--error" role="alert">{{ errorMessage }}</p>
      <p v-else-if="message" class="feedback" role="status">{{ message }}</p>
      <p v-if="completato && inConferma" class="register-hint">
        <RouterLink :to="loginPath">Torna al login</RouterLink>
      </p>
    </section>
  </main>
</template>
