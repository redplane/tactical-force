# Architecture design - 91. P15da.2 The Change button on the in-game loadout screen

- **Task:** 91, P15da.2, feature **F72**. Decisions L6, **L7 (changed: B always opens the screen)**, L8 and L9 (client side), L12, L14 (screen
  side), **L17 (the preview)** of `loadout-profile-change-p15da/goal.md` ("Decisions (final, 2027-01-01)").
- **Depends on:** **90** (P15da.1: the `tf_loadout_profile` command, the `TFLoadProf` / `TFLoadSet` messages, `game_shared/tf_loadout_lock`).
- **Status:** **BLOCKED - awaiting human confirmation of one existing test change** (`TestLoadoutBKey`, see "Existing tests that must change").
  The change is exactly what L7 decides, so the recommended answer is "confirm"; everything else is ready.
- **Code read:** PrimeXT `tf-base-493`: `client/tf_loadout_client.cpp` (`Menu_f`, `TF_MsgLoadout`, `Apply_f`, `TF_Loadout_Reload`,
  `TF_Loadout_VidInit`, `TF_Loadout_Init`), `client/hud_msg.cpp` (`CHud::MsgFunc_InitHUD`), `client/cdll_int.cpp` (`HUD_Frame`),
  `menu/tf_loadout_menu.{h,cpp}` (`_Init` top bar, `Show`, `ReloadFile`, `PushWire`, `PollState`, `RefreshState`, `Refresh`, `KeyDown`,
  `OnTab`, `OnTabKey`, `UseNowEnabled`, `LoadoutUsable`, `tf_dev_loadoutmenu`), `game_shared/tf_loadout_choice.{h,cpp}` (`ShouldOpenOnB`,
  `UiState`), `game_shared/tf_loadout_profile.h`, `client/tf_loadout_selftest.cpp` (`TestLoadoutBKey`).
- **Repos:** PrimeXT only (`menu/` is ours; no mainui fork change), then the hl gitlink bump.

## Goal

B always opens the in-game loadout screen; its top bar shows the profile in use and a "Change (N left)" button that lists the saved profiles,
previews the picked one's 3 loadouts in a confirm box and, on Yes, asks the server (task 90) and follows its answer.

## Design overview

- **One DLL sends, one DLL shows.** The client DLL (`tf_loadout_client`) owns everything that talks to the server: it registers the profile
  once per map, sends a Change, hooks the two new messages, keeps the answer in cvars, times out, and on an accepted change selects and saves
  the profile and sets `_tfl`. The menu DLL (`tf_loadout_menu`) only reads those cvars and the profile file and asks the client through a
  console command (`tf_loadout_profile_change`), exactly as it does today with `tf_loadout_state` and `tf_loadout_apply`.
- **Registration (AC11):** on the first `InitHUD` after each `VidInit` (the engine sends InitHUD once per player per map load, in
  single-player after every transition and loaded save too) the client reloads the profile file (`TF_Loadout_Reload`: the menu may have
  changed it since the client started) and sends `tf_loadout_profile 1 "<w1>" "<w2>" "<w3>" <sel>` for the selected profile (3 empty wires
  and 1 when there is none). Once per map: a respawn never re-sends (a reconnect with 0 left would otherwise be refused at every respawn).
- **The profile shown in game ("the view", AC3, AC13):** the first saved profile whose `SetTag` of its 3 wires equals the registered tag the
  server sent; with no match, a read-only profile rebuilt from the 3 registered wires the server sent (`TFLoadSet`), titled "Previous
  profile (locked on this map)". Before any answer, and on a server that never answers (pre-P15da), the view is the file's selected profile,
  as today. The tabs, the rows, the in-use mark, Use now and `LoadoutUsable` all work on the view; a tab click on a saved view profile saves
  its `selectedLoadout` as today, on the rebuilt profile it only sets `_tfl` (nothing to save).
