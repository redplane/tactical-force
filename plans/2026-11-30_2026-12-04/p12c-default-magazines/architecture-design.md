# P12c — DefaultMagazines: a new weapon brings spare magazines: architecture design

- **Task:** P12c (`plans/2026-11-30_2026-12-04/p12c-default-magazines/`). `description.txt` is the product-owner's and is
  not edited here.
- **Feature ID:** F12.3 (OQ-C2, OQ-D1 to OQ-D7 in `../goal.md`).
- **Depends on:** P12a and P12b only for the fork release order (no shared behaviour); as merged: P11c (HK USP, ammo
  table), P11d (drop, slots, weapon boxes), P11f (chambered round), P11i (Colt), P11j (`give`), P11o (AWP).
- **Blocks:** P12d (the M3 is born with its magazines) and P12e (armoury pick-ups use the same rule).
- **Design approval:** approved in advance by the human on 2026-11-29 ("just do, I only care about the final result"),
  relayed by the main session.
- **Status:** **ready**. Exactly one existing test changes: the spawn-loadout reserve check 24 → 60 in
  `client/tf_weapons_selftest.cpp:199-200`, **confirmed by the human** (OQ-C2). No other existing test changes.
- **Author:** architect agent, 2026-11-29. No production code written. Sources read at `tf-base-23`:
  `server/weapons.cpp:548-576` (`DefaultTouch`), `:632-668` (`AddDuplicate`, `AddToPlayer`), `:732-770` (`AddPrimaryAmmo`),
  `:856-880` (`ExtractAmmo`), `:1020-1160` (`CWeaponBox::Touch`), `:1215-1240` (`PackWeapon`);
  `server/player.cpp:3319-3354` (`GiveNamedItem`, `TF_GiveDefaultLoadout`), `:3566-3573` (impulse 101),
  `:3683-3735` (`AddPlayerItem`), `:3781-3819` (`GiveAmmo`), `:4612-4800` (`TF_DropItem`, `TF_GiveWeapon`,
  `TF_DropWeaponInBox`); `server/gamerules/gamerules.cpp:40-125` (`CanHaveAmmo`, `CanHavePlayerItem`);
  `game_shared/weapons/tf_loadout.{h,cpp}`, `tf_ammo.cpp`, `weapon_context.h`.

## 1. Goal

When a player obtains a **new** weapon (map pick-up, `give`, impulse 101, spawn loadout, and later `armoury_entity`), it
arrives with a full magazine and the reserve of its ammo type grows by magazine size × DefaultMagazines (5 for every
weapon, 3 for the AWP), capped by the ammo type's carry limit. A weapon a player dropped brings nothing extra.

## 2. Findings that shape the design

1. **`m_iDefaultAmmo` already separates new from dropped weapons.** A freshly created weapon has
   `m_iDefaultAmmo = <WEAPON>_DEFAULT_GIVE` (USP 12, Colt 6, AWP 10, all equal to the magazine). The first time it reaches
   a player, `AddToPlayer → AddWeapon → ExtractAmmo( this )` puts that amount into the empty clip and sets
   `m_iDefaultAmmo = 0`. From then on the weapon object (carried, dropped with G or on death, packed in a weapon box)
   always has `m_iDefaultAmmo == 0`. So **"new weapon" ⇔ `m_iDefaultAmmo > 0`** — no new flag is needed, and save/restore
   already keeps it (`DEFINE_BASEPLAYERWEAPON_FIELD( m_iDefaultAmmo )`).
2. **Every new-weapon path ends in `DefaultTouch → AddPlayerItem`:** map pick-up (touch), `give` (`TF_GiveWeapon →
   GiveNamedItem`), impulse 101 and the spawn loadout (`GiveNamedItem`). `armoury_entity` (P12e) will use the same path.
