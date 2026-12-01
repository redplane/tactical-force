# P14p — No weapon selection HUD; number keys switch at once; hud_fastswitch removed: architecture design

- **Task:** P14p (`plans/2026-11-30_2026-12-04/p14p-no-weapon-selection-hud/`). Feature ID: **F14.16**.
- **Depends on:** P11d (slot rules, `tf_loadout`), P12t (slot positions, `MAX_WEAPON_POSITIONS` 10). Independent of the P14 NPC tasks.
  P14e (test-build split) decides where the self-tests live.
- **Branches:** fork `tf/p14p-no-weapon-selection-hud` from the latest `tf-base-N` (today `tf-base-89`) -> PR into the fork's
  `master` -> tag `tf-base-N+1`. hl `features/p14p-no-weapon-selection-hud` bumps the `game/primext` gitlink and adds the evidence.
- **Status:** **READY for the developer once the human confirms this design.** Every question (Q1 to Q8) was answered by the human on
  2026-12-02. No existing test changes (section 8), so nothing is BLOCKED.
- **Author:** architect agent, 2026-12-02. Design only, no production code.

## 1. Goal

Pressing a slot key puts that slot's weapon in hand in one press. The HL weapon menu, the mouse-wheel weapon cycle and the
`hud_fastswitch` cvar are gone from the game code and from the default key layout. The engine is not touched.

## 2. Findings (fork `tf-base-89`)

| What | Where | Today |
| --- | --- | --- |
| Slot commands | `client/ammo.cpp:245-254` (`HOOK_COMMAND slot1..slot10`), `CHudAmmo::SlotInput` (~651) -> `WeaponsResource::SelectSlot` (~389) | Opens the bucket menu (`gpActiveSel`), or with `hud_fastswitch 1` switches directly, but only if the bucket holds one weapon. Plays `common/wpn_hudon.wav` / `wpn_moveselect.wav`. Keeps the `gHUD.m_Menu.m_fMenuDisplayed` override (text menus take the number keys). |
| Menu confirm | `CHudAmmo::Think` (~345) | While `gpActiveSel` is set, `IN_ATTACK` confirms the selection and is **swallowed** (`m_iKeyBits &= ~IN_ATTACK`), then plays `wpn_select.wav`. |
| Menu drawing | `CHudAmmo::Draw` -> `DrawWList` (~944) | Draws the buckets while `gpActiveSel` is set. |
| Wheel | `HOOK_COMMAND invnext/invprev` -> `UserCmd_NextWeapon/PrevWeapon` (~721, ~763) | Moves `gpActiveSel` (opens or advances the menu). |
| Esc | `cancelselect` -> `UserCmd_Close` (~707) | Closes the menu if open, otherwise `ClientCmd("escape")`. |
| Cvar | `ammo.cpp:263-264` (`CVAR_REGISTER( "hud_fastswitch", "0", FCVAR_ARCHIVE )`), read at `:408`, comment at `:442` | The only three references in the fork. Nothing in `content/`, `scripts/`, the engine or `3rdparty/mainui` (sources, `menu.dll`, `xash.dll`) knows it. |
| Server select | `server/client.cpp:607-610` (`weapon_*` -> `CBasePlayer::SelectItem`), `player.cpp:3201` | **No `CanHolster()` check.** Holsters, then deploys, ignoring the result of `Deploy()`. |
| Server lastinv | `client.cpp:611` -> `CBasePlayer::SelectLastItem` (`player.cpp:3250`) | Already checks `CanHolster()`. Unchanged (Q5). |
| Prediction | `client/weapon_predicting_context.cpp:70` and `HandleWeaponSwitch` (~308), fed by `g_weaponselect` (`input.cpp:622`) | Switches if the selected id is carried and differs from the one in hand. **No `CanHolster()` check.** |
| Empty weapon | `CBaseWeaponContext::CanDeploy` (`game_shared/weapon_context.cpp:292`), used by `DefaultDeploy` | Refuses when clip, primary reserve and secondary reserve are all 0. `DefaultDeploy` then returns FALSE **before** setting the view model, so selecting it today gives a half switch: the old weapon holstered, the new one "active" with the old view model. The client's `HasAmmo` (`ammo.cpp:33`) also hides such a weapon unless `WEAPON_FLAGS_SELECTONEMPTY` is set. Every TF weapon sets `p->iFlags = 0`. |
| Default keys | `game_dir/gfx/shell/kb_act.lst:42-43` (`invprev` / `invnext` rows; LF line endings), `kb_def.lst:38-41` (`MWHEELUP`, `[` -> `invprev`; `MWHEELDOWN`, `]` -> `invnext`; CRLF) | Copied to the install by `scripts\build-game.bat:52` (`xcopy gfx`). `lastinv` (`kb_act.lst:44`, `kb_def.lst:42` `q`) stays. |
| Pickup history | `gHR` (`ammohistory.cpp`), drawn by `CHudAmmo::Draw` | `VidInit` uses the `bucket1` sprite height only to size `gHR.iHistoryGap`. |
| Observer | `gHUD.m_iObserverMode` (`entity.cpp:113`, P10b) | Non-zero while observing. |
| Slots in use | `tf_loadout` (P11d): Primary 1, Secondary 1, Melee 1, Grenade 4, Equipment 1 | Only Primary (key 1) and Secondary (key 2) hold weapons today. Cycling (Q1) matters for future slots that allow several weapons, and for the test build when a dev weapon shares a slot. |

