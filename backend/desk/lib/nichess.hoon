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
::  +player-color: .who's color in .game, if .who plays in it
::
++  player-color
  |=  [=game who=player]
  ^-  (unit color)
  ?:  =(who white.game)  `%white
  ?:  =(who black.game)  `%black
  ~
::
++  color-player
  |=  [=game c=color]
  ^-  player
  ?:(?=(%white c) white.game black.game)
::
++  opponent
  |=  [=game our=ship]
  ^-  player
  ?:(=(our white.game) black.game white.game)
::  +link: the color and key of the link side, if .game is a link game
::
++  link
  |=  =game
  ^-  (unit [=color key=@uv])
  ?^  white.game  `[%white key.white.game]
  ?^  black.game  `[%black key.black.game]
  ~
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
  ::  +player: a ship, or null for the link side of a link game
  ::
  ++  player
    |=  p=^player
    ^-  json
    ?^  p  ~
    (ship p)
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
        white+(player white.g)
        black+(player black.g)
        link+(link g)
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
  ::  +link: the link side's color and key, null if not a link game
  ::
  ++  link
    |=  g=^game
    ^-  json
    =/  l  (^link g)
    ?~  l  ~
    (pairs color+s+color.u.l key+s+(scot %uv key.u.l) ~)
  ::
  ++  draw-offer
    |=  d=^draw-offer
    ^-  json
    (pairs by+(player by.d) moves+(numb moves.d) ~)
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
        invite+(ot variant+variant color+color-choice ~)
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
  ::  +guest-action: from the guest page of a link game
  ::
  ::    {"id": "0v...", "key": "0v...", "action": {"move": {"src": 12, "dst": 28}}},
  ::    or "action": {"resign": null}, and so on.
  ::
  ++  guest-action
    |=  jon=json
    ^-  ^guest-action
    %.  jon
    %-  ot
    :~  id+so
        key+(se %uv)
        :-  %action
        %-  of
        :~  move+(ot src+ni dst+ni ~)
            resign+ul
            offer-draw+ul
            accept-draw+ul
            decline-draw+ul
        ==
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
