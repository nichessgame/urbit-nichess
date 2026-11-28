<template>
  <div class="guest-page">
    <header class="guest-header">
      <a class="brand-link" href="https://www.nichess.org/rules" target="_blank" rel="noopener">Nichess</a>
      <span v-if="host" class="guest-host">
        Hosted by <span class="player-name" :title="host">{{ cite(host) }}</span>
      </span>
    </header>

    <main class="guest-column">
      <div v-if="!game" class="guest-message" role="status">{{ message }}</div>
      <template v-else>
        <!-- Always rendered at a fixed height, so the status doesn't move the board -->
        <div class="game-result-slot" aria-live="polite">
          <span>{{ statusText }}</span>
        </div>
        <TheChessboard
          @board-created="handleBoardCreated"
          @move="handleMove"
          :player-color="myColor"
          :board-config="boardConfig"
          :reactive-config="true"
        />

        <div class="control-row">
          <!-- Left: Resign and draw -->
          <div class="control-row-left">
            <template v-if="!game.result">
              <template v-if="confirming">
                <button
                  :aria-label="confirming === 'resign' ? 'Confirm resign' : 'Confirm draw offer'"
                  class="board-button"
                  type="button"
                  @click="confirm"
                >
                  <Icon :path="mdiCheckCircle" class="icon-success" />
                </button>
                <button aria-label="Cancel" class="board-button" type="button" @click="confirming = null">
                  <Icon :path="mdiClose" class="icon-error" />
                </button>
              </template>
              <template v-else>
                <button
                  aria-label="Resign"
                  title="Resign"
                  class="board-button"
                  type="button"
                  :disabled="busy"
                  @click="confirming = 'resign'"
                >
                  <Icon :path="mdiFlag" />
                </button>
                <button
                  aria-label="Offer a draw"
                  :title="game.draw ? 'Draw offered' : 'Offer a draw'"
                  :class="['board-button', { 'draw-offered-button': drawOfferedByMe }]"
                  type="button"
                  :disabled="busy || !!game.draw"
                  @click="confirming = 'draw'"
                >
                  <Icon :path="mdiHandshake" />
                </button>
              </template>
            </template>
          </div>

          <!-- Center: Move navigation -->
          <div class="control-row-center">
            <button aria-label="First move" class="board-button" type="button" @click="currentMoveIndex > 0 && undoAll()">
              <Icon :path="mdiChevronDoubleLeft" />
            </button>
            <button aria-label="Previous move" class="board-button" type="button" @click="currentMoveIndex > 0 && undoMove()">
              <Icon :path="mdiChevronLeft" />
            </button>
            <button aria-label="Next move" class="board-button" type="button" @click="currentMoveIndex < moveHistory.length && redoMove()">
              <Icon :path="mdiChevronRight" />
            </button>
            <button aria-label="Last move" class="board-button" type="button" @click="currentMoveIndex < moveHistory.length && redoAll()">
              <Icon :path="mdiChevronDoubleRight" />
            </button>
          </div>

          <!-- Right: Sound and flip -->
          <div class="control-row-right">
            <button
              :aria-label="appStore.soundEnabled ? 'Turn sound off' : 'Turn sound on'"
              :title="appStore.soundEnabled ? 'Sound on' : 'Sound off'"
              class="board-button"
              type="button"
              @click="appStore.toggleSound()"
            >
              <Icon :path="appStore.soundEnabled ? mdiVolumeHigh : mdiVolumeOff" />
            </button>
            <button aria-label="Flip board" title="Flip board" class="board-button" type="button" @click="flipBoard">
              <Icon :path="mdiRotate3dVariant" />
            </button>
          </div>
        </div>

        <!-- A draw offer from the host -->
        <div v-if="drawOfferedToMe" class="draw-offer" role="alert">
          <Icon :path="mdiHandshake" class="draw-offer-icon" />
          <span class="draw-offer-text">{{ cite(host) }} offered a draw</span>
          <div class="draw-offer-actions">
            <button class="site-button" type="button" :disabled="busy" @click="answerDraw(true)">Accept</button>
            <button class="site-button" type="button" :disabled="busy" @click="answerDraw(false)">Decline</button>
          </div>
        </div>

        <div v-if="actionError" class="action-error" role="alert">
          <Icon :path="mdiAlertCircle" class="message-icon" />
          <span>{{ actionError }}</span>
        </div>

        <div class="guest-panel">
          <div class="players-row">
            <span class="player">
              <span class="player-label">White</span>
              <span class="player-name" :title="game.white || ''">{{ nameOf('white') }}</span>
            </span>
            <span class="player">
              <span class="player-label">Black</span>
              <span class="player-name" :title="game.black || ''">{{ nameOf('black') }}</span>
            </span>
          </div>

          <div class="move-history-view">
            <div v-if="moveHistory.length === 0" class="no-moves">
              {{ myColor === 'white' ? 'You move first' : 'No moves yet' }}
            </div>
            <div v-else class="move-list">
              <div
                v-for="(move, index) in moveHistory"
                :key="index"
                :class="['move-item', { 'active': index === currentMoveIndex - 1 }]"
                @click="jumpToMove(index + 1)"
              >
                <span class="move-number">{{ index + 1 }}.</span>
                <span class="move-notation">{{ move.from }} -> {{ move.to }}</span>
              </div>
            </div>
          </div>
        </div>

        <p class="guest-note">
          New to Nichess? Read the
          <a class="site-link" href="https://www.nichess.org/rules" target="_blank" rel="noopener">rules</a>.
          Keep this link to come back to the game.
        </p>
      </template>
    </main>
  </div>
