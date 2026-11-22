// The backend stores a move as a source and destination square index:
// a1 is 0, h1 is 7, a2 is 8 and h8 is 63.

export function indexToSquare(index) {
  return String.fromCharCode(97 + (index % 8)) + (Math.floor(index / 8) + 1)
}

// Returns -1 for anything that isn't a square
export function squareToIndex(square) {
  const match = /^([a-h])([1-8])$/.exec(square)
  if (!match) return -1
  return (match[1].charCodeAt(0) - 97) + 8 * (Number(match[2]) - 1)
}

export function isSquareIndex(index) {
  return Number.isInteger(index) && index >= 0 && index < 64
}

// [src, dst] from the backend to the { from, to } used by the board
export function toBoardMove([src, dst]) {
  return { from: indexToSquare(src), to: indexToSquare(dst) }
}
