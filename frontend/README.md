# Frontend

The Urbit version of the [Nichess website](https://www.nichess.org/), served
by the `%nichess` desk as a glob at `/apps/nichess/`. It has the website's
style and structure, without the AI: there's no playing against the AI, and the
analysis page only lets you move the pieces.

- Home (`/`): the same as the website's, with a Games button instead of
  playing against the AI
- Games (`/games`, `/games/<id>`): a board with the usual controls, and tabs to
  see the moves, switch between your games, challenge someone and answer
  challenges. In a game you can resign and offer or answer draws. The Games
  button in the navigation bar replaces the website's Play button.
- Game Viewer and Analysis: replay and explore your games, which are loaded
  from your ship, so they're the same on every device
- FAQ, Rules and Tools
- Guest page (`/nichess/play`, not part of the glob): where someone who isn't on
  Urbit plays a link game. The Challenges tab's Create link button starts one
  and the game shows the link to send. See "Link games" in `../backend/README.md`.

Games live on the ship, see `../backend`. The agent doesn't know the rules, so
`src/lib/referee.js` replays every unfinished game with nichess-ts: moves must
be legal, an illegal move ends the game, and so does the end of the game by the
rules. `src/stores/urbit.js` talks to the agent and reports those results.
Versions of Nichess are listed in `src/lib/variants.js`.

## Build

1. Clone and compile [nichess-ts](https://github.com/nichessgame/nichess-ts),
   [nichessground](https://github.com/nichessgame/nichessground) and
   [vue3-nichessboard](https://github.com/nichessgame/vue3-nichessboard) next to
   this repository (`package.json` expects `../../nichess-ts/dist` and
   `../../vue3-nichessboard`), as for the website.

2. Install dependencies and build:

```
npm install
npm run build
```

3. Upload `dist` as the desk's glob, with the ship's URL and `+code`:

```
scripts/upload-glob.sh http://localhost:8080 <code> ../mycomet
```

The last argument is the ship's pier. It's optional, but if the `%nichess` desk
is mounted there, the glob's hash is written to the mounted docket file so the
next `|commit %nichess` doesn't reset the glob. You can also upload `dist` from
the ship's `/docket/upload` page.

The guest page of link games is built separately into one HTML file with
everything inlined, `../backend/desk/web/play.html`, because the agent serves it
rather than docket. `../backend/install.sh` runs this build:

```
npm run build:play
```

Its source is `play.html` and `src/guest`, and it shares the board code with the
games page (`src/composables/useGameBoard.js`). It doesn't use Vuetify or the
router, to keep it small.

Docket's upload drops zero bytes from the end of every file, which corrupts
binary files such as fonts. That's why the fonts are inlined in the CSS (see
`vite.config.mjs`) and the favicon is a PNG. The upload script refuses files
that end in a zero byte.

## Development

```
npm run dev
```

The dev server runs at http://localhost:3000/apps/nichess/ and proxies the
ship's HTTP API, by default from http://localhost:8080. Log in to the ship in
the same browser first. To use another ship, set `VITE_SHIP_URL` in
`.env.local`.

Run the unit tests (rules checks and helpers) with:

```
npm test
```
