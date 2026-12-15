<script setup>
import { ref, onMounted, onBeforeUnmount } from 'vue'
const thumbTop = ref(0)
const visible = ref(false)
let hideTimer
function update() {
  const scrollable = document.documentElement.scrollHeight - window.innerHeight
  const progress = scrollable > 0 ? window.scrollY / scrollable : 0
  thumbTop.value = Math.max(0, Math.min(1, progress)) * Math.max(0, window.innerHeight - 34)
  visible.value = scrollable > 30
}
onMounted(() => {
  update()
  window.addEventListener('scroll', update, { passive: true })
  window.addEventListener('resize', update)
  window.addEventListener('load', update)
})
onBeforeUnmount(() => {
  window.removeEventListener('scroll', update)
  window.removeEventListener('resize', update)
  window.removeEventListener('load', update)
  clearTimeout(hideTimer)
})
</script>

<template>
  <div v-if="visible" class="qualit-scroll-track" aria-hidden="true">
    <div class="qualit-scroll-thumb" :style="{ height: 'var(--layout-scroll-thumb)', top: `${thumbTop}px` }"></div>
  </div>
</template>