3. **Duplicates are refused today.** `CGameRules::CanHavePlayerItem` (P11d) counts the same class as occupying the slot,
   so a player holding the USP cannot take a map USP (comment `gamerules.cpp:86-87`). Criterion 4 changes that **for new
   weapons only**; a dropped duplicate must stay refused (criterion 5, F11.4 unchanged). `CWeaponBox::Touch` also calls
   `CanHavePlayerItem` for packed (dropped) weapons, so the new rule must look at `m_iDefaultAmmo`.
4. **HL's duplicate path** (`AddPlayerItem → AddDuplicate → ExtractAmmo( original )`) gives `m_iDefaultAmmo` to the held
   copy through `AddPrimaryAmmo`, which may also refill the held clip. TF wants "the same reserve amount, capped" and no
   clip change, so the TF branch gives the reserve only.
5. **`GiveAmmo` caps** at `iMax` and returns the ammo index even when nothing fits (`player.cpp:3802-3804`), so the amount
   actually added is measured by the reserve before and after (P11d/P11o precedent).
6. **The spawn loadout** gives the USP with `GiveNamedItem`, then `GiveAmmo( 24 )` (`tf_loadout.cpp:16-18`,
   `player.cpp:3340-3354`). With DefaultMagazines the weapon itself brings 60, so the explicit +24 would make 84.
7. **The magazine size** is `iMaxClip()` (`ItemInfoArray[ id ].iMaxClip`): USP 12, Colt 6, AWP 10. The chambered round
   (P11f) is not part of it, so the USP reserve is 12 × 5 = 60.

## 3. Database / API / environment

- **Database changes:** none. Save/restore: no new saved field (§2.1); the reserve is in `m_rgAmmo` (already saved).
- **API changes:** none. Network: the existing `AmmoPickup` / `CurWeapon` messages show the change; no new message.
- **Environment variables:** none. No cvar (D2: fixed in code, no map or server override).

## 4. Module design

### 4.1 Pure module — `game_shared/weapons/tf_magazines.{h,cpp}` (new, both DLLs, no engine calls)

```cpp
namespace tf_magazines
{
constexpr int kDefaultMagazines = 5;	// D2: every weapon unless its row below says otherwise
constexpr int kMaxReserve = 999;	// arithmetic guard (the HUD shows 3 digits); carry limits are far lower

int DefaultMagazinesFor( int weaponId );		// table lookup; unknown id (including -1) -> kDefaultMagazines
int ReserveFor( int magazineSize, int magazines );	// magazineSize * magazines; magazineSize < 1 or magazines < 1 -> 0; clamped to kMaxReserve

// How much reserve a grant may add: clamp( wanted, 0, maxCarry - reserveNow ). reserveNow >= maxCarry -> 0;
// maxCarry < 0 (an ammo-less weapon) -> 0.
int CappedAdd( int wanted, int reserveNow, int maxCarry );

struct Grant { int loaded; int reserveAdded; };
// A new weapon reaching a player who does not hold it: a full magazine (magazineSize, 0 for a no-clip weapon) and the capped reserve.
Grant ForNewWeapon( int magazineSize, int magazines, int reserveNow, int maxCarry );
// A new weapon whose class the player already holds (D4): the held weapon is untouched, only the capped reserve.
int ForDuplicate( int magazineSize, int magazines, int reserveNow, int maxCarry );

enum class PickupKind { Take = 0, AmmoOnly = 1, Refuse = 2 };
// The P11d slot rule extended for D4/D5. otherClassInSlot = items of OTHER classes the player carries in that HUD slot;
// sameClassHeld = the player carries this class; isNewWeapon = m_iDefaultAmmo > 0.
//   sameClassHeld && isNewWeapon  -> AmmoOnly   (criterion 4)
//   sameClassHeld && !isNewWeapon -> Refuse     (a dropped duplicate: F11.4 unchanged, criterion 5)
//   CanCarry( slot, otherClassInSlot ) == DenySlotFull -> Refuse   (a different weapon in the slot: F11.4 unchanged)
//   otherwise -> Take
PickupKind DecidePickup( int itemSlot, int otherClassInSlot, bool sameClassHeld, bool isNewWeapon );
const char *PickupKindName( PickupKind kind );	// "take", "ammo-only", "refuse"; "" out of range
}
```

