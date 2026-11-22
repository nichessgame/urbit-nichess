<template>
  <v-container max-width="var(--board-column-width)" class="pa-0 board-column">
    <div ref="chessboardContainer" class="chessboard-container">
      <TheChessboard
        @board-created="handleBoardCreated"
        :board-config="boardConfig"
        :reactive-config="true"
        class="mt-10"
      />
    </div>

    <!-- Control Row -->
    <div class="control-row mt-2 mt-sm-4">
      <!-- Left: Analysis -->
      <div class="control-row-left">
        <template v-if="confirmingAnalysis">
          <v-btn
            @click="confirmOpenAnalysis"
            class="board-action-button"
            variant="flat"
          >
            <v-icon icon="$mdiCheckCircle" color="success" />
          </v-btn>
          <v-btn
            @click="confirmingAnalysis = false"
            class="board-action-button"
            variant="flat"
          >
            <v-icon icon="$mdiClose" color="error" />
          </v-btn>
        </template>
        <v-btn
          v-else
          @click="confirmingAnalysis = true"
          class="board-action-button"
          variant="flat"
        >
          <v-icon icon="$mdiLaptop" />
        </v-btn>
      </div>

      <!-- Center: Control Buttons -->
      <div class="control-row-center">
        <v-btn
          @click="!isPlaying && undoAll()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            icon="$mdiChevronDoubleLeft"
            class="ma-auto"
          />
        </v-btn>

        <v-btn
          @click="!isPlaying && undoMove()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            icon="$mdiChevronLeft"
            class="ma-auto"
          />
        </v-btn>

        <v-btn
          @click="togglePlayPause"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            :icon="isPlaying ? '$mdiPause' : '$mdiPlay'"
            class="ma-auto"
          />
        </v-btn>

        <v-btn
          @click="!isPlaying && redoMove()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            icon="$mdiChevronRight"
            class="ma-auto"
          />
        </v-btn>

        <v-btn
          @click="!isPlaying && redoAll()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            icon="$mdiChevronDoubleRight"
            class="ma-auto"
          />
        </v-btn>
      </div>

      <!-- Right: Board Settings -->
      <div class="control-row-right">
        <BoardSettingsButton @flip-board="flipBoard" />
      </div>
    </div>

    <!-- Tabs Navigation -->
    <v-tabs v-model="activeTab" class="mt-4 tabs-no-scroll">
      <v-tab value="moves">Moves</v-tab>
      <v-tab value="games">Games</v-tab>
      <v-tab value="settings">Settings</v-tab>
    </v-tabs>

    <div class="tab-panels">
      <!-- Tab Content -->
      <!-- Moves Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'moves' }]">
        <div class="move-history-section">
          <div class="history-header" v-if="parsedMoves.length > 0">
            <div class="history-buttons">
              <v-btn
                v-if="viewMode"
                @click="copyMoveHistory"
                class="site-button-secondary"
                variant="flat"
                size="small"
                prepend-icon="$mdiContentCopy"
              >
                Copy
              </v-btn>
              <v-btn
                @click="toggleViewMode"
                class="site-button-secondary"
                variant="flat"
                size="small"
              >
                {{ viewMode ? 'Edit' : 'View' }}
              </v-btn>
            </div>
          </div>

          <!-- Input Mode -->
          <div v-if="!viewMode">
            <v-textarea
              v-model="moveHistoryText"
              placeholder="Enter move history, e.g.:
  1.e2 -> e4
  2.d7 -> d6
  3.g1 -> f3
  4.b7 -> b6"
              rows="8"
              variant="outlined"
              class="mt-2"
            ></v-textarea>
            <v-btn
              @click="loadMoveHistory"
              class="site-button-secondary mt-2"
              variant="flat"
              prepend-icon="$mdiUpload"
            >
              Load Moves
            </v-btn>

            <!-- Load Message Display -->
            <div v-if="loadMessage.text" :class="['load-message', 'mt-3', `message-${loadMessage.type}`]">
              <v-icon v-if="loadMessage.type === 'error'" icon="$mdiAlertCircle" class="message-icon" />
              <v-icon v-else-if="loadMessage.type === 'success'" icon="$mdiCheckCircle" class="message-icon" />
              <v-icon v-else icon="$mdiInformation" class="message-icon" />
              <span>{{ loadMessage.text }}</span>
            </div>
          </div>

          <!-- Viewing Mode -->
          <div v-else class="move-history-view mt-2">
            <!-- Copy Message Display -->
            <div v-if="copyMessage.show" :class="['copy-message', 'mb-3', `message-${copyMessage.type}`]">
              <v-icon v-if="copyMessage.type === 'error'" icon="$mdiAlertCircle" class="message-icon" />
              <v-icon v-else-if="copyMessage.type === 'success'" icon="$mdiCheckCircle" class="message-icon" />
              <span>{{ copyMessage.text }}</span>
            </div>

            <div v-if="parsedMoves.length === 0" class="no-moves">No moves loaded</div>
            <div v-else class="move-list">
              <div
                v-for="(move, index) in parsedMoves"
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
      </div>

      <!-- Games Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'games' }]">
        <GameList
          :games="urbit.gameList"
          :selected-id="loadedGameId"
          info="Your games are saved on your ship."
          @select="loadSavedGame"
        />
      </div>

      <!-- Settings Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'settings' }]">
        <div class="settings-section">
          <div class="config-row">
            <label class="config-label">Time between moves (ms):</label>
            <v-text-field
              v-model.number="moveDelay"
              type="number"
              :min="100"
              :max="5000"
              :step="100"
              variant="outlined"
              density="compact"
              style="max-width: 150px;"
            ></v-text-field>
          </div>
        </div>
      </div>
    </div>
  </v-container>
