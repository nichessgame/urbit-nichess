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

`desk/` is a complete desk, ready to be copied into a ship.

- `app/nichess.hoon`: the agent
- `sur/nichess.hoon`: types, including the frontend and ship-to-ship protocols
- `lib/nichess.hoon`: JSON conversion and helpers
- `mar/nichess/`: marks for frontend actions (`%nichess-action`), messages
  between ships (`%nichess-peer`) and updates for the frontend (`%nichess-update`)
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

### Frontend interface

- Pokes with mark `%nichess-action` (JSON): `challenge`, `accept`, `decline`,
  `cancel`, `move`, `resign`, `offer-draw`, `accept-draw`, `decline-draw` and
  `end`. See `+dejs` in `lib/nichess.hoon` for the JSON.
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

The agent's state is versioned (`state-0`) for later changes to its shape.

## Development

You need a ship with a mounted `%nichess` desk. In its dojo:

```
|new-desk %nichess
|mount %nichess
```

Then copy the desk in, commit and install:

```
./install.sh ../mycomet our
```

```
|commit %nichess
|install our %nichess
```

`our` makes the docket file name your ship as the glob's source, so it can
serve the frontend you upload with `../frontend/scripts/upload-glob.sh`. Run
`install.sh` and `|commit %nichess` again after every change (`|install` is
only needed the first time).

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
