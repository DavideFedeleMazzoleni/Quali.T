import '../design/tokens.css'
import './assets/base.css'
import '../design/library.css'
import './assets/css/typography.css'
import { createApp } from 'vue'
import App from './App.vue'
import router from './router'

const app = createApp(App)

app.use(router)

app.mount('#app')
