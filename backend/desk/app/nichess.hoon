::  nichess: peer-to-peer Nichess games
::
::  Ships send each other challenges, moves, resignations and draw offers,
::  and each ship keeps its own copy of every game it has played. The rules
::  of the game are not implemented here, see /sur/nichess.
::
::  Frontend interface:
::    pokes:  %nichess-action, see $action
::    watch:  /updates, facts are %nichess-update, see $update
::    scries: /x/games           all games, without moves
::            /x/game/[id]       one game, with moves
::            /x/active          unfinished games, with moves
::            /x/challenges      pending challenges
::
::  Link games: one side, or both, is played by whoever has that side's
::  link, usually someone who isn't on Urbit. Their browser gets the guest
::  page from /nichess/play, which is open to everyone, and uses an Eyre
::  guest session to subscribe to /guest/[id]/[key] and poke
::  %nichess-guest. The key, a secret in the link, is all that's checked.
::
/-  *nichess
/+  *nichess, default-agent, dbug, verb
|%
+$  versioned-state
  $%  state-2
      state-1
      state-0
  ==
::  $state-2: .claims are results the rules decided, as one guest of a
::  game between two guests reported it, see +handle-guest
::
+$  state-2
  $:  %2
      games=(map game-id game)
      incoming=(map game-id challenge)
      outgoing=(map game-id challenge)
      claims=(map game-id [=color =outcome])
  ==
+$  state-1
  $:  %1
      games=(map game-id game)
      incoming=(map game-id challenge)
      outgoing=(map game-id challenge)
  ==
::  $state-0: before link games, both players were ships
::
+$  state-0
  $:  %0
      games=(map game-id game-0)
      incoming=(map game-id challenge)
      outgoing=(map game-id challenge)
  ==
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
+$  card  card:agent:gall
::  +play-path: where the guest page is served
::
++  play-path  /nichess/play
--
::
%-  agent:dbug
%+  verb  |
=|  state-2
=*  state  -
^-  agent:gall
=<
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
    cor   ~(. +> bowl)
::
++  on-init  [~[bind-play:cor] this]
++  on-save  !>(state)
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  ::  binding again is harmless, and binds /nichess/play for agents
  ::  that were installed before it existed
  ::
  :-  ~[bind-play:cor]
  ::  an older, unrelated %nichess agent may have lived in this desk.
  ::  its state can't be converted, so start over instead of failing.
  ::
  =/  ole  (mule |.(!<(versioned-state old)))
  ?:  ?=(%| -.ole)
    ~&  >>  %nichess-discarding-unknown-state
    this(state *state-2)
  =/  old  p.ole
  ::  a $game-0 is already a valid $game
  ::
  =?  old  ?=(%0 -.old)
    [%1 (~(run by games.old) |=(g=game-0 `game`g)) incoming.old outgoing.old]
  =?  old  ?=(%1 -.old)
    [%2 games.old incoming.old outgoing.old ~]
  ?>  ?=(%2 -.old)
  this(state old)
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  =^  cards  state
    ?+  mark  (on-poke:def mark vase)
        %nichess-action
      ?>  =(our src):bowl
      (handle-action:cor !<(action vase))
    ::
        %nichess-peer
      (handle-peer:cor !<(peer vase))
    ::
        %nichess-guest
      (handle-guest:cor !<(guest-action vase))
    ::
        %handle-http-request
      (handle-http:cor !<([@ta inbound-request:eyre] vase))
    ==
  [cards this]
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+  path  (on-watch:def path)
      [%updates ~]
    ?>  =(our src):bowl
    `this
  ::
      [%guest @ @ ~]
    ::  anyone with the link, they get the game right away since guests
    ::  can't scry
    ::
    =/  g  (guest-game:cor i.t.path i.t.t.path)
    =/  =update  [%game (hide-keys g (slav %uv i.t.t.path))]
    :_  this
    [%give %fact ~ %nichess-update !>(update)]~
  ::
      [%http-response @ ~]
    `this
  ==
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  =^  cards  state
    ?+  wire  `state
      [%peer @ @ ~]  (handle-ack:cor i.t.wire i.t.t.wire sign)
    ==
  [cards this]
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+  path  (on-peek:def path)
      [%x %games ~]
    =/  all  (sort-games ~(val by games))
    ``json+!>(`json`a+(turn all summary:enjs))
  ::
      [%x %game @ ~]
    =/  g  (~(get by games) i.t.t.path)
    ?~  g  [~ ~]
    ``json+!>(`json`(game:enjs u.g))
  ::
      [%x %active ~]
    =/  live  (skip (sort-games ~(val by games)) |=(g=game ?=(^ result.g)))
    ``json+!>(`json`a+(turn live game:enjs))
  ::
      [%x %challenges ~]
    ``json+!>(`json`(challenges:enjs ~(val by incoming) ~(val by outgoing)))
  ==
::
++  on-leave  on-leave:def
::
++  on-arvo
  |=  [=wire sign=sign-arvo]
  ^-  (quip card _this)
  ?.  ?=([%eyre %bound *] sign)  (on-arvo:def wire sign)
  ~?  !accepted.sign  [dap.bowl %failed-to-bind path.binding.sign]
  `this
