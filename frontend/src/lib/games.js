// Helpers for games and challenges as the backend sends them, see the
// $game and $challenge types in the backend's /sur/nichess.hoon.

export function otherColor(color) {
  return color === 'white' ? 'black' : 'white'
}

// The color that makes the next move
export function turnColor(game) {
  return moveCount(game) % 2 === 0 ? 'white' : 'black'
}

export function moveCount(game) {
  return game.moves ? game.moves.length : (game.moveCount || 0)
}

// Our color in a game, or null if we don't play in it
export function colorOf(game, ship) {
  if (game.white === ship) return 'white'
  if (game.black === ship) return 'black'
  return null
}

// The opponent's ship, or null in a link game where the opponent is
// whoever has the link
export function opponentOf(game, ship) {
  return game.white === ship ? game.black : game.white
}

// The name to show for a player: a ship, or null for the guest of a link game
export function playerName(player) {
  return player ? cite(player) : 'Guest'
}

// The link that lets a guest play a link game. The agent serves the guest
// page at /nichess/play, and the game id and key are in the fragment so
// they aren't sent to the ship (or any proxy in front of it) in requests.
export function guestLink(game) {
  return `${window.location.origin}/nichess/play#${game.id}/${game.link.key}`
}

export function isMyTurn(game, ship) {
  return !game.result && turnColor(game) === colorOf(game, ship)
}

export function scoreText(result) {
  if (!result) return ''
  if (result.winner === 'white') return '1 - 0'
  if (result.winner === 'black') return '0 - 1'
  return '½ - ½'
}

function capitalize(text) {
  return text.charAt(0).toUpperCase() + text.slice(1)
}

// Why the game ended, e.g. "Black resigned"
export function reasonText(result) {
  if (!result) return ''
  const loser = capitalize(otherColor(result.winner))
  switch (result.reason) {
    case 'resign': return `${loser} resigned`
    case 'draw-agreed': return 'Draw agreed'
    case 'illegal-move': return `Illegal move by ${loser.toLowerCase()}`
    default: return result.winner === 'draw' ? 'Draw' : `${capitalize(result.winner)} won`
  }
}

/**
 * A short form of a ship name. Comets (and moons) have long names that
 * don't fit in lists, so like other Urbit apps we show
 * ~sampel_palnet for ~sampel-...-palnet. Use the full name in a title.
 */
export function cite(ship) {
  if (!ship) return ''
  const name = ship.replace(/^~/, '')
  const parts = name.split(/-+/)
  // Comets have 8 syllable pairs
  if (parts.length >= 8) return `~${parts[0]}_${parts[parts.length - 1]}`
  return `~${name}`
}

// Accepts "~sampel-palnet" or "sampel-palnet", returns "~sampel-palnet" or
// null if it can't be a ship name. The backend does the real check.
export function normalizeShip(text) {
  const name = text.trim().toLowerCase().replace(/^~/, '')
  if (!/^[a-z]{3}(?:-{1,2}[a-z]{3}|[a-z]{3})*$/.test(name)) return null
  return `~${name}`
}

export function formatDate(timestamp) {
  return new Date(timestamp).toLocaleString(undefined, {
    month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit'
  })
}

export function formatMoves(moves) {
  return moves
    .map((move, index) => `${index + 1}.${move.from} -> ${move.to}`)
    .join('\n')
}