`tf_magazines.cpp` holds the only exception row, `{ WEAPON_AWP, AWP_DEFAULT_MAGAZINES }`, as a `constexpr` table (the
same "one row per weapon" pattern as `tf_accuracy` and `tf_scope`; no `if` on weapon IDs anywhere). It includes
`weapons/awp.h` and `weapons/tf_loadout.h` (for `CanCarry`).

### 4.2 Weapon constants and accessor

- `game_shared/weapons/awp.h`: `#define AWP_DEFAULT_MAGAZINES 3	// human 2026-11-29 (D2): the AWP brings 3 magazines`.
- `game_shared/weapon_context.h`: `int DefaultMagazines() const;` (non-virtual) returning
  `tf_magazines::DefaultMagazinesFor( m_iId )`. Every weapon (USP, Colt, AWP, the dev-only primary, the M3 of P12d) gets
  its value from the table; a future exception is one row.

### 4.3 Server: the new-weapon grant — `server/weapons.cpp` `CBasePlayerWeapon::ExtractAmmo( CBasePlayerWeapon *pWeapon )`

Called on the **new** item: with `pWeapon == this` on the first copy (from `AddWeapon`), with `pWeapon` = the held copy on
a duplicate (from `AddDuplicate`). New behaviour of the primary-ammo branch:

```text
if pszAmmo1() and tf_ammo::ByName( pszAmmo1() ) and m_iDefaultAmmo > 0:        // a new TF weapon (P12c)
    player = pWeapon->m_pPlayer; idx = player->GetAmmoIndex( pszAmmo1() ); before = player->AmmoInventory( idx )
    mags = m_pWeaponContext->DefaultMagazines(); maxCarry = iMaxAmmo1(); mag = iMaxClip()
    if pWeapon == this:                                   // first copy
        pWeapon->AddPrimaryAmmo( m_iDefaultAmmo, pszAmmo1(), mag, maxCarry )     // unchanged HL call: fills the empty clip
        add = tf_magazines::ForNewWeapon( mag, mags, player->AmmoInventory( idx ), maxCarry ).reserveAdded
        if add > 0: player->GiveAmmo( add, pszAmmo1(), maxCarry )
        iReturn = TRUE
    else:                                                 // duplicate: the held weapon's clip is not touched
        add = tf_magazines::ForDuplicate( mag, mags, before, maxCarry )
        if add > 0: player->GiveAmmo( add, pszAmmo1(), maxCarry ); EMIT_SOUND( player, CHAN_ITEM, "items/9mmclip1.wav" )
        iReturn = add > 0
    ALERT( at_aiconsole, "TFMAG %s %s clip=%d reserve=%d->%d mags=%d cap=%d\n",
           first ? "new" : "duplicate", classname, clip, before, after, mags, maxCarry )
else:
    unchanged HL code (AddPrimaryAmmo( m_iDefaultAmmo ... ), which is 0 for a dropped weapon)
m_iDefaultAmmo = 0 (unchanged)
```

- `AddPrimaryAmmo( m_iDefaultAmmo )` with `m_iDefaultAmmo` = the magazine size fills the clip from 0 to the magazine and
  gives no reserve, exactly as today; the DefaultMagazines reserve is then added on top (D1).
- A full reserve still gives the full magazine (criterion 6): `ForNewWeapon` returns 0 reserve, the clip is filled.
- `CBasePlayerWeapon::AddDuplicate` is **unchanged**: it already calls `ExtractAmmo( original )` when
  `m_iDefaultAmmo > 0` and `ExtractClipAmmo` otherwise. When `ExtractAmmo` returns FALSE (nothing added), `AddPlayerItem`
  leaves the item where it is (HL behaviour), so a map weapon at the cap stays on the floor.

### 4.4 Server: the pick-up decision — `server/gamerules/gamerules.cpp` `CGameRules::CanHavePlayerItem`

Replace the P11d slot block with `tf_magazines::DecidePickup`:

```text
slot = ItemInfoArray[ id ].iSlot
sameClassHeld = pPlayer->HasPlayerItem( pWeapon )
isNew = pWeapon->GetWeaponPtr() && ((CBasePlayerWeapon *)pWeapon->GetWeaponPtr())->m_pWeaponContext
        && ...->m_pWeaponContext->m_iDefaultAmmo > 0
otherClass = TF_CountItemsInSlot( slot, NULL, 0, pWeapon ) - ( sameClassHeld ? 1 : 0 )
kind = DecidePickup( slot, otherClass, sameClassHeld, isNew )
Refuse  -> log once a second as today ("TFDROP slot %d: %s refused (%s)") and return FALSE
AmmoOnly / Take -> fall through to the existing ammo checks (unchanged): if the reserve is at the carry limit and the
                   player holds the class, FALSE (nothing to give; the item stays)
```

The weapon-box path (`CWeaponBox::Touch`) calls the same function with packed weapons (`m_iDefaultAmmo == 0`), so a dropped
duplicate is refused exactly as today. `CHalfLifeMultiplay::CanHavePlayerItem`'s `mp_weaponstay` branch is unchanged
(default 0, not used by TF).

### 4.5 Server: the spawn loadout

- `game_shared/weapons/tf_loadout.cpp`: the row becomes `{ "weapon_hkusp", "45acp", 60 }` with the comment
  `// P12c (OQ-C2, human 2026-11-29): 12 loaded + 60 reserve = HKUSP_MAX_CLIP 12 x tf_magazines::kDefaultMagazines 5; the
  // self-test cross-checks the value` (a literal keeps `tf_loadout` free of weapon headers).
- `tf_loadout.h`: `reserveAmmo` comment becomes "the reserve the player has at least after the loadout (P12c)".
- `server/player.cpp` `TF_GiveDefaultLoadout`: after `GiveNamedItem` (which now brings 12 + 60 itself), top up only what is
  missing: `if( reserve < item.reserveAmmo ) GiveAmmo( item.reserveAmmo - reserve, ... )`. On a normal spawn or respawn the
  top-up is 0 and the result is 12 + 60 (criterion 3). It only acts if the player somehow already held the weapon.

### 4.6 Other paths (no code change, behaviour follows)

| Path | Result |
|---|---|
| Map `weapon_hkusp` / `weapon_coltpython` / `weapon_awp`, slot free | 12 + 60 / 6 + 30 / 10 + 30, each capped (criteria 1, 2) |
| Same class already held, map weapon | the item is consumed, reserve + 60 / + 30 / + 30 capped, held clip unchanged; at the cap the item stays (criterion 4) |
| Different weapon in the slot | refused (F11.4, unchanged) |
| Weapon dropped by G, death or the `give` swap, picked up by anyone | its clip plus the reserve that travelled in its box (F11.4); no DefaultMagazines (criterion 5) |
| `give <code>` | `TF_GiveWeapon` drops the slot occupant (with its reserve), then the new weapon arrives as new (criterion 7; edge case "give of the held weapon") |
| impulse 101 | the USP arrives as new (12 + 60), then the existing `GiveAmmo( max )` fills to 100 — unchanged end result |
| Two weapons of one ammo type (the dev primary and the USP share `45acp`) | each adds its own reserve under the one limit (D7) |

## 5. Contract summary

- `tf_magazines` (§4.1), `CBaseWeaponContext::DefaultMagazines()`, `AWP_DEFAULT_MAGAZINES 3`.
- Invariants: a new weapon always arrives with a full magazine; the reserve never exceeds the carry limit; a weapon with
  `m_iDefaultAmmo == 0` never triggers a DefaultMagazines grant; a dropped duplicate is refused; a new duplicate adds only
  reserve and never changes the held clip.

## 6. Files to create / change

Fork (`tf/p12c-default-magazines` from **`tf-base-25`**, tagged **`tf-base-26`**; see §9):

