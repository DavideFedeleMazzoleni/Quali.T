<script setup>
import { ref } from 'vue'
import { RouterLink } from 'vue-router'
import LanguageSelector from './LanguageSelector.vue'
import { t } from '../i18n'
const menuOpen = ref(false)
function scrollToSection(event) {
  menuOpen.value = false

  const targetId = event.currentTarget.hash.slice(1)
  document.getElementById(targetId)?.scrollIntoView({
    behavior: 'smooth',
    block: 'start',
  })
}
</script>

<template>
  <header class="public-navbar">
    <RouterLink class="public-brand" to="/" :aria-label="t('nav.homeLabel')">
      <img src="../assets/logo.svg" alt="Quali.t" />
    </RouterLink>
    <button class="menu-toggle" type="button" :aria-expanded="menuOpen" :aria-label="menuOpen ? t('nav.closeMenu') : t('nav.openMenu')" @click="menuOpen = !menuOpen">☰</button>
    <nav class="public-nav" :class="{ 'is-open': menuOpen }" :aria-label="t('nav.main')">
      <a href="#inizio" @click.prevent="scrollToSection">{{ t('nav.how') }}</a>
      <a href="#vantaggi" @click.prevent="scrollToSection">{{ t('nav.benefits') }}</a>
      <a href="#storie" @click.prevent="scrollToSection">{{ t('nav.stories') }}</a>
      <a href="#territorio" @click.prevent="scrollToSection">{{ t('nav.territory') }}</a>
    </nav>
    <div class="public-actions">
      <LanguageSelector placement="down" />
      <RouterLink class="login-link" to="/business/login">{{ t('nav.login') }}</RouterLink>
      <RouterLink class="register-link" to="/business/registrazione">{{ t('nav.start') }}</RouterLink>
    </div>
  </header>
</template>

<style scoped>
.public-navbar {
  position: sticky;
  top: 0;
  z-index: 1000;
  display: flex;
  align-items: center;
  gap: clamp(1rem, 3vw, 2.8rem);
  min-height: 76px;
  padding: var(--space-3) clamp(1.1rem, 5vw, 4.5rem);
  background: var(--green);
  box-shadow: var(--shadow-sm);
  color: var(--white);
}
.public-brand {
  display: flex;
  align-items: center;
  flex: none;
}
.public-brand img {
  display: block;
  width: 112px;
  height: auto;
}
.public-nav {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: clamp(0.8rem, 2vw, 1.8rem);
  flex: 1;
}
.public-nav a {
  color: var(--white);
  text-decoration: none;
  font-size: 0.82rem;
  font-weight: 550;
  white-space: nowrap;
  opacity: 0.92;
}
.public-nav a:hover {
  opacity: 1;
  text-decoration: underline;
  text-underline-offset: 5px;
}
.public-actions {
  display: flex;
  align-items: center;
  gap: var(--space-3);
  flex: none;
}
.login-link,
.register-link {
  padding: var(--space-2) var(--space-4);
  border-radius: 999px;
  text-decoration: none;
  font-size: 0.78rem;
  font-weight: 750;
  white-space: nowrap;
}
.login-link {
  color: var(--white);
  border: 1px solid var(--white-a50);
}
.register-link {
  background: var(--terracotta-light);
  color: var(--white);
}
.register-link:hover {
  background: var(--terracotta-hover);
}
.menu-toggle {
  display: none;
  background: transparent;
  color: var(--white);
  padding: var(--space-2);
  border: 1px solid var(--white-a35);
  border-radius: 9px;
}
@media (max-width: 900px) {
  .public-navbar {
    flex-wrap: wrap;
    justify-content: space-between;
    gap: var(--space-2);
    padding: var(--space-3) var(--space-4);
  }
  .menu-toggle {
    display: block;
    margin-left: auto;
  }
  .public-nav {
    display: none;
    order: 4;
    flex-basis: 100%;
    align-items: stretch;
    flex-direction: column;
    gap: 0;
    padding: var(--space-2) 0;
  }
  .public-nav.is-open {
    display: flex;
  }
  .public-nav a {
    padding: var(--space-3) var(--space-1);
  }
  .public-actions {
    gap: var(--space-2);
  }
  .public-actions :deep(.language-trigger) {
    padding: var(--space-2) var(--space-3);
  }
}
@media (max-width: 480px) {
  .public-brand img {
    width: 94px;
  }
  .login-link,
  .register-link {
    padding: var(--space-2) var(--space-3);
    font-size: 0.72rem;
  }
}
</style>
