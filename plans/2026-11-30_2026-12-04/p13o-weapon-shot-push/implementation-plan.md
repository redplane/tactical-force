# P13o implementation plan: a shot pushes a weapon lying on the ground

Status: PLAN ONLY, waiting for the human's approval. Design: `architecture-design.md` (approved with Q1 to Q8 at their defaults).

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p13o-weapon-shot-push` from `tf-base-64` (`58097b7`, equals fork `master`), built in a **separate
  worktree** (`.tools\p13o\fork`, not the shared `game/primext` checkout). PR into `master`, merge, tag `tf-base-65`.
- `hl`: branch `features/p13o-weapon-shot-push` from `main` (`dd77c7f`): gitlink bump to `tf-base-65`, this folder (plan, `evidence/`),
  one P13o line in `plans/2026-11-30_2026-12-04/architecture.md`. Not stacked (P13o depends on nothing unmerged).
- Build in the worktree's own build dir under `.tools\p13o`. I will not copy DLLs into `dist\x64` until I have checked that the back-weapon
  session is not running from it; the smoke runs use a private install under `.tools\p13o` (as the `.tools\p13n` runs did).

## Changes (fork `game/primext`, all paths relative to it)
- NEW `game_shared/weapons/tf_item_push.h/.cpp`: the pure module of design 4.1 (clamps, `ShotBox`, `SegmentHitsBox`, `PushSpeed`,
  `PushVector`, `CombineVelocity`, `LateralOffset`, `SpinFor`, `FrictionStep`, `SlideDistance`, `WallResponse`, accumulator,
  `Resolve`, `SlideState`, constants of 6.1). Picked up by the existing GLOB in both DLLs.
- NEW `server/tf_item_push_server.h/.cpp`: `ShotScan` (Begin / TestPellet / Apply), `ApplyPush`, and the `TF_DEV_TESTS` helper for the
  dev command. `server/CMakeLists.txt`: add `"tf_item_push_server.cpp"` beside `tf_radar.cpp`.
- `server/server_weapon_layer_impl.cpp` (`FireBullets`, line 138): `ShotScan scan; scan.Begin( player );` before the loop,
  `scan.TestPellet(...)` after each trace (hit or miss), `scan.Apply()` after `ApplyMultiDamage`. Bullet, damage, sound, decal unchanged.
- `server/physic.cpp`: new `static SV_Physics_TFItemSlide` and the branch in `SV_Physics_Toss` (before the "at rest" return).
- `server/cbase.h`: `virtual tf_item_push::SlideState *TF_ShotPushState()` returning nullptr.
- `server/weapons.h` (`CWeaponBox`) and `server/entities/armoury_entity.h` (`CArmoury`): `m_tfSlide` member (not saved) + override.
- `server/game.cpp` / `server/game.h`: cvars `tf_item_push`, `tf_item_push_scale`, `tf_item_push_maxspeed` (`FCVAR_SERVER`), registered
  beside `tf_weapon_staytime`, externs in `game.h`.
- `server/world.cpp`: `PRECACHE_SOUND` of `debris/metal6.wav` and `items/weapondrop1.wav` beside `items/gunpickup2.wav`.
- `server/client.cpp`: `tf_dev_itempush <speed> [yawDeg]` branch in the `TF_DEV_TESTS` block (see drift 4).
- `client/tf_weapons_selftest.cpp`: `TestItemPush()` after `TestNetExtraRoundTrip()` (call site near line 2409).
- `TACTICAL_FORCE.md`: "Shot push (P13o)" section (behaviour, cvars, constants, dev command, log tags).

## Changes (hl)
- `game/primext` gitlink to `tf-base-65`; this folder; sprint `architecture.md` P13o line.
- No FGD change (no new weapon), no `data/weapons/*.json` (no Primary weapon), no sustained-accuracy row. No README change (no script).

## Test cases (`TestItemPush`, `tf_weapons_selftest`, `TF_DEV_TESTS`)
Exactly the table of design 5.1, one group per function: `ClampScale` / `ClampMaxSpeed` (NaN, negative, 0, default, above max, max);
`ShotBox`; `SegmentHitsBox` (straight hit, start inside, miss beside, miss above, ends short, parallel in and out, zero length, downward
shot into the footprint); `PushSpeed` (below, at, above cap, damage 0 and negative, scale 0, max 0); `PushVector` (horizontal, 45 deg
down, straight down, z 0); `CombineVelocity` (adds, clamps, opposite slows, z dropped, max 0); `LateralOffset` / `SpinFor` (centre, left,
right, clamp, speed 0); `FrictionStep` (above and below stop speed, to zero, dt 0); `SlideDistance` (both branches, joint, 42.5 u at the
default, discrete simulation at dt 0.01 and 0.05 within 10 % for 50, 85, 200 u/s); `WallResponse` (head-on, 45 deg, parallel);
`AddPellet` / `Resolve` (6 pellets one entry, two items two entries, full table rejects the ninth, mixed directions); defaults table
(ten TF bullets within +-0.5 u of 6.2, none above `SlideDistance( kMaxSpeed )`).
Branches of the server glue and the physics branch that the self-test cannot reach (no server in the self-test) are covered by the in-game
checks of design 5.2 (items 1 to 8), logged under `evidence/`, plus the dev command `tf_dev_itempush` for the slide measurements.

## Existing tests touched
None.

## Database impact / environment variables
None. New server cvars only (listed above); no `.env` or README table entry.

## Drift found against `tf-base-64` (design written against `tf-base-59`)
1. Only line numbers moved: `SV_Physics_Toss` is `physic.cpp:1953` (design 1952), `FireBullets` still `:138`, `CWeaponBox` in `weapons.h:239`,
   `CWeaponBox::Spawn` `weapons.cpp:1069`, `TF_DropWeaponInBox` `player.cpp:~4985` (design 4954). No contract is affected.
2. P13l/P13m/P13n touch no file of this task (data files, back weapon draw, `delta.lst`); no conflict. `TestNetExtraRoundTrip` is still the
   anchor; P13n's four tests sit after `TestBackModelDelta`, so `TestItemPush` goes after `TestNetExtraRoundTrip` as designed.
3. PrimeXT physics uses accessors, not `pev->velocity`: `GetAbsVelocity / SetAbsVelocity`, `SetLocalAvelocity`, `SetGroundEntity /
   ClearGroundEntity`. The design's "velocity / avelocity" is implemented through these. Also, `SV_Physics_Toss` clears `FL_ONGROUND` at its
   top when the ground entity is NULL, so the slide must keep the ground entity set (the design's ground probe does; the armoury gets its
   ground entity when it lands from its BSP origin, there is no `DROP_TO_FLOOR`).
4. The dev commands live in `server/client.cpp` `ClientCommand` (`tf_dev_armoury`, `tf_dev_trigger`, requires `sv_cheats 1`), not in
   `game.cpp`; `tf_dev_itempush` goes there, not as a registered server command as design 4.4 words it. Behaviour is as designed.
5. The sprint `architecture.md` now has P13n and no P13o line; I add the line in this PR (the design said to wait for the other session; that
   session's P13n has merged).

## Questions
- None blocking. One wording point for the human: 4.4 says the dev command is a "server command"; I will implement it as a `ClientCommand`
  (needs the calling player, like `tf_dev_armoury`). Say if you want a different form.


## Implementation results (2026-11-30)
Fork PR redplane/PrimeXT#66 merged, tag `tf-base-65` (`280c554`). hl PR bumps the gitlink.

Deviations from the plan and design (all small):
- The pure module uses its own plain `tf_item_push::Vec3` (no engine `Vector`; no other pure module in `game_shared/weapons` uses it).
  `ShotScan::TestPellet` lost its unused `distance` parameter (the segment length gives the distance).
- The cvar variable is `tf_item_push_on` (the cvar name stays `tf_item_push`): `tf_item_push` is the namespace.
- Added a dev command `tf_dev_itemaim` (look at the nearest pushable weapon, so a scripted shot hits it) and the log tags `TFPUSH bump`,
  `TFPUSH fall`, `TFPUSH dev aim`. `ApplyPush` restarts the slide record for an item that was at rest.
- `TestItemPush` has 36 checks (tf_weapons_selftest 671 passed, 0 failed; accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380, player_anim 126, all 0 failed).

Checks (logs in `evidence/`, builds and runs in a private install `.tools\p13o`, `distd` untouched):
- 5.2 item 1, shots at an armoury, horizontal factor about 0.7 (a shot from standing comes in about 45 degrees down): USP 32 damage, push 58 u/s, slid 6.8 u; Colt Python 52, 98 u/s, 16.4 u; AWP 114, 160 u/s, 31.1 u; P90 20, 41 u/s, 3.3 u; M3 6 pellets 90, 167 u/s, 32.8 u (`p13o_sp.txt`). All match `SlideDistance`.
- Item 2, `tf_dev_itempush`: 200 u/s slid 40.8 u (predicted 42.5) at 100 fps and 36.8 u at 30 fps (-13 %); 85 u/s slid 13.2 u (13.75) at 100 fps and 11.9 u at 30 fps (-14 %) (`p13o_b.txt`).
- Item 3, wall: bump logged once, the item stops at the wall (`p13o_c.txt`). Ledge: NOT exercised in game (no reachable ledge near the spawn on fy_dust_c11 without a teleport command); the fall branch (`TFPUSH fall`, ground probe) is covered by reading only.
- Item 4: an item pushed at rest was picked up by walking over it (`TFARMOURY take`); a box thrown by the drop still stops on landing. Pushing while sliding and a hidden armoury were not isolated cleanly (stray items in the map were nearer); the code skips `EF_NODRAW`/`SOLID_NOT`.
- Item 5, listen server with a second client (`mpA.txt`, `mpB.txt`): the client connected, saw the first player and the dropped weapons in screenshots, no errors; a pushed dropped weapon still expired (`TFDROP box expired`, staytime 20). The slide interpolation was not measured, only seen as the engine interpolates `MOVETYPE_TOSS`.
- Item 6: `tf_item_push 0` and `tf_item_push_maxspeed 0`: aimed shots produce no `TFPUSH hit` (`p13o_b.txt`).
- Item 7: sustained USP fire with `tf_item_push_scale 10`: logged speeds 146 to 189 u/s, never above 200 (`p13o_c.txt`); the cap itself is a self-test.
- Item 8: no `Host_Error` in any log; clean x64 dev (`TF_DEV_TESTS`) and release builds; the release build boots and reports `tf_item_push` 1.
- Screenshots (about 1 MB each) are not committed (project rule); they are under `.tools\p13ounA	actical-force\scrshots`.