| Path | Change |
|---|---|
| `game_shared/weapons/tf_magazines.{h,cpp}` | new (§4.1; picked up by the `game_shared/weapons/*.cpp` globs of both DLLs) |
| `game_shared/weapons/awp.h` | `AWP_DEFAULT_MAGAZINES` |
| `game_shared/weapon_context.{h,cpp}` | `DefaultMagazines()` |
| `game_shared/weapons/tf_loadout.{h,cpp}` | row 24 → 60, comments |
| `server/weapons.cpp` | `ExtractAmmo` (§4.3) |
| `server/gamerules/gamerules.cpp` | `CanHavePlayerItem` (§4.4) |
| `server/player.cpp` | `TF_GiveDefaultLoadout` top-up (§4.5) |
| `client/tf_weapons_selftest.cpp` | the approved 24 → 60 change and the new `TestDefaultMagazines` (§7) |
| `TACTICAL_FORCE.md` | new section "DefaultMagazines (P12c)"; line 108 ("12 loaded and 24 in reserve" → 60) and P11d's "a second USP is refused with its ammo" updated |

`hl` (`features/p12c-default-magazines`): gitlink bump to `tf-base-26`; `README.md:111` ("12 rounds loaded and 24 in reserve" → 60); this folder's `implementation-plan.md` and `evidence/`.

## 7. Tests to define

### 7.1 Existing test that changes — confirmed by the human (OQ-C2, 2026-11-29)

| File:line | Today | Change |
|---|---|---|
| `client/tf_weapons_selftest.cpp:199-200` (`TestLoadoutAndPaths`) | `items[0].reserveAmmo == 24`, message "weapon_hkusp, 45acp, 24; the ammo resolves" | `== 60`, message "weapon_hkusp, 45acp, 60; the ammo resolves" |

No other existing assertion changes (searched `client/*selftest*.cpp` for the loadout, `reserveAmmo`, `CanCarry`,
`DecideGive` and `24`: `CanCarry`/`DecideGive` are untouched, the new rule is a new function). Any other change that turns
out to be needed stops the work and goes back to the human through the product-owner.

### 7.2 New self-test cases (`tf_weapons_selftest`, new function `TestDefaultMagazines`)

| Function | Cases |
|---|---|
| `DefaultMagazinesFor` | `WEAPON_HKUSP` 5, `WEAPON_COLTPYTHON` 5, `WEAPON_AWP` 3; unknown 0, 31, 99, −1 → 5 |
| `ReserveFor` | (12, 5) 60; (6, 5) 30; (10, 3) 30; (12, 0) 0; (12, −1) 0 (invalid DefaultMagazines, criterion 8); (0, 5) 0; (−1, 5) 0 (no-clip weapon); (100000, 100000) → 999 (guard, no overflow) |
| `CappedAdd` | (60, 0, 100) 60; (60, 60, 100) 40 (D7); (60, 100, 100) 0; (60, 120, 100) 0 (corrupt over-limit); (30, 0, 30) 30; (−5, 0, 100) 0; (10, 0, −1) 0 |
| `ForNewWeapon` | USP (12, 5, 0, 100) → {12, 60}; Colt (6, 5, 0, 36) → {6, 30}; AWP (10, 3, 0, 30) → {10, 30} (criterion 2); at the cap (12, 5, 100, 100) → {12, 0} (criterion 6); near the cap (6, 5, 30, 36) → {6, 6}; invalid mags (12, −1, 0, 100) → {12, 0}; no clip (−1, 5, 0, 100) → {0, 0} |
| `ForDuplicate` | (12, 5, 24, 100) 60; (12, 5, 80, 100) 20; (12, 5, 100, 100) 0; (10, 3, 0, 30) 30 |
| `DecidePickup` | secondary slot 1: (1, 0, false, true) Take; (1, 1, false, true) Refuse (Colt held, USP offered); (1, 0, true, true) AmmoOnly; (1, 0, true, false) Refuse (dropped duplicate); primary slot 0: (0, 1, false, false) Refuse; (0, 0, false, false) Take (a dropped weapon into a free slot); unknown slot −1: (−1, 5, false, true) Take; `PickupKindName` for each kind and "" for 99 |
| loadout cross-check (new assertion) | `DefaultLoadout()[0].reserveAmmo == tf_magazines::ReserveFor( HKUSP_MAX_CLIP, tf_magazines::DefaultMagazinesFor( WEAPON_HKUSP ))` |
| chamber (edge case) | `ReserveFor( HKUSP_MAX_CLIP, 5 ) == 60` and `!= ( HKUSP_MAX_CLIP + 1 ) * 5` (the chambered round is not part of the magazine) |

