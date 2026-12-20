# Backend

The `%nichess` desk: a Gall agent that passes Nichess games between ships and
stores them. The frontend in `../frontend` is served from the same desk as a
glob.

The agent doesn't implement the rules of Nichess. A move is a source and a
destination square index (0 is a1, 7 is h1, 63 is h8), and the frontend checks
every move against the legal moves from nichess-ts. When the rules end a game,
or a move turns out to be illegal, the frontend reports it to its own agent
(see below).

## Files

`desk/` contains the desk sources. Run `install.sh` to build the guest page
and copy the files into the mounted `%nichess` desk.

- `app/nichess.hoon`: the agent
- `sur/nichess.hoon`: types, including the frontend and ship-to-ship protocols
- `lib/nichess.hoon`: JSON conversion and helpers
- `mar/nichess/`: marks for frontend actions (`%nichess-action`), messages
  between ships (`%nichess-peer`), updates for the frontend (`%nichess-update`)
  and actions from the guest page of link games (`%nichess-guest`)
- `mar/html.hoon`: for the guest page
- `web/play.html`: the guest page, built by `install.sh` from `../frontend`
  (see `vite.play.config.mjs` there) and not kept in git
- `tests/app/nichess.hoon`: unit tests
- The rest (`lib/default-agent.hoon`, `mar/json.hoon`, docket files, ...) are
  standard dependencies copied from the `%base` and `%landscape` desks.
  `lib/test-agent.hoon` comes from the `%mcp` desk, with one fix: `del:by`
  takes only a key on this kelvin.

## How games work

Every ship keeps its own copy of each game it plays, so games are available
from any device logged in to the ship.

1. A player's frontend pokes their agent with
   `{"challenge": {"who": "~sampel", "variant": "nichess-1", "color": "random"}}`.
   The agent picks a game id and color, and pokes the other ship's agent.
2. The other player accepts or declines. The challenger can cancel until the
   challenged ship's acceptance arrives. A game starts on the challenger's ship
   when it receives the acceptance, and on the challenged ship when the
   challenger acknowledges it, so a challenge cancelled at the same time as it's
   accepted never becomes a game.
3. Moves, resignations and draw offers are sent to the opponent's agent, which
   checks that they come from the right player, in turn and in order. A draw
   offer lapses when the player it was offered to makes a move.
4. The frontend replays the moves of every unfinished game with the rules. When
   the rules end the game, or a move is illegal (which loses the game for
   whoever made it), it pokes its own agent with `{"end": {...}}`. Results
   decided by the rules aren't sent between ships: both players' frontends work
   them out on their own, so a player can't give their opponent a result.

Messages that arrive after a game ended are ignored, e.g. a move that crossed
the opponent's resignation.

## Link games

A player can also play someone who isn't on Urbit, or host a game between two
people who aren't. `{"invite": {"variant": "nichess-1", "color": "random",
"guests": "one"}}` starts a game right away where we play `color` and the other
side is played by whoever has the game's link. With `"guests": "two"`, each side
gets its own link and we only watch. A link looks like this:

```
https://<ship's address>/nichess/play#<game id>/<key>
```

The key is a random 128-bit secret made for that side, and it's the only thing
the agent checks: anyone with the link can play that side. Each guest page only
gets its own key; in a game between two guests the other key is `0v0`. The game id and key
are in the fragment, which browsers don't send, so they don't end up in the
logs of the ship or of a proxy in front of it (e.g. Tlon's hosting).

The agent binds `/nichess/play` with Eyre and serves `web/play.html` to anyone
who asks, without a login. Docket only serves the glob to the ship's owner, so
the guest page is a separate build. Eyre gives visitors who aren't logged in a
guest session with a made-up comet identity, which lets the page use a channel
like the ship's own frontend does: it subscribes to `/guest/<id>/<key>` and
pokes `%nichess-guest`. Both fail unless the key matches. Guests can't scry,
and every other poke and subscription still only accepts our own ship.

Results decided by the rules are reported by our frontend, as for other games.
In a game against one guest, the guest page can't report them, so the result is
recorded once we open Nichess. In a game between two guests, both guest pages
report them too, and the agent records a result once both report the same one.
A single page can't be trusted, since it could claim a result the moves don't
support, but an honest page always agrees with the rules. Guest pages show the
end of the game right away either way, by replaying the moves.

For the link to work for others, the ship has to be reachable at a public
address, as hosted ships are (e.g. `https://sampel-palnet.tlon.network`). The
frontend makes the link from the address it's open at.

