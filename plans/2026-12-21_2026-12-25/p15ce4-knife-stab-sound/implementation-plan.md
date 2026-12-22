# P15ce.4: The knife stab plays the swing sound: implementation plan

Developer, 2026-12-22. Design APPROVED (Q4.1 as designed), plans pre-approved by the human: straight into implementation.
Fork branch `tf/p15ce4-knife-stab-sound` from `tf-base-322`; hl branch `features/p15ce4-knife-stab-sound`.

## Changes (fork `redplane/PrimeXT`)

- `game_shared/weapons/tf_melee_weapon.cpp`: `StartThrust` (server only) calls `tf_player_melee::StabSwing` after the third-person attack animation.
- `server/tf_player_melee.{h,cpp}`: `StabSwing( pl, d, weaponCode )`: the slash whoosh (`PickOne( d.slashSound, 2 )`, `CHAN_WEAPON`, volume 1, `ATTN_NORM`, pitch 94 + 0..15), `tf_killcam_server::OnShot` as `Slash` does, log `TFMELEE stab swing p= w= bot=`; test build: swing counter and times (`StabSwingTotal`, `StabSwingTime`, reset with `ResetStabRecords`).
- `server/tf_melee_test.cpp` (test build): stage `stabswings <n>`.
- `TACTICAL_FORCE.md`: knife stab section.
- No weapon, FGD, catalogue, cvar, env var or database change. The signature has a third argument (the weapon code for the log line) compared with the design's contract.

## Tests

`tf_test_melee <client#> stabswings <n>` after `stabreset`: n swings, one stab result per swing, each swing logged before its result. Cases: a stab at nothing, a stab into an NPC (SP) / a bot (MP), two stabs in a row, and a slash unchanged (no swing).

## Existing tests touched

None.

## Result (2026-12-22)

- SP (`tf_breaktest`): stab at nothing 1 swing + miss, stab into an NPC 1 swing + flesh (damage 50 as the formula), two stabs 2 swings, a slash makes 0 swings: all ok (`evidence/sp-engine.log`, `ce4sp.cfg`).
- MP (listen server with a bot): stab at nothing and stab into a bot: 1 swing each, before the result line, the hit also logs its flesh damage (`evidence/mp-engine.log`, `ce4mp.cfg`).
- The sound itself is for the human to judge in game (no audio capture in an agent run); the evidence is the one `StabSwing` call per stab.
- Real-build smoke: SP logcheck OK, MP with 3 bots no `Host_Error`.