- **B (AC1, L7):** `tf_loadout_menu` in a game opens the screen at once (`menu_tfloadout_ingame`) and asks `tf_loadout_status` (the verdict
  line and the profile state refresh); no Allowed gate, no 1 s wait. Before a game it does nothing (as today: `GetMaxClients() < 1`). B (the
  key bound to `tf_loadout_menu`) and Esc still close the screen.
- **Use now and tabs (AC2):** unchanged: Use now enabled only on an Allowed verdict; a tab click or the 1-2-3 keys on a locked verdict keep
  today's "will be used at your next spawn" behaviour. The screen stays read-only for contents.

## Database changes

None. The profile file (`loadouts.json`, format 1) is unchanged; an accepted change only sets `selectedProfile` (and the file is saved), L9.

## API changes (client-side commands, cvars and message hooks; no HTTP API)

| Item | Kind | Contract |
|---|---|---|
| `tf_loadout_profile` | **new** outgoing command (client -> server) | Built by the client DLL only (never typed): `tf_loadout_profile 1 "<w1>" "<w2>" "<w3>" <selected 1-3>`, the wires from `tf_loadout_profile::WireForLoadout( profile, l )`. Never the name (L11). Contract: task 90. |
| `tf_loadout_profile_change <index> <tag>` | **new** client console command (menu -> client DLL) | `index` 0..9 = the profile's index in the file as the menu read it, `tag` = `SetTag` of its 3 wires as the menu saw them. The client reloads the file, checks that the profile at `index` still has that tag (else logs `TFLOADOUT client profile change-stale` and sets the state back to Known: nothing sent), records it as pending, sends `tf_loadout_profile` with its selected tab, sets phase Pending. Ignored while a change is pending (AC9 double Yes) and before the client knows the server answers. |
| `TFLoadProf`, `TFLoadSet` | **new** message hooks | Decoded as task 90 defines. `TFLoadSet` fills `tf_loadout_profile_w1..w3` and `tf_loadout_profile_sel`; `TFLoadProf` updates `tf_loadout_profile_state`. |
| `tf_loadout_profile_state` | **new** client cvar (not archived, not userinfo) | `"<phase> <left> <event> <reason> <flags> <tag> <seq> <mapseq>"`: phase 0 Waiting (sent, no answer yet), 1 Known, 2 Pending (a Change sent), 3 Unsupported (no answer within `kAnswerTimeout`); left, event, reason, flags, tag as `TFLoadProf`; `seq` + 1 on every update; `mapseq` + 1 at every `VidInit`. Parsed by `tf_loadout_lock::ParseUiState` (a damaged text = Waiting). |
| `tf_loadout_profile_w1`, `_w2`, `_w3`, `_sel` | **new** client cvars (not archived) | The registered wires and selected tab (0..2) from the last `TFLoadSet`; cleared at `VidInit`. |
| `tf_loadout_menu` (B) | **changed** | In a game: opens the screen at once and sends `tf_loadout_status`. Log `TFLOADOUT client B decision=open verdict=<last known>` (the `nothing` value is gone in a game). |

Timeouts: `tf_loadout_lock::kAnswerTimeout = 3.0` s (client time, checked in a new `TF_Loadout_Frame( time )` called from `HUD_Frame`).
Waiting -> Unsupported when no `TFLoadProf` came after the registration ("Not supported by this server", B still opens the screen);
Pending -> Known with the last known values when no answer came after a Change (AC9: nothing saved). A late answer still applies.

## Environment variables

None (`TF_LOADOUT_DIR` unchanged; evidence runs set it as always). New test-build client cvar only (`#ifdef TF_DEV_TESTS`):
`tf_dev_loadout_profile_noanswer` (default `0`; `1` drops every incoming `TFLoadProf`, to show the old-server and lost-answer paths).

## Contract

### Additions to `game_shared/tf_loadout_lock.{h,cpp}` (pure; compiled into client, server, menu)

