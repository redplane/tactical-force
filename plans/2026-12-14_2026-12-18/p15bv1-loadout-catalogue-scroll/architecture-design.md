# P15bv.1: Loadout screen: the catalogue on the right scrolls: architecture design

- **Task:** P15bv.1 (`plans/2026-12-14_2026-12-18/p15bv1-loadout-catalogue-scroll/`). Feature: F15bv.1.
- **Depends on:** P15bt.1 (done). First task of the P15bv series; P15bv.2 (Equipment tab) builds on it.
- **Branches:** fork `tf/p15bv1-loadout-catalogue-scroll` from the latest `tf-base-N` (at design time `tf-base-257`), PR into `master`, tag `tf-base-N+1`; hl `features/p15bv1-loadout-catalogue-scroll` (gitlink, plan, evidence). **No mainui change** (no `tf-menu-base` tag), no engine, server or content change, no new cvar.
- **Status: READY.** No existing test changes (the change is in the menu and in new pure functions; no self-test pins the card count or `kMaxCards`).
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

Every catalogue item of every filter tab can be reached on the loadout screen: the card grid on the right is a fixed window of whole rows that scrolls by mouse wheel and a scroll bar.

## 2. Cause

`CTFLoadoutMenu::Refresh` (`menu/tf_loadout_menu.cpp`) makes one card per matching catalogue row, capped at `tf_menu_style::kMaxCards` = 24, at `kCardY0 + ( i / 3 ) * kCardStepY` (152 + row x 76). The right panel ends at y 690 (`kRightY 98 + kPanelH 592`), so rows 0 to 6 fit (row 6 ends at 676), row 7 (cards 21 to 23: Desert Eagle, Five Seven, TMP under "All") starts at 684 and is cut, and catalogue rows 25 to 27 (Knife, M61, Flashbang) are past the cap and never made. Nothing scrolls.

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Own scrolling, not mainui's | mainui's `CMenuScrollView` is unfinished (prints `Drawn: / Skipped:` every frame with `Con_NPrintf`, its `m_iMax` sums item positions, no wheel, drag only). Changing it would be a mainui fork PR. The screen scrolls its own card window instead (D2); no mainui edit. |
| D2 | Virtual card window | The screen keeps **21 card widgets** (`kVisibleCardRows` 7 x `kCardCols` 3, all whole inside the panel). `Refresh` builds the full filtered list (`m_filtered`, catalogue indices, no cap) and binds visible widget `i` to `m_filtered[ m_scrollRow * 3 + i ]`. A widget past the end is hidden. `m_cardClass[i]` etc. stay per widget, filled from the bound item. |
| D3 | Scroll unit | Whole rows. `m_scrollRow` in `[0, ScrollMaxRow]`; `ScrollMaxRow = max( 0, ceil( n / 3 ) - 7 )`. A tab with `ScrollMaxRow == 0` shows no bar and ignores the wheel. |
| D4 | Mouse wheel | `KeyDown`: `K_MWHEELDOWN` / `K_MWHEELUP` while `Mode::PreJoin`, no name edit open, and the cursor (`uiStatic.cursorX/Y`) inside the right panel's screen rect (`m_rightPanel.GetRenderPosition()` / `GetRenderSize()`): one row per notch, clamped, `Refresh`, return true. Elsewhere the key is passed on as today. |
| D5 | Scroll bar | Two filled `CMenuAction`s at the panel's right edge: the track (`kScrollX` 984, `kCardY0` 152, w `kScrollW` 10, h `kTrackH` 524 = 7 x 76 - 8) and the thumb (height `trackH x 7 / rows`, at least `kMinThumbH` 24; position from `ThumbFor`). A left click on the track above the thumb scrolls up one page (7 rows), below it one page down. Pressing on the thumb starts a drag: while `K_MOUSE1` is down (polled in `Draw`, as mainui's own controls do) the row follows `RowForThumbDrag` of the cursor's y; release ends it. Hidden when D3 says no scrolling. Colours `Button()` (track) and `Amber()` (thumb), through `Look()` (P15az.3 see-through set; the bar is pre-join only anyway). |
| D6 | Room for the bar | `kCardW` 184 -> 178 (grid 428 to 978), bar at 984 to 994, panel edge 1000. `FitText( displayName, 20 )` still fits every name (`TestLoadoutFitText` checks the 20-character rule, not the pixels). Final values judged on a screenshot. |
| D7 | Keeping / resetting the position | `OnFilter` sets `m_scrollRow = 0`. `Show()` sets it to 0 (with the filter reset it already does). `OnCard`, `OnRemove`, `OnTab`, profile changes keep it and re-clamp it (`ClampScrollRow`) in `Refresh`. |
| D8 | Pure model | The arithmetic of D3 to D5 is pure, in `game_shared/tf_loadout_choice.{h,cpp}` (already built into the menu, client and server), so the client self-test covers it. |
| D9 | In game | Unchanged: in game the catalogue, the filters and the bar are hidden (read-only screen). |
| D10 | Evidence line | `TFMENUSTATE` changes: `cards=<n>` becomes the filtered count (27 under All today, was the capped 24), plus ` visible=<k> scroll=<row>/<max>`; the marks and bans are listed for every filtered item, not only the visible ones (so the evidence does not depend on the scroll position). |

## 4. Contract

`game_shared/tf_loadout_choice.h` (new, pure; `cols`, `visibleRows` > 0, `items` >= 0; any other input is clamped as written):

