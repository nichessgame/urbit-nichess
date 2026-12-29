<template>
  <main class="tutorial page-shell">
    <div
      aria-describedby="lesson"
      aria-label="Nichess board"
      class="board"
      :class="{ 'close-up': step.closeUp, flipped: boardConfig.orientation === 'black' }"
      role="img"
    >
      <TheChessboard
        :board-config="boardConfig"
        :reactive-config="true"
        @board-created="onBoardCreated"
      />
    </div>

    <section class="guide">
      <div id="lesson" aria-atomic="true" aria-live="polite">
        <h1 class="page-title">{{ step.chapter }}</h1>

        <p>
          <template v-for="(part, i) in lessonText" :key="i">
            <span v-if="part.color" :style="{ color: part.color }">{{ part.text }}</span>
            <template v-else>{{ part.text }}</template>
          </template>
        </p>
      </div>

      <div class="controls">
        <v-btn
          class="site-button-secondary"
          :disabled="index === 0"
          variant="flat"
          @click="index--"
        >
          Back
        </v-btn>

        <v-btn
          class="site-button-secondary"
          variant="flat"
          @click="index = lastStep ? 0 : index + 1"
        >
          {{ lastStep ? 'Restart' : 'Next' }}
        </v-btn>

        <BoardSettingsButton v-if="!step.closeUp || step.settings" @flip-board="flipBoard" />
      </div>
    </section>
  </main>
</template>

