# P15az.6 implementation plan: the shield protects its holder

Task folder: `plans/2026-12-07_2026-12-11/p15az6-shield-protection/`. Design: `architecture-design.md` (READY; the human asked for the result without an approval stop, 2026-12-12).
Base: fork `tf-base-204` (P15az.5), hl main after PR #234.

## Branches

- Fork `redplane/PrimeXT`: `tf/p15az6-shield-protection` from `tf-base-204`, PR into `master`, merge, tag the next free `tf-base-N` after `git fetch --tags` and a rebase onto the newest tag (P15az.7 runs in parallel).
- hl: `features/p15az6-shield-protection` from main; gitlink bump, import row, plan, evidence; rebased onto the current hl main before the merge.

## Changes (fork `game/primext`)

New:
- `game_shared/weapons/tf_shield.{h,cpp}`: pure rule and geometry (`ReduceDamage`, `Box`, `BoxFromBone`, `SegmentHitsBox`, `Concat`, `FromOriginAngles`, `InvertRigid`, `TransformPoint`, `BoxCorner`, `Carry`, `Kind`, `HookReduces`, `HookKind`). Globbed into both DLLs.
- `game_shared/tf_weapon_data_parse.{h,cpp}`: `Parse`, `ParseGround`, `ParsePlayerCorrection` and their types, moved unchanged out of `client/tf_weapon_data.{h,cpp}` (D10). Added to the client and server CMake lists.
- `server/tf_shield_server.{h,cpp}`: the p_ model's `shield` bone, hitbox and pose (read once per map through a scratch entity and the engine's `pfnGetBonePosition`), the back row and the player-model correction (shared parsers), `BoxFor`, `InterceptBullet`, `FilterDamage`, `HitEffects`, `Log`, and in the test build `StartFrame` (the debug draw of the boxes).
- `server/tf_shield_test.cpp` (test build): `tf_test_shield` and the cvar `tf_dev_shield_draw`.

Changed:
- `server/tf_bullets.cpp`: after the engine trace, a shield on the path stops the bullet (falloff at the shield, reduction, spark and sound, residual damage to the holder through `TraceAttack` with the new `kHitShield` group; the original target is not hit).
- `server/player.cpp`: `TraceAttack` skips blood for `kHitShield`; `TakeDamage` calls the filter for `DMG_SLASH | DMG_CLUB | DMG_BLAST` (not bullets) and returns 0 (no pain, no punch) when the shield took it all.
- `game_shared/weapons/tf_ballistics.h`: `kHitShield = 8`.
- `game_shared/weapons/tf_shield_weapon.h`, `ballistic_shield.h`, `server/weapons/weapon_ballisticshield.cpp`: `HitSound()` (the shield's own ricochet, precached by its entity).
- `server/weapons.cpp` (`tf_shield_server::Reset()` at map start), `server/client.cpp` (`StartFrame` hook, test build), `server/game.cpp` (registers the test command), `server/CMakeLists.txt` (new files, rapidjson), `client/CMakeLists.txt`.
- `client/tf_weapon_data.{h,cpp}`: the moved parsers' declarations come from the new header (no behaviour change).
- `client/tf_shield_selftest.cpp`: the new self-tests (below).
- `TACTICAL_FORCE.md`: section "Shield protection (P15az.6)" with the explicit answer to the human's question (trace the p_ model or a hitbox on the player): trace the shield's own p_ model hitbox, posed where the client draws it; no hitbox is added to the player models.

## Changes (hl)

- `scripts/import-dev-assets.bat`: one plain row, CS `ric_metal-1.wav` (sha256 pinned) -> `sound\weapons\ballistic-shield\hit_ballistic-shield.wav`.
- Gitlink `game/primext` -> the new tag; this plan and the evidence under the task folder.
- No FGD change (no new weapon), no loadout, back or ground row change (P15az.5 rows are kept; the ground screenshots are retaken, the row is re-tuned only if visibly wrong).

## Test cases

Self-tests (`tf_shield_selftest`, test build, client DLL): `TestShieldReduce` (0, 79, 80 -> 0; 81 -> 1; 115 -> 35; 1000 -> 920; negatives; reduction read from the ballistic shield (80); hit sound; hit group 8), `TestShieldBox` (identity, rotated 90 deg, roll 30 and moved box; through the centre, 0.01 miss, starting inside, ending before, parallel inside / outside, zero length; translated off-centre hitbox; corners), `TestShieldMatrix` (yaw, pitch, roll, `Concat`, `InvertRigid`, `TransformPoint`), `TestShieldCarry` (dead, no shield, hand, back, names), `TestShieldHook` (slash, club, blast reduced; bullet, bullet|blast, fall, drown, burn, generic, 0 not).

Server test (`tf_test_shield`, SP and MP): front-pistol (0), front-awp (falloff - 80), side-awp (full), behind-held (full), behind-back pistol and AWP (reduced), knife slash front (0) and from the side and behind-held (full), blast front (reduced) and behind-held (full), dropped shield (no box), NPC bullets in SP, zombie claws; a real-build smoke run (SP and MP).

## Existing tests touched

None. The client parser tests call the same functions, now declared in `tf_weapon_data_parse.h`, which `client/tf_weapon_data.h` includes (no test file changes).

## Database / env

No database, no environment variables. Cvar (test build only): `tf_dev_shield_draw`.

## Known limitation (recorded in the PR)

The shooter's own client may draw its predicted impact behind a shield; the server's spark and sound are on the shield (design D11).

---

# Result (2026-12-12)

Fork PR https://github.com/redplane/PrimeXT/pull/207 (merged, merge commit `34ac6e65`, tag **`tf-base-206`**, rebased onto `tf-base-205` first). hl PR: see the PR list of `features/p15az6-shield-protection`.

## Deviations from the design (decided by the developer, no human decision needed)

- **The pose.** The design said "the same skeleton the engine uses for the player's hitboxes". The first debug-draw screenshots showed the box 10 u off and turned 90 degrees from the drawn shield: the engine's `pfnGetBonePosition` poses the single `sequence` only; the client draws the upper sequence plus the gait sequence on the gait bones (the pelvis comes from the gait). The server now poses the player like the renderer (`PosePlayer` in `server/tf_shield_server.cpp`: `CStudioBoneSetup`, `tf_gait::BuildGaitWeights`, pose parameters, entity matrix). `tf_dev_shield_cl 1` (client, test build) prints the drawn shield bone for comparison: server (20.7 -5.1 10.5) forward (-0.25 0.97 -0.02), client (20.8 -5.2 10.4) forward (-0.24 0.97 -0.02).
- **The CS shield hitbox of the player model.** `terror.mdl` / `sas.mdl` carry the Counter-Strike shield hitbox (index 21, hit group 8); the stock engine traces it unless `pev->gamestate == 1`, so it sat in front of the left arm of every player and stopped bullets before the carried shield's box. `CBasePlayer::PreThink` sets `gamestate = 1`. (Answer to the human's question stays: the p_ model's own hitbox, no hitbox added to a player model; the existing CS one is simply switched off.)
- `LoadForMap()` of the design is lazy: the p_ model data is read at the first shot after `tf_shield_server::Reset()` (called by `W_Precache`).
- The `npc` / `zombie` stages of `tf_test_shield` use the existing `tf_dev_npc_spawn` instead (placement rules of P14); the test command gained `knife` (the real `tf_player_melee::Slash` of a bot), `tele`, `where`, `fov`, `ground`, `clear`, `nobox`, `dropped`.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, own dist, `TF_LOADOUT_DIR` = `.tools\loadout`, 1600x900; `evidence/`)

