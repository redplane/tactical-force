# P15az.3: the see-through in-game loadout screen and the 1 / 2 / 3 keys: architecture design

- **Task:** P15az.3 (`plans/2026-12-07_2026-12-11/p15az3-loadout-quick-keys/`). Feature F15az.3 (item 3 of the human's request of 2026-12-11).
- **Depends on:** none new. Builds on P15aq.2 (`menu/tf_loadout_menu.*`, `menu/tf_menu_style.h`) and P15aq.3 (`OnUseNow`, `tf_loadout_state`, the B key).
- **Branches:** fork `tf/p15az3-loadout-keys` from the latest `tf-base-N`; hl `features/p15az3-loadout-keys`. **No mainui fork change** (the screen is a TF
  screen in PrimeXT `menu/`), no engine change.
- **Status: READY** (no existing test changes).
- **Author:** architect agent, 2026-12-11. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | How the game shows behind the menu | The engine draws no world while a menu is visible unless the engine cvar `ui_renderworld` is non-zero (`engine/client/cl_view.c:397`); with it on, the mainui background draws the in-game shade (`CMenuBackgroundBitmap::DrawInGameBackground`, black at alpha 128). The loadout screen sets `ui_renderworld 1` in `Show()` when it opens over a game and puts the saved value back in `Hide()`. | No engine edit (forbidden) and no mainui fork edit needed; the shade is the engine's standard in-game menu look. |
| D2 | The user's own `ui_renderworld` | Saved as text when the screen opens; restored on every close path (`Hide()` override: B, Esc, Back, the key close, `UI_TFLoadout` reopen) and on `_VidInit` / disconnect if still set by us (a flag `m_renderWorldOwned`). | `ui_renderworld` is `FCVAR_ARCHIVE`: never leave the user's config changed. A crash with the screen open leaves 1 in the config: harmless (the Esc menu then shows the world shaded too); recorded as a known limitation. |
| D3 | Transparency of the panels | In-game variants of the style colours with lower alpha: `Graphite` 235 -> 150, `Panel` 225 -> 140, `Cell` / `Button` 235-240 -> 175, focus and selected colours 245-250 -> 200; text colours keep alpha 255. Values are starting points tuned on screenshots (visual-tuning rule). The pre-join look keeps today's values. | "A bit transparent": the world must be visible through the panels, the text must stay readable. |
| D4 | What a key does | In game: `OnTab( n )` then, if the tab is not in use, `OnUseNow()`; the screen closes when the server reports `Applied` for that request (seen in `PollState`); if the tab is already in use, close at once; if refused, stay open (the existing red line); if no answer arrives within 1.0 s of the request, close anyway (the server's refusal is also a centre-screen print, P15aq.3). Pre-join: `OnTab( n )` only. | The human's flow "B then 1" returns to the game; a refusal must be visible, so the screen stays; the 1 s guard means a lost answer (or an SP pause that delays it) never leaves the screen stuck. |
| D5 | The mouse "Use now" | Unchanged (stays open, shows "Loadout changed"). | Only the key path was requested; changing the button changes an approved behaviour. |
| D6 | Keypad | `K_KP_END`, `K_KP_DOWNARROW`, `K_KP_PGDN` map to 1, 2, 3 (the keypad digits with Num Lock off; with it on the engine already sends '1'..'3'). | A player with the keypad expects it. |
| D7 | The digit keys never reach the game | `KeyDown` returns true for a handled digit, so `slot1..3` binds do not fire behind the screen. | The menu owns the keys while it is open. |

## 1. Goal

The in-game loadout screen draws over the visible game with see-through panels, and 1 / 2 / 3 select and apply a loadout in one key press.

## 2. Database / API / environment

Database: none. API: none. Network: none new (the existing `tf_loadout_apply` / `TFLoadout`). Environment variables: none. Cvars: none new; the engine's
`ui_renderworld` is set temporarily (D1, D2).

## 3. Contract

### 3.1 `game_shared/tf_loadout_choice.{h,cpp}` (additions, pure)

```cpp
namespace tf_loadout_choice
{
// P15az.3: the loadout tab a menu key selects: '1'..'3' and the keypad End / Down / PgDn -> 0..2; any other key -> -1.
// The keypad codes are passed in by the caller (the menu's key numbers) so the function stays free of engine headers.
int TabForKey( int key, int kpEnd, int kpDown, int kpPgDn );
// P15az.3: what a tab key does in game: Nothing (no profile), Close (the tab is already in use), Apply (ask the server), SelectOnly (pre-join)
enum class KeyAction : unsigned char { Nothing = 0, SelectOnly, Apply, Close };
KeyAction ActionForTabKey( bool inGame, bool hasProfile, int tab, int inUseTab );
}
```

### 3.2 `menu/tf_loadout_menu.{h,cpp}`

```cpp
class CTFLoadoutMenu : public CMenuFramework
{
public:
	void Hide() override;					// P15az.3: puts ui_renderworld back (D2), then CMenuFramework::Hide
	bool OnTabKey( int tab );				// P15az.3: the key path of D4; true = handled
	bool TranslucentNow( void ) const;			// in game: the in-game colour set is used
private:
	void ApplyLook( void );					// the colour set of every widget for m_mode (called from Show and Refresh)
	bool m_renderWorldOwned = false;			// we set ui_renderworld and must restore it
	char m_renderWorldSaved[16] = "";
	int m_closeOnAppliedSeq = -1;				// the tf_loadout_state sequence after which an Applied event closes the screen (-1 = none)
	int m_keyApplyAt = 0;					// menu real time (ms) of the key request; 1000 ms without an answer closes the screen
};
```

- `Show()`: when `InGameNow()`, save `ui_renderworld`, set it to `1`, `m_renderWorldOwned = true`; `ApplyLook()`.
- `KeyDown( key )`: before the binding check, if no name is being edited: `tab = TabForKey( key, K_KP_END, K_KP_DOWNARROW, K_KP_PGDN )`; if
  `tab >= 0` -> `return OnTabKey( tab )`.
- `OnTabKey( tab )`: `ActionForTabKey( m_mode == Mode::InGame, Selected() != nullptr, tab, m_inUse )`: SelectOnly -> `OnTab`; Close -> `OnTab`, `Close()`;
  Apply -> `OnTab`, `OnUseNow()`, `m_closeOnAppliedSeq = m_state.sequence` when it returned true; Nothing -> true (swallowed). Logs
  `TFMENU loadout key tab=<n> action=<nothing|select|apply|close>`.
- `PollState()`: a new `Applied` event with a sequence after `m_closeOnAppliedSeq` -> `Close()`; a `Refused` event clears `m_closeOnAppliedSeq` (stay open);
  no new event 1.0 s (menu real time, `uiStatic.realTime`) after the request -> `Close()` (`m_keyApplyAt` holds the time).
- `Hide()`: restore `ui_renderworld` from `m_renderWorldSaved` when owned; clear the flags; `CMenuFramework::Hide()`.
- `_VidInit()`: if still owned (a disconnect while open), restore.
- `menu/tf_menu_style.h`: `namespace tf_menu_style::ingame { Graphite(), Panel(), Cell(), CellFocus(), CellInLoadout(), Button(), ButtonFocus(), TabOn(),
  Locked() }` with the alphas of D3; `ApplyLook` picks the set.
- `tf_dev_loadoutmenu key <1|2|3>` (test build) calls `KeyDown( '1' + n - 1 )`; `TFMENUSTATE` gains `translucent=<0|1> renderworld=<value>`.

## 4. Files to change

| File | Change |
|---|---|
| `game_shared/tf_loadout_choice.h`, `.cpp` | `TabForKey`, `KeyAction`, `ActionForTabKey` |
| `menu/tf_loadout_menu.h`, `.cpp` | 3.2 |
| `menu/tf_menu_style.h` | the in-game colour set |
| `client/tf_loadout_selftest.cpp` | `TestLoadoutTabKeys` (6.1) |
| `game/primext/TACTICAL_FORCE.md` | "Loadouts: the B change": the see-through screen and the keys |

## 5. Edge cases

- A refusal after a key: the red line shows, `m_closeOnAppliedSeq` cleared; pressing another key tries again (the P15aq.3 0.5 s double-apply guard is the
  server's, unchanged).
- The verdict changes to refused while waiting for `Applied` (moved away in MP): the server answers Refused, the screen stays.
- No answer from the server within 1 s (lost, or delayed by an SP pause): the screen closes (D4); the server's centre print still reports a refusal.
- Esc while a name edit is open (pre-join only) keeps cancelling the edit (unchanged); digits typed into the name field still type (the key path runs only
  with `m_edit == Edit::None`).
- SP pause: the world is frozen but drawn. The key path sends the same `tf_loadout_apply` as "Use now", which P15aq.3 already showed works in SP; if the
  `Applied` answer only arrives once the pause ends, the screen closes then. The SP evidence (6.3 step 5) must show the change and the close.

## 6. Tests

### 6.1 New self-test (`client/tf_loadout_selftest.cpp`, `TestLoadoutTabKeys`, test build)

- `TabForKey`: '1' -> 0, '2' -> 1, '3' -> 2, '0' / '4' / 'b' / -1 -> -1, the three keypad codes -> 0, 1, 2.
- `ActionForTabKey`: pre-join -> SelectOnly; in game no profile -> Nothing; in game tab == in use -> Close; in game tab != in use -> Apply; in game
  in-use unknown (-1) -> Apply.

### 6.2 Existing tests that must change

None (`TestLoadoutUiState` and the `tf_dev_loadoutmenu` stages keep their meaning; the new `key 1..3` argument is added).

### 6.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout` holding a profile with three different
loadouts, 1600x900 via run.bat, no mouse capture)

1. Self-tests green.
2. MP `de_dust2_cz` with a bot: open the screen (the B commands, see the P15aq.3 evidence note), screenshot (world visible, readable text);
   `tf_dev_loadoutmenu key 2` -> `TFLOADOUT change ... applied=1`, `TFMENU loadout key tab=2 action=apply`, the screen closed, the loadout-2 primary in
   hand; `ui_renderworld` printed before and after = the same.
3. Reopen, `key 2` again -> `action=close`, no `TFLOADOUT change`.
4. Fire one shot, reopen through `menu_tfloadout_ingame` (B would not open), `key 3` -> refused, screenshot of the red line, screen open.
5. SP `fy_dust_c11` with `tf_dev_melee_only 0`: screenshot over the frozen world; `key 1` applies.
6. Main menu Loadouts: screenshot unchanged (opaque); `key 3` selects tab 3 only.
7. Real-build smoke: SP and MP load, open and close the screen, no `Host_Error`.

## 7. Done when

`TestLoadoutTabKeys` and every self-test pass; x64 test and real builds succeed; the screenshots and logs of 6.3 are in the plan; `ui_renderworld` is
restored on every close path; fork PR merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md updated.
