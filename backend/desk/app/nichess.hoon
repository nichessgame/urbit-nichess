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
/-  *nichess
/+  *nichess, default-agent, dbug, verb
|%
+$  versioned-state
  $%  state-0
  ==
+$  state-0
  $:  %0
      games=(map game-id game)
      incoming=(map game-id challenge)
      outgoing=(map game-id challenge)
  ==
+$  card  card:agent:gall
--
::
%-  agent:dbug
%+  verb  |
=|  state-0
=*  state  -
^-  agent:gall
=<
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
    cor   ~(. +> bowl)
::
++  on-init  `this
++  on-save  !>(state)
::
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  ::  an older, unrelated %nichess agent may have lived in this desk.
  ::  its state can't be converted, so start over instead of failing.
  ::
  =/  ole  (mule |.(!<(versioned-state old)))
  ?:  ?=(%| -.ole)
    ~&  >>  %nichess-discarding-unknown-state
    `this(state *state-0)
  ?-  -.p.ole
    %0  `this(state p.ole)
  ==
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
    ==
  [cards this]
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?>  =(our src):bowl
  ?+  path  (on-watch:def path)
    [%updates ~]  `this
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
++  on-arvo   on-arvo:def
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
++  give-game
  |=  =game
  ^-  card
  (give %game game)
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
  |=  [=game mover=ship =move]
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
    =/  =color
      ?-  color.act
        %white   %white
        %black   %black
        %random  ?:(=(0 (mod eny.bowl 2)) %white %black)
      ==
    =/  c=challenge  [id variant.act our.bowl who.act color now.bowl |]
    :_  state(outgoing (~(put by outgoing) id c))
    :~  (send who.act [%challenge id variant.act color])
        (give %challenge c)
    ==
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
    ?>  =(`(turn-color num) (ship-color g our.bowl))
    =^  car  state  (put-game (add-move g our.bowl move.act))
    :_  state
    :~  (send (opponent g our.bowl) [%move id.act num move.act])
        car
    ==
  ::
      %resign
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    =/  me  (need (ship-color g our.bowl))
    =^  car  state  (put-game (finish g (other-color me) %resign))
    :_  state
    :~  (send (opponent g our.bowl) [%resign id.act])
        car
    ==
  ::
      %offer-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    ?>  ?=(~ draw.g)
    =/  num  (lent moves.g)
    =^  car  state  (put-game g(draw `[our.bowl num], updated now.bowl))
    :_  state
    :~  (send (opponent g our.bowl) [%offer-draw id.act num])
        car
    ==
  ::
      %accept-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    =/  them  (opponent g our.bowl)
    ?>  ?=(^ draw.g)
    ?>  =(them by.u.draw.g)
    =^  car  state  (put-game (finish g %draw %draw-agreed))
    :_  state
    :~  (send them [%accept-draw id.act])
        car
    ==
  ::
      %decline-draw
    =/  g  (get-game id.act)
    ?>  ?=(~ result.g)
    =/  them  (opponent g our.bowl)
    ?>  ?=(^ draw.g)
    ?>  =(them by.u.draw.g)
    =^  car  state  (put-game g(draw ~, updated now.bowl))
    :_  state
    :~  (send them [%decline-draw id.act])
        car
    ==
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
  =/  them  (need (ship-color g who))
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
--
