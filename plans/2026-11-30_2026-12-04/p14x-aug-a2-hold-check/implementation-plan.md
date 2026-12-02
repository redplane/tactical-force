# P14x - AUG A2 third-person hold check: implementation plan (Phase 1 only)

- **Task:** P14x, Feature F14.21. Design approved by the human 2026-12-02, including Q-X1 (test-build-only `tf_dev_hold`). Plan gates waived; Phase 1 proceeds
  without stopping. **Phase 2 (changing the AUG's hold) is NOT part of this work: it waits for the human's pick** (K / C1 / C2).
- **Scope of Phase 1:** one test-build-only dev command, one new self-test, the screenshot comparison and the recommendation. No real-game behaviour change.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p14x-aug-hold-check` from `tf-base-105` (tags re-fetched right before tagging; P14v / P14w may have taken the next numbers).

| File | Change |
|---|---|
| `game_shared/weapons/tf_player_anim.h` / `.cpp` | `#ifdef TF_DEV_TESTS`: `struct DevHold`, `SetDevHold`, `GetDevHold`, `ApplyDevHold` (the pure decision). |
| `game_shared/weapon_context.cpp` | `PlayerAnimExtension` applies `ApplyDevHold` under `TF_DEV_TESTS` (the player's `CurrentAnimExtension` goes through it). |
| `game_shared/npc/tf_npc_player.cpp` | `ExtensionFor` applies `ApplyDevHold` under `TF_DEV_TESTS` (devplayer NPC). |
| `server/npc/npc_dev_player.cpp` | `tf_dev_hold <weapon-code> <hip-ext> [<scoped-ext>] \| off` (no argument prints the row); an unknown code or an extension over 31 characters prints usage and changes nothing. Already inside `#ifdef TF_DEV_TESTS`. |
| `client/tf_player_anim_selftest.cpp` | new `TestDevHold`. |
| `TACTICAL_FORCE.md` | the test-build command list names `tf_dev_hold`. |

hl (`features/p14x-aug-hold-check`): submodule pointer bump to the new `tf-base-N`, this plan, `evidence/` (small JPEG crops + `report.md`).
No FGD change, no back-weapon or ground data file, no accuracy row (no weapon is added).

## Test cases

`TestDevHold` (client self-test, test build): `ApplyDevHold` with a null row; another weapon id; hip override unscoped; scoped with no scoped member falls back
to hip; scoped member used only when scoped; empty hip returns the resolved extension; `SetDevHold( nullptr )` clears and `SetDevHold` copies; live
`CAugA2WeaponContext`: `ak47` with no override, `carbine` with one, `rifle` scoped with the hybrid row, the AWP unaffected, `ak47` after clearing.
Command branches (usage, `off`, print) are checked by hand in the log (no console harness for server commands exists).
Also: clean x64 build of the test and the real game; the real build has no `tf_dev_hold`; the player-anim self-test passes; a logged smoke run, no `Host_Error`.

## Existing tests touched

None.

## Database / environment

None. No new environment variables.

## Evidence plan

Per the design (3.2): `fy_dust_c11`, devplayer NPC with the AUG (stand / crouch / fire, `tf_npc_camside`) and the player in third person for the real scoped path;
three holds (today `ak47`/`rifle`, CS `carbine`, hybrid `carbine`/`rifle`), standing and crouched, side and front; side-by-side sheets with the recommendation.
Built and run only in the own worktree `D:\big-projects\hl-p14x` (own `dist`); the user's `dist\x64` is untouched.

---

# Phase 2 (2026-12-02): the AUG A2 is held `carbine` unscoped and `rifle` scoped (the human's pick C2)

Gates waived; the human's pick also confirms the existing-test changes below. The FAMAS and every other weapon keep their hold.

## Changes

Fork branch `tf/p14x-aug-hold-phase2` from `tf-base-108`, merged, tagged `tf-base-109` (tags re-fetched right before tagging).

| File | Change |
|---|---|
| `game_shared/weapons/tf_player_anim.cpp` | new `kMarksmanSet = { "carbine", "rifle", true }`; the `MarksmanRifle` class row uses it (the AUG A2 is the only marksman rifle; Rifle and SniperRifle keep `kRifleSet`). |
| `game_shared/weapons/aug_a2.h` | `AUGA2_HOLD_EXT` = `"carbine"` (the registry `holdExt`, so the NPC hold follows through `ExtensionFor`). |
| `TACTICAL_FORCE.md` | the class table: `MarksmanRifle` row `carbine` / `rifle`. |

The reload pose follows the hip hold: `{ref,crouch}_reload_carbine` (exists in `terror.mdl`, the P90 uses it); the 3.3 s scaling is unchanged.

## Test cases / existing tests touched (confirmed by the human's pick)

- `client/tf_player_anim_selftest.cpp`: `TestClassRows` MarksmanRifle = `{ carbine, rifle, reload }`; `CheckScoped` gets a `hip` parameter (default `ak47`; the AUG passes `carbine`), so the AUG's unscoped and holstered checks expect `carbine`; `TestReloadRateLive` AUG sequence name `carbine`; `TestDevHold` (my P14x Phase 1 test): the AUG with no override is `carbine`, and the override row now uses `ak47` as the visible difference.
- `client/tf_npc_selftest.cpp`: the registry-vs-literal list row `aug-a2` = `carbine`.
- `TestHoldExtRegistry` (P14w) holds unchanged: it compares the registry with `AUGA2_HOLD_EXT` and the NPC rule with the player's resolved extension.
- Full test-build self-test run, real-build smoke run, `TFPANIM` log line on the real scoped path (`ext=carbine->rifle zoomed=1`).

No FGD, data file, accuracy row, database or environment change.

## Phase 2 results (2026-12-02)

- Fork PR redplane/PrimeXT#110 merged (merge `8242343a`), tag `tf-base-109`; the hl gitlink is bumped to it.
- Test build, all client self-tests run in one listen-server session: player_anim 153, npc 377, weapons 882, accuracy 333, trigger 504, scope 127, crosshair 211, hud 163, minimap 101, nav 145, occlusion 54, studio_blend 19: 0 failed.
- Evidence `evidence/p2-1-aug-hold-sheet.jpg` (devplayer NPC with the AUG, side view, `tf_npc_camside`): unscoped standing and crouched = `carbine` (the default now); scoped standing and crouched forced with `tf_dev_hold aug-a2 rifle`, as in Phase 1 (the unscoped crouched frame caught the NPC turning slightly toward the camera).
- Real build (`TF_EXPECT_KIND=game`): single-player `fy_dust_c11` with `give weapon_auga2`, zoom on and off: `TFPANIM ext=onehanded->carbine zoomed=0`, `ext=carbine->rifle zoomed=1`, `ext=rifle->carbine zoomed=0`; a `+maxplayers 4` listen-server start: no `Host_Error`, no crash. (No second client was connected.)
- Note: `TestBackPenetration` crashes the renderer when run while the map is still loading (Host_ClientBegin); run the self-tests a few hundred frames after the map starts. Not caused by this change.