</template>

<script setup>
import { ref, reactive, watch, onMounted, onBeforeUnmount } from 'vue'
import { useRouter } from 'vue-router'
import { PieceType } from 'nichess'
import { TheChessboard } from 'vue3-nichessboard';
import 'vue3-nichessboard/style.css';
import { useAppStore } from '../stores/app';
import { useUrbitStore } from '../stores/urbit';
import { checkMoves } from '@/lib/referee';
import { toBoardMove } from '@/lib/squares';
import { colorOf, formatMoves } from '@/lib/games';
import MoveSound from '@/assets/Move.ogg';
import CaptureSound from '@/assets/Capture.ogg';
import { useBoardDisplaySettings } from '@/composables/useBoardDisplaySettings';
import { useTitle } from '@/composables/useTitle';
import BoardSettingsButton from '@/components/BoardSettingsButton.vue';
import GameList from '@/components/GameList.vue';

useTitle('Game Viewer')

const appStore = useAppStore();
const urbit = useUrbitStore();
const router = useRouter();

const boardConfig = reactive({
  animation: {
    enabled: true,
    duration: 200
  },
});
useBoardDisplaySettings(boardConfig);

let boardAPI = null;
const chessboardContainer = ref(null);
const moveHistoryText = ref('');
const parsedMoves = ref([]);
const currentMoveIndex = ref(0);
const isPlaying = ref(false);
const moveDelay = ref(1000);
const loadMessage = ref({ text: '', type: 'info' });
const viewMode = ref(false);
const copyMessage = ref({ text: '', type: 'info', show: false });
const activeTab = ref('moves');
const loadedGameId = ref(null)
const confirmingAnalysis = ref(false)
const currentOrientation = ref('white')

// The legal moves of a game from the ship, in board notation
function gameMoves(game) {
  const check = checkMoves(game.variant, game.moves)
  if (!check) return []
  return game.moves.slice(0, check.legalCount).map(toBoardMove)
}

// Follow the loaded game as it's played
watch(
  () => loadedGameId.value && urbit.games[loadedGameId.value],
  (game) => {
    if (game && game.moves && gameMoves(game).length !== parsedMoves.value.length) {
      reloadCurrentGame(game)
    }
  }
)

let playbackInterval = null;
let wheelThrottle = false;

function handleBoardCreated(api) {
  boardAPI = api;
  currentMoveIndex.value = 0;
  parsedMoves.value = [];
  boardAPI.forbidMoves();
}

