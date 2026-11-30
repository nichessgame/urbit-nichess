::  nichess: types for peer-to-peer Nichess games
::
::  The agent only passes messages between ships and stores games. It does
::  not know the rules of Nichess: move legality and game-over detection
::  live in the frontend, which replays the move history with nichess-ts.
::
|%
::  $variant: which game is being played
::
::    Every challenge and game records its variant, so new versions of
::    Nichess can be added to this type later without migrating or
::    dropping existing games.
::
+$  variant  ?(%nichess-1)
::
+$  game-id  @ta
+$  color    ?(%white %black)
::  $square: board index, 0 is a1, 7 is h1, 63 is h8
::
+$  square   @ud
+$  move     [src=square dst=square]
::  $player: who plays one side of a game
::
::    A ship, or in a link game, whoever has the game's link. The link
::    carries .key, a secret that lets its holder play that side without
::    being on Urbit, see $guest-action.
::
+$  player   $@(ship [%link key=@uv])
::  $reason: why a game ended
::
::    %resign: the loser resigned
::    %draw-agreed: a draw offer was accepted
::    %game-over: the rules ended the game (detected by the frontend)
::    %illegal-move: the loser sent a move that the rules don't allow
::
+$  reason   ?(%resign %draw-agreed %game-over %illegal-move)
+$  winner   ?(%white %black %draw)
::  A game ended by the host has no winner.
+$  result   [winner=?(%none winner) reason=?(%host-ended reason) at=@da]
::  $outcome: a result reported by the frontend, before it gets a time
::
+$  outcome  [=winner =reason]
::  $draw-offer: a pending draw offer
::
::    .moves is the number of moves made when the offer was sent. The offer
::    lapses as soon as the other player makes a move.
::
+$  draw-offer  [by=player moves=@ud]
::
+$  game
  $:  id=game-id
      =variant
      white=player
      black=player
      moves=(list move)
      draw=(unit draw-offer)
      result=(unit result)
      started=@da
      updated=@da
  ==
::  $challenge: a game request that hasn't been answered yet
::
::    .color is the challenger's color. .accepting is set on the
::    challenged ship while its acceptance is on the way to the
::    challenger, the game starts when the challenger acknowledges it.
::
+$  challenge
  $:  id=game-id
      =variant
      challenger=ship
      challenged=ship
      =color
      sent=@da
      accepting=?
  ==
::  $color-choice: the challenger's color, %random is resolved on send
::
+$  color-choice  ?(%white %black %random)
::  $action: frontend to own agent (mark %nichess-action)
::
::    %invite starts a link game. With %one guest, we play .color against
::    whoever has the link. With %two, each side has its own link and we
::    don't play, .color is ignored.
::
+$  action
  $%  [%challenge who=ship =variant color=color-choice]
      [%invite =variant color=color-choice guests=?(%one %two)]
      [%accept id=game-id]
      [%decline id=game-id]
      [%cancel id=game-id]
      [%move id=game-id =move]
      [%resign id=game-id]
      [%end-guest-game id=game-id]
      [%offer-draw id=game-id]
      [%accept-draw id=game-id]
      [%decline-draw id=game-id]
      [%end id=game-id =outcome]
  ==
::  $guest-action: the link side of a link game (mark %nichess-guest)
::
::    Sent from the guest page at /nichess/play by anyone, usually through
::    an Eyre guest session. Only .key decides whether it's accepted, not
::    the sender. A guest page's %end, a result decided by the rules, only
::    counts in games between two guests once both guests report it. Our
::    frontend reports results too, as for other games.
::
+$  guest-action
  $:  id=game-id
      key=@uv
      $=  act
      $%  [%move =move]
          [%resign ~]
          [%offer-draw ~]
          [%accept-draw ~]
          [%decline-draw ~]
          [%end =outcome]
      ==
  ==
::  $peer: agent to agent across ships (mark %nichess-peer)
::
::    In %challenge, .color is the challenger's color. In %move, .num is
::    the index of the move in the game, which must match the receiver's
::    move count.
::
::    Results decided by the rules (%game-over and %illegal-move) are not
::    sent: each player's frontend replays the moves and records them with
::    an %end action, so a player can't hand their opponent a result.
::
+$  peer
  $%  [%challenge id=game-id =variant =color]
      [%accept id=game-id]
      [%decline id=game-id]
      [%cancel id=game-id]
      [%move id=game-id num=@ud =move]
      [%resign id=game-id]
      [%offer-draw id=game-id moves=@ud]
      [%accept-draw id=game-id]
      [%decline-draw id=game-id]
  ==
::  $update: agent to frontend on /updates (mark %nichess-update)
::
::    %game carries the whole game after every change, which keeps the
::    frontend simple and is small since a move is two numbers. The guest
::    page of a link game gets %game updates on /guest/[id]/[key].
::
+$  update
  $%  [%game =game]
      [%challenge =challenge]
      [%challenge-gone id=game-id why=?(%accepted %declined %cancelled %failed)]
  ==
--
