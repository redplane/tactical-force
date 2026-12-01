# P14c implementation plan: CNpcBase / CNpcHuman / Black Ops NPC

STATUS: APPROVED by the human 2026-12-01 ("Ok do it") with base speed 225, 5.714 penalty per kg, the assumed weights, Q2 default, and the self-test changes listed in section 6.3.

Developer plan, 2026-12-01. Contract: `description.txt` + `architecture-design.md` (APPROVED 2026-12-01, with the P14e amendment and Q17). No code written yet. Awaiting human approval.

## 1. Branch / PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14c-npc-human-blackops` | tag `tf-base-73` (P14b; `game/primext` in hl main is at it) | PR into fork `master`, merge, tag **`tf-base-74`** |
| `redplane/tactical-force` (hl) | `features/p14c-npc-human-blackops` | `main` | gitlink -> `tf-base-74`, import row, NOTE line, convention lines, plan, evidence; PR ready for review |

No unmerged dependency (P14a, P14e, P14b all merged), so nothing is stacked. The hl PR adds the (today untracked) `p14c-npc-human-blackops/` folder; the untracked p14d folder is not touched.

## 2. Changes

### 2.1 Fork (`game/primext`)

New, pure (shared by server and client self-test, glob `game_shared/npc/*.cpp` in both CMake files):
- `game_shared/npc/tf_npc_types.{h,cpp}`: `AnimAction`, `WeaponPose`, `AnimSet`, `NpcType`, `FindType`, `FindTypeByClassname`, `PoseFor`, `kWalkKeySpeed`, `RunSpeed`, `WalkSpeed`, `ClampChance` (signatures as in design section 5). One row: `blackops`.
- `game_shared/npc/tf_npc_loadout.{h,cpp}`: `NpcCanUse`, `PickWeapon`, `ForCode`.
- `game_shared/npc/tf_npc_spawn_rule.{h,cpp}`: `TestSpawnClass`, `PickDistinct`.

New, server (glob `server/npc/*.cpp`):
- `server/npc/npc_base.{h,cpp}`: `CNpcBase : CBaseMonster` (team, max health, `KeyValue`, capped `TakeHealth`, `DECLARE_DATADESC`; no `TF_OcclusionClass` override, Q12).
- `server/npc/npc_human.{h,cpp}`: `CNpcHuman : CNpcBase` (ability mask + `HasAbility` / `SetAbility`, SMG chance, weapon + clip, head, `BuildRoute` / `FRefreshRoute` / `Move` navigation adapter over `tf_nav_world`, `SCHED_TF_PATROL` with `TASK_TF_PICK_PATROL_GOAL`, `TraceAttack` with `tf_ballistics::PlayerHitgroupMultiplier`, 1 s flinch limit, `Killed` -> `TF_DropNpcWeapon`, `SetActivity` by AnimSet name with framerate = wanted speed / `m_flGroundSpeed`, `HandleAnimEvent` ignoring 4/5/6/5001, save/restore).
- `server/npc/npc_blackops.cpp`: `CNpcBlackOps` (`LINK_ENTITY_TO_CLASS npc_blackops`), type row, `Spawn` / `Precache` (precache model, `common/npc_step1-4.wav`, `common/bodydrop*.wav`).
- `server/npc/tf_npc_spawner.{h,cpp}`: `INpcSpawnSource`, `PlayerSpawnSwapSource`, population think entity `tf_npc_spawner` (1 s after `ServerActivate`, "done" flag saved, respawn timer), `RegisterCvars` / `LevelInit` / `LevelShutdown`, `SpawnOne`. Skips with one `TFNPC spawn skipped: no waypoints` line when `tf_nav_world::Loaded()` is false. Test-only commands (`tf_npc_spawn`, `tf_npc_killall`, `tf_npc_info`, `tf_npc_debug` levels 1-2) inside `#ifdef TF_DEV_TESTS`.