</template>

<script setup>
import { computed, h, reactive, ref, watch } from 'vue'
import { TheChessboard } from 'vue3-nichessboard'
import 'vue3-nichessboard/style.css'
import {
  mdiAlertCircle, mdiCheckCircle, mdiChevronDoubleLeft, mdiChevronDoubleRight, mdiChevronLeft,
  mdiChevronRight, mdiClose, mdiFlag, mdiHandshake, mdiRotate3dVariant, mdiVolumeHigh, mdiVolumeOff,
} from '@mdi/js'
import { useAppStore } from '@/stores/app'
import { checkMoves } from '@/lib/referee'
import { isVariantSupported } from '@/lib/variants'
import { cite, reasonText, scoreText, turnColor } from '@/lib/games'
import { useBoardDisplaySettings } from '@/composables/useBoardDisplaySettings'
import { useGameBoard } from '@/composables/useGameBoard'
import { connectGuest, parseLink } from './connection'

// An icon from @mdi/js, which the rest of the app gets from Vuetify
function Icon(props) {
  return h('svg', { class: 'icon', viewBox: '0 0 24 24', 'aria-hidden': 'true' }, [h('path', { d: props.path })])
}
Icon.props = ['path']

const appStore = useAppStore()

const boardConfig = reactive({
  animation: {
    enabled: true,
    duration: 200
  }
})
useBoardDisplaySettings(boardConfig)

const host = ref('')
// The game as the ship has it
const shipGame = ref(null)
const message = ref('Connecting…')
const confirming = ref(null)
const busy = ref(false)
const actionError = ref('')
let connection = null

// The host's frontend records results decided by the rules, which can take
// until the host opens Nichess, so the game is over as soon as the rules
// say it is
const game = computed(() => {
  const g = shipGame.value
  if (!g || g.result || !isVariantSupported(g.variant)) return g
  const outcome = checkMoves(g.variant, g.moves).outcome
  return outcome ? { ...g, result: outcome } : g
})
const myColor = computed(() => game.value?.link?.color ?? null)
// The host's draw offer has their ship in it, ours has null
const drawOfferedToMe = computed(() => game.value && !game.value.result && game.value.draw && game.value.draw.by !== null)
const drawOfferedByMe = computed(() => game.value?.draw?.by === null)

const {
  moveHistory,
  currentMoveIndex,
  handleBoardCreated,
  handleMove,
  flipBoard,
  undoMove,
  redoMove,
  undoAll,
  redoAll,
  jumpToMove,
} = useGameBoard({
  game,
  myColor,
  boardConfig,
  sendMove(g, src, dst) {
    confirming.value = null
    actionError.value = ''
    return connection.act({ move: { src, dst } })
  },
  onMoveError() {
    actionError.value = 'Your move wasn\'t accepted. Reload the page to try again.'
  },
})

const statusText = computed(() => {
  const g = game.value
  if (g.result) return `${scoreText(g.result)}  ·  ${reasonText(g.result)}`
  return turnColor(g) === myColor.value ? 'Your move' : `${cite(host.value)} to move`
})

watch(() => game.value?.result, () => {
  confirming.value = null
})

function nameOf(color) {
  if (color === myColor.value) return 'You'
  return cite(game.value[color])
}

