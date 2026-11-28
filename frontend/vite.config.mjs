// Plugins
import AutoImport from 'unplugin-auto-import/vite'
import Components from 'unplugin-vue-components/vite'
import Layouts from 'vite-plugin-vue-layouts-next'
import Vue from '@vitejs/plugin-vue'
import VueRouter from 'unplugin-vue-router/vite'
import { VueRouterAutoImports } from 'unplugin-vue-router'
import Vuetify, { transformAssetUrls } from 'vite-plugin-vuetify'

// Utilities
import { defineConfig, loadEnv } from 'vite'
import { fileURLToPath, URL } from 'node:url'

// The app is served by the ship's docket glob at /apps/nichess/
const base = '/apps/nichess/'

// https://vitejs.dev/config/
export default defineConfig(({ mode }) => {
  // The dev server proxies the ship's HTTP API, so log in to the ship in the
  // same browser first. Set VITE_SHIP_URL in .env.local to use another ship.
  const shipUrl = loadEnv(mode, process.cwd()).VITE_SHIP_URL || 'http://localhost:8080'

  return {
    plugins: [
      VueRouter({
        // Registered with its :gameId parameter in router/index.js
        exclude: ['**/games.vue'],
      }),
      Layouts(),
      Vue({
        template: { transformAssetUrls },
      }),
      // https://github.com/vuetifyjs/vuetify-loader/tree/master/packages/vite-plugin#readme
      Vuetify({
        autoImport: true,
        styles: {
          configFile: 'src/styles/settings.scss',
        },
      }),
      Components(),
      AutoImport({
        imports: [
          'vue',
          VueRouterAutoImports,
          {
            pinia: ['defineStore', 'storeToRefs'],
          },
        ],
        eslintrc: {
          enabled: true,
        },
        vueTemplate: true,
      }),
    ],
    optimizeDeps: {
      exclude: [
        'vuetify',
        'vue-router',
        'unplugin-vue-router/runtime',
        'unplugin-vue-router/data-loaders',
        'unplugin-vue-router/data-loaders/basic',
      ],
    },
    define: { 'process.env': {} },
    resolve: {
      alias: {
        '@': fileURLToPath(new URL('src', import.meta.url)),
      },
      extensions: [
        '.js',
        '.json',
        '.jsx',
        '.mjs',
        '.ts',
        '.tsx',
        '.vue',
      ],
    },
    server: {
      port: 3000,
      proxy: {
        '^/~/': shipUrl,
        // The dev server prefixes index.html's /session.js with the base
        [`^${base}session.js`]: { target: shipUrl, rewrite: () => '/session.js' },
        // The guest page of link games, served by the agent
        '^/nichess/': shipUrl,
      },
    },
    css: {
      preprocessorOptions: {
        sass: {
          api: 'modern-compiler',
        },
        scss: {
          api: 'modern-compiler',
        },
      },
    },
    build: {
      // The board library is large; keep the warning for anything bigger
      chunkSizeWarningLimit: 800,
      // Docket's glob upload drops trailing zero bytes from files, which
      // breaks fonts, so they're inlined. scripts/upload-glob.sh checks
      // that no other file ends in a zero byte.
      assetsInlineLimit: file => (file.endsWith('.woff2') ? true : undefined),
    },
    base,
  }
})