The server functions (`ExtractAmmo`, `CanHavePlayerItem`, `TF_GiveDefaultLoadout`) are thin glue over these pure
functions; they are covered by the smoke runs below, which log every grant (`TFMAG`).

### 7.3 Smoke runs and evidence (`evidence/`; `developer 2`; `sv_cheats 1` where `give` is used)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 build; `TF_DEV_TESTS` build; `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_minimap_selftest`, `tf_hud_selftest` | clean; all PASS (with the approved 60) |
| E2 | SP `scripts\run.bat x64 +map fy_dust_c11` | spawn: HUD 12 \| 60; `TFMAG new weapon_hkusp clip=12 reserve=0->60 mags=5 cap=100` |
| E3 | `give colt-python` (USP dropped by the swap), `give awp` | Colt 6 \| 30; AWP 10 \| 30; each a `TFMAG new` line |
| E4 | map-style duplicate: holding the USP, fire and reload until the reserve is 30, then `impulse 101` (it gives a **new** `weapon_hkusp` through `GiveNamedItem` while the player holds one, i.e. the map pick-up path). Dropped duplicate: G the USP, `give hk-usp` (slot free: a new one), walk over the dropped box | impulse 101: `TFMAG duplicate weapon_hkusp ... reserve=30->90` logged before its own `GiveAmmo( max )` fills to 100; still one USP; held clip unchanged. Dropped box: refused, `TFDROP slot 1: weapon_hkusp refused (refuse)`, the box stays |
| E5 | dropped weapon: G the USP with 7 loaded and 60 reserve, pick it up | 7 \| 60 (the box carried the reserve, F11.4), no `TFMAG` line |
| E6 | cap: `give ammo_45acp` until 100, then drop and `give hk-usp` | the new USP has 12 loaded, the reserve stays 100 (`reserve=100->100`) |
| E7 | SP save and load after E3 | the same clip and reserve after loading |
| E8 | listen server `+maxplayers 4 +map fy_dust_c11`, client B: spawn, die (`kill`), respawn | 12 \| 60 at each spawn on host and B; no `Host_Error` |
| E9 | impulse 101 (`sv_cheats 1`) | USP with 100 reserve (unchanged end result) |

## 8. Done when

Clean x64 build; all self-tests pass with only the approved 24 → 60 change; E1-E9 logged with no `Host_Error`;
`TACTICAL_FORCE.md` updated; fork PR merged as `tf-base-26`; `hl` gitlink bumped.

## 9. Fork tag order

P12a and P12b are tagged `tf-base-24` and `tf-base-25` in merge order (see their designs). **P12c branches from
`tf-base-25`** (the tag that contains both) and is tagged **`tf-base-26`**. If P12a or P12b is not merged yet when P12c
starts, branch from the latest tag and merge `master` before the PR; the tag is always "latest + 1" at merge time.

## 10. Risks and remaining ambiguity

- **R1 — Duplicate at the cap.** With the reserve already at the limit, a map duplicate adds nothing, so it is refused and
  stays on the floor (HL behaviour). The description's "gains the same reserve amount, capped" is read as "0 at the cap,
  item not consumed". P12e uses the same reading for armouries (no item used up when nothing is taken).
- **R2 — CanHavePlayerItem change.** P11d's documented "a second USP is refused with its ammo" now applies only to dropped
  weapons. A map that places many copies of one weapon becomes an ammo source (D4, intended).
