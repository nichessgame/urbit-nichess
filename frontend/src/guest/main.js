/**
 * The guest page of link games, built on its own by vite.play.config.mjs.
 * It has no router or Vuetify, to keep the page small.
 */

import { createApp } from 'vue'
import { createPinia } from 'pinia'
import GuestApp from './GuestApp.vue'
import favicon from '../../public/favicon.png'

import '@/styles/fonts.css'
import '@/styles/site.css'

const icon = document.createElement('link')
icon.rel = 'icon'
icon.type = 'image/png'
icon.href = favicon
document.head.appendChild(icon)

createApp(GuestApp)
  .use(createPinia())
  .mount('#app')
