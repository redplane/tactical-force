# P15au.2: implementation plan (developer, 2026-12-10)

Task: `plans/2026-12-07_2026-12-11/p15au2-mp5/` (description.txt + architecture-design.md, both approved by the human). Phase: IMPLEMENTED (plan approved by the human 2026-12-10, with the changes of section 8).
The architecture design (`architecture-design.md`, sections 3 to 8) is the contract; this plan lists the exact work, the tests, and what needs the human.
Base: `main` 565ac93, `game/primext` at `tf-base-186` (P15au.1: `CBasePlayerGun`, `MakeBurst`, `BurstRounds()`, `TestGunBase`).

## 0. Needs the human's confirmation (existing self-tests that must change)

Each is a check that encodes an earlier decision or a count; none is edited just to go green. Non-routine ones first.

**A. Non-routine (they encode decisions D1 / D11 of the design):**

| # | File:line (today) | Today | After | Why |
|---|---|---|---|---|
| A1 | `client/tf_weapons_selftest.cpp:1123` | `Resolve( "mp5navy" ) == NULL && Resolve( "weapon_mp5navy" ) == NULL && Resolve( "mp5" ) == NULL` ("no mp5navy alias, OQ-M1") | `Resolve( "weapon_mp5navy" )`, `Resolve( "mp5" )` and `Resolve( "mp5navy" )` give the MP5 row, never the MP7's | the real MP5 now owns these names (OQ-M1 only said the MP7 must not take them) |
| A2 | `client/tf_weapons_selftest.cpp:1166-1172` | `Find( 0 )` -> `weapon_mp7`, csName "MP5 Navy", `At( 7 )` | `Find( 100 )` -> `weapon_mp7`, csName "MP7", `At( 7 )`; `Find( 0 )` -> the MP5 (in `TestMP5`); `Find( 1 ) == NULL` stays | D11: the MP7 moves to TF armoury item 100 |
| A3 | `client/tf_weapons_selftest.cpp:2553` | `Count() == 19 ... At( 7 ).item == 0 ...` | `Count() == 20 ... At( 7 ).item == 100 ...` | same (D11) and the appended MP5 row |

**B. Routine count pins (every new weapon edits them; I found these by grep, so a few more of the same kind may surface at the first test run; any non-count failure I stop and report instead of editing):**

| # | File:line | Change |
|---|---|---|
| B1 | `tf_weapons_selftest.cpp:943` | `tf_armoury::Count() == 19` -> `20` |
| B2 | `tf_trigger_selftest.cpp:225`, `:2413` | `tf_weapon_registry::Count() == 26` -> `27` |
| B3 | `tf_loadout_selftest.cpp:80`, `:294` | per slot 14 primaries -> 15; "All 20, Primary 14" -> "All 21, Primary 15" |
| B4 | `tf_bot_selftest.cpp:1029`, `:1044` | "14 primaries" -> 15; "Sub-machine gunner = MP7, P90, MAC-10" gains the MP5 |
| B5 | the "one context per registry weapon" lists: `TestChamberRule` (`tf_weapons_selftest.cpp:~2818`), `TestRateOfFireTable` (`:~2962`), `TestGunBase` (`:~2869`, P15au.1), `:2754` (P13m source), `:3854` (P14p empty), and any other with a count check | the `CMP5WeaponContext` joins each; `noChamber` stays 11; in `TestGunBase` the expected burst rounds table gets the MP5 = 2 and the guns count 18 -> 19 |
| B6 | `tf_weapon_anim_selftest.cpp` `TestMigratedModelsComplete` and its registry loops; `tf_player_anim_selftest.cpp:984-986` (per-weapon hold-extension rows, count check), `tf_npc_selftest.cpp:~951` | the MP5 row (`{ "mp5", "mp5" }`, reload fallback `MP5_RELOAD_TIME`) |
| B7 | `hud_panels_selftest.cpp` weapon-table checks (`MAX_WEAPON_POSITIONS >= 8 / 12`, position-in-range) | unchanged (the limit grows 16 -> 32, all `>=` checks stay true); one new check pins the MP5 at position 16 `< MAX_WEAPON_POSITIONS` |

Also for the human to know (no test change): on a retail CS map an item-0 armoury now gives the MP5, an MP7 armoury exists only with TF-FGD item 100 or `tf_dev_armoury 100` (D11 consequence); `MAX_WEAPON_POSITIONS` 16 -> 32 (client only; `ammo.cpp` arrays resize automatically, I will check every loop).

