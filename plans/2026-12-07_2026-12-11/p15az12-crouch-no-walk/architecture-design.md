# P15az.12: no walk while crouched (design)

## Finding
The client's walk key (`client/input.cpp`) multiplies the command by `cl_movespeedkey` (0.171875) before pmove: 400 x 0.171875 = 68.75. `PM_Duck` then scales a crouched command by `CrouchMoveScale( maxspeed )` (0.333 empty-handed, 0.418 with the shield), giving a wish speed of 22.9 to 28.7 u/s, which friction beats (measured 2.3 to 2.8 u/s, P15az.11). There is no walk button in `cmd.buttons` (no IN_SPEED), so pmove sees only the magnitude.

## Decision
- `tf_speed::CrouchCommandScale( maxspeed, inputMagnitude )` (pure, `game_shared/weapons/tf_speed.{h,cpp}`): the factor for the horizontal command. With a valid maxspeed (> 0, finite, not a frozen speed) and an input > 0: the crouch top speed is `maxspeed x CrouchMoveScale( maxspeed )` (49.1 u/s); an input of at least `kCrouchFullInput` (0.95) x the walk (`min( kMinMaxSpeed, maxspeed )`) gives the top speed, a smaller (partial analog) input gives the same share of it; the factor is `target / input`, so the direction is kept. Anything else (frozen, maxspeed 0 / negative / NaN / inf, no or NaN input) returns the plain `CrouchMoveScale`, so those cases are unchanged.
- `PM_Duck` (shared pmove): forward and side move use `CrouchCommandScale( maxspeed, |forward, side| )`; upmove keeps `CrouchMoveScale`. The server, client prediction, SP, MP and bots (the same pmove, whatever command they set, even an unclipped 400) agree. No engine change, no new wire data.
- Out of scope: player-model NPCs have no walk key; their crouch speed (`CrouchSpeed( run )`) is unchanged.
