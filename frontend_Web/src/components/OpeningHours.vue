<script setup>
import { computed } from 'vue'

import { t, weekdayNames } from '../i18n'
import { MAX_SLOTS } from '../utils/hours'

const props = defineProps({
  modelValue: { type: Array, required: true },
  error: { type: Object, default: null }, // { day, slot, key }
  idPrefix: { type: String, default: 'hours' },
  itinerant: { type: Boolean, default: false },
})
const emit = defineEmits(['update:modelValue'])

const days = computed(() => weekdayNames('long'))

function clone() {
  return props.modelValue.map((day) => ({
    ...day,
    slots: day.slots.map((slot) => ({ ...slot })),
  }))
}

function patchDay(index, mutate) {
  const next = clone()
  mutate(next[index])
  emit('update:modelValue', next)
}

const setClosed = (index, closed) => patchDay(index, (day) => { day.closed = closed })
const setTime = (index, slot, field, value) => patchDay(index, (day) => { day.slots[slot][field] = value })
const setPlace = (index, place) => patchDay(index, (day) => { day.place = place })
const addBreak = (index) =>
  patchDay(index, (day) => {
    if (day.slots.length >= MAX_SLOTS) return
    const last = day.slots[day.slots.length - 1]
    // La prima fascia termina a metà giornata: la seconda parte dopo la pausa.
    day.slots[0] = { from: last.from, to: '13:00' }
    day.slots.push({ from: '15:00', to: last.to > '15:00' ? last.to : '19:00' })
  })
const removeBreak = (index) =>
  patchDay(index, (day) => {
    const first = day.slots[0]
    const last = day.slots[day.slots.length - 1]
    day.slots = [{ from: first.from, to: last.to }]
  })

function copyMonday(lastDay) {
  const monday = props.modelValue[0]
  const next = clone()
  for (let index = 1; index <= lastDay; index++) {
    // Si copiano gli orari, non la tappa: ogni giorno ha la sua.
    next[index] = { ...next[index], closed: monday.closed, slots: monday.slots.map((slot) => ({ ...slot })) }
  }
  emit('update:modelValue', next)
}

const rowError = (index) => (props.error && props.error.day === index ? t(props.error.key) : '')
</script>

<template>
  <div class="hours">
    <div class="hours__tools">
      <button type="button" class="hours__tool" @click="copyMonday(4)">{{ t('hours.copyWeekdays') }}</button>
      <button type="button" class="hours__tool" @click="copyMonday(6)">{{ t('hours.copyAll') }}</button>
    </div>

    <div
      v-for="(day, index) in modelValue"
      :key="index"
      class="hours__row"
      :class="{ 'is-closed': day.closed, 'has-error': rowError(index) }"
    >
      <div class="hours__day">
        <label class="hours__switch">
          <input
            type="checkbox"
            :checked="!day.closed"
            :aria-label="`${days[index]}: ${t('hours.open')}`"
            @change="setClosed(index, !$event.target.checked)"
          />
          <span class="hours__track" aria-hidden="true"></span>
        </label>
        <strong>{{ days[index] }}</strong>
      </div>

      <div v-if="day.closed" class="hours__closed">{{ t('hours.closed') }}</div>

      <div v-else class="hours__slots">
        <div v-for="(slot, slotIndex) in day.slots" :key="slotIndex" class="hours__slot">
          <input
            type="time"
            step="300"
            required
            :value="slot.from"
            :aria-label="`${days[index]} — ${t('hours.from')}`"
            :aria-invalid="Boolean(rowError(index))"
            @input="setTime(index, slotIndex, 'from', $event.target.value)"
          />
          <span aria-hidden="true">–</span>
          <input
            type="time"
            step="300"
            required
            :value="slot.to"
            :aria-label="`${days[index]} — ${t('hours.to')}`"
            :aria-invalid="Boolean(rowError(index))"
            @input="setTime(index, slotIndex, 'to', $event.target.value)"
          />
        </div>

        <button
          v-if="day.slots.length < MAX_SLOTS"
          type="button"
          class="hours__link"
          @click="addBreak(index)"
        >
          + {{ t('hours.addBreak') }}
        </button>
        <button v-else type="button" class="hours__link" @click="removeBreak(index)">
          {{ t('hours.removeBreak') }}
        </button>

        <label v-if="itinerant" class="hours__place" :for="`${idPrefix}-place-${index}`">
          <span>{{ t('hours.place') }}</span>
          <input
            :id="`${idPrefix}-place-${index}`"
            type="text"
            :value="day.place"
            :placeholder="t('hours.placeHint')"
            :aria-label="`${days[index]} — ${t('hours.place')}`"
            @input="setPlace(index, $event.target.value)"
          />
        </label>
      </div>

      <p v-if="rowError(index)" class="hours__error" role="alert">{{ rowError(index) }}</p>
    </div>
  </div>
