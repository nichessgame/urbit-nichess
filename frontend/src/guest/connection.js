import Urbit from '@urbit/http-api'

// The guest page's connection to the ship that hosts a link game. Guests
// aren't logged in to the ship: Eyre gives them a guest session the first
// time they ask it something, which lets them use a channel like the ship's
// own frontend does. The %nichess agent only checks the game's key, which is
// in the link.

const APP = 'nichess'

/**
 * Subscribes to the link game id and calls onGame with the whole game now
 * and after every change. Calls onMissing if the agent refuses, i.e. there's
 * no such game or the key is wrong.
 *
 * Resolves to { host, act }: the host's ship, and act(action) which sends a
 * $guest-action's action (e.g. { move: { src, dst } } or { resign: null })
 * and resolves once the agent accepts it.
 */
export async function connectGuest({ id, key, onGame, onMissing }) {
  const api = new Urbit('')
  // http-api 3.0.0 closes the channel on unload with an unbound
  // this.delete, which throws instead
  window.removeEventListener('beforeunload', api.delete)
  window.addEventListener('beforeunload', () => api.delete())
  // Also starts our guest session
  await api.getShipName()

  async function subscribe() {
    await api.subscribe({
      app: APP,
      path: `/guest/${id}/${key}`,
      event: (update) => {
        if (update.type === 'game') onGame(update.game)
      },
      err: () => onMissing(),
      // Kicked, or the channel was reaped: the agent sends the game again
      quit: () => subscribe(),
    })
  }
  await subscribe()

  function act(action) {
    return new Promise((resolve, reject) => {
      api.poke({
        app: APP,
        mark: 'nichess-guest',
        json: { id, key, action },
        onSuccess: resolve,
        onError: reject,
      }).catch(reject)
    })
  }

  return { host: `~${api.ship}`, act }
}

// The game id and key from the link's fragment, see guestLink in lib/games.js
export function parseLink(hash) {
  const [id, key] = hash.replace(/^#/, '').split('/')
  if (!id || !key) return null
  return { id, key }
}
