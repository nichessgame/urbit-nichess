<template>
  <v-container max-width="var(--board-column-width)" class="pa-0 board-column">
    <!-- Always rendered at a fixed height, so the status doesn't move the board -->
    <div class="game-result-slot" aria-live="polite">
      <span>{{ statusText }}</span>
    </div>
    <TheChessboard
      @board-created="handleBoardCreated"
      @move="handleMove"
      :player-color="myColor || undefined"
      :board-config="boardConfig"
      :reactive-config="true"
      :key="props.gameId || 'no-game'"
    />

    <!-- Control Row -->
    <div class="control-row mt-2 mt-sm-4">
      <!-- Left: Resign and draw, or analysis once the game is over -->
      <div class="control-row-left">
        <template v-if="game && !game.result && myColor">
          <template v-if="confirming === 'resign'">
            <v-btn
              aria-label="Confirm resign"
              class="board-action-button"
              variant="flat"
              @click="confirmResign"
            >
              <v-icon icon="$mdiCheckCircle" color="success" />
            </v-btn>
            <v-btn
              aria-label="Cancel resign"
              class="board-action-button"
              variant="flat"
              @click="confirming = null"
            >
              <v-icon icon="$mdiClose" color="error" />
            </v-btn>
          </template>
          <template v-else-if="confirming === 'draw'">
            <v-btn
              aria-label="Confirm draw offer"
              class="board-action-button"
              variant="flat"
              @click="confirmDrawOffer"
            >
              <v-icon icon="$mdiCheckCircle" color="success" />
            </v-btn>
            <v-btn
              aria-label="Cancel draw offer"
              class="board-action-button"
              variant="flat"
              @click="confirming = null"
            >
              <v-icon icon="$mdiClose" color="error" />
            </v-btn>
          </template>
          <template v-else>
            <v-btn
              aria-label="Resign"
              title="Resign"
              class="board-action-button"
              variant="flat"
              :disabled="busy"
              @click="confirming = 'resign'"
            >
              <v-icon icon="$mdiFlag" />
            </v-btn>
            <v-btn
              aria-label="Offer a draw"
              :title="game.draw ? 'Draw offered' : 'Offer a draw'"
              :class="['board-action-button', { 'draw-offered-button': drawOfferedByMe }]"
              variant="flat"
              :disabled="busy || !!game.draw"
              @click="confirming = 'draw'"
            >
              <v-icon icon="$mdiHandshake" />
            </v-btn>
          </template>
        </template>
        <template v-else-if="game && game.result">
          <template v-if="confirming === 'analysis'">
            <v-btn
              aria-label="Open analysis"
              class="board-action-button"
              variant="flat"
              @click="confirmOpenAnalysis"
            >
              <v-icon icon="$mdiCheckCircle" color="success" />
            </v-btn>
            <v-btn
              aria-label="Cancel"
              class="board-action-button"
              variant="flat"
              @click="confirming = null"
            >
              <v-icon icon="$mdiClose" color="error" />
            </v-btn>
          </template>
          <v-btn
            v-else
            aria-label="Analysis"
            title="Analysis"
            class="board-action-button"
            variant="flat"
            @click="confirming = 'analysis'"
          >
            <v-icon icon="$mdiLaptop" />
          </v-btn>
        </template>
      </div>

      <!-- Center: Control Buttons -->
      <div class="control-row-center">
        <v-btn
          aria-label="First move"
          @click="currentMoveIndex > 0 && undoAll()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon icon="$mdiChevronDoubleLeft" class="ma-auto" />
        </v-btn>
        <v-btn
          aria-label="Previous move"
          @click="currentMoveIndex > 0 && undoMove()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon icon="$mdiChevronLeft" class="ma-auto" />
        </v-btn>
        <v-btn
          aria-label="Next move"
          @click="currentMoveIndex < moveHistory.length && redoMove()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon icon="$mdiChevronRight" class="ma-auto" />
        </v-btn>
        <v-btn
          aria-label="Last move"
          @click="currentMoveIndex < moveHistory.length && redoAll()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon icon="$mdiChevronDoubleRight" class="ma-auto" />
        </v-btn>
      </div>

      <!-- Right: New Game and Board Settings -->
      <div class="control-row-right">
        <v-btn
          aria-label="New game"
          title="New game"
          @click="newGame"
          :class="['board-action-button', { 'game-over-button': game?.result }]"
          variant="flat"
        >
          <v-icon icon="$mdiSwordCross" />
        </v-btn>

        <BoardSettingsButton @flip-board="flipBoard" />
      </div>
    </div>

    <!-- A draw offer from the opponent -->
    <div v-if="drawOfferedToMe" class="draw-offer mt-3" role="alert">
      <v-icon icon="$mdiHandshake" class="draw-offer-icon" />
      <span class="draw-offer-text">{{ cite(opponent) }} offered a draw</span>
      <div class="draw-offer-actions">
        <v-btn class="site-button-secondary" variant="flat" size="small" :disabled="busy" @click="answerDraw(true)">
          Accept
        </v-btn>
        <v-btn class="site-button-secondary" variant="flat" size="small" :disabled="busy" @click="answerDraw(false)">
          Decline
        </v-btn>
      </div>
    </div>

    <div v-if="actionError" class="action-error mt-3" role="alert">
      <v-icon icon="$mdiAlertCircle" class="message-icon" />
      <span>{{ actionError }}</span>
    </div>

    <!-- Tabs Navigation -->
    <v-tabs v-model="activeTab" class="mt-4 tabs-no-scroll">
      <v-tab value="moves">Moves</v-tab>
      <v-tab value="games">Games</v-tab>
      <v-tab value="challenges">
        Challenges
        <span v-if="incomingCount > 0" class="tab-count">{{ incomingCount }}</span>
      </v-tab>
    </v-tabs>

    <div class="tab-panels">
      <!-- Moves Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'moves' }]">
        <div v-if="game" class="players-row mb-3">
          <span class="player">
            <span class="player-label">White</span>
            <span class="player-name" :title="game.white">{{ cite(game.white) }}</span>
          </span>
          <span class="player">
            <span class="player-label">Black</span>
            <span class="player-name" :title="game.black">{{ cite(game.black) }}</span>
          </span>
          <v-btn
            v-if="moveHistory.length > 0"
            @click="copyMoveHistory"
            class="site-button-secondary copy-button"
            variant="flat"
            size="small"
            prepend-icon="$mdiContentCopy"
          >
            Copy
          </v-btn>
        </div>

        <div class="move-history-view">
          <!-- Copy Message Display -->
          <div v-if="copyMessage.show" :class="['copy-message', 'mb-3', `message-${copyMessage.type}`]">
            <v-icon v-if="copyMessage.type === 'error'" icon="$mdiAlertCircle" class="message-icon" />
            <v-icon v-else-if="copyMessage.type === 'success'" icon="$mdiCheckCircle" class="message-icon" />
            <span>{{ copyMessage.text }}</span>
          </div>

          <div v-if="!props.gameId" class="no-moves">
            No game selected.
          </div>
          <div v-else-if="moveHistory.length === 0" class="no-moves">No moves yet</div>
          <div v-else class="move-list">
            <div
              v-for="(move, index) in moveHistory"
              :key="index"
              :class="['move-item', { 'active': index === currentMoveIndex - 1, 'clickable': true }]"
              @click="jumpToMove(index + 1)"
            >
              <span class="move-number">{{ index + 1 }}.</span>
              <span class="move-notation">{{ move.from }} -> {{ move.to }}</span>
            </div>
          </div>
        </div>
      </div>

      <!-- Games Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'games' }]">
        <div class="games-heading">Active</div>
        <GameList
          :games="urbit.activeGames"
          :selected-id="props.gameId"
          empty-text="No active games"
          @select="openGame"
        />
        <div class="games-heading mt-4">Finished</div>
        <GameList
          :games="finishedGames"
          :selected-id="props.gameId"
          info=""
          empty-text="No finished games"
          @select="openGame"
        />
      </div>

      <!-- Challenges Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'challenges' }]">
        <ChallengeForm ref="challengeForm" class="mb-4" />
        <ChallengeList />
      </div>
    </div>
  </v-container>