async function runAction(action, failure) {
  confirming.value = null
  actionError.value = ''
  busy.value = true
  try {
    await connection.act(action)
  } catch (error) {
    console.error(error)
    actionError.value = failure
  } finally {
    busy.value = false
  }
}

function confirm() {
  if (confirming.value === 'resign') {
    runAction({ resign: null }, 'Unable to resign.')
  } else {
    runAction({ 'offer-draw': null }, 'Unable to offer a draw.')
  }
}

function answerDraw(accept) {
  if (accept) {
    runAction({ 'accept-draw': null }, 'Unable to accept the draw, the offer may have lapsed.')
  } else {
    runAction({ 'decline-draw': null }, 'Unable to decline the draw.')
  }
}

async function start() {
  const link = parseLink(window.location.hash)
  if (!link) {
    message.value = 'This link is incomplete. Ask the person who sent it for the whole link.'
    return
  }
  try {
    connection = await connectGuest({
      ...link,
      onGame: (g) => {
        if (!isVariantSupported(g.variant)) {
          message.value = 'This game is played with a version of Nichess this page doesn\'t know.'
          return
        }
        shipGame.value = g
      },
      onMissing: () => {
        message.value = 'This game doesn\'t exist. Check that you have the whole link.'
      },
    })
    host.value = connection.host
  } catch (error) {
    console.error('Unable to connect:', error)
    message.value = 'Unable to reach the ship that hosts this game. Try again later.'
  }
}

start()
</script>

<style>
html,
body {
  background: #121212;
  color: var(--site-text);
  font-family: Roboto, sans-serif;
  line-height: 1.5;
  margin: 0;
}

*,
*::before,
*::after {
  box-sizing: border-box;
}
</style>

<style scoped>
.guest-header {
  align-items: center;
  display: flex;
  gap: 16px;
  justify-content: space-between;
  margin: 0 auto;
  max-width: min(100% - 32px, 1120px);
  min-height: 56px;
}

.brand-link {
  color: var(--site-text-muted);
  font-size: 0.92rem;
  font-weight: 700;
  line-height: 1;
  text-decoration: none;
  text-transform: uppercase;
}

.brand-link:hover {
  color: var(--site-text-strong);
}

.guest-host {
  color: var(--site-text-subtle);
  font-size: 0.85rem;
}

.guest-column {
  margin: 0 auto;
  max-width: var(--board-column-width);
  padding-bottom: 32px;
  width: 100%;
}

.guest-message {
  background: var(--board-panel-bg);
  border: 1px solid var(--board-panel-border);
  border-radius: 8px;
  color: var(--site-text);
  margin: 48px 16px 0;
  padding: 20px;
  text-align: center;
}

.game-result-slot {
  align-items: center;
  color: var(--site-text-strong);
  display: flex;
  /* Grows with the board, which is sized from the viewport height */
  font-size: clamp(16px, 2.2vh, 26px);
  font-weight: 700;
  height: 40px;
  justify-content: center;
  white-space: pre;
}

.control-row {
  align-items: center;
  display: flex;
  justify-content: space-between;
  margin-top: 16px;
  width: 100%;
}

.control-row-left,
.control-row-center,
.control-row-right {
  align-items: center;
  display: flex;
  flex: 1;
  gap: 16px;
}

.control-row-center {
  justify-content: center;
}

.control-row-right {
  justify-content: flex-end;
}

/* The board buttons of the app, see .board-action-button in site.css */
.board-button {
  align-items: center;
  background: rgba(255, 255, 255, 0.055);
  border: 1px solid rgba(255, 255, 255, 0.09);
  border-radius: 6px;
  color: var(--site-text-strong);
  cursor: pointer;
  display: inline-flex;
  height: 34px;
  justify-content: center;
  padding: 0;
  transition: background-color 140ms ease, border-color 140ms ease, color 140ms ease;
  width: 48px;
}

.board-button:hover:not(:disabled) {
  background: rgba(255, 255, 255, 0.085);
  border-color: rgba(255, 255, 255, 0.18);
  color: #ffffff;
}

.board-button:disabled {
  cursor: default;
  opacity: 0.4;
}

.board-button.draw-offered-button:disabled {
  background: var(--site-gold-bg);
  border-color: var(--site-gold);
  color: var(--site-gold);
  opacity: 1;
}

