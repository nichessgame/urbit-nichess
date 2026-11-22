<template>
  <v-container max-width="var(--board-column-width)" class="pa-0 board-column">
    <div ref="chessboardContainer" class="chessboard-container">
      <TheChessboard
        @board-created="handleBoardCreated"
        @move="handleMove"
        :board-config="boardConfig"
        :reactive-config="true"
        class="mt-10"
      />
    </div>

    <!-- Control Row -->
    <div class="control-row mt-2 mt-sm-4">
      <!-- Left: Empty -->
      <div class="control-row-left"></div>

      <!-- Center: Control Buttons -->
      <div class="control-row-center">
        <v-btn
          @click="currentMoveIndex > 0 && undoAll()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            icon="$mdiChevronDoubleLeft"
            class="ma-auto"
          />
        </v-btn>

        <v-btn
          @click="currentMoveIndex > 0 && undoMove()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            icon="$mdiChevronLeft"
            class="ma-auto"
          />
        </v-btn>

        <v-btn
          @click="currentMoveIndex < moveHistory.length && redoMove()"
          class="board-action-button"
          variant="flat"
        >
          <v-icon
            icon="$mdiChevronRight"
            class="ma-auto"
          />
        </v-btn>

        <v-btn
          @click="currentMoveIndex < moveHistory.length && redoAll()"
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
    </v-tabs>

    <div class="tab-panels">
      <!-- Moves Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'moves' }]">
        <div class="move-history-section">
          <div class="history-header" v-if="moveHistory.length > 0">
            <div class="history-buttons">
              <v-btn
                @click="copyMoveHistory"
                class="site-button-secondary"
                variant="flat"
                size="small"
                prepend-icon="$mdiContentCopy"
              >
                Copy
              </v-btn>
            </div>
          </div>

          <div class="move-history-view mt-2">
            <!-- Copy Message Display -->
            <div v-if="copyMessage.show" :class="['copy-message', 'mb-3', `message-${copyMessage.type}`]">
              <v-icon v-if="copyMessage.type === 'error'" icon="$mdiAlertCircle" class="message-icon" />
              <v-icon v-else-if="copyMessage.type === 'success'" icon="$mdiCheckCircle" class="message-icon" />
              <span>{{ copyMessage.text }}</span>
            </div>

            <div v-if="moveHistory.length === 0" class="no-moves">No moves yet</div>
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
      </div>

      <!-- Games Tab -->
      <div :class="['tab-content', { 'tab-hidden': activeTab !== 'games' }]">
        <GameList
          :games="urbit.gameList"
          :selected-id="selectedGameId"
          info=""
          @select="loadSavedGame"
        />
      </div>
    </div>
  </v-container>
</template>

<script setup>
import { ref, reactive, onMounted, onBeforeUnmount } from 'vue'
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

useTitle('Analysis')

const appStore = useAppStore();
const urbit = useUrbitStore();

const boardConfig = reactive({
  animation: {
    enabled: true,
    duration: 200
  },
});
useBoardDisplaySettings(boardConfig);

let boardAPI = null;
const chessboardContainer = ref(null);
const moveHistory = ref([]);
const currentMoveIndex = ref(0);
const copyMessage = ref({ text: '', type: 'info', show: false });
const activeTab = ref('moves');
const selectedGameId = ref(null);

let wheelThrottle = false;
let suppressSound = false;

function handleBoardCreated(api) {
  boardAPI = api;
  moveHistory.value = [];
  currentMoveIndex.value = 0;

  // Read data passed via store
  const data = appStore.consumeAnalysisData();

  if (data && data.history && Array.isArray(data.history)) {
    // From the game page or the game viewer: replay move history
    boardConfig.orientation = data.orientation === 'black' ? 'black' : 'white';
    boardAPI.resetBoard();
    suppressSound = true;
    for (const move of data.history) {
      if (!boardAPI.isMoveLegal(move)) break;
      const isAttack = boardAPI.getPiece(move.to).type !== PieceType.NO_PIECE;
      boardAPI.move({ from: move.from, to: move.to }, false);
      moveHistory.value.push({ from: move.from, to: move.to, attack: move.attack !== undefined ? move.attack : isAttack });
    }
    suppressSound = false;
    currentMoveIndex.value = moveHistory.value.length;
    const targetIndex = data.moveIndex !== undefined ? data.moveIndex : moveHistory.value.length;
    while (currentMoveIndex.value > targetIndex) {
      boardAPI.undoLastMove();
      currentMoveIndex.value--;
    }
    if (appStore.soundEnabled && currentMoveIndex.value > 0) {
      const lastMove = moveHistory.value[currentMoveIndex.value - 1];
      lastMove.attack ? playCaptureSound() : playMoveSound();
    }
    selectedGameId.value = data.gameId ?? null;
  }
  // Default: standard starting position (handled by TheChessboard)
}