## 1. Setup

- Fresh worktree `D:\big-projects\hl-p15au2` (branch `features/p15au2-mp5` from `main`), submodules `--init --recursive --reference D:\big-projects\hl`; fork branch `tf/p15au2-mp5` from `tf-base-186`.
- Own dist: `scripts\build-game.bat x64 test` with `VCPKG_DEFAULT_BINARY_CACHE=D:\big-projects\hl\.tools\vcpkg-cache`; engine files (SDL2, filesystem_stdio, menu, ref_gl, xash.dll, xash3d.exe) copied once from the main dist (read only); dev assets: `scripts\import-dev-assets.bat` plus the missing p_awp / p_famas-g2 / p_c4 / ammo models copied no-clobber from the main install (so `TestP13p` passes). `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, 1600x900.
- Asset sources checked on this machine: `D:\big-projects\tactical-force\skins\build_mp5\{v_mp5.mdl, p_mp5.mdl}` present; `C:\Users\Techbank Software\Downloads\mp5package\sound\weapons\` holds `mp5-1.wav, mp5-2.wav, mp5_boltpull.wav, mp5_boltslap.wav, mp5_clipin.wav, mp5_clipout.wav, mp5_safety.wav`. The import reads them through `TF_MP5_PACKAGE_DIR` (default `%USERPROFILE%\Downloads\mp5package`); the draw sound is the CS `de_deploy.wav` (already pinned in the XM1014 block). First action in the work: run the import and verify the 10 files and the 2 skins land, with the MP7's `sound\weapons\mp5_clip*.wav` hashes unchanged.

## 2. Changes (exact files; contract = design section 3)

Fork `game/primext` (branch `tf/p15au2-mp5`, PR into `master`, tag `tf-base-187`):
- New: `game_shared/weapons/mp5.{h,cpp}` (`CMP5WeaponContext : CBasePlayerGun`, template `mp7` for numbers, `sg552` for burst, `MP5_BURST_DEF = MakeBurst( 0.075, 0.075, 0.55, 2 )`, `static_assert`s), `server/weapons/weapon_mp5navy.{h,cpp}`, `client/events/mp5_fire_event.{h,cpp}`.
- Edited: `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `client/ammohistory.h` (32), `game_shared/item_info.h` (`BULLET_PLAYER_9MM_MP5` appended), `game_shared/weapons/{tf_ballistics,tf_accuracy,tf_carry,tf_weapon_registry,tf_armoury,tf_occlusion,scout,mp7}.*`, `game_shared/tf_loadout_choice.cpp`, `game_shared/bot/tf_bot_loadout.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp` (comment), `TACTICAL_FORCE.md`, the self-test files of section 0 and 3. Weapon id `WEAPON_MP5NAVY 39`; the wire token `mp5navy`; delta.lst / net-field widths unchanged (id fits the 6-bit field).
- CMake: the GLOBs pick up the new `.cpp` files (verified in P15au.1); I will confirm for `server/weapons/` and `client/events/`.

hl repo (branch `features/p15au2-mp5`): `content/tactical-force/data/weapons/weapon_mp5navy.json` (back + ground rows), `content/tactical-force/sprites/weapon_mp5navy.txt`, `content/tactical-force/events/mp5.sc`, `content/tactical-force/tactical-force-cs.fgd` (armoury 0 -> `weapon_mp5navy (CS MP5 Navy) [TF]`, new last choice `100: weapon_mp7 [TF]`, header comment, `game_player_equip` label; **CRLF kept, edited with python, not sed**), `scripts/import-dev-assets.bat` (all-or-nothing MP5 block of 10 files with pinned SHA-256, `call :skin mp5`, totals updated), plan + evidence, gitlink bump. No database, no env var beyond the optional `TF_MP5_PACKAGE_DIR` (documented in the script header; the README has no env table for scripts, I will check and add a row only if one exists).

Back weapon rows: `weapon_mp5navy.json` `backWeapon` slot 0 and `ground`, started with `tf_dev_backweapon_start mp5` / `tf_dev_groundweapon_start mp5 save`, tuned with the `tf_dev_*` commands on the human's `p_mp5.mdl`.

## 3. Tests