.site-button {
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid rgba(255, 255, 255, 0.09);
  border-radius: 6px;
  color: var(--site-text-strong);
  cursor: pointer;
  font: inherit;
  font-size: 0.85rem;
  font-weight: 700;
  min-height: 28px;
  padding: 0 12px;
}

.site-button:hover:not(:disabled) {
  background: rgba(255, 255, 255, 0.06);
  border-color: rgba(255, 255, 255, 0.16);
  color: #ffffff;
}

:deep(.icon) {
  fill: currentColor;
  height: 18px;
  width: 18px;
}

:deep(.icon-success) {
  fill: var(--site-success);
}

:deep(.icon-error) {
  fill: var(--site-error);
}

.draw-offer {
  align-items: center;
  background: var(--site-gold-bg);
  border: 1px solid var(--site-gold);
  border-radius: 6px;
  display: flex;
  flex-wrap: wrap;
  gap: 8px 12px;
  margin-top: 12px;
  padding: 8px 8px 8px 14px;
}

.draw-offer :deep(.draw-offer-icon) {
  fill: var(--site-gold);
  height: 20px;
  width: 20px;
}

.draw-offer-text {
  color: var(--site-text-strong);
  font-size: 14px;
  font-weight: 700;
}

.draw-offer-actions {
  display: flex;
  gap: 8px;
  margin-left: auto;
}

.action-error {
  align-items: center;
  background-color: var(--site-error-bg);
  border: 1px solid var(--site-error-border);
  border-radius: 6px;
  color: var(--site-error);
  display: flex;
  font-size: 13px;
  gap: 12px;
  margin-top: 12px;
  padding: 10px 12px;
}

.action-error :deep(.message-icon) {
  fill: var(--site-error);
  flex-shrink: 0;
}

.guest-panel {
  background: var(--board-panel-bg);
  border: 1px solid var(--board-panel-border);
  border-radius: 8px;
  margin-top: 16px;
  padding: 16px;
}

.players-row {
  align-items: center;
  background: var(--board-subpanel-bg);
  border: 1px solid var(--board-panel-border);
  border-radius: 6px;
  display: flex;
  flex-wrap: wrap;
  gap: 8px 20px;
  margin-bottom: 12px;
  padding: 10px 12px;
}

.player {
  align-items: baseline;
  display: flex;
  gap: 8px;
}

.player-label {
  color: var(--site-text-subtle);
  font-size: 14px;
}

.player-name {
  color: var(--site-gold);
  font-family: var(--site-font-mono);
  font-size: 14px;
  font-weight: bold;
}

.move-history-view {
  max-height: 300px;
  overflow-y: auto;
}

.no-moves {
  color: var(--site-text-subtle);
  padding: 20px;
  text-align: center;
}

.move-list {
  display: grid;
  gap: 4px;
  grid-template-columns: repeat(2, minmax(0, 1fr));
}

.move-item {
  align-items: baseline;
  background: var(--board-row-bg);
  border: 2px solid transparent;
  border-radius: 6px;
  cursor: pointer;
  display: flex;
  gap: 8px;
  padding: 6px 12px;
  transition: background-color 0.2s, border-color 0.2s;
}

.move-item.active,
.move-item.active:hover {
  background-color: var(--site-gold-bg);
  border-color: var(--site-gold);
}

@media (hover: hover) and (pointer: fine) {
  .move-item:hover {
    background: var(--board-row-hover-bg);
    border-color: var(--board-row-hover-border);
  }
}

.move-number {
  color: var(--site-text-subtle);
  font-size: 13px;
  font-variant-numeric: tabular-nums;
  /* fits "333." so every move's notation starts at the same offset */
  min-width: 4ch;
  text-align: right;
}

.move-notation {
  color: var(--site-text-strong);
  font-size: 14px;
  font-weight: 500;
}

.guest-note {
  color: var(--site-text-subtle);
  font-size: 13px;
  margin: 16px 0 0;
  text-align: center;
}

@media (max-width: 600px) {
  .control-row-left,
  .control-row-center,
  .control-row-right {
    gap: 6px;
  }

  /* All eight buttons fit on a phone */
  .board-button {
    width: 38px;
  }

  .control-row-left {
    padding-left: 8px;
  }

  .control-row-right {
    padding-right: 8px;
  }

  .guest-panel {
    border-radius: 0;
    border-left: 0;
    border-right: 0;
  }

  .guest-note {
    padding: 0 16px;
  }
}
</style>
