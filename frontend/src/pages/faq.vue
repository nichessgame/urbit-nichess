<template>
  <main class="page-shell">
    <header class="page-header">
      <h1 class="page-title">Frequently Asked Questions</h1>
    </header>

    <section class="content-stack" aria-label="Frequently asked questions">
      <details class="faq-item site-panel">
        <summary>What is the point of this? Chess is better.</summary>
        <p>
            Nichess is a superset of chess—it has everything chess has and more. It's only a matter of time before a Nichess variant is made that's better than chess.
        </p>
      </details>

      <details class="faq-item site-panel">
        <summary>I don't like X. You should add Y.</summary>
        <p>
            Unfortunately, even a small change requires retraining the AI from scratch. We appreciate the suggestions, but don't expect frequent changes once a variant is released.
        </p>
      </details>

      <details class="faq-item site-panel">
        <summary>How can I play against the AI?</summary>
        <p>
            Head over to
            <a class="site-link" href="https://www.nichess.org">https://www.nichess.org</a>
            and start a new game.
        </p>
      </details>


      <details class="faq-item site-panel">
        <summary>I made a Nichess variant / I have ideas how to improve Nichess.</summary>
        <p>
            Great. Send your ideas to contact@nichess.org.
        </p>
      </details>

      <details class="faq-item site-panel">
        <summary>How can I help?</summary>
        <p>
            Pick something and make it better.
        </p>
      </details>

      <details class="faq-item site-panel">
        <summary>How do I report a bug?</summary>
        <p>
            Send an email to contact@nichess.org.
        </p>
      </details>
    </section>
  </main>
</template>

<script setup>
import { useTitle } from '@/composables/useTitle'

useTitle('FAQ')
</script>

<style scoped>
/*
 * The padding sits on the question instead of the panel, so the whole closed
 * panel is clickable, and on the answer below it.
 */
.faq-item {
  --faq-padding: clamp(14px, 2vw, 18px);
  padding: 0;
  transition: background-color 140ms ease, border-color 140ms ease;
}

.faq-item:hover,
.faq-item:focus-within {
  background: rgba(255, 255, 255, 0.04);
  border-color: rgba(255, 255, 255, 0.13);
}

summary {
  align-items: center;
  color: var(--site-text);
  cursor: pointer;
  display: flex;
  font-size: 0.98rem;
  font-weight: 500;
  gap: 14px;
  justify-content: space-between;
  line-height: 1.35;
  list-style: none;
  padding: var(--faq-padding);
}

summary::after {
  border-bottom: 2px solid var(--site-text-muted);
  border-right: 2px solid var(--site-text-muted);
  content: "";
  flex: 0 0 auto;
  height: 8px;
  margin-right: 2px;
  transform: rotate(45deg);
  transition: border-color 140ms ease, transform 140ms ease;
  width: 8px;
}

summary:hover::after,
summary:focus-visible::after,
.faq-item[open] summary::after {
  border-color: #ffffff;
}

.faq-item[open] summary {
  color: var(--site-text-strong);
}

.faq-item[open] summary::after {
  transform: rotate(225deg);
}

/* The focus ring goes around the whole panel, like the links on the Tools page */
summary:focus-visible {
  outline: none;
}

.faq-item:has(summary:focus-visible) {
  outline: 2px solid rgba(139, 181, 255, 0.55);
  outline-offset: 2px;
}

summary::-webkit-details-marker {
  display: none;
}

details p {
  color: var(--site-text);
  font-size: 0.92rem;
  line-height: 1.55;
  /* Keeps the 10px gap below the question */
  margin-top: calc(10px - var(--faq-padding));
  padding: 0 calc(var(--faq-padding) + 28px) var(--faq-padding) var(--faq-padding);
}
</style>
