# P15bt.1: implementation plan (Phase 1, awaiting approval)

Design: `architecture-design.md` (approved 2026-12-16) with the D2 change in `human-answers.md` (option B). No database, API or environment variable change. No mainui, engine, server or content change.

## Branches / PR

- Fork `redplane/PrimeXT`: `tf/p15bt1-dropdown-close-outside` from tag `tf-base-256` (re-check the latest `tf-base-N` before the PR; rebase if newer), PR into `master`, merge, tag `tf-base-N+1`.
- hl: `features/p15bt1-dropdown-close-outside` from `main`, in my own worktree and own `dist` (never `D:\big-projects\hl` main checkout, its `game/primext`, or `dist\x64`). The PR bumps the `game/primext` gitlink and adds this plan, `human-answers.md` and `evidence/`. Backport trailers: none.

## Rule change from option B (D2)

`tf_dropdown_rule` (pure, no mainui include):

```
enum class PressAction : unsigned char { PassOn, CloseAllAndSwallow, CloseAllThenPassOn };
PressAction OnMousePress( bool anyOpen, bool cursorInOpenList, bool cursorOnOtherDropDownButton );
```
- `!anyOpen` -> PassOn.
- cursor inside the open list rect (button and item rows; checked first, so a button covered by the open rows counts as inside) -> PassOn.
- else cursor on another drop-down's closed button -> CloseAllThenPassOn (close the open list, then the screen dispatches the press and the release normally; mainui opens the clicked list on its release, so exactly one list is open afterwards and none is open in between).
- else -> CloseAllAndSwallow.

