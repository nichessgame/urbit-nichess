::  nichess: helpers and JSON conversion for %nichess
::
/-  *nichess
|%
::  +turn-color: color of the player who makes move number .num
::
++  turn-color
  |=  num=@ud
  ^-  color
  ?:(=(0 (mod num 2)) %white %black)
::
++  other-color
  |=  c=color
  ^-  color
  ?:(?=(%white c) %black %white)
::  +ship-color: .who's color in .game, if .who plays in it
::
++  ship-color
  |=  [=game who=ship]
  ^-  (unit color)
  ?:  =(who white.game)  `%white
  ?:  =(who black.game)  `%black
  ~
::
++  color-ship
  |=  [=game c=color]
  ^-  ship
  ?:(?=(%white c) white.game black.game)
::
++  opponent
  |=  [=game our=ship]
  ^-  ship
  ?:(=(our white.game) black.game white.game)
::  +moved-since: has .c made a move at or after move number .num?
::
++  moved-since
  |=  [=game c=color num=@ud]
  ^-  ?
  =/  len  (lent moves.game)
  ?:  (lte len num)  |
  ?|  (gte (sub len num) 2)
      =(c (turn-color num))
  ==
::  +peer-id: the game a $peer message is about
::
++  peer-id
  |=  p=peer
  ^-  game-id
  ?-  -.p
    ?(%accept %decline %cancel %resign %accept-draw %decline-draw)  id.p
    ?(%challenge %move %offer-draw)  id.p
  ==
::
++  valid-square
  |=  s=@ud
  (lth s 64)
::  +enjs: JSON for the frontend
::
++  enjs
  =,  enjs:format
  |%
  ::  +ship: ~sampel-palnet, unlike +ship:enjs:format which drops the ~
  ::
  ++  ship
    |=  who=@p
    ^-  json
    s+(scot %p who)
  ::
  ++  update
    |=  upd=^update
    ^-  json
    ?-  -.upd
      %game       (pairs type+s+'game' game+(game game.upd) ~)
      %challenge  (pairs type+s+'challenge' challenge+(challenge challenge.upd) ~)
    ::
        %challenge-gone
      (pairs type+s+'challenge-gone' id+s+id.upd why+s+why.upd ~)
    ==
  ::  +game: a whole game, including its moves
  ::
  ++  game
    |=  g=^game
    ^-  json
    %-  pairs
    :-  moves+a+(turn moves.g move)
    (game-fields g)
  ::  +summary: a game without its moves, for the game list
  ::
  ++  summary
    |=  g=^game
    ^-  json
    %-  pairs
    :-  ['moveCount' (numb (lent moves.g))]
    (game-fields g)
  ::
  ++  game-fields
    |=  g=^game
    ^-  (list [@t json])
    :~  id+s+id.g
        variant+s+variant.g
        white+(ship white.g)
        black+(ship black.g)
        draw+?~(draw.g ~ (draw-offer u.draw.g))
        result+?~(result.g ~ (result u.result.g))
        started+(time started.g)
        updated+(time updated.g)
    ==
  ::
  ++  move
    |=  m=^move
    ^-  json
    a+~[(numb src.m) (numb dst.m)]
  ::
  ++  draw-offer
    |=  d=^draw-offer
    ^-  json
    (pairs by+(ship by.d) moves+(numb moves.d) ~)
  ::
  ++  result
    |=  r=^result
    ^-  json
    (pairs winner+s+winner.r reason+s+reason.r at+(time at.r) ~)
  ::
  ++  challenge
    |=  c=^challenge
    ^-  json
    %-  pairs
    :~  id+s+id.c
        variant+s+variant.c
        challenger+(ship challenger.c)
        challenged+(ship challenged.c)
        color+s+color.c
        sent+(time sent.c)
        accepting+b+accepting.c
    ==
  ::
  ++  challenges
    |=  [incoming=(list ^challenge) outgoing=(list ^challenge)]
    ^-  json
    %-  pairs
    :~  incoming+a+(turn incoming challenge)
        outgoing+a+(turn outgoing challenge)
    ==
  --
::  +dejs: actions from the frontend
::
++  dejs
  =,  dejs:format
  |%
  ++  action
    |=  jon=json
    ^-  ^action
    %.  jon
    %-  of
    :~  challenge+(ot who+(se %p) variant+variant color+color-choice ~)
        accept+id
        decline+id
        cancel+id
        move+(ot id+so src+ni dst+ni ~)
        resign+id
        offer-draw+id
        accept-draw+id
        decline-draw+id
        end+(ot id+so outcome+outcome ~)
    ==
  ::
  ++  id  (ot id+so ~)
  ++  variant  (su (perk %nichess-1 ~))
  ++  color-choice  (su (perk %white %black %random ~))
  ::  +outcome: only results the rules decide can come from the frontend
  ::
  ++  outcome
    (ot winner+(su (perk %white %black %draw ~)) reason+(su (perk %game-over %illegal-move ~)) ~)
  --
--
