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