## 3. Design decisions

- **D1. One pure rule, shared by client and server.** Add `game_shared/weapons/tf_weapon_select.{h,cpp}`. The client and server
  CMake globs (`game_shared/weapons/*.cpp`) pick it up, so no CMake edit is needed. It decides:
  - what a slot press selects (`DecideSlotPress`, used by the client HUD);
  - whether a switch may happen (`AllowSwitch`, used by `CBasePlayer::SelectItem` and by `HandleWeaponSwitch` in prediction).

  The server and prediction therefore apply the same Q4 rule, so there is no flicker.
- **D2. The menu is deleted, not hidden.** Remove the whole menu path from `ammo.cpp`:
  - `gpActiveSel` and `gpLastSel`;
  - the menu branch of `SelectSlot`;
  - `Think`'s `IN_ATTACK` confirm, so the fire button is never swallowed (criterion 3);
  - `DrawWList` and its call;
  - the `wpn_hudon`, `wpn_moveselect`, `wpn_select` and `wpn_hudoff` sounds.

  `Think` keeps the weapon-bits pickup/drop sync (`gWR.PickupWeapon` / `DropWeapon`).
- **D3. `invnext` / `invprev` stay hooked as no-ops.** If the hooks were removed, the engine would forward the command to the
  server (`Cmd_ForwardToServer`), which answers "unknown command". A stale bind would then print an error, which criterion 2
  forbids. So the handlers return at once, without a log line (the wheel can be spun a lot).
- **D4. `cancelselect` always runs `ClientCmd("escape")`.** There is no menu left to close.
- **D5. `hud_fastswitch` is removed entirely (criterion 11).**
  - Delete the `CVAR_REGISTER`, the read and the comment.
  - An old `config.cfg` line gives the engine's one-time `Unknown command "hud_fastswitch"` (`cmd.c:961`). The line is not written
    back the next time the config is saved, because only registered archived cvars are written (`Cvar_WriteVariables`), so the
    warning shows once. Accepted (Q7).
- **D6. Empty weapons are selectable (Q3).** Every TF weapon's `GetItemInfo` sets `p->iFlags = ITEM_FLAG_SELECTONEMPTY`, and
  `CBaseWeaponContext::CanDeploy` returns true when `iFlags() & ITEM_FLAG_SELECTONEMPTY`.
  - **Why this way:** it is the HL-native meaning of the flag, the client's `HasAmmo` already honours it, and it removes the
    half-switch bug above.
  - **Side effect (CS behaviour, stated for the human):** the auto-switch after a drop or a `give` swap (`GetNextBestWeapon`) and
    the deploy-on-pickup rule (`ShouldDeployOnPickup`) may now choose an empty weapon instead of leaving the hands empty.
  - The 12 weapons:
    - Primary: `ar10`, `aug_a2`, `awp`, `dragunov`, `famas_g2`, `m3`, `mp7`, `p90`, `xm1014`;
    - Secondary: `colt_python`, `glock17`, `hk_usp`;
    - plus `tf_dev_primary` (test build).
  - The data rule is "every TF weapon sets it", pinned by a self-test, so a new weapon cannot forget it.
