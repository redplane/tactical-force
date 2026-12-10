# P15ax.1: implementation plan (developer, 2026-12-10)

Task: `plans/2026-12-07_2026-12-11/p15ax1-tf-version/` (`description.txt` + `architecture-design.md`, status READY). Phase: PLAN, waiting for approval.
Base: `main` 819a076, `game/primext` at `tf-base-189`, mainui fork at `tf-menu-base-2`. Worktree `D:\big-projects\hl-p15ax1` with its own `dist`
(never the human's `dist\x64`), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test` (and `game` for the smoke run).
Out of this task (settled by the human): the CLAUDE.md / agent-file wiring line about `tf_version.h` (design 3.5 second bullet) is NOT written.

## 1. Changes

Mainui fork `redplane/mainui_cpp` (branch `tf/p15ax1-version-corner` from `tf-menu-base-2`, PR into `tf-menu`, tag `tf-menu-base-3`):
- New `menus/ModHooks.h`, `menus/ModHooks.cpp`: generic `ModHooks::SetMainCornerText( const char * )` / `MainCornerText()` (zero-initialised `char[64]`, copies at most 63 bytes, nullptr clears).
- `menus/Main.cpp`: `CMenuMain::Draw` draws the text right-aligned, small font, one line above the engine version line, same margin, status-text colour; nothing when empty. No other change.

PrimeXT `game/primext` (branch `tf/p15ax1-tf-version` from `tf-base-189`, bumps `external/mainui_cpp` to `tf-menu-base-3`, PR into `master`, tag `tf-base-190`):
- New `game_shared/tf_version.h`, `game_shared/tf_version.cpp` (design 3.1: `Version`, `kVersion` 1.0.0, `kMinClient` 1.0.0, `UpperBound`, `Compare`, `static_assert`, `Verdict`, `Range`, `BuildRange`, `Parse`, `Check` x2, `Format`, `Label`, `VerdictName`). Pure, no engine dependency.
- New `client/tf_version_selftest.cpp` (`#ifdef TF_DEV_TESTS`, command `tf_version_selftest`, pattern of `tf_mode_selftest.cpp`).
- New `menu/tf_menu_hooks.cpp`: static registration at menu init: `ModHooks::SetMainCornerText( tf_version::Label() )` and log `TFVERSION menu ...`.
- `client/CMakeLists.txt` (add `tf_version_selftest.cpp`, `game_shared/tf_version.cpp`), `server/CMakeLists.txt` (add `game_shared/tf_version.cpp`), `CMakeLists.txt` menu target (add `game_shared/tf_version.cpp`, `menu/tf_menu_hooks.cpp`).
- `server/game.cpp` `GameDLLInit`: log `TFVERSION server <v> accepts <min> to below <upper> kind=<test|game>`.
- `client/hud.cpp` (beside `TF_Loadout_Init`): the same log with `client`, command `tf_version` (both builds), cvar `tf_dev_client_version` (string, default "", `TF_DEV_TESTS` only; stored and exposed through a small accessor `tf_version::ClientClaim()` in the client, used by P15ax.5/6; no effect on the corner or the constants).
- `TACTICAL_FORCE.md`: section "Version (P15ax.1)".

hl repo (branch `features/p15ax1-tf-version`): gitlink bump `game/primext` to `tf-base-190`, `evidence/` (self-test log, three TFVERSION lines, screenshots test + real, outside a game and Esc menu), this plan.

No FGD, loadout, data-file, import-script change (no weapon). No database, no environment variable, no README change.

## 2. Test cases (`tf_version_selftest`, all in the test build; one `Check( ok, name )` per line)

1. Constants: kVersion 1.0.0; kMinClient 1.0.0; BuildRange [1.0.0, 2.0.0); Compare( kMinClient, kVersion ) <= 0 (the compile-time `static_assert` is the second guard).
2. Check, today's range: 1.0.0, 1.0.1, 1.5.0, 1.99.99 Accepted; 0.9.9 TooOld; 2.0.0, 3.1.0 TooNew.
3. Numeric compare: 1.10.0 > 1.9.0, 1.0.10 > 1.0.9, equal gives 0, both directions (sign).
4. Malformed (Check -> Malformed, Parse false, no crash): nullptr, "", "1.0", "1.0.0.0", "1.0.0-beta", "v1.0.0", "a.b.c", "-1.0.0", "+1.0.0", "1..0", " 1.0.0", "1.0.0 ", "70000.0.0", "65536.0.0", "1.0.x", ".1.0", "1.0.". Boundary 65535.0.0 parses.
5. Parse: "01.0.0" -> 1.0.0; "0.0.0" ok; "12.34.56" fields right.
6. Format: 1.0.0 -> "1.0.0" (length 5); 12.34.56 round trips through Parse; buffers of 3 bytes, 5 bytes (exact fit needs the NUL: 0) and 6 bytes (ok); nullptr buffer / size 0 return 0.
7. UpperBound( 1.4.2 ) = 2.0.0; a range min 1.5.0 / version 2.1.0 accepts 1.5.0 and 2.9.9, TooOld 1.4.9, TooNew 3.0.0; the `Check( Version, ... )` overload agrees with the string overload.
8. Label() == "Tactical Force 1.0.0" (same pointer on a second call); VerdictName for all four values plus an out-of-range value ("").
9. Test build vs real build report the same version: the real build has no self-test, so the check is the `tf_version` command output and the TFVERSION lines of both builds (evidence), equal by construction (one header).

Branch coverage: every branch of Parse (null, empty, each separator/digit/overflow/trailing failure), Check (malformed, old, new, accepted), Format (fit / no fit / bad args), VerdictName (each case + default) is hit by the cases above. Not unit-testable: the menu draw and the engine log lines: covered by evidence.

## 3. Existing tests touched

None.

## 4. Evidence

`tf_version_selftest` all PASS (test build, `TF_EXPECT_KIND=test`); listen-server start log with `TFVERSION server`, `TFVERSION client`, `TFVERSION menu` (1.0.0 accepts 1.0.0 to below 2.0.0, kind=test and kind=game); `tf_version` output in the real build; 1600x900 screenshots of the main menu and the Esc menu in a game, test and real builds, checked by eye against the engine version line and the buttons (corner text must not cover either); real-build smoke run (SP map and listen server with a second client, no Host_Error).

## 5. Questions

None needing the human. Note: P15ax.2 edits the same `menus/Main.cpp`; this task goes first, so P15ax.2 rebases on `tf-menu-base-3`.

## 6. Implemented (2026-12-10): result and deviations

- Fork PR redplane/mainui_cpp#2 merged, tag `tf-menu-base-3`; PrimeXT PR redplane/PrimeXT#191 merged, tag `tf-base-190` (bumps `external/mainui_cpp` to `tf-menu-base-3`).
- Deviation 1: the mainui fork also got `ModHooks::SetInitCallback` / `RunInitCallback` (called at the end of `UI_Init`, one line in `BaseMenu.cpp`), because the `TFVERSION menu` line cannot be logged at static-init time (engine functions are not ready). Generic, no mod names.
- Deviation 2: new `client/tf_version_client.{h,cpp}` holds the client init (log line, `tf_version`, `tf_dev_client_version`, `TF_Version_ClientClaim()`); `tf_version_selftest` is registered from `hud_spread_debug.cpp` like the other self-tests. `tf_version::InfoLine` formats the log line (extra self-test case).
- Tests: `tf_version_selftest` 33 passed, 0 failed (test build). Real build smoke: SP map and listen server (`maxplayers 4`), no Host_Error / Sys_Error; the TFVERSION lines of server, menu and client read 1.0.0 accepts 1.0.0 to below 2.0.0 in both builds. A second client was not connected (no handshake yet in this task).
- Evidence: `evidence/` (screenshots of the main menu outside a game and the Esc menu in a game, test and real; logs). The corner text sits above the engine version line, right-aligned, covering neither it nor a button.
- Run with a worktree `D:\big-projects\hl-p15ax1` and its own `dist\x64` (copied from the main dist), `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`.
