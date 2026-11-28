# P12e — `armoury_entity` gives Tactical Force weapons on Counter-Strike maps: architecture design

- **Task:** P12e (`plans/2026-11-30_2026-12-04/p12e-armoury-entity/`). `description.txt` is the product-owner's and is not
  edited here.
- **Feature ID:** F12.5 (OQ-R1 to OQ-R6 in `../goal.md`).
- **Depends on:** P12c (DefaultMagazines and the new-weapon pick-up rule, `tf-base-26`) and P12d (the M3, item 11,
  `tf-base-27`); as merged: P11d (slots and pick-up rules), P11n (`fy_dust_c11`), P11c, P11i, P11o (the other three weapons).
- **Blocks:** nothing.
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session.
- **Status:** **ready**. No existing test changes (§8.1).
- **Author:** architect agent, 2026-11-29. No production code written. Sources: `game/primext` at `tf-base-23` plus the
  P12c/P12d designs; [RGD] ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839` `regamedll/dlls/weapons.h:79-110`
  (`ArmouryItemPack`), `weapons.cpp:2477-2860` (`CArmoury`); the entity lump of
  `dist\x64\tactical-force\maps\fy_dust_c11.bsp` (read only, counted with a script in the session scratch folder).

## 1. Goal

Implement `armoury_entity` so that items 10, 11, 25 and 29 show and give `weapon_awp`, `weapon_m3`, `weapon_hkusp` and
`weapon_coltpython` as new weapons (full magazine + DefaultMagazines reserve), with CS's `count` behaviour, P11d's slot
refusal and P12c's duplicate rule; every other armoury is removed at map load with one summary log line.

## 2. Findings

1. **Item numbers, verified against [RGD]** (`weapons.h:79-110`, `enum ArmouryItemPack`, counted from 0):
   0 MP5NAVY, 1 TMP, 2 P90, 3 MAC10, 4 AK47, 5 SG552, 6 M4A1, 7 AUG, 8 SCOUT, 9 G3SG1, **10 AWP**, **11 M3**, 12 XM1014,
   13 M249, 14 FLASHBANG, 15 HEGRENADE, 16 KEVLAR, 17 ASSAULT, 18 SMOKEGRENADE, 19 SHIELD, 20 FAMAS, 21 SG550, 22 GALIL,
   23 UMP45, 24 GLOCK18, **25 USP**, 26 ELITE, 27 FIVESEVEN, 28 P228, **29 DEAGLE**. Items 19-29 exist only under
   `REGAMEDLL_ADD` (`weapons.cpp:2497-2509`); stock CS 1.6 stops at 18. This confirms OQ-R1.
2. **CS behaviour** (`weapons.cpp:2514-2826`): `Spawn` sets `MOVETYPE_TOSS`, `SOLID_TRIGGER`, size (−16 −16 0)-(16 16 16), the
   item's world model, and `count <= 0 → 1`. `ArmouryTouch`: a primary needs a free primary slot, a pistol a free pistol
   slot; then `count--`, `GiveNamedItem( weapon )`, `GiveAmmo( giveAmount )`; at 0 → `Hide()` (`EF_NODRAW`, and
   `SOLID_NOT` with `REGAMEDLL_FIXES`). Keys `item` and `count` (`KeyValue`, `:2828-2845`). Round restarts refill
   (`Restart`); TF has no rounds, so a map restart (the entities are re-created from the BSP) is the only refill (OQ-R4).
3. **fy_dust_c11** (entity lump): 64 `armoury_entity`, every one with `count 1`. Items: 1×2, 2×2, 3×4, 4×12, 5×4, 6×13,
   7×4, **10×4**, **11×4**, 12×1, 13×4, 15×6, and **4 with no `item` key** (= item 0, the CS default MP5). So exactly
   **8 remain** (4 AWP, 4 M3) and **56 are removed** (criterion 8; the description's "items 1 to 7, 10 to 13 and 15" omits
   the four keyless item-0 entities, which are removed too).
4. **Today** there is no `armoury_entity` class: the engine logs "can't init" and drops them. No filter row exists for it
   (`tf_map_filter.h`), so no filter or filter test changes.
5. **New-weapon path:** `CBasePlayer::GiveNamedItem` creates the weapon with `SF_NORESPAWN` and touches the player; with
   P12c that gives a full magazine and the DefaultMagazines reserve, or the duplicate reserve when the class is held. If the
   pick-up is refused, the created weapon would stay on the floor, so the armoury needs a variant that reports the result and
   removes the leftover.

## 3. Database / API / environment

- **Database changes:** none. Save/restore: the armoury saves `m_iItem` and `m_iCount`; visibility and solidity are in
  `entvars` (saved by the engine); the touch function is in the data description.
- **API changes:** none (no user message, event or delta change). One `TF_DEV_TESTS`-only console command (§4.5).
- **Environment variables:** none. No cvar.

## 4. Module design

### 4.1 Pure module — `game_shared/weapons/tf_armoury.{h,cpp}` (new, both DLLs)

```cpp
namespace tf_armoury
{
struct ItemMap { int item; const char *classname; const char *worldModel; const char *csName; };
// rows: { 10, "weapon_awp", TF_WEAPON_MODEL( AWP_CODE, "w" ), "AWP" }, { 11, "weapon_m3", TF_WEAPON_MODEL( M3_CODE, "w" ), "M3" },
//       { 25, "weapon_hkusp", TF_WEAPON_MODEL( HKUSP_CODE, "w" ), "USP" }, { 29, "weapon_coltpython", TF_WEAPON_MODEL( COLTPYTHON_CODE, "w" ), "Desert Eagle" }
const ItemMap *Find( int item );	// nullptr = not a TF item (removed at map load)
int Count( void );
const ItemMap &At( int index );

int SanitizeCount( int count );		// count <= 0 (0, negative, missing) -> 1; otherwise unchanged ([RGD] weapons.cpp:2528-2531)

enum class TouchResult { TakeWeapon = 0, TakeAmmo = 1, RefuseSlotFull = 2, RefuseAtCap = 3, Empty = 4 };
// remaining = items left; sameClassHeld = the player carries this weapon class; otherClassInSlot = other classes in its HUD slot;
// reserveAtCap = the player's reserve of the weapon's ammo type is at its carry limit.
//   remaining <= 0 -> Empty; sameClassHeld -> reserveAtCap ? RefuseAtCap : TakeAmmo;
//   tf_loadout::CanCarry( slot, otherClassInSlot ) == DenySlotFull -> RefuseSlotFull; else TakeWeapon
TouchResult Decide( int remaining, int itemSlot, bool sameClassHeld, int otherClassInSlot, bool reserveAtCap );
const char *TouchResultName( TouchResult r );	// "take-weapon", "take-ammo", "refuse-slot-full", "refuse-at-cap", "empty"; "" out of range

// Per-map tally for the one summary line (R2)
constexpr int kTrackedItems = 32;	// items 0..31 counted one by one; anything else counts as "other"
struct Tally { int kept; int removed; int perItem[kTrackedItems]; int other; };
void Reset( Tally &t );
void NoteKept( Tally &t );
void NoteRemoved( Tally &t, int item );
// "kept 8 of 64 armoury_entity; removed 56: item 0 x4, 1 x2, 2 x2, 3 x4, 4 x12, 5 x4, 6 x13, 7 x4, 12 x1, 13 x4, 15 x6"
// (ascending; "other xN" last when present; "removed 0" when nothing was removed). Returns the length written (truncated safely).
int Format( const Tally &t, char *out, int outSize );
Tally &MapTally( void );		// the server's per-map instance
}
```

`TouchResult::Decide` reuses `tf_loadout::CanCarry` (one slot rule), exactly as P12c's `DecidePickup` does; `TakeAmmo` maps
to P12c's `AmmoOnly`.

### 4.2 The entity — `server/entities/armoury_entity.{h,cpp}` (new; globbed by `server/CMakeLists.txt`)

```cpp
class CArmoury : public CBaseEntity
{
	DECLARE_CLASS( CArmoury, CBaseEntity );
public:
	void Spawn( void ) override;
	void Precache( void ) override;
	void KeyValue( KeyValueData *pkvd ) override;	// "item" -> m_iItem (atoi; missing = 0), "count" -> m_iCount (atoi); others -> base
	void SetObjectCollisionBox( void ) override;	// origin +- (16 16 0..16), as [RGD] REGAMEDLL_FIXES
	void ArmouryTouch( CBaseEntity *pOther );
	DECLARE_DATADESC();				// m_iItem, m_iCount (FIELD_INTEGER), DEFINE_FUNCTION( ArmouryTouch )
private:
	void Hide( void );				// EF_NODRAW, SOLID_NOT, SetTouch( NULL ), RelinkEntity
	int m_iItem = 0;
	int m_iCount = 0;
	float m_flNextRefuseLog = 0.0f;			// at most one refusal line per second per armoury (touch runs every frame)
};
LINK_ENTITY_TO_CLASS( armoury_entity, CArmoury );
```

- **Spawn:** `map = tf_armoury::Find( m_iItem )`. If null: `tf_armoury::NoteRemoved( MapTally(), m_iItem )`, a
  `developer 2` line `TFARMOURY removed item=%d at (%g %g %g)`, `UTIL_Remove( this )`, return. Otherwise `NoteKept`,
  `m_iCount = SanitizeCount( m_iCount )`, `Precache()`, `MOVETYPE_TOSS`, `SOLID_TRIGGER`, `UTIL_SetSize( (−16 −16 0),
  (16 16 16) )`, `SET_MODEL( map->worldModel )`, `SetTouch( &CArmoury::ArmouryTouch )`. A missing model file only logs
  (as the weapons' own precache, P11o criterion 14); the weapon is still given (edge case).
- **Precache:** `PRECACHE_MODEL( map->worldModel )` and `UTIL_PrecacheOtherWeapon( map->classname )` (already done by
  `W_Precache`; harmless).
- **ArmouryTouch( other ):**
  1. Not a player, not alive, observer or spectator → return.
  2. `entry = tf_weapon_registry::FindByClassname( map->classname )`; `slot = ItemInfoArray[ entry->weaponId ].iSlot`;
     `same = player->HasNamedPlayerItem( map->classname )`; `other = TF_CountItemsInSlot( slot, NULL, 0 ) − ( same ? 1 : 0 )`;
     `atCap` from the ammo type of the weapon (`tf_ammo::ByName( ItemInfoArray[ id ].pszAmmo1 )`, `AmmoInventory >=
     maxCarry`).
  3. `r = Decide( m_iCount, slot, same, other, atCap )`. `Empty` → return. `RefuseSlotFull` / `RefuseAtCap` → log at most once
     a second `TFARMOURY refused item=%d weapon=%s player=%s reason=%s`, return; nothing is created, the armoury stays
     (criterion 3).
  4. `TakeWeapon` / `TakeAmmo`: `if( !player->TF_GiveNewItem( map->classname )) return;` (nothing taken: the count stays);
     else `m_iCount--`, log `TFARMOURY take item=%d weapon=%s player=%s result=%s left=%d`, and `if( m_iCount <= 0 ) Hide()`.
- **Concurrency (criterion 9):** the server runs touches one after another in one thread; `m_iCount` is checked and
  decremented inside the same touch, and `Hide()` clears the touch function, so a second player touching in the same frame
  sees `Empty` (or no touch at all). `EF_NODRAW` reaches every client through the entity state.
- **Respawn (criterion 6, OQ-R4):** none. MP: a map restart (`map`, `changelevel`, `restart`) re-creates the entities from
  the BSP with their original `count`. SP: never (a save stores the remaining count and the hidden state).

### 4.3 Giving with a result — `server/player.{h,cpp}` `bool CBasePlayer::TF_GiveNewItem( const char *classname )` (new)

```text
had = HasNamedPlayerItem( classname ); id/ammo from tf_weapon_registry + ItemInfoArray; before = reserve of that ammo (or 0)
pEnt = CreateEntityByName( classname ); if null -> return false
pEnt origin = player origin; spawnflags |= SF_NORESPAWN; if DispatchSpawn( pEnt ) < 0 -> return false
DispatchTouch( pEnt, player )
taken = ( !had && HasNamedPlayerItem( classname )) || reserve after > before
if !taken and pEnt still exists and is not owned by the player (pev->owner != edict()) -> UTIL_Remove( pEnt )
return taken
```

`GiveNamedItem` is unchanged (used by `give`, the loadout and impulse 101). The duplicate case is P12c's `AmmoOnly` path
(`AddPlayerItem → AddDuplicate → ExtractAmmo`), which kills the created item itself.

### 4.4 Summary line and reset

- `server/world.cpp` `CWorld::Spawn`: `tf_armoury::Reset( tf_armoury::MapTally() )` next to
  `tf_map_filter::ResetCounters()`.
- `server/client.cpp` `ServerActivate`, right after the P11a "TF map filter" line: if `kept + removed > 0`,
  `ALERT( at_console, "TF armoury: %s\n", <Format> )`, then `Reset`. One line per map (criterion 7); nothing is printed on a
  map without armouries.

### 4.5 Dev-only command (`TF_DEV_TESTS` builds, `sv_cheats 1`) — `tf_dev_armoury <item> [count]`

In `ClientCommand` (`server/client.cpp`, beside `give`, inside `#ifdef TF_DEV_TESTS`, guarded by `TF_CheatsAllowed()`):
creates `armoury_entity` 64 units in front of the player (trace down to the floor), passes `item` and `count` through
`KeyValue`, then `DispatchSpawn`. Prints `tf_dev_armoury: item %d count %d -> %s` (`kept` or `removed`). It exists only to
smoke-test items 25 and 29, counts other than 1 and unmapped numbers, because no test map has them. Release builds do not
have it.

