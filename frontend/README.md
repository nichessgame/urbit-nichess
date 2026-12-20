# Nichess frontend

The Urbit app runs at `/apps/nichess/`. Guests can join a game at
`/nichess/play` without logging in to a ship.

## Build

Install Git, Node.js (24.15 or later recommended) and npm.
Start in this repository's `frontend` directory.
The commands below use Bash and place the three libraries alongside this
repository. If you already have a library there, skip its `git clone` command.

### 1. Clone and build the libraries in dependency order

```bash
git clone https://github.com/nichessgame/nichess-ts.git ../../nichess-ts
git clone https://github.com/nichessgame/nichessground.git ../../nichessground
git clone https://github.com/nichessgame/vue3-nichessboard.git ../../vue3-nichessboard

(cd ../../nichess-ts && npm install && npm run compile)
(cd ../../nichessground && npm install ../nichess-ts/dist && npm run dist)
(cd ../../vue3-nichessboard && npm install ../nichess-ts/dist ../nichessground && npm run build-only)
```

Use the `dist` directory when installing `nichess-ts`. The board's
`build-only` script produces the JavaScript and CSS used by the app without
generating TypeScript declarations.

### 2. Install dependencies and build the frontend

The paths in `package.json` link the local libraries automatically.

```bash
npm ci
npm run build
```

The app is written to `dist/`. The [backend installer](../backend/README.md#development)
runs `npm run build:play` separately to generate the standalone guest page at
`../backend/desk/web/play.html`.

## Development

Run `npm test` for the frontend tests. To use the app locally, install the
backend on your ship, log in to the ship in your browser, then run:

```bash
npm run dev
```

Open [the development app](http://localhost:3000/apps/nichess/) in the same
browser. The dev server proxies requests to `http://localhost:8080` by default.
To change the ship URL, set `VITE_SHIP_URL` in `frontend/.env.local` before
starting the server.

## Upload to a ship

After [installing the desk](../backend/README.md#development), upload the
contents of `dist/` through your ship's `/docket/upload` page, or run the
following command from `frontend/` with your ship's URL, `+code` and pier path.

```bash
scripts/upload-glob.sh <ship-url> <code> <pier>
```

The script rebuilds the app and uploads it as a glob. Supplying the optional
pier path lets it save the glob hash in the mounted desk so the next
`|commit %nichess` keeps it.
