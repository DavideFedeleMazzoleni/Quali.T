<script setup>
import { reactive, ref } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import { registraNegozio } from '../../api/business.js'

// US-06 / T4: form strutturato collegato a POST /negozi (contratto in
// backend/src/negozi/negozio.validation.js e docs/oas3.yaml, sezione /negozi).
const router = useRouter()
const giorni = [
  { value: 'lun', label: 'Lunedì' },
  { value: 'mar', label: 'Martedì' },
  { value: 'mer', label: 'Mercoledì' },
  { value: 'gio', label: 'Giovedì' },
  { value: 'ven', label: 'Venerdì' },
  { value: 'sab', label: 'Sabato' },
  { value: 'dom', label: 'Domenica' },
]
const form = reactive({
  nome: '',
  email: '',
  password: '',
  telefono: '',
  tipo: 'permanente',
  via: '',
  civico: '',
  comune: 'Trento',
  cap: '',
  orari: [{ g_set: 'lun', ora_aper: '08:00', ora_chius: '18:00' }],
})
const message = ref('')
const error = ref('')
const submitting = ref(false)

function aggiungiOrario() {
  form.orari.push({ g_set: 'mar', ora_aper: '08:00', ora_chius: '18:00' })
}

function rimuoviOrario(indice) {
  if (form.orari.length > 1) form.orari.splice(indice, 1)
}

function orariValidi() {
  const giorniVisti = new Set()
  return form.orari.every((orario) => {
    if (!orario.ora_aper || !orario.ora_chius || orario.ora_aper >= orario.ora_chius) return false
    if (giorniVisti.has(orario.g_set)) return false
    giorniVisti.add(orario.g_set)
    return true
  })
}

async function submit() {
  message.value = ''
  error.value = ''
  if (!orariValidi()) {
    error.value = 'Controlla gli orari di apertura: serve almeno un intervallo valido per giorno, senza giorni duplicati.'
    return
  }

  const payload = {
    nome: form.nome,
    email: form.email,
    password: form.password,
    tipo: form.tipo,
    posizioni: [{
      via: form.via,
      civico: form.civico,
      comune: form.comune,
      cap: form.cap,
      orari: form.orari,
    }],
  }
  if (form.telefono) payload.telefono = form.telefono

  submitting.value = true
  try {
    await registraNegozio(payload)
    message.value = 'Registrazione completata. Ora puoi accedere alla tua area business.'
    setTimeout(() => router.push('/business/login'), 1100)
  } catch (err) {
    error.value = err?.message
      ? `Registrazione non riuscita: ${err.message}`
      : 'Registrazione non riuscita. Riprova più tardi.'
  } finally {
    submitting.value = false
  }
}
</script>
<template>

<main class="wide-auth">
  <a href="/home.html" class="back-home">← Torna alla home</a>
  <h1>Crea la tua <span>vetrina</span> online.</h1><p>Completa i dati del tuo negozio e conferma l'abbonamento mensile.</p>
  <form @submit.prevent="submit" class="form-grid">
    <div class="field"><label for="business">Denominazione attività</label><input id="business" v-model="form.nome" required></div>
    <div class="field"><label for="type">Tipo di attività</label><select id="type" v-model="form.tipo" required><option value="permanente">Permanente</option><option value="temporaneo">Temporaneo</option></select></div>
    <div class="field"><label for="phone">Telefono</label><input id="phone" v-model="form.telefono" type="tel"></div>
    <div class="field"><label for="street">Via</label><input id="street" v-model="form.via" required></div>
    <div class="field"><label for="number">Numero civico</label><input id="number" v-model="form.civico" required></div>
    <div class="field"><label for="city">Comune</label><input id="city" v-model="form.comune" required></div>
    <div class="field"><label for="cap">CAP</label><input id="cap" v-model="form.cap" inputmode="numeric" maxlength="5" pattern="\d{5}" title="Il CAP deve avere 5 cifre" required></div>
    <fieldset class="field full">
      <legend>Orari di apertura</legend>
      <div v-for="(orario, indice) in form.orari" :key="indice">
        <label :for="`giorno-${indice}`">Giorno</label>
        <select :id="`giorno-${indice}`" v-model="orario.g_set">
          <option v-for="giorno in giorni" :key="giorno.value" :value="giorno.value">{{ giorno.label }}</option>
        </select>
        <label :for="`apertura-${indice}`">Apertura</label>
        <input :id="`apertura-${indice}`" v-model="orario.ora_aper" type="time" required>
        <label :for="`chiusura-${indice}`">Chiusura</label>
        <input :id="`chiusura-${indice}`" v-model="orario.ora_chius" type="time" required>
        <button type="button" @click="rimuoviOrario(indice)" :disabled="form.orari.length === 1">Rimuovi</button>
      </div>
      <button type="button" @click="aggiungiOrario">Aggiungi orario</button>
    </fieldset>
    <div class="field full"><label for="email">E-mail account</label><input id="email" v-model="form.email" type="email" required></div>
    <div class="field full"><label for="password">Password</label><input id="password" v-model="form.password" type="password" minlength="8" required></div>
    <div class="field full"><button class="main-button" type="submit" :disabled="submitting">Invia registrazione</button></div>
  </form>
  <p v-if="message" role="status">{{ message }}</p>
  <p v-if="error" role="alert">{{ error }}</p>
  <p class="register-hint">Hai già un account? <RouterLink to="/business/login">Accedi</RouterLink></p>
  </main>
</template>
