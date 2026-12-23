<script setup>
import { onMounted, ref, watch, nextTick } from 'vue'

import { locale, t } from '../i18n'
import { googleConfigured, renderGoogleButton } from '../services/google'

const props = defineProps({
  mode: { type: String, default: 'signin' }, // 'signin' | 'signup'
})
const emit = defineEmits(['identity'])

const target = ref(null)
const problem = ref('')

const label = () => (props.mode === 'signup' ? t('google.signup') : t('google.signin'))

async function render() {
  if (!googleConfigured || !target.value) return
  problem.value = ''
  try {
    await renderGoogleButton(target.value, {
      text: props.mode === 'signup' ? 'signup_with' : 'signin_with',
      locale: locale.value,
      width: Math.min(400, Math.max(200, Math.round(target.value.offsetWidth || 320))),
      onIdentity: (identity) => {
        if (!identity.emailVerified) {
          problem.value = t('google.unverified')
          return
        }
        emit('identity', identity)
      },
      onError: () => {
        problem.value = t('google.failed')
      },
    })
  } catch {
    problem.value = t('google.loadFailed')
  }
}

onMounted(() => nextTick(render))
watch(locale, () => nextTick(render))
</script>

<template>
  <div class="google-auth">
    <div v-if="googleConfigured" ref="target" class="google-auth__target"></div>

    <button v-else type="button" class="google-auth__fallback" @click="problem = t('google.notConfigured')">
      <svg viewBox="0 0 48 48" aria-hidden="true" width="20" height="20">
        <path fill="#EA4335" d="M24 9.5c3.5 0 6.6 1.2 9 3.5l6.7-6.7C35.7 2.4 30.3 0 24 0 14.6 0 6.5 5.4 2.6 13.2l7.8 6.1C12.3 13.6 17.7 9.5 24 9.5z" />
        <path fill="#4285F4" d="M46.5 24.5c0-1.6-.1-3.1-.4-4.5H24v9h12.7c-.6 3-2.3 5.5-4.8 7.2l7.5 5.8c4.4-4.1 7.1-10.1 7.1-17.5z" />
        <path fill="#FBBC05" d="M10.4 28.7A14.5 14.5 0 0 1 9.5 24c0-1.6.3-3.2.8-4.7l-7.8-6.1A24 24 0 0 0 0 24c0 3.9.9 7.5 2.6 10.8l7.8-6.1z" />
        <path fill="#34A853" d="M24 48c6.5 0 11.9-2.1 15.9-5.8l-7.5-5.8c-2.1 1.4-4.8 2.3-8.4 2.3-6.3 0-11.7-4.1-13.6-9.8l-7.8 6.1C6.5 42.6 14.600 48 24 48z" />
      </svg>
      {{ label() }}
    </button>

    <p v-if="problem" class="google-auth__note" role="alert">{{ problem }}</p>
  </div>
</template>

<style scoped>
.google-auth {
  display: grid;
  gap: var(--space-2);
  justify-items: stretch;
}

.google-auth__target {
  display: flex;
  justify-content: center;
  min-height: 44px;
}

.google-auth__fallback {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: var(--space-3);
  width: 100%;
  min-height: 46px;
  padding: var(--space-2) var(--space-6);
  border: 1px solid var(--border-strong);
  border-radius: 999px;
  background: var(--white);
  color: var(--text);
  font-weight: 650;
  font-size: 0.9rem;
  transition: background var(--transition), box-shadow var(--transition);
}

.google-auth__fallback:hover {
  background: var(--cream-light);
  box-shadow: var(--shadow-sm);
}

.google-auth__note {
  margin: 0;
  padding: var(--space-2) var(--space-3);
  border-radius: var(--radius-sm);
  background: var(--terracotta-pale);
  color: var(--terracotta);
  font-size: 0.8rem;
  line-height: 1.45;
}
</style>