function handleMove(move) {
  // If browsing history, truncate future moves
  if (currentMoveIndex.value < moveHistory.value.length) {
    moveHistory.value = moveHistory.value.slice(0, currentMoveIndex.value);
  }

  moveHistory.value.push({ from: move.from, to: move.to, attack: move.attack });
  currentMoveIndex.value = moveHistory.value.length;
  selectedGameId.value = null;

  if (!suppressSound && appStore.soundEnabled) {
    if (move.attack) {
      playCaptureSound();
    } else {
      playMoveSound();
    }
  }

}

function handleWheel(event) {
  event.preventDefault();
  event.stopPropagation();

  if (wheelThrottle) return;

  wheelThrottle = true;
  setTimeout(() => {
    wheelThrottle = false;
  }, 20);

  if (event.deltaY > 0) {
    undoMove();
  } else if (event.deltaY < 0) {
    redoMove();
  }
}

function handleKeyDown(event) {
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
  }
}

function redoWithSound() {
  const move = moveHistory.value[currentMoveIndex.value];
  boardAPI.redoLastMove();
  currentMoveIndex.value++;
  if (appStore.soundEnabled) {
    if (move.attack) {
      playCaptureSound();
    } else {
      playMoveSound();
    }
  }
}

function redoMove() {
  if (boardAPI && currentMoveIndex.value < moveHistory.value.length) {
    redoWithSound();
  }
}

function undoAll() {
  if (!boardAPI) return;

  while (currentMoveIndex.value > 0) {
    boardAPI.undoLastMove();
    currentMoveIndex.value--;
  }

  if (appStore.soundEnabled) {
    playMoveSound();
  }

}

function redoAll() {
  if (!boardAPI || currentMoveIndex.value >= moveHistory.value.length) return;

  while (currentMoveIndex.value < moveHistory.value.length - 1) {
    boardAPI.redoLastMove();
    currentMoveIndex.value++;
  }
  redoWithSound();
}

function jumpToMove(targetIndex) {
  if (!boardAPI) return;
  if (targetIndex === currentMoveIndex.value) return;

  while (currentMoveIndex.value > targetIndex - 1) {
    boardAPI.undoLastMove();
    currentMoveIndex.value--;
  }
  while (currentMoveIndex.value < targetIndex - 1) {
    boardAPI.redoLastMove();
    currentMoveIndex.value++;
  }
  redoWithSound();
}

async function copyMoveHistory() {
  if (moveHistory.value.length === 0) return;

  try {
    await navigator.clipboard.writeText(formatMoves(moveHistory.value));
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

async function loadSavedGame(summary) {
  if (!boardAPI) return;

  let game;
  try {
    game = await urbit.loadGame(summary.id);
  } catch (error) {
    console.error('Unable to load game:', error);
    return;
  }
  const check = checkMoves(game.variant, game.moves);
  if (!check) return;
  const moves = game.moves.slice(0, check.legalCount).map(toBoardMove);

  boardConfig.orientation = colorOf(game, urbit.ship) === 'black' ? 'black' : 'white';
  boardAPI.resetBoard();
  moveHistory.value = [];
  currentMoveIndex.value = 0;

  suppressSound = true;
  for (const move of moves) {
    const isAttack = boardAPI.getPiece(move.to).type !== PieceType.NO_PIECE;
    boardAPI.move({ from: move.from, to: move.to }, false);
    moveHistory.value.push({ from: move.from, to: move.to, attack: isAttack });
  }
  suppressSound = false;
  currentMoveIndex.value = moveHistory.value.length;
  selectedGameId.value = game.id;
  if (appStore.soundEnabled && moveHistory.value.length > 0) {
    const lastMove = moveHistory.value[moveHistory.value.length - 1];
    lastMove.attack ? playCaptureSound() : playMoveSound();
  }
}

function playCaptureSound() {
  new Audio(CaptureSound).play().catch(() => {});
}

function playMoveSound() {
  new Audio(MoveSound).play().catch(() => {});
}

function flipBoard() {
  if (boardAPI) boardAPI.toggleOrientation()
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