Changed:
- `server/basemonster.h`: `virtual` on `BuildRoute` and `FRefreshRoute` (no behaviour change).
- `server/weapons.{h,cpp}`, `server/player.cpp`: extract `TF_PackWeaponInBox( pItem, origin, angles, velocity, pOwner )` from `CBasePlayer::TF_DropWeaponInBox`, which now calls it (same behaviour and log lines).
- `server/game.cpp` (cvars `tf_npc`, `tf_npc_test_count`, `tf_npc_test_respawn` in both builds; `tf_npc_debug` test only), `server/client.cpp` / `server/world.cpp` (`LevelInit` / `LevelShutdown` hooks next to the `tf_nav_world` ones).
- `client/tf_npc_selftest.cpp` (new, `#ifdef TF_DEV_TESTS`, command `tf_npc_selftest`), added to `client/CMakeLists.txt` like `tf_nav_selftest.cpp`.
- **Weapon weight drives the speed penalty (human decision on Q1, section 6):** see section 6 for files and table. Replaces the earlier `speedPenalty` registry field.
- `TACTICAL_FORCE.md`: section "Human NPCs and the Black Ops soldier (P14c)" (classes, abilities, loadout, spawn rule, cvars and commands, build split, Q12 note, asset path).

### 2.2 hl repo

- `game/primext` gitlink -> `tf-base-74`.
- `scripts/import-dev-assets.bat`: optional env var `TF_BLACKOPS_MODEL_DIR` (default `%USERPROFILE%\Downloads\cbg_s_male_assassins_hq_\[CBG]'s Male Assassins [HQ]\gearbox\models`), row `massn.mdl -> models\npc\blackops\blackops.mdl`, SHA-256 `cbb8831c211adb8f669524ddf0343aa29ce2ab1debf041257ea24bf0850d617f` (re-checked with `certutil`), count 172 -> 173.
- `scripts/run.bat`: NOTE when `models\npc\blackops\blackops.mdl` is missing.
- `CLAUDE.md` and the three agent wiring blocks (`.claude/agents/{product-owner,architect,developer}.md`): line "NPC models in `models/npc/<code>/<code>.mdl`" (Q2).
- `README.md`: Environment Variables table gets `TF_BLACKOPS_MODEL_DIR`; server cvars `tf_npc*` noted where the cvars are listed.
- `plans/.../p14c-npc-human-blackops/implementation-plan.md` (this file, updated with a result section) and `evidence/` (logs, JPEG screenshots at most 1200 px wide; the model and any Valve content are never committed).

FGD: no weapon is added and Q15 defers the entity entry, so `tactical-force-cs.fgd` is **not** changed. Back-weapon / ground data files: not applicable (no weapon added).

### 2.3 Other impact

- Database / diagram: none. HTTP API: none. Network: none new.
- Environment variables: `TF_BLACKOPS_MODEL_DIR` (optional, import script only; path, not a secret).
- Server cvars (both builds unless noted): `tf_npc` (1), `tf_npc_test_count` (4, 0..16), `tf_npc_test_respawn` (0, 0..600); test only: `tf_npc_debug` (0..2) and commands `tf_npc_spawn [count] [weapon-code]`, `tf_npc_killall`, `tf_npc_info`, `tf_npc_selftest`.

## 3. Test cases

No automated suite exists; tests are the pure self-test (test build) plus logged runs. All new test code is `#ifdef TF_DEV_TESTS`.

### 3.1 `client/tf_npc_selftest.cpp` (`tf_npc_selftest`), one function per group