- `log-selftests-summary.txt`: 29 self-test suites, 0 failed (`tf_shield_selftest` 79 passed, was 45).
- `log-mp-stages.txt` (MP `de_dust2_cz +maxplayers 4`): 25 stages ok. Held: pistol (USP 26 at 498 u) -> 0, AWP 113 -> 33, side AWP 142 (x1.25 stomach, full), behind AWP full, front-at-body AWP full (arm 114), slash 35 -> 0, blast stopped (reduced), side / behind slash full 35, blast behind full. Back: pistol 32 -> 0, AWP 114 -> 34, front AWP full, left AWP full, slash behind 0, blast behind reduced, front slash full, dropped shield no box.
- `log-mp-real-knife-and-bot-fire.txt`: the real knife slash of a bot (49 on a human): at the held box -> 0, from the side / behind-held -> 49, at the back box -> 0, from the front of the back carrier -> 49; and the bot's own XM1014 pellets on the back shield, each 12 -> 0 (per pellet).
- `log-sp-stages-and-npc.txt` (SP `de_dust2_cz`): the same stages (24 ok) and **NPC AWP bullets on the held shield: 114 -> 34, `attacker=10(npc_blackops)`**; `log-sp-zombie-claws.txt`: zombie claws 15 / 65 -> 0.
- Screenshots (test build, third person, 1600x900; the first two sheets show the box drawn above the plain model): `debug-draw-held-box-front-side-behind-over-plain.jpg` (yellow), `debug-draw-back-box-behind-sides-front-over-plain.jpg` (blue), `hit-spark-awp-on-held-shield.jpg` (the spark on the shield, the TFSHIELD and test lines in the overlay). Every one checked by eye: the box sits on the drawn panel, held and on the back, from the front, side and behind.
- **Ground screenshots retaken** (`ground-open-floor-close-standing-close-side-other-end.jpg`): the shield lying on open floor in the corridor of `de_dust2_cz`, a standing view 160 u away, a close standing view and a close side view (fov 45, crouched); the shield lies flat on the floor, grip side up, window visible, not sunk and not hanging. Judged not visibly wrong: **the P15az.5 ground row is unchanged**.
- `real-build-smoke-sp.txt`, `real-build-smoke-mp.txt` (`scripts\build-game.bat x64`, `TF_EXPECT_KIND=game`): SP and a listen server with two bots: `give weapon_ballisticshield`, `use`, about 20 s of play, no `Host_Error` / `Sys_Error`, `tf_test_shield` and `tf_dev_shield_draw` are unknown commands, the `TFSHIELD model=... box=ok` line appears when a bullet passes the holder. Honest limit: in the real build no bot shot hit the shield box within the run (the real build has no probe command), so a stopped hit is evidenced in the test build only; the code path is the same in both builds.
- `cfg/`: the console scripts of the runs.

## Open

- The shooter's own client may still draw its predicted impact behind a shield (D11, not changed).
- An explosion that trace-hits a player's head keeps the existing x4 head multiplier of `CBasePlayer::TraceAttack` before the shield's reduction (the M61 blast "before" numbers in the logs show it); not changed here.
- Bots never carry a shield (P15az.5 D12), so a bot as a holder is untested; bots' bullets against a human holder are.
