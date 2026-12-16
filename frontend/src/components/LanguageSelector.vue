<script setup>
import { ref, onMounted, onBeforeUnmount } from 'vue'

const emit = defineEmits(['change'])
const languages = [
  { code: 'it', label: 'Italiano', short: 'IT' },
  { code: 'en', label: 'English', short: 'EN' },
  { code: 'de', label: 'Deutsch', short: 'DE' },
]
const selected = ref(localStorage.getItem('qualit-language') || 'it')
const isOpen = ref(false)
const current = () => languages.find(language => language.code === selected.value) || languages[0]

function choose(language) {
  selected.value = language.code
  localStorage.setItem('qualit-language', language.code)
  document.documentElement.lang = language.code
  window.dispatchEvent(new CustomEvent('qualit:language-change', { detail: language.code }))
  emit('change', language.code)
  isOpen.value = false
}
function closeOnEscape(event) {
  if (event.key === 'Escape') isOpen.value = false
}
onMounted(() => {
  document.documentElement.lang = selected.value
  window.addEventListener('keydown', closeOnEscape)
})
onBeforeUnmount(() => window.removeEventListener('keydown', closeOnEscape))
</script>

<template>
  <div class="language-selector">
    <button class="language-trigger" type="button" :aria-expanded="isOpen" aria-label="Seleziona lingua" @click="isOpen = !isOpen">
      <span aria-hidden="true">◎</span> {{ current().short }} <span class="chevron">⌄</span>
    </button>
    <div v-if="isOpen" class="language-menu" role="menu">
      <button v-for="language in languages" :key="language.code" type="button" role="menuitemradio" :aria-checked="selected === language.code" :class="{ active: selected === language.code }" @click="choose(language)">
        {{ language.label }} <span v-if="selected === language.code">✓</span>
      </button>
    </div>
  </div>
</template>