function handleWheel(event) {
  // Always prevent page scroll first
  event.preventDefault();
  event.stopPropagation();

  if (isPlaying.value || wheelThrottle) return;

  // Throttle wheel events to prevent too rapid scrolling
  wheelThrottle = true;
  setTimeout(() => {
    wheelThrottle = false;
  }, 20);

  // deltaY > 0 means scrolling down (backward in history)
  // deltaY < 0 means scrolling up (forward in history)
  if (event.deltaY > 0) {
    undoMove();
  } else if (event.deltaY < 0) {
    redoMove();
  }
}

function handleKeyDown(event) {
  if (isPlaying.value) return;

  if (event.key === 'ArrowLeft') {
    event.preventDefault();
    undoMove();
  } else if (event.key === 'ArrowRight') {
    event.preventDefault();
    redoMove();
  }
}

onMounted(() => {
  if (chessboardContainer.value) {
    chessboardContainer.value.addEventListener('wheel', handleWheel, { passive: false });
  }

  document.addEventListener('keydown', handleKeyDown);
});

onBeforeUnmount(() => {
  if (chessboardContainer.value) {
    chessboardContainer.value.removeEventListener('wheel', handleWheel);
  }

  document.removeEventListener('keydown', handleKeyDown);
});

function undoMove() {
  if (boardAPI && currentMoveIndex.value > 0) {
    boardAPI.undoLastMove();
    currentMoveIndex.value--;
    boardAPI.forbidMoves();
  }
}

function redoWithSound() {
  const move = parsedMoves.value[currentMoveIndex.value];
  boardAPI.redoLastMove();
  currentMoveIndex.value++;
  boardAPI.forbidMoves();
  if (appStore.soundEnabled) {
    if (move.attack) {
      playCaptureSound();
    } else {
      playMoveSound();
    }
  }
}

function redoMove() {
  if (boardAPI && currentMoveIndex.value < parsedMoves.value.length) {
    redoWithSound();
  }
}

function undoAll() {
  if (!boardAPI) return;

  while (currentMoveIndex.value > 0) {
    boardAPI.undoLastMove();
    currentMoveIndex.value--;
  }

  boardAPI.forbidMoves();
  if (appStore.soundEnabled) {
    playMoveSound();
  }
}

function redoAll() {
  if (!boardAPI || currentMoveIndex.value >= parsedMoves.value.length) return;

  while (currentMoveIndex.value < parsedMoves.value.length - 1) {
    boardAPI.redoLastMove();
    currentMoveIndex.value++;
  }
  redoWithSound();
}

function toggleViewMode() {
  viewMode.value = !viewMode.value;
  copyMessage.value.show = false;
}

async function copyMoveHistory() {
  if (parsedMoves.value.length === 0) return;

  try {
    await navigator.clipboard.writeText(formatMoves(parsedMoves.value));
    copyMessage.value = {
      text: 'Move history copied to clipboard!',
      type: 'success',
      show: true
    };

    setTimeout(() => {
      copyMessage.value.show = false;
    }, 3000);
  } catch (err) {
    copyMessage.value = {
      text: 'Failed to copy to clipboard',
      type: 'error',
      show: true
    };
  }
}

function jumpToMove(targetIndex) {
  if (!boardAPI || isPlaying.value) return;
  if (targetIndex === currentMoveIndex.value) return;

  // Undo or redo to one before the target
  while (currentMoveIndex.value > targetIndex - 1) {
    boardAPI.undoLastMove();
    currentMoveIndex.value--;
  }
  while (currentMoveIndex.value < targetIndex - 1) {
    boardAPI.redoLastMove();
    currentMoveIndex.value++;
  }
  // Final move with correct sound
  redoWithSound();
}

function togglePlayPause() {
  if (isPlaying.value) {
    pausePlayback();
  } else {
    startPlayback();
  }
}