++  on-fail   on-fail:def
--
::
|_  =bowl:gall
++  sort-games
  |=  gs=(list game)
  ^-  (list game)
  (sort gs |=([a=game b=game] (gth updated.a updated.b)))
::  +give: send an update to the frontend
::
++  give
  |=  upd=update
  ^-  card
  [%give %fact ~[/updates] %nichess-update !>(upd)]
::
::  +give-game: send .game to our frontend, and to its guest pages
::
::    Each guest page only gets its own key, see +hide-keys.
::
++  give-game
  |=  =game
  ^-  (list card)
  :-  (give %game game)
  %+  turn  (links game)
  |=  [* key=@uv]
  :^  %give  %fact  ~[/guest/[id.game]/(scot %uv key)]
  [%nichess-update !>(`update`[%game (hide-keys game key)])]
::  +send: poke the %nichess agent on another ship
::
::    The wire records what was sent, so a nack can be handled.
::
++  send
  |=  [who=ship =peer]
  ^-  card
  :*  %pass  /peer/[-.peer]/[(peer-id peer)]
      %agent  [who %nichess]
      %poke  %nichess-peer  !>(peer)
  ==
::  +tell: send .peer to our opponent in .game, unless it's a link game
::
++  tell
  |=  [=game =peer]
  ^-  (list card)
  =/  them  (opponent game our.bowl)
  ?^  them  ~
  ~[(send them peer)]
::
++  pick-color
  |=  c=color-choice
  ^-  color
  ?-  c
    %white   %white
    %black   %black
    %random  ?:(=(0 (mod eny.bowl 2)) %white %black)
  ==
::
++  new-id
  ^-  game-id
  =/  seed  eny.bowl
  |-
  =/  id  (scot %uv (end [3 8] (shas %nichess-id seed)))
  ?.  ?|((~(has by games) id) (~(has by outgoing) id) (~(has by incoming) id))
    id
  $(seed (shas %nichess-retry seed))
::
++  get-game
  |=  id=game-id
  ^-  game
  ~|  [%nichess-no-game id]
  (~(got by games) id)
