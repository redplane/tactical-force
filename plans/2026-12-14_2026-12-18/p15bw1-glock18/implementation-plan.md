# P15bw.1 implementation plan: the Glock 18 replaces the Glock 17

Phase: PLAN (no code written). Design: `architecture-design.md` (READY, human answers of 2026-12-16 in section 10). Line numbers are those of the design at `tf-base-262`; I re-grep before each edit.

## 1. Branches and PRs

| Repo | Branch | Base | Content |
|---|---|---|---|
| `redplane/PrimeXT` (submodule `game/primext` of the worktree) | `tf/p15bw1-glock18` | latest `tf-base-N` (`tf-base-262` today; re-check `git ls-remote --tags` before branching, P15bv.5 may have tagged `263`) | all C++ (section 2). PR into `master`, merge, tag `tf-base-N+1`. Backport trailers: none. |
| `redplane/tactical-force` (`hl`) | `features/p15bw-glock18` (this worktree) | `main` | gitlink bump, content (data json, sprite txt, event sc, FGD with CRLF), `scripts/import-dev-assets.bat`, `README.md`, this plan, `evidence/`. PR ready for review, not merged by me unless told. |

The `.claude/worktrees/` entry stays untracked and is never added. No engine or mainui change.

## 2. Changes, fork `game/primext` (files `git mv` first so history follows, then edited)

1. Renames: `game_shared/weapons/glock17.{h,cpp}` -> `glock18.{h,cpp}`; `server/weapons/weapon_glock17.{h,cpp}` -> `weapon_glock18.{h,cpp}`; `client/events/glock17_fire_event.{h,cpp}` -> `glock18_fire_event.{h,cpp}`. Classes `CGlock18WeaponContext`, `CGlock18`, `CGlock18FireEvent`; macros `GLOCK18_*` exactly as design 4.1 (20 clip, 20 give, 90 carry, chamber true, 28 / 0.75 / 8192, cycle 0.15, dry delay 0.2 as a named macro, `kSemiOnly`, shell offsets -8/10/6 start values, weight 0.9 kg, `TF_WEAPON_EVENT( "glock18" )`, Precache: v_/p_ model, 9 mm shell, fire sound, dryfire, four `weapons/glock/glock_*.wav`). `SecondaryAttack()` stays empty. Weapon id stays 27.
2. `item_info.h`: `BULLET_PLAYER_9MM_GLOCK17` -> `BULLET_PLAYER_9MM_GLOCK18` in place (enum numbers unchanged); MP5 comment.
3. `tf_ballistics.cpp` (bullet row + `BulletForWeapon` row), `tf_accuracy.cpp` (`kGlock17` -> `kGlock18`, same numbers), `tf_weapon_registry.cpp` (row edited in place, same index, token/name "GLOCK 18"), `tf_carry.cpp` (`GLOCK18_DEFAULT_CARRY` 90), `tf_ammo.cpp` (`9mm` maxCarry 120 -> 90, new comment; the MP7 `46x30` row keeps 120), `tf_armoury.cpp` (item 24 row edited in place, index 11).
4. `tf_loadout_choice.{h,cpp}`: catalogue row `weapon_glock18` / `glock18`; new `Retired` table, `RetiredCount`, `RetiredAt`, `ReplacementFor`; `ParseWire` resolves a retired token. `tf_loadout_profile.{h,cpp}`: `RenameRetiredAll` called in `ParseJson` before `RelocateMisplacedAll`, `LoadReport::renamedSlots`, log `TFLOADOUT profile renamed=<n>`.
5. `server/weapons.cpp` (`UTIL_PrecacheOtherWeapon( "weapon_glock18" )`), `server/entities/armoury_entity.cpp` (comment), `client/events/game_event_manager.{h,cpp}` (`RegisterGlock18Events`), `client/weapon_predicting_context.cpp` (case `WEAPON_GLOCK18`).
6. Comment-only: `deagle.{h,cpp}`, `deagle_fire_event.cpp`, `fiveseven.cpp`, `tmp.{h,cpp}`, `mp5.h` (carry now 90), `ak47.h`, `hk_usp.h`.
7. `TACTICAL_FORCE.md`: Glock 18 section, line ~585, 9mm 120 -> 90 in the ammo, MP5 and TMP sections.

CMake: I will check whether sources are globbed or listed and update the list if listed (renamed files).

## 3. Changes, `hl` repo

- `content/tactical-force/data/weapons/weapon_glock17.json` deleted; `weapon_glock18.json` new (ground row only, tuned in game from `tf_dev_groundweapon_start glock-18 save`, screenshots standing and close side view next to the Five-seveN).
- `git mv` `sprites/weapon_glock17.txt` -> `weapon_glock18.txt` (new paths), `events/glock17.sc` -> `glock18.sc`.
- `tactical-force-cs.fgd` (keep CRLF; edit with the Edit tool, then `file` check): header line 5, armoury item 24 `weapon_glock18 (CS Glock 18) [TF]`, `game_player_equip` key `weapon_glock18` "Give Glock 18 [TF]". Listed in the PR and here.
- `scripts/import-dev-assets.bat`: remove `TF_GLOCK17_ADDON_DIR`, the Glock 17 block and `call :skin glock-17 glock17`; add the standalone 9 mm ammo block (4 rows), the `TF_GLOCK18_SOUND_DIR` var and the all-or-nothing Glock 18 block (8 files, fire sound via `:convert`), `call :skin glock-18 glock18`, recount the exit total (design says 359) and header line 2. I pin the converted fire-sound hash after the first conversion. The source SHA-256 values in the design are re-verified with `certutil` before use (a hash I cannot match stops me).
- `README.md`: Glock section, Desert Eagle line, every 120 -> 90 for 9 mm, armoury list, env var table row `TF_GLOCK18_SOUND_DIR` (and remove `TF_GLOCK17_ADDON_DIR`).
- Third-party model/sound files are never added to git.