</template>

<script setup>
import { computed, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { TheChessboard } from 'vue3-nichessboard'
import 'vue3-nichessboard/style.css'
import { PieceType } from 'nichess'
import { useAppStore } from '@/stores/app'
import { useUrbitStore } from '@/stores/urbit'
import { checkMoves } from '@/lib/referee'
import { isVariantSupported } from '@/lib/variants'
import { squareToIndex, toBoardMove } from '@/lib/squares'
import { cite, colorOf, formatMoves, isMyTurn, opponentOf, reasonText, scoreText } from '@/lib/games'
import MoveSound from '@/assets/Move.ogg'
import CaptureSound from '@/assets/Capture.ogg'
import { useBoardDisplaySettings } from '@/composables/useBoardDisplaySettings'
import { useTitle } from '@/composables/useTitle'
import BoardSettingsButton from '@/components/BoardSettingsButton.vue'
import ChallengeForm from '@/components/ChallengeForm.vue'
import ChallengeList from '@/components/ChallengeList.vue'
import GameList from '@/components/GameList.vue'

useTitle('Games')

const props = defineProps({
  gameId: {
    type: String,
    default: ''
  }
})

const boardConfig = reactive({
  animation: {
    enabled: true,
    duration: 200
  }
})
useBoardDisplaySettings(boardConfig)

const appStore = useAppStore()
const urbit = useUrbitStore()
const router = useRouter()
const challengeForm = ref(null)

const game = computed(() => urbit.games[props.gameId] ?? null)
const loadState = ref('loading') // 'loading', 'loaded' or 'missing'
const supported = computed(() => game.value && isVariantSupported(game.value.variant) && game.value.moves)
const myColor = computed(() => game.value ? colorOf(game.value, urbit.ship) : null)
const opponent = computed(() => game.value ? opponentOf(game.value, urbit.ship) : '')
const drawOfferedToMe = computed(() => game.value && !game.value.result && game.value.draw && game.value.draw.by !== urbit.ship)
const drawOfferedByMe = computed(() => game.value && game.value.draw?.by === urbit.ship)
const incomingCount = computed(() => urbit.incoming.filter(c => !c.accepting).length)
const finishedGames = computed(() => urbit.gameList.filter(g => g.result))

// The moves the rules allow, in board notation. A game that ends with an
// illegal move is shown up to the move before it.
const legalMoves = computed(() => {
  if (!supported.value) return []
  const check = checkMoves(game.value.variant, game.value.moves)
  return game.value.moves.slice(0, check.legalCount).map(toBoardMove)
})

const moveHistory = ref([])
const currentMoveIndex = ref(0)
const confirming = ref(null)
const busy = ref(false)
const actionError = ref('')
const copyMessage = ref({ text: '', type: 'info', show: false })
const activeTab = ref(props.gameId ? 'moves' : 'challenges')

let boardAPI = null
// Our move is on the board but the ship's copy of the game doesn't have it
// yet. The poke's ack and the update with the move can arrive in either
// order, so this is only cleared once the update arrives (or the poke fails).
let pendingMove = false

const statusText = computed(() => {
  if (!props.gameId) return ''
  if (urbit.status === 'error') return 'Unable to load the game'
  if (loadState.value === 'missing') return 'Game not found'
  if (game.value && !isVariantSupported(game.value.variant)) return 'Update Nichess to see this game'
  if (!supported.value) return ''
  if (game.value.result) return `${scoreText(game.value.result)}  ·  ${reasonText(game.value.result)}`
  if (!myColor.value) return ''
  return isMyTurn(game.value, urbit.ship) ? 'Your move' : `${cite(opponent.value)} to move`
})


watch(
  () => [urbit.status, props.gameId],
  async ([status, gameId]) => {
    confirming.value = null
    actionError.value = ''
    if (status !== 'connected') return
    if (!gameId) {
      // Show the latest active game, if there is one
      const latest = urbit.activeGames[0]
      if (latest) {
        if (incomingCount.value === 0) activeTab.value = 'moves'
        router.replace({ name: 'games', params: { gameId: latest.id } })
      }
      return
    }
    try {
      loadState.value = 'loading'
      await urbit.loadGame(gameId)
      loadState.value = 'loaded'
    } catch (error) {
      console.error('Unable to load game:', error)
      loadState.value = 'missing'
    }
  },
  { immediate: true }
)

// New moves from the ship
watch(legalMoves, () => syncBoard(true))
// A game that just started, e.g. from an accepted challenge
watch(game, (next, previous) => {
  if (next && next.id !== previous?.id && !next.result && next.moveCount === 0) activeTab.value = 'moves'
})
watch(myColor, (color) => {
  boardConfig.orientation = color === 'black' ? 'black' : 'white'
})
watch(() => game.value?.result, () => {
  confirming.value = null
  updateMovable()
})

function attackOf(move) {
  return boardAPI.getPiece(move.to).type !== PieceType.NO_PIECE
}

function sameMove(a, b) {
  return a.from === b.from && a.to === b.to
}

// Bring the board up to date with the moves the ship has
function syncBoard(withSound) {
  if (!boardAPI) return
  const target = legalMoves.value
  const known = moveHistory.value
  const isPrefix = known.length <= target.length && known.every((move, i) => sameMove(move, target[i]))

  if (!isPrefix) {
    // Our pending move isn't in the ship's copy yet, wait for it
    if (pendingMove && known.length === target.length + 1 &&
        target.every((move, i) => sameMove(move, known[i]))) {
      return
    }
    replayAll(target)
    return
  }
  // The ship has all our moves
  pendingMove = false
  if (known.length === target.length) {
    updateMovable()
    return
  }

  // Back to the latest position before adding moves
  while (currentMoveIndex.value < known.length) {
    boardAPI.redoLastMove()
    currentMoveIndex.value++
  }
  let last = null
  for (const move of target.slice(known.length)) {
    last = { ...move, attack: attackOf(move) }
    boardAPI.move(move, false)
    moveHistory.value.push(last)
  }
  currentMoveIndex.value = moveHistory.value.length
  if (withSound && last) playSound(last)
  updateMovable()
}

function replayAll(moves) {
  boardAPI.resetBoard()
  moveHistory.value = []
  for (const move of moves) {
    const attack = attackOf(move)
    boardAPI.move(move, false)
    moveHistory.value.push({ ...move, attack })
  }
  currentMoveIndex.value = moveHistory.value.length
  updateMovable()
}

// Only our pieces can be moved, on our turn, at the latest position
function updateMovable() {
  if (!boardAPI) return
  const canMove = game.value && !game.value.result && !pendingMove &&
    currentMoveIndex.value === moveHistory.value.length &&
    isMyTurn(game.value, urbit.ship) && moveHistory.value.length === game.value.moves.length
  if (canMove) {
    boardAPI.allowMoves()
  } else {
    boardAPI.forbidMoves()
  }
}

function handleBoardCreated(api) {
  boardAPI = api
  moveHistory.value = []
  currentMoveIndex.value = 0
  pendingMove = false
  boardConfig.orientation = myColor.value === 'black' ? 'black' : 'white'
  replayAll(legalMoves.value)
}

// We made a move on the board
async function handleMove(move) {
  const g = game.value
  const src = squareToIndex(move.from)
  const dst = squareToIndex(move.to)
  const atLatest = currentMoveIndex.value === moveHistory.value.length
  // Check it with the rules before sending it, like the opponent will
  const check = g && checkMoves(g.variant, [...g.moves, [src, dst]])
  if (!atLatest || !isMyTurn(g, urbit.ship) || !check || check.legalCount !== g.moves.length + 1) {
    replayAll(legalMoves.value)
    return
  }

  moveHistory.value.push({ from: move.from, to: move.to, attack: move.attack })
  currentMoveIndex.value = moveHistory.value.length
  playSound(move)
  confirming.value = null
  actionError.value = ''

  pendingMove = true
  updateMovable()
  try {
    await urbit.move(g.id, src, dst)
  } catch (error) {
    console.error('Move failed:', error)
    actionError.value = 'Your move wasn\'t accepted by your ship.'
    // Take the move back off the board
    pendingMove = false
    syncBoard(false)
  }
}

async function runAction(action, failure) {
  confirming.value = null
  actionError.value = ''
  busy.value = true
  try {
    await action(props.gameId)
  } catch (error) {
    console.error(error)
    actionError.value = failure
  } finally {
    busy.value = false
  }
}

function confirmResign() {
  runAction(urbit.resign, 'Unable to resign.')
}

function confirmDrawOffer() {
  runAction(urbit.offerDraw, 'Unable to offer a draw.')
}

function answerDraw(accept) {
  if (accept) {
    runAction(urbit.acceptDraw, 'Unable to accept the draw, the offer may have lapsed.')
  } else {
    runAction(urbit.declineDraw, 'Unable to decline the draw.')
  }
}

function confirmOpenAnalysis() {
  confirming.value = null
  appStore.setAnalysisData({
    history: moveHistory.value,
    moveIndex: currentMoveIndex.value,
    orientation: myColor.value || 'white',
    gameId: props.gameId,
  })
  router.push('/analysis')
}

function openGame(g) {
  if (g.id === props.gameId) return
  router.push({ name: 'games', params: { gameId: g.id } })
}

// Challenge someone, the opponent of this game by default
function newGame() {
  activeTab.value = 'challenges'
  challengeForm.value?.start(opponent.value)
}

function playSound(move) {
  if (!appStore.soundEnabled) return
  new Audio(move.attack ? CaptureSound : MoveSound).play().catch(() => {})
}

function flipBoard() {
  if (boardAPI) boardAPI.toggleOrientation()
}

function undoMove() {
  if (boardAPI && currentMoveIndex.value > 0) {
    boardAPI.undoLastMove()
    currentMoveIndex.value--
    updateMovable()
  }
}

function redoWithSound() {
  const move = moveHistory.value[currentMoveIndex.value]
  boardAPI.redoLastMove()
  currentMoveIndex.value++
  playSound(move)
}

function redoMove() {
  if (boardAPI && currentMoveIndex.value < moveHistory.value.length) {
    redoWithSound()
    updateMovable()
  }
}

function undoAll() {
  if (!boardAPI) return

  while (currentMoveIndex.value > 0) {
    boardAPI.undoLastMove()
    currentMoveIndex.value--
  }

  if (appStore.soundEnabled) {
    new Audio(MoveSound).play().catch(() => {})
  }
  updateMovable()
}

function redoAll() {
  if (!boardAPI || currentMoveIndex.value >= moveHistory.value.length) return

  while (currentMoveIndex.value < moveHistory.value.length - 1) {
    boardAPI.redoLastMove()
    currentMoveIndex.value++
  }
  redoWithSound()
  updateMovable()
}

function jumpToMove(targetIndex) {
  if (!boardAPI) return
  if (targetIndex === currentMoveIndex.value) return

  // Undo or redo to one before the target
  while (currentMoveIndex.value > targetIndex - 1) {
    boardAPI.undoLastMove()
    currentMoveIndex.value--
  }
  while (currentMoveIndex.value < targetIndex - 1) {
    boardAPI.redoLastMove()
    currentMoveIndex.value++
  }
  // Final move with correct sound
  redoWithSound()
  updateMovable()
}

async function copyMoveHistory() {
  if (moveHistory.value.length === 0) return

  try {
    await navigator.clipboard.writeText(formatMoves(moveHistory.value))
    copyMessage.value = {
      text: 'Move history copied to clipboard!',
      type: 'success',
      show: true
    }

    setTimeout(() => {
      copyMessage.value.show = false
    }, 3000)
  } catch (err) {
    copyMessage.value = {
      text: 'Failed to copy to clipboard',
      type: 'error',
      show: true
    }
  }
}
</script>

<style scoped>
.control-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  width: 100%;
}