::  +finish: end .game with .result
::
++  finish
  |=  [=game winner=?(%none winner) reason=?(%host-ended reason)]
  ^-  ^game
  game(result `[winner reason now.bowl], draw ~, updated now.bowl)
::  +add-move: append .move to .game
::
::    A pending draw offer lapses once the player it was offered to moves.
::
++  add-move
  |=  [=game mover=player =move]
  ^-  ^game
  =.  moves.game  (snoc moves.game move)
  =.  updated.game  now.bowl
  ?~  draw.game  game
  ?:  =(by.u.draw.game mover)  game
  game(draw ~)
::
++  put-game
  |=  =game
  ^-  (quip card _state)
  =?  claims  ?=(^ result.game)  (~(del by claims) id.game)
  [(give-game game) state(games (~(put by games) id.game game))]
::
++  start-game
  |=  c=challenge
  ^-  game
  :*  id.c
      variant.c
      ?:(?=(%white color.c) challenger.c challenged.c)
      ?:(?=(%white color.c) challenged.c challenger.c)
      ~
      ~
      ~
      now.bowl
      now.bowl
  ==
::  +handle-action: requests from our frontend
::
++  handle-action
  |=  act=action
  ^-  (quip card _state)
  ?-    -.act
      %challenge
    ?<  =(who.act our.bowl)
    =/  id  new-id
    =/  =color  (pick-color color.act)
    =/  c=challenge  [id variant.act our.bowl who.act color now.bowl |]
    :_  state(outgoing (~(put by outgoing) id c))
    :~  (send who.act [%challenge id variant.act color])
        (give %challenge c)
    ==
  ::
      %invite
    ::  the game starts right away, guests move once they open their link.
    ::  with two guests, we don't play and .color doesn't matter.
    ::
    =/  id  new-id
    =/  =color  (pick-color color.act)
    =/  a=player  [%link (end [3 16] (shas %nichess-key eny.bowl))]
    =/  b=player  [%link (end [3 16] (shas %nichess-key-2 eny.bowl))]
    =/  [white=player black=player]
      ?:  ?=(%two guests.act)  [a b]
      ?:(?=(%white color) [our.bowl a] [a our.bowl])
    =/  =game  [id variant.act white black ~ ~ ~ now.bowl now.bowl]
    (put-game game)
  ::
      %accept
    =/  c  (~(got by incoming) id.act)
    ?<  accepting.c
    =.  accepting.c  &
    :_  state(incoming (~(put by incoming) id.act c))
    :~  (send challenger.c [%accept id.act])
        (give %challenge c)
    ==
  ::
      %decline
    =/  c  (~(got by incoming) id.act)
    ?<  accepting.c
    :_  state(incoming (~(del by incoming) id.act))
    :~  (send challenger.c [%decline id.act])
        (give %challenge-gone id.act %declined)
    ==
  ::
      %cancel
    =/  c  (~(got by outgoing) id.act)
    :_  state(outgoing (~(del by outgoing) id.act))
    :~  (send challenged.c [%cancel id.act])
        (give %challenge-gone id.act %cancelled)
    ==
  ::
      %move
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    ?>  &((valid-square src.move.act) (valid-square dst.move.act))
    =/  num  (lent moves.g)
    ?>  =(`(turn-color num) (player-color g our.bowl))
    =^  caz  state  (put-game (add-move g our.bowl move.act))
    :_  state
    (weld (tell g [%move id.act num move.act]) caz)
  ::
      %resign
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    =/  me  (need (player-color g our.bowl))
    =^  caz  state  (put-game (finish g (other-color me) %resign))
    :_  state
    (weld (tell g [%resign id.act]) caz)
  ::
      %end-guest-game
    =/  g  (get-game id.act)
    ?>  ?=(^ (links g))
    ?^  result.g  `state
    (put-game (finish g %none %host-ended))
  ::
      %offer-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    ?>  !=(~ (player-color g our.bowl))
    ?>  ?=(~ draw.g)
    =/  num  (lent moves.g)
    =^  caz  state  (put-game g(draw `[our.bowl num], updated now.bowl))
    :_  state
    (weld (tell g [%offer-draw id.act num]) caz)
  ::
      %accept-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    ?>  !=(~ (player-color g our.bowl))
    =/  them  (opponent g our.bowl)
    ?>  ?=(^ draw.g)
    ?>  =(them by.u.draw.g)
    =^  caz  state  (put-game (finish g %draw %draw-agreed))
    :_  state
    (weld (tell g [%accept-draw id.act]) caz)
  ::
      %decline-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    ?>  !=(~ (player-color g our.bowl))
    =/  them  (opponent g our.bowl)
    ?>  ?=(^ draw.g)
    ?>  =(them by.u.draw.g)
    =^  caz  state  (put-game g(draw ~, updated now.bowl))
    :_  state
    (weld (tell g [%decline-draw id.act]) caz)
  ::
      %end
    ::  our frontend replayed the moves and found that the rules ended
    ::  the game, or that a move was illegal. if the game already ended,
    ::  the first result stands.
    ::
    =/  g  (get-game id.act)
    ?^  result.g  `state
    (put-game (finish g [winner reason]:outcome.act))
  ==
::  +handle-peer: messages from other ships
::
::    Crashing here nacks the poke, so the sender learns it was rejected.
::
++  handle-peer
  |=  =peer
  ^-  (quip card _state)
  =/  who  src.bowl
  ?:  ?=(%challenge -.peer)
    ?<  =(who our.bowl)
    ?>  ((sane %ta) id.peer)
    ?<  ?|  (~(has by games) id.peer)
            (~(has by incoming) id.peer)
            (~(has by outgoing) id.peer)
        ==
    =/  c=challenge
      [id.peer variant.peer who our.bowl color.peer now.bowl |]
    :-  ~[(give %challenge c)]
    state(incoming (~(put by incoming) id.peer c))
  ::
  ?:  ?=(%accept -.peer)
    ::  crash if the challenge is gone, e.g. we cancelled it. the
    ::  challenged ship only starts the game once we acknowledge.
    ::
    =/  c  (~(got by outgoing) id.peer)
    ?>  =(who challenged.c)
    =.  outgoing  (~(del by outgoing) id.peer)
    =^  caz  state  (put-game (start-game c))
    [[(give %challenge-gone id.peer %accepted) caz] state]
  ::
  ?:  ?=(%decline -.peer)
    =/  c  (~(get by outgoing) id.peer)
    ?~  c  `state
    ?>  =(who challenged.u.c)
    :-  ~[(give %challenge-gone id.peer %declined)]
    state(outgoing (~(del by outgoing) id.peer))
  ::
  ?:  ?=(%cancel -.peer)
    =/  c  (~(get by incoming) id.peer)
    ?~  c  `state
    ?>  =(who challenger.u.c)
    :-  ~[(give %challenge-gone id.peer %cancelled)]
    state(incoming (~(del by incoming) id.peer))
  ::  the rest are about a game we're playing against .who
  ::
  =/  g  (get-game (peer-id peer))
  =/  them  (need (player-color g who))
  ?>  =(who (opponent g our.bowl))
  ::  messages that arrive after the game ended are ignored. this
  ::  happens when both players act at the same time, e.g. one resigns
  ::  while the other's move is on the way.
  ::
  ?^  result.g  `state
  ?-    -.peer
      %move
    ?>  &((valid-square src.move.peer) (valid-square dst.move.peer))
    ?>  =(num.peer (lent moves.g))
    ?>  =(them (turn-color num.peer))
    (put-game (add-move g who move.peer))
  ::
      %resign
    (put-game (finish g (other-color them) %resign))
  ::
      %offer-draw
    ::  if we moved since the offer was made, it has already lapsed
    ::
    =/  me  (other-color them)
    ?:  (moved-since g me moves.peer)  `state
    (put-game g(draw `[who moves.peer], updated now.bowl))
  ::
      %accept-draw
    ?>  ?=(^ draw.g)
    ?>  =(our.bowl by.u.draw.g)
    (put-game (finish g %draw %draw-agreed))
  ::
      %decline-draw
    ?.  ?=(^ draw.g)  `state
    ?.  =(our.bowl by.u.draw.g)  `state
    (put-game g(draw ~, updated now.bowl))
  ==
