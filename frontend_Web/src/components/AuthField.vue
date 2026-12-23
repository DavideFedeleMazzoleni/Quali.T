<script setup>
import { computed, ref } from 'vue'

import { t } from '../i18n'

const props = defineProps({
  id: { type: String, required: true },
  label: { type: String, required: true },
  modelValue: { type: String, default: '' },
  type: { type: String, default: 'text' },
  icon: { type: String, default: '' },
  options: { type: Array, default: null },
  placeholder: { type: String, default: '' },
  autocomplete: { type: String, default: 'off' },
  required: { type: Boolean, default: false },
  readonly: { type: Boolean, default: false },
  minlength: { type: [Number, String], default: undefined },
})

const emit = defineEmits(['update:modelValue'])

const visible = ref(false)
const isPassword = computed(() => props.type === 'password')
const inputType = computed(() => (isPassword.value && visible.value ? 'text' : props.type))

const ICONS = {
  mail: '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="m4 8 8 6 8-6"/>',
  lock: '<rect x="4" y="11" width="16" height="10" rx="3"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  user: '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
  store: '<path d="M3 9l1.5-5h15L21 9"/><path d="M4 9v11h16V9"/><path d="M3 9h18"/><path d="M10 20v-6h4v6"/>',
  card: '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M7 10h4M7 14h6M16 10h1"/>',
  phone: '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z"/>',
  pin: '<path d="M12 21s7-6.2 7-11a7 7 0 0 0-14 0c0 4.8 7 11 7 11z"/><circle cx="12" cy="10" r="2.5"/>',
  hash: '<path d="M5 9h14M5 15h14M10 4L8 20M16 4l-2 16"/>',
  city: '<path d="M4 21V5l8-2v18"/><path d="M12 9h8v12"/><path d="M8 8h1M8 12h1M8 16h1M16 13h1M16 17h1"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  eye: '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
  eyeOff: '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/><path d="M4 4l16 16"/>',
  chevron: '<path d="m6 9 6 6 6-6"/>',
}

function onInput(event) {
  emit('update:modelValue', event.target.value)
}
</script>

<template>
  <div class="auth-field">
    <label :for="id">{{ label }}</label>

    <div class="auth-field__control">
      <svg v-if="icon" class="auth-field__icon" viewBox="0 0 24 24" aria-hidden="true" v-html="ICONS[icon]" />

      <select v-if="options" :id="id" :value="modelValue" :required="required" @change="onInput">
        <option v-for="option in options" :key="option.value" :value="option.value">
          {{ option.label }}
        </option>
      </select>

      <input
        v-else
        :id="id"
        :type="inputType"
        :value="modelValue"
        :placeholder="placeholder"
        :autocomplete="autocomplete"
        :required="required"
        :readonly="readonly"
        :minlength="minlength"
        :class="{ 'has-toggle': isPassword }"
        @input="onInput"
      />

      <svg
        v-if="options"
        class="auth-field__chevron"
        viewBox="0 0 24 24"
        aria-hidden="true"
        v-html="ICONS.chevron"
      />

      <button
        v-if="isPassword"
        type="button"
        class="auth-field__toggle"
        :aria-label="visible ? t('auth.hidePassword') : t('auth.showPassword')"
        :aria-pressed="visible"
        @click="visible = !visible"
      >
        <svg viewBox="0 0 24 24" aria-hidden="true" v-html="visible ? ICONS.eyeOff : ICONS.eye" />
      </button>
    </div>
  </div>
</template>

<style scoped>
.auth-field {
  display: flex;
  flex-direction: column;
  gap: var(--space-2);
  min-width: 0;
}

.auth-field label {
  color: var(--green-dark);
  font-size: 0.7rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
}

.auth-field__control {
  position: relative;
}

.auth-field__icon,
.auth-field__chevron,
.auth-field__toggle svg {
  fill: none;
  stroke: currentColor;
  stroke-linecap: round;
  stroke-linejoin: round;
  stroke-width: 1.8;
}

.auth-field__icon {
  position: absolute;
  top: 50%;
  left: var(--space-4);
  width: 18px;
  height: 18px;
  color: var(--green);
  transform: translateY(-50%);
  pointer-events: none;
  transition: color var(--transition);
}

.auth-field__chevron {
  position: absolute;
  top: 50%;
  right: var(--space-4);
  width: 18px;
  height: 18px;
  color: var(--green-dark);
  transform: translateY(-50%);
  pointer-events: none;
}

input,
select {
  width: 100%;
  min-height: 48px;
  padding: 0 var(--space-4) 0 44px;
  border: 1px solid transparent;
  border-radius: 999px;
  outline: none;
  background: var(--green-pale);
  color: var(--green-dark);
  font-family: var(--font-body);
  font-size: 0.9rem;
  transition:
    border-color var(--transition),
    background var(--transition),
    box-shadow var(--transition);
}

select {
  appearance: none;
  padding-right: 44px;
  cursor: pointer;
}

input.has-toggle {
  padding-right: 48px;
}

input::placeholder {
  color: var(--muted);
  font-size: 0.85rem;
}

input:focus,
select:focus {
  border-color: var(--green);
  background: var(--white);
  box-shadow: var(--focus-ring);
}

.auth-field__control:focus-within .auth-field__icon {
  color: var(--green-dark);
}

input:user-invalid {
  border-color: var(--terracotta);
}

.auth-field__toggle {
  position: absolute;
  top: 50%;
  right: var(--space-2);
  display: grid;
  place-items: center;
  width: 36px;
  height: 36px;
  padding: 0;
  border: 0;
  border-radius: 50%;
  background: transparent;
  color: var(--green-dark);
  cursor: pointer;
  transform: translateY(-50%);
}

.auth-field__toggle svg {
  width: 18px;
  height: 18px;
}

.auth-field__toggle:hover {
  background: var(--green-pale);
  box-shadow: none;
  transform: translateY(-50%);
}
</style>
