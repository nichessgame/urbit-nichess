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

      <span v-if="caption" class="caption">{{ caption }}</span>
    </div>

    <section class="guide">
      <div id="lesson" aria-atomic="true" aria-live="polite">
        <h1 class="page-title">{{ step.chapter }}</h1>

        <p>
          <template v-for="(part, i) in lessonText" :key="i">
            <span v-if="part.color" :style="{ color: part.color }">{{ part.text }}</span>
            <strong v-else-if="part.bold">{{ part.text }}</strong>
            <template v-else>{{ part.text }}</template>
          </template>
        </p>
      </div>

      <div class="controls">
        <v-btn
          aria-keyshortcuts="ArrowLeft ArrowDown"
          class="site-button-secondary"
          :disabled="index === 0"
          variant="flat"
          @click="back"
        >
          Back
        </v-btn>

        <v-btn
          aria-keyshortcuts="ArrowRight ArrowUp Space"
          class="site-button-secondary"
          variant="flat"
          @click="next"
        >
          {{ lastStep ? 'Restart' : 'Next' }}
        </v-btn>

        <v-menu location="top end" :offset="8" :transition="false" width="364">
          <template #activator="{ props }">
            <v-btn
              v-bind="props"
              class="section-button"
              variant="text"
            >
              <v-icon :icon="mdiFormatListBulleted" size="18" start />
              Sections
            </v-btn>
          </template>

          <v-list
            aria-label="Tutorial sections"
            class="section-menu site-dialog"
            density="compact"
            role="menu"
            :style="{ '--rows': Math.ceil(sections.length / 2) }"
          >
            <v-list-item
              v-for="section in sections"
              :key="section.chapter"
              :active="step.chapter === section.chapter"
              :aria-current="step.chapter === section.chapter ? 'step' : undefined"
              role="menuitem"
              rounded="lg"
              @click="index = section.index"
            >
              {{ section.chapter }}
            </v-list-item>
          </v-list>
        </v-menu>

        <BoardSettingsButton v-if="!step.closeUp || step.settings" @flip-board="flipBoard" />
      </div>
    </section>
  </main>
</template>

