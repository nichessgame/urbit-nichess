::  tests for the %nichess agent
::
::  The agent under test runs on ~zod and plays against ~bus, or in link
::  games against whoever has the link, here .visitor.
::
/-  *nichess
/+  *test-agent, nl=nichess
/=  agent  /app/nichess
|%
++  dap  %nichess
++  bus  ~bus
++  now  ~2026.1.1
::  the id the agent generates first, eny is 0 in the test bowl
::
++  id  `game-id`(scot %uv (end [3 8] (shas %nichess-id 0)))
::
++  act
  |=  a=action
  (do-poke %nichess-action !>(a))
::  +from: a message from another ship
::
++  from
  |=  [who=ship p=peer]
  =/  m  (mare ,(list card))
  ;<  ~                bind:m  (set-src who)
  ;<  caz=(list card)  bind:m  (do-poke %nichess-peer !>(p))
  ;<  ~                bind:m  (set-src ~zod)
  (pure:m caz)
::
++  ex-send
  |=  [who=ship p=peer]
  (ex-poke /peer/[-.p]/[(peer-id:nl p)] [who dap] %nichess-peer !>(p))
::
++  ex-update
  |=  upd=update
  (ex-fact ~[/updates] %nichess-update !>(upd))
::
++  ex-game
  |=  g=game
  (ex-update %game g)
::
++  init
  =/  m  (mare ,~)
  ;<  *                bind:m  (do-init dap agent)
  ;<  ~                bind:m  (jab-bowl |=(b=bowl b(now now)))
  (pure:m ~)
::  +fresh-game: a game ~zod (white) just started against ~bus
::
++  fresh-game
  ^-  game
  [id %nichess-1 ~zod bus ~ ~ ~ now now]
::  +start: ~zod challenges ~bus as white and ~bus accepts
::
++  start
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  *  bind:m  (act %challenge bus %nichess-1 %white)
  ;<  *  bind:m  (from bus %accept id)
  (pure:m ~)
::
++  game-scry
  |=  g=game
  (ex-scry-result /x/game/[id.g] !>((game:enjs:nl g)))
::
::  link games
::
::  +visitor: a guest identity Eyre made up for someone on the guest page
::
++  visitor  ~dabbex-savpyx-hadpel-ramhes--linhul-fonnub-ronlet-binzod
::  the key of the first link game, eny is 0 in the test bowl
::
++  key  `@uv`(end [3 16] (shas %nichess-key 0))
++  guest  `player`[%link key]
++  guest-path  /guest/[id]/(scot %uv key)
::  +link-game: a link game ~zod (black) just started, the guest is white
::
++  link-game
  ^-  game
  [id %nichess-1 guest ~zod ~ ~ ~ now now]
::
++  invite
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  *  bind:m  (act %invite %nichess-1 %black %one)
  (pure:m ~)
::
++  from-guest
  |=  ga=guest-action
  =/  m  (mare ,(list card))
  ;<  ~                bind:m  (set-src visitor)
  ;<  caz=(list card)  bind:m  (do-poke %nichess-guest !>(ga))
  ;<  ~                bind:m  (set-src ~zod)
  (pure:m caz)
::  +ex-link-game: updates for our frontend and the guest page
::
++  ex-link-game
  |=  g=game
  :~  (ex-update %game g)
      (ex-fact ~[guest-path] %nichess-update !>(`update`[%game g]))
  ==
::
::  games between two guests, .guest plays white
::
++  key-2  `@uv`(end [3 16] (shas %nichess-key-2 0))
++  guest-2  `player`[%link key-2]
++  guest-path-2  /guest/[id]/(scot %uv key-2)
++  two-guest-game
  ^-  game
  [id %nichess-1 guest guest-2 ~ ~ ~ now now]
::
++  invite-two
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  *  bind:m  (act %invite %nichess-1 %white %two)
  (pure:m ~)
::  +ex-two-guest-game: each guest only gets their own key
::
++  ex-two-guest-game
  |=  g=game
  :~  (ex-update %game g)
      (ex-fact ~[guest-path] %nichess-update !>(`update`[%game (hide-keys:nl g key)]))
      (ex-fact ~[guest-path-2] %nichess-update !>(`update`[%game (hide-keys:nl g key-2)]))
  ==
