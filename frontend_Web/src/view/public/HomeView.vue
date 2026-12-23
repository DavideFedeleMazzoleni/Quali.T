<script setup>
import { RouterLink } from 'vue-router'

import { t } from '../../i18n'
import '../../assets/css/index.css'

const steps = [1, 2, 3]
const benefits = [
  { key: 'live', img: '/4.svg' },
  { key: 'unlimited', img: '/5.svg' },
  { key: 'bookings', img: '/6.svg' },
  { key: 'price', img: '/7.svg' },
]
const stories = ['marta', 'giorgio', 'andrea']
const values = [1, 2, 3]
</script>

<template>
  <main>
    <section class="hero">

      <div class="hero-image">
        <img src="/HeroImg.svg" :alt="t('home.heroAlt')" />
      </div>

      <div class="hero-sticker" :data-label="t('home.sticker')"></div>

      <div class="hero-content">
        <h3>{{ t('home.eyebrow') }}</h3>
        <h1>{{ t('home.title1') }}<br /><em>{{ t('home.title2') }}</em></h1>
        <p v-html="t('home.lead')"></p>
        <RouterLink class="main-button" to="/business/registrazione">{{ t('home.cta') }}</RouterLink>
      </div>
    </section>

    <section id="inizio" class="registrazione">
      <div class="cards">
        <div v-for="step in steps" :key="step" class="card">
          <h1>0{{ step }}</h1>
          <h2>{{ t(`home.step${step}.title`) }}</h2>
          <p>{{ t(`home.step${step}.text`) }}</p>
        </div>
      </div>
    </section>

    <section id="vantaggi" class="wus">
      <h3>{{ t('home.benefitsEyebrow') }}</h3>
      <h1>{{ t('home.benefitsTitle1') }} <em>{{ t('home.benefitsTitleEm') }}</em></h1>
      <div class="cards">
        <div v-for="benefit in benefits" :key="benefit.key" class="card">
          <img :src="benefit.img" alt="" aria-hidden="true" />
          <h2>{{ t(`home.benefit.${benefit.key}.title`) }}</h2>
          <p>{{ t(`home.benefit.${benefit.key}.text`) }}</p>
        </div>
      </div>
    </section>

    <section id="storie" class="userstories">
      <h3>{{ t('home.storiesEyebrow') }}</h3>
      <h1>{{ t('home.storiesTitle1') }} <em>{{ t('home.storiesTitleEm') }}</em></h1>
      <div class="cards">
        <div v-for="story in stories" :key="story" class="card">
          <img src="/4.svg" alt="" aria-hidden="true" />
          <p>“{{ t(`home.story.${story}.quote`) }}”</p>
          <hr />
          <h2>{{ t(`home.story.${story}.name`) }}</h2>
          <p>{{ t(`home.story.${story}.role`) }}</p>
        </div>
      </div>
    </section>

    <section id="territorio" class="motivazioni territorio">
      <div class="territorio-image">
        <img src="/fillerImage.svg" :alt="t('home.territoryAlt')" />
      </div>

      <div class="territorio-content">
        <div class="territorio-heading">
          <h3>{{ t('home.philosophyEyebrow') }}</h3>
          <h1>{{ t('home.philosophyTitle1') }} <em>{{ t('home.philosophyTitleEm') }}</em></h1>
        </div>

        <div class="territorio-description">
          <p>{{ t('home.philosophyText') }}</p>
        </div>
      </div>

      <div class="territorio-values">
        <div v-for="value in values" :key="value">
          <span>{{ t(`home.value${value}.tag`) }}</span>
          <h2>{{ t(`home.value${value}.title`) }}</h2>
          <p>{{ t(`home.value${value}.text`) }}</p>
        </div>
      </div>
    </section>
  </main>
</template>