.control-row-left {
  display: flex;
  gap: 16px;
  align-items: center;
  flex: 1;
}

.control-row-center {
  display: flex;
  gap: 16px;
  align-items: center;
  justify-content: center;
  flex: 1;
}

.control-row-right {
  display: flex;
  gap: 16px;
  align-items: center;
  justify-content: flex-end;
  flex: 1;
}

.game-over-button.v-btn,
.draw-offered-button.v-btn.v-btn--disabled {
  background: var(--site-gold-bg);
  border-color: var(--site-gold);
  color: var(--site-gold);
  opacity: 1;
}

.game-over-button.v-btn:hover {
  background: rgba(242, 201, 76, 0.2);
  border-color: var(--site-gold-hover);
  color: var(--site-gold-hover);
}

/* Takes the place of the board's top margin (mt-10) */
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

.draw-offer {
  align-items: center;
  background: var(--site-gold-bg);
  border: 1px solid var(--site-gold);
  border-radius: 6px;
  display: flex;
  flex-wrap: wrap;
  gap: 8px 12px;
  padding: 8px 8px 8px 14px;
}

.draw-offer-icon.v-icon {
  color: var(--site-gold);
  font-size: 20px;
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
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 10px 12px;
  border-radius: 6px;
  font-size: 13px;
  background-color: var(--site-error-bg);
  border: 1px solid var(--site-error-border);
  color: var(--site-error);
}

