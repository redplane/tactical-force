# P15ce.8: Create server: a click on an option selects that option: architecture design

- **Task:** P15ce.8 (`plans/2026-12-21_2026-12-25/p15ce8-create-server-option-click/`). No `description.txt`; the requirement is the human's words.
- **Depends on:** none. P15ce.9 (32 players) changes the same screen and is built after this one.
- **Branches:** fork `tf/p15ce8-create-server-option-click` from the latest `tf-base-N`; hl `features/p15ce8-create-server-option-click`. No
  mainui change (the fix is in the TF screen, `menu/`).
- **Status: APPROVED** by the human 2026-12-22. No existing test changes. Build order: 4th (before P15ce.9).
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318), mainui fork `aa7595f`.

## Requirement (the human's words)

> In create server menu, when I click on an option like max player, the next option will be selected. Let say, now, the max player is 8, and I click
> 16, 10 was selected instead of 16. The same behavior for rounds. Fix it.

## Goal

On the Create server screen a click on a value of a segmented row (Rounds, Players, Kill limit, Time limit) selects that value.

## Findings (code)

- Rounds (`target`), Players (`players`), the two Kill limit rows (`tdmKills`, `ffaKills`) and Time limit (`matchTime`) are mainui `CMenuSwitch`
  rows (`menu/tf_create_server_menu.cpp:111`, filled at `:206-230`).
- `CMenuSwitch` defaults to `bMouseToggle = true` (`external/mainui_cpp/controls/Switch.cpp:26`). With it, a click anywhere on the row
  **cycles to the next value** (`IsNewStateByMouseClick`, `Switch.cpp:67-73`: `state++`) instead of looking at the segment under the cursor
  (`:76-82`). The screen never sets it to false: 8 -> click on 16 -> 10. This is the reported bug, on all five rows.
- The Join server screen already sets `tabs.bMouseToggle = false; tabs.bKeepToggleWidth = true;` for its tabs
  (`menu/tf_join_server_menu.cpp:309-310`), the pattern to follow.
- With `bMouseToggle = false` a click on the value already selected changes nothing (no event, no sound), which is right.

## Decisions

| # | Decision |
|---|---|
| D8.1 | In the screen's `_Init`, for `target`, `players`, `tdmKills`, `ffaKills` and `matchTime`: `bMouseToggle = false; bKeepToggleWidth = true;` (equal segments, so the short labels "5" and "13" are as easy to hit as the others). No mainui change. |
| D8.2 | The test-build `DevClick` (`menu/tf_create_server_menu.cpp:637-663`, the real KeyDown / KeyUp path) gains targets for a segment: `click players:16`, `click target:13`, `click tdmkills:150`, `click ffakills:60`, `click time:30` (cursor at the centre of that segment). |
| D8.3 | SP / MP: menu only (the Create server screen starts a multiplayer game). |

## Contract

```cpp
// menu/tf_create_server_menu.cpp (test build): DevClick( "<row>:<value>" ) -> "ok" | "refused unknown-target" | "refused unknown-value"
```

## Tests to define

- Menu evidence (test build, `tf_dev_createserver` commands that already exist): from players 8, `click players:16` -> `TFCREATESTATE ... players=16`;
  from 16 `click players:2` -> 2; `click players:2` again -> stays 2; rounds 9 -> `click target:13` -> 13 and `click target:5` -> 5; the same for the
  kill and time rows of TDM and FFA. Screenshots of the form after real mouse clicks on Players 16 and Rounds 13 (run by the developer by hand in the
  test build; `TF_LOADOUT_DIR` scratch). Real-build smoke run.

## Existing tests that must change

None.

## Files to change (fork)

`menu/tf_create_server_menu.cpp`; `TACTICAL_FORCE.md` (Create server: a click selects the value under the cursor).

## Open questions

None.

## Done when

Every segmented row selects the clicked value (evidence lines and screenshots); clean builds.
