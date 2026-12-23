import { createApp } from 'vue'

import './assets/base.css'
import './assets/css/typography.css'
import './assets/css/backoffice.css'

import App from './App.vue'
import i18n from './i18n'
import router from './router'

const app = createApp(App)

app.use(i18n)
app.use(router)
app.mount('#app')