::
::  the guest page over HTTP
::
++  page  '<!doctype html><title>Nichess</title>'
::  +serve-page: the guest page is in clay
::
++  serve-page
  %-  set-scry-gate
  |=  =path
  ?+  path  ~
    [%cu *]  `!>(&)
    [%cx *]  `!>(page)
  ==
::
++  http-get
  |=  url=@t
  %+  do-poke  %handle-http-request
  !>([%eyre-1 `inbound-request:eyre`[| | [%ipv4 .127.0.0.1] %'GET' url ~ ~]])
::
++  ex-response
  |=  [status=@ud headers=header-list:http body=@t]
  =/  pax  /http-response/eyre-1
  :~  (ex-fact ~[pax] %http-response-header !>(`response-header:http`[status headers]))
      (ex-fact ~[pax] %http-response-data !>(`(unit octs)``(as-octs:mimes:html body)))
      (ex-card %give %kick ~[pax] ~)
  ==
::  $game-0: a game in an old state, see the agent's $state-0
::
+$  game-0
  $:  id=game-id
      =variant
      white=ship
      black=ship
      moves=(list move)
      draw=(unit [by=ship moves=@ud])
      result=(unit result)
      started=@da
      updated=@da
  ==
--
|%
::
::  challenges, from the challenger's side
::
++  test-challenge-and-accept
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  caz=(list card)  bind:m  (act %challenge bus %nichess-1 %white)
  =/  c=challenge  [id %nichess-1 ~zod bus %white now |]
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %challenge id %nichess-1 %white)
        (ex-update %challenge c)
    ==
  ;<  caz=(list card)  bind:m  (from bus %accept id)
  %+  ex-cards  caz
  :~  (ex-update %challenge-gone id %accepted)
      (ex-game fresh-game)
  ==
::
++  test-random-color-is-resolved
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  caz=(list card)  bind:m  (act %challenge bus %nichess-1 %random)
  ::  eny is 0, so the challenger gets white
  ::
  %+  ex-cards  caz
  :~  (ex-send bus %challenge id %nichess-1 %white)
      (ex-update %challenge [id %nichess-1 ~zod bus %white now |])
  ==
::
++  test-cant-challenge-self
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  (ex-fail (act %challenge ~zod %nichess-1 %white))
::
++  test-accept-from-wrong-ship
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  *  bind:m  (act %challenge bus %nichess-1 %white)
  (ex-fail (from ~nec %accept id))
::
++  test-challenge-declined
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  *                bind:m  (act %challenge bus %nichess-1 %black)
  ;<  caz=(list card)  bind:m  (from bus %decline id)
  ;<  ~  bind:m  (ex-cards caz (ex-update %challenge-gone id %declined) ~)
  ::  the challenge is gone, so a late acceptance is rejected
  ::
  (ex-fail (from bus %accept id))
::
++  test-challenge-cancelled
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  *                bind:m  (act %challenge bus %nichess-1 %black)
  ;<  caz=(list card)  bind:m  (act %cancel id)
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %cancel id)
        (ex-update %challenge-gone id %cancelled)
    ==
  (ex-fail (from bus %accept id))
::
++  test-challenge-nacked
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  *                bind:m  (act %challenge bus %nichess-1 %black)
  ;<  caz=(list card)  bind:m
    (do-agent /peer/challenge/[id] [bus dap] %poke-ack `~[leaf+"no"])
  (ex-cards caz (ex-update %challenge-gone id %failed) ~)
::
::  challenges, from the challenged side
::
++  test-challenged-and-accept
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  caz=(list card)  bind:m  (from bus %challenge id %nichess-1 %black)
  =/  c=challenge  [id %nichess-1 bus ~zod %black now |]
  ;<  ~  bind:m  (ex-cards caz (ex-update %challenge c) ~)
  ;<  caz=(list card)  bind:m  (act %accept id)
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %accept id)
        (ex-update %challenge c(accepting &))
    ==
  ::  can't accept twice
  ::
  ;<  ~  bind:m  (ex-fail (act %accept id))
  ::  the game starts once the challenger acknowledges
  ::
  ;<  caz=(list card)  bind:m
    (do-agent /peer/accept/[id] [bus dap] %poke-ack ~)
  %+  ex-cards  caz
  :~  (ex-update %challenge-gone id %accepted)
      (ex-game fresh-game)
  ==