- **D7. Slot press (client), `WeaponsResource::SelectSlot( iSlot )`:**
  - Keep the text-menu override first (criterion 7).
  - Build the slot's entries from `rgSlots[iSlot][0..MAX_WEAPON_POSITIONS-1]` (every carried weapon, in position order).
  - Call `DecideSlotPress`.
  - On `Select`: `ServerCmd( p->szName ); g_weaponselect = p->iId;`. This is the existing fast-switch path, which works with
    `cl_lw 1` (prediction) and `cl_lw 0` (the server command alone).
  - Otherwise do nothing.
  - Log in both builds (`Con_DPrintf`, a `TF...` line as other tasks do):
    `TFSLOT slot=<n> action=<select|none> reason=<reason> weapon=<classname|->`.
- **D8. The server enforces Q4.** `CBasePlayer::SelectItem` calls
  `tf_weapon_select::AllowSwitch( m_pActiveItem != NULL, m_pActiveItem && m_pActiveItem->CanHolster(), pItem == m_pActiveItem )`
  before holstering. When it refuses, it returns with no change. `HandleWeaponSwitch` asks the same question with the predicted
  weapon (`weapon->CanHolster()`). No TF weapon overrides `CanHolster()` today, so behaviour is unchanged until one does; the rule
  is pinned by the self-test.
- **D9. Default key layout (Q8, criterion 12).**
  - Delete `kb_act.lst` lines `"invprev" "#Valve_Previous_Weapon"` and `"invnext" "#Valve_Next_Weapon"`.
  - Delete `kb_def.lst` lines `"MWHEELUP" "invprev"`, `"[" "invprev"`, `"MWHEELDOWN" "invnext"` and `"]" "invnext"`.
  - Keep each file's existing line endings (`kb_act.lst` LF, `kb_def.lst` CRLF).
  - A player's `config.cfg` is never rewritten (as P13r). An old wheel bind reaches the D3 no-op.
- **D10. Unchanged:** `lastinv` / Q (Q5), the pick-up history (`gHR`; keep the `bucket1` lookup in `VidInit` that sizes
  `gHR.iHistoryGap`), `GetFirstPos` / `GetNextActivePos` (used by existing self-tests), the slot rules (`tf_loadout`), and the
  engine.

## 4. Database / API / environment

- **Database:** none.
- **API:** none. There is no HTTP API. The client-to-server `weapon_<class>` command is unchanged in shape; the server now also
  refuses it when the weapon in hand cannot be put away.
- **Environment variables:** none.
- **Cvars:** `hud_fastswitch` removed (client). No new cvar.

## 5. Files to create / change

Fork (`game/primext/`):