- `TestNpcTypes`: `FindType("blackops")` and `FindTypeByClassname("npc_blackops")` return the same row; unknown code / unknown classname / nullptr -> nullptr; model path; abilities == `kAbilityFootOnly` (no jump, swim, crouch, ladder, drop bit); max health 100; default team 1; SMG chance 50; weapons bodygroup blank value; head count 3; every SMG and sniper AnimAction name non-null (idle, combat idle, walk, run, aim, crouch aim, reload).
- `TestNpcSpeeds`: `RunSpeed`/`WalkSpeed` for penalty 0 (225/120), 40 (185/120), 200 (floor 120/120), NaN (225/120), negative; `ClampChance` -5 -> 0, 150 -> 100, NaN -> 50, 0, 100, 37.5 unchanged.
- `TestPoseFor`: every `WeaponClass` (SMG -> Smg, Sniper and Marksman -> Sniper, others -> Smg).
- `TestLoadout`: `NpcCanUse` true for MP7, P90, AWP, AR-10, Dragunov; false for USP, Colt, M3, FAMAS, AUG A2. `PickWeapon` chance 50 (roll 0.49 SMG, 0.5 sniper), chance 0 (always sniper), 100 (always SMG), 30 (split at 0.3); item roll 0 gives the first and 0.9999 the last of the class; every eligible weapon reachable over a roll sweep; empty-class fallback (via a test-only restricted view or by asserting the documented fallback path on a filter hook); nullptr when none. `ForCode("awp")` ok, `("AWP")` case-insensitive, `("m3")` / `("")` / nullptr -> nullptr. Every eligible row has a non-empty `playerModel` and a `weightKg > 0`.
- `TestSpawnRule`: both `TestSpawnClass` branches; `PickDistinct` want > available, want 0, available 0, distinct indices in range, deterministic per seed, different seeds differ over many tries.
- `TestWeightPenalty`: see section 6 (new function, new assertions).

### 3.2 In-game runs (logs and screenshots in `evidence/`), test build `TF_EXPECT_KIND=test` unless stated

1. Import: `173 of 173`; `certutil` hash matches.
2. `tf_npc_selftest` and `tf_nav_selftest` (125 passed) both zero failed.
3. Single-player `+map de_dust2_cz`: 4 `TFNPC spawn` lines on `info_player_deathmatch` points; `tf_npc_info`; screenshots (side and front) of NPCs holding each of mp7, p90, awp, ar-10, dragunov via `tf_npc_spawn 1 <code>`; `tf_nav_show 1` with an NPC walking to B site along the long route; `tf_npc_debug 2` lists only foot-allowed nodes, no jump / crouch node; stuck link reported and re-planned if it happens.
4. Shoot an NPC: flinch, death animation, weaponbox showing the gun's p_ model (ground row), pick-up gives full clip and no reserve; `TFNPC death` line with weapon, clip, box.
5. Keyvalue NPC (`max_health 250`, `smg_chance 0`): 250 health, sniper rifle, `team` logged.
6. Listen server + second client (`+maxplayers 4`): NPCs on `info_player_start` points; `tf_dev_vis_dump` shows an NPC behind a wall still in the packet; `TFVIS` trace count unchanged with and without NPCs; no `Host_Error`.
7. `+map fy_dust_c11`: `TFNPC spawn skipped: no waypoints`, no NPC, no error.
8. Single-player save and load with NPCs alive: no duplicates, patrol resumes.
9. **Real build** (`build-game.bat x64`) smoke run: `TFBUILD kind=game`, NPCs spawn (Q17), `tf_npc_spawn` / `tf_npc_selftest` / `tf_npc_info` answer `Unknown command`, the link has no test-only symbols; listen server with a second client, no `Host_Error`.
10. Both builds compile clean x64 (`build-game.bat x64 test`, `build-game.bat x64`).

Speed/animation fit (Q7) and weapon-in-hand fit (Q16) are judged by eye on screenshots / a short video; a visible foot slide or a misplaced gun is reported, not hidden.

### 3.3 Branch coverage note

Pure modules: every branch listed above is covered by 3.1. The server classes (engine-bound) are covered by the logged runs in 3.2, which is the project's established test form for server code (no unit harness); there is no coverage tool, so no percentage is claimed. The empty-class fallback in `PickWeapon` needs a hook; the plan adds an internal overload taking a predicate so the self-test can exercise it without removing real weapons.

## 4. Existing tests touched

**Changed because of the weight rule: see the explicit list in section 6.3 (needs your sign-off).** Otherwise none: `BuildRoute` / `FRefreshRoute` becoming virtual and `TF_PackWeaponInBox` being extracted keep behaviour; the registry gains one additive field.

## 5. Open questions

