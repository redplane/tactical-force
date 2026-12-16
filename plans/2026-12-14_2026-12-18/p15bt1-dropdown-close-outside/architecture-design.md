# P15bt.1: Menu drop-downs: only one open, a click outside closes it: architecture design

- **Task:** P15bt.1 (`plans/2026-12-14_2026-12-18/p15bt1-dropdown-close-outside/`). Feature: F15bt.1.
- **Depends on:** P15bs.2 (done, fork `tf-base-256`, hl PR #296).
- **Branches:** fork `tf/p15bt1-dropdown-close-outside` from `tf-base-256` (or the latest `tf-base-N`), PR into `master`, tag `tf-base-N+1`; hl `features/p15bt1-dropdown-close-outside` (gitlink, plan, evidence). **No mainui change** (no `tf-menu-base` bump), no engine, server or content change, no cvar.
- **Status: READY.** No existing test changes.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

On every TF menu screen at most one drop-down list is open, and a click outside it (or Escape) closes it without doing anything else.

## 2. Cause

The lists are mainui's `CMenuDropDownStr` (`external/mainui_cpp/controls/DropDown.cpp`). It toggles only on a left-button release while it has mouse focus (`KeyUp`), so a click elsewhere never closes it; a click on a second drop-down opens that one too, and the two open lists overlap. Escape reaches `CMenuBaseWindow::KeyDown`, which hides the whole screen. `m_isOpen` is `protected` with no getter, but `MenuClose()` is public, so a thin subclass in our code can read it: the fix lives entirely in PrimeXT `menu/`.

Affected screens (grep of `menu/` for `CMenuDropDown`): **Create server** (`play`, `map`, `botDiff`) and **Join server** (`modeFilter`; one list, so no overlap, but a click outside does not close it). **Loadout** (no drop-down) and **Customize** (crosshair rows are `CMenuSpinControl`, no list) are not affected.

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Click outside | A left-button **press** while a list is open and the cursor is outside that list's rect (`m_scPos` / `m_scSize`, which cover the button and the item rows while open) closes every list and is **swallowed**, with its release: the screen does not pass either to its controls. |
| D2 | Click on another drop-down | Same as D1: the open list closes, the other does **not** open (one click = close; the next click opens it). This is the usual desktop combo-box behaviour and it guarantees no frame with two lists. A click outside never presses a button, toggles a checkbox or focuses a field. |
| D3 | Click inside | Passed on unchanged: an item selects and closes (mainui), the list's own button closes it. |
| D4 | Escape | With a list open, Escape closes the list and is swallowed (the screen stays). With none open, unchanged (the screen closes). |
| D5 | Keyboard opening | After any key the screen passed on (Enter on a focused drop-down), if more than one list is open, the one that was closed before the key stays open and the others close. Guarantees "at most one" on every path. |
| D6 | Show / Hide | `Show()` and `Hide()` close every list. |
| D7 | Where | One shared helper in `menu/` used by both screens; the decisions D1 to D5 are pure functions in `game_shared/tf_dropdown_rule.{h,cpp}` so the client self-test covers them. |

## 4. Contract

`game_shared/tf_dropdown_rule.h` (namespace `tf_dropdown_rule`, no mainui include; built into the menu and the client):

```
enum class PressAction : unsigned char { PassOn, CloseAllAndSwallow };
PressAction OnMousePress( bool anyOpen, bool cursorInOpenList );	// D1-D3: !anyOpen or inside -> PassOn; else CloseAllAndSwallow
bool EscapeClosesList( bool anyOpen );	// D4: true = close lists and swallow Escape
bool SwallowRelease( bool pressSwallowed, bool isLeftMouse );	// the release of a swallowed press is swallowed too
int KeepAfterKey( const bool *openBefore, const bool *openAfter, int count );	// D5: index to keep open, -1 = none;
	// exactly one newly opened -> it; none newly opened and one open -> it; else the lowest newly opened index (others close)
```

`menu/tf_menu_dropdown.h` / `.cpp` (new):

```
class CTFDropDownStr : public CMenuDropDownStr	// adds only a read of the protected state
{ public: bool IsOpen() const { return m_isOpen; } };

class CTFDropDownGroup
{
public:
	void Add( CTFDropDownStr &d );
	CTFDropDownStr *OpenList( void );	// the open list or nullptr
	const char *OpenName( void );	// for the state line: the list's tag given to Add, or "none"
	void CloseAll( void );
	bool KeyDown( int key );	// true = swallowed (D1, D4); uses tf_dropdown_rule
	bool KeyUp( int key );	// true = swallowed release (SwallowRelease)
	void BeforeKey( void ); void AfterKey( void );	// D5 snapshot / KeepAfterKey
private:
	std::vector<CTFDropDownStr *> m_lists; std::vector<std::string> m_tags; bool m_swallowRelease = false; std::vector<bool> m_before;
};
```
(`Add( CTFDropDownStr &d, const char *tag )`.)

Screens (`CTFCreateServerMenu`, `CTFJoinServerMenu`): members become `CTFDropDownStr`; `_Init` adds them to a `CTFDropDownGroup m_drops` (create: `play`, `map`, `botdiff`; join: `filter`); overrides

```
bool KeyDown( int key ) override;	// m_drops.KeyDown( key ) ? true : ( BeforeKey, BaseClass::KeyDown, AfterKey )
bool KeyUp( int key ) override;	// m_drops.KeyUp( key ) ? true : ( BeforeKey, BaseClass::KeyUp, AfterKey )
```
and `Show()` / `Hide()` call `m_drops.CloseAll()` (D6). The P15bs.1 draw order (lists added last) is unchanged.

## 5. Tests

### 5.1 Self-test (test build): `client/tf_dropdown_selftest.cpp`, command `tf_dropdown_selftest`

Registered like `tf_create_server_selftest` (`TF_Dropdown_RegisterSelfTest`, called beside it); `game_shared/tf_dropdown_rule.cpp` added to `client/CMakeLists.txt` and to the menu sources in `CMakeLists.txt`.
- `TestPress`: none open -> PassOn (inside / outside); open + inside -> PassOn; open + outside -> CloseAllAndSwallow.
- `TestEscape`: open -> true; none -> false.
- `TestRelease`: swallowed + left -> true; swallowed + other key -> false; not swallowed -> false.
- `TestKeepAfterKey`: none open -> -1; one stays open, no change -> it; one open, another opens by key -> the new one; two newly open -> the lower; count 0 -> -1.

### 5.2 Existing tests

None change. `tf_create_server_selftest` must still pass.

### 5.3 Dev commands (test build) for the evidence

- `tf_dev_createserver click <play|map|botdiff|room|bots|empty|mapitem N>`: moves the cursor to the centre of that control's closed button (`empty`: a fixed point right of the form with no control), calls `UI_MouseMove`, then the screen's `KeyDown( K_MOUSE1 )` and `KeyUp( K_MOUSE1 )`: the real dispatch path. `tf_dev_createserver escape`: `KeyDown` / `KeyUp( K_ESCAPE )`. `TFCREATESTATE` gains ` open=<play|map|botdiff|none> openCount=<n>` at the end. The existing `opendrop` / `closedrop` stay (they set state directly).
- `tf_dev_joinserver click <filter|table|empty>`, `escape`; `TFJOINSTATE` gains ` open=<filter|none>`.
- Help comments in `menu/tf_menu_entry.cpp` (lines 96 and 105) updated.

### 5.4 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)

1. `tf_dropdown_selftest` and `tf_create_server_selftest`: 0 failures.
2. Create server: `click play` -> screenshot, Game play list open, `open=play openCount=1`.
3. `click map` (on the Map button, while Game play is open) -> screenshot: no list open, `openCount=0`; then `click map` -> Map list open alone (`open=map openCount=1`), screenshot.
4. `click empty` -> screenshot: closed, `openCount=0`. `click botdiff` then `click room` -> closed, the Room field not focused.
5. `click play`, then `escape` -> list closed, the Create server screen still shown (`TFCREATESTATE` printed, screenshot); `escape` again -> screen closes.
6. Inside clicks still work: `click play` twice -> closes on its own button (`openCount=0`); `click map`, `click mapitem 1` (new target: the centre of the open list's row 1) -> map changes to row 1, `openCount=0`.
7. `opendrop play`, `cancel`, `open` -> `openCount=0` (D6).
8. Join server: `click filter` -> open; `click table` -> closed, no row selected change; `click filter`, `escape` -> closed, screen stays.
9. Real-build smoke: Create server and Join server open, a list opens and closes, no `Host_Error`, `tf_dev_*` absent.

SP / MP: not relevant (menu only; no gameplay rule).

## 6. Files

Fork: new `game_shared/tf_dropdown_rule.h`, `game_shared/tf_dropdown_rule.cpp`, `menu/tf_menu_dropdown.h`, `menu/tf_menu_dropdown.cpp`, `client/tf_dropdown_selftest.cpp`; changed `menu/tf_create_server_menu.cpp`, `menu/tf_join_server_menu.cpp`, `menu/tf_menu_entry.cpp` (help), `CMakeLists.txt` (menu sources), `client/CMakeLists.txt`, the client file that registers `tf_create_server_selftest` (add the new registration), `TACTICAL_FORCE.md` (menu section: one list open, click outside / Escape closes).
hl: gitlink, this plan, `implementation-plan.md`, `evidence/`.

## 7. Database / API / Environment variables

None.

## 8. Done when

Both screens never show two open lists, a click outside or Escape closes the open list and does nothing else, `tf_dropdown_selftest` passes, x64 test and real builds succeed, evidence in `evidence/`.