<script setup>
  import { Api, Player } from 'nichess'
  import { pointLabelColors, pointLabelFontSize, TheChessboard } from 'vue3-nichessboard'
  import captureSound from '@/assets/Capture.ogg'
  import moveSound from '@/assets/Move.ogg'
  import BoardSettingsButton from '@/components/BoardSettingsButton.vue'
  import { useBoardDisplaySettings } from '@/composables/useBoardDisplaySettings'
  import { useTitle } from '@/composables/useTitle'
  import { useAppStore } from '@/stores/app'
  import 'vue3-nichessboard/style.css'

  useTitle('Tutorial')

  // Nichess lists squares from a1 to h8. All four examples start with White.
  const squares = Array.from({ length: 64 }, (_, i) => 'abcdefgh'[i % 8] + (Math.floor(i / 8) + 1))

  function attack (pieces, from, to, duration) {
    const start = { fen: `0|${squares.map(key => pieces[key] ?? 'empty').join(',')},` }
    const game = new Api()
    game.boardFromString(start.fen)
    const enemies = game.allPiecesByPlayer(Player.PLAYER_2).map(piece => ({ ...piece }))
    game.makeAction(squares.indexOf(from), squares.indexOf(to))

    // Use the engine's result for the last frame. For the landing, keep the
    // captured piece off the board but restore every other enemy's original HP.
    const result = { fen: game.boardToString(), losses: {} }
    const landed = result.fen.slice(2).split(',')
    const captured = {}
    for (const { squareIndex, healthPoints } of enemies) {
      const key = squares[squareIndex]
      if (landed[squareIndex].startsWith('0-')) {
        captured[key] = healthPoints
      } else {
        const lost = healthPoints - game.pieceBySquare(squareIndex).healthPoints
        if (lost > 0) result.losses[key] = lost
        landed[squareIndex] = pieces[key]
      }
    }
    const move = { fen: `1|${landed.join(',')}`, duration, losses: captured }
    return { start, move, result }
  }

  const capture = attack({ b2: '0-assassin-10', e5: '1-warrior-30' }, 'b2', 'e5', 600)
  const damage = attack({ b2: '0-assassin-10', e5: '1-warrior-60' }, 'b2', 'e5', 600)
  const queen = attack({
    d4: '0-mage-10', e5: '0-assassin-10',
    f7: '1-pawn-30', g7: '1-pawn-30', h7: '1-pawn-30', g8: '1-king-10',
  }, 'd4', 'g7', 300)
  const pirates = attack({
    c2: '0-warrior-60', c3: '0-warrior-60',
    c6: '1-pawn-30', b7: '1-pawn-30', c7: '1-mage-10', d7: '1-pawn-30',
  }, 'c2', 'c6', 300)

  const standard = 'Standard attack'
  const special = 'Special abilities'
  const steps = [
    {
      chapter: standard, frame: capture.start, closeUp: true, previewPoints: false,
      text: 'In Nichess, each piece has health points and ability points.',
    },
    {
      chapter: standard, frame: capture.start, closeUp: true, previewPoints: true,
      text: 'This maenad has 10 health points and 30 ability points.',
    },
    {
      chapter: standard, frame: capture.start, closeUp: true, settings: true,
      text: 'Ability points are hidden by default. You can enable them in the settings menu.',
    },
    {
      chapter: standard, frame: capture.start,
      text: 'The maenad has 30 ability points. The pirate has 30 health points.',
    },
    {
      chapter: standard, frame: capture.move,
      text: 'When a piece has enough ability points to destroy the enemy piece, it moves to its position.',
    },
    {
      chapter: standard, frame: damage.start,
      text: 'This time, the pirate has 60 health points.',
    },
    {
      chapter: standard, frame: damage.move,
      text: 'The maenad doesn’t have enough ability points to destroy the pirate. It moves toward the pirate and stops one square away.',
    },
    {
      chapter: standard, frame: damage.result,
      text: 'The pirate then loses health points equal to the maenad’s ability points.',
    },
    {
      chapter: special, frame: queen.start,
      text: 'When a queen is placed one square diagonally from an allied maenad, it can throw that maenad.',
    },
    {
      chapter: special, frame: queen.move,
      text: 'The thrown maenad destroys the first enemy piece in its path.',
    },
    {
      chapter: special, frame: queen.result,
      text: 'Neighboring enemy pieces take 20 damage. The king has only 10 health points, so it’s destroyed.',
    },
    {
      chapter: special, frame: pirates.start,
      text: 'Similarly, when a pirate is placed one square horizontally or vertically from an allied pirate, it can throw that pirate.',
    },
    {
      chapter: special, frame: pirates.move,
      text: 'The thrown pirate destroys the first enemy piece in its path.',
    },
    {
      chapter: special, frame: pirates.result,
      text: 'Neighboring enemy pieces take 20 damage. The queen has only 10 health points, so it’s destroyed.',
    },
  ]

  const index = ref(0)
  const step = computed(() => steps[index.value])
  const lastStep = computed(() => index.value === steps.length - 1)
  const previewPoints = computed(() => step.value.previewPoints)
  const appStore = useAppStore()
  const settings = reactive({})
  useBoardDisplaySettings(settings)

  const lessonText = computed(() => {
    const colors = pointLabelColors(appStore.selectedPointsTextTheme)
    const { text } = step.value
    const parts = []
    let start = 0
    for (const match of text.matchAll(/\b(?:\d+ )?(health|ability) points\b/gi)) {
      parts.push(
        { text: text.slice(start, match.index) },
        { text: match[0], color: colors[match[1].toLowerCase()] },
      )
      start = match.index + match[0].length
    }
    parts.push({ text: text.slice(start) })
    return parts
  })

  const boardConfig = reactive({
    fen: steps[0].frame.fen,
    orientation: 'white',
    viewOnly: true,
    drawable: { enabled: false },
    animation: { enabled: false },
    healthAndAbilityPointsText: computed(() => {
      const points = settings.healthAndAbilityPointsText
      if (previewPoints.value === undefined) return points
      return { ...points, healthPointsVisible: previewPoints.value, abilityPointsVisible: previewPoints.value }
    }),
  })

  function flipBoard () {
    boardConfig.orientation = boardConfig.orientation === 'white' ? 'black' : 'white'
  }

  let boardAPI
  function onBoardCreated (api) {
    boardAPI = api
  }
  onBeforeUnmount(() => boardAPI?.board.destroy())

  // Each custom SVG uses a 100 × 100 viewBox anchored to its board square.
  function lossShapes (losses = {}) {
    return Object.entries(losses).map(([orig, amount]) => ({
      orig,
      customSvg: { html: `<text class="loss" x="50" y="64" text-anchor="middle" font-size="${pointLabelFontSize(100)}">−${amount}</text>` },
    }))
  }

  watch(index, (current, previous, onCleanup) => {
    const { frame } = steps[current]
    if (frame === steps[previous].frame) return

    const { fen, duration = 0, losses } = frame
    const { board } = boardAPI
    const forward = current > previous
    const animate = forward && !window.matchMedia('(prefers-reduced-motion: reduce)').matches
    const labels = lossShapes(losses)
    board.stop()
    board.set({ animation: { enabled: animate && duration > 0, duration } })

    if (forward && appStore.soundEnabled && duration) {
      new Audio(labels.length > 0 ? captureSound : moveSound).play().catch(() => {})
    }

    if (!animate || labels.length === 0) {
      boardAPI.setPosition(fen)
      boardAPI.setShapes(labels)
      return
    }

    let timer
    if (duration) {
      // A direct capture removes the target when the moving piece arrives.
      boardAPI.setShapes([])
      boardAPI.setPosition(fen)
      timer = setTimeout(() => boardAPI.setShapes(labels), duration)
    } else {
      // Show the losses on the original pieces before updating or removing them.
      boardAPI.setShapes(labels)
      timer = setTimeout(() => boardAPI.setPosition(fen), 750)
    }
    onCleanup(() => clearTimeout(timer))
  })