function startPlayback() {
  if (currentMoveIndex.value >= parsedMoves.value.length) {
    undoAll();
  }

  isPlaying.value = true;

  playbackInterval = setInterval(() => {
    if (currentMoveIndex.value < parsedMoves.value.length) {
      redoMove();
    } else {
      pausePlayback();
    }
  }, moveDelay.value);
}

function pausePlayback() {
  isPlaying.value = false;
  if (playbackInterval) {
    clearInterval(playbackInterval);
    playbackInterval = null;
  }
}

function playCaptureSound() {
  new Audio(CaptureSound).play().catch(() => {});
}

function playMoveSound() {
  new Audio(MoveSound).play().catch(() => {});
}

function confirmOpenAnalysis() {
  confirmingAnalysis.value = false
  appStore.setAnalysisData({ history: parsedMoves.value, moveIndex: currentMoveIndex.value, orientation: currentOrientation.value })
  router.push('/analysis')
}

function flipBoard() {
  if (boardAPI) {
    boardAPI.toggleOrientation()
    currentOrientation.value = currentOrientation.value === 'white' ? 'black' : 'white'
  }
}

function parseMoveHistory(historyText) {
  const lines = historyText.split('\n').filter(line => line.trim() !== '');
  const moves = [];

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    const lineNum = i + 1;

    // Check if line starts with a move number
    const moveNumMatch = line.match(/^(\d+)\./);
    if (!moveNumMatch) {
      return { error: `Line ${lineNum}: Missing move number (expected format: "1. e2 -> e4")` };
    }

    // Expected move number should match line position
    const expectedMoveNum = i + 1;
    const actualMoveNum = parseInt(moveNumMatch[1]);
    if (actualMoveNum !== expectedMoveNum) {
      return { error: `Line ${lineNum}: Move number mismatch (expected ${expectedMoveNum}, got ${actualMoveNum})` };
    }

    // Remove move number and trim
    const cleanedLine = line.replace(/^\d+\./, '').trim();

    // Match pattern: "from -> to"
    const match = cleanedLine.match(/^([a-h][1-8])\s*->\s*([a-h][1-8])$/);

    if (!match) {
      return { error: `Line ${lineNum}: Invalid move format (expected "from -> to" with squares a1-h8)` };
    }

    moves.push({
      from: match[1],
      to: match[2],
      lineNum: lineNum
    });
  }

  return { moves };
}

function loadMoveHistory() {
  loadMessage.value = { text: '', type: 'info' };

  if (!boardAPI) {
    loadMessage.value = { text: 'Board not initialized yet', type: 'error' };
    return;
  }

  // Save current state in case we need to restore it
  const previousMoves = parsedMoves.value;
  const previousMoveIndex = currentMoveIndex.value;

  // Parse the move history
  const parseResult = parseMoveHistory(moveHistoryText.value);

  // Check for parsing errors
  if (parseResult.error) {
    loadMessage.value = { text: parseResult.error, type: 'error' };
    return;
  }

  const moves = parseResult.moves;

  if (moves.length === 0) {
    loadMessage.value = { text: 'No valid moves found in the history', type: 'error' };
    return;
  }

  boardAPI.resetBoard();
  let tempMoveIndex = 0;

  // Apply all moves to the board and check legality
  for (let i = 0; i < moves.length; i++) {
    const move = moves[i];

    if (!boardAPI.isMoveLegal(move)) {
      loadMessage.value = {
        text: `Illegal move at line ${move.lineNum}: ${move.from} -> ${move.to}`,
        type: 'error'
      };

      // Restore previous state
      boardAPI.resetBoard();
      if (previousMoves.length > 0) {
        for (let j = 0; j < previousMoveIndex; j++) {
          boardAPI.move(previousMoves[j]);
        }
      }
      boardAPI.forbidMoves();
      return;
    }

    const isAttack = boardAPI.getPiece(move.to).type !== PieceType.NO_PIECE;
    move.attack = isAttack;

    boardAPI.move(move);
    tempMoveIndex++;
  }

  // Successfully loaded all moves - now update the state
  parsedMoves.value = moves;

  // Reset to start position so user can step through
  for (let i = 0; i < moves.length; i++) {
    boardAPI.undoLastMove();
  }
  currentMoveIndex.value = 0;

  loadMessage.value = {
    text: `Loaded ${moves.length} moves.`,
    type: 'success'
  };

  // Switch to view mode after loading
  viewMode.value = true;

  // Detach from any saved game so live updates don't overwrite edited history
  loadedGameId.value = null;
  boardAPI.forbidMoves();
}

