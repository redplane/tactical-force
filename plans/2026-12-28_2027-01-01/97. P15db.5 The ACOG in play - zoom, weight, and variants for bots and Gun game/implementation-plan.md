# Implementation plan - 97. P15db.5 The ACOG in play (F78)

Approved on the human's behalf within `weapon-variants-p15db/goal.md` and `architecture-design.md` (V9, V10, V17, V18, R1-R6). Repos: PrimeXT `tf/p15db5-acog-play` (base `tf-base-504`, `origin/master` `099888c9`), then the hl gitlink bump with this plan and the evidence. P15dc.1 (the kept gun, order Sequential) is already merged, so this task also adds "a kept gun keeps its variant" (R6).

## Changes (PrimeXT)

Zoom and weight (the ACOG = the AUG A3's scope, exactly, by construction)
- `game_shared/weapons/tf_weapon_attach_ids.{h,cpp}`: `ScopeLikeWeaponId( Acog ) = WEAPON_AUGA3`.
- `game_shared/weapons/tf_scope.{h,cpp}`: `ScopeFor( weaponId, item )`, `AccuracyModeFor`.
- `game_shared/weapons/tf_scoped_weapon.{h,cpp}`: the zoom operations as free functions `tf_scope_zoom::{IsZoomed, Log, Toggle, Drop}` (the `TFSCOPE` lines and the event unchanged); `CScopedWeaponContext::SecondaryAttack` calls `Toggle` (no behaviour change; `scope_selftest` unchanged). Deviation from the design text: the holster / reload drops of `CScopedWeaponContext` keep their own code (they also clear `m_fResumeZoom`); only the toggle is shared, and the mounted scope uses `Drop`.
- `game_shared/weapons/tf_gun_weapon.{h,cpp}`: `MountedScope`, `IsMountZoomed`, `MountedScopeSecondary`, `DropMountZoom` (holster start, holster, reload start), `PrecacheMountZoom`, `AttachmentWeightKg`, `ExtraSpeedPenalty`, `IsAimingScoped`.
- `game_shared/weapon_context.h`: `virtual AttachmentWeightKg()`; `GetSpeedPenalty()` = `PenaltyFromWeight( WeightKg() + AttachmentWeightKg()) + ExtraSpeedPenalty()`.
- `game_shared/weapons/tf_attach_zoom.{h,cpp}` (new, pure): `ZoomedExtraPenalty( item )` (the AUG A3's zoomed extra, 0 today).
- The six guns (`mp5 mp7 tmp galil m4a1 sg552` .h/.cpp): `SecondaryAttack() { MountedScopeSecondary(); }`, `PrecacheMountZoom()` in the constructors.
- `server/tf_attach_server.cpp`: precaches the AUG A3's zoom sound with the attachment models; `server/player.cpp`: the `TFSPEED` zoomed flag for a mounted scope.
- Client readers take the item in hand: `client/hud_sniper_scope.cpp`, `client/hud_crosshair.cpp`, `client/events/scope_zoom_event.cpp` (`iparam2` = item code), `client/tf_killcam_client.{h,cpp}` + `game_shared/tf_killcam.{h,cpp}` (`ReplayScoped( id, fov, item )`, `ReplayZoom::attach`).
- Prediction (AC4): the owner's client runs the same `SecondaryAttack` on its predicted gun (the item is in `weapon_data_t` since task 96); the server's FOV wins as for the AUG A3. A first-person spectator / kill cam sees exactly what the AUG A3 shows them (the same gates). The accuracy readers (`client/weapon_predicting_context.cpp`, `client/hud_spread_debug.cpp`) keep `AccuracyMode`: the AUG A3's row does not select the tier by zoom, so the result is identical (`AccuracyModeFor` is pinned equal by a self-test).

The pool, bots and Gun game
- `game_shared/tf_variant_pool.{h,cpp}` (new, pure): `Build`, `BuildFromTable`, `Draw`, `CountFor`, `ListText`.
- `server/tf_variant_pool_server.{h,cpp}` (new): the pool per multiplayer map load (`BeginMap` in `ServerActivate`, `EndMap` in `ServerDeactivate`), `DrawAndMount( pl, item, why, forced )`, `FindGiven`; logs `TFVARIANT pool|draw`.
- `server/bot/tf_bot_loadout_run.cpp`: a bot's primary and secondary draw (HK USP none). `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_ghost_run.cpp`: a gun with a mounted scope counts as scoped and takes the marksman zoom band rule (R5).
- `server/tf_gungame_server.cpp`: the draw per roll after `TF_GiveLoadoutItem`, `g_lastVar[slot]`, the kept gun comes back with its variant; the centre line through `tf_gungame_rules::RollTextWithVariant` ("New weapon: M4A1 (ACOG)").
- `game_shared/tf_gungame_rules.{h,cpp}`: `RollTextWithVariant`.
- CMake: `server/CMakeLists.txt`, `client/CMakeLists.txt`.

Test build only
- `client/tf_weapon_attach_selftest.cpp`: `TestAcogScopeRow`, `TestAcogZoomToggle`, `TestAcogWeight`, `TestPoolBuild`, `TestPoolDraw`, `TestGunGameLine`.
- `server/tf_attach_test.cpp`: stages `zoom`, `weight`, `pool`, `bots`, `roll` of `tf_test_attach`.
- One existing Gun game self-test line (`StageNotes`, "three queued rolls: one line") now builds its expected text with `RollTextWithVariant` and the player's variant, because the line of a rolled gun may now carry "(ACOG)"; its meaning is unchanged.

## Test cases
- Self-tests as named above (each of the six guns; plain gun unchanged; step-for-step equality with an AUG A3 context; weight 3.4 + 0.45 kg; zoomed extra equals the AUG A3's; pool from the table and a 7-row list; draw 0.0 / 0.49 / 0.5 / 0.99, HK USP, empty pool, single-gun pool, 10 000 seeded rolls 50 +/- 2 %; the Gun game line).
- `scope_selftest`, `tf_attach_selftest` (earlier tasks), `tf_gungame_selftest` and the other self-tests keep passing.
- Stages / evidence: `zoom` in SP and MP, `weight`, `pool` (after `changelevel`: a new pool and the `cleared` line), `bots` with a bot match, a Gun game roll with "(ACOG)" and a kept-gun respawn.

## Existing tests touched
One line of `tf_gungame_selftest` StageNotes (expected text, see above). Nothing else.

## Database, environment variables, FGD, version
None. No new weapon, no FGD change, `tf_version.h` unchanged, no client setting, no new cvar in the real game.

## PR plan
PrimeXT: `tf/p15db5-acog-play` -> `master`, merge, tag `tf-base-505` (503 and 504 exist). hl: `features/p15db5-acog-play` -> `main` with the gitlink bump, this folder and `evidence.md`.