## 4. Test cases

New tests exactly as design 8.1: `TestGlock18` (registry, Semi, assets, constants, 9mm row 90, carry 90 for Glock/MP5/TMP, `ForNewWeapon` 20+90 and the capped 30 case, bullet 28/0.75/8192, damage 28/24/21/15/11, head 112, enum order, armoury 24 at index 11, `Resolve( "weapon_glock17" ) == nullptr`, `FindByCode( "glock-17" ) == nullptr`), `TestGlock18Profile`, `TestGlock18Context`, `TestGlock18ModelLength`, `TestGlock18Crosshair`, `TestMuzzleFlash` row `{ WEAPON_GLOCK18, 11, 1 }`, `TestInstalledViewModelProfiles` row `{ "glock-18", 74, 1 }` (bone-weighted skin check, near plane + 0.5 u, SKIP when not installed), `TestLoadoutRetired` (all branches of the retired table: hit, miss, null; wire token accept; JSON rename; rename-then-move; idempotent second pass; unknown name kept and not counted; invariants), server stage `ninemm-shared` in `server/tf_loadout_test.cpp` (SP and MP rules).

Coverage tests that must pass unchanged in logic: `TestLoadoutCatalogueCoversRegistry`, `TestBulletForWeaponCoversGuns`, `TestMigratedModelsComplete`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestChamberRule`, `TestVipBanAgreement`.

## 5. Existing tests touched (approved by the human, Q5, design 8.2)

Only renames Glock 17 -> 18, clip 17 -> 20, Glock reserve 51 -> 90 and `9mm` max 120 -> 90 (so MP5 and TMP expectations, `iMaxAmmo1` 120 -> 90) in: `tf_weapons_selftest.cpp`, `tf_accuracy_selftest.cpp`, `tf_trigger_selftest.cpp`, `crosshair_selftest.cpp`, `tf_loadout_selftest.cpp` (the old format-1 file at 664-670 now expects `weapon_glock18`, the migration), `server/tf_loadout_test.cpp`, `server/tf_vip_test.cpp`, `tf_vip_selftest.cpp`, `tf_bot_selftest.cpp`, `tf_weapon_anim_selftest.cpp`, `tf_view_tilt_selftest.cpp`, `tf_player_anim_selftest.cpp`, `tf_npc_selftest.cpp`. Any failure that is not one of these changes: I stop and report. MP7 (4.6x30, 120) lines are not touched.

## 6. Database impact / env vars

No database. Env var: `TF_GLOCK18_SOUND_DIR` added (optional, default `%USERPROFILE%\Downloads\cso2_glock_v1\sound\weapons\glock`), documented in README and the import script; `TF_GLOCK17_ADDON_DIR` removed.

## 7. Verification and evidence

Worktree has no `dist` yet: I run `build-engine.bat x64` (once), `build-game.bat x64 test`, then the import script into the worktree dist (its own, never the user's `dist\x64`), delete the stale Glock 17 files only there and list them in the PR. Evidence per design 8.4 items 1-9 (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, no focus steal, `run.bat` 1600x900, `tf_mode classic` where respawns are needed), plus a real-build smoke run SP and MP. Small screenshots only, in `evidence/`. Shell offsets and ground row tuned by eye on screenshots. If the first-person flash is not at the muzzle (R1) I report with a screenshot and do not edit the model.

Loadout points (cost 2, Q4 unanswered): at implementation time I check whether P15bv.5 has merged. If yes I add the `weapon_glock18` cost-2 row and fix its wires; if not I leave a note in the PR for P15bv.5.

## 8. Disagreements and findings with the design

1. No blocking problem found. Verified: worktree clean, submodule at `tf-base-262`, glock17 file list matches design section 5, the `9mm` row (id 24, 120) is used only by Glock/MP5/TMP, source sounds exist (`glock18-1.wav`, four mono files), build folder exists.
2. The worktree has no `dist`, so the first evidence run needs a full engine + game build and import (long, but no design change).
3. Size warning: the design's 8.2 edits roughly 200+ lines across 14 test files; I do them as mechanical renames and review the diff for any non-rename change.
4. D6 detail I will follow: a retired token on the wire also means an older client keeps the version gate; no wire-format change. One risk: if P15bv.5 lands first and adds a "profile with unknown item is invalid" check, the rename must run before it (it does: it is in `ParseJson`).
5. Minor: the design says the import total is 359 (361 - 14 + 4 + 8); I recount from the script, not trust the number.
6. Open Q4 (cost 2) stays a coordination note, not blocking.

Awaiting approval before any code.
