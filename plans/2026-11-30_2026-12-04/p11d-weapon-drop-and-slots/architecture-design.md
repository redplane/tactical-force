# P11d — Drop (G), pick-up and one-weapon-per-slot: architecture design

- **Task:** P11d (`plans/2026-11-30_2026-12-04/p11d-weapon-drop-and-slots/`). The requirement is in
  `description.txt` (an architect DRAFT; the product-owner owns it).
- **Feature ID:** proposed F11.4.
- **Depends on:** P11c (it needs a weapon) → P11b → P11a.
- **Status:** **ready.** No existing test changes. The OQ-P8 and OQ-P9 defaults are approved. OQ-P7 is answered
  (both weapons drop on death). OQ-P6 moved to P11a (the explicit map filter).
- **Revision 2 (2026-11-28, human answers relayed by the coordinator):** the MP death drop is the primary
  **and** the secondary (§3.4). The ammo carried is the `.45 ACP` type from P11c's `tf_ammo` (§3.6).
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-9`.

## 1. Goal

Make `drop` (bound to G) throw the active weapon as a pick-up-able world item in SP and MP. Enforce at most
one weapon per Primary and Secondary slot through a data-driven slot table. Drop one weapon on an MP death,
as CS does.

## 2. Findings

1. **`drop` exists** (`server/client.cpp:451-455` → `CBasePlayer::DropPlayerItem`, `player.cpp:4894-4975`).
   But:
   - it returns early in SP and when `mp_weaponstay > 0` (`:4896-4900`);
   - it drops half of the reserve ammo;
   - it creates a `weaponbox` with the HL `models/w_weaponbox.mdl` (`weapons.cpp:989-999`).
2. **`weaponbox` is precached only in deathmatch** (`weapons.cpp:360-363`), so an SP drop would spawn an
   unprecached model.
3. **`CWeaponBox::Touch`** (`weapons.cpp:1031-1097`):
   - it waits for `FL_ONGROUND` (good: the dropper can pick it up again once it lands);
   - it gives **all ammo first**, then unlinks each weapon and calls `AddPlayerItem`. When that is refused,
     the weapon is **lost** (unlinked and never re-added);
   - it then removes the box anyway.

   This must change for criterion 5.
4. **Pick-up checks:** `DefaultTouch` → `CanHavePlayerItem` → `AddPlayerItem` (`weapons.cpp:584-603`,
   `player.cpp:4002-4055`). `CGameRules::CanHavePlayerItem` (`gamerules.cpp:84-110`) is the single choke point
   for map items and `GiveNamedItem`. `CWeaponBox::Touch` bypasses it.
5. **Death drop:** `PackDeadPlayerItems` (`player.cpp:566-692`) uses `DeadPlayerWeapons` /
   `DeadPlayerAmmo` (MP: active gun and its ammo, `multiplay_gamerules.cpp:1044-1054`). The box lives
   120 s and uses `w_weaponbox.mdl`.
6. **Default binds:** `game_dir/gfx/shell/kb_def.lst` / `kb_act.lst` (fork) feed the menu's "use defaults" and
   the Controls list. An existing `config.cfg` keeps its own binds. The client API has
   `Key_LookupBinding( const char *binding )` (`engine/cdll_int.h:220`) to find whether any key is bound to
   a command.

## 3. Design

### 3.1 Slot rules: `game_shared/weapons/tf_loadout.{h,cpp}` (extends P11c)

```cpp
namespace tf_loadout {
enum class Slot { Primary = 0, Secondary = 1, Melee = 2, Grenade = 3, Equipment = 4 };  // = ItemInfo::iSlot (key - 1)
struct SlotRule { Slot slot; int maxItems; bool droppable; bool dropOnDeath; int deathDropOrder; const char *name; };
// Table (data; new weapons and slots need no code):
//   Primary   max 1, droppable,     drops on death, order 0
//   Secondary max 1, droppable,     drops on death, order 1   (OQ-P7: both primary and secondary)
//   Melee     max 1, NOT droppable, never dropped            (future knife, CS)
//   Grenade   max 4 (one per type), not droppable by G, not dropped on death (future; CS's grenade drop is not designed now)
//   Equipment max 1, droppable,     drops on death, order 2   (future C4-like)
const SlotRule *GetSlotRule( int itemSlot );               // nullptr for out-of-range slots -> no limit, droppable (legacy items)
enum class PickupDecision { Allow, DenySlotFull };
PickupDecision CanCarry( int itemSlot, int itemsInSlot );  // itemsInSlot = how many the player already has in that slot
bool CanDrop( int itemSlot );                              // rule == nullptr || rule->droppable
// Items to drop on death, in deathDropOrder (ties keep the input order). Writes indices into outIndices and returns how many (<= maxOut).
int  ChooseDeathDrops( const int *itemSlots, int count, int *outIndices, int maxOut );
// Which dropped item carries the reserve of each ammo type: the first one, in drop order, that uses it.
// ammoIds[i] = the ammo id of dropped item i (-1 = none); writes carriesReserve[i].
void AssignReserveAmmo( const int *ammoIds, int count, bool *carriesReserve );
}
```

The weapon's slot is its existing `ItemInfo::iSlot` (USP: 1). A future rifle with `iSlot = 0` gets the
Primary rule automatically (criterion 6).

### 3.2 Enforcement (server)

- **`CGameRules::CanHavePlayerItem`:** after the existing checks, count the player's items (over all `m_rgpPlayerItems` lists, excluding `pWeapon` itself) whose HUD slot `CBaseWeaponContext::ItemInfoArray[ item->iWeaponID() ].iSlot` equals the new item's. Note: `iItemSlot()` is the server item-list index (Glock and USP return 2, most contexts 0; `weapon_context.cpp:341`, `weapons.h:139`), **not** the HUD slot, so it must not be used for the rule. If
  `CanCarry(...) == DenySlotFull`, return FALSE. This covers map items, `give`, impulse 101 and the loadout.
  The same weapon class counts as occupying the slot. So a second USP is refused, ammo included
  (criterion 5, OQ-P8).
- **`CWeaponBox::Touch`** is rewritten in this order:
  1. on-ground, player and alive checks as today;
  2. for each packed weapon, `g_pGameRules->CanHavePlayerItem( player, item )`. If **none** can be taken,
     **return and leave the box intact** (no ammo given);
  3. for each weapon that can be taken: unlink it, `AddPlayerItem`, `AttachToPlayer`;
  4. give the ammo of the box only if at least one weapon was taken (CS: the weapon and its ammo go
     together). Weapons that could not be taken stay in the box;
  5. remove the box only when it is empty; otherwise keep it.
- **The weaponbox model is the weapon's world model.** Add `virtual const char *GetWorldModel()` to
  `CBasePlayerItem`. The default is `STRING( pev->model )` at spawn time: the `w_` model set in `Spawn`,
  saved in a new member `m_iszWorldModel`, because `PackWeapon` clears `pev->model`. After `PackWeapon`,
  `DropPlayerItem` and `PackDeadPlayerItems` call `pWeaponBox->SetModelOfContents()`, which sets the box
  model to the first packed weapon's world model and keeps the `g_vecZero` size. `w_weaponbox.mdl` remains
  the fallback for an empty name.
- **`weaponbox` is precached in SP too** (remove the `IsDeathmatch()` condition).

### 3.3 `DropPlayerItem` (rewritten)

1. Return if: dead (`!IsAlive()`), spectator or observer (`pev->iuser1` / `FL_SPECTATOR`), `g_fGameOver`
   (intermission), no item found, or `!tf_loadout::CanDrop( slot )` (criterion 7). The SP and
   `mp_weaponstay` early returns are **removed**: `weaponstay` concerns map respawns, and refusing the
   pick-up of a duplicate already prevents ammo farming.
2. If the item is the active weapon and it is reloading, cancel the reload. The clip keeps its pre-reload
   rounds, as in CS.
3. `GetNextBestWeapon( this, pWeapon )` (switches if there is another weapon), then `RemoveWeapon( id )`.
4. Call `TF_DropWeaponInBox( pWeapon, GetAbsOrigin() + forward*10, forward * 400, true )`. The position is
   yaw only, as today; CS uses a velocity of 300 + 100.
   - **All** reserve ammo of the weapon's type goes into the box, and `m_rgAmmo[idx] = 0` (CS, criterion 2;
     the developer confirms against [RGD] `player.cpp` `DropPlayerItem`).
   - If the player holds another weapon of the same ammo type (none today), the reserve still goes with the
     dropped weapon, as in CS.
5. Lifetime: in MP, the helper sets `SetThink( &CWeaponBox::Kill )` at `tf_weapon_staytime` seconds
   (0 = never). In SP there is no think (criterion 9). The weaponbox DATADESC already saves its contents, so it is in save games.
6. If no weapon is left, `pev->viewmodel = pev->weaponmodel = 0` (as `RemovePlayerItem` already does). The
   HUD hides the crosshair (P10b "no weapon").

### 3.4 Death drop (MP): primary **and** secondary (OQ-P7, human answer 2026-11-28)

`PackDeadPlayerItems` (`player.cpp:566-692`) is rewritten around one shared helper, which the G-drop also uses:

```cpp
CWeaponBox *CBasePlayer::TF_DropWeaponInBox( CBasePlayerItem *pItem, const Vector &origin, const Vector &velocity, bool packReserveAmmo );
```

The helper:
- removes the item from the player and packs it;
- packs the reserve ammo of its type when asked, and zeroes it on the player;
- calls `SetModelOfContents()`;
- sets the `tf_weapon_staytime` think in MP.

MP death (`CHalfLifeMultiplay::DeadPlayerWeapons` returns a new `GR_PLR_DROP_GUN_TF`):
1. Collect the player's items and their HUD slots, then call `tf_loadout::ChooseDeathDrops`. Today this gives
   the primary (if any) and the secondary (if any).
2. Call `AssignReserveAmmo` with each item's ammo ID.
   - Each ammo type's whole reserve goes with the first dropped weapon that uses it. It is never duplicated or
     split.
   - A weapon whose type was already assigned carries only its loaded clip.
   - Today the primary has no ammo type yet, so the USP carries its clip plus all `45acp`.
3. **One weaponbox per weapon.** Each shows its own `w_` model and can be picked up on its own under the slot
   rule. Box *i* spawns at the player's origin + `right * (i == 0 ? -12 : +12)` (yaw only), with velocity
   `player velocity * 1.2 + right * (i == 0 ? -40 : +40)`. The two boxes neither overlap nor land inside each
   other's trigger.
4. `RemoveAllItems()` then strips whatever was not dropped. Ammo that no dropped weapon carries is **lost**,
   as in CS; the player respawns with the default loadout.

`DeadPlayerAmmo` is no longer consulted on the TF path: ammo follows `AssignReserveAmmo`.

**SP is unchanged.** `CHalfLifeRules::DeadPlayerWeapons` stays `GR_PLR_DROP_GUN_NO`. In SP, death ends in the
death screen and a reload of the last save, so a dropped weapon could never be used. **The architect's view is
that SP should not change.** It is flagged in §11 in case the human sees it differently.

### 3.5 Ammo in boxes (with P11c's `tf_ammo`)

- Boxes store ammo **by name** (`m_rgiszAmmo` / `m_rgAmmo`, `weapons.cpp:1153-1210`). A USP box stores
  `"45acp"` and a count.
- `Touch` gives it with `GiveAmmo( n, "45acp", MaxAmmoCarry( "45acp" ) )`. Since P11c, `MaxAmmoCarry` reads
  `tf_ammo` (100), and the index resolves to the fixed ID 16. P11d needs no ammo-specific code.
- On pick-up, ammo above the carry limit stays in the box. `GiveAmmo` returns how much was taken and the box
  keeps the rest. The box is then not empty, so it stays (§3.2 step 5).
- The clip travels inside the weapon (`m_iClip`, untouched by packing), as in CS.

### 3.6 G binding (client and content)

- Fork `game_dir/gfx/shell/kb_def.lst`: add `"g" "drop"`. `kb_act.lst`: add `"drop" "Drop weapon"` so it
  shows in Options > Controls.
- Client, once per game start in `CHud::Init` after cvars exist: if `Key_LookupBinding( "drop" )` returns
  NULL or empty, run `ClientCmd( "bind g drop" )` (OQ-P9). Users who already bound `drop` elsewhere keep
  their bind. The engine saves it in `config.cfg` afterwards.

### 3.7 Prediction

No new predicted state. Drop and pick-up are server-side. The client gets the weapon-list and `CurWeapon`
updates as it does today on HL MP drops, and `HandleWeaponSwitch` covers the switch. E8 checks that no
ghost shots happen after a drop with `cl_lw 1`.

## 4. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API. Network: none (existing messages only).
- **Environment variables:** none. New server cvar:

| Cvar | Side | Flags | Default | Range | Purpose |
|---|---|---|---|---|---|
| `tf_weapon_staytime` | server | `FCVAR_SERVER` | 300 | 0..3600 (clamped on read; 0 = never) | lifetime of dropped weapons in MP (CS `mp_item_staytime`) |

It is registered where `tf_radar_hz` / `tf_spread_log` are registered (`server/game.cpp`).

## 5. Contract (signatures)

```cpp
// game_shared/weapons/tf_loadout.h      (§3.1)
// server/weapons.h
class CBasePlayerItem { ... public: string_t m_iszWorldModel; virtual const char *GetWorldModel(); };  // m_iszWorldModel in DATADESC
class CWeaponBox     { ... public: void SetModelOfContents(); BOOL HasAnyWeapon(); };
// server/player.h
void DropPlayerItem( char *pszItemName );   // signature unchanged, behaviour §3.3
CWeaponBox *TF_DropWeaponInBox( CBasePlayerItem *pItem, const Vector &origin, const Vector &velocity, bool packReserveAmmo );  // §3.4
// server/gamerules/gamerules.h
#define GR_PLR_DROP_GUN_TF  <next free value>   // MP: drop every slot with dropOnDeath (§3.4)
// TF_DEV_TESTS only: server/weapons/weapon_tf_devprimary.{h,cpp}
//   class CTFDevPrimary : public CHKUSP   -> classname weapon_tf_devprimary, WEAPON_TF_DEVPRIMARY = 30 (dev builds only;
//   never in a release build), ItemInfo iSlot 0 (Primary), ammo "45acp", same models as the USP.
//   The client prediction case is under the same #ifdef. Used only by E10.
```

## 6. Files to create / change

Fork (`tf/p11d-weapon-drop-and-slots` from `tf-base-12`):

| Path | Change |
|---|---|
| `game_shared/weapons/tf_loadout.{h,cpp}` | slot table and functions |
| `server/gamerules/gamerules.cpp` | slot rule in `CanHavePlayerItem` |
| `server/gamerules/multiplay_gamerules.cpp` | death drop choice and ammo; staytime |
| `server/weapons.{h,cpp}` | `GetWorldModel`, `m_iszWorldModel`, weaponbox Touch rewrite, `SetModelOfContents`, SP precache |
| `server/player.{h,cpp}` | `DropPlayerItem` rewrite, `TF_DropWeaponInBox`, `PackDeadPlayerItems` for both weapons |
| `server/gamerules/gamerules.h`, `multiplay_gamerules.cpp` | `GR_PLR_DROP_GUN_TF` |
| `server/weapons/weapon_tf_devprimary.{h,cpp}`, `client/weapon_predicting_context.cpp` | **`TF_DEV_TESTS` only**: the dummy primary for E10 |
| `server/game.cpp` | `tf_weapon_staytime` |
| `client/hud.cpp` | one-time G bind |
| `game_dir/gfx/shell/kb_def.lst`, `kb_act.lst` | G = drop |
| `client/tf_weapons_selftest.cpp` | **new cases** (§7.1) |
| `TACTICAL_FORCE.md` | slot rules, drop |

`hl` (`features/p11d-weapon-drop-and-slots`): the gitlink bump to `tf-base-13`, a README "Weapons" section
(G drop, slot rule, `tf_weapon_staytime`), and `evidence/`.

## 7. Tests to define

**Existing tests that must change: none.**

### 7.1 `tf_weapons_selftest` (added cases)

| Function | Cases |
|---|---|
| `GetSlotRule` | 0 → Primary max 1, droppable; 1 → Secondary; 2 → Melee not droppable; 3 → Grenade max 4; 4 → Equipment; -1, 5, 99 → nullptr |
| `CanCarry` | Primary with 0 → Allow; with 1 → DenySlotFull; Secondary with 0 / 1; Grenade with 3 → Allow, with 4 → Deny; unknown slot with 10 → Allow |
| `CanDrop` | slots 0, 1, 4 → true; 2, 3 → false; unknown → true |
| `ChooseDeathDrops` | {1} → [0]; {0, 1} → [0, 1]; {1, 0} → [1, 0] (primary first); {2} → []; {} → []; {3, 1} → [1]; {0, 1, 4} → [0, 1, 2]; maxOut 1 with {0, 1} → [0] |
| `AssignReserveAmmo` | ammo {16} → {true}; {-1, 16} → {false, true}; {16, 16} → {true, false}; {7, 16} → {true, true}; count 0 → no write |

### 7.2 Smoke evidence (logs in `evidence/`; `developer 2`; screenshots in `.tools\p11d\`)

| ID | Run | Pass condition (criterion) |
|---|---|---|
| E1 | build + `TF_DEV_TESTS`, `tf_weapons_selftest` | clean build; all PASS |
| E2 | fresh `config.cfg` (renamed away) and an existing one without a drop bind; `bind` listing | `g` = `drop` in both; an existing bind to drop on another key is kept (1) |
| E3 | SP de_crossfire: fire 5 of 12, press G | the USP flies forward and lands as `w_hk-usp`; the HUD shows no weapon; the crosshair is hidden; no error (1, 3) |
| E4 | walk over it | picked up with 7 in the clip and the full reserve (24) (2, 4) |
| E5 | `give weapon_hkusp` while holding one; then drop one USP and walk a second USP onto it | the second is refused, the box stays, ammo untaken (5) |
| E6 | `drop` while dead, as a spectator, at intermission (`mp_timelimit` end), with no weapon | nothing happens, no error (7) |
| E7 | SP save with a USP on the floor, load | still there; pick-up works (9) |
| E8 | listen server + second client: client B drops (`cl_lw 1`), A picks up; B dies holding a USP; `tf_weapon_staytime 10` | A sees B's dropped USP and takes it; the death drop shows `w_hk-usp` with B's clip and all of B's `45acp` reserve; the box vanishes at 10 s; no ghost shots in B's log after dropping (8, 9, 10, 11) |
| E10 | MP death with a primary **and** a secondary. No primary weapon exists yet, so in a `TF_DEV_TESTS` build `give weapon_tf_devprimary` (§5) | two separate boxes, side by side and not overlapping; the **primary** box holds all `45acp` reserve (both use it: the first in drop order carries it, `AssignReserveAmmo`) and the USP box holds only its clip; a player with only a free secondary slot takes only the USP box; with both slots free, both are taken (8) |
| E11 | SP death | nothing dropped; the death screen and reload are unchanged (8) |
| E9 | drop during a reload | the reload is cancelled; the dropped clip has the pre-reload rounds (3) |
| E12 | pick up a USP box holding 80 `45acp` while carrying 50 | 50 taken (to 100); the box keeps the weapon or the rest of the ammo and stays (2, 4) |

## 8. Risks

- **R1:** `CWeaponBox::Touch` now keeps boxes it cannot give away. A box with mixed contents (future: a death
  with several droppables) could still be touched repeatedly. That is cheap (one check per touch) and
  correct.
- **R2:** binding G on first start overwrites a user's existing G binding if they never bound `drop`. This is
  accepted (OQ-P9 offers the menu-only alternative).
- **R3:** `CanHavePlayerItem` now refuses `GiveNamedItem` of a second same-slot weapon. Level designers'
  `game_player_equip` with two pistols gives only the first. That is intended.
- **R4:** two death boxes on a narrow ledge could fall off or overlap a wall. The ±12-unit offset is small and
  the boxes are point-sized (`UTIL_SetSize( g_vecZero )`). E10 checks a normal floor; edge cases are cosmetic.
- **R5:** the dev-only primary uses ID 30. It must never be compiled without `TF_DEV_TESTS`; a release
  configure has no such class (checked in E1 with a normal configure).

## 9. Extensibility

The slot table and death priorities are data. A future knife (Melee, not droppable), grenades (several per
slot, not dropped by G) or a primary rifle needs only its `ItemInfo::iSlot`, with no change to the drop, pick-up
or death code.

## 10. Done when

- The fork PR is merged and tagged `tf-base-13`, and the `hl` PR bumps the gitlink.
- `tf_weapons_selftest` passes and E1-E12 pass with logs. There is no `Host_Error` in SP or MP.
- No Valve/CS content is committed. The engine is untouched.
- The conventions followed are: PrimeXT style, `tf_` cvar prefix, `TF_DEV_TESTS`, and the fork branch, tag
  and gitlink rules.

## 11. Open questions

Answered (2026-11-28, relayed by the coordinator):
- **OQ-P6 — HL map weapon and ammo entities:** removed by code at map load through an explicit list. **Moved
  to P11a §3.1.**
- **OQ-P7 — MP death drop:** both the primary and the secondary, each with its ammo, each staying
  `tf_weapon_staytime` (§3.4). In SP nothing drops on death, as before.
- **OQ-P8 — Slot full or same weapon:** approved default. Nothing is picked up, including ammo.
- **OQ-P9 — Default G bind:** approved default. Bind G once if nothing is bound to `drop`.

New, for the human (each has a default the developer builds):
- **OQ-P10 — SP death drop:** default: no change (nothing drops; the SP death reloads a save, so a drop
  could never be used). The alternative is to drop as in MP, which only matters for a future SP mode without
  reload-on-death.
- **OQ-P11 — Ammo that no dropped weapon carries on an MP death:** default: lost, as in CS (the player
  respawns with the default loadout). Today this only happens for ammo types no carried weapon uses. The
  alternative is a separate ammo-only box.

## 12. Note for the P11d developer: `tf_weapon_staytime` edge case (added by the P11a developer, 2026-11-28; not a redesign)

The design already says "clamped on read, 0 = never" (§3.4, cvar table). To match the approved rule in
`description.txt` (0 means dropped weapons never expire; a negative value is clamped to 0), make it explicit:
- Clamp with one small pure helper (for example `ClampStayTime( float v )`: `v < 0` or NaN gives 0, `v > 3600` gives
  3600). The drop code reads the cvar only through it.
- When the clamped value is 0, do **not** set the `CWeaponBox::Kill` think at all (no think with a 0 or negative delay,
  which would kill the box on the next frame or never run). Never crash on any value.
- Add to §7.1 a `ClampStayTime` case: -5 -> 0, -0.0 -> 0, 0 -> 0, 10 -> 10, 3600 -> 3600, 9999 -> 3600; and a
  smoke case: `tf_weapon_staytime -1` and `0` drop a weapon that is still on the floor after 60 s, no error.
