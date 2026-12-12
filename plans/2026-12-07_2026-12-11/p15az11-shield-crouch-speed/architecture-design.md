# P15az.11: crouched movement speed floor (design)

## Finding
`PM_Duck` (`game_shared/playermove.cpp`) multiplies the command by 0.333 while `FL_DUCKING`. `PM_CheckParamters` has already clipped the command to `pmove->maxspeed`, so the crouched top speed is `maxspeed x 0.333`. The ballistic shield (8 kg, `tf_speed::kPenaltyPerKg` 3.746) gives maxspeed 117.5, crouched 39.1 u/s; empty-handed 147.5 -> 49.1 u/s.

## Decision (human on the request: a minimum crouched speed that the shield reaches)
- `tf_speed::kCrouchFactor` = 0.333 (the HL `PLAYER_DUCKING_MULTIPLIER`, was a literal in PM_Duck); `tf_npc_player::kCrouchFactor` takes the same constant.
- `tf_speed::kMinCrouchSpeed` = `kBaseMaxSpeed` x `kCrouchFactor` = 49.1175 u/s (1.25 m/s), the empty-handed crouch run.
- `tf_speed::CrouchMoveScale( maxspeed )`: the factor PM_Duck applies = `max( kCrouchFactor, kMinCrouchSpeed / maxspeed )`, never above 1. maxspeed <= 0 (no limit), NaN, or a frozen speed (`IsFrozenSpeed`) -> the plain `kCrouchFactor`.
- The crouched top speed is therefore `max( maxspeed x 0.333, 49.1 )`, never above maxspeed. Every weapon load is at most `kBaseMaxSpeed`, so every loaded crouch-run is now 49.1 u/s (the shield, the AWP, the knife): the penalty never makes a crouched player slower than the empty-handed one.
- The walk key (a command of 68.75 clipped to maxspeed) scales by the same factor, so it stays proportional (shield 28.7 u/s, empty-handed 22.9).
- Pure function in shared code called from shared pmove: the server, the client prediction, SP, MP and bots (the same pmove) agree. No engine change, no new wire data.

## Out of scope
Player-model NPCs keep `CrouchSpeed( run ) = run x kCrouchFactor` (the value is unchanged).
