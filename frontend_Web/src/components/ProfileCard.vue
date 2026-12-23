
<script setup>
import { computed, ref, onMounted, onBeforeUnmount } from 'vue'
import { RouterLink } from 'vue-router'

import { t } from '../i18n'
import { profile } from '../states/profile'

const props = defineProps({
  role: { type: String, default: null },
  email: { type: String, default: '' },
})

const emit = defineEmits(['logout'])

const isOpen = ref(false)

const isOperator = computed(() => props.role === 'operatore')
const name = computed(() =>
  isOperator.value ? t('profile.operator') : profile.businessName || t('profile.myShop'),
)
const subtitle = computed(() => props.email || (isOperator.value ? t('profile.operatorArea') : t('profile.businessAccount')))
const initial = computed(() => (props.email || name.value).trim().charAt(0).toUpperCase())

function toggleMenu() {
  isOpen.value = !isOpen.value
}

function closeMenu() {
  isOpen.value = false
}

function handleClickOutside(event) {
  if (!event.target.closest('.profile-dropdown')) {
    closeMenu()
  }
}

function handleEscape(event) {
  if (event.key === 'Escape') closeMenu()
}

onMounted(() => {
  document.addEventListener('click', handleClickOutside)
  document.addEventListener('keydown', handleEscape)
})

onBeforeUnmount(() => {
  document.removeEventListener('click', handleClickOutside)
  document.removeEventListener('keydown', handleEscape)
})

function logout() {
  closeMenu()
  emit('logout')
}
</script>

<template>
  <div class="profile-dropdown">

    <!-- MENU DROP-UP -->
    <Transition name="dropup">
      <section
        v-if="isOpen"
        class="profile-menu"
        :aria-label="t('profile.menu')"
      >

        <div class="profile-menu__header">
          <span class="profile-card__avatar">
            {{ initial }}
          </span>

          <div class="profile-card__info">
            <strong>{{ name }}</strong>
            <small :title="subtitle">{{ subtitle }}</small>
          </div>
        </div>

        <div class="profile-menu__divider"></div>

        <RouterLink class="sidebar-help" to="/account" @click="closeMenu">
          <span class="help-icon" aria-hidden="true">⚙</span>
          {{ t('profile.manageAccount') }}
        </RouterLink>

        <button
          type="button"
          class="profile-card__logout"
          @click="logout"
        >
          <span aria-hidden="true">↪</span>
          {{ t('profile.logout') }}
        </button>

      </section>
    </Transition>

    <!-- TRIGGER -->
    <button
      type="button"
      class="profile-trigger"
      :aria-expanded="isOpen"
      aria-haspopup="true"
      @click.stop="toggleMenu"
    >
      <span class="profile-card__avatar">
        {{ initial }}
      </span>

      <span class="profile-trigger__info">
        <strong>{{ name }}</strong>
        <small>{{ subtitle }}</small>
      </span>

      <span
        class="profile-trigger__arrow"
        :class="{ 'is-open': isOpen }"
      >
        ↑
      </span>
    </button>

  </div>
</template>

<style scoped>
.profile-dropdown {
  position: relative;
  width: 100%;
}

/* TRIGGER */

.profile-trigger {
  display: flex;
  align-items: center;
  gap: var(--space-3);
  width: 100%;
  padding: var(--space-2);
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  background: var(--cream-light);
  text-align: left;
  cursor: pointer;
}

.profile-trigger__info {
  display: grid;
  flex: 1;
  min-width: 0;
  gap: 2px;
}

.profile-trigger__info strong {
  color: var(--green-dark);
  font-size: 0.78rem;
}

.profile-trigger__info small {
  overflow: hidden;
  color: var(--muted);
  font-size: 0.66rem;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.profile-trigger__arrow {
  color: var(--green-dark);
  font-size: 1rem;
  transition: transform 0.2s ease;
}

.profile-trigger__arrow.is-open {
  transform: rotate(180deg);
}

/* AVATAR */

.profile-card__avatar {
  display: grid;
  flex: none;
  place-items: center;
  width: 36px;
  height: 36px;
  border-radius: 50%;
  background: var(--green-light);
  color: var(--green-dark);
  font-family: var(--font-title);
  font-weight: 700;
}

/* DROP-UP */

.profile-menu {
  position: absolute;
  bottom: calc(100% + 12px);
  left: 0;
  z-index: 100;
  display: grid;
  gap: var(--space-2);
  width: 100%;
  min-width: 230px;
  padding: var(--space-3);
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  background: var(--cream-light);
  box-shadow: 0 8px 30px rgba(0, 0, 0, 0.12);
}

.profile-menu__header {
  display: flex;
  align-items: center;
  gap: var(--space-3);
  padding: var(--space-1);
}

.profile-card__info {
  display: grid;
  min-width: 0;
  gap: 3px;
}

.profile-card__info strong {
  color: var(--green-dark);
  font-size: 0.78rem;
}

.profile-card__info small {
  overflow: hidden;
  color: var(--muted);
  font-size: 0.66rem;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.profile-menu__divider {
  height: 1px;
  background: var(--border);
  margin: var(--space-1) 0;
}

/* ASSISTENZA */

.sidebar-help {
  display: flex;
  align-items: center;
  gap: var(--space-3);
  padding: var(--space-2) var(--space-3);
  border-radius: var(--radius-sm);
  color: var(--green-dark);
  font-size: 0.75rem;
  text-decoration: none;
}

.sidebar-help:hover {
  background: var(--green-light);
}

.help-icon {
  display: grid;
  place-items: center;
  width: 20px;
  height: 20px;
  border: 1px solid var(--green-dark);
  border-radius: 50%;
  font-size: 0.7rem;
  font-weight: 700;
}

/* LOGOUT */

.profile-card__logout {
  display: flex;
  align-items: center;
  justify-content: flex-start;
  gap: var(--space-2);
  width: 100%;
  min-height: 36px;
  padding: var(--space-2) var(--space-3);
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  background: transparent;
  color: var(--terracotta);
  font-size: 0.75rem;
  font-weight: 650;
  cursor: pointer;
}

.profile-card__logout:hover {
  background: var(--terracotta-pale);
}

/* ANIMAZIONE */

.dropup-enter-active,
.dropup-leave-active {
  transition: opacity 0.18s ease, transform 0.18s ease;
}

.dropup-enter-from,
.dropup-leave-to {
  opacity: 0;
  transform: translateY(8px);
}

/* RESPONSIVE */

@media (max-width: 850px) {
  .profile-trigger {
    justify-content: center;
    width: auto;
    padding: var(--space-1);
    border: 0;
    background: transparent;
  }

  .profile-trigger__info,
  .profile-trigger__arrow {
    display: none;
  }

  .profile-menu {
    left: auto;
    right: 0;
    width: 240px;
  }
}
</style>

