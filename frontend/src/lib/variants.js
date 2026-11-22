import { Api } from 'nichess'

// Every challenge and game records which version of Nichess it's played
// with. Only Nichess 1 exists for now, so versions aren't shown anywhere.
// To add a version, add it here (and to $variant in the backend's
// /sur/nichess.hoon). Once there's more than one, the new game dialog lets
// players pick one and game lists show which version each game is.
export const VARIANTS = [
  {
    id: 'nichess-1',
    label: 'Nichess 1',
    // A fresh game with this version's rules, see ./referee.js
    createRules: () => new Api(),
  },
]

export const DEFAULT_VARIANT = 'nichess-1'

export const SHOW_VARIANTS = VARIANTS.length > 1

export function getVariant(id) {
  return VARIANTS.find(variant => variant.id === id) || null
}

export function isVariantSupported(id) {
  return getVariant(id) !== null
}