## 5. Contract summary

- `tf_armoury` (§4.1), `CArmoury` (§4.2), `CBasePlayer::TF_GiveNewItem` (§4.3), `tf_dev_armoury` (dev only).
- Invariants: only items 10, 11, 25, 29 survive map load; `count` is ≥ 1 after spawn and decreases by exactly one per
  successful pick-up; nothing is created and nothing is used up when the pick-up is refused; at 0 the armoury is invisible and
  not touchable; armoury weapons are new weapons (P12c's rule decides magazine and reserve).

## 6. Files to create / change

Fork (`tf/p12e-armoury-entity` from **`tf-base-27`** (P12d), tagged **`tf-base-28`**):

| Path | Change |
|---|---|
| `game_shared/weapons/tf_armoury.{h,cpp}` | new (includes `awp.h`, `m3.h`, `hk_usp.h`, `colt_python.h`, `tf_loadout.h`, `tf_weapon_assets.h`) |
| `server/entities/armoury_entity.{h,cpp}` | new |
| `server/player.{h,cpp}` | `TF_GiveNewItem` |
| `server/world.cpp`, `server/client.cpp` | tally reset and summary line; `tf_dev_armoury` (dev only) |
| `client/tf_weapons_selftest.cpp` | new function `TestArmoury` (§8.2) |
| `TACTICAL_FORCE.md` | new section "armoury_entity (P12e)": the item table, removal and the log line, `count`, the slot and duplicate rules, no respawn; P11o's note "armoury AWPs on fy_dust_c11 do not spawn" updated |

`hl` (`features/p12e-armoury-entity`): gitlink bump to `tf-base-28`; `README.md` (one paragraph: CS maps' weapon displays
give the four TF weapons); this folder's `implementation-plan.md` and `evidence/`. No script or content change (the models are
the weapons' own, already imported by P11c/P11i/P11o/P12d).

## 7. Fork tag order

P12a/P12b → `tf-base-24`/`tf-base-25` (merge order), P12c → `tf-base-26`, P12d → `tf-base-27`, **P12e from `tf-base-27` →
`tf-base-28`**.

## 8. Tests to define

### 8.1 Existing tests that must change

None. No registry, ammo, profile or filter row is added, so none of the "no other ID" guards is affected (checked against
the guards listed in P12d's R1). If one turns out to need a change, the work stops and goes back to the human through the
product-owner.

### 8.2 New self-test cases (`tf_weapons_selftest`, new function `TestArmoury`)

| Function | Cases |
|---|---|
| `Find` | 10 → `weapon_awp`, 11 → `weapon_m3`, 25 → `weapon_hkusp`, 29 → `weapon_coltpython`, each `worldModel` = that weapon's `TF_WEAPON_MODEL( code, "w" )`; every other value of −1..40 and 99 → nullptr (includes 0-9, 12-24, 26-28; the CS grenades 14, 15, 18, armour 16, 17, shield 19); `Count() == 4` |
| registry link | every row's classname resolves with `tf_weapon_registry::FindByClassname` to the weapon of the same name (ids 18, 21, 16, 26), so the armoury can read the slot and ammo type of a real TF weapon |
| `SanitizeCount` | 0 → 1, −3 → 1, 1 → 1, 3 → 3 |
| `Decide` | remaining 0 → Empty; same class held, not at cap → TakeAmmo (criterion 4); same class at cap → RefuseAtCap; USP held (secondary 1 other) and a Colt armoury → RefuseSlotFull (criterion 3); secondary free → TakeWeapon; AWP held and an M3 armoury (primary, 1 other) → RefuseSlotFull; primary free → TakeWeapon (criterion 2); `TouchResultName` of each and "" for 99 |
| `Tally` / `Format` | the fy_dust_c11 distribution (kept 8; removed item 0 ×4, 1 ×2, 2 ×2, 3 ×4, 4 ×12, 5 ×4, 6 ×13, 7 ×4, 12 ×1, 13 ×4, 15 ×6) → exactly `kept 8 of 64 armoury_entity; removed 56: item 0 x4, 1 x2, 2 x2, 3 x4, 4 x12, 5 x4, 6 x13, 7 x4, 12 x1, 13 x4, 15 x6`; item 99 and −1 → `other x2` at the end; nothing removed → `kept 3 of 3 armoury_entity; removed 0`; `Reset` clears; a 16-byte buffer is truncated and NUL-terminated, never overrun |

`TF_GiveNewItem` and `ArmouryTouch` are thin server glue over these functions and P12c's rule; they are covered by E3-E10.

### 8.3 Smoke runs and evidence (`evidence/`; `developer 2`)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 build; `TF_DEV_TESTS` build; all self-test commands | clean; all PASS |
| E2 | SP `scripts\run.bat x64 +map fy_dust_c11` | console: `TF armoury: kept 8 of 64 armoury_entity; removed 56: item 0 x4, ...` (one line); 4 AWP and 4 M3 models visible on the map, nothing else (criteria 7, 8) |
| E3 | walk over an M3 armoury (spawned with the USP only) | M3 given, 8 \| 40 (`TFMAG new weapon_m3`, `TFARMOURY take item=11 ... result=take-weapon left=0`); the model disappears (criteria 1, 2, 5) |
| E4 | holding the M3, walk over an AWP armoury | refused once a second in the log, nothing given, the AWP stays (criterion 3) |
| E5 | holding the M3 with reserve 16, walk over the second M3 armoury | ammo only: 16 → 40 (`TFMAG duplicate`), that armoury disappears (criterion 4); with the reserve at 40, a third M3 armoury: refused (`refuse-at-cap`), stays |
| E6 | dev: `tf_dev_armoury 25`, `tf_dev_armoury 29` holding the USP; then G the USP and walk over the Colt one; `tf_dev_armoury 25 3` | USP armoury while holding the USP: ammo only; Colt while holding the USP: refused; after G: Colt 6 \| 30; count 3: three pick-ups (drop the USP between them) then hidden (criteria 1, 3, 5) |
| E7 | dev: `tf_dev_armoury 4`, `tf_dev_armoury 99`, `tf_dev_armoury 10 0`, `tf_dev_armoury 10 -2` | 4 and 99: removed; count 0 and −2: kept with count 1 (edge case) |
| E8 | SP save after taking two armouries, reload | the two stay hidden, the others visible; a remaining `count` survives (E6's count-3 armoury after one pick-up keeps 2) |
| E9 | MP listen server `+maxplayers 4 +map fy_dust_c11`, client B: both players run onto the same M3 armoury | exactly one gets it (one `TFARMOURY take` line), the other sees it vanish; on both clients the model is gone (criterion 9) |
| E10 | MP: take all 8, wait 2 minutes; then `changelevel fy_dust_c11` (or `map fy_dust_c11`) | nothing reappears until the map restarts; after it all 8 are back (criterion 6) |
| E11 | rename `models\weapons\awp` away; start fy_dust_c11, walk over an AWP armoury | no `Host_Error`; the AWP is given (edge case "model missing") |
| E12 | no `Host_Error` in any run, host or B | — |

## 9. Done when

Clean x64 build; existing and new self-tests pass with no existing assertion changed; E2-E12 logged; `TACTICAL_FORCE.md` and
`README.md` updated; fork PR merged as `tf-base-28`; `hl` gitlink bumped.

## 10. Risks and remaining ambiguity

- **R1 — Duplicate at the carry limit.** With the reserve already full, a same-weapon armoury gives nothing and is not used
  up (`RefuseAtCap`). Criterion 4 says "takes ammo only ... and one item is used up"; this design reads it as "when ammo is
  actually taken" (consistent with P12c's R1 and with CS, which never spends an armoury item without giving something).
- **R2 — Item 0 without a key.** Four fy_dust_c11 armouries have no `item` key (CS default 0, MP5); they are removed and
  reported as `item 0`, so the log differs slightly from the description's item list (the counts 8 kept / 56 removed are
  right).
- **R3 — Dev command.** `tf_dev_armoury` exists only in `TF_DEV_TESTS` builds; release players cannot spawn armouries.
- **R4 — Third-person / world models** of the AWP and M3 on armouries are the third-party `w_` models (cosmetic, already
  accepted in P11o/P12d).