</script>

<style scoped>
.tutorial {
  display: grid;
  width: min(100% - 32px, 1360px);
  grid-template-columns: min(62%, 100% - 320px, 100svh - 112px) minmax(0, 440px);
  justify-content: center;
  align-items: center;
  gap: clamp(24px, 4vw, 64px);
  padding-block: 24px;
  color: var(--site-text);
}

.board {
  position: relative;
  overflow: hidden;
  aspect-ratio: 1;
  pointer-events: none;
  border-radius: 5px;
}

.board .main-wrap {
  position: absolute;
  bottom: 0;
  left: 0;
  width: 100%;
  max-width: none;
}

.board :deep(cg-container) {
  inset: 0;
  margin: auto;
  border-radius: 5px;
  overflow: hidden;
  container-type: inline-size;
}

/* Keep the board's measured bounds stable while scaling its artwork and pieces. */
.board :deep(cg-board::before) {
  content: "";
  position: absolute;
  inset: 0;
  background: inherit;
}

.board :deep(cg-board::before),
.board :deep(cg-board piece) {
  transform-origin: 0 100cqw;
}

.flipped :deep(cg-board::before),
.flipped :deep(cg-board piece) {
  transform-origin: 100cqw 0;
}

/* Frame the three files and ranks around b2. */
.close-up :deep(cg-board::before),
.close-up :deep(cg-board piece) {
  scale: calc(8 / 3);
}

.board :deep(.loss) {
  fill: #ff6862;
  stroke: #561616;
  paint-order: stroke;
  stroke-width: 0.065em;
  stroke-linejoin: round;
  font-family: system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  font-weight: 900;
  font-variant-numeric: tabular-nums;
  text-rendering: geometricPrecision;
  animation: show-loss 2.4s ease-out forwards;
}

@keyframes show-loss {
  0% { opacity: 0; }
  10%, 70% { opacity: 1; }
  100% { opacity: 0; }
}

@media (prefers-reduced-motion: no-preference) {
  .board :deep(cg-board::before),
  .board :deep(cg-board piece) {
    transition: scale 480ms ease;
  }

  .board :deep(.loss) {
    animation: show-loss 2.4s ease-out forwards, lift 2.4s ease-out forwards;
  }

  @keyframes lift {
    from { transform: translateY(15px); }
    to { transform: translateY(-13px); }
  }
}

.guide {
  width: 100%;
  max-width: 440px;
  justify-self: center;
}

#lesson {
  min-height: 180px;
}

#lesson p {
  font-size: clamp(1rem, 1.4vw, 1.125rem);
  line-height: 1.55;
  margin-top: 16px;
  text-wrap: pretty;
}

#lesson p span {
  white-space: nowrap;
}

.controls {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-top: 20px;
}

.controls .v-btn {
  min-width: 96px;
  height: 42px;
  font-size: 1rem;
}

.controls .v-btn:disabled {
  opacity: 0.38;
}

.controls :deep(.board-action-button) {
  margin-left: auto;
  min-width: 42px;
  width: 42px;
  height: 42px;
}

@media (max-width: 740px) and (min-height: 501px), (max-width: 900px) and (orientation: portrait), (max-width: 559px) {
  .tutorial {
    width: calc(100% - 16px);
    grid-template-columns: minmax(0, 800px);
    padding-block: 8px 16px;
    gap: 16px;
  }

  .board {
    width: min(100%, max(200px, 100svh - 300px));
    justify-self: center;
  }

  .guide {
    padding-inline: 8px;
  }
}

@media (min-width: 560px) and (max-height: 500px) {
  .tutorial {
    grid-template-columns: min(100% - 290px, 100svh - 80px) minmax(0, 440px);
    gap: 18px;
    padding-block: 8px;
  }
}

@media (max-width: 900px), (max-height: 500px) {
  #lesson {
    min-height: 142px;
  }

  #lesson p {
    margin-top: 10px;
  }

  .controls {
    margin-top: 12px;
  }
}
</style>