New self-tests (test build): `TestMP5` (constants, registry row, `Resolve`, bullet row, carry, ammo, accuracy profile, `GetItemInfo` slot 0 / position 16 / clip 30 / weight 25, armoury `Find( 0 )`, `Find( 100 )`, `ModelFor`, `ArmouryMode`), `TestMP5Burst` (`BurstRounds() == 2`; Full-Auto <-> Burst never Semi; a pull in Burst fires exactly 2 rounds 0.075 s apart, next pull refused before 0.55 s; 1 round left ends the burst; sustained drop 2 points per burst; Full-Auto 0.075 s; reload 5 -> 31, 0 -> 30), `TestMigratedModelsComplete` row (11 named sequences of the installed `v_mp5.mdl`), plus the routine file-based tests that must pass with the new data file: `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry`, and the P15au.1 `TestGunBase` line. Every branch of the new code (dry click, Full-Auto, Burst start/continue/end-empty, reload with and without a round, armoury item 0 / 100 / 1, mode refusal during animation) is hit.

## 4. Evidence (`p15au2-mp5/evidence/`; test build, worktree dist; then the real build)

1. Import run log (10 sound/sprite files, 2 skins, MP7 hashes unchanged).
2. All `*_selftest` commands 0 failed, with the `TestMP5`, `TestMP5Burst`, `TestGunBase` lines.
3. SP `de_dust2_cz` (scratch profile with Primary `mp5navy`): draw_initial, Full-Auto held (`TFSHOT` every 0.075 s), T -> Burst, 3 pulls = 3 `TFBURST start left=1` and 6 rounds, T back; reload 31 / 30; drop with USP + knife carried selects the USP; pick up keeps the mode; first-person idle, a reload frame and third person screenshots.
4. MP `+maxplayers 4` with a second client and a bot: same sequence; second client's screenshot of the third-person model, the back weapon (MP5 holstered) and the dropped MP5; a bot of the SMG class given an MP5.
5. Armoury: item 0 gives the MP5 in Full-Auto (SP and MP), `tf_dev_armoury 100` the MP7, item 1 still removed; no `S_LoadSound` warning for `weapons/mp5/*`.
6. **Screenshots for the human** (tuned rows saved in `weapon_mp5navy.json`): back weapon, right side and behind-right, standing; ground, standing view and close side view (committed as small JPEGs, no Valve content beyond the screenshots the project already keeps).
7. Real-build smoke: SP and MP map load, spawn with the MP5, fire, no `Host_Error`.

## 5. Branch / PR plan

Fork PR -> `redplane/PrimeXT` `master`, tag `tf-base-187` (assuming no other tag meanwhile); hl PR `features/p15au2-mp5` -> `main` with the gitlink bump, content, plan, evidence. I merge my own PRs after the tests pass, only after the human has seen the screenshots and the back/ground rows are accepted (the design leaves them to his eye), unless told otherwise.

## 6. Risks / notes

- The Resolve change (A1) and the armoury renumbering (A2, A3, D11) are the only behavioural edits to existing weapons; the MP7 otherwise unchanged.
- `MAX_WEAPON_POSITIONS` 32 touches HUD loops in `ammo.cpp`; the HUD self-tests run in the evidence.
- A missing sound only warns (D12); draw / retract sounds are stand-ins the human may replace by naming files.
- Nothing from `skins` or the sound package is committed.

## 8. Results and changes made while implementing (2026-12-10)

**Human decisions during the work**
1. Registry naming rule: first decided as one named exception for `weapon_mp5navy` (code `mp5`); **superseded** by the human the same day: the asset code is **`mp5-navy`** (class `weapon_mp5navy`), so the rule "classname = weapon_ + code without hyphens" holds and the test is **unchanged** (no exception).
2. `hud_panels_selftest.cpp`: the Scout check `position 15 == MAX_WEAPON_POSITIONS - 1, the last cell` became `position 15 && position < MAX_WEAPON_POSITIONS` (message and comment changed), approved; consequence of the table going 16 -> 32.
3. The MP7's asset code `mp7` -> **`mp-7`** (class `weapon_mp7`; wire token `mp7` and the event `mp7` unchanged): models, sounds, sprites, `call :skin mp-7 mp7`; the MP7 behaves and sounds as before (evidence below). Baked in the MP7's v_ model, left untouched: `weapons/mp5_clipout.wav`, `mp5_clipin.wav`, `mp5_slideback.wav` (installed as before by the MP7 block).
4. The MP5's compiled v_ model asks for `weapons/mp5/mp5_<role>.wav`, so the six sounds (draw, retract, boltpull, boltrelease, clipout, clipin) stay in `sound/weapons/mp5/`; the fire sound and the dry-fire click are `mp5-navy` paths. The human may recompile the model with `weapons/mp5-navy/` paths.