async function loadSavedGame(summary) {
  pausePlayback()
  let game
  try {
    game = await urbit.loadGame(summary.id)
  } catch (error) {
    console.error('Unable to load game:', error)
    loadMessage.value = { text: 'Unable to load the game from your ship.', type: 'error' };
    activeTab.value = 'moves'
    viewMode.value = false
    return
  }
  const moves = gameMoves(game)

  currentOrientation.value = colorOf(game, urbit.ship) === 'black' ? 'black' : 'white'
  boardConfig.orientation = currentOrientation.value
  if (moves.length === 0) {
    boardAPI.resetBoard()
    boardAPI.forbidMoves()
    parsedMoves.value = []
    currentMoveIndex.value = 0
    moveHistoryText.value = ''
    viewMode.value = true
    loadedGameId.value = game.id
    return
  }
  moveHistoryText.value = formatMoves(moves)
  loadMoveHistory()
  loadedGameId.value = game.id // set after loadMoveHistory which clears it

  // Play all moves
  while (currentMoveIndex.value < parsedMoves.value.length) {
    boardAPI.redoLastMove()
    currentMoveIndex.value++
  }
  boardAPI.forbidMoves();
  if (appStore.soundEnabled && parsedMoves.value.length > 0) {
    const lastMove = parsedMoves.value[parsedMoves.value.length - 1];
    lastMove.attack ? playCaptureSound() : playMoveSound();
  }
}

function reloadCurrentGame(game) {
  if (!boardAPI) return
  pausePlayback()

  // Reset and replay all moves from scratch to handle any history divergence
  const moves = gameMoves(game)
  boardAPI.resetBoard()
  parsedMoves.value = moves.map(move => {
    const attack = boardAPI.getPiece(move.to).type !== PieceType.NO_PIECE
    boardAPI.move(move, false)
    return { ...move, attack }
  })
  moveHistoryText.value = formatMoves(parsedMoves.value)
  currentMoveIndex.value = parsedMoves.value.length
  boardAPI.forbidMoves()
}

</script>

<style scoped>
.chessboard-container {
  cursor: default;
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

.control-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  width: 100%;
}

.control-row-left {
  display: flex;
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

/* Mobile styles */
@media (max-width: 600px) {
  .control-row {
    gap: 8px;
    margin-top: 8px !important;
  }

  .control-row-left {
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

.config-row {
  display: flex;
  align-items: center;
  gap: 16px;
  margin-bottom: 12px;
}

.config-row:last-child {
  margin-bottom: 0;
}

.config-label {
  color: var(--site-text);
  font-size: 14px;
  min-width: 200px;
}

.move-history-section {
  /* Styling provided by parent .tab-content */
}

.settings-section {
  /* Styling provided by parent .tab-content */
}

.history-header {
  display: flex;
  justify-content: flex-end;
  align-items: center;
  margin-bottom: 8px;
}

.history-buttons {
  display: flex;
  gap: 8px;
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

.load-message {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 12px;
  border-radius: 6px;
  font-size: 14px;
}

.load-message .message-icon {
  flex-shrink: 0;
}

.message-error {
  background-color: var(--site-error-bg);
  border: 1px solid var(--site-error-border);
  color: var(--site-error);
}

.message-success {
  background-color: var(--site-success-bg);
  border: 1px solid var(--site-success-border);
  color: var(--site-success);
}

.message-info {
  background-color: var(--site-link-bg);
  border: 1px solid var(--site-link-border);
  color: var(--site-link);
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

.copy-message .message-icon {
  flex-shrink: 0;
  font-size: 18px;
}

.copy-message.message-error {
  background-color: var(--site-error-bg);
  border: 1px solid var(--site-error-border);
  color: var(--site-error);
}

</style>