/* Mobile styles */
@media (max-width: 600px) {
  .control-row {
    gap: 8px;
  }

  .control-row-left {
    gap: 8px;
    padding-left: 8px;
  }

  .control-row-center {
    gap: 8px;
  }

  .control-row-right {
    gap: 8px;
    padding-right: 8px;
  }
}

.tabs-no-scroll {
  scroll-margin: 0;
}

.tabs-no-scroll :deep(.v-tab) {
  scroll-margin: 0;
}

.tabs-no-scroll :deep(.v-btn) {
  scroll-margin: 0;
}

.games-heading {
  color: var(--site-text-subtle);
  font-size: 0.75rem;
  font-weight: 700;
  letter-spacing: 0.06em;
  margin-bottom: 8px;
  text-transform: uppercase;
}

.tab-count {
  background: var(--site-gold);
  border-radius: 999px;
  color: #101318;
  font-size: 0.72rem;
  font-weight: 700;
  line-height: 18px;
  margin-left: 6px;
  min-width: 18px;
  padding: 0 5px;
  text-align: center;
}

.tab-content {
  background: var(--board-panel-bg);
  padding: 16px;
  border-radius: 0 0 8px 8px;
  border: 1px solid var(--board-panel-border);
  border-top: none;
}

/*
 * All tab panels share one grid cell and inactive ones are only made invisible,
 * so the panel is always as tall as the tallest tab. Switching tabs then never
 * changes the page height, which would otherwise make the page jump when it is
 * scrolled to the bottom.
 */
