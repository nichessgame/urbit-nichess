import { Player } from 'nichess'
import { getVariant } from './variants.js'
import { isSquareIndex } from './squares.js'

function otherColor(color) {
  return color === 'white' ? 'black' : 'white'
}

function isLegal(rules, src, dst) {
  if (!isSquareIndex(src) || !isSquareIndex(dst)) return false
  return rules.legalActionsBySquare(src).some(action => action.dstIdx === dst)
}

function rulesOutcome(rules) {
  if (rules.draw()) return { winner: 'draw', reason: 'game-over' }
  return {
    winner: rules.winner() === Player.PLAYER_1 ? 'white' : 'black',
    reason: 'game-over',
  }
}

/**
 * Replays a game's moves with the rules of its variant. The backend doesn't
 * know the rules, so this is where every move is checked.
 *
 * Returns null if the variant isn't supported, otherwise
 * { legalCount, outcome }: legalCount is how many moves from the start are
 * legal and should be shown, and outcome is how the rules ended the game
 * ({ winner, reason } with reason 'game-over' or 'illegal-move'), or null if
 * the game goes on. An illegal move loses the game for whoever made it.
 */
export function checkMoves(variantId, moves) {
  const variant = getVariant(variantId)
  if (!variant) return null

  const rules = variant.createRules()
  for (let i = 0; i < moves.length; i++) {
    // Anything after the end of the game doesn't count
    if (rules.isGameOver()) return { legalCount: i, outcome: rulesOutcome(rules) }

    const [src, dst] = moves[i]
    if (!isLegal(rules, src, dst)) {
      const mover = i % 2 === 0 ? 'white' : 'black'
      return { legalCount: i, outcome: { winner: otherColor(mover), reason: 'illegal-move' } }
    }
    rules.makeAction(src, dst)
  }

  if (rules.isGameOver()) return { legalCount: moves.length, outcome: rulesOutcome(rules) }
  return { legalCount: moves.length, outcome: null }
}
