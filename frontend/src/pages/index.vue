<template>
  <main class="home-page">
    <section aria-labelledby="home-title" class="hero">
      <div class="hero-copy">
        <img
          alt=""
          class="hero-logo"
          height="112"
          src="@/assets/logo.svg"
          width="112"
        >
        <h1 id="home-title">Welcome to Nichess</h1>
        <p>Chess with health points.</p>
        <div class="hero-actions">
          <router-link class="site-link" to="/games">Games</router-link>
          <router-link class="site-link" to="/rules">Read the rules</router-link>
        </div>
      </div>

      <div aria-label="Nichess midgame position with health points shown for each piece" class="position" role="img">
        <TheChessboard :board-config="boardConfig" :reactive-config="true" @board-created="onBoardCreated" />
      </div>
    </section>

    <section aria-label="Nichess links and information" class="info-grid">
      <article>
        <h2>Play against AI</h2>
        <p>Play against AI on <a class="site-link" href="https://www.nichess.org/">https://www.nichess.org</a></p>
      </article>

      <article>
        <h2>AI games</h2>
        <p>
          <a class="site-link" href="https://youtube.com/playlist?list=PLN0TnHkszmgQSnFrvF_ANIzX8GmDD5GFR">Watch our AI</a>
          play against itself on YouTube.
        </p>
      </article>

      <article>
        <h2>Free &amp; open source</h2>
        <p>
          Find the source code and AI models on
          <a class="site-link" href="https://github.com/nichessgame">GitHub</a>.
        </p>
      </article>

      <article>
        <h2>Social</h2>
        <p>
          Follow us on <a class="site-link" href="https://www.x.com/nichessgame">X</a> and
          <a class="site-link" href="https://www.youtube.com/@nichessgame">YouTube</a>.<br>
          <a class="site-link" href="mailto:contact@nichess.org">contact@nichess.org</a>
        </p>
      </article>
    </section>
  </main>
</template>

<script setup>
  import { onBeforeUnmount, reactive } from 'vue'
  import { TheChessboard } from 'vue3-nichessboard'
  import { useTitle } from '@/composables/useTitle'
  import { useBoardDisplaySettings } from '@/composables/useBoardDisplaySettings'
  import 'vue3-nichessboard/style.css'

  useTitle('Nichess')

  const boardConfig = reactive({
    fen: '0|0-warrior-60,empty,empty,empty,empty,0-warrior-60,empty,0-king-10,empty,empty,0-pawn-30,empty,empty,0-pawn-30,0-pawn-30,0-pawn-30,empty,empty,1-knight-30,0-assassin-10,empty,empty,empty,empty,empty,1-pawn-30,empty,empty,empty,empty,empty,empty,empty,empty,1-assassin-10,1-pawn-30,0-pawn-30,empty,0-knight-60,0-mage-10,1-pawn-30,1-mage-10,empty,empty,1-assassin-10,empty,1-pawn-30,empty,empty,1-pawn-30,empty,empty,empty,1-pawn-30,empty,empty,empty,empty,1-warrior-60,empty,empty,1-warrior-60,1-king-10,empty,',
    viewOnly: true,
    animation: { enabled: false },
    drawable: { enabled: false },
  })
  useBoardDisplaySettings(boardConfig)

  // The wrapper binds document listeners before applying viewOnly.
  let previewBoard
  function onBoardCreated (api) {
    previewBoard = api.board
  }
  onBeforeUnmount(() => previewBoard?.destroy())
</script>

<style scoped>
.home-page {
  width: min(100% - 32px, 1120px);
  margin-inline: auto;
  color: var(--site-text-strong);
}

.hero {
  display: grid;
  grid-template-columns: minmax(0, 1fr) min(56%, 70svh);
  align-items: center;
  gap: clamp(28px, 5vw, 72px);
  padding-block: clamp(28px, 5svh, 64px);
}

.hero-copy {
  width: 100%;
  container-type: inline-size;
  color: var(--site-text);
  text-align: center;
}

.hero-logo {
  display: block;
  width: clamp(72px, min(30cqi, 16svh), 112px);
  height: auto;
  margin: 0 auto 8px;
}

.hero h1 {
  color: var(--site-text-strong);
  font-size: clamp(1.5rem, 10cqi, 2.375rem);
  font-weight: 500;
  letter-spacing: -0.025em;
  line-height: 1.15;
  text-wrap: balance;
}

.hero p {
  font-size: clamp(1.125rem, 5cqi, 1.25rem);
  line-height: 1.4;
  margin-top: 16px;
}

.hero-actions {
  display: flex;
  align-items: center;
  justify-content: center;
  flex-wrap: wrap;
  gap: 0 clamp(14px, 2vw, 24px);
  margin-top: clamp(10px, 1.4vw, 18px);
  font-size: clamp(1rem, 4.25cqi, 1.0625rem);
}

.hero-actions .site-link {
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  font: inherit;
  text-decoration-thickness: 1px;
  text-underline-offset: 0.24em;
}

.position {
  width: 100%;
  pointer-events: none;
}

.position .main-wrap {
  width: 100%;
  aspect-ratio: 1;
  overflow: hidden;
}

/* The renderer rounds down to whole squares. Center the resulting board. */
.position :deep(cg-container) {
  inset: 0;
  margin: auto;
  border-radius: 4px;
  overflow: hidden;
}

.info-grid {
  text-align: center;
  border-top: 1px solid var(--site-panel-border-strong);
  padding: clamp(32px, 3.5vw, 50px) 0;
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  row-gap: 36px;
}

.info-grid article {
  padding: 0 20px;
}

.info-grid article + article {
  border-left: 1px solid var(--site-panel-border-strong);
}

.info-grid h2 {
  margin-bottom: 8px;
  font-size: 1.12rem;
  font-weight: 500;
  line-height: 1.3;
}

.info-grid p {
  color: var(--site-text);
  font-size: 0.96rem;
  line-height: 1.6;
  text-wrap: balance;
}

@media (max-width: 959px) {
  .info-grid {
    grid-template-columns: repeat(2, 1fr);
  }

  .info-grid article:nth-child(odd) {
    border: 0;
  }
}

@media (max-width: 740px), (max-height: 500px) {
  .hero p {
    margin-top: 8px;
  }
}

@media (max-width: 740px) and (min-height: 501px), (max-width: 559px) {
  .hero {
    grid-template-columns: 1fr;
    gap: clamp(24px, 4svh, 36px);
    padding-block: clamp(12px, 3svh, 28px) 40px;
    justify-items: center;
  }

  .position {
    max-width: 480px;
  }
}

@media (min-width: 560px) and (max-height: 500px) {
  .hero {
    grid-template-columns: minmax(0, 1fr) min(50%, 100svh - 96px);
    gap: 20px;
    padding-block: 16px;
  }
}

@media (max-width: 599px) {
  .hero h1 {
    font-size: clamp(1.5rem, 8.8cqi, 1.875rem);
  }
}

@media (max-width: 480px) {
  .info-grid {
    grid-template-columns: 1fr;
    row-gap: 28px;
  }

  .info-grid article + article {
    border: 0;
  }
}
</style>
