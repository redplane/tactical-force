# P15bv.1: implementation plan (developer)

Task: scrollable loadout catalogue panel. Design: `architecture-design.md` (READY). Status: PLAN, awaiting human approval.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15bv1-loadout-catalogue-scroll` from `tf-base-257`, PR into `master`, merge, tag `tf-base-258`.

| File | Change |
|---|---|
| `game/primext/game_shared/tf_loadout_choice.h/.cpp` | Pure functions: `ScrollMaxRow`, `ClampScrollRow`, `ScrollRowAfterWheel`, `struct ScrollThumb`, `ThumbFor`, `RowForTrackClick`, `RowForThumbDrag` (signatures as in design section 4). |
| `game/primext/menu/tf_menu_style.h` | Replace `kMaxCards` 24 by `kVisibleCardRows` 7 and `kVisibleCards` 21; `kCardW` 184 -> 178; add `kScrollX` 984, `kScrollW` 10, `kTrackH`, `kMinThumbH` 24. |
| `game/primext/menu/tf_loadout_menu.h/.cpp` | 21 card widgets; `m_filtered` (all matching catalogue indices, no cap) and `m_scrollRow`; `Refresh` binds widget i to `m_filtered[m_scrollRow*3+i]` and hides widgets past the end; track and thumb `CMenuAction`s (hidden when no scroll or in game); `OnScroll`, `OnScrollTo`, `ScrollRow`, `ScrollMax`; wheel in `KeyDown` (PreJoin, no name edit, cursor inside the right panel rect); track click page scroll and thumb drag (mouse polled in `Draw`); `OnFilter` and `Show` reset the row, `OnCard`/`OnRemove`/`OnTab`/profile change keep and re-clamp it; `OnCardIndex` maps via `m_filtered`; `TFMENUSTATE` line: `cards=<filtered n> visible=<k> scroll=<row>/<max>`, marks and bans listed for all filtered items; all `kMaxCards` uses (arrays, loops at lines ~170, 213, 667, 693) switch to `kVisibleCards`. Test build only: `tf_dev_loadoutmenu` actions `scroll <n>`, `scrollto <row>`, `wheel <n>` (through `KeyDown`, cursor moved to panel centre), `card <visible index>`. |
| `game/primext/client/tf_loadout_selftest.cpp` | New `TestLoadoutScrollModel`, called after `TestLoadoutFilter` in the runner. |
| `plans/2026-12-14_2026-12-18/p15bv1-loadout-catalogue-scroll/implementation-plan.md` | this file. |

hl PR: branch `features/p15bv1-loadout-catalogue-scroll` from `main`: gitlink bump to `tf-base-258`, this plan, evidence notes (screenshots kept small or out of git). The plan folders of P15bv.2 to P15bv.5 (uncommitted in this worktree) are committed untouched with this PR as planning artifacts only; nothing in them is implemented here.

No mainui, engine, server, content or FGD change; no weapon added; no new cvar; no DB; no new environment variable (evidence runs set the existing `TF_LOADOUT_DIR`). SP/MP: menu-only, identical in both; in-game read-only screen unchanged.

## Test cases (`TestLoadoutScrollModel`, test build self-test)

- `ScrollMaxRow(items,3,7)`: 27 -> 2; 21 -> 0; 22 -> 1; 0 -> 0; -5 -> 0; cols 0 -> 0; rows 0 -> 0.
- `ClampScrollRow`: -1 -> 0; 5 (max 2) -> 2; 1 -> 1.
- `ScrollRowAfterWheel`: +1 from 0 -> 1; +10 -> max; -3 from 1 -> 0; non-scrolling list stays 0.
- `ThumbFor`: not shown at max 0; shown for 27 items with h = max(minThumbH, trackH*7/9); y = trackY at row 0; y+h = trackY+trackH at the last row; y monotonic in row; tiny track gives minThumbH.
- `RowForTrackClick`: above thumb -> row-7 clamped; below -> row+7 clamped; on thumb -> unchanged.
- `RowForThumbDrag`: top at trackY -> 0; at trackY+trackH-h -> max; beyond either end clamped; max 0 -> 0.
- Every tab reachable: for each `Filter`, n = matching catalogue rows: `(ScrollMaxRow(n,3,7)+7)*3 >= n`, and max 0 when n <= 21; the All tab (27) is covered.
- Branch coverage: every branch of the six functions (bad input guards, clamp low/high, shown/not shown, above/on/below thumb) is hit by the above.

Existing tests touched: none (no self-test pins `kMaxCards` or the card count; will confirm by grep and a full self-test run, known P13p precache failure aside).

## Evidence (test build, own dist in the worktree, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture / focus steal)

- Clean x64 real and test builds; self-tests green.
- `tf_dev_loadoutmenu filter All` + `state`: `cards=27 visible=21 scroll=0/2`; `scroll 1` -> 1/2; `scroll 5` -> 2/2; `place weapon_flashbang` works; `wheel 1` goes through `KeyDown`.
- Screenshots judged by eye: All top; All bottom (Desert Eagle / Five Seven / TMP whole, Knife / M61 / Flashbang whole, thumb at bottom); Primary bottom; Secondary, Melee, Grenade with no bar; a card click keeps the scroll position; tab change returns to top; Loadout marks, as_ bans and in-loadout colour on scrolled cards; in-game screen unchanged.
- Real build smoke run: open Loadouts, scroll All to bottom, no `Host_Error`.
- Final `kCardW`/bar geometry confirmed on a screenshot (D6).

## Result (implemented 2026-12-16)

Fork PR redplane/PrimeXT#259, merged (`428f8424`), tag `tf-base-258`. hl gitlink bumped to it. As planned, with these notes:
- Primary has 18 items (6 rows), so it fits the 7-row window and shows no bar (the plan's "Primary at the bottom" does not apply; only All, 27 items, scrolls today). The Equipment tab of P15bv.2 will scroll automatically when it has more than 21 items.
- `OnScrollTo` / `OnScroll` return false in game; the bar is hidden in game; the in-game screen is unchanged.
- Not driven by a real mouse in the agent run (no mouse capture): the wheel goes through the real `KeyDown( K_MWHEELDOWN )` with the cursor placed over the panel (`wheel` dev action); track click and thumb drag call the same `OnScrollTo` through the mainui `onReleased` / `onPressed` callbacks and `PollDrag` (`KEY_IsDown( K_MOUSE1 )`) and are covered by the pure `RowForTrackClick` / `RowForThumbDrag` self-test only. A human mouse check of the bar is recommended.
- The worktree needed `git submodule update --init` for `external/vcpkg`, `external/tracy` and `external/mainui_cpp/miniutl` (nothing committed).

Evidence (`evidence/extract-menu.txt`, `extract-real-smoke.txt`, `p15bv1_menu.cfg`, `p15bv1_real_smoke.cfg`; screenshots not committed, in `<worktree>\.tools\shots\p15bv1\`):
1. `tf_loadout_selftest: 228 passed, 0 failed` (includes TestLoadoutScrollModel).
2. All: `cards=27 visible=21 scroll=0/2 bar=1`; `scroll 1` -> 1/2; `wheel 5` -> 2/2; `place weapon_flashbang` ok at the bottom; `wheel -1` -> 1/2; `scrollto 0` -> 0/2.
3. Screenshots judged by eye: `_shot0000.png` All top (thumb at top, 7 whole rows, cards end above the panel edge); `_shot0003.png` All at the bottom (Desert Eagle / Five Seven / TMP row whole, Knife / M61 / Flashbang whole, thumb at the bottom, Loadout marks and in-loadout colour right); `_shot0004.png` Primary (18, no bar); `_shot0008.png` Grenade (2, no bar); Secondary and Melee likewise `bar=0` in the log.
4. Click keeps the position (All at 2/2, `place weapon_galil` -> still 2/2); a tab change resets (Primary -> `scroll=0/0`); `scroll` on a non-scrolling tab is refused.
5. Real-build smoke: `build-game.bat x64` `GAME x64 OK`; Loadouts opens pre-join (screenshot `p15bv1real`), bar shown under All, 0 `Host_Error`, `tf_dev_loadoutmenu` and `tf_loadout_selftest` unknown commands. Scrolling the real build needs a mouse (no dev command), so it was not scrolled there.