::
++  test-acceptance-nacked
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  *                bind:m  (from bus %challenge id %nichess-1 %black)
  ;<  *                bind:m  (act %accept id)
  ;<  caz=(list card)  bind:m
    (do-agent /peer/accept/[id] [bus dap] %poke-ack `~[leaf+"cancelled"])
  ;<  ~  bind:m  (ex-cards caz (ex-update %challenge-gone id %cancelled) ~)
  (ex-scry-result /x/active !>(`json`a+~))
::
++  test-challenged-then-cancelled
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  *                bind:m  (from bus %challenge id %nichess-1 %black)
  ;<  ~                bind:m  (ex-fail (from ~nec %cancel id))
  ;<  caz=(list card)  bind:m  (from bus %cancel id)
  ;<  ~  bind:m  (ex-cards caz (ex-update %challenge-gone id %cancelled) ~)
  (ex-fail (act %accept id))
::
++  test-decline-challenge
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  *                bind:m  (from bus %challenge id %nichess-1 %white)
  ;<  caz=(list card)  bind:m  (act %decline id)
  %+  ex-cards  caz
  :~  (ex-send bus %decline id)
      (ex-update %challenge-gone id %declined)
  ==
::
++  test-duplicate-challenge-rejected
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  *  bind:m  (from bus %challenge id %nichess-1 %white)
  (ex-fail (from ~nec %challenge id %nichess-1 %white))
::
++  test-actions-only-from-our-ship
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  ~  bind:m  (set-src bus)
  (ex-fail (act %challenge ~nec %nichess-1 %white))
::
::  moves
::
++  test-moves
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  caz=(list card)  bind:m  (act %move id 12 28)
  =/  g=game  %*(. fresh-game moves ~[[12 28]])
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %move id 0 12 28)
        (ex-game g)
    ==
  ::  not our turn
  ::
  ;<  ~                bind:m  (ex-fail (act %move id 11 27))
  ;<  caz=(list card)  bind:m  (from bus %move id 1 52 36)
  =.  g  g(moves (snoc moves.g [52 36]))
  ;<  ~  bind:m  (ex-cards caz (ex-game g) ~)
  ;<  ~  bind:m  (game-scry g)
  ::  not their turn, or the wrong move number
  ::
  ;<  ~  bind:m  (ex-fail (from bus %move id 2 51 35))
  ;<  ~  bind:m  (ex-fail (from bus %move id 3 51 35))
  ::  only the opponent can move
  ::
  (ex-fail (from ~nec %move id 2 11 27))
::
++  test-move-off-board
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  start
  ;<  ~  bind:m  (ex-fail (act %move id 12 64))
  ;<  *  bind:m  (act %move id 12 28)
  (ex-fail (from bus %move id 1 64 36))
::
::  resigning
::
++  test-resign
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  caz=(list card)  bind:m  (act %resign id)
  =/  g=game  %*(. fresh-game result `[%black %resign now])
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %resign id)
        (ex-game g)
    ==
  ;<  ~                bind:m  (ex-fail (act %move id 12 28))
  ;<  ~                bind:m  (ex-fail (act %resign id))
  ::  a move that crossed our resignation is ignored
  ::
  ;<  caz=(list card)  bind:m  (from bus %move id 0 52 36)
  ;<  ~  bind:m  (ex-cards caz ~)
  (game-scry g)