### Frontend interface

- Pokes with mark `%nichess-action` (JSON): `challenge`, `invite`, `accept`,
  `decline`, `cancel`, `move`, `resign`, `end-guest-game`, `offer-draw`,
  `accept-draw`, `decline-draw` and `end`. See `+dejs` in `lib/nichess.hoon`
  for the JSON. The host can send `{"end-guest-game": {"id": "..."}}` for a
  link game. Its result has reason `host-ended` and a `null` winner. Existing
  guest links still show the move history.
- In games, `white` and `black` are ships, or `null` for the link sides of a
  link game, and `links` lists `{"color": ..., "key": ...}` for each link side.
  A draw offer's `by` is `null` if a guest made it, and its `color` is the side
  that made it.
- Subscription on `/updates`: `{"type": "game", "game": {...}}` after any change
  to a game, `{"type": "challenge", ...}` and `{"type": "challenge-gone", ...}`.
- Scries: `/games` (all games without moves), `/game/<id>` (one game with
  moves), `/active` (unfinished games with moves) and `/challenges`.

## Nichess versions

There is only Nichess 1 for now, but every challenge and game records its
`variant` (`%nichess-1`). To add a version, add it to `$variant` in
`sur/nichess.hoon`, to the `+variant` parser in `lib/nichess.hoon` and to
`../frontend/src/lib/variants.js`. Existing games keep their variant, so
nothing needs to be migrated. A ship that doesn't know a variant rejects
challenges for it, and the challenger is told the challenge failed.

The agent's state is versioned for later changes to its shape. `state-1` added
link games and `state-2` the results guests report, and games from older states
are kept as they are.

## Development

Follow the [frontend build instructions](../frontend/README.md#build) first.
The installer uses Bash, npm, rsync, curl and GNU sed. On your ship, run
these commands in the dojo to create and mount the desk:

```
|new-desk %nichess
|mount %nichess
```

From the `backend/` directory, replace `<pier>` with the path to the running
ship's directory. The installer builds `desk/web/play.html` and syncs
`desk/` to `<pier>/nichess/`. It deletes files in the mounted desk that
are missing from the source, so save any edits there first.

```bash
./install.sh <pier> our
```

The `our` argument sets the running ship as the source of the frontend glob.
Back in the dojo, commit the desk and install the app.

```
|commit %nichess
|install our %nichess
```

[Upload the frontend glob](../frontend/README.md#upload-to-a-ship) to serve
the app at `/apps/nichess/`. After changing the desk or guest page, rerun
`install.sh` and `|commit %nichess`. Only the first installation needs
`|install`. Upload a new glob whenever the main frontend changes.

Run the tests in the dojo with:

```
-test /=nichess=/tests ~
```

### Trying it with two ships

Install the app on a second ship from the first: on the first ship run
`|public %nichess`, then on the second ship run
`|install ~first-ship %nichess`. That ship gets the frontend over Ames, along
with every later commit. The first ship's docket file must name itself as the
glob's source and have an uploaded glob (`install.sh <pier> our`, then
`upload-glob.sh`), or the second ship tries to fetch the glob from
`~riclur-macned` and shows it as failed. If the second ship's `+vats` says
`suspended until next update`, run `|revive %nichess` there. Fake ships (`-F`) can only talk to other fake ships, so
use two fake ships or two real ones (e.g. two comets).

## Publishing

`desk/desk.docket-0` names `~riclur-macned` as the ship that distributes the
glob. On that ship:

1. `./install.sh <pier>` (without `our`), then `|commit %nichess`,
   `|install our %nichess` the first time, and `|public %nichess`.
2. Upload the frontend: `../frontend/scripts/upload-glob.sh <url> <code> <pier>`.
   Passing the pier writes the glob's hash to the mounted docket file, so later
   commits keep it. Bump `version` in `desk.docket-0` for releases.
3. Optionally list the app on the ship: `:treaty|publish %nichess`.

Players then install it with `|install ~riclur-macned %nichess`, and get
updates automatically.