```cpp
namespace tf_loadout_lock
{
constexpr float kAnswerTimeout = 3.0f;
enum class Phase : unsigned char { Waiting = 0, Known, Pending, Unsupported };
struct UiState { Phase phase = Phase::Waiting; int left = 0; ProfileEvent event = ProfileEvent::Status; Refusal reason = Refusal::None;
                 int flags = 0; unsigned tag = 0; int seq = 0; int mapSeq = 0; };
UiState ParseUiState( const char *text );            // null / damaged / out of range -> a default Waiting state
int FormatUiState( const UiState &s, char *out, int size );

// the Change button (AC4-AC6, AC9, the old-server case)
enum class ButtonWhy : unsigned char { Enabled = 0, Waiting, Pending, NoChangesLeft, GunGame, Unsupported };
struct ChangeButton { ButtonWhy why; char label[24]; const char *hint; };   // enabled only for Enabled
ChangeButton ButtonFor( const UiState &s );
// labels: "Change (2 left)", "Change (1 left)", "Change (0 left)"; Waiting / Pending: "Change" greyed, hint "Waiting for the server";
// NoChangesLeft: hint "No profile changes left on this map"; GunGame (flags bit 0): "Loadouts are not used in Gun game";
// Unsupported: "Not supported by this server". Order: Unsupported, Waiting, Pending, GunGame, NoChangesLeft, Enabled.
const char *ButtonWhyName( ButtonWhy w );             // "enabled", "waiting", "pending", "gungame", "no-changes-left", "unsupported"

// the view and the rebuilt profile (AC3, AC13)
ProfileSet SetOf( const tf_loadout_profile::Profile &p );                     // WireForLoadout x3 + selectedLoadout
int FindViewProfile( const tf_loadout_profile::Store &s, unsigned tag );     // the first profile whose SetTag matches; -1 none
tf_loadout_profile::Profile ProfileFromWires( const ProfileSet &set );       // name "Previous profile (locked on this map)"; slots, counts, packs from ParseWire

// the picker and the confirm box (AC7, AC8, L17)
struct PickerRow { bool pickable; bool inUse; char note[96]; };              // note: "In use" / "Invalid: Loadout 2: <ValidityText>" / ""
PickerRow PickerRowFor( const tf_loadout_profile::Profile &p, unsigned inUseTag );
int PreviewLine( const tf_loadout_profile::Profile &p, int loadout, char *out, int size );
// "Loadout 1 (selected): Primary AK-47 | Secondary Glock 18 | Explosive 2 x M61 | Flashbang none | Armor Kevlar | Packs 2 x 5.56 NATO"
// (display names from the catalogue; an empty slot "none"; an unknown stored name shown as stored; "Packs none" when no pack; Melee listed
// only when it is not the knife)
int ConfirmTitle( const char *profileName, int left, char *out, int size );  // "Change to <name>? <left> changes left on this map" (1: "change")
}
```

### `game_shared/tf_loadout_choice.{h,cpp}` (changed)

- `ShouldOpenOnB( const UiState & )` is **removed** and replaced by `bool BOpensScreen( bool inGame )` (true in a game, whatever the
  verdict; L7 replaces the 2026-12-09 rule). The file's header comment for it is updated.

### `client/tf_loadout_client.{h,cpp}` (changed) and the two hooks

- `TF_Loadout_OnInitHUD()` (new, called at the end of `CHud::MsgFunc_InitHUD`): once per map (`g_registeredMap != mapSeq`): `TF_Loadout_Reload()`,
  send the registration, phase Waiting, `g_sentAt = client time`. Log `TFLOADOUT client profile send why=join|map sel=<n> tag=<t>`.
- `TF_Loadout_Frame( double time )` (new, called from `HUD_Frame`): the two timeouts above. Log `TFLOADOUT client profile timeout phase=<...>`.
- `TF_MsgLoadProf`: update the state (phase Known); on `event == Changed` for the pending profile: `SelectProfile` on it (found again by its
  tag), `SaveFile` (a failure: `TFLOADOUT client profile save-failed dir=<...>`, the change stays accepted, AC edge), `SendWire(
  WireForSelected )`; on any answer the pending record clears. Log `TFLOADOUT client profile answer event= reason= left= flags= tag=`.
