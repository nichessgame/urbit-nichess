<template>
  <div>
    <div v-if="info" class="games-info-message">{{ info }}</div>
    <div v-if="games.length === 0" class="no-games">{{ emptyText }}</div>
    <div v-else class="saved-games-list">
      <div
        v-for="(game, index) in games"
        :key="game.id"
        :class="['saved-game-item', { 'current-game': game.id === selectedId }]"
        role="button"
        tabindex="0"
        @click="emit('select', game)"
        @keydown.enter="emit('select', game)"
      >
        <div class="saved-game-info">
          <span class="saved-game-number">{{ index + 1 }}.</span>
          <span v-if="!colorOf(game, urbit.ship)" class="saved-game-color">
            {{ playerName(game.white) }} vs {{ playerName(game.black) }}
          </span>
          <span v-else class="saved-game-color" :title="opponentOf(game, urbit.ship) ? null : 'Whoever has the game link'">
            {{ colorOf(game, urbit.ship) === 'black' ? 'B' : 'W' }} {{ playerName(opponentOf(game, urbit.ship)) }}
          </span>
          <span v-if="SHOW_VARIANTS" class="saved-game-moves">{{ variantLabel(game) }}</span>
          <span class="saved-game-moves">{{ moveCount(game) }} moves</span>
          <span v-if="game.result" class="saved-game-over">{{ scoreText(game.result) || reasonText(game.result) }}</span>
          <span v-else-if="isMyTurn(game, urbit.ship)" class="saved-game-turn">your move</span>
        </div>
        <div class="saved-game-actions">
          <span class="saved-game-date">{{ formatDate(game.updated) }}</span>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { useUrbitStore } from '@/stores/urbit'
import { colorOf, formatDate, isMyTurn, moveCount, opponentOf, playerName, reasonText, scoreText } from '@/lib/games'
import { SHOW_VARIANTS, getVariant } from '@/lib/variants'

defineProps({
  games: { type: Array, required: true },
  selectedId: { type: String, default: null },
  info: { type: String, default: '' },
  emptyText: { type: String, default: 'No games yet' },
})

const emit = defineEmits(['select'])
const urbit = useUrbitStore()

function variantLabel(game) {
  return getVariant(game.variant)?.label ?? game.variant
}
</script>

<style scoped>
.games-info-message {
  color: var(--site-text-muted);
  font-size: 13px;
  margin-bottom: 12px;
  padding: 8px 12px;
  background: var(--board-subpanel-bg);
  border-radius: 4px;
  border: 1px solid var(--board-panel-border);
}

.no-games {
  color: var(--site-text-subtle);
  text-align: center;
  padding: 20px;
}

.saved-games-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
  max-height: 300px;
  overflow-y: auto;
  padding-right: 4px;
}

.saved-game-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  padding: 10px 14px;
  background: var(--board-row-bg);
  border-radius: 6px;
  border: 2px solid transparent;
  cursor: pointer;
  transition: background-color 0.2s, border-color 0.2s;
}

.saved-game-item:hover {
  background: var(--board-row-hover-bg);
  border-color: var(--board-row-hover-border);
}

.saved-game-item:focus-visible {
  outline: 2px solid rgba(226, 232, 240, 0.6);
  outline-offset: 2px;
}

.saved-game-item.current-game {
  background-color: var(--site-gold-bg);
  border-color: var(--site-gold);
}

.saved-game-info {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 12px;
  min-width: 0;
}

.saved-game-number {
  color: var(--site-text-subtle);
  font-size: 14px;
  font-weight: 700;
  min-width: 30px;
}

.saved-game-color {
  color: var(--site-text-strong);
  font-weight: bold;
  font-size: 14px;
  font-family: var(--site-font-mono);
  /* Comet names are long */
  overflow-wrap: anywhere;
}

.saved-game-moves {
  color: var(--site-text-muted);
  font-size: 13px;
}

.saved-game-over,
.saved-game-turn {
  color: var(--site-gold);
  font-size: 13px;
  font-weight: 700;
}

.saved-game-actions {
  display: flex;
  align-items: center;
  gap: 8px;
}

.saved-game-date {
  color: var(--site-text-subtle);
  font-size: 12px;
  white-space: nowrap;
}
</style>
