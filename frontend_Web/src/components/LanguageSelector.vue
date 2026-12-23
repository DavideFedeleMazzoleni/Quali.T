<script setup>
import { ref, computed, onMounted, onBeforeUnmount } from 'vue'

import { LANGUAGES, locale, setLocale, t } from '../i18n'

defineProps({
  placement: { type: String, default: 'up' }, // 'up' | 'down'
})
const emit = defineEmits(['change'])

const root = ref(null)
const isOpen = ref(false)
const current = computed(() => LANGUAGES.find((language) => language.code === locale.value) || LANGUAGES[0])

function choose(language) {
  setLocale(language.code)
  emit('change', language.code)
  isOpen.value = false
}
function closeOnEscape(event) {
  if (event.key === 'Escape') isOpen.value = false
}
function closeOnOutsideClick(event) {
  if (root.value && !root.value.contains(event.target)) isOpen.value = false
}
onMounted(() => {
  window.addEventListener('keydown', closeOnEscape)
  document.addEventListener('click', closeOnOutsideClick)
})
onBeforeUnmount(() => {
  window.removeEventListener('keydown', closeOnEscape)
  document.removeEventListener('click', closeOnOutsideClick)
})
</script>

<template>
  <div ref="root" class="language-selector">
    <button
      class="language-trigger"
      type="button"
      aria-haspopup="menu"
      :aria-expanded="isOpen"
      :aria-label="t('lang.select')"
      @click="isOpen = !isOpen"
    >
      <span aria-hidden="true">◎</span>
      {{ current.short }}
      <span class="chevron" aria-hidden="true">⌄</span>
    </button>

    <div v-if="isOpen" class="language-menu" :class="`language-menu--${placement}`" role="menu">
      <button
        v-for="language in LANGUAGES"
        :key="language.code"
        type="button"
        role="menuitemradio"
        :aria-checked="locale === language.code"
        :class="{ active: locale === language.code }"
        @click="choose(language)"
      >
        {{ language.label }}
        <span v-if="locale === language.code" aria-hidden="true">✓</span>
      </button>
    </div>
  </div>
</template>

<style scoped>
.language-selector {
  position: relative;
  display: inline-flex;
  font-family: var(--font-body, Inter, sans-serif);
}
.language-trigger {
  display: flex;
  align-items: center;
  gap: var(--space-2);
  border: 1px solid var(--white-a35);
  border-radius: 999px;
  padding: var(--space-2) var(--space-3);
  background: transparent;
  color: inherit;
  font-family: inherit;
  font-size: 0.82rem;
  font-weight: 600;
  cursor: pointer;
}
.chevron {
  opacity: 0.75;
}
.language-menu {
  position: absolute;
  z-index: 1000;
  left: 0;
  min-width: 145px;
  padding: var(--space-1);
  background: var(--cream-light);
  border: 1px solid var(--border);
  border-radius: 12px;
  box-shadow: var(--shadow-md);
  color: var(--green-dark);
}
.language-menu--up {
  bottom: calc(100% + 8px);
}
.language-menu--down {
  top: calc(100% + 8px);
  right: 0;
  left: auto;
}
.language-menu button.active {
  background: var(--green-pale);
  font-weight: 650;
}
.language-menu button {
  display: flex;
  justify-content: space-between;
  width: 100%;
  padding: var(--space-3) var(--space-3);
  border: 0;
  border-radius: 8px;
  background: transparent;
  color: inherit;
  text-align: left;
  cursor: pointer;
}
</style>
