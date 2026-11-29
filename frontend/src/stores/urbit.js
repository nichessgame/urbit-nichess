// Utilities
import { defineStore } from 'pinia'
import Urbit from '@urbit/http-api'
import { checkMoves } from '@/lib/referee'
import { colorOf, opponentOf, playerName } from '@/lib/games'

// Games and challenges, kept on the ship by the %nichess agent. The agent
// only passes messages between ships, so this store is also where finished
// games are noticed: every unfinished game is replayed with the rules (see
// lib/referee.js) and the agent is told when the rules end it.

const APP = 'nichess'

let api = null
// Games we've asked the agent to end and haven't heard back about
const pendingEnds = new Set()

export const useUrbitStore = defineStore('urbit', {
  state: () => ({
    // Our ship, e.g. ~sampel-palnet
    ship: '',
    // 'connecting', 'connected' or 'error'
    status: 'connecting',
    error: '',
    // Games by id, newest first in gameList. Games from the game list scry
    // have moveCount but no moves until they're loaded with loadGame.
    games: {},
    // Challenges sent to us and by us
    incoming: [],
    outgoing: [],
    // The last thing that happened, shown as a notification
    notice: null,
    // A challenge we accepted, its game opens when it starts
    awaitingGame: null,
    // We started a link game, it opens when the agent tells us about it
    awaitingInvite: false,
  }),
  getters: {
    gameList: state => Object.values(state.games).sort((a, b) => b.updated - a.updated),
    activeGames() {
      return this.gameList.filter(game => !game.result)
    },
  },
  actions: {
    async connect() {
      if (api) return
      if (!window.ship) {
        this.status = 'error'
        this.error = 'Not logged in to your ship.'
        return
      }

      api = new Urbit('', '', window.desk)
      api.ship = window.ship
      // http-api 3.0.0 closes the channel on unload with an unbound
      // this.delete, which throws instead
      window.removeEventListener('beforeunload', api.delete)
      window.addEventListener('beforeunload', () => api.delete())
      this.ship = `~${window.ship}`
      api.onReconnect = () => this.load()

      try {
        await this.subscribe()
        await this.load()
        this.status = 'connected'
      } catch (error) {
        console.error('Unable to connect to the ship:', error)
        this.status = 'error'
        this.error = 'Unable to reach %nichess on your ship.'
      }
    },
    async subscribe() {
      await api.subscribe({
        app: APP,
        path: '/updates',
        event: update => this.handleUpdate(update),
        err: error => console.error('Subscription error:', error),
        // Gall kicks subscriptions now and then, resubscribe and catch up
        quit: async () => {
          await this.subscribe()
          await this.load()
        },
      })
    },
    // Fetch everything, the subscription only tells us about changes
    async load() {
      const [summaries, active, challenges] = await Promise.all([
        api.scry({ app: APP, path: '/games' }),
        api.scry({ app: APP, path: '/active' }),
        api.scry({ app: APP, path: '/challenges' }),
      ])
      for (const game of summaries) this.putGame(game)
      for (const game of active) this.putGame(game)
      this.incoming = challenges.incoming
      this.outgoing = challenges.outgoing
    },
    // Load a game's moves
    async loadGame(id) {
      if (this.games[id]?.moves) return this.games[id]
      const game = await api.scry({ app: APP, path: `/game/${id}` })
      this.putGame(game)
      return this.games[id]
    },
    putGame(game) {
      const known = this.games[game.id]
      if (known && known.updated > game.updated) return
      // A summary of the game we have, keep its moves
      if (!game.moves && known?.moves && known.updated === game.updated) {
        game = { ...game, moves: known.moves }
      }
      if (game.moves) game.moveCount = game.moves.length
      this.games[game.id] = game
      if (game.result) pendingEnds.delete(game.id)
      this.referee(game)
    },
    // Tell the agent if the rules ended the game or a move was illegal
    referee(game) {
      if (game.result || !game.moves || pendingEnds.has(game.id)) return
      const check = checkMoves(game.variant, game.moves)
      if (!check?.outcome) return
      pendingEnds.add(game.id)
      this.end(game.id, check.outcome).catch(error => {
        console.error('Unable to end game:', error)
        pendingEnds.delete(game.id)
      })
    },
    handleUpdate(update) {
      switch (update.type) {
        case 'game': {
          const before = this.games[update.game.id]
          this.putGame(update.game)
          this.noticeGameChange(before, update.game)
          break
        }
        case 'challenge': {
          const { challenge } = update
          const list = challenge.challenger === this.ship ? 'outgoing' : 'incoming'
          const isNew = !this[list].some(c => c.id === challenge.id)
          this[list] = [...this[list].filter(c => c.id !== challenge.id), challenge]
          if (isNew && list === 'incoming') {
            this.notify(`${challenge.challenger} challenged you`, null, 'challenge')
          }
          break
        }
        case 'challenge-gone': {
          const challenge = [...this.incoming, ...this.outgoing].find(c => c.id === update.id)
          this.incoming = this.incoming.filter(c => c.id !== update.id)
          this.outgoing = this.outgoing.filter(c => c.id !== update.id)
          if (challenge?.challenger === this.ship) {
            const who = challenge.challenged
            if (update.why === 'declined') this.notify(`${who} declined your challenge`)
            if (update.why === 'failed') this.notify(`Unable to challenge ${who}, they may not have Nichess installed`)
          }
          break
        }
      }
    },
    noticeGameChange(before, game) {
      const opponent = playerName(opponentOf(game, this.ship))
      if (!before) {
        if (game.links.length > 0 && this.awaitingInvite) {
          this.awaitingInvite = false
          this.awaitingGame = game.id
        }
        this.notify(`Game against ${opponent} started`, game.id, 'start')
        return
      }
      // A game between two guests, which we only watch
      if (!colorOf(game, this.ship)) return
      if (game.result && !before.result && game.result.reason !== 'game-over') {
        this.notify(`Game against ${opponent} ended`, game.id)
      } else if (game.draw && !before.draw && game.draw.by !== this.ship) {
        this.notify(`${opponent} offered a draw`, game.id)
      } else if (game.moves && game.moveCount > (before.moveCount || 0)) {
        const mover = (game.moveCount - 1) % 2 === 0 ? 'white' : 'black'
        if (mover !== colorOf(game, this.ship)) this.notify(`${opponent} moved`, game.id, 'move')
      }
    },
    notify(text, gameId = null, kind = 'info') {
      this.notice = { text, gameId, kind, at: Date.now() }
    },
    // Resolves once the agent accepts the action, rejects if it crashes
    poke(json) {
      return new Promise((resolve, reject) => {
        api.poke({
          app: APP,
          mark: 'nichess-action',
          json,
          onSuccess: resolve,
          onError: reject,
        }).catch(reject)
      })
    },
    challenge(who, variant, color) {
      return this.poke({ challenge: { who, variant, color } })
    },
    // A link game. With 'one' guest we play color, with 'two' we only watch.
    async invite(variant, color, guests) {
      this.awaitingInvite = true
      try {
        await this.poke({ invite: { variant, color, guests } })
      } catch (error) {
        this.awaitingInvite = false
        throw error
      }
    },
    accept(id) {
      this.awaitingGame = id
      return this.poke({ accept: { id } })
    },
    decline(id) {
      return this.poke({ decline: { id } })
    },
    cancel(id) {
      return this.poke({ cancel: { id } })
    },
    move(id, src, dst) {
      return this.poke({ move: { id, src, dst } })
    },
    resign(id) {
      return this.poke({ resign: { id } })
    },
    offerDraw(id) {
      return this.poke({ 'offer-draw': { id } })
    },
    acceptDraw(id) {
      return this.poke({ 'accept-draw': { id } })
    },
    declineDraw(id) {
      return this.poke({ 'decline-draw': { id } })
    },
    end(id, outcome) {
      return this.poke({ end: { id, outcome } })
    },
  },
})
