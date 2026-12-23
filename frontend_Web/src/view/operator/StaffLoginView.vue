<script setup>
import { reactive, computed } from 'vue'
import { useRoute, useRouter, RouterLink } from 'vue-router'

import AuthShell from '../../components/AuthShell.vue'
import AuthField from '../../components/AuthField.vue'
import GoogleButton from '../../components/GoogleButton.vue'
import { t } from '../../i18n'
import {
  hasBusinessProfile,
  profile,
  saveProfile,
  setPendingGoogle,
  startSession,
} from '../../states/profile'

const route = useRoute()
const router = useRouter()
const forcedRole = computed(() => route.meta.roleChoice || '')
const form = reactive({ email: '', password: '', role: forcedRole.value || 'negoziante' })

const roleOptions = computed(() => [
  { value: 'negoziante', label: t('auth.roleBusiness') },
  { value: 'operatore', label: t('auth.roleOperator') },
])

const activeRole = computed(() => forcedRole.value || form.role)
const showGoogle = computed(() => activeRole.value === 'negoziante')

function enter(role, email) {
  startSession(role, email)
  router.push(role === 'operatore' ? '/operatori/dashboard' : '/business/dashboard')
}

function submit() {
  if (!form.email || !form.password) return
  const role = activeRole.value
  if (role === 'negoziante' && !profile.email) saveProfile({ email: form.email })
  enter(role, form.email)
}

function onGoogle(identity) {
  const knownAccount =
    hasBusinessProfile() && (profile.email === identity.email || profile.google?.email === identity.email)

  if (knownAccount) {
    saveProfile({ google: { email: identity.email, name: identity.name } })
    enter('negoziante', profile.email || identity.email)
    return
  }

  // Account Google nuovo: servono i dati dell'attività, si passa dalla registrazione.
  setPendingGoogle(identity)
  router.push('/business/registrazione')
}
</script>

<template>
  <AuthShell
    image-position="70% 5%"
    :caption-title="t('auth.captionLogin')"
    caption-text="Quali.t"
  >
    <span class="auth-eyebrow">{{ t('auth.eyebrowLogin') }}</span>
    <h1 class="auth-title"><span>{{ t('auth.welcomeBack') }}</span> {{ t('auth.enterArea') }}</h1>
    <p class="auth-lead">{{ t('auth.leadLogin') }}</p>

    <form class="auth-form" @submit.prevent="submit">
      <AuthField
        v-if="!forcedRole"
        id="role"
        v-model="form.role"
        :label="t('auth.accountType')"
        icon="user"
        :options="roleOptions"
      />
      <div v-else class="auth-chip">
        {{ forcedRole === 'operatore' ? t('auth.chipOperator') : t('auth.chipBusiness') }}
      </div>

      <AuthField
        id="email"
        v-model="form.email"
        :label="t('auth.email')"
        icon="mail"
        type="email"
        autocomplete="username"
        placeholder="nome@attivita.it"
        required
      />
      <AuthField
        id="password"
        v-model="form.password"
        :label="t('auth.password')"
        icon="lock"
        type="password"
        autocomplete="current-password"
        :placeholder="t('auth.passwordPlaceholder')"
        required
      />

      <button class="auth-submit" type="submit">{{ t('auth.submitLogin') }}</button>
    </form>

    <template v-if="showGoogle">
      <div class="auth-divider"><span>{{ t('auth.or') }}</span></div>
      <GoogleButton mode="signin" @identity="onGoogle" />
    </template>

    <p v-if="!forcedRole" class="auth-hint">
      {{ t('auth.noShop') }}
      <RouterLink to="/business/registrazione">{{ t('auth.registerShop') }}</RouterLink>
    </p>
  </AuthShell>
</template>
