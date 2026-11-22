::  tests for the %nichess agent
::
::  The agent under test runs on ~zod and plays against ~bus.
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
++  test-load-unknown-state
  %-  eval-mare
  =/  m  (mare ,~)
  ;<  ~  bind:m  init
  ;<  *  bind:m  (do-load agent `!>([%old-chess-state 1 2 3]))
  (ex-scry-result /x/games !>(`json`a+~))
--