- `TF_MsgLoadSet`: store the wire and the selected tab.
- `TF_Loadout_VidInit`: `mapseq` + 1, phase Waiting, the registered wires cleared, the pending record cleared (AC edge: the map changes while
  the list is open - the menu closes its overlays on the new `mapseq`).
- `Menu_f` (B): see the table above; `TF_MsgLoadout` no longer opens the screen (the pending-B branch is removed).
- Test build: `tf_dev_loadout_profile_state` (prints the cvars), `tf_dev_loadout_profile_send` (re-sends the registration now).

### `menu/tf_loadout_menu.{h,cpp}` (changed)

- New widgets (in-game only, drawn after the existing ones so they sit on top): `m_btnChange` (top bar, in the place of New, which is hidden
  in game; label from `ButtonFor`), `m_changeHint` (one line under the top bar, the button's hint or the last refusal text), the picker
  overlay `m_pickPanel`, `m_pickTitle` ("Choose a profile"), `m_pickRow[kMaxProfiles]` (name + note, greyed when not pickable),
  `m_pickCancel`; the confirm overlay `m_cfPanel`, `m_cfTitle` (`ConfirmTitle`), `m_cfLine[3]` (`PreviewLine`, the selected one in the
  amber colour, cut by pixel width with `FitText` as fallback), `m_cfYes`, `m_cfNo`. Colours through `Look()` (translucent set in game).
  Exact positions are tuned on screenshots (1600x900, the 1024 layout centred).
- New state: `tf_loadout_lock::UiState m_prof`; `int m_viewIndex` (-1 = rebuilt or none); `tf_loadout_profile::Profile m_lockedView`;
  `bool m_viewLocked`; `enum class Overlay { None, Picker, Confirm } m_overlay`; `int m_pickIndex`; `int m_pickMapSeq`.
- New handlers (the widgets and `tf_dev_loadoutmenu` call exactly these; `true` = done, `false` = refused with the reason on the hint line):
  `bool OnChangeOpen()` (enabled button only), `bool OnChangePick( int index )` (pickable rows only; the in-use row does nothing),
  `bool OnChangeYes()` (sends `tf_loadout_profile_change <index> <tag>`, closes the overlay, the button shows Pending), `void
  OnChangeNo()` (back to the screen, nothing sent), `void OnChangeCancel()`.
- Changed: `Selected()` in game returns the view (`m_viewIndex` into `m_store`, or `&m_lockedView`); `PushWire()` in game pushes the view's
  selected wire (`WireForLoadout`) instead of `WireForSelected`, and `ReloadFile()` in game pushes only once the view is known (so opening
  the screen after a refused reconnect never pushes a wire the server would lock); the tab handlers on `m_lockedView` push without saving;
  `PollState()` also polls `tf_loadout_profile_state`: a new `seq` re-reads the wires, reloads the file on `Changed`, recomputes the view and
  the button; a new `mapSeq` closes any overlay; `Refresh()` in game shows `m_btnChange` / `m_changeHint` and "Profile: <view name>" (the
  rebuilt one reads "Previous profile (locked on this map)"); `KeyDown`: Esc closes an open overlay first (Confirm -> closed, nothing sent),
  the 1-2-3 keys do nothing while an overlay is open, the B binding closes everything as today; `Hide()` / `Close()` close the overlays.
- Pre-join (main menu): unchanged; no Change button, no overlay (AC edge).
- `tf_dev_loadoutmenu` (test build) gains `change-open`, `change-pick <1-10>`, `change-yes`, `change-no`, `change-cancel`, `change-state`;
  each logs `TFMENU profile-change <action> ok|refused <why>`; the `TFMENUSTATE` line gains, **before** `translucent=`, `profile=<view
  index|locked|none> left=<n> change=<ButtonWhyName> overlay=<none|picker|confirm>` (so it still ends with `translucent= renderworld=`).

## Tests to define

### Client self-test (`client/tf_loadout_selftest.cpp`, added to the run list)

- `TestProfileUiState`: format / parse round trip; null, empty, junk, short text and every out-of-range field give the default Waiting state.
- `TestChangeButton`: every `ButtonWhy` and the order (Unsupported beats Waiting; Gun game beats 0 left); the three labels; the hints' exact
  texts (AC5, AC6, the old-server text).
- `TestFindViewProfile`: a match; the first of two profiles with the same wires (AC edge); no match -> -1; an empty store; a store whose
  selected profile differs from the match (L12).
- `TestProfileFromWires`: `SetOf( ProfileFromWires( set ))` equals `set` for a full loadout with grenade counts, armour and packs, an empty
  loadout and a v3 / v5 wire; the rebuilt name.
- `TestPickerRows`: in use (not pickable, "In use"), an over-budget profile (not pickable, "Invalid: Loadout 2: Loadout over 10 points (12)"),
  a valid other profile (pickable), the only profile being in use (nothing pickable).
- `TestPreviewLines`: every slot filled, every slot empty ("none"), the selected mark, the knife not listed, a non-knife melee listed, packs,
  an unknown stored name; `ConfirmTitle` singular / plural.
- `TestBOpensScreen`: in a game B opens for every verdict (and no verdict yet); before a game it does not.

### Existing tests that must change (BLOCKED - awaiting human confirmation)

- `client/tf_loadout_selftest.cpp` **`TestLoadoutBKey`** (P15aq.3c): it asserts that B opens only on an Allowed verdict and "does nothing"
  otherwise. L7 replaces that rule, so the test is **deleted** and replaced by `TestBOpensScreen` (above); the run-list call changes
  accordingly. Nothing else changes: `TestLoadoutUiState` still covers `UiCanApply` (Use now keeps its gate), and no menu, server or script
  test reads `ShouldOpenOnB` or the `decision=nothing` log.

### Menu / in-game checks (test build, scripted with `tf_dev_loadoutmenu` and the task 90 stages; both single-player and multiplayer, AC15)

Open by B while dead and while far from the spawn (`TFMENUSTATE`), `change-state` at 2 / 1 / 0 left, `change-open` + `change-pick` + `change-no`
(nothing sent: no `TFLOADOUT profile` server line), `change-yes` twice quickly (one send), the answer updating the view and the file
(`tf_dev_loadout_show`), the third Change greyed, Gun game greyed, the old-server case (simulated with the test-build client cvar
`tf_dev_loadout_profile_noanswer 1`, which drops every `TFLoadProf` so the timeout path runs), a
reconnect with another profile selected and 0 left (the rebuilt "Previous profile" view, its tabs and Use now).

## Files to create / change

- Change: `game/primext/game_shared/tf_loadout_lock.{h,cpp}` (the additions), `game/primext/game_shared/tf_loadout_choice.{h,cpp}`
  (`BOpensScreen`), `game/primext/client/tf_loadout_client.{h,cpp}`, `game/primext/client/hud_msg.cpp` (one call in `MsgFunc_InitHUD`),
  `game/primext/client/cdll_int.cpp` (one call in `HUD_Frame`), `game/primext/menu/tf_loadout_menu.{h,cpp}`,
  `game/primext/client/tf_loadout_selftest.cpp`.
- Plan folder: `implementation-plan.md`, `evidence.md` (developer), with screenshots of: the top bar at 2, 1 and 0 left, the picker (in use,
  an invalid profile), the confirm box with the preview, Gun game greyed, "Not supported by this server", the "Previous profile" view.

## Done when

Human confirmation of the `TestLoadoutBKey` replacement received; test and real builds succeed; `tf_loadout_selftest` passes (new cases, the
replaced one); the menu checks above pass in single-player and multiplayer with screenshots checked by eye; the task 90 stages still pass; one
real-build smoke run is clean; conventions met (no engine or mainui change, test tools only in the test build, `tf_version.h` untouched).
