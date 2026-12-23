<script setup>
import { computed, onBeforeUnmount, reactive, ref } from 'vue'
import { useRouter, RouterLink } from 'vue-router'

import AuthShell from '../../components/AuthShell.vue'
import AuthField from '../../components/AuthField.vue'
import GoogleButton from '../../components/GoogleButton.vue'
import OpeningHours from '../../components/OpeningHours.vue'
import { t } from '../../i18n'
import {
  clearPendingGoogle,
  pendingGoogle,
  profile,
  saveProfile,
  setPendingGoogle,
  startSession,
} from '../../states/profile'
import { createDefaultHours, validateHours } from '../../utils/hours'

const router = useRouter()

const form = reactive({
  businessName: '',
  owner: pendingGoogle.name || '',
  email: pendingGoogle.email || '',
  street: '',
  number: '',
  city: 'Trento',
  phone: '',
  vat: '',
  password: '',
  itinerante: false,
})
const hours = ref(createDefaultHours())
const hoursError = ref(null)
const message = ref('')
let redirectTimer = null

const usingGoogle = computed(() => pendingGoogle.active)

function onGoogle(identity) {
  setPendingGoogle(identity)
  form.email = identity.email
  if (!form.owner) form.owner = identity.name
}

function dropGoogle() {
  clearPendingGoogle()
  form.email = ''
}

function submit() {
  hoursError.value = validateHours(hours.value, form.itinerante)
  if (hoursError.value) {
    document.getElementById('hours-section')?.scrollIntoView({ behavior: 'smooth', block: 'center' })
    return
  }

  const { password, ...data } = form // la password va al backend, non nel localStorage
  void password

  saveProfile({
    ...data,
    hours: hours.value,
    google: usingGoogle.value ? { email: pendingGoogle.email, name: pendingGoogle.name } : null,
  })

  message.value = t('register.success')

  if (usingGoogle.value) {
    clearPendingGoogle()
    startSession('negoziante', profile.email)
    redirectTimer = setTimeout(() => router.push('/business/dashboard'), 900)
  } else {
    redirectTimer = setTimeout(() => router.push('/business/login'), 1100)
  }
}

onBeforeUnmount(() => clearTimeout(redirectTimer))
</script>

<template>
  <AuthShell
    wide
    image-position="70% 0%"
    :caption-title="t('register.caption')"
    caption-text="Vetrina Quali.t"
  >
    <span class="auth-eyebrow">{{ t('register.eyebrow') }}</span>
    <h1 class="auth-title">{{ t('register.title1') }} <em>{{ t('register.titleEm') }}</em>{{ t('register.title2') }}</h1>
    <p class="auth-lead">{{ t('register.lead') }}</p>

    <template v-if="!usingGoogle">
      <GoogleButton mode="signup" @identity="onGoogle" />
      <div class="auth-divider"><span>{{ t('auth.orWithEmail') }}</span></div>
    </template>
    <p v-else class="auth-status" role="status">
      {{ t('register.googleLinked', { email: pendingGoogle.email }) }}
      <button type="button" class="auth-link-button" @click="dropGoogle">{{ t('register.googleRemove') }}</button>
    </p>

    <form class="auth-form auth-form--grid" @submit.prevent="submit">
      <AuthField id="business" v-model="form.businessName" :label="t('account.businessName')" icon="store" required />
      <AuthField id="owner" v-model="form.owner" :label="t('account.owner')" icon="user" required />
      <AuthField id="vat" v-model="form.vat" :label="t('account.vat')" icon="card" />
      <AuthField id="phone" v-model="form.phone" :label="t('account.phone')" icon="phone" type="tel" autocomplete="tel" />
      <AuthField id="street" v-model="form.street" :label="t('account.street')" icon="pin" :required="!form.itinerante" />
      <AuthField id="number" v-model="form.number" :label="t('account.number')" icon="hash" :required="!form.itinerante" />
      <AuthField id="city" v-model="form.city" :label="t('account.city')" icon="city" required />
      <label class="itinerant-toggle auth-span-2">
        <input v-model="form.itinerante" type="checkbox" />
        <span>
          <strong>{{ t('account.itinerante') }}</strong>
          <small>{{ t('account.itineranteHint') }}</small>
        </span>
      </label>

      <fieldset id="hours-section" class="auth-fieldset">
        <legend>{{ t('hours.title') }}</legend>
        <OpeningHours v-model="hours" :error="hoursError" :itinerant="form.itinerante" id-prefix="register-hours" />
      </fieldset>

      <AuthField
        id="email"
        v-model="form.email"
        class="auth-span-2"
        :label="t('register.accountEmail')"
        icon="mail"
        type="email"
        autocomplete="username"
        :readonly="usingGoogle"
        required
      />
      <AuthField
        v-if="!usingGoogle"
        id="password"
        v-model="form.password"
        class="auth-span-2"
        :label="t('auth.password')"
        icon="lock"
        type="password"
        autocomplete="new-password"
        minlength="8"
        :placeholder="t('register.passwordPlaceholder')"
        required
      />

      <button class="auth-submit auth-span-2" type="submit">{{ t('register.submit') }}</button>
    </form>

    <p v-if="message" class="auth-status" role="status">{{ message }}</p>
    <p class="auth-hint">{{ t('register.haveAccount') }} <RouterLink to="/business/login">{{ t('auth.submitLogin') }}</RouterLink></p>
  </AuthShell>
</template>
