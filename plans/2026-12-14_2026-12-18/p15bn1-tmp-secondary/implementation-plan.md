# P15bn.1 implementation plan: the TMP moves to the Secondary slot

Status: IMPLEMENTED (approved 2026-12-16 "approve all"). P15bl.1 and P15bm.1 had merged, so NOT stacked: fork branch `tf/p15bn1-tmp-secondary` from `tf-base-249` / master, PR redplane/PrimeXT#251 merged, tag `tf-base-250`; hl `features/p15bn1-tmp-secondary` from main. Design: `architecture-design.md` (READY, decisions of 2026-12-16 in section 10).

## 0. Branch and PR plan (stacked on P15bl.1)

- Fork `redplane/PrimeXT`: `tf/p15bn1-tmp-secondary`, **stacked on `tf/p15bl1-five-seven`** (branch from it, not from a tag). PR base = `tf/p15bl1-five-seven` until it merges; then retarget to `master` and merge, tag `tf-base-N+1` (N = the Five-seveN's tag; latest tag today `tf-base-247`).
- hl: `features/p15bn1-tmp-secondary`, stacked on `features/p15bl1-five-seven` (PR base that branch until it merges, then `main`). Carries the gitlink bump, `weapon_tmp.json`, `README.md`, this plan, evidence.
- If P15bl.1 merges first: rebase, re-count (the numbers below are "after both").
- No engine or mainui change. No database, no new environment variable. No FGD change (armoury item 1 stays `weapon_tmp (CS TMP) [TF]`; no new weapon). No import-script change. `tf_version.h` untouched.

## 1. Changes

### Fork (`game/primext/`)
| File | Change |
|---|---|
| `game_shared/weapons/tmp.h` | header comment; `TMP_WEIGHT 7` (comment: below every primary, above knife 4); `iItemSlot()` returns 2 |
| `game_shared/weapons/tmp.cpp` | `GetItemInfo`: `iSlot 1`, `iPosition 5` (USP 0, Python 1, Glock 2, Deagle 3, Five-seveN 4) |
| `game_shared/weapons/tf_weapon_registry.cpp` | TMP row `SubmachineGun` -> `Pistol` |
| `game_shared/tf_loadout_choice.cpp` | `weapon_tmp` row moved to the end of the Secondary group, `Slot::Secondary` |
| `game_shared/bot/tf_bot_loadout.{h,cpp}` | remove TMP from `kTable` (drop unused include); add `kTmpSecondaryChance = 0.25f` and pure `int RollSecondary( float )` (< 0.25 -> `WEAPON_TMP`, else `WEAPON_HKUSP`; clamp to [0,1], NaN -> HK USP) |
| `server/bot/tf_bot_loadout_run.cpp` | `CTfBot::GiveRolledSecondary` (skips: dead, VIP kit, melee-only fy_/aim_ map; roll from `tf_bot_secondary_roll` (test build, >= 0) else `RANDOM_FLOAT`; TMP: remove HUD-slot-2 items without a drop, give `weapon_tmp`, clear its ammo reserve-init bit, active weapon unchanged; log `TFBOT loadout-secondary ...`); test-build command `tf_test_bot_secondary` |
| `server/bot/tf_bot.h`, `server/bot/tf_bot_manager.cpp` | declaration, `tf_bot_secondary_roll` cvar (test build); call `GiveRolledSecondary` in the spawn-loadout function before the shield/primary branch (not gated by `tf_bot_random_primary`) |
| `game_shared/tf_loadout_profile.{h,cpp}` | `int RelocateMisplacedAll( Store & )` beside `EnsureMeleeAll`, called first in the read path; `LoadReport::movedSlots`; saved back on the next save. Server/wire `tmp` in the primary field keeps `wrong-slot` |
| `TACTICAL_FORCE.md` | TMP section, Galil/MP5 slot lists citing "17 TMP", bot secondary pool, profile relocation |

### hl
| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_tmp.json` | remove the `backWeapon` block; keep `ground` (check CRLF/format with `file`) |
| `README.md` (~:201) | TMP described as a Secondary machine pistol |
| `game/primext` gitlink | bump to the new fork tag |
| plan + `evidence/` | this file, screenshots/logs |

## 2. Tests

### New
- `TestTMP` (extended, `tf_weapons_selftest.cpp`): class Pistol; slot 1 / position 5 / weight 7 / `iItemSlot()` 2; catalogue Secondary; not in bot pool nor `ClassForPrimary`; no back row, ground row present; `PickInHand` {M3 20, TMP 7, knife 4} -> primary; allowed on as_.
- `TestHudSlotPositionsUnique` (new): no two registry weapons share (`iSlot`,`iPosition`) (catches Five-seveN/TMP clash).
- `TestProfileRelocate` (new, `tf_loadout_selftest.cpp`): TMP in Primary + USP in Secondary -> Primary empty, Secondary TMP, count 1; already Secondary -> 0; unknown name kept; Melee untouched; two loadouts/profiles; empty store 0.
- `TestBotSecondaryRoll` (new, `tf_bot_selftest.cpp`): constant 0.25; 0 and 0.2499 -> TMP; 0.25 and 0.9999 -> USP; -1 -> TMP; 2 -> USP; NaN -> USP; results always catalogue Secondary, never Five-seveN/Glock/Python/Deagle.
- `tf_test_bot_secondary` (server command): roll 0 -> bot carries TMP, no USP, no weaponbox, primary still active; roll 0.9 -> USP, no TMP; melee-only map -> `skipped why=melee-only-map`; passed/failed counts.
- `tf_test_loadout` (existing): HUD slot equals catalogue slot (covers TMP automatically).

### Existing tests touched (approved T5; lines at `tf-base-246`, re-listed against the stacked branch)
| File | Change |
|---|---|
| `tf_weapons_selftest.cpp:2285, 2294-2297, 2323` | weight 25 -> 7; class SubmachineGun -> Pistol; slot 0/pos 17/weight 25/item slot 1 -> 1/5/7/2 |
| `tf_trigger_selftest.cpp:3232-3237` | same slot/position/weight/item-slot values and messages |
| `tf_loadout_selftest.cpp:80, :294` | counts after P15bl.1 (Primary 19, Secondary 5) -> **Primary 18, Secondary 6**; total rows 27 unchanged |
| `tf_bot_selftest.cpp:1211` | primary pool 18 -> **17** (Five-seveN adds none) |
| `tf_bot_selftest.cpp:1226` | sub-machine gunner list loses TMP; new check TMP in no bot class |
| `TestBackWeapon`, `TestWeaponDataFiles`, `TestLoadoutCatalogue`, `TestVipBanRegistry` | unchanged (class-keyed) |

Counts after both PRs: registry 33 (unchanged by this task), armoury 26 (unchanged), catalogue 27, Primary 18 / Secondary 6 (was 19 / 5 after the Five-seveN), bot primary pool 17, sub-machine gunner class MP7, MP5, P90, MAC-10, UMP-45, bot secondary pool {HK USP, TMP}. If any other test pins the TMP as a primary (grep `WEAPON_TMP`, `weapon_tmp`, `"tmp"`): stop and report.

### Evidence (test build, separate worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, never the user's dist)
Exactly design 7.3: self-tests and `tf_test_loadout` green; SP (`de_dust2_cz`, M3 + TMP: spawn M3 in hand, key 2, HUD bucket, back model, drop, slot-full refusals both ways, drop M3 -> TMP); MP with second client and bots (`tf_mode classic`, `tf_bot_quota 6`: no primary TMP lines, `loadout-secondary` shows USP and TMP, bot firing TMP screenshot, `tf_test_bot_secondary`); profile migration file; as_oilrig and fy_dust_c11; real-build smoke SP + MP.

## 3. Impact
Database: none. Environment variables: none. FGD: none.

## 4. Points for the human
1. Stacked on the Five-seveN: ok to retarget both PRs to main/master after P15bl.1 merges?
2. Bot TMP chance 0.25 was the architect's default (one constant) - keep?
3. Old single-player saves with the TMP in the primary item list are not migrated (dev saves only) - accepted?

## 5. Result (implemented)
- Self-tests (test build, `evidence/selftests-summary.txt`): 4987 PASS, 1 FAIL, 20 SKIP. The one failure is the known `P13p precache: the client's model list holds the p_ model of every registry weapon` (also failed in P15bf.1 and P15bl.1): the only failure. (My first run also showed two Galil model-length FAILs: an environment artifact, the dist had a different installed Galil model; with the human's installed Galil models copied in they pass.)
- Deviations from the design: `RollSecondary( NaN )` returns the HK USP explicitly (Clamp01 alone would give the TMP; the design text said both). `TestHudSlotPositionsUnique` ignores the dev weapons (ids 59-63), which share cells with real weapons. A bot's low-ammo pickup may still walk to a dropped TMP as an ammo source (existing mechanism, matched on 9 mm).
- `give weapon_hkusp` with the TMP carried swaps (the TMP is dropped), as for any pistol; a floor pick-up of the other secondary is refused (`TFDROP slot 1: ... refused`).
- Profile migration happens in memory on reading (wire `1,,tmp,knife,,`); the file is rewritten on the next save, not on read.
- Evidence: SP M3 + TMP (logs, 3 screenshots: M3 in hand and TMP not on the back, TMP in hand and M3 on the back), MP bots (random rolls: 13 TMP / 38 HK USP over 51 spawns; `tf_test_bot_secondary` 7/7 and the fy_ skip; a bot firing the TMP, screenshot and TFSHOT / tmp.wav lines), profile migration, fy_dust_c11 melee-only, real-build SP and MP smoke. Not done: a second human client (third-person view of the host from another client) and an as_oilrig run; the SP third-person shots stand in for the back-weapon check.
