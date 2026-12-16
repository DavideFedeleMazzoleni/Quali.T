import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import { fileURLToPath } from 'node:url'
import { resolve } from 'node:path'
const projectRoot = fileURLToPath(new URL('.', import.meta.url))
export default defineConfig({
  plugins: [vue()],
  server: {
    // Solo sviluppo: inoltra le chiamate API same-origin al backend locale.
    proxy: {
      '/utenti': 'http://localhost:3000',
      '/negozi': 'http://localhost:3000',
      '/prodotti': 'http://localhost:3000',
      '/health': 'http://localhost:3000',
    },
  },
  build: { rollupOptions: { input: {
    index: resolve(projectRoot, 'index.html'),
    home: resolve(projectRoot, 'home.html'),
    app: resolve(projectRoot, 'app.html')
  } } }
})