`CTFDropDownGroup::KeyDown` computes the two bools from the rects (`m_scPos`/`m_scSize` of the open list; the other lists' closed button rects), calls the rule, and for CloseAllThenPassOn returns false after `CloseAll()` (not swallowed, `m_swallowRelease` false). `EscapeClosesList`, `SwallowRelease`, `KeepAfterKey` (D5 stays as a safety net) unchanged. The earlier D2 wording is superseded.

## Changes

Fork `game/primext/`:
- new `game_shared/tf_dropdown_rule.h`, `game_shared/tf_dropdown_rule.cpp` (rule above + Escape, release, KeepAfterKey).
- new `menu/tf_menu_dropdown.h`, `menu/tf_menu_dropdown.cpp` (`CTFDropDownStr` exposing `IsOpen()` and the rect reads, `CTFDropDownGroup` with Add(d, tag), OpenList, OpenName, CloseAll, KeyDown, KeyUp, BeforeKey, AfterKey).
- `menu/tf_create_server_menu.{h,cpp}`: `play`, `map`, `botDiff` become `CTFDropDownStr`, `m_drops` group (tags `play`, `map`, `botdiff`), `KeyDown` / `KeyUp` overrides, `Show()` / `Hide()` call `CloseAll()`; test-build dev commands `click <play|map|botdiff|room|bots|empty|mapitem N>`, `escape`; `TFCREATESTATE` gains ` open=<play|map|botdiff|none> openCount=<n>`.
- `menu/tf_join_server_menu.{h,cpp}`: `modeFilter` becomes `CTFDropDownStr`, group (tag `filter`), same overrides and Show/Hide; dev commands `click <filter|table|empty>`, `escape`; `TFJOINSTATE` gains ` open=<filter|none>`.
- `menu/tf_menu_entry.cpp`: help comments (lines ~96, ~105) for the new dev sub-commands.
- `CMakeLists.txt` (menu sources: the rule and the new menu files), `client/CMakeLists.txt` (rule + `client/tf_dropdown_selftest.cpp`), the client file registering `tf_create_server_selftest` (add `TF_Dropdown_RegisterSelfTest`).
- new `client/tf_dropdown_selftest.cpp` (test build only), command `tf_dropdown_selftest`.
- `TACTICAL_FORCE.md` menu section: one list open, a click outside or Escape closes it, a click on another drop-down switches to it.

No FGD, weapon, loadout, data-file or asset change (not a weapon task).

## Test cases (`tf_dropdown_selftest`, test build)

- `TestPress`: none open -> PassOn for inside / outside / on-other-button; open + inside -> PassOn; open + inside + also on other button flag -> PassOn (inside wins); open + outside + on other button -> CloseAllThenPassOn; open + outside + not on a button -> CloseAllAndSwallow.
- `TestEscape`: open -> true; none -> false.
- `TestRelease`: swallowed + left -> true; swallowed + other key -> false; not swallowed -> false; (CloseAllThenPassOn is never swallowed -> false).
- `TestKeepAfterKey`: count 0 -> -1; none open -> -1; one stays open, no change -> it; one open, another opens by key -> the new one; two newly open -> the lower index.
- `TestGroupDispatch` (uses the real controls only through the group, no mainui window needed beyond constructing): option B sequence yields exactly one open list after the click and zero in between; empty-space click ends with none open and press and release swallowed; Escape with list open swallowed and closes; Escape with none open not swallowed; `CloseAll` on Show / Hide.

Existing tests touched: none. `tf_create_server_selftest` must still pass.

## Evidence (test build; own worktree dist; `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`); screenshots in `evidence/`

1. `tf_dropdown_selftest` and `tf_create_server_selftest`: 0 failures (log lines).
2. One list open: `click play` -> screenshot, Game play list open, `open=play openCount=1`.
3. Click another drop-down (option B): while Game play is open, `click map` -> screenshot: only the Map list open, no overlap, `open=map openCount=1`; same with `click botdiff` from Map.
4. Click empty space: `click empty` -> screenshot, closed, `openCount=0`. `click botdiff` then `click room` -> closed, the Room field not focused (swallowed); then `click room` focuses it (next click acts normally).
5. Escape: `click play`, `escape` -> list closed, Create server screen still shown (`TFCREATESTATE` and screenshot); `escape` again -> the screen closes.
6. Inside clicks: `click play` twice -> closed on its own button; `click map`, `click mapitem 1` -> map changes, `openCount=0`.
7. `opendrop play`, `cancel`, reopen -> `openCount=0` (D6).
8. Join server filter: `click filter` -> open screenshot; `click table` -> closed, no selection change; `click filter`, `escape` -> closed, the screen stays.
9. Real-build smoke (`build-game.bat x64`): Create server and Join server open, a list opens and closes, no `Host_Error`, `tf_dev_*` / `tf_dropdown_selftest` absent. Both builds: `build-game.bat x64 test` and `build-game.bat x64` succeed.

Screenshots are compared against the expectation (one list only, no overlap) before being called done. SP / MP: menu only, no gameplay rule.

## Open points for approval

1. `description.txt` acceptance criterion 2 contradicts option B (see `human-answers.md`); the product-owner needs to edit it. I did not.
2. Dev command `mapitem N` needs the open list's row geometry; I will read it from the control's item rect (a read-only accessor in `CTFDropDownStr`), no mainui edit.

## Result (implemented 2026-12-16)

Fork PR redplane/PrimeXT#258, merged, tag `tf-base-257` (commit `1c1858ff`). hl gitlink bumped to it. Deviations from the plan above:
- `TestGroupDispatch` is not a client self-test: the group needs mainui, which the client does not link. The group's dispatch (option B, swallow, Escape, Show/Hide) is proven by the evidence run through the screen's real `KeyDown` / `KeyUp` instead. The client self-test `tf_dropdown_selftest` covers the rule (19 checks: `TestPress`, `TestEscape`, `TestRelease`, `TestKeepAfterKey`).
- Dev click targets take one argument: `click mapitem1` (not `mapitem 1`). Escape evidence uses the real `tf_dev_menukey escape` (UI_KeyEvent path).
- Geometry note: an open list drops down over the buttons below it, so a click there is "inside the list" (it picks the row, as before). Option B shows on a button the open list does not cover: from Map click Game play (above); from Game play click Bot difficulty (below its list); from Bot difficulty click Map.
- `description.txt` was not edited by me; the human confirmed the option-B wording of criterion 2, the product-owner makes the edit.

Evidence (`evidence/extract-menu.txt`, `extract-real-smoke.txt`, cfgs; screenshots are not committed, in `D:\big-projects\hl-p15bs2\.tools\shots\p15bt1\` and `p15bt1real\`):
1. Selftests: `tf_dropdown_selftest: 19 passed, 0 failed`; `tf_create_server_selftest: 71 passed, 0 failed`.
2. One list open: `_shot0010.png` Game play list open (`open=play openCount=1`); click Game play again -> `open=none`.
3. Click another drop-down: Map open (`_shot0011.png`), click Game play -> `open=play openCount=1` (`_shot0012.png`); click Bot difficulty -> `open=botdiff openCount=1` (`_shot0013.png`); click Map -> `open=map openCount=1` (`_shot0014.png`). Click on a button under the open list -> inside the list (`open=none`, row picked).
4. Click empty space: `open=none` (`_shot0015.png`). Click Bots checkbox with a list open: closed, `bots=fill` unchanged (swallowed, `_shot0016.png`); next click `bots=off`; again `bots=fill`. Click Room with a list open: `open=none`.
5. Escape: Game play open, `tf_dev_menukey escape` -> `open=none`, `TFMENUITEMS menu=CTFCreateServerMenu` (screen stays, `_shot0017.png`); second Escape -> `menu=CMenuMain`.
6. Inside clicks: Game play twice -> closed; Map click then `mapitem1` -> map `de_dust2_cz`, `openCount=0` (`_shot0018.png`).
7. `opendrop play`, `cancel`, `open` -> `open=none openCount=0`.
8. Join server: filter open `_shot0019.png` (`open=filter`); click table -> `open=none`, 0 rows unchanged (`_shot0020.png`); filter + Escape -> `open=none`, `menu=CTFJoinServerMenu` (`_shot0021.png`); filter + empty click -> `open=none`.
9. Real-build smoke: Create server and Join server open (`p15bt1real\_shot0000.png`, `_shot0001.png`), 0 `Host_Error`, `tf_dev_createserver` and `tf_dropdown_selftest` unknown commands. Test and real builds: `GAME x64 OK`.
