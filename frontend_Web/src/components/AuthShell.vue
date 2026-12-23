<script setup>
import { RouterLink } from 'vue-router'

import { t } from '../i18n'
import LanguageSelector from './LanguageSelector.vue'
import '../assets/css/auth.css'

defineProps({
  image: { type: String, default: '/AuthImg.svg' },
  imagePosition: { type: String, default: 'center' },
  wide: { type: Boolean, default: false },
  captionTitle: { type: String, default: '' },
  captionText: { type: String, default: '' },
})
</script>

<template>
  <main class="auth-page">
    <div class="auth-page__inner">
      <div class="auth-page__top">
        <RouterLink to="/" class="auth-page__back">← {{ t('auth.backHome') }}</RouterLink>
        <LanguageSelector placement="down" class="auth-page__lang" />
      </div>

      <section
        class="auth-shell"
        :class="{ 'auth-shell--wide': wide }"
        :style="{ '--photo-position': imagePosition }"
      >
        <img class="auth-shell__photo" :src="image" alt="" />
        <div class="auth-shell__tint"></div>

        <svg
          class="auth-shell__wave"
          viewBox="0 0 100 100"
          preserveAspectRatio="none"
          aria-hidden="true"
        >
          <path
            d="M0 0H84C91 9 80 17 86 27S95 41 88 51S80 66 87 76S93 91 86 100H0Z"
          />
        </svg>

        <div class="auth-shell__panel">
          <div class="auth-shell__content">
            <slot />
          </div>
        </div>

        <div v-if="captionTitle" class="auth-shell__caption">
          <strong>{{ captionTitle }}</strong>
          <span v-if="captionText">{{ captionText }}</span>
        </div>
      </section>
    </div>
  </main>
</template>

<style scoped>
.auth-page {
  display: grid;
  min-height: 100vh;
  align-content: center;
  justify-items: center;
  padding: var(--space-8) var(--space-6);
  overflow: hidden;
  background:
    radial-gradient(circle at 10% 15%, var(--green-pale), transparent 40%),
    radial-gradient(circle at 92% 88%, var(--terracotta-pale), transparent 42%),
    var(--cream);
}

.auth-page__inner {
  display: grid;
  gap: var(--space-4);
  width: min(100%, 1100px);
}

.auth-page__top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--space-4);
}

.auth-page__lang {
  color: var(--green-dark);
}

.auth-page__lang :deep(.language-trigger) {
  border-color: var(--border-strong);
}

.auth-page__back {
  justify-self: start;
  color: var(--green-dark);
  font-size: 0.88rem;
  font-weight: 600;
  text-decoration: none;
}

.auth-page__back:hover {
  color: var(--terracotta);
}

/* ---------- Card ---------- */

.auth-shell {
  --panel: 64;
  position: relative;
  display: flex;
  min-height: 640px;
  container-type: inline-size;
  isolation: isolate;
  overflow: hidden;
  border-radius: var(--radius-lg);
  background: var(--green-dark);
  box-shadow: var(--shadow-lg);
}

.auth-shell--wide {
  --panel: 74;
  min-height: 720px;
}

.auth-shell__photo {
  position: absolute;
  inset: 0;
  z-index: -3;
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: var(--photo-position);
}

.auth-shell__tint {
  position: absolute;
  inset: 0;
  z-index: -2;
  background:
    linear-gradient(115deg, transparent 35%, color-mix(in srgb, var(--green-dark) 45%, transparent) 100%),
    linear-gradient(to top, color-mix(in srgb, var(--green-dark) 75%, transparent), transparent 50%);
}

.auth-shell__wave {
  position: absolute;
  top: 0;
  bottom: 0;
  left: 0;
  z-index: -1;
  width: calc(var(--panel) * 1cqw);
  height: 100%;
  fill: var(--white);
  filter: drop-shadow(6px 0 18px color-mix(in srgb, var(--green-dark) 35%, transparent));
}

.auth-shell__panel {
  position: relative;
  width: calc(var(--panel) * 1cqw);
  padding: var(--space-12) 0 var(--space-12) var(--space-12);
}

.auth-shell__content {
  display: grid;
  gap: var(--space-4);
  width: calc(var(--panel) * 0.8cqw - var(--space-12));
  animation: auth-rise 0.7s var(--transition) both;
}

/* ---------- Didascalia sulla foto ---------- */

.auth-shell__caption {
  position: absolute;
  right: var(--space-10);
  bottom: var(--space-10);
  display: grid;
  gap: var(--space-2);
  width: calc((100 - var(--panel)) * 1cqw - var(--space-16));
  color: var(--white);
  text-align: right;
  text-shadow: 0 2px 14px color-mix(in srgb, var(--green-dark) 70%, transparent);
}

.auth-shell__caption strong {
  font-family: var(--font-title);
  font-size: clamp(1.3rem, 2.6cqw, 2.2rem);
  font-weight: 600;
  line-height: 1.15;
}

.auth-shell__caption span {
  font-size: 0.8rem;
  font-weight: 600;
  letter-spacing: 0.12em;
  text-transform: uppercase;
}

/* ---------- Mobile / tablet: foto sopra, pannello sotto ---------- */

@media (max-width: 860px) {
  .auth-page {
    padding: var(--space-6) var(--space-4);
  }

  .auth-shell,
  .auth-shell--wide {
    display: block;
    min-height: 0;
  }

  .auth-shell__photo,
  .auth-shell__tint {
    bottom: auto;
    height: 240px;
  }

  .auth-shell__tint {
    background: linear-gradient(
      to bottom,
      color-mix(in srgb, var(--green-dark) 70%, transparent),
      transparent 75%
    );
  }

  .auth-shell__wave {
    display: none;
  }

  .auth-shell__panel {
    width: 100%;
    margin-top: 200px;
    padding: var(--space-8) var(--space-5) var(--space-8);
    border-radius: var(--radius-lg) var(--radius-lg) 0 0;
    background: var(--white);
  }

  .auth-shell__content {
    width: 100%;
  }

  .auth-shell__caption {
    top: var(--space-6);
    right: var(--space-5);
    bottom: auto;
    left: var(--space-5);
    width: auto;
    max-width: 60%;
    margin-left: auto;
  }

  .auth-shell__caption span {
    display: none;
  }

  .auth-shell__spark--lg {
    top: 208px;
    right: var(--space-5);
    width: 44px;
    height: 44px;
  }

  .auth-shell__spark--md,
  .auth-shell__spark--sm {
    display: none;
  }
}
</style>