::
++  test-opponent-resigns
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  caz=(list card)  bind:m  (from bus %resign id)
  (ex-cards caz (ex-game %*(. fresh-game result `[%white %resign now])) ~)
::
::  draws
::
++  test-offer-and-accept-draw
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  caz=(list card)  bind:m  (act %offer-draw id)
  =/  g=game  %*(. fresh-game draw `[~zod 0])
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %offer-draw id 0)
        (ex-game g)
    ==
  ::  we can't accept our own offer, or offer twice
  ::
  ;<  ~                bind:m  (ex-fail (act %accept-draw id))
  ;<  ~                bind:m  (ex-fail (act %offer-draw id))
  ;<  caz=(list card)  bind:m  (from bus %accept-draw id)
  (ex-cards caz (ex-game %*(. fresh-game result `[%draw %draw-agreed now])) ~)
::
++  test-accept-opponents-draw
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  caz=(list card)  bind:m  (from bus %offer-draw id 0)
  ;<  ~  bind:m  (ex-cards caz (ex-game %*(. fresh-game draw `[bus 0])) ~)
  ;<  caz=(list card)  bind:m  (act %accept-draw id)
  %+  ex-cards  caz
  :~  (ex-send bus %accept-draw id)
      (ex-game %*(. fresh-game result `[%draw %draw-agreed now]))
  ==
::
++  test-decline-draw
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  *                bind:m  (from bus %offer-draw id 0)
  ;<  caz=(list card)  bind:m  (act %decline-draw id)
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %decline-draw id)
        (ex-game fresh-game)
    ==
  ::  the offer is gone
  ::
  (ex-fail (act %accept-draw id))
::
++  test-our-draw-offer-declined
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  *                bind:m  (act %offer-draw id)
  ;<  caz=(list card)  bind:m  (from bus %decline-draw id)
  ;<  ~  bind:m  (ex-cards caz (ex-game fresh-game) ~)
  (ex-fail (from bus %accept-draw id))
::
++  test-draw-offer-lapses-when-opponent-moves
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  *                bind:m  (act %move id 12 28)
  ;<  *                bind:m  (act %offer-draw id)
  ;<  caz=(list card)  bind:m  (from bus %move id 1 52 36)
  =/  g=game  %*(. fresh-game moves ~[[12 28] [52 36]])
  ;<  ~  bind:m  (ex-cards caz (ex-game g) ~)
  (ex-fail (from bus %accept-draw id))
::
++  test-draw-offer-stays-when-offerer-moves
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  *                bind:m  (act %offer-draw id)
  ;<  caz=(list card)  bind:m  (act %move id 12 28)
  =/  g=game  %*(. fresh-game moves ~[[12 28]], draw `[~zod 0])
  ;<  ~  bind:m
    %+  ex-cards  caz
    :~  (ex-send bus %move id 0 12 28)
        (ex-game g)
    ==
  ;<  caz=(list card)  bind:m  (from bus %accept-draw id)
  (ex-cards caz (ex-game g(draw ~, result `[%draw %draw-agreed now])) ~)
::
++  test-stale-draw-offer-ignored
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ::  ~bus offered a draw before seeing our move
  ::
  ;<  *                bind:m  (act %move id 12 28)
  ;<  caz=(list card)  bind:m  (from bus %offer-draw id 0)
  ;<  ~  bind:m  (ex-cards caz ~)
  (ex-fail (act %accept-draw id))
::
::  results from the frontend
::
++  test-end-game-over
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  start
  ;<  caz=(list card)  bind:m  (act %end id %white %game-over)
  =/  g=game  %*(. fresh-game result `[%white %game-over now])
  ;<  ~  bind:m  (ex-cards caz (ex-game g) ~)
  ::  the first result stands
  ::
  ;<  caz=(list card)  bind:m  (act %end id %black %illegal-move)
  ;<  ~  bind:m  (ex-cards caz ~)
  (game-scry g)
::
::  scries and state
::
++  test-scries
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  start
  ;<  ~  bind:m  (ex-scry-result /x/active !>(`json`a+~[(game:enjs:nl fresh-game)]))
  ;<  ~  bind:m  (ex-scry-result /x/games !>(`json`a+~[(summary:enjs:nl fresh-game)]))
  ;<  ~  bind:m  (ex-scry-result /x/challenges !>((challenges:enjs:nl ~ ~)))
  ;<  *  bind:m  (act %resign id)
  (ex-scry-result /x/active !>(`json`a+~))
::
++  test-reload-keeps-games
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  start
  ;<  *  bind:m  (act %move id 12 28)
  ;<  *  bind:m  (do-load agent ~)
  (game-scry %*(. fresh-game moves ~[[12 28]]))
::
++  test-load-state-0
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  =/  old=game-0  [id %nichess-1 ~zod bus ~[[12 28]] `[bus 1] ~ now now]
  =/  state-0
    :*  %0
        `(map game-id game-0)`(malt ~[[id old]])
        `(map game-id challenge)`~
        `(map game-id challenge)`~
    ==
  ;<  *  bind:m  (do-load agent `!>(state-0))
  (game-scry [id %nichess-1 ~zod bus ~[[12 28]] `[bus 1] ~ now now])
::
++  test-load-unknown-state
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  *  bind:m  (do-load agent `!>([%old-chess-state 1 2 3]))
  (ex-scry-result /x/games !>(`json`a+~))
::
::  link games
::
++  test-invite
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  caz=(list card)  bind:m  (act %invite %nichess-1 %black %one)
  ;<  ~  bind:m  (ex-cards caz (ex-link-game link-game))
  ;<  ~  bind:m  (game-scry link-game)
  ::  the frontend gets the key to make the link
  ::
  =/  jon  (game:enjs:nl link-game)
  ?>  ?=([%o *] jon)
  %+  ex-equal  !>((~(got by p.jon) 'links'))
  !>(`json`a+~[(pairs:enjs:format color+s+'white' key+s+(scot %uv key) ~)])
::
++  test-invite-random-color
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  caz=(list card)  bind:m  (act %invite %nichess-1 %random %one)
  ::  eny is 0, so we get white
  ::
  (ex-cards caz (ex-link-game [id %nichess-1 ~zod guest ~ ~ ~ now now]))
::
++  test-guest-watch
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite
  ;<  ~                bind:m  (set-src visitor)
  ;<  caz=(list card)  bind:m  (do-watch guest-path)
  ;<  ~  bind:m
    (ex-cards caz (ex-fact ~ %nichess-update !>(`update`[%game link-game])) ~)
  ::  not with the wrong key, and not our frontend's updates
  ::
  ;<  ~  bind:m  (ex-fail (do-watch /guest/[id]/(scot %uv +(key))))
  (ex-fail (do-watch /updates))
::
++  test-guest-cant-watch-ship-games
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  start
  ;<  ~  bind:m  (set-src visitor)
  (ex-fail (do-watch guest-path))
::
++  test-guest-moves
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite
  ;<  caz=(list card)  bind:m  (from-guest id key %move 12 28)
  =/  g=game  %*(. link-game moves ~[[12 28]])
  ;<  ~  bind:m  (ex-cards caz (ex-link-game g))
  ::  not the guest's turn
  ::
  ;<  ~                bind:m  (ex-fail (from-guest id key %move 11 27))
  ::  our move only goes to the guest page, there's no ship to poke
  ::
  ;<  caz=(list card)  bind:m  (act %move id 52 36)
  =.  g  g(moves (snoc moves.g [52 36]))
  ;<  ~  bind:m  (ex-cards caz (ex-link-game g))
  ::  the wrong key, a move off the board, or a ship
  ::
  ;<  ~  bind:m  (ex-fail (from-guest id +(key) %move 11 27))
  ;<  ~  bind:m  (ex-fail (from-guest id key %move 11 64))
  ;<  ~  bind:m  (ex-fail (from bus %move id 2 11 27))
  (game-scry g)
::
++  test-guest-cant-play-ship-games
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  start
  (ex-fail (from-guest id key %move 12 28))
::
++  test-guest-resigns
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite
  ;<  caz=(list card)  bind:m  (from-guest id key %resign ~)
  =/  g=game  %*(. link-game result `[%black %resign now])
  ;<  ~  bind:m  (ex-cards caz (ex-link-game g))
  (ex-fail (from-guest id key %move 12 28))
::
++  test-guest-draw-accepted
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite
  ;<  caz=(list card)  bind:m  (from-guest id key %offer-draw ~)
  ;<  ~  bind:m  (ex-cards caz (ex-link-game %*(. link-game draw `[guest 0])))
  ;<  ~                bind:m  (ex-fail (from-guest id key %accept-draw ~))
  ;<  caz=(list card)  bind:m  (act %accept-draw id)
  =/  g=game  %*(. link-game result `[%draw %draw-agreed now])
  (ex-cards caz (ex-link-game g))
::
++  test-guest-declines-our-draw
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite
  ;<  caz=(list card)  bind:m  (act %offer-draw id)
  ;<  ~  bind:m  (ex-cards caz (ex-link-game %*(. link-game draw `[~zod 0])))
  ;<  caz=(list card)  bind:m  (from-guest id key %decline-draw ~)
  ;<  ~  bind:m  (ex-cards caz (ex-link-game link-game))
  (ex-fail (from-guest id key %accept-draw ~))
::
::  the guest page
::
++  test-guest-page
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  ~                bind:m  serve-page
  ;<  ~                bind:m  (set-src visitor)
  ;<  caz=(list card)  bind:m  (http-get '/nichess/play?utm=1')
  =/  headers=header-list:http
    :~  ['content-type' 'text/html; charset=utf-8']
        ['cache-control' 'no-cache']
        ['x-robots-tag' 'noindex']
    ==
  ;<  ~                bind:m  (ex-cards caz (ex-response 200 headers page))
  ;<  caz=(list card)  bind:m  (http-get '/nichess/play/')
  ;<  ~                bind:m  (ex-cards caz (ex-response 200 headers page))
  ;<  caz=(list card)  bind:m  (http-get '/nichess/playground')
  (ex-cards caz (ex-response 404 ~ 'Not found'))
::
++  test-guest-page-post
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  caz=(list card)  bind:m
    %+  do-poke  %handle-http-request
    !>([%eyre-1 `inbound-request:eyre`[| | [%ipv4 .127.0.0.1] %'POST' '/nichess/play' ~ ~]])
  (ex-cards caz (ex-response 405 ~ 'Method not allowed'))
::
++  test-binds-guest-page
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  caz=(list card)  bind:m  (do-init dap agent)
  ;<  ~  bind:m
    (ex-cards caz (ex-arvo /eyre/connect %e %connect [~ /nichess/play] dap) ~)
  ;<  caz=(list card)  bind:m  (do-load agent ~)
  (ex-cards caz (ex-arvo /eyre/connect %e %connect [~ /nichess/play] dap) ~)
::
::  games between two guests
::
++  test-invite-two-guests
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  init
  ;<  caz=(list card)  bind:m  (act %invite %nichess-1 %white %two)
  ;<  ~  bind:m  (ex-cards caz (ex-two-guest-game two-guest-game))
  ::  the white guest doesn't see the black guest's key
  ::
  ;<  ~                bind:m  (set-src visitor)
  ;<  caz=(list card)  bind:m  (do-watch guest-path)
  =/  hidden=game  %*(. two-guest-game black [%link 0v0])
  (ex-cards caz (ex-fact ~ %nichess-update !>(`update`[%game hidden])) ~)
::
++  test-two-guests-play
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite-two
  ;<  caz=(list card)  bind:m  (from-guest id key %move 12 28)
  =/  g=game  %*(. two-guest-game moves ~[[12 28]])
  ;<  ~  bind:m  (ex-cards caz (ex-two-guest-game g))
  ;<  ~                bind:m  (ex-fail (from-guest id key %move 11 27))
  ;<  caz=(list card)  bind:m  (from-guest id key-2 %move 52 36)
  =.  g  g(moves (snoc moves.g [52 36]))
  ;<  ~  bind:m  (ex-cards caz (ex-two-guest-game g))
  ::  we don't play, so we can't move, resign or offer draws
  ::
  ;<  ~  bind:m  (ex-fail (act %move id 11 27))
  ;<  ~  bind:m  (ex-fail (act %resign id))
  ;<  ~  bind:m  (ex-fail (act %offer-draw id))
  (game-scry g)
::
++  test-host-ends-two-guest-game
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  invite-two
  ;<  *  bind:m  (from-guest id key %move 12 28)
  ;<  *  bind:m  (from-guest id key %offer-draw ~)
  ;<  *  bind:m  (from-guest id key %end %white %game-over)
  ;<  ~  bind:m  (set-src visitor)
  ;<  ~  bind:m  (ex-fail (act %end-guest-game id))
  ;<  ~  bind:m  (set-src ~zod)
  =/  req  (pairs:enjs:format [%end-guest-game (pairs:enjs:format id+s+id ~)]~)
  =/  a  (action:dejs:nl req)
  ;<  caz=(list card)  bind:m  (act a)
  =/  g=game  %*(. two-guest-game moves ~[[12 28]], result `[%none %host-ended now])
  ;<  ~  bind:m  (ex-cards caz (ex-two-guest-game g))
  ;<  ~  bind:m  (ex-scry-result /x/active !>(`json`a+~))
  ;<  ~  bind:m  (ex-fail (from-guest id key-2 %move 52 36))
  ;<  caz=(list card)  bind:m  (from-guest id key-2 %end %white %game-over)
  ;<  ~  bind:m  (ex-cards caz ~)
  ;<  caz=(list card)  bind:m  (act %end-guest-game id)
  ;<  ~  bind:m  (ex-cards caz ~)
  ;<  ~  bind:m  (game-scry g)
  ;<  ~  bind:m  (set-src visitor)
  ;<  caz=(list card)  bind:m  (do-watch guest-path-2)
  =/  upd=update  [%game (hide-keys:nl g key-2)]
  (ex-cards caz (ex-fact ~ %nichess-update !>(upd)) ~)
::
++  test-host-ends-one-guest-game
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  invite
  ;<  caz=(list card)  bind:m  (act %end-guest-game id)
  =/  g=game  %*(. link-game result `[%none %host-ended now])
  ;<  ~  bind:m  (ex-cards caz (ex-link-game g))
  ;<  *  bind:m  (do-load agent ~)
  (game-scry g)
::
++  test-host-end-keeps-existing-result
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  invite
  ;<  *  bind:m  (from-guest id key %resign ~)
  ;<  caz=(list card)  bind:m  (act %end-guest-game id)
  ;<  ~  bind:m  (ex-cards caz ~)
  (game-scry %*(. link-game result `[%black %resign now]))
::
++  test-host-cant-end-ship-game
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  start
  ;<  ~  bind:m  (ex-fail (act %end-guest-game id))
  (game-scry fresh-game)
::
++  test-two-guests-draw
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite-two
  ;<  caz=(list card)  bind:m  (from-guest id key-2 %offer-draw ~)
  =/  g=game  %*(. two-guest-game draw `[guest-2 0])
  ;<  ~  bind:m  (ex-cards caz (ex-two-guest-game g))
  ::  not by the guest who offered it, or by us
  ::
  ;<  ~                bind:m  (ex-fail (from-guest id key-2 %accept-draw ~))
  ;<  ~                bind:m  (ex-fail (act %accept-draw id))
  ;<  caz=(list card)  bind:m  (from-guest id key %accept-draw ~)
  (ex-cards caz (ex-two-guest-game g(draw ~, result `[%draw %draw-agreed now])))
::
++  test-two-guests-agree-on-result
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite-two
  ;<  caz=(list card)  bind:m  (from-guest id key %end %white %game-over)
  ;<  ~                bind:m  (ex-cards caz ~)
  ;<  ~                bind:m  (game-scry two-guest-game)
  ::  the same guest again doesn't count
  ::
  ;<  caz=(list card)  bind:m  (from-guest id key %end %white %game-over)
  ;<  ~                bind:m  (ex-cards caz ~)
  ;<  caz=(list card)  bind:m  (from-guest id key-2 %end %white %game-over)
  =/  g=game  %*(. two-guest-game result `[%white %game-over now])
  ;<  ~  bind:m  (ex-cards caz (ex-two-guest-game g))
  ::  a late report changes nothing
  ::
  ;<  caz=(list card)  bind:m  (from-guest id key %end %black %illegal-move)
  ;<  ~                bind:m  (ex-cards caz ~)
  (game-scry g)
::
++  test-two-guests-disagree-on-result
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~                bind:m  invite-two
  ;<  *                bind:m  (from-guest id key %end %white %game-over)
  ;<  caz=(list card)  bind:m  (from-guest id key-2 %end %black %game-over)
  ;<  ~                bind:m  (ex-cards caz ~)
  ;<  ~                bind:m  (game-scry two-guest-game)
  ::  our frontend's report decides it
  ::
  ;<  caz=(list card)  bind:m  (act %end id %white %game-over)
  =/  g=game  %*(. two-guest-game result `[%white %game-over now])
  (ex-cards caz (ex-two-guest-game g))
::
++  test-one-guest-cant-report-results
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  invite
  (ex-fail (from-guest id key %end %white %game-over))
::
++  test-load-state-1
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  =/  state-1
    :*  %1
        `(map game-id game)`(malt ~[[id link-game]])
        `(map game-id challenge)`~
        `(map game-id challenge)`~
    ==
  ;<  *  bind:m  (do-load agent `!>(state-1))
  (game-scry link-game)
--
