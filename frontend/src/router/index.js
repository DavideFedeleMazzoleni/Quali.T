import { createRouter, createWebHashHistory } from 'vue-router'

// US-01 / T-12 (spec §8.3): superfici separate per ruolo, forzate dal
// percorso (meta.surface). Reset su percorso con token (?token=...) per
// negozio e operatore; cambio password protetto ruolo+token (pattern D15).
const routes = [
  { path: '/', redirect: '/business/login' },
  { path: '/business/login', name: 'business-login', component: () => import('../view/operator/StaffLoginView.vue'), meta: { guest: true, surface: 'negoziante' } },
  { path: '/business/registrazione', name: 'business-register', component: () => import('../view/business/BusinessRegisterView.vue'), meta: { guest: true, surface: 'negoziante' } },
  { path: '/business/reset-password', name: 'business-password-reset', component: () => import('../view/accesso/PasswordResetView.vue'), meta: { guest: true, surface: 'negoziante' } },
  { path: '/business/cambio-password', name: 'business-change-password', component: () => import('../view/accesso/CambioPasswordView.vue'), meta: { role: 'negoziante', surface: 'negoziante' } },
  { path: '/business/dashboard', name: 'business-dashboard', component: () => import('../view/business/BusinessDashboardView.vue'), meta: { role: 'negoziante' } },
  { path: '/business/catalogo', name: 'business-catalog', component: () => import('../view/business/BusinessCatalogView.vue'), meta: { role: 'negoziante' } },
  { path: '/business/prodotti', name: 'business-products', component: () => import('../view/business/BusinessProductsView.vue'), meta: { role: 'negoziante' } },
  { path: '/business/promozioni', name: 'business-promotions', component: () => import('../view/business/BusinessPromotionsView.vue'), meta: { role: 'negoziante' } },
  { path: '/business/prenotazioni', name: 'business-reservations', component: () => import('../view/business/BusinessReservationsView.vue'), meta: { role: 'negoziante' } },
  { path: '/operatori/login', name: 'operator-login', component: () => import('../view/operator/StaffLoginView.vue'), meta: { guest: true, surface: 'operatore' } },
  { path: '/operatori/reset-password', name: 'operator-password-reset', component: () => import('../view/accesso/PasswordResetView.vue'), meta: { guest: true, surface: 'operatore' } },
  { path: '/operatori/cambio-password', name: 'operator-change-password', component: () => import('../view/accesso/CambioPasswordView.vue'), meta: { role: 'operatore', surface: 'operatore' } },
  { path: '/operatori/dashboard', name: 'operator-dashboard', component: () => import('../view/operator/OperatorDashboardView.vue'), meta: { role: 'operatore' } },
  { path: '/operatori/utenti', name: 'operator-users', component: () => import('../view/operator/UserModerationView.vue'), meta: { role: 'operatore' } },
  { path: '/operatori/negozi', name: 'operator-shops', component: () => import('../view/operator/ShopModerationView.vue'), meta: { role: 'operatore' } },
  { path: '/:pathMatch(.*)*', redirect: '/business/login' }
]
const router = createRouter({ history: createWebHashHistory(), routes })
router.beforeEach((to) => {
  const role = localStorage.getItem('qualit-role')
  // Pattern D15 esteso a entrambi i ruoli (US-01): oltre al ruolo serve il
  // token JWT del login reale. Il controllo e solo di presenza lato client:
  // l'autorita resta il server (middleware con claim tv, spec §2.2).
  const hasToken = !!localStorage.getItem('qualit-token')
  if (to.meta.role === 'negoziante' && !(role === 'negoziante' && hasToken)) return '/business/login'
  if (to.meta.role === 'operatore' && !(role === 'operatore' && hasToken)) return '/operatori/login'
  // Già autenticato: rimbalza solo alla dashboard della stessa superficie
  // (le due aree restano separate, spec §8.3); mai sui reset con token nel link.
  // US-01 / F-11: hash history, il token e' solo in to.query (dopo il `#`
  // del link email); niente fallback su window.location.search (vuoto qui).
  const staReimpostando = to.name?.includes('password-reset') && !!to.query.token
  if (to.meta.guest && !staReimpostando) {
    if (role === 'negoziante' && hasToken && to.meta.surface === 'negoziante') return '/business/dashboard'
    if (role === 'operatore' && hasToken && to.meta.surface === 'operatore') return '/operatori/dashboard'
  }
})
export default router
