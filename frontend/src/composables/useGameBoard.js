import { computed, ref, watch } from 'vue'
import { PieceType } from 'nichess'
import { useAppStore } from '@/stores/app'
import { checkMoves } from '@/lib/referee'
import { isVariantSupported } from '@/lib/variants'
import { squareToIndex, toBoardMove } from '@/lib/squares'
import { turnColor } from '@/lib/games'
import MoveSound from '@/assets/Move.ogg'
import CaptureSound from '@/assets/Capture.ogg'

/**
 * Keeps a board in sync with a game from the ship, and lets the player
 * move their pieces. Used by the games page and the guest page of link
 * games.
 *
 * game: a ref with the game (see lib/games.js), or null
 * myColor: a ref with the color we play, or null if we only watch
 * boardConfig: the board's reactive config, its orientation is set here
 * sendMove(game, src, dst): sends our move, rejects if it isn't accepted
 * onMoveError(error): called when sendMove rejects, after the move is
 * taken back off the board
 */
export function useGameBoard({ game, myColor, boardConfig, sendMove, onMoveError }) {
  const appStore = useAppStore()

  const supported = computed(() => game.value && isVariantSupported(game.value.variant) && game.value.moves)

  // The moves the rules allow, in board notation. A game that ends with an
  // illegal move is shown up to the move before it.
  const legalMoves = computed(() => {
    if (!supported.value) return []
    const check = checkMoves(game.value.variant, game.value.moves)
    return game.value.moves.slice(0, check.legalCount).map(toBoardMove)
  })

  const moveHistory = ref([])
  const currentMoveIndex = ref(0)

  let boardAPI = null
  // Our move is on the board but the ship's copy of the game doesn't have it
  // yet. The poke's ack and the update with the move can arrive in either
  // order, so this is only cleared once the update arrives (or the poke fails).
  let pendingMove = false

  function isOurTurn(g) {
    return !!g && !g.result && !!myColor.value && turnColor(g) === myColor.value
  }

  // New moves from the ship
  watch(legalMoves, () => syncBoard(true))
  watch(myColor, (color) => {
    boardConfig.orientation = color === 'black' ? 'black' : 'white'
  })
  watch(() => game.value?.result, () => updateMovable())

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
    const canMove = !pendingMove && isOurTurn(game.value) &&
      currentMoveIndex.value === moveHistory.value.length &&
      moveHistory.value.length === game.value.moves.length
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
    if (!atLatest || !isOurTurn(g) || !check || check.legalCount !== g.moves.length + 1) {
      replayAll(legalMoves.value)
      return
    }

    moveHistory.value.push({ from: move.from, to: move.to, attack: move.attack })
    currentMoveIndex.value = moveHistory.value.length
    playSound(move)

    pendingMove = true
    updateMovable()
    try {
      await sendMove(g, src, dst)
    } catch (error) {
      console.error('Move failed:', error)
      // Take the move back off the board
      pendingMove = false
      syncBoard(false)
      onMoveError?.(error)
    }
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

  return {
    supported,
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
  }
}
