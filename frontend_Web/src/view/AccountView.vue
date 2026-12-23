<script setup>
import { computed, reactive, ref, watch } from 'vue'

import GoogleButton from '../components/GoogleButton.vue'
import OpeningHours from '../components/OpeningHours.vue'
import { LANGUAGES, locale, setLocale, t } from '../i18n'
import { profile, saveProfile } from '../states/profile'
import { summarizeHours, validateHours } from '../utils/hours'
import '../assets/css/account.css'

const role = ref(localStorage.getItem('qualit-role'))
const isOperator = computed(() => role.value === 'operatore')

// Operatori: l'e-mail di sessione; negozianti: l'e-mail del profilo.
const sessionEmail = localStorage.getItem('qualit-email') || ''

const details = reactive({
  businessName: profile.businessName,
  owner: profile.owner,
  vat: profile.vat,
  phone: profile.phone,
  street: profile.street,
  number: profile.number,
  city: profile.city,
})
const hours = ref(JSON.parse(JSON.stringify(profile.hours)))
const hoursError = ref(null)
const itinerant = ref(Boolean(profile.itinerante))
const email = ref(isOperator.value ? sessionEmail : profile.email || sessionEmail)
const password = reactive({ current: '', next: '', confirm: '' })

const notices = reactive({ details: '', hours: '', access: '', password: '', google: '' })
const passwordError = ref('')

function flash(section, text) {
  notices[section] = text
  setTimeout(() => {
    if (notices[section] === text) notices[section] = ''
  }, 4000)
}

function saveDetails() {
  saveProfile({ ...details })
  flash('details', t('account.saved'))
}

function saveHours() {
  hoursError.value = validateHours(hours.value, itinerant.value)
  if (hoursError.value) return
  saveProfile({ hours: hours.value, itinerante: itinerant.value })
  flash('hours', t('account.saved'))
}

function saveEmail() {
  if (isOperator.value) {
    localStorage.setItem('qualit-email', email.value)
    window.dispatchEvent(new Event('qualit:session-change'))
  } else {
    saveProfile({ email: email.value })
  }
  flash('access', t('account.saved'))
}

function changePassword() {
  passwordError.value = ''
  if (password.next.length < 8) {
    passwordError.value = t('account.passwordShort')
  } else if (password.next !== password.confirm) {
    passwordError.value = t('account.passwordMismatch')
  } else if (password.next === password.current) {
    passwordError.value = t('account.passwordSame')
  }
  if (passwordError.value) return

  // Prototipo: la modifica reale deve passare dal backend (l'ex password va verificata lato server).
  Object.assign(password, { current: '', next: '', confirm: '' })
  flash('password', t('account.passwordChanged'))
}

function onGoogle(identity) {
  if (profile.email && identity.email !== profile.email && !isOperator.value) {
    // Si può collegare anche un account Google con e-mail diversa: si avvisa ma si consente.
    flash('google', t('account.googleLinkedDifferent', { email: identity.email }))
  } else {
    flash('google', t('account.googleLinkedOk'))
  }
  saveProfile({ google: { email: identity.email, name: identity.name } })
}

function unlinkGoogle() {
  saveProfile({ google: null })
  flash('google', t('account.googleUnlinked'))
}

const hoursSummary = computed(() => summarizeHours(hours.value, itinerant.value))

watch(locale, () => {
  hoursError.value = hoursError.value ? validateHours(hours.value, itinerant.value) : null
})
</script>

