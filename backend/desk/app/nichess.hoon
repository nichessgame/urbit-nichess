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
::  Link games: the other side is played by whoever has the game's link,
::  usually someone who isn't on Urbit. Their browser gets the guest page
::  from /nichess/play, which is open to everyone, and uses an Eyre guest
::  session to subscribe to /guest/[id]/[key] and poke %nichess-guest.
::  The key, a secret in the link, is all that's checked.
::
/-  *nichess
/+  *nichess, default-agent, dbug, verb
|%
+$  versioned-state
  $%  state-1
      state-0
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
=|  state-1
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
    this(state *state-1)
  =/  new=state-1
    ?-    -.p.ole
        %1  p.ole
    ::
        %0
      ::  a $game-0 is already a valid $game
      ::
      :*  %1
          (~(run by games.p.ole) |=(g=game-0 `game`g))
          incoming.p.ole
          outgoing.p.ole
      ==
    ==
  this(state new)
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
    :_  this
    [%give %fact ~ %nichess-update !>(`update`[%game g])]~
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
::  +give-game: send .game to our frontend, and to its guest page
::
++  give-game
  |=  =game
  ^-  card
  =/  l  (link game)
  =/  paths=(list path)
    ?~  l  ~[/updates]
    ~[/updates /guest/[id.game]/(scot %uv key.u.l)]
  [%give %fact paths %nichess-update !>(`update`[%game game])]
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
  |=  [=game =winner =reason]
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
  ^-  [card _state]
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
    ::  the game starts right away, the guest moves once they open the link
    ::
    =/  id  new-id
    =/  =color  (pick-color color.act)
    =/  guest=player  [%link (end [3 16] (shas %nichess-key eny.bowl))]
    =/  =game
      :*  id
          variant.act
          ?:(?=(%white color) our.bowl guest)
          ?:(?=(%white color) guest our.bowl)
          ~
          ~
          ~
          now.bowl
          now.bowl
      ==
    =^  car  state  (put-game game)
    [~[car] state]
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
    =^  car  state  (put-game (add-move g our.bowl move.act))
    :_  state
    (snoc (tell g [%move id.act num move.act]) car)
  ::
      %resign
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    =/  me  (need (player-color g our.bowl))
    =^  car  state  (put-game (finish g (other-color me) %resign))
    :_  state
    (snoc (tell g [%resign id.act]) car)
  ::
      %offer-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    ?>  ?=(~ draw.g)
    =/  num  (lent moves.g)
    =^  car  state  (put-game g(draw `[our.bowl num], updated now.bowl))
    :_  state
    (snoc (tell g [%offer-draw id.act num]) car)
  ::
      %accept-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    =/  them  (opponent g our.bowl)
    ?>  ?=(^ draw.g)
    ?>  =(them by.u.draw.g)
    =^  car  state  (put-game (finish g %draw %draw-agreed))
    :_  state
    (snoc (tell g [%accept-draw id.act]) car)
  ::
      %decline-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    =/  them  (opponent g our.bowl)
    ?>  ?=(^ draw.g)
    ?>  =(them by.u.draw.g)
    =^  car  state  (put-game g(draw ~, updated now.bowl))
    :_  state
    (snoc (tell g [%decline-draw id.act]) car)
  ::
      %end
    ::  our frontend replayed the moves and found that the rules ended
    ::  the game, or that a move was illegal. if the game already ended,
    ::  the first result stands.
    ::
    =/  g  (get-game id.act)
    ?^  result.g  `state
    =^  car  state  (put-game (finish g [winner reason]:outcome.act))
    [~[car] state]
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
    =^  car  state  (put-game (start-game c))
    [~[(give %challenge-gone id.peer %accepted) car] state]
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
    =^  car  state  (put-game (add-move g who move.peer))
    [~[car] state]
  ::
      %resign
    =^  car  state  (put-game (finish g (other-color them) %resign))
    [~[car] state]
  ::
      %offer-draw
    ::  if we moved since the offer was made, it has already lapsed
    ::
    =/  me  (other-color them)
    ?:  (moved-since g me moves.peer)  `state
    =^  car  state  (put-game g(draw `[who moves.peer], updated now.bowl))
    [~[car] state]
  ::
      %accept-draw
    ?>  ?=(^ draw.g)
    ?>  =(our.bowl by.u.draw.g)
    =^  car  state  (put-game (finish g %draw %draw-agreed))
    [~[car] state]
  ::
      %decline-draw
    ?.  ?=(^ draw.g)  `state
    ?.  =(our.bowl by.u.draw.g)  `state
    =^  car  state  (put-game g(draw ~, updated now.bowl))
    [~[car] state]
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
    =^  car  state  (put-game (start-game u.c))
    [~[(give %challenge-gone id %accepted) car] state]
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
  =/  l  (link g)
  ~|  [%nichess-bad-link id]
  ?>  &(?=(^ l) =(key (scot %uv key.u.l)))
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
  ?>  ?=(~ result.g)
  =;  new=game
    =^  car  state  (put-game new)
    [~[car] state]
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
    ?>  =(our.bowl by.u.draw.g)
    (finish g %draw %draw-agreed)
  ::
      %decline-draw
    ?>  ?=(^ draw.g)
    ?>  =(our.bowl by.u.draw.g)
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
