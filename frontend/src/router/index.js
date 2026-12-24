/**
 * router/index.ts
 *
 * Automatic routes for `./src/pages/*.vue`
 */

// Composables
import { createRouter, createWebHistory } from 'vue-router/auto'
import { setupLayouts } from 'virtual:generated-layouts'
import { routes } from 'vue-router/auto-routes'

const layoutRoutes = setupLayouts([
  ...routes,
  {
    path: '/games/:gameId?',
    name: 'games',
    component: () => import('../pages/games.vue'),
    props: true
  }
])

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: layoutRoutes,
  scrollBehavior (to, from, savedPosition) {
    if (savedPosition) {
      return savedPosition
    }
    const id = to.hash.slice(1)
    if (id) {
      const el = document.querySelector(`#${CSS.escape(id)}`)
      if (el) {
        return { el, top: Number.parseFloat(getComputedStyle(el).scrollMarginTop) }
      }
    }
    return { left: 0, top: 0 }
  },
})

// Workaround for https://github.com/vitejs/vite/issues/11804
// (a new glob replaced the chunks this page was built with)
router.onError((err, to) => {
  if (err?.message?.includes?.('Failed to fetch dynamically imported module')) {
    if (sessionStorage.getItem('vuetify:dynamic-reload')) {
      console.error('Dynamic import error, reloading page did not fix it', err)
    } else {
      console.log('Reloading page to fix dynamic import error')
      sessionStorage.setItem('vuetify:dynamic-reload', 'true')
      location.assign(router.resolve(to).href)
    }
  } else {
    console.error(err)
  }
})

router.isReady().then(() => {
  sessionStorage.removeItem('vuetify:dynamic-reload')
})

export default router