::  +handle-ack: a poke to another ship was acknowledged
::
++  handle-ack
  |=  [kind=@ta id=game-id =sign:agent:gall]
  ^-  (quip card _state)
  ?.  ?=(%poke-ack -.sign)  `state
  ?~  p.sign
    ::  our acceptance went through, the game starts
    ::
    ?.  =(%accept kind)  `state
    =/  c  (~(get by incoming) id)
    ?~  c  `state
    =.  incoming  (~(del by incoming) id)
    =^  caz  state  (put-game (start-game u.c))
    [[(give %challenge-gone id %accepted) caz] state]
  %-  (slog leaf+"nichess: {(trip kind)} for {(trip id)} was rejected" u.p.sign)
  ?+  kind  `state
      %challenge
    ::  they don't have %nichess, or rejected the challenge
    ::
    ?.  (~(has by outgoing) id)  `state
    :-  ~[(give %challenge-gone id %failed)]
    state(outgoing (~(del by outgoing) id))
  ::
      %accept
    ::  the challenge was cancelled before our acceptance arrived
    ::
    ?.  (~(has by incoming) id)  `state
    :-  ~[(give %challenge-gone id %cancelled)]
    state(incoming (~(del by incoming) id))
  ==
::  +guest-game: the link game .id, if .key is its key
::
++  guest-game
  |=  [id=@ta key=@ta]
  ^-  game
  =/  g  (get-game id)
  ~|  [%nichess-bad-link id]
  ?>  (lien (links g) |=([* k=@uv] =(key (scot %uv k))))
  g