1. Decided by the human (weight property, section 6). 2. Decided: do not reuse spawn points (default).
Remaining, each with a default: (c) base speed 225, `kRunRef` follows it, `velrun` 210 -> 180, AWP-class `moveSpeed` left at 150 (section 6.2b, items 1-2); (a) the weights in section 6 are my assumptions; default = use them, you may correct any; (b) the zoom extra stays as today (+60 on top of the weight penalty), as the coordinator set.

## 6. Weapon weight and the speed penalty (human decision, relayed 2026-12-01)

### 6.1 Where it lives
- Each weapon header gets `<W>_WEIGHT_KG` (loaded weight, one constant per weapon; next to the old `<W>_SPEED_PENALTY`, which is removed except for the AWP calibration, below).
- `CBaseWeaponContext` (`game_shared/weapon_context.h`) gets `SetWeightKg( float )` / `WeightKg()`, set in each weapon's constructor from its constant (like `SetSustainedAccuracy`). Its `GetSpeedPenalty()` default becomes `tf_speed::PenaltyFromWeight( WeightKg()) + ExtraSpeedPenalty()`, with a new virtual `ExtraSpeedPenalty()` (default 0). The per-weapon `GetSpeedPenalty()` overrides in `mp7.h`, `p90.h`, `aug_a2.h`, `famas_g2.h`, `m3.h` are deleted; AWP / AR-10 / Dragunov override only `ExtraSpeedPenalty()` = 60 while zoomed (today's zoom penalty 100 minus today's base 40). The player path (`server/player.cpp:2465`, `weapon_predicting_context.cpp:92`) keeps calling `GetSpeedPenalty()`, so players and prediction pick it up unchanged.
- The registry row gets `weightKg` (same constant) so the NPC reads the same number: `tf_npc::RunSpeed( penalty )` takes `tf_speed::PenaltyFromWeight( entry.weightKg )` (the NPC is never zoomed).
- `game_shared/weapons/tf_speed.{h,cpp}`: `kAwpCalibrationPenalty = 40.0f` and `kAwpCalibrationWeightKg = 7.0f` (the AWP's unscoped penalty exactly as today: `AWP_SPEED_PENALTY` 40 in `awp.h:50`, asserted at `tf_weapons_selftest.cpp:589/593`), `kPenaltyPerKg = 40 / 7 = 5.7142857`, `PenaltyFromWeight( kg ) = kg * kPenaltyPerKg` (negative / NaN -> 0). `AWP_SPEED_PENALTY` is redefined as `AWP_WEIGHT_KG * kPenaltyPerKg` (= 40 exactly) so the AWP does not change and there is one source.
- Sources of the weights (assumption: loaded weight of the real firearm, with its magazine full and its optic if it is issued with one; rounded to 0.1 kg): AWP = Accuracy International AW/AWM ~6.5 kg + scope and a loaded magazine ~7.0; AR-10 = ArmaLite AR-10 ~3.9 kg + 20 rounds 7.62 NATO and magazine ~4.5; Dragunov = SVD 4.3 kg with PSO-1 + 10 rounds ~4.7; MP7 = HK MP7A1 1.9 kg + 40 round magazine ~2.1; P90 = FN P90 2.6 kg + 50 rounds ~3.0; AUG A2 = Steyr AUG 3.6 kg + 30 rounds ~4.0; FAMAS G2 = 3.6 kg + 25 rounds ~3.8; M3 = Benelli M3 Super 90 3.3 kg + 7 shells ~3.6; HK USP = ~0.9 kg loaded; Colt Python = 6 in barrel .357 revolver loaded ~1.2 kg.

### 6.2 The computed table (UPDATED: base speed 250 -> 225; top speed = 225 - penalty, floor 120; penalty per kg 5.714, calibrated on the AWP's 40)

| Weapon | Weight kg | Penalty (old -> new) | Run speed u/s (old -> new) | Zoomed penalty (old -> new) / zoomed speed (old -> new) |
|---|---|---|---|---|
| HK USP | 0.9 | 0 -> 5.1 | 250 -> 219.9 | none |
| Colt Python | 1.2 | 0 -> 6.9 | 250 -> 218.1 | none |
| MP7 | 2.1 | 0 -> 12.0 | 250 -> 213.0 | none |
| P90 | 3.0 | 5 -> 17.1 | 245 -> 207.9 | none |
| M3 | 3.6 | 20 -> 20.6 | 230 -> 204.4 | none |
| FAMAS G2 | 3.8 | 10 -> 21.7 | 240 -> 203.3 | none |
| AUG A2 | 4.0 | 10 -> 22.9 | 240 -> 202.1 | none (no zoom penalty) |
| AR-10 | 4.5 | 40 -> 25.7 | 210 -> 199.3 | 100 -> 85.7 / 150 -> 139.3 |
| Dragunov | 4.7 | 40 -> 26.9 | 210 -> 198.1 | 100 -> 86.9 / 150 -> 138.1 |
| AWP (calibration) | 7.0 | 40 -> 40.0 (same) | 210 -> **185.0** | 100 -> 100 (same) / 150 -> **125.0** |
| No weapon | - | 0 | 250 -> 225 | - |

My reading of the instruction (please correct): only the base speed changes (250 -> 225); the penalty per kg stays 40 / 7 kg, so the AWP keeps its penalty 40 and becomes 185 unscoped / 125 scoped (the 125 is still above the 120 floor). The AWP weight calibration and the "+60 zoom extra" are unchanged. Everything slows by the same 25 u/s except the weight changes of 6.1.

NPC: run speed = 225 minus the weight penalty (185 to 219.9). The NPC walk rule `min( 120, run )` still holds: every NPC-usable weapon runs at 185 or more, so walk is 120 for all of them (the walk key is a fixed key speed and does not scale with the base).

### 6.2b Where the 250 comes from and what depends on it (found by search)

- Single source: `tf_speed::kBaseMaxSpeed = 250` (`game_shared/weapons/tf_speed.h`), used by the server (`player.cpp:2458`, `pfnSetClientMaxspeed`) and client prediction (`weapon_predicting_context.cpp:92`) through `EffectiveMaxSpeed`. Changing it to 225 changes player, prediction and NPC together. `sv_maxspeed` (engine default 320) is only a ceiling above it; no `.cfg` / `server.cfg` / `listenserver.cfg` / skill file or `scripts/` file in this repo sets any max speed (searched `content/`, `scripts/`); `cl_forwardspeed 400` / `cl_movespeedkey 0.3` (walk key 120) are unchanged.
- Things that behave differently, with my default for each:
  1. **Accuracy speed blend, `tf_accuracy::kRunRef = 250`** ("full moving spread at 250"): with a top speed of 225 a player on a no-penalty weapon would never reach the full moving spread (blend 0.89). Default: `kRunRef = tf_speed::kBaseMaxSpeed` (225), so running at top speed = fully moving, as intended. Affects every profile that uses `SpeedBlend` (pistols, Shots, Fixed, Rifle kinds: USP, Colt, M3, MP7, P90, FAMAS, AUG) and the dynamic crosshair (`crosshair_math.cpp:28`). The Settle-kind profiles (AWP, AR-10, Dragunov) use their own `stillSpeed` 10 / `moveSpeed` 150 and are unchanged by the base; note the scoped top speeds are now 125 (AWP), 139 (AR-10), 138 (Dragunov), below 150, so a scoped sniper at full speed reaches blend 0.82 / 0.92 / 0.91 of the moving tier instead of 1.0. Default: leave `moveSpeed` 150 (a scoped sniper that runs at full speed is a little more accurate than before); say if you want it lowered to follow.
  2. **Footstep loudness (`game_shared/playermove.cpp:359`)**: `velrun = 210`, a step is "run" (loud, fast) at 210 u/s or more. With base 225 only USP, Colt and MP7 (213 or more) would still make running steps; the P90, M3, FAMAS, AUG and the snipers (185 to 208) would make quiet walking steps at full run. Default: change `velrun` from 210 to **180** (between the 120 walk key and the slowest unscoped run speed, 185), so every weapon at full run steps loudly and the walk key (120) stays quiet. The ducking and ladder constants (80 / 60) are unchanged. This is a PM change in shared code (fork, not engine).
  3. **Run gait animation** (`tf_player_anim`: run above 135, enter 150, leave 120): every unscoped top speed (185 to 220) is above 150, so the run gait still plays; the walk key (120) is below 135, so walking still plays the walk gait. A scoped AWP at top speed (125) is a walk gait (it was 150, which was also not above 150, so same). No change.
  4. **Item push** (`tf_item_push`, `kMaxSpeed` 200): independent of the base speed. No change. **Sustained-fire recovery** (still below 10 u/s) and **kick / spread tiers on `speed2D > 0`**: not speed-valued. No change. **Fall damage, crouch speed (a fraction of maxspeed by the engine), bunny-hop limits**: scale with maxspeed automatically.
  5. **NPC**: speeds from the same functions (section 3.1 `TestNpcSpeeds` values use 225).
- `TACTICAL_FORCE.md` P11p section (lines 273-279, and the AWP / AR-10 / Dragunov / M3 / MP7 / P90 / FAMAS / AUG weapon entries that quote "top speed 250 / 210 / 150 / 230 / 245 / 240"): rewritten for the base 225, the weight rule and the table above. Header comments in `ar10.h`, `awp.h`, `dragunov.h`, `hk_usp.h`, `tf_accuracy.h` (`kRunRef`) updated.

### 6.3 Existing tests that change (need your sign-off; every assertion listed)
Base speed 225 (added to the weight list below; the speeds quoted there change as in the table above, e.g. AR-10 zoomed 150 -> 139.3, M3 229.4 -> 204.4):
- `client/tf_weapons_selftest.cpp` tf_speed block: 1585 (`kBaseMaxSpeed == 250` -> 225), 1589, 1597, 1598, 1599, 1601, 1602, 1603, 1607 (every `== 250.0f` -> 225), 1617 range check follows the constant, plus any 1590-1616 line asserting a derived value from 250 (e.g. 210 / 150 / 230 / 245 cases; final list from the run, each edit shown in the PR); 915 and 1154 (`250.0f - SpeedPenaltyFor`, results 210 / 150 -> 199.3 / 139.3 and 198.1 / 138.1); lines 589 and 593-595 (AWP 40 / 100 / **210 / 150**) now assert 185 / 125 (the penalty 40 / 100 stay).
- `client/tf_accuracy_selftest.cpp` (only because of `kRunRef` 250 -> 225): 891-893 (M3 spread at 125 u/s: literal 0.0843 -> 0.0862; "top speed 230" input changes to the M3 top 204.4 and the literal 0.0985 -> 0.0993 style values are recomputed), 1129 (P90 125 u/s: `124/249` -> `124/224`), 1127 (label "at 250 u/s or more" -> 225); any other literal spread asserted at an intermediate speed with a profile on `SpeedBlend` (found by running `tf_accuracy_selftest`; each edit listed in the PR). Assertions that pass an explicit 250 / 400 speed (156-163, 626, 725, 729, 1387, `crosshair_selftest.cpp` 377 / 419 / 445) stay valid because the blend saturates at 1 either way. `SpeedBlend` bounds line 163 (`SpeedBlend( 250 ) == 1`) stays valid; I add a new line asserting `SpeedBlend( 225 ) == 1`, `SpeedBlend( 224 ) < 1`.
- `tf_player_anim` and its checks (118, `tf_weapons_selftest.cpp:1521`): explicit speeds, unchanged.
Weight-rule changes:
- `client/scope_selftest.cpp`: line 280 (AR-10 zoomed penalty 100 -> 85.714), 282 (not zoomed 40 -> 25.714), 323 (Dragunov zoomed 100 -> 86.857), 325 (40 -> 26.857); the message texts update with the speeds.
- `client/tf_trigger_selftest.cpp`: 1219 (AUG penalty 10 -> 22.857), 1381 (AR-10 40 -> 25.714), 1411 (AR-10 zoomed 100 -> 85.714), 1418 (40 -> 25.714), 1630 (MP7 0 -> 12.0), 1787 (P90 5 -> 17.143), 1943 (Dragunov 40 -> 26.857), 1976 (zoomed 100 -> 86.857), 1983 (40 -> 26.857). Equality checks (`==`) become `Near` because the values are no longer whole numbers.
- `client/tf_weapons_selftest.cpp`: 764 (`FAMASG2_SPEED_PENALTY` 10 removed -> `FAMASG2_WEIGHT_KG` 3.8), 843 (AUG likewise), 913 and 915 (AR-10 constants and 210/150 -> 224.3/164.3), 988 (MP7 0), 1069 (P90 5), 1150 and 1154 (Dragunov constants and speeds), 1728 (M3: penalty 20 -> 20.571, speed 230 -> 229.4). Lines 589, 593-595 (AWP 40 / 100 / 210 / 150) stay valid unchanged and are the calibration check. Line 1621 (comment: USP and Colt penalty 0) updated to the new values.
- `tf_accuracy_selftest.cpp`: checked, it has no speed-penalty assertions, so it does not change. `tf_player_anim`, `minimap`, `crosshair` self-tests: none.
- New `TestWeightPenalty` (in `tf_weapons_selftest.cpp`, so no old assertion is edited for it): `kPenaltyPerKg * AWP_WEIGHT_KG == AWP_SPEED_PENALTY == 40`; `PenaltyFromWeight` 0, negative, NaN -> 0; every row of the table above (penalty and speed, `Near` 0.05); zoom extra only on AWP, AR-10, Dragunov (+60); the registry `weightKg` equals each header constant; `GetSpeedPenalty()` of each constructible context equals the table.
- Also in game: `TFSPEED` log lines (`penalty=` values) at least for AWP unscoped/scoped (unchanged 210/150) and one changed weapon (MP7 238) in the evidence.

Because this changes player top speed for nine of ten weapons, `TACTICAL_FORCE.md` P11p's speed table is updated in the same fork PR, and the prediction path (`weapon_predicting_context.cpp`) is exercised in the listen-server run (no client/server speed mismatch).

## 7. Preflight note

hl `main` already records `game/primext` at the commit tagged `tf-base-73` (verified). The submodule checkout in the working tree is detached at that tag.

## 8. Implementation result (2026-12-01)

Fork branch `tf/p14c-npc-human-blackops` (from `tf-base-73`), tag `tf-base-74`. Evidence in `evidence/`.

**Verification**
- `build-test.log` (`scripts\build-game.bat x64 test`) and `build-game.log` (`scripts\build-game.bat x64`): both clean. Import: 172 of 173 files copied; the one skipped is `fy_dust_c11.bsp` (the hand-edited map, hash mismatch expected); the Black Ops model hash matched.
- `run-test-selftests.log` / `run-test-sp-dust2.log` (TF_EXPECT_KIND=test, de_dust2_cz): `tf_npc_selftest` 37 passed 0 failed, `tf_nav_selftest` 125/0, `tf_weapons_selftest` 760/0 (includes the new `TestWeightPenalty`), `tf_accuracy_selftest` 300/0, `tf_scope_selftest` 127/0, `tf_trigger_selftest` 380/0, `tf_crosshair_selftest` 197/0, `tf_player_anim_selftest` 126/0, occlusion 54/0, hud 147/0, minimap 48/0. The same log shows 4 `TFNPC spawn` lines on `info_player_deathmatch` points, `tf_npc_info` lines with positions moving along the waypoint paths, a stuck link re-planned, and the death drops (`TFDROP` clip only, `TFNPC death`).
- `run-test-drop.log`: a dropped weapon with its p_ model (`TFGROUND`), a dropped P90 picked up by walking over it (`TFPICKUP weapon_p90 added`), death animation (`death-sequence.jpg`).
- `run-test-mp.log`: listen server (`+maxplayers 4`): 4 NPCs on `info_player_start` points (`class=info_player_start`), no `Host_Error`. **Deviation:** the second client instance did not join in this environment (`players : 1 active`), so no second-client view was checked (the NPC is never culled by design, no new trace code).
- `run-game-sp.log` (real build, `TFBUILD kind=game`): NPCs spawn (Q17), `tf_npc_spawn`, `tf_npc_info`, `tf_npc_killall`, `tf_npc_debug` and `tf_npc_selftest` answer `Unknown command`. `run-game-nowaypoints.log` (`fy_dust_c11`): `TFNPC spawn skipped: no waypoints`, no NPC, no error.
- Screenshots: `weapons-front.jpg`, `weapons-side.jpg` (MP7, P90, AWP, AR-10, Dragunov held in the aiming pose, front and side), `death-sequence.jpg`, `path-and-dropped-box.jpg` (path drawn by `tf_nav_show` / the planned path, the dropped box).

**Final speed table** (base 225, 5.714 per kg): USP 219.9, Colt 218.1, MP7 213.0, P90 207.9, M3 204.4, FAMAS 203.3, AUG 202.1, AR-10 199.3 (zoomed 139.3), Dragunov 198.1 (zoomed 138.1), AWP 185.0 (zoomed 125.0), no weapon 225.

**Changed existing assertions (all signed off with the weight and 225 decision):** `scope_selftest.cpp` 4 (AR-10 and Dragunov penalties); `tf_trigger_selftest.cpp` 9 (AUG, AR-10 x3, MP7, P90, Dragunov x3 penalties, `==` became `Near`); `tf_weapons_selftest.cpp` the AWP constants and speed lines (589, 593-595), FAMAS / AUG / AR-10 / MP7 / P90 / Dragunov constant lines, M3 speed line, the `TestSpeed` block (225 base, 185 / 125 for penalties 40 / 100, 104 / 105 / 106 for the floor), plus the new `TestWeightPenalty`; `tf_accuracy_selftest.cpp`: the half-speed movements 125.5 -> 113 (TierBase, 2 lines), the M3 125 u/s and top-speed spreads (0.0843 -> 0.0862, 230 u/s / 0.0985 -> 204.4 u/s / 0.0982), the P90 125 u/s blend (124/249 -> 124/224), the P90 label; `crosshair_selftest.cpp`: the 125.5 half-speed movement and its label -> 113. Nothing else failed.

**Deviations from the design**
1. `WeightKg()` / `ExtraSpeedPenalty()` are virtuals of `CBaseWeaponContext` (a weapon overrides one line) rather than a settable property in each constructor; `GetSpeedPenalty()` is non-virtual and derived.
2. `TF_PackWeaponInBox` has an extra `reserveKept` argument (only logged, so the player drop keeps its `reserve-kept=` log).
3. `CNpcBase::TakeHealth` is not overridden: `CBaseMonster::TakeHealth` already caps at `max_health`. `TF_MonsterAllowed()` (new virtual on `CBaseMonster`) replaces the `mp_allowmonsters` check for NPCs (`mp_allowmonsters` is 0 in multiplayer and would delete them).
4. A tf_nav stuck replan uses `GoalNode`/`FinalGoal` from the follower; the patrol wait is `TASK_WAIT 2` + `TASK_WAIT_RANDOM 3` (2 to 5 s).
5. The spawner entity classname is `tf_npc_manager` (`tf_npc_spawner` clashed with the namespace). `tf_npc_anim <sequence> [freeze]` and `tf_npc_spawn ... side` are extra test-only screenshot aids; `tf_npc_killall` deals 105 damage (kills without gibbing).
6. **Renderer fix (client, `gl_studio_draw.cpp`):** the weapon merge matched the p_ model's `flash` bone to the NPC model's own `flash` bone (the soldier's MP5 muzzle), which put the gun at head height. For non-player entities the weapon's `flash` bone is now left unmatched (it hangs on the hand with the p_ model's own offset). Players are unchanged. Guns now sit in the hands in the aiming poses; in the relaxed idle pose the barrel points along the hanging arm (Q16: judged by eye, a per-weapon offset remains a follow-up if the human wants it).
7. The weapon-in-hand fit and the foot sliding (walk playback rate about 2.9x, run 0.4x) were judged on stills only, not on video.
8. `PlayerSpawnSwapSource` places NPCs at free spots (hull trace at the spot), no reuse of spots (Q2).
9. Footstep run threshold `velrun` 210 -> 180 and `kRunRef` = base 225 (design section 6.2b).