```
// P15bv.1: the scrolling card window of the loadout screen (whole rows)
int ScrollMaxRow( int items, int cols, int visibleRows );			// max( 0, ceil( items / cols ) - visibleRows ); 0 for items <= 0 or bad cols / visibleRows
int ClampScrollRow( int row, int items, int cols, int visibleRows );		// row clamped to [0, ScrollMaxRow]
int ScrollRowAfterWheel( int row, int notches, int items, int cols, int visibleRows );	// notches > 0 = down; one row per notch, clamped
struct ScrollThumb { bool shown; int y; int h; };
ScrollThumb ThumbFor( int row, int items, int cols, int visibleRows, int trackY, int trackH, int minThumbH );	// shown false when ScrollMaxRow == 0
int RowForTrackClick( int row, int clickY, const ScrollThumb &thumb, int items, int cols, int visibleRows );	// above the thumb: - visibleRows; below: + visibleRows; on it: row; clamped
int RowForThumbDrag( int thumbTopY, int trackY, int trackH, int thumbH, int items, int cols, int visibleRows );	// the row whose thumb top is nearest thumbTopY, clamped
```

`menu/tf_menu_style.h`: `kMaxCards` 24 is replaced by `kVisibleCardRows = 7`, `kVisibleCards = kCardCols * kVisibleCardRows` (21); `kCardW` 178; new `kScrollX = 984, kScrollW = 10, kTrackH = kVisibleCardRows * kCardStepY - ( kCardStepY - kCardH ), kMinThumbH = 24`.

`menu/tf_loadout_menu.h` (additions):

```
bool OnScroll( int notches );		// the wheel and tf_dev_loadoutmenu; false when the tab does not scroll or the screen is in game
bool OnScrollTo( int row );		// the bar (track click / drag) and tf_dev_loadoutmenu; clamped; false in game
int ScrollRow( void ) const;
int ScrollMax( void ) const;
// private
std::vector<int> m_filtered;		// catalogue indices of the current filter (no cap)
int m_scrollRow = 0;
bool m_dragging = false; int m_dragGrabDy = 0;
CMenuAction m_scrollTrack, m_scrollThumb;
```

The arrays sized `kMaxCards` become `kVisibleCards`. `OnCardIndex( i )` maps the visible index to `m_filtered[ m_scrollRow * 3 + i ]` (bound at `Refresh`, so a click always places the item it shows).

## 5. Tests to define

### 5.1 New client self-test (`client/tf_loadout_selftest.cpp`, added to the runner list after `TestLoadoutFilter`)

`TestLoadoutScrollModel()`:
- `ScrollMaxRow`: 27 items / 3 cols / 7 rows -> 2; 21 -> 0; 22 -> 1; 0 -> 0; -5 -> 0; cols 0 or rows 0 -> 0.
- `ClampScrollRow`: -1 -> 0, 5 -> max, 1 -> 1.
- `ScrollRowAfterWheel`: +1 from 0 -> 1, +10 -> max, -3 from 1 -> 0; a non-scrolling list stays 0.
- `ThumbFor`: not shown at max 0; shown with h = max( minThumbH, trackH x 7 / 9 ) for 27 items; y = trackY at row 0, y + h = trackY + trackH at the last row; monotonic in row.
- `RowForTrackClick`: above the thumb -> row - 7 clamped, below -> row + 7 clamped, on the thumb -> unchanged.
- `RowForThumbDrag`: thumb top at trackY -> 0; at trackY + trackH - h -> max; beyond either end clamped.
- **Every tab is reachable:** for each `Filter`, with n = number of matching rows: `( ScrollMaxRow( n, 3, 7 ) + 7 ) * 3 >= n` (the last item is on a visible row at the max scroll) and `ScrollMaxRow( n, 3, 7 ) == 0` when n <= 21.

### 5.2 Existing tests that must change

None.

### 5.3 Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat`, 1600x900)

- Self-tests green (apart from the known P13p precache failure, if still open).
- Pre-join, main menu > Loadouts, scratch profile: `tf_dev_loadoutmenu filter All` then `state`: `cards=27 visible=21 scroll=0/2`; `scroll 1` (new dev action, `OnScroll`) -> `scroll=1/2`; `scroll 5` -> `2/2`; `place weapon_flashbang` works and the screenshot at the max scroll shows the Knife, M61 and Flashbang cards whole inside the panel and the thumb at the bottom.
- Screenshots: All at the top, All at the bottom (Desert Eagle / Five Seven / TMP row whole), Primary at the bottom, Secondary / Melee / Grenade (no bar). One real mouse-wheel check by the human or a scripted wheel (`tf_dev_loadoutmenu wheel 1`, which goes through `KeyDown( K_MWHEELDOWN )` with the cursor placed over the panel).
- Real build: open the Loadouts screen, scroll All to the bottom, no `Host_Error` (smoke).
- New dev actions (test build only, `menu/tf_loadout_menu.cpp` `TFDevLoadoutMenu_f`): `scroll <notches>`, `scrollto <row>`, `wheel <notches>` (through `KeyDown` with the cursor moved to the panel centre), `card <visible index>` (through `OnCardIndex`).

## 6. Files to change

| File | Change |
|---|---|
| `game/primext/game_shared/tf_loadout_choice.{h,cpp}` | the six pure functions of section 4 |
| `game/primext/menu/tf_menu_style.h` | D5 / D6 constants, `kMaxCards` -> `kVisibleCards` |
| `game/primext/menu/tf_loadout_menu.{h,cpp}` | D2 to D7, D10, the dev actions |
| `game/primext/client/tf_loadout_selftest.cpp` | `TestLoadoutScrollModel` |
| `plans/2026-12-14_2026-12-18/p15bv1-loadout-catalogue-scroll/implementation-plan.md` | the developer's plan (evidence list, screenshots kept out of git if large) |

## 7. Done when

Clean x64 builds (real and test), the new self-test passes, the evidence above is in the PR, the fork PR is merged and tagged, and the hl PR bumps the gitlink.