<script setup lang="ts">
  import type { BoardConfig } from 'vue3-nichessboard'
  import { mdiFormatListBulleted } from '@mdi/js'
  import { Api, Game, pieceTypeToAbilityPoints, Player } from 'nichess'
  import { pointLabelColors, pointLabelFontSize, TheChessboard } from 'vue3-nichessboard'
  import captureSound from '@/assets/Capture.ogg'
  import moveSound from '@/assets/Move.ogg'
  import BoardSettingsButton from '@/components/BoardSettingsButton.vue'
  import { useBoardDisplaySettings } from '@/composables/useBoardDisplaySettings'
  import { useTitle } from '@/composables/useTitle'
  import { useAppStore } from '@/stores/app'
  import 'vue3-nichessboard/style.css'

  useTitle('Tutorial')

  interface Frame {
    fen: string
    duration?: number
    losses?: Record<string, number>
    highlights?: Map<string, string>
    caption?: string
  }

  interface Lesson {
    chapter: string
    text: string
    frame?: Frame
    frames?: Frame[]
    closeUp?: boolean
    previewPoints?: boolean
    settings?: boolean
  }

  // Nichess lists squares from a1 to h8. Each example starts with White.
  const squares = Array.from({ length: 64 }, (_, i) => 'abcdefgh'[i % 8] + (Math.floor(i / 8) + 1))
  const pirate = '0-warrior-60'
  const knight = '0-knight-60'
  const maenad = '0-assassin-10'
  const queen = '0-mage-10'
  const king = '0-king-10'
  const pawn = '0-pawn-30'

  function position (pieces: Record<string, string>): Frame {
    return { fen: `0|${squares.map(key => pieces[key] ?? 'empty').join(',')},` }
  }

  function attack (pieces: Record<string, string>, from: string, to: string, duration: number) {
    const start = position(pieces)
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

  function pieceLesson (chapter: string, code: string, movement: string, square = 'd4'): Lesson {
    const frame = position({ [square]: code })
    // Single-piece diagrams have no opposing king, so ask for this piece's moves directly.
    const game = new Game({ encodedBoard: frame.fen })
    const piece = game.getPieceBySquareIndex(squares.indexOf(square))
    const moves = game.legalActionsByPiece(piece)
    frame.highlights = new Map(moves.map(({ dstIdx }) => [squares[dstIdx], 'move-dest']))
    return {
      chapter, frame,
      text: `${piece.healthPoints} health points · ${pieceTypeToAbilityPoints(piece.type)} ability points\n${movement}`,
    }
  }

  function moveSequence (pieces: Record<string, string>, moves: string[][]) {
    const start = position(pieces)
    const game = new Api()
    game.boardFromString(start.fen)
    const frames = [start]
    for (const [from, to] of moves) {
      game.makeAction(squares.indexOf(from), squares.indexOf(to))
      frames.push({ fen: game.boardToString(), duration: 450 })
    }
    return frames
  }

  const capture = attack({ b2: maenad, e5: '1-warrior-30' }, 'b2', 'e5', 600)
  const damage = attack({ b2: maenad, e5: '1-warrior-60' }, 'b2', 'e5', 600)
  const queenThrow = attack({
    d4: queen, e5: maenad,
    f7: '1-pawn-30', g7: '1-pawn-30', h7: '1-pawn-30', g8: '1-king-10',
  }, 'd4', 'g7', 300)
  const pirates = attack({
    c2: pirate, c3: pirate,
    c6: '1-pawn-30', b7: '1-pawn-30', c7: '1-mage-10', d7: '1-pawn-30',
  }, 'c2', 'c6', 300)
  const castle = { a1: pirate, e1: king, h1: pirate }
  const pawnAttack = attack({ d5: pawn, c6: '1-pawn-30', e6: '1-pawn-30' }, 'd5', 'e6', 450)
  const roundTrip = [['c3', 'c4'], ['f6', 'f5'], ['c4', 'c3'], ['f5', 'f6']]
  const repetition = moveSequence({ c3: king, f6: '1-king-10' }, [...roundTrip, ...roundTrip])
  repetition[0].caption = '1st occurrence'
  repetition[4].caption = '2nd occurrence'
  repetition[8].caption = '3rd occurrence · Draw'

  const standard = 'Standard attack'
  const queenAbility = 'Queen - Maenad ability'
  const pirateAbility = 'Pirate - Pirate ability'
  const steps: Lesson[] = [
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
      chapter: queenAbility, frame: queenThrow.start,
      text: 'When a queen is placed one square diagonally from an allied maenad, it can throw that maenad.',
    },
    {
      chapter: queenAbility, frame: queenThrow.move,
      text: 'The thrown maenad destroys the first enemy piece in its path.',
    },
    {
      chapter: queenAbility, frame: queenThrow.result,
      text: 'Neighboring enemy pieces take 20 damage. The king has only 10 health points, so it’s destroyed.',
    },
    {
      chapter: pirateAbility, frame: pirates.start,
      text: 'When a pirate is placed one square horizontally or vertically from an allied pirate, it can throw that pirate.',
    },
    {
      chapter: pirateAbility, frame: pirates.move,
      text: 'The thrown pirate destroys the first enemy piece in its path.',
    },
    {
      chapter: pirateAbility, frame: pirates.result,
      text: 'Neighboring enemy pieces take 20 damage. The queen has only 10 health points, so it’s destroyed.',
    },
    {
      chapter: 'The pieces', frame: position({ b4: pirate, c4: knight, d4: maenad, e4: queen, f4: king, g4: pawn }),
      text: 'Now we\'ll go over the pieces. Don\'t worry about memorizing everything. You\'ll learn as you play.',
    },
    pieceLesson('Pirate', pirate, 'The pirate moves any number of squares horizontally or vertically.'),
    pieceLesson('Knight', knight, 'The knight jumps two squares in one direction and one at a right angle, forming an L.'),
    pieceLesson('Maenad', maenad, 'The maenad moves any number of squares diagonally or one square horizontally or vertically.'),
    pieceLesson('Queen', queen, 'The queen moves any number of squares horizontally, vertically or diagonally.'),
    pieceLesson('King', king, 'The king moves one square in any direction.\nWhen the king dies, it\'s **over**.'),
    {
      chapter: 'Castling',
      frame: { ...position(castle), highlights: new Map([['c1', 'move-dest'], ['g1', 'move-dest']]) },
      text: 'The king and pirate must be on their starting squares with no pieces between them.',
    },
    {
      chapter: 'Kingside castling', frames: moveSequence(castle, [['e1', 'g1']]),
      text: 'The king moves two squares toward the kingside pirate. The pirate lands on the square the king crossed.',
    },
    {
      chapter: 'Queenside castling', frames: moveSequence(castle, [['e1', 'c1']]),
      text: 'The king still moves two squares. The queenside pirate moves three squares to land on the square the king crossed.',
    },
    pieceLesson('Pawn', pawn, 'From its starting rank, the pawn can move one or two squares forward.', 'd2'),
    {
      chapter: 'Pawn',
      frames: [
        position({ d2: pawn }),
        { ...position({ d4: pawn }), duration: 450, highlights: new Map([['d5', 'move-dest']]) },
        { ...position({ d5: pawn }), duration: 450, highlights: new Map([['d6', 'move-dest']]) },
      ],
      text: 'Here the pawn starts with two squares. After that, it moves one square forward at a time.',
    },
    {
      chapter: 'Pawn attack', frames: [pawnAttack.start, pawnAttack.move],
      text: 'The pawn attacks one square diagonally forward.',
    },
    {
      chapter: 'Pawn promotion',
      frames: [position({ e7: pawn }), { ...position({ e8: pawn }), duration: 450 }, position({ e8: pirate })],
      text: 'When a pawn reaches the last rank, it promotes to a pirate.',
    },
    {
      chapter: 'Threefold repetition', frames: repetition,
      text: 'The game ends in a draw when the same position occurs three times with the same player to move.',
    },
    {
      chapter: '333-move rule', frame: position({}),
      text: 'The game ends in a draw after 333 moves. Each player’s turn counts as one move.',
    },
  ]

  const sections = steps
    .map(({ chapter }, index) => ({ chapter, index }))
    .filter(({ chapter, index }) => chapter !== steps[index - 1]?.chapter)

  const index = ref(0)
  const caption = ref('')
  const step = computed(() => steps[index.value])
  const lastStep = computed(() => index.value === steps.length - 1)
  const previewPoints = computed(() => step.value.previewPoints)
  const appStore = useAppStore()
  const settings = reactive<BoardConfig>({})
  useBoardDisplaySettings(settings)

  const lessonText = computed(() => {
    const colors = pointLabelColors(appStore.selectedPointsTextTheme)
    const { text } = step.value
    const parts = []
    let start = 0
    for (const match of text.matchAll(/\b(?:\d+ )?(health|ability) points\b|\*\*(.+?)\*\*/gi)) {
      const [label, pointType, bold] = match
      parts.push({ text: text.slice(start, match.index) })
      if (bold) parts.push({ text: bold, bold: true })
      else parts.push({ text: label, color: colors[pointType.toLowerCase()] })
      start = match.index + match[0].length
    }
    parts.push({ text: text.slice(start) })
    return parts
  })

  const boardConfig: BoardConfig = reactive({
    fen: steps[0].frame.fen,
    orientation: 'white' as const,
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

  function back () {
    if (index.value > 0) index.value--
  }

  function next () {
    index.value = lastStep.value ? 0 : index.value + 1
  }

  function handleKeyDown (event: KeyboardEvent) {
    if (event.defaultPrevented || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return
    const { key } = event
    const goBack = key === 'ArrowLeft' || key === 'ArrowDown'
    if (!goBack && key !== 'ArrowRight' && key !== 'ArrowUp' && key !== ' ') return

    const target = document.activeElement
    if (document.querySelector('.v-overlay--active') || !(target instanceof HTMLElement)) return
    if (target.isContentEditable || target.closest('input, textarea, select')) return
    if (key === ' ' && target.closest('button:not([aria-keyshortcuts]), a')) return

    event.preventDefault()
    if (!event.repeat) {
      if (goBack) back()
      else next()
    }
  }

  onMounted(() => document.addEventListener('keydown', handleKeyDown))
  onBeforeUnmount(() => {
    document.removeEventListener('keydown', handleKeyDown)
    boardAPI?.board.destroy()
  })

  // Each custom SVG uses a 100 × 100 viewBox anchored to its board square.
  function lossShapes (losses = {}) {
    return Object.entries(losses).map(([orig, amount]) => ({
      orig,
      customSvg: { html: `<text class="loss" x="50" y="64" text-anchor="middle" font-size="${pointLabelFontSize(100)}">−${amount}</text>` },
    }))
  }

  watch(index, (current, previous, onCleanup) => {
    const { frame, frames } = steps[current]
    if (frame && frame === steps[previous].frame) return

    const forward = current > previous
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches
    if (!frames || reducedMotion) {
      showFrame(frame ?? frames.at(-1), forward && !reducedMotion, forward, onCleanup)
      return
    }

    // Each demonstration starts from its own position, even when revisited with Back.
    let timer
    function play (i: number) {
      showFrame(frames[i], i > 0, forward, onCleanup)
      if (i + 1 < frames.length) {
        timer = setTimeout(() => play(i + 1), frames[i].caption ? 1350 : 950)
      }
    }
    play(0)
    onCleanup(() => clearTimeout(timer))
  })

  function showFrame (frame: Frame, animate: boolean, forward: boolean, onCleanup: (cleanup: () => void) => void) {
    const { fen, duration = 0, losses, highlights } = frame
    const { board } = boardAPI
    if (animate && duration && frame.caption) {
      // Count the new position only once the piece lands.
      const timer = setTimeout(() => {
        caption.value = frame.caption
      }, duration)
      onCleanup(() => clearTimeout(timer))
    } else {
      caption.value = frame.caption
    }
    const labels = lossShapes(losses)
    board.stop()
    board.set({
      animation: { enabled: animate && duration > 0, duration },
      highlight: { custom: highlights },
    })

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
  }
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

.caption {
  position: absolute;
  z-index: 10;
  top: 6.25%;
  left: 50%;
  transform: translate(-50%, -50%);
  padding: 4px 12px;
  border-radius: 5px;
  background: #121212;
  color: var(--site-text-strong);
  font-weight: 500;
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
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
  white-space: pre-line;
  text-wrap: pretty;
}

#lesson p span {
  white-space: nowrap;
}

.controls {
  --control-height: 42px;
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 96px)) max-content minmax(var(--control-height), 1fr);
  align-items: center;
  gap: clamp(6px, 2vw, 10px);
  margin-top: 20px;
  container-type: inline-size;
}