**Existing self-tests changed (all human-approved or consequences of an approved decision)**: the A1-A3 items of section 0 (A1 now `Resolve( "weapon_mp5navy" )` and `Resolve( "mp5-navy" )` give the MP5 row, `Resolve( "mp5navy" )` and `Resolve( "mp5" )` give nothing); the count pins B1-B5; `TestGunBase` (19 guns, 3 burst guns, MP5 = 2); the Mode / ArmouryMode / last-shot expectation tables of `tf_trigger_selftest` (the MP5 added, `mp5Rows == 1`); the hold-extension rows; `TestNonMigratedUnchanged`; the catalogue literal `Count() == 21`; the MP7 code / asset-name checks (`FindByCode( "mp-7" )`, `Resolve( "MP-7" )`, `models/weapons/mp-7/...`, `weapons/mp-7/mp-7.wav`, `dryfire_mp-7.wav`, the NPC and anim code lists, the NPC spawner argument); `hud_panels_selftest` (Scout, item 2 above).

**Files** (beyond section 2): `game_shared/weapons/mp5.{h,cpp}`, `server/weapons/weapon_mp5navy.{h,cpp}`, `client/events/mp5_fire_event.{h,cpp}`; hl: `content/tactical-force/data/weapons/weapon_mp5navy.json` (back + ground rows), `sprites/weapon_mp5navy.txt`, `events/mp5.sc`, FGD (CRLF kept), import script (MP5 block, `call :skin mp5-navy mp5`, `call :skin mp-7 mp7`, MP7 destinations renamed, totals 303), the MP7 sprite txt.

**Rows**: back row from `tf_dev_backweapon_fit mp5 0.5` (nearest gap 0.50, mean gap 3.63, flat side 0.0 degrees), `{ 38.0, -36.0, -46.0 } / { 2.6, 45.8, -79.4 }`; ground row from `tf_dev_groundweapon_start mp5-navy` (the automatic row), `{ -5.2, -42.1, 50.7 } / { 0.6, -6.3, -171.3 }`; `TestGroundPlacedMeshes` (centred within 4 u, lowest point within 1 u of the floor, at most 12 u high) passes for it.

**Evidence** (`evidence/`): `selftests.txt` (every `*_selftest` 0 failed; `tf_weapons_selftest` 1054, `tf_trigger_selftest` 721), `sp-mp5-mp7.txt` (SP: Full-Auto fire, T to Burst with 3 pulls = 3 `TFBURST start left=1` and 6 rounds, partial reload 15 -> 31, empty reload 0 -> 30, then the MP7 after the rename: `weapons/mp-7/mp-7.wav`, reload 23 -> 31, no sound load error for `weapons/mp5`, `weapons/mp5-navy` or `weapons/mp-7`), `mp-host.txt` (MP host + second client + a bot: the same), `real-sp.txt`, `real-mp.txt` (real build, no `Host_Error`). Screenshots (not committed, absolute paths in the PR): back weapon right side and behind-right for the MP5 and, as the reference, the MP7 after the rename. **Ground screenshots: not obtained** in this environment: the world-weapon models render as black shadow silhouettes on `fy_dust_c11` (the map has no light data) and a dropped or armoury item did not appear lit on `de_dust2_cz`; the human should judge the ground row in game (`tf_dev_armoury 0`, `tf_dev_groundweapon_*`).

## 9. Amendment: the Semi mode (human, 2026-12-10)

The MP5's modes are now **Semi + Full-Auto + 2-round Burst**, born in Full-Auto (`MP5_TRIGGER_MODES` with `kSemi`). T order = `tf_trigger::NextSupported`, the same as the FAMAS: **Semi -> Full-Auto -> Burst -> Semi**. Updated self-tests (routine, part of this decision): `TestMP5` registry row (mask 7), `TestMP5Burst` (modes, cycle, `SetTriggerMode` accepts Semi, a new Semi simulation: held fire = 1 round, clicks = one round each, never a burst), the mode-table row count `mp5Rows` in `tf_trigger_selftest`. Evidence: see `evidence/sp-semi.txt`, `evidence/mp-semi.txt`, `evidence/real-*.txt` (rerun after this change; the real build is what remains in the worktree dist).