.tab-panels {
  display: grid;
}

.tab-panels > .tab-content {
  grid-area: 1 / 1;
}

.tab-panels > .tab-hidden {
  visibility: hidden;
}

/*
 * visibility is inherited and animatable, so a descendant with a transition
 * on it (e.g. transition: all) would stay visible for the transition's
 * duration and briefly overlap the newly shown tab.
 */
.tab-panels > .tab-hidden * {
  transition: none !important;
}

.players-row {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 8px 20px;
  padding: 10px 12px;
  background: var(--board-subpanel-bg);
  border: 1px solid var(--board-panel-border);
  border-radius: 6px;
}

.player {
  display: flex;
  align-items: baseline;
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

.copy-button {
  margin-left: auto;
}

.move-history-view {
  max-height: 300px;
  overflow-y: auto;
}

.no-moves {
  color: var(--site-text-subtle);
  text-align: center;
  padding: 20px;
}

.move-list {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 4px;
}

.move-item {
  padding: 6px 12px;
  background: var(--board-row-bg);
  border: 2px solid transparent;
  border-radius: 6px;
  display: flex;
  align-items: baseline;
  gap: 8px;
  transition: background-color 0.2s, border-color 0.2s;
}

.move-item.clickable {
  cursor: pointer;
}

.move-item.active,
.move-item.clickable.active:hover {
  background-color: var(--site-gold-bg);
  border-color: var(--site-gold);
}

@media (hover: hover) and (pointer: fine) {
  .move-item.clickable:hover {
    background: var(--board-row-hover-bg);
    border-color: var(--board-row-hover-border);
  }

  .move-item.clickable.active:hover {
    background-color: var(--site-gold-bg);
    border-color: var(--site-gold);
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
  font-weight: 500;
  font-size: 14px;
}

.copy-message {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 10px 12px;
  border-radius: 6px;
  font-size: 13px;
  background-color: var(--site-success-bg);
  border: 1px solid var(--site-success-border);
  color: var(--site-success);
}

.copy-message .message-icon,
.action-error .message-icon {
  flex-shrink: 0;
  font-size: 18px;
}

.copy-message.message-error {
  background-color: var(--site-error-bg);
  border: 1px solid var(--site-error-border);
  color: var(--site-error);
}
</style>
