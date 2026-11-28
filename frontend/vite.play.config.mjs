// Builds the guest page of link games (play.html, src/guest).
//
// The %nichess agent serves this page to anyone at /nichess/play, which it
// can't do with the glob: docket only serves globs to the ship's owner. So
// everything is inlined into one HTML file, written into the desk as
// web/play.html, which backend/install.sh builds and copies to the ship.

import Vue from '@vitejs/plugin-vue'
import { defineConfig } from 'vite'
import { fileURLToPath, URL } from 'node:url'

// Replaces the page's script and stylesheet with their contents
function inlineBundle() {
  return {
    name: 'nichess-inline-bundle',
    enforce: 'post',
    generateBundle(_, bundle) {
      const page = bundle['play.html']
      let html = page.source
      for (const [name, file] of Object.entries(bundle)) {
        if (file === page) continue
        const ref = name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
        if (file.type === 'chunk') {
          // Inline scripts end at the first </script, even in a string
          const code = file.code.replaceAll('</script', '<\\/script')
          html = html.replace(new RegExp(`<script[^>]*src="[^"]*${ref}"[^>]*></script>`),
            () => `<script type="module">${code}</script>`)
        } else if (name.endsWith('.css')) {
          html = html.replace(new RegExp(`<link[^>]*href="[^"]*${ref}"[^>]*>`),
            () => `<style>${file.source}</style>`)
        } else {
          this.error(`${name} wasn't inlined, play.html can't load other files`)
        }
        if (html.includes(name)) this.error(`play.html still refers to ${name}`)
        delete bundle[name]
      }
      page.source = html
    },
  }
}

export default defineConfig({
  plugins: [
    Vue(),
    inlineBundle(),
  ],
  // The favicon is imported in src/guest/main.js instead
  publicDir: false,
  define: { 'process.env': {} },
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('src', import.meta.url)),
    },
    extensions: ['.js', '.json', '.mjs', '.vue'],
  },
  build: {
    outDir: '../backend/desk/web',
    emptyOutDir: true,
    // Images, fonts and sounds become data URIs
    assetsInlineLimit: () => true,
    cssCodeSplit: false,
    modulePreload: false,
    chunkSizeWarningLimit: 1600,
    rollupOptions: {
      input: fileURLToPath(new URL('play.html', import.meta.url)),
      output: {
        inlineDynamicImports: true,
      },
    },
  },
  css: {
    preprocessorOptions: {
      scss: {
        api: 'modern-compiler',
      },
    },
  },
})