</template>

<style scoped>
.hours {
  display: grid;
  gap: var(--space-2);
}

.hours__tools {
  display: flex;
  flex-wrap: wrap;
  gap: var(--space-2);
  margin-bottom: var(--space-1);
}

.hours__tool {
  padding: var(--space-1) var(--space-3);
  border: 1px solid var(--border-strong);
  border-radius: 999px;
  background: transparent;
  color: var(--green-dark);
  font-size: 0.74rem;
  font-weight: 650;
}

.hours__tool:hover {
  background: var(--green-pale);
}

.hours__row {
  display: grid;
  grid-template-columns: 150px minmax(0, 1fr);
  align-items: center;
  gap: var(--space-2) var(--space-4);
  padding: var(--space-2) var(--space-3);
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  background: var(--white);
}

.hours__row.is-closed {
  background: var(--cream-light);
}

.hours__row.has-error {
  border-color: var(--terracotta);
}

.hours__day {
  display: flex;
  align-items: center;
  gap: var(--space-3);
  color: var(--green-dark);
  font-size: 0.85rem;
}

.hours__switch {
  position: relative;
  display: inline-flex;
  flex: none;
}

.hours__switch input {
  position: absolute;
  inset: 0;
  opacity: 0;
  cursor: pointer;
}

.hours__track {
  width: 36px;
  height: 20px;
  border-radius: 999px;
  background: var(--border-strong);
  transition: background var(--transition);
}

.hours__track::after {
  content: '';
  display: block;
  width: 16px;
  height: 16px;
  margin: 2px;
  border-radius: 50%;
  background: var(--white);
  box-shadow: var(--shadow-sm);
  transition: transform var(--transition);
}

.hours__switch input:checked + .hours__track {
  background: var(--green);
}

.hours__switch input:checked + .hours__track::after {
  transform: translateX(16px);
}

.hours__switch input:focus-visible + .hours__track {
  box-shadow: var(--focus-ring);
}

.hours__closed {
  color: var(--muted);
  font-size: 0.85rem;
}

.hours__slots {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: var(--space-2) var(--space-4);
}

.hours__slot {
  display: flex;
  align-items: center;
  gap: var(--space-2);
}

.hours__slot input {
  min-height: 2.25rem;
  padding: var(--space-1) var(--space-2);
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  background: var(--white);
}

.hours__slot input:focus {
  outline: 3px solid color-mix(in srgb, var(--green) 22%, transparent);
  border-color: var(--green);
}

.hours__place {
  display: flex;
  flex-basis: 100%;
  align-items: center;
  gap: var(--space-2);
  color: var(--muted);
  font-size: 0.78rem;
}

.hours__place input {
  flex: 1;
  min-width: 0;
  min-height: 2.25rem;
  padding: var(--space-1) var(--space-2);
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  background: var(--white);
}

.hours__place input:focus {
  outline: 3px solid color-mix(in srgb, var(--green) 22%, transparent);
  border-color: var(--green);
}

.hours__link {
  padding: 0;
  border: 0;
  background: transparent;
  color: var(--terracotta);
  font-size: 0.78rem;
  font-weight: 650;
}

.hours__link:hover {
  text-decoration: underline;
}

.hours__error {
  grid-column: 1 / -1;
  margin: 0;
  color: var(--terracotta);
  font-size: 0.78rem;
  line-height: 1.4;
}

@media (max-width: 560px) {
  .hours__row {
    grid-template-columns: 1fr;
  }
}
</style>