::  +handle-guest: the link side of a link game
::
::    Crashing here nacks the poke, so the guest page learns it was
::    rejected.
::
++  handle-guest
  |=  ga=guest-action
  ^-  (quip card _state)
  =/  g  (guest-game id.ga (scot %uv key.ga))
  =/  guest=player  [%link key.ga]
  =/  me  (need (player-color g guest))
  ?:  ?=(%end -.act.ga)
    ::  the rules ended a game between two guests. their pages can't be
    ::  trusted alone, so the result counts once both report it.
    ::
    ?^  result.g  `state
    ?>  =(2 (lent (links g)))
    =/  claim  (~(get by claims) id.g)
    ?.  ?&  ?=(^ claim)
            !=(me color.u.claim)
            =(outcome.act.ga outcome.u.claim)
        ==
      `state(claims (~(put by claims) id.g [me outcome.act.ga]))
    (put-game (finish g [winner reason]:outcome.act.ga))
  ?>  ?=(~ result.g)
  =;  new=game  (put-game new)
  ?-    -.act.ga
      %move
    =*  move  move.act.ga
    ?>  &((valid-square src.move) (valid-square dst.move))
    ?>  =(me (turn-color (lent moves.g)))
    (add-move g guest move)
  ::
      %resign
    (finish g (other-color me) %resign)
  ::
      %offer-draw
    ?>  ?=(~ draw.g)
    g(draw `[guest (lent moves.g)], updated now.bowl)
  ::
      %accept-draw
    ?>  ?=(^ draw.g)
    ?>  =(by.u.draw.g (color-player g (other-color me)))
    (finish g %draw %draw-agreed)
  ::
      %decline-draw
    ?>  ?=(^ draw.g)
    ?>  =(by.u.draw.g (color-player g (other-color me)))
    g(draw ~, updated now.bowl)
  ==
::  +bind-play: ask Eyre to send us requests for /nichess/play
::
++  bind-play
  ^-  card
  [%pass /eyre/connect %arvo %e %connect [~ play-path] dap.bowl]
::  +handle-http: serve the guest page of link games
::
::    The page is the same for every game, the game and its key are in the
::    link's fragment, which browsers don't send. It's served to anyone,
::    since docket only serves the glob to our own ship.
::
++  handle-http
  |=  [eyre-id=@ta req=inbound-request:eyre]
  ^-  (quip card _state)
  :_  state
  %+  give-http  eyre-id
  ?.  ?=(%'GET' method.request.req)
    [405 ~ `'Method not allowed']
  =/  url  (trip url.request.req)
  =/  pax  (crip (scag (fall (find "?" url) (lent url)) url))
  ?.  |(=(pax (spat play-path)) =(pax (cat 3 (spat play-path) '/')))
    [404 ~ `'Not found']
  =/  file=path
    /(scot %p our.bowl)/[q.byk.bowl]/(scot %da now.bowl)/web/play/html
  ?.  .^(? %cu file)
    [404 ~ `'The guest page is missing from the %nichess desk']
  :+  200
    :~  ['content-type' 'text/html; charset=utf-8']
        ['cache-control' 'no-cache']
        ['x-robots-tag' 'noindex']
    ==
  `.^(@t %cx file)
::  +give-http: respond to the HTTP request .eyre-id
::
++  give-http
  |=  [eyre-id=@ta status=@ud headers=header-list:http body=(unit @t)]
  ^-  (list card)
  =/  =path  /http-response/[eyre-id]
  =/  =response-header:http  [status headers]
  =/  data=(unit octs)  (bind body as-octs:mimes:html)
  :~  [%give %fact ~[path] %http-response-header !>(response-header)]
      [%give %fact ~[path] %http-response-data !>(data)]
      [%give %kick ~[path] ~]
  ==
--