<template>
  <main class="page-shell account-page">
    <header class="dashboard-topbar">
      <div class="dashboard-breadcrumb">
        <span>{{ isOperator ? t('nav.operatorArea') : t('nav.businessArea') }}</span>
        <span class="breadcrumb-separator">/</span>
        <strong>{{ t('nav.account') }}</strong>
      </div>
    </header>

    <div class="page-heading">
      <div>
        <h1>{{ t('account.title') }}</h1>
        <p>{{ isOperator ? t('account.leadOperator') : t('account.lead') }}</p>
      </div>
    </div>

    <!-- DATI ATTIVITÀ -->
    <section v-if="!isOperator" class="panel" aria-labelledby="acc-details">
      <h2 id="acc-details">{{ t('account.detailsTitle') }}</h2>
      <form class="form-grid" @submit.prevent="saveDetails">
        <div class="field">
          <label for="acc-business">{{ t('account.businessName') }}</label>
          <input id="acc-business" v-model="details.businessName" required autocomplete="organization" />
        </div>
        <div class="field">
          <label for="acc-owner">{{ t('account.owner') }}</label>
          <input id="acc-owner" v-model="details.owner" required autocomplete="name" />
        </div>
        <div class="field">
          <label for="acc-vat">{{ t('account.vat') }}</label>
          <input id="acc-vat" v-model="details.vat" inputmode="numeric" />
        </div>
        <div class="field">
          <label for="acc-phone">{{ t('account.phone') }}</label>
          <input id="acc-phone" v-model="details.phone" type="tel" autocomplete="tel" />
        </div>
        <div class="field">
          <label for="acc-street">{{ t('account.street') }}</label>
          <input id="acc-street" v-model="details.street" :required="!itinerant" autocomplete="address-line1" />
        </div>
        <div class="field">
          <label for="acc-number">{{ t('account.number') }}</label>
          <input id="acc-number" v-model="details.number" :required="!itinerant" />
        </div>
        <div class="field full">
          <label for="acc-city">{{ t('account.city') }}</label>
          <input id="acc-city" v-model="details.city" required autocomplete="address-level2" />
        </div>
        <div class="form-actions full">
          <button type="submit" class="button-small">{{ t('account.save') }}</button>
          <span v-if="notices.details" class="account-notice" role="status">{{ notices.details }}</span>
        </div>
      </form>
    </section>

    <!-- ORARI -->
    <section v-if="!isOperator" class="panel" aria-labelledby="acc-hours">
      <h2 id="acc-hours">{{ t('hours.title') }}</h2>
      <p class="account-summary">{{ hoursSummary }}</p>
      <form @submit.prevent="saveHours">
        <label class="itinerant-toggle">
          <input v-model="itinerant" type="checkbox" @change="hoursError = null" />
          <span>
            <strong>{{ t('account.itinerante') }}</strong>
            <small>{{ t('account.itineranteHint') }}</small>
          </span>
        </label>
        <OpeningHours v-model="hours" :error="hoursError" :itinerant="itinerant" id-prefix="account-hours" />
        <div class="form-actions">
          <button type="submit" class="button-small">{{ t('account.saveHours') }}</button>
          <span v-if="notices.hours" class="account-notice" role="status">{{ notices.hours }}</span>
        </div>
      </form>
    </section>

    <!-- ACCESSO -->
    <section class="panel" aria-labelledby="acc-access">
      <h2 id="acc-access">{{ t('account.accessTitle') }}</h2>
      <form class="form-grid" @submit.prevent="saveEmail">
        <div class="field full">
          <label for="acc-email">{{ t('auth.email') }}</label>
          <input id="acc-email" v-model="email" type="email" required autocomplete="username" />
        </div>
        <div class="form-actions full">
          <button type="submit" class="button-small">{{ t('account.saveEmail') }}</button>
          <span v-if="notices.access" class="account-notice" role="status">{{ notices.access }}</span>
        </div>
      </form>

      <h3 class="account-subtitle">{{ t('account.passwordTitle') }}</h3>
      <form class="form-grid" @submit.prevent="changePassword">
        <div class="field full">
          <label for="acc-pw-current">{{ t('account.passwordCurrent') }}</label>
          <input id="acc-pw-current" v-model="password.current" type="password" autocomplete="current-password" required />
        </div>
        <div class="field">
          <label for="acc-pw-new">{{ t('account.passwordNew') }}</label>
          <input id="acc-pw-new" v-model="password.next" type="password" autocomplete="new-password" minlength="8" required />
        </div>
        <div class="field">
          <label for="acc-pw-confirm">{{ t('account.passwordConfirm') }}</label>
          <input id="acc-pw-confirm" v-model="password.confirm" type="password" autocomplete="new-password" minlength="8" required />
        </div>
        <p v-if="passwordError" class="account-error full" role="alert">{{ passwordError }}</p>
        <div class="form-actions full">
          <button type="submit" class="button-small">{{ t('account.passwordSubmit') }}</button>
          <span v-if="notices.password" class="account-notice" role="status">{{ notices.password }}</span>
        </div>
      </form>

      <template v-if="!isOperator">
        <h3 class="account-subtitle">{{ t('account.googleTitle') }}</h3>
        <div v-if="profile.google" class="account-google">
          <p>{{ t('account.googleConnected', { email: profile.google.email }) }}</p>
          <button type="button" class="button-secondary" @click="unlinkGoogle">{{ t('account.googleUnlink') }}</button>
        </div>
        <div v-else class="account-google">
          <p>{{ t('account.googleHint') }}</p>
          <GoogleButton mode="signin" @identity="onGoogle" />
        </div>
        <p v-if="notices.google" class="account-notice" role="status">{{ notices.google }}</p>
      </template>
    </section>

    <!-- LINGUA -->
    <section class="panel" aria-labelledby="acc-language">
      <h2 id="acc-language">{{ t('account.languageTitle') }}</h2>
      <p>{{ t('account.languageLead') }}</p>
      <div class="account-languages" role="radiogroup" :aria-label="t('lang.select')">
        <label
          v-for="language in LANGUAGES"
          :key="language.code"
          class="account-language"
          :class="{ 'is-selected': locale === language.code }"
        >
          <input type="radio" name="language" :value="language.code" :checked="locale === language.code" @change="setLocale(language.code)" />
          <strong>{{ language.short }}</strong>
          <span>{{ language.label }}</span>
        </label>
      </div>
    </section>
  </main>
</template>
