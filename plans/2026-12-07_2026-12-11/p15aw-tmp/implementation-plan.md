# P15aw: implementation plan (developer, 2026-12-10)

Task: `plans/2026-12-07_2026-12-11/p15aw-tmp/` (`description.txt` + `architecture-design.md`, status READY). Phase: planned and implemented in one run: the human said "I only care about the final result",
which the coordinator relayed as approval of the requirement, the design and this plan (defaults D4, D9, D12, D13 and Q1-Q4 stand).
Base: `main` 7af64d3 (P15av merged), `game/primext` at `tf-base-188`. Fork branch `tf/p15aw-tmp` from `tf-base-188`, tag `tf-base-189`; hl branch `features/p15aw-tmp`;
worktree `D:\big-projects\hl-p15av` with its own `dist` (never the human's `dist\x64`), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test` (and `game` for the smoke).

## 0. CS numbers checked against ReGameDLL (the design asks for it)

Fetched `rehlds/ReGameDLL_CS` at `1f16a7f25c14225931f8df1abc51f68d18ded839` (`wpn_tmp.cpp`, `weapons.h`, `weapontype.h`) and compared every number of design D5: `TMP_MAX_CLIP 30`, `TMP_DEFAULT_GIVE 30`, `TMP_WEIGHT 25`, `TMP_DAMAGE 20`,
`TMP_RANGE_MODIFER 0.85`, `TMP_RELOAD_TIME 2.12`, distance 8192, cycle 0.07 (both modes), spread `0.25 * acc` in the air else `0.03 * acc`, `acc = shots^3 / 200 + 0.55` capped at 1.4, 0.2 at deploy and reload, hold `onehanded`,
`iSlot 0`, the four `KickBack` rows (air `1.1 0.5 0.35 0.045 4.5 3.5 6`, moving `0.8 0.4 0.2 0.03 3.0 2.5 7`, ducking `0.7 0.35 0.125 0.025 2.5 2.0 10`, standing `0.725 0.375 0.15 0.025 2.75 2.25 9`) and `ARMOURY_TMP`
(the second value of `ArmouryItemPack`: item 1). **Every number matches the design; no deviation.** The CS file is not committed.

## 1. Changes

Fork `game/primext` (branch `tf/p15aw-tmp`):
- New: `game_shared/weapons/tmp.{h,cpp}` (`CTMPWeaponContext : CBasePlayerGun`, the MAC-10 shape: `tmp::KickFor`, `TMP_*` constants), `server/weapons/weapon_tmp.{h,cpp}` (`CTMP`, `LINK_ENTITY_TO_CLASS( weapon_tmp )`, no `w_` model),
  `client/events/tmp_fire_event.{h,cpp}` (`CTMPFireEvent`).
- Edited: `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h` (`BULLET_PLAYER_9MM_TMP` appended),
  `game_shared/weapons/{tf_ballistics,tf_accuracy (kTMP, Rifle kind),tf_carry,tf_weapon_registry,tf_armoury.{h,cpp} (item 1 appended, At( 20 )),tf_occlusion (case 40)}.cpp`, `game_shared/tf_loadout_choice.cpp`,
  `game_shared/bot/tf_bot_loadout.cpp` (sub-machine gunner), `server/weapons.cpp`, `server/entities/armoury_entity.cpp` (comment), `TACTICAL_FORCE.md`.
- Test-build tuning aid (`client/tf_back_weapon_draw.cpp`, `TF_DEV_TESTS` only): `tf_dev_backweapon_start <code> [outward] [lean] [flip] [apply]` gained the lean angle in the back plane, `flip` (the gun turned 180 degrees about its long axis) and `apply`
  (the row becomes the live override). The TMP's principal long axis is not its barrel, so the old fixed 15 degree lean put the barrel horizontal; the new arguments found the muzzle-up row below. No effect on the real game.
- CMake: the GLOBs pick up the new `.cpp` files (verified: built).

hl repo (branch `features/p15aw-tmp`):
- `content/tactical-force/data/weapons/weapon_tmp.json` (new: `backWeapon` slot 0 and `ground` rows), `content/tactical-force/sprites/weapon_tmp.txt` (new), `content/tactical-force/events/tmp.sc` (new),
  `content/tactical-force/tactical-force-cs.fgd` (**armoury item 1: `1: "weapon_tmp (CS TMP) [TF]"`, the header comment lists item 1, `game_player_equip` key `weapon_tmp` reads "Give TMP [TF]"; CRLF kept, edited in binary mode and checked with `file`**).
- `scripts/import-dev-assets.bat`: the all-or-nothing TMP block (7 files from the installed Counter-Strike, SHA-256 pinned, hashes re-read on this machine), `call :skin tmp`, header list and totals 303 -> 310.
- `README.md` (the TMP paragraph), the gitlink bump, this plan, `evidence/`.
- Never committed: anything from `build_tmp` or the Counter-Strike install.

Data rows (hand-tuned on screenshots, judged next to the MP5 and as 4 views for the ground):
- `ground`: the automatic row of `tf_dev_groundweapon_start tmp save`: `{ -15.3, 38.9, -48.9 } / { -0.9, 21.9, 8.8 }` (the gun lies on its side, centred, resting on the floor; `TestGroundPlacedMeshes` passes).
- `backWeapon`: `{ -16.9, -23.3, -54.3 } / { 32.1, 37.8, -36.5 }`: `tf_dev_backweapon_start tmp -3.5 195 flip apply` (muzzle up behind the right shoulder, the grip towards the spine, flat on the back). The fit tool's own row put the barrel horizontal across the back, so it was not used.

## 2. Tests (the in-game self-tests of the test build)

New: `TestTMP` (`tf_weapons_selftest.cpp`: constants, asset names and their lengths, registry row, `Resolve`, ids, ammo, chamber math, bullet row, accuracy profile, armoury `Find( 1 )` / `At( 20 )` / `ModelFor` / `ArmouryMode` / `Decide`, `GetItemInfo`, context),
`TestTMPContext` / `TestTMPSemiMode` / `TestTMPChamberReload` (`tf_trigger_selftest.cpp`, generated from the MAC-10 tests: default sustained values, mode cycle, Full-Auto cadence, Semi latch, the dry click, every chamber branch,
the CS kick and `KickFor` priority, first deploy `draw_initial` then `draw`, shoot-animation end, no burst), `TestTMPNamedSet` (`tf_weapon_anim_selftest.cpp`: every fallback role, the installed model's nine lengths), the `TestMuzzleFlash` row `{ WEAPON_TMP, 11, 1 }`.
`TestMigratedModelsComplete`, `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry` pass with the TMP rows (routine).

Existing tests touched (design 8.2, approved; every one a count or a consequence of "armoury item 1 is the TMP"; no check was weakened):
- non-routine: `Find( 1 ) == NULL` ("1 stays unmapped") x7 -> `Find( 16 ) == NULL` ("16 (item_kevlar) stays unmapped; 1 is the TMP since P15aw"); **one more of the same kind that the design did not list:** the "every other value -1..40 -> nullptr" loop of the armoury table test gains `i != 1`.
- counts: `tf_armoury::Count()` 20 -> 21 (x3), `tf_weapon_registry::Count()` 27 -> 28 (x2), loadout catalogue 21 -> 22 / primaries 15 -> 16 (3 checks), bot primaries 15 -> 16 and the sub-machine gunner list gains the TMP, `TestGunBase` guns 19 -> 20.
- the "one context per registry weapon" lists (5 in `tf_weapons_selftest.cpp`, `TestHoldExtRegistry`, the NPC code -> hold list, the player-anim reload rows), the mode table row counters (`mp7Rows` 6 -> 7, `ArmouryMode` Full-Auto list), `TestNonMigratedUnchanged` (the TMP joins the migrated list).

## 3. Branch / PR plan

Fork PR `tf/p15aw-tmp` -> `redplane/PrimeXT` `master`, merge, tag `tf-base-189`; hl PR `features/p15aw-tmp` -> `main` bumps `game/primext` to `tf-base-189`. Database: none. Environment variables: none new (`CS_ROOT`, `TF_SKINS_DIR` exist).

## 4. Results (2026-12-10)

- Test build clean; every self-test suite 0 failed (`tf_weapons_selftest` 1071, `tf_trigger_selftest` 780, `tf_weapon_anim_selftest` 160 passed; `evidence/log-selftests.txt`); `TestMigratedModelsComplete` and `TestTMPNamedSet` not skipped.
- SP (`evidence/log-play-sp.txt`) and MP with a second client (`log-play-mp.txt`): `draw_initial` 2.233 s with the TMP model's slide sound, Full-Auto held (`TFSHOT` at 0.07 s), T to Semi (one round per pull, three pulls = three rounds), T back,
  reload with 11 left -> 31 (`reload` 2.057 s, `tmp_clipout` / `tmp_clipin` loaded), empty -> 30 (`reload_empty` 2.371 s), holster `0.467 s` with the USP carried, drop (G) with the USP and the knife carried (the USP is selected), pick-up (mode kept).
- Armoury (`log-armoury-sp.txt`, `log-armoury-mp.txt`): item 16 still removed; item 1 gives the TMP in Full-Auto (`take-weapon`), a second take gives ammo only.
- Bot (`log-bots.txt`): a sub-machine gunner bot rolled `weapon_tmp` and drew it (`TFWANIM draw w=tmp p=3`).
- Real build: `real-build-sp-smoke.txt`, `real-build-mp-smoke.txt` (no `Host_Error`).
- Screenshots (small JPEGs in `evidence/`): first person idle / shot with the shell / reload tilt; third person in hand / muzzle flash / dropped on the floor / TMP on the back with the USP in hand; back row next to the MP5; ground views.
- No `S_LoadSound` warning for `weapons/tmp/*` or `weapons/tmp_*` (the three model sounds are heard: `TFMODELSOUND` lines); the only model warnings are the "Invalid normals" notices of the human's models.
- `tf_test_give 2 weapon_tmp` on a bot that already holds a primary is refused by the one-primary slot rule (as for every weapon); the bot evidence uses the loadout roll instead.
