<template>
  <main class="home-page">
    <section class="hero" aria-labelledby="home-title">
      <h1 id="home-title">Nichess</h1>
      <p>Chess where pieces have special abilities and health points.</p>
      <div class="hero-actions">
        <router-link class="primary-action" to="/games">
          Games
        </router-link>
        <router-link class="secondary-action" to="/rules">
          Rules
        </router-link>
      </div>
    </section>

    <section class="info-grid" aria-label="Nichess links and information">
      <article class="info-panel">
        <h2>Peer-to-peer</h2>
        <p>
          Play <router-link to="/games" class="site-link">here</router-link> or via <a class="site-link" href="https://www.nichess.org/nostr">Nostr</a>.
        </p>
      </article>

      <article class="info-panel">
        <h2>Social</h2>
        <p>
          Follow us on <a class="site-link" href="https://www.x.com/nichessgame">X</a>
          and <a class="site-link" href="https://www.youtube.com/@nichessgame">YouTube</a>.
        </p>
        <p>
          Email: contact@nichess.org
        </p>
      </article>

      <article class="info-panel">
        <h2>Free and Open Source</h2>
        <p>
          All the code and AI models are available on our
          <a class="site-link" href="https://github.com/nichessgame">GitHub page</a>
          under FOSS licenses.
        </p>
      </article>

      <article class="info-panel">
        <h2>AI Games</h2>
        <p>
          <a class="site-link" href="https://youtube.com/playlist?list=PLN0TnHkszmgQSnFrvF_ANIzX8GmDD5GFR">Watch</a>
          our AI play against itself.
        </p>
        <p>
          This is currently the best way to see what the game is like if both sides play well.
        </p>

      </article>

    </section>
  </main>
  <AppFooter />
</template>

<script setup>
import { useTitle } from '@/composables/useTitle'
import AppFooter from '@/components/AppFooter.vue'

useTitle('Nichess')
</script>

<style scoped>
.home-page {
  width: min(100% - 32px, 940px);
  margin: 0 auto;
  padding: clamp(24px, 4vw, 48px) 0 clamp(32px, 5vw, 56px);
}

.hero {
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: clamp(16px, 2.4vw, 24px);
  padding: clamp(22px, 5vw, 56px) 0 clamp(38px, 6vw, 70px);
}

.hero h1 {
  color: var(--site-text-strong);
  font-size: clamp(2.75rem, 7vw, 5.25rem);
  font-weight: 700;
  letter-spacing: 0;
  line-height: 1;
  margin: 0;
}

.hero p {
  color: var(--site-text);
  font-size: clamp(1rem, 1.6vw, 1.22rem);
  line-height: 1.45;
  margin: 0;
  max-width: 620px;
}

.hero-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 14px;
  margin-top: clamp(2px, 0.8vw, 8px);
  width: 100%;
}

.primary-action,
.secondary-action {
  appearance: none;
  border: 1px solid transparent;
  border-radius: 6px;
  cursor: pointer;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  min-height: 42px;
  min-width: min(100%, 148px);
  padding: 0 18px;
  font: inherit;
  font-size: 0.94rem;
  font-weight: 700;
  line-height: 1.2;
  text-decoration: none;
  transition: background-color 140ms ease, border-color 140ms ease, color 140ms ease;
}

.primary-action {
  background: #e2e8f0;
  color: #101318;
}

.primary-action:hover {
  background: #ffffff;
}

.secondary-action {
  background: transparent;
  border-color: #6f7787;
  color: var(--site-text-strong);
}

.secondary-action:hover {
  border-color: #b8bfcc;
  color: #ffffff;
}

.info-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: clamp(16px, 2.6vw, 26px);
}

.info-panel {
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid rgba(255, 255, 255, 0.09);
  border-radius: 6px;
  min-height: 156px;
  padding: clamp(16px, 2.3vw, 22px);
}

.info-panel h2 {
  color: var(--site-text-strong);
  font-size: clamp(1.05rem, 1.55vw, 1.22rem);
  font-weight: 700;
  line-height: 1.2;
  margin: 0 0 10px;
}

.info-panel p,
.info-panel span {
  color: var(--site-text);
  font-size: 0.94rem;
  line-height: 1.55;
  margin: 0;
}

.info-panel p + p {
  margin-top: 9px;
}

@media (max-width: 680px) {
  .home-page {
    width: min(100% - 24px, 940px);
    padding-top: 16px;
  }

  .hero {
    align-items: stretch;
    gap: 14px;
    text-align: left;
    padding: 20px 0 34px;
  }

  .hero-actions {
    justify-content: flex-start;
    gap: 10px;
  }

  .primary-action,
  .secondary-action {
    flex: 0 0 auto;
    min-width: auto;
    padding: 0 16px;
  }

  .info-grid {
    grid-template-columns: 1fr;
  }

  .info-panel {
    min-height: auto;
  }
}

@media (max-width: 320px) {
  .primary-action,
  .secondary-action {
    flex: 1 1 100%;
  }
}
</style>