.controls .v-btn {
  min-width: 0;
  padding-inline: 6px;
  height: var(--control-height);
  font-size: 1rem;
}

.controls .section-button {
  padding-inline: 10px;
  color: var(--site-text-strong);
  font-weight: 500;
  letter-spacing: 0;
  text-transform: none;
}

@container (max-width: 335px) {
  .section-button .v-icon {
    display: none;
  }
}

.section-menu {
  position: relative;
  display: grid;
  grid-auto-flow: column;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  grid-template-rows: repeat(var(--rows), max-content);
  column-gap: 10px;
  padding: 6px;
  overscroll-behavior: contain;
}

.section-menu::before {
  content: "";
  position: absolute;
  inset: 12px auto 12px 50%;
  border-left: 1px solid var(--site-panel-border);
}

.section-menu .v-list-item {
  min-height: clamp(31px, (100svh - 40px) / var(--rows), 40px);
  padding: 3px 7px;
  border: 2px solid transparent;
  color: var(--site-text);
  font-size: clamp(0.8125rem, 3.9vw, 0.9rem);
  line-height: 1.3;
}

.section-menu .v-list-item--active {
  --v-activated-opacity: 0;
  --v-hover-opacity: 0;
  background-color: var(--site-gold-bg);
  border-color: var(--site-gold);
}

@media (max-width: 380px) {
  .section-menu {
    column-gap: 4px;
    padding-inline: 4px;
  }

  .section-menu .v-list-item {
    padding-inline: 2px;
  }
}

.controls .v-btn:disabled {
  opacity: 0.38;
}

.controls :deep(.board-action-button) {
  margin-left: auto;
  min-width: var(--control-height);
  width: var(--control-height);
  height: var(--control-height);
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
