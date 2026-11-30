import { test } from 'node:test'
import assert from 'node:assert/strict'
import { Api, Player } from 'nichess'
import { checkMoves } from '../src/lib/referee.js'
import { indexToSquare, squareToIndex, toBoardMove } from '../src/lib/squares.js'
import { normalizeShip, playerName, reasonText, resultText, scoreText, turnColor, isMyTurn } from '../src/lib/games.js'

// A random game that the rules end, as [src, dst] moves
function playRandomGame(seed) {
  let state = seed
  const random = () => (state = (state * 1103515245 + 12345) % 2147483648) / 2147483648
  const rules = new Api()
  const moves = []
  while (!rules.isGameOver()) {
    const legal = rules.legalActions()
    const action = legal[Math.floor(random() * legal.length)]
    rules.makeAction(action.srcIdx, action.dstIdx)
    moves.push([action.srcIdx, action.dstIdx])
  }
  const winner = rules.draw() ? 'draw' : (rules.winner() === Player.PLAYER_1 ? 'white' : 'black')
  return { moves, winner }
}

test('squares', () => {
  assert.equal(indexToSquare(0), 'a1')
  assert.equal(indexToSquare(12), 'e2')
  assert.equal(indexToSquare(63), 'h8')
  assert.equal(squareToIndex('e4'), 28)
  assert.equal(squareToIndex('z9'), -1)
  assert.deepEqual(toBoardMove([12, 28]), { from: 'e2', to: 'e4' })
})

test('legal moves go on', () => {
  assert.deepEqual(checkMoves('nichess-1', []), { legalCount: 0, outcome: null })
  assert.deepEqual(checkMoves('nichess-1', [[12, 28], [52, 36]]), { legalCount: 2, outcome: null })
})

test('an illegal move loses the game for whoever made it', () => {
  // white moves a1 to h8
  assert.deepEqual(checkMoves('nichess-1', [[0, 63]]), {
    legalCount: 0,
    outcome: { winner: 'black', reason: 'illegal-move' },
  })
  // black moves a white piece
  assert.deepEqual(checkMoves('nichess-1', [[12, 28], [11, 27]]), {
    legalCount: 1,
    outcome: { winner: 'white', reason: 'illegal-move' },
  })
  // squares that don't exist
  assert.equal(checkMoves('nichess-1', [[12, 64]]).outcome.reason, 'illegal-move')
  assert.equal(checkMoves('nichess-1', [[-1, 3]]).outcome.reason, 'illegal-move')
})

test('the rules end the game', () => {
  for (const seed of [1, 2, 3, 4, 5]) {
    const { moves, winner } = playRandomGame(seed)
    assert.deepEqual(checkMoves('nichess-1', moves), {
      legalCount: moves.length,
      outcome: { winner, reason: 'game-over' },
    })
    // moves after the end don't count, even legal-looking ones
    const extra = checkMoves('nichess-1', [...moves, [12, 20]])
    assert.deepEqual(extra, { legalCount: moves.length, outcome: { winner, reason: 'game-over' } })
  }
})

test('unknown variants are not checked', () => {
  assert.equal(checkMoves('nichess-2', [[12, 28]]), null)
})

test('game helpers', () => {
  const game = { white: '~zod', black: '~bus', moves: [[12, 28]], result: null }
  assert.equal(turnColor(game), 'black')
  assert.equal(isMyTurn(game, '~bus'), true)
  assert.equal(isMyTurn(game, '~zod'), false)
  assert.equal(scoreText({ winner: 'black' }), '0 - 1')
  assert.equal(reasonText({ winner: 'white', reason: 'resign' }), 'Black resigned')
  assert.equal(reasonText({ winner: 'black', reason: 'illegal-move' }), 'Illegal move by white')
  assert.equal(reasonText({ winner: 'draw', reason: 'draw-agreed' }), 'Draw agreed')
  assert.equal(resultText({ winner: 'draw', reason: 'draw-agreed' }), '½ - ½  ·  Draw agreed')
  assert.equal(resultText({ winner: null, reason: 'host-ended' }), 'Ended by host')
  assert.equal(playerName('~miltyd-dozdec-bacrup-dosduc--rildys-dasdut-tillyt-binzod'), '~miltyd-dozdec-bacrup-dosduc--rildys-dasdut-tillyt-binzod')
  assert.equal(playerName(null), 'Guest')
  assert.equal(normalizeShip(' Sampel-Palnet '), '~sampel-palnet')
  assert.equal(normalizeShip('~zod'), '~zod')
  assert.equal(normalizeShip('~miltyd-dozdec-bacrup-dosduc--rildys-dasdut-tillyt-binzod'), '~miltyd-dozdec-bacrup-dosduc--rildys-dasdut-tillyt-binzod')
  assert.equal(normalizeShip('not a ship'), null)
})
