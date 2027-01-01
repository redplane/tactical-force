# Implementation plan - 91. P15da.2 The Change button on the in-game loadout screen

**Approval:** pre-approved by the human on 2027-01-01 ("I care about the final result, go ahead"); the existing-test change
`TestLoadoutBKey` -> `TestBOpensScreen` is confirmed by the human. Implemented without a stop for approval.

## Changes (PrimeXT fork, branch `tf/p15da2-change-button` from `tf-base-496`; then the hl gitlink PR)

- New `game_shared/tf_loadout_ui.{h,cpp}` (namespace `tf_loadout_lock`, compiled into the client and the menu; **not** into the server):
  the design put these in `tf_loadout_lock`, but they need the profile file model (`tf_loadout_profile`), which the server does not link, so they
  live in their own file: `UiState` + `ParseUiState` / `FormatUiState`, `ButtonFor` / `ButtonWhyName`, `SetOf`, `FindViewProfile`,
  `ProfileFromWires`, `SetIsEmpty`, `PickerRowFor`, `PreviewLine` (two lines per loadout: part 0 guns, part 1 the rest, so it fits the box),
  `ConfirmTitle`. CMake: `client/CMakeLists.txt`, `CMakeLists.txt` (menu).
- `game_shared/tf_loadout_choice.{h,cpp}`: `ShouldOpenOnB( UiState )` replaced by `BOpensScreen( bool inGame )`.
- `client/tf_loadout_client.{h,cpp}`: registration once per map at the first `InitHUD` (`TF_Loadout_OnInitHUD`, called from
  `CHud::MsgFunc_InitHUD`), `TFLoadProf` / `TFLoadSet` hooks, cvars `tf_loadout_profile_state`, `_w1.._w3`, `_sel`, command
  `tf_loadout_profile_change <index> <tag>`, answer timeouts (`TF_Loadout_Frame`, called from `HUD_Frame`), an accepted change selects and saves the
  profile and sets `_tfl`; B (`Menu_f`) always opens the screen; the pending-B branch of `TF_MsgLoadout` is gone. Test build: `tf_dev_loadout_profile_noanswer`,
  `tf_dev_loadout_profile_state`, `tf_dev_loadout_profile_send`.
- `client/hud_msg.cpp`, `client/cdll_int.cpp`: one call each.
- `menu/tf_loadout_menu.{h,cpp}`: the view (registered profile by tag, else the rebuilt "Previous profile (locked on this map)"), the Change button
  and hint, the list of profiles, the confirm box with the 3-loadout preview, `tf_dev_loadoutmenu change-open|pick|yes|no|cancel|state`.
- `client/tf_loadout_selftest.cpp`: `TestLoadoutBKey` -> `TestBOpensScreen` (confirmed); new `TestProfileUiState`, `TestChangeButton`,
  `TestFindViewProfile`, `TestProfileFromWires`, `TestPickerRows`, `TestPreviewLines`.

## Tests
Client self-test `tf_loadout_selftest` (cases above: state round trip and every bad field, every button reason and order, the labels and hints,
first match and no match, rebuilt set equals the wires, picker rows in use / invalid / valid, preview with every slot / empty / knife / unknown name,
confirm title singular / plural, B opens in a game only). In-game checks with `tf_dev_loadoutmenu` in one MP and one SP run, one real-build smoke.

## Existing tests touched
`TestLoadoutBKey` (deleted, replaced by `TestBOpensScreen`), confirmed by the human. The run-list call changes accordingly.

## Database impact / environment variables / FGD
None. No new weapon, so no FGD row. `tf_version.h` untouched. No engine or mainui change.