| File | Change |
| --- | --- |
| `game_shared/weapons/tf_weapon_select.h`, `.cpp` | **New.** The pure rule (section 6). |
| `client/ammo.cpp` | D2 to D5 and D7: rewrite `SelectSlot`; remove `gpActiveSel`, `gpLastSel`, the menu confirm in `Think`, `DrawWList` and its call, the menu sounds, the `hud_fastswitch` registration, read and comment; `UserCmd_NextWeapon` / `UserCmd_PrevWeapon` become no-ops; `UserCmd_Close` always escapes; `MsgFunc_HideWeapon` / `MsgFunc_CurWeapon` / `Reset` lose their `gpActiveSel = NULL` lines. |
| `client/ammo.h` | Remove the `DrawWList` declaration (and `gpActiveSel` / `gpLastSel` externs wherever they are declared). Keep the `UserCmd_*` declarations. |
| `client/ammohistory.h` | `SelectSlot( int iSlot )`: drop the unused `fAdvance` / `iDirection` parameters, or keep them unused (the developer's choice; the text-menu override no longer needs them). |
| `client/weapon_predicting_context.cpp` | `HandleWeaponSwitch`: `AllowSwitch` gate (D8). |
| `server/player.cpp` | `CBasePlayer::SelectItem`: `AllowSwitch` gate (D8). |
| `game_shared/weapon_context.cpp` | `CanDeploy`: return true when `ITEM_FLAG_SELECTONEMPTY` is set (D6). |
| `game_shared/weapons/{ar10,aug_a2,awp,colt_python,dragunov,famas_g2,glock17,hk_usp,m3,mp7,p90,xm1014,tf_dev_primary}.cpp` | `p->iFlags = ITEM_FLAG_SELECTONEMPTY;` (D6). Keep the existing comments. |
| `game_dir/gfx/shell/kb_act.lst`, `kb_def.lst` | D9. |
| `client/tf_weapons_selftest.cpp` | New tests (section 8), test build only. |
| `TACTICAL_FORCE.md` | A P14p section: no weapon menu, slot keys and cycling, wheel inert, `hud_fastswitch` removed, the Q4 rule, empty weapons selectable, the new-weapon rule "set `ITEM_FLAG_SELECTONEMPTY`". |

hl: the gitlink bump; `plans/.../p14p-no-weapon-selection-hud/implementation-plan.md` and `evidence/` (developer).
No FGD, back-weapon or ground data change (no new weapon).

## 6. Contract (signatures only)

```cpp
// game_shared/weapons/tf_weapon_select.h
namespace tf_weapon_select
{
struct SlotEntry { int id; int pos; };	// a carried weapon in the pressed slot; pos = ItemInfo::iPosition

enum class Action { None = 0, Select = 1 };

// Reasons are stable strings for the TFSLOT log line and the self-test.
enum class Reason { Blocked, BadSlot, Empty, AlreadyActive, Select, Cycle };
const char *ReasonName( Reason r );	// "blocked", "bad-slot", "empty", "already-active", "select", "cycle"; "" if out of range

struct Decision { Action action; int weaponId; Reason reason; };	// weaponId 0 when action == None

// slot: 0-based HUD slot; slotCount: MAX_WEAPON_SLOTS. entries in any order (sorted by pos inside).
// blocked: dead, observing, weapon HUD hidden (HIDEHUD_WEAPONS|HIDEHUD_ALL), or no weapon carried.
// Rules: blocked -> None/Blocked; slot < 0 or >= slotCount -> None/BadSlot; no entries -> None/Empty;
// active weapon not in this slot -> Select the lowest pos (Select);
// active in this slot -> the next pos after it, wrapping (Cycle); if that is the active weapon itself -> None/AlreadyActive.
Decision DecideSlotPress( int slot, int slotCount, const SlotEntry *entries, int count, int activeId, bool blocked );

// Q4: may the weapon in hand be swapped for the requested one? No active item -> true; requested == active -> false;
// otherwise activeCanHolster.
bool AllowSwitch( bool hasActive, bool activeCanHolster, bool sameItem );
}
```

- `WeaponsResource::SelectSlot( int iSlot )` (client): `blocked` = `gHUD.m_fPlayerDead || gHUD.m_iObserverMode ||
  ( gHUD.m_iHideHUDDisplay & ( HIDEHUD_WEAPONS | HIDEHUD_ALL )) || !memcmp( gHUD.m_iWeaponBits, nullbits, ... )`.
  `activeId` = `gHUD.m_Ammo.m_pWeapon ? m_pWeapon->iId : 0`.
- `CBasePlayer::SelectItem( const char * )`: unchanged signature. The gate goes after the item is found, before `ResetAutoaim`.
- `CWeaponPredictingContext::HandleWeaponSwitch(...)`: unchanged signature. The gate goes inside the existing
  `selectedWeapon->m_iId != weapon->m_iId` branch.

## 7. Accuracy and sustained fire

Not affected (no new weapon, no firing change).

## 8. Tests

All in `client/tf_weapons_selftest.cpp` inside `#ifdef TF_DEV_TESTS` (test build only), called from `WeaponsSelfTest_f`, run by
`tf_weapons_selftest`.

- `TestSlotPressDecision`:
  - blocked;
  - slot -1 and slot `slotCount` (BadSlot);
  - empty slot;
  - a single weapon not in hand (Select);
  - a single weapon in hand (AlreadyActive);
  - two and three weapons:
    - from another slot: the lowest pos;
    - from the first: the second (Cycle);
    - from the last: wraps to the first;
    - unsorted input gives the same result;
  - a weapon in hand of id 0 (nothing in hand: Select);
  - `ReasonName` for every value and out of range.
- `TestAllowSwitch`: no active item; the same item; can holster; cannot holster (all four branches).
- `TestSelectOnEmptyFlag`: every registered TF weapon (`CBaseWeaponContext::ItemInfoArray`, ids with a name) has
  `ITEM_FLAG_SELECTONEMPTY`. A weapon context with clip 0 and no reserve reports `CanDeploy()` true. A legacy item without the
  flag keeps the ammo rule, if one is easy to build; otherwise only the flag rows.
- `TestNoFastSwitchCvar`: `gEngfuncs.pfnGetCvarPointer( "hud_fastswitch" ) == NULL`.
- `TestDefaultKeyLayout`:
  - load `gfx/shell/kb_act.lst` and `kb_def.lst` with `gEngfuncs.COM_LoadFile` (as `tf_player_anim_selftest.cpp`);
  - no line binds or lists `invprev` / `invnext`;
  - `lastinv` and `slot1..slot5` are still present.

**Existing tests that must change:** none. The tests in `hud_panels_selftest.cpp:760-781` use `GetFirstPos`, which stays.
No test references `gpActiveSel`, `DrawWList` or `hud_fastswitch`.

**Evidence runs** (developer, in a worktree with its own dist, never the user's `dist\x64`). Test build, `TF_EXPECT_KIND=test`,
`run.bat`:

1. **Self-tests:** `tf_weapons_selftest` and `tf_hud_selftest`, all passing.
2. **Single-player** `fy_dust_c11`, carrying a primary and a pistol:
   - press 1, 2, 1, 2 and log the `TFSLOT` lines;
   - press 1 with the primary in hand (already-active);
   - press 3, 4 and 5 (empty);
   - spin the wheel and use `[` / `]` (no change, no console error);
   - press Q (lastinv swaps);
   - right after a switch, hold attack (it fires: not swallowed);
   - empty a weapon fully (`give`, fire it dry, no reserve), switch away and press its key (it deploys, Q3);
   - type `hud_fastswitch 1` (unknown-command line);
   - take screenshots after pressing 1 and 2 showing no menu;
   - pick up a weapon and see the pick-up history drawn.
3. **Listen server** `+maxplayers 4` with a second client, `cl_lw 1` on both: slot presses on each client, no flicker, plus one
   run with `cl_lw 0`.
4. **Controls menu:** a screenshot showing no "Previous/Next weapon" rows. In a fresh profile, `bind MWHEELUP` reports nothing.
5. **Real build:** a smoke run (SP map plus a listen server with a second client). No `Host_Error` in any log.
6. **Cycling (Q1):** in the test build, give `tf_dev_primary` and a primary if the slot rule lets both be carried. Otherwise
   cycling is covered by `TestSlotPressDecision` only; say so in the evidence README.

## 9. Risks

- **Auto-switch picks an empty weapon (D6).** This is CS behaviour and follows from Q3; it is stated for the human.
- **Old user configs:** one `Unknown command "hud_fastswitch"` line, accepted (Q7). Wheel binds stay in `config.cfg` and do
  nothing (D3).
- **Third-party text menus** (`gHUD.m_Menu`) still take the number keys first (criterion 7). Unchanged code path.

## 10. Done when

- Acceptance criteria 1 to 13 of `description.txt` are shown in the evidence.
- Clean x64 builds of the real game and the test game.
- `tf_weapons_selftest` and `tf_hud_selftest` pass with the new tests.
- A search for `fastswitch` finds nothing in `game/primext` (outside `.git`) or `content/`.
- Fork PR merged and tagged `tf-base-N+1`; hl PR with the gitlink bump and evidence merged.
- Conventions met: engine untouched, test code only under `TF_DEV_TESTS`, the `TFSLOT` log line in both builds, CRLF/LF kept in
  the `.lst` files.
