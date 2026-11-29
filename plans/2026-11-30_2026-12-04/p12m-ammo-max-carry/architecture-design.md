# P12m — MaxCarry per ammo type, DefaultCarry per weapon, clip-only drops, armoury quantity 1: architecture design

## 0. Source requirement (the human's words, verbatim; no `description.txt` exists for this task by the human's choice)

> "In CBasePlayerAmmo (or some classes else), define a property named Max carry to define how much ammo a play can carry for that ammo type.
> Change the DefaultMagazines to Max carry, so instead of multiply default magazine to have a specific number of ammo to give play when the weapon is given, now play will receive the exact backpack ammo. For HK USP, it must be 100, Colt python to be 30, Awp to be 30, M3 to be 32.
> By default, user can carry 100 ammo of .45 ACP, 64 of gauge, 60 of .338 magnum, 60 of .357.
> Once the weapon is dropped, only drop the weapon with its ammo in the clip, do not drop player ammo.
> When player touches the amoury_entity on the ground, give the Default carry of Weapon_ class, the total ammo cannot be greater than the number player can carry. Also, in amoury_entity, there is a property to specify the amount of stacked item, ignore it, just treate one amoury entity has quantity of 1"

Additional requirement from the human for the same task (relayed by the main session, verbatim):

> "in addition, when player touches a weapon, do not auto switch to that weapon (for now, when player holds secondary weapon and touches on primary weapon, primary weapon was changed automatically)"

- **Task:** P12m (`plans/2026-11-30_2026-12-04/p12m-ammo-max-carry/`). The product-owner step was skipped by the human's
  choice; the quote above is the only requirement text. No `description.txt` is created.
- **Feature ID:** none assigned (no `features.md` row yet). It changes F11.4 (drop), F12.3 (P12c DefaultMagazines) and
  F12.5 (P12e armoury).
- **Depends on (as merged):** P11c (ammo table `tf_ammo`), P11d (drop, slots, weapon boxes), P11i, P11o, P12d (the four
  weapons), P11j (`give` swap), P12c (new-weapon grant, `tf-base-26`), P12e (armoury, `tf-base-28`). Latest fork tag is
  **`tf-base-35`** (P12l).
- **Blocks:** nothing.
- **Status:** **CONFIRMED 2026-11-29** — the human replied "approve all": every open question in §10 (OQ-1 to OQ-8) takes the recommended answer, including the self-test changes in §7.1 (rows 1-8). Recorded by the developer. Original text: (a) the existing self-test assertions that must change (§7.1)
  and (b) the open questions in §10. Without a "yes" to §7.1 the developer must not start.
- **Author:** architect agent, 2026-11-29. No production code written. Sources read in `game/primext` at `tf-base-35`:
  `game_shared/weapons/tf_ammo.{h,cpp}`, `tf_magazines.{h,cpp}`, `tf_loadout.{h,cpp}`, `tf_armoury.h`, `tf_weapon_registry.h`,
  `tf_dev_primary.h`, `hk_usp.h`, `colt_python.h`, `awp.h`, `m3.h` (and their `GetItemInfo`), `weapon_context.{h,cpp}:83,423`;
  `server/weapons.cpp:63-80` (`MaxAmmoCarry`), `:750-790` (`AddPrimaryAmmo`), `:877-930` (`ExtractAmmo`), `:1075-1210`
  (`CWeaponBox::Touch`); `server/player.cpp:390-450` (TF death drop), `:3341-3362` (`TF_GiveDefaultLoadout`), `:3573-3578`
  (impulse 101), `:4256-4262` (`WeaponList` message), `:4623-4660` (`TF_DropItem`), `:4692-4740` (`TF_GiveWeapon`),
  `:4748-4795` (`TF_DropWeaponInBox`); `server/gamerules/gamerules.cpp:81-120`; `server/entities/armoury_entity.cpp`;
  `client/ammo.cpp:612`, `client/hud_panels_draw.cpp:394`; `client/tf_weapons_selftest.cpp`; prior designs P12c, P12e.

## 1. Goal

Each ammo type has a **MaxCarry** (.45 ACP 100, 12-gauge 64, .338 60, .357 60); each weapon has a **DefaultCarry**
(USP 100, Colt Python 30, AWP 30, M3 32) that replaces P12c's DefaultMagazines as the exact reserve a new weapon brings
(capped by MaxCarry); a dropped weapon takes only its clip and the player keeps the reserve; an `armoury_entity` is always
quantity 1; and picking up a weapon never changes the weapon the player is holding.

## 2. Findings that shape the design

1. **"Max carry" already exists as data, on the ammo type, not on `CBasePlayerAmmo`.** `tf_ammo::AmmoType::maxCarry`
   (`tf_ammo.h:24`) is the single source of the carry limit: `MaxAmmoCarry()` (`weapons.cpp:63-68`), every weapon's
   `ItemInfo::iMaxAmmo1` (`p->iMaxAmmo1 = ammo ? ammo->maxCarry : -1` in each `GetItemInfo`), the four `ammo_*` pickups,
   impulse 101, the armoury cap check and the loadout. The HUD gets it through `WeaponList` (`WRITE_BYTE( II.iMaxAmmo1 )`,
   `player.cpp:4261` → `WEAPON::iMax1`, `client/ammo.cpp:612` → `AmmoInput::maxReserve`). A field on `CBasePlayerAmmo` would
   be the wrong home: a weapon can be given with no ammo entity anywhere, and the client must know the limit too. So the
   "property named Max carry" **is `tf_ammo::AmmoType::maxCarry`**; this task only changes three values. The values travel
   as a byte (≤ 255), so 64 is safe.
2. **Today's values** (`tf_ammo.cpp`): 45acp 100, 357mag **36**, 338mag **30**, 12gauge **40**. New: 100, **60**, **60**, **64**.
3. **P12c grant** (`ExtractAmmo`, `weapons.cpp:877-930`): a new weapon (`m_iDefaultAmmo > 0`) fills its clip
   (`m_iDefaultAmmo` = magazine size) and adds `magazine × DefaultMagazines` reserve, capped (`tf_magazines::ForNewWeapon`);
   a new duplicate adds the same amount as reserve only (`ForDuplicate`). The new rule replaces only the reserve amount; the
   "new vs dropped" test (`m_iDefaultAmmo > 0`), the duplicate rule and `DecidePickup` stay.
4. **Drop today packs the reserve.** `TF_DropItem` (G and the `give` swap) calls `TF_DropWeaponInBox( …, true )`, which moves
   **all** reserve of that ammo type into the box (`player.cpp:4765-4773`). The MP death drop passes `rgCarries[i]` from
   `tf_loadout::AssignReserveAmmo` (the first dropped weapon of each type carries the reserve). The only call sites of
   `TF_DropWeaponInBox` are these two.
5. **A dropped weapon is never "new" again** (`m_iDefaultAmmo == 0` after the first grant), so picking it up adds only its
   clip (`AddPrimaryAmmo( 0, … )` with a loaded clip gives 0 reserve). With clip-only drops this also closes an ammo loop:
   G + pick up can never mint reserve.
6. **Armoury quantity.** `CArmoury` reads `count` into `m_iCount`, `SanitizeCount` makes ≤ 0 into 1, each take decrements,
   at 0 it hides (`armoury_entity.cpp:33-35, 61, 120-124`). The armoury already gives through `TF_GiveNewItem`, i.e. the
   P12c new-weapon path, so "give the Default carry of Weapon_ class, capped" follows automatically from §4.3.
7. **Spawn loadout** row `{ "weapon_hkusp", "45acp", 60 }`; `TF_GiveDefaultLoadout` only tops up what the weapon's own grant
   did not give. With DefaultCarry 100 the row becomes 100 (a top-up of 0 on every normal spawn).

8. **Auto-switch on pick-up is server-side only.** `CBasePlayer::AddPlayerItem` (`player.cpp:3730-3734`) calls
   `g_pGameRules->FShouldSwitchWeapon` after a weapon is added and then `SwitchWeapon`. SP (`CHalfLifeRules`,
   `singleplay_gamerules.cpp:68-82`) switches whenever the active weapon can holster; MP (`CHalfLifeMultiplay`,
   `multiplay_gamerules.cpp:270-296`) switches when the new weapon's `iWeight` is higher (AWP 30, M3 20 > Colt 7, USP 5:
   exactly the reported "secondary held, primary touched, switched" case). Every pick-up path ends there: `DefaultTouch`
   (map weapons, `weapons.cpp:583`), `CWeaponBox::Touch` (`:1146`), the armoury (`TF_GiveNewItem` -> `DispatchTouch`),
   `GiveNamedItem` (spawn loadout, impulse 101, `give`, `game_player_equip`). A duplicate (`AddDuplicate`) never switches.
   There is no client-side auto-switch: no `cl_autowepswitch` or similar exists in `game/primext` (searched `client/`,
   `server/`, `common/`); the engine is not involved. The spawn loadout **depends** on the empty-handed switch (the player
   spawns with no active item and the USP is deployed by this rule), and `give` selects explicitly with `SelectItem`
   (`player.cpp:4734`), independent of the rule.

## 3. Database / API / environment

- **Database changes:** none (no database). Save/restore: no new saved field. `m_rgAmmo`, `m_iDefaultAmmo`, the armoury's
  `m_iItem`/`m_iCount` are already saved. The `WeaponList` network message is unchanged (it already carries `iMaxAmmo1`).
- **API changes:** none (no user message, event, delta or console-command change).
- **Environment variables / cvars:** none. All values are fixed in code (the human gave exact numbers).

## 4. Module design

### 4.1 Terminology (fixed for code, logs and docs)

| Name | Belongs to | Meaning | Where |
|---|---|---|---|
| **MaxCarry** | ammo type | the most reserve (backpack) rounds of that type a player can hold; the clip is not counted (OQ-3) | `tf_ammo::AmmoType::maxCarry` (existing field) |
| **DefaultCarry** | weapon class | the reserve rounds a **new** weapon adds to the player's backpack, capped by MaxCarry; replaces DefaultMagazines | `tf_carry::DefaultCarryFor( weaponId )`, `CBaseWeaponContext::DefaultCarry()` |

### 4.2 Ammo table — `game_shared/weapons/tf_ammo.cpp` (values only)

| Row | maxCarry today → new | Comment to write |
|---|---|---|
| `45acp` | 100 → 100 | unchanged (P12m confirms 100) |
| `357mag` | 36 → **60** | `// P12m (human 2026-11-29): MaxCarry 60` |
| `338mag` | 30 → **60** | `// P12m (human 2026-11-29): MaxCarry 60` |
| `12gauge` | 40 → **64** | replace the "40 = 8 x DefaultMagazines 5" comment with `// P12m (human 2026-11-29): MaxCarry 64` |

`pickupAmount` (12 / 6 / 10 / 8) is unchanged (OQ-6). `tf_ammo.h` gets one comment on `maxCarry`:
`// MaxCarry (P12m): the most reserve rounds of this type a player holds; the clip is not counted. iMaxAmmo1, the HUD and every GiveAmmo cap read it`.

### 4.3 Pure module — `game_shared/weapons/tf_carry.{h,cpp}` (new; replaces `tf_magazines.{h,cpp}`, which are deleted)

Both DLLs pick it up through the existing `game_shared/weapons/*.cpp` globs (as `tf_magazines.cpp` was). No engine calls.

```cpp
namespace tf_carry
{
constexpr int kMaxReserve = 999;	// arithmetic guard (the HUD reserve field has 4 cells; MaxCarry values are far lower)

// DefaultCarry of a weapon id: one constexpr row per weapon, no if-chain on ids.
//   WEAPON_HKUSP -> HKUSP_DEFAULT_CARRY (100), WEAPON_COLTPYTHON -> COLTPYTHON_DEFAULT_CARRY (30),
//   WEAPON_AWP -> AWP_DEFAULT_CARRY (30), WEAPON_M3 -> M3_DEFAULT_CARRY (32),
//   #ifdef TF_DEV_TESTS: WEAPON_TF_DEVPRIMARY -> HKUSP_DEFAULT_CARRY (it is a USP in the primary slot)
// Unknown id (including -1) -> 0: a weapon with no row brings no reserve (the self-test requires a row for every registry weapon).
int DefaultCarryFor( int weaponId );

// How much a grant may add: clamp( wanted, 0, maxCarry - reserveNow ). At or over the limit, or maxCarry < 0 -> 0.  (unchanged from tf_magazines)
int CappedAdd( int wanted, int reserveNow, int maxCarry );

struct Grant { int loaded; int reserveAdded; };
// A new weapon reaching a player who does not hold it: a full magazine (magazineSize; 0 for a no-clip weapon, magazineSize < 1)
// and CappedAdd( clamp( defaultCarry, 0, kMaxReserve ), reserveNow, maxCarry ).
Grant ForNewWeapon( int magazineSize, int defaultCarry, int reserveNow, int maxCarry );
// A new weapon whose class the player already holds: the held weapon is untouched; only the capped DefaultCarry.
int ForDuplicate( int defaultCarry, int reserveNow, int maxCarry );

// Moved unchanged from tf_magazines (P12c D4/D5): Take / AmmoOnly / Refuse.
enum class PickupKind { Take = 0, AmmoOnly = 1, Refuse = 2 };
PickupKind DecidePickup( int itemSlot, int otherClassInSlot, bool sameClassHeld, bool isNewWeapon );
const char *PickupKindName( PickupKind kind );	// "take", "ammo-only", "refuse"; "" out of range
}
```

Removed with `tf_magazines`: `kDefaultMagazines`, `DefaultMagazinesFor`, `ReserveFor`. `tf_carry.cpp` includes
`weapons/hk_usp.h`, `colt_python.h`, `awp.h`, `m3.h`, `tf_loadout.h` (for `CanCarry`) and, under `TF_DEV_TESTS`,
`tf_dev_primary.h`.

### 4.4 Weapon constants and accessor

- `hk_usp.h`: `#define HKUSP_DEFAULT_CARRY 100	// P12m (human 2026-11-29): reserve a new USP brings`.
- `colt_python.h`: `#define COLTPYTHON_DEFAULT_CARRY 30`.
- `awp.h`: `AWP_DEFAULT_MAGAZINES 3` is **replaced** by `#define AWP_DEFAULT_CARRY 30`.
- `m3.h`: `#define M3_DEFAULT_CARRY 32`; the `M3_DEFAULT_GIVE` comment "(P12c adds 8 x 5 = 40 reserve)" becomes
  "(P12m: plus M3_DEFAULT_CARRY reserve)". `m3.cpp:33` comment likewise.
- `*_DEFAULT_GIVE` (the full magazine loaded into a new weapon) is **unchanged** for all four weapons (OQ-2).
- `weapon_context.h:83`: `int DefaultMagazines() const;` becomes `int DefaultCarry() const;	// P12m: reserve a new weapon brings (tf_carry)`;
  `weapon_context.cpp:423` returns `tf_carry::DefaultCarryFor( m_iId )`; the include switches to `weapons/tf_carry.h`.

### 4.5 Server: the new-weapon grant — `server/weapons.cpp` `CBasePlayerWeapon::ExtractAmmo`

Same structure as P12c; only the amount changes.

```text
if pszAmmo1() and m_iDefaultAmmo > 0 and tf_ammo::ByName( pszAmmo1() ) and pWeapon->m_pPlayer:   // a NEW TF weapon
    carry = m_pWeaponContext->DefaultCarry(); maxCarry = iMaxAmmo1(); mag = iMaxClip(); before = reserve
    first copy (pWeapon == this):
        pWeapon->AddPrimaryAmmo( m_iDefaultAmmo, pszAmmo1(), mag, maxCarry )     // unchanged: fills the empty clip
        add = tf_carry::ForNewWeapon( mag, carry, reserveNow, maxCarry ).reserveAdded
        if add > 0: GiveAmmo( add, pszAmmo1(), maxCarry ); iReturn = TRUE
    duplicate:
        add = tf_carry::ForDuplicate( carry, before, maxCarry ); if add > 0: GiveAmmo + "items/9mmclip1.wav"; iReturn = add > 0
    ALERT( at_aiconsole, "TFCARRY %s %s clip=%d reserve=%d->%d carry=%d cap=%d\n", first ? "new" : "duplicate", classname, clip, before, after, carry, maxCarry )
    m_iDefaultAmmo = 0
else: unchanged HL path
```

The log tag `TFMAG … mags=` becomes `TFCARRY … carry=` (the concept changed; old evidence keeps the old tag).

### 4.6 Server: the pick-up decision — `server/gamerules/gamerules.cpp`

Only the namespace changes: `tf_magazines::` → `tf_carry::` (include `weapons/tf_carry.h`); the comment "P11d + P12c"
gets "(P12m: tf_carry)". Behaviour identical.

### 4.7 Server: drops are clip-only — `server/player.{h,cpp}`

- `TF_DropWeaponInBox( CBasePlayerItem *pItem, const Vector &origin, const Vector &velocity )`: the `packReserveAmmo`
  parameter and the packing block (`player.cpp:4765-4773`) are **removed**. The box holds the weapon, whose own
  `m_iClip` is the only ammo it carries. The player's `m_rgAmmo` is not touched. Log lines become
  `TFDROP %s clip=%d reserve-kept=%d staytime=%g (0 = never)` (MP) and `TFDROP %s clip=%d reserve-kept=%d (single-player: stays)`,
  where `reserve-kept` is the dropper's remaining reserve of that type (0 for a no-ammo weapon).
- `TF_DropItem` (G, `drop <classname>`, the `give` swap through `TF_GiveWeapon`): calls the new signature. The comment
  "All reserve ammo of its type goes with it (CS)" becomes "P12m: only the loaded rounds go with it; the reserve stays with the player".
- MP death drop (`PackDeadPlayerItems`, `GR_PLR_DROP_GUN_TF` branch): `rgAmmoIds`, `rgCarries` and the
  `tf_loadout::AssignReserveAmmo` call are removed; each dropped weapon goes into its box with its clip only;
  `RemoveAllItems( TRUE )` then discards the reserve as today (dead players keep nothing; respawn gives the loadout).
  This is the recommended reading of "once the weapon is dropped" (OQ-4). If the human answers OQ-4 the other way, keep the
  parameter and the `AssignReserveAmmo` call for the death path only, and §7.1 row 8 is dropped.
- `tf_loadout::AssignReserveAmmo` (`tf_loadout.{h,cpp}`) is deleted: it has no caller left (no dead code).
- Unchanged: `CWeaponBox::Touch` (a TF box now simply contains no ammo); map-placed `weaponbox` entities with ammo keys still
  give their ammo; the legacy (non-TF) `PackDeadPlayerItems` path below the TF branch.

Resulting behaviour:

| Situation | Result |
|---|---|
| G with the USP at 7 loaded, 100 reserve | box: USP with 7; player keeps 100 .45 ACP and no weapon (HUD panel hides as today) |
| Any player picks that box up (slot free) | 7 loaded, reserve unchanged (dropped weapon: no DefaultCarry) |
| `give colt-python` while holding the USP | the USP is dropped with its clip, the .45 reserve stays; the Colt arrives as new: 6 \| 30 |
| MP death holding M3 (5 \| 40) and USP (12 \| 100) | two boxes: M3 with 5, USP with 12; the reserve is lost with the dead player |

### 4.8 Server: the spawn loadout

- `tf_loadout.cpp`: row `{ "weapon_hkusp", "45acp", 100 }`, comment `// P12m (human 2026-11-29): 12 loaded + HKUSP_DEFAULT_CARRY 100;
  the self-test cross-checks it (a literal keeps tf_loadout free of weapon headers)`.
- `server/player.cpp` `TF_GiveDefaultLoadout`: comment "P12c: the new weapon already brings its DefaultMagazines" →
  "P12m: the new weapon already brings its DefaultCarry"; logic unchanged (top-up only).
- Impulse 101: unchanged code; result 12 | 100.

### 4.9 Server: the armoury is quantity 1 — `game_shared/weapons/tf_armoury.{h,cpp}`, `server/entities/armoury_entity.cpp`

- `tf_armoury.h`: `int SanitizeCount( int count )` is **replaced** by
  `constexpr int kQuantity = 1;	// P12m (human 2026-11-29): one armoury = one item; the map's "count" key is ignored`.
- `CArmoury::KeyValue`: `count` is still consumed (`fHandled = TRUE`, so no "unhandled key" noise) and stored in a new
  local-only member `int m_iMapCount = 0;` (not saved, used only for the spawn log).
- `CArmoury::Spawn`: `m_iCount = tf_armoury::kQuantity;` log
  `TFARMOURY kept item=%d (%s) count=%d (ignored, quantity 1) at (...)`.
- `CArmoury::ArmouryTouch`: after a successful `TF_GiveNewItem`, `m_iCount = 0` (not `--`), log `… left=0`, `Hide()`. Setting 0
  instead of decrementing also hides at once an armoury restored from a save made before P12m with a larger count.
- `tf_armoury::Decide( remaining, … )` is unchanged (remaining is 1 or 0). Header comments of `tf_armoury.h` and
  `armoury_entity.cpp` ("Each pick-up takes one of `count`") are updated.
- What an armoury gives is P12c/P12m's new-weapon rule (§4.5): slot free → the weapon, full magazine + DefaultCarry capped;
  same weapon held → DefaultCarry capped as reserve only (`take-ammo`); reserve already at MaxCarry → `refuse-at-cap`, the
  armoury stays; different weapon in the slot → `refuse-slot-full`, the armoury stays. Unchanged rules, new amounts.

### 4.10 No auto-switch on pick-up — `game_shared/weapons/tf_loadout.{h,cpp}`, both game rules

- Pure rule in `tf_loadout` (it already owns the slot and pick-up rules; both DLLs, self-tested):

  ```cpp
  // P12m (human 2026-11-29): a weapon the player picks up is never deployed over the weapon in hand. It is deployed only when
  // the player holds nothing (spawn loadout, the first weapon after dropping the last one) and it can deploy.
  bool ShouldDeployOnPickup( bool hasActiveItem, bool newCanDeploy );	// !hasActiveItem && newCanDeploy
  ```
- `CHalfLifeRules::FShouldSwitchWeapon` and `CHalfLifeMultiplay::FShouldSwitchWeapon` both become
  `return tf_loadout::ShouldDeployOnPickup( pPlayer->m_pActiveItem != NULL, pWeapon->CanDeploy() ? true : false );` with a
  `developer 2` line when a switch is withheld: `TFPICKUP %s added, still holding %s (no auto-switch)`. The weight comparison
  and the SP "always switch" are removed. A teamplay rules class, if present, inherits the MP rule (the developer checks that
  no other `FShouldSwitchWeapon` override exists).
- `AddPlayerItem` is **unchanged** (it still asks the game rules), so every pick-up path (§2.8) follows the new rule with no
  per-path code, and a future pick-up path cannot bypass it.
- Not affected: `GetNextBestWeapon` (choosing a weapon after a drop or when the active one runs dry) and its weight order;
  `SelectItem`, slot keys, `lastinv`; the `give` command, which still deploys the given weapon through its explicit
  `SelectItem` (OQ-8); the spawn loadout (empty-handed, so deployed). Impulse 101 while holding a weapon no longer switches
  to the USP (consistent with the rule).
- The picked-up weapon still appears in the HUD weapon list (`WeaponList`, sent by `AddToPlayer` as today) and the pick-up
  sound plays; only the deploy is withheld.

## 5. Contract summary

- `tf_ammo::AmmoType::maxCarry` = MaxCarry: 45acp 100, 357mag 60, 338mag 60, 12gauge 64.
- `tf_carry` (§4.3); `HKUSP_DEFAULT_CARRY 100`, `COLTPYTHON_DEFAULT_CARRY 30`, `AWP_DEFAULT_CARRY 30`, `M3_DEFAULT_CARRY 32`;
  `CBaseWeaponContext::DefaultCarry()`.
- `CWeaponBox *CBasePlayer::TF_DropWeaponInBox( CBasePlayerItem *pItem, const Vector &origin, const Vector &velocity )`.
- `tf_armoury::kQuantity = 1`.
- `bool tf_loadout::ShouldDeployOnPickup( bool hasActiveItem, bool newCanDeploy )`; both `FShouldSwitchWeapon` overrides use it.
- Invariants: a new weapon arrives with a full magazine and `min( DefaultCarry, MaxCarry − reserve )` extra reserve; the
  reserve never exceeds MaxCarry; DefaultCarry ≤ MaxCarry of the weapon's ammo type; a weapon box made by a player never
  contains reserve ammo; dropping never changes the dropper's reserve; a dropped weapon never grants DefaultCarry; one
  armoury is used up by exactly one successful take; a pick-up never changes `m_pActiveItem` while the player holds a weapon.

## 6. Files to create / change

Fork `redplane/PrimeXT`, branch **`tf/p12m-ammo-max-carry`** from **`tf-base-35`**, PR into `master`, tag **`tf-base-36`**
(if another tag lands first: branch from the latest and tag latest + 1).

| Path | Change |
|---|---|
| `game_shared/weapons/tf_carry.{h,cpp}` | new (§4.3) |
| `game_shared/weapons/tf_magazines.{h,cpp}` | deleted (`git rm`) |
| `game_shared/weapons/tf_ammo.{h,cpp}` | three values and comments (§4.2) |
| `game_shared/weapons/hk_usp.h`, `colt_python.h`, `awp.h`, `m3.h`, `m3.cpp` | DefaultCarry constants, comments (§4.4) |
| `game_shared/weapon_context.{h,cpp}` | `DefaultMagazines()` → `DefaultCarry()` |
| `game_shared/weapons/tf_loadout.{h,cpp}` | row 60 → 100; `AssignReserveAmmo` removed |
| `game_shared/weapons/tf_armoury.{h,cpp}` | `SanitizeCount` → `kQuantity` |
| `server/weapons.cpp` | `ExtractAmmo` (§4.5), include |
| `server/gamerules/gamerules.cpp` | namespace/include (§4.6) |
| `server/player.{h,cpp}` | `TF_DropWeaponInBox` signature and body, `TF_DropItem`, TF death drop, loadout comment (§4.7, §4.8) |
| `server/entities/armoury_entity.{h,cpp}` | quantity 1, `m_iMapCount`, logs (§4.9) |
| `game_shared/weapons/tf_loadout.{h,cpp}` (also) | `ShouldDeployOnPickup` (§4.10); the `deathDropOrder` comment "(and carries the reserve ammo)" dropped |
| `server/gamerules/singleplay_gamerules.cpp`, `server/gamerules/multiplay_gamerules.cpp` | `FShouldSwitchWeapon` (§4.10) |
| `client/tf_weapons_selftest.cpp` | §7.1 changes (after confirmation) and the new `TestDefaultCarry` (§7.2) |
| `TACTICAL_FORCE.md` | section "DefaultMagazines (P12c)" rewritten as "MaxCarry and DefaultCarry (P12m)"; P11d drop bullets (lines ~127, ~137: "all reserve ammo of its type" / "the whole reserve … goes with the first dropped weapon") → clip only; M3 "8 loaded + 40 reserve" → 8 + 32, `carry 40` → 64; Colt/AWP carry limits; armoury section (`count` ignored, quantity 1, DefaultCarry); new bullet "No auto-switch on pick-up (P12m)" in the P11d section; spawn loadout line 108 → 12 + 100; log tag `TFCARRY` |

`hl` repository, branch **`features/p12m-ammo-max-carry`**: gitlink bump to `tf-base-36`; `README.md` (drop paragraph lines
71-76: clip only, reserve stays, death loses the reserve; line 111: M3 "40 in reserve" → 32, "carry 40" → 64; line 119: the
`give` swap "its rounds and reserve go in the box" → "its loaded rounds go in the box"; line 133: "60 in reserve" → 100; the
Colt and AWP paragraphs' reserve and carry numbers; the armoury paragraph; one sentence in the drop/slots paragraph: "Picking up a weapon never switches to it; press its slot key. Only an empty-handed player gets the weapon in hand"); this folder's `implementation-plan.md` and
`evidence/` (written by the developer).

## 7. Tests to define

There is no automated suite beyond the dev-build self-test commands; tests are the `TF_DEV_TESTS` self-tests plus logged
smoke runs.

### 7.1 Existing tests that must change — **CONFIRMED by the human 2026-11-29 (OQ-7, "approve all")**

All in `client/tf_weapons_selftest.cpp` (line numbers at `tf-base-35`). Each change follows directly from a number or rule
in the requirement, but the rules require an explicit "yes" before any existing assertion is changed or deleted.

| # | Line(s) / function | Today | Change | Why |
|---|---|---|---|---|
| 1 | 204-205 `TestLoadoutAndPaths` | `items[0].reserveAmmo == 60` | `== 100`, message "… 45acp, 100 …" | USP DefaultCarry 100 |
| 2 | 491-493 `TestColtPython` | `a->maxCarry == 36`, message "max 36" | `== 60`, "max 60" | .357 MaxCarry 60 |
| 3 | 534-536 `TestAWP` | `a->maxCarry == 30`, "max 30" | `== 60`, "max 60" | .338 MaxCarry 60 |
| 4 | 856-858 `TestM3Data` | `a->maxCarry == 40`, "max 40" | `== 64`, "max 64" | 12-gauge MaxCarry 64 |
| 5 | 886-890 `TestM3Data` (the `tf_magazines` block) | `DefaultMagazinesFor( WEAPON_M3 ) == 5`; `ForNewWeapon( 8, 5, 0, 40 )` → {8, 40}, at cap {8, 0} | `tf_carry::DefaultCarryFor( WEAPON_M3 ) == 32`; `ForNewWeapon( M3_MAX_CLIP, 32, 0, 64 )` → {8, 32}; `( …, 64, 64 )` → {8, 0} | DefaultMagazines removed |
| 6 | 808-850 `TestDefaultMagazines` (whole function, ~20 checks) | DefaultMagazines / ReserveFor / ForNewWeapon / ForDuplicate / DecidePickup / loadout cross-check | **deleted**, replaced by `TestDefaultCarry` (§7.2), which keeps every `CappedAdd` and `DecidePickup` / `PickupKindName` case unchanged and re-expresses the rest; the call at line 1166 is renamed | DefaultMagazines removed |
| 7 | 1089 `TestArmoury` | `SanitizeCount( 0 ) == 1 … SanitizeCount( 3 ) == 3` | `tf_armoury::kQuantity == 1` (and a `static_assert`) | count key ignored |
| 8 | 299-305 (`AssignReserveAmmo`, 5 checks) | the reserve assignment for death boxes | **deleted** with the function | clip-only drops (conditional on OQ-4) |

No other existing assertion changes: searched every `client/*selftest*.cpp` for `maxCarry`, `reserveAmmo`, `tf_magazines`,
`DefaultMagazines`, `ReserveFor`, `SanitizeCount`, `AssignReserveAmmo`; `TestAmmo` (45acp 100) stays; the Colt reload-math
check at ~509 uses a literal reserve of 36 unrelated to the table and stays. If the developer finds any other needed change,
the work stops and goes back to the human.

### 7.2 New self-test cases (`tf_weapons_selftest`, new function `TestDefaultCarry`)

| Function | Cases |
|---|---|
| `DefaultCarryFor` | `WEAPON_HKUSP` 100, `WEAPON_COLTPYTHON` 30, `WEAPON_AWP` 30, `WEAPON_M3` 32; `WEAPON_TF_DEVPRIMARY` 100 (dev build); unknown 0, 31, 99, −1 → 0 |
| table integrity | every `tf_weapon_registry` row has `DefaultCarryFor( weaponId ) > 0`; for the four weapons `DefaultCarryFor ≤ tf_ammo::ByName( <its ammo> )->maxCarry` (USP 100 ≤ 100, Colt 30 ≤ 60, AWP 30 ≤ 60, M3 32 ≤ 64) |
| MaxCarry values | 45acp 100, 357mag 60, 338mag 60, 12gauge 64 (one check; the per-weapon tests in §7.1 rows 2-4 assert them too) |
| constants | `HKUSP_DEFAULT_CARRY == 100`, `COLTPYTHON_DEFAULT_CARRY == 30`, `AWP_DEFAULT_CARRY == 30`, `M3_DEFAULT_CARRY == 32`; `*_DEFAULT_GIVE == *_MAX_CLIP` for the four (a new weapon is still loaded full) |
| `CappedAdd` | the seven P12c cases unchanged: (60,0,100) 60; (60,60,100) 40; (60,100,100) 0; (60,120,100) 0; (30,0,30) 30; (−5,0,100) 0; (10,0,−1) 0 |
| `ForNewWeapon` | USP (12, 100, 0, 100) → {12, 100}; Colt (6, 30, 0, 60) → {6, 30}; AWP (10, 30, 0, 60) → {10, 30}; M3 (8, 32, 0, 64) → {8, 32}; at cap (12, 100, 100, 100) → {12, 0}; partial (6, 30, 45, 60) → {6, 15}; USP with 40 already (12, 100, 40, 100) → {12, 60} (add, capped: OQ-1); defaultCarry 0 → {12, 0}; negative −5 → {12, 0}; 100000 → clamped then capped (12, 100000, 0, 100) → {12, 100}; no clip (−1, 30, 0, 60) → {0, 30} |
| `ForDuplicate` | (100, 24, 100) 76; (100, 100, 100) 0; (30, 50, 60) 10; (32, 0, 64) 32; (0, 0, 64) 0; (30, 0, −1) 0 |
| `DecidePickup` / `PickupKindName` | the P12c cases moved unchanged (free slot Take, other weapon Refuse, new duplicate AmmoOnly, dropped duplicate Refuse, primary full Refuse, dropped into free slot Take, unknown slot Take; names and "" for 99) |
| loadout cross-check | `DefaultLoadout()[0].reserveAmmo == DefaultCarryFor( WEAPON_HKUSP )` |
| `ShouldDeployOnPickup` | (false, true) -> true (empty-handed); (false, false) -> false (cannot deploy); (true, true) -> false (holding a weapon: the reported case); (true, false) -> false |
| armoury | `tf_armoury::kQuantity == 1`; `Decide( kQuantity, … )` never returns `Empty`, `Decide( 0, … )` does (quantity 1 then empty) |

`ExtractAmmo`, `TF_DropWeaponInBox`, the death drop and `ArmouryTouch` are thin server glue over these pure functions and are
covered by the smoke runs, which log every grant (`TFCARRY`), drop (`TFDROP … reserve-kept=`) and armoury take.

### 7.3 Smoke runs and evidence (`evidence/`; `developer 2`; `sv_cheats 1` where `give` is used)

| ID | Run | Pass condition |
|---|---|---|
| E1 | `scripts\build-game.bat` (clean x64) and the `TF_DEV_TESTS` build; run `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_minimap_selftest`, `tf_hud_selftest` | clean build; all PASS |
| E2 | SP `scripts\run.bat x64 +map fy_dust_c11` | spawn: HUD `12 / 100`; `TFCARRY new weapon_hkusp clip=12 reserve=0->100 carry=100 cap=100` |
| E3 | `give colt-python`, then `give awp`, then `give m3` (each swap drops the slot occupant) | Colt `6 / 30`, AWP `10 / 30`, M3 `8 / 32`; each a `TFCARRY new` line; each swap's `TFDROP … reserve-kept=<n>` shows the old reserve stayed (`.45` 100 after the Colt swap, `.338` 30 after the M3 swap) |
| E4 | G the M3 at 5 loaded; pick it up again | `TFDROP weapon_m3 clip=5 reserve-kept=32`; after pick-up `5 / 32` (no `TFCARRY` line: nothing minted) |
| E5 | caps: `give ammo_357mag` (or walk over boxes) until full; same for 338mag, 12gauge, 45acp | reserves stop at 60, 60, 64, 100; HUD reserve field shows those values |
| E6 | duplicate: holding the USP at reserve 40, `impulse 101` (a new USP while holding one) | `TFCARRY duplicate weapon_hkusp … reserve=40->100 carry=100 cap=100`; held clip unchanged |
| E7 | armoury on fy_dust_c11: walk over an M3 armoury (slot free) | M3 `8 / 32`, `TFARMOURY take item=11 … result=take-weapon left=0`, model hidden; spawn log shows `count=1 (ignored, quantity 1)` |
| E8 | armoury duplicate and cap: holding the M3 at reserve 40, second M3 armoury; then at 64, a third | 40 → 64 (`take-ammo`, armoury hidden); at 64: `refuse-at-cap`, the armoury stays |
| E9 | dev: `tf_dev_armoury 25 3` with the secondary slot free | one take gives the USP (`12 / 100`) and hides the armoury; a second touch gives nothing (quantity 1, the 3 is ignored) |
| E10 | SP save after E7/E9, reload | hidden armouries stay hidden; reserves and clips unchanged |
| E11 | listen server `scripts\run.bat x64 +map fy_dust_c11 +maxplayers 4`, client B joins: B spawns (`12 / 100`), takes an AWP armoury (`10 / 30`), is killed | two boxes (AWP with its clip, USP with its clip), no ammo in them; another player picking up the AWP box gets only its clip; B respawns `12 / 100`; no `Host_Error` on host or B |
| E12 | no auto-switch, SP and MP: holding the USP, walk over an AWP armoury (fy_dust_c11 item 10) and a dropped M3 box; holding the Colt, touch a weaponbox with the M3 | the AWP / M3 are added (HUD list, pick-up sound) but the USP / Colt stays in hand; `TFPICKUP ... still holding weapon_hkusp (no auto-switch)`; key 1 then deploys the primary. Empty-handed (G the only weapon, then walk over a box): the weapon is deployed. `give awp` while holding the USP still selects the AWP. MP listen server with client B: the same on B |
| E13 | every run | no `Host_Error` |

## 8. Done when

Clean x64 build; all self-tests pass with only the §7.1 changes (as confirmed) and the new `TestDefaultCarry`; E1-E13
logged with no `Host_Error`; `TACTICAL_FORCE.md` and `README.md` updated; fork PR merged and tagged `tf-base-36`; `hl` PR
bumping the gitlink merged. Conventions followed: the existing fork code style (tabs, `constexpr` data tables with one row
per weapon instead of `if` chains on ids, pure `game_shared/weapons/tf_*` modules shared by both DLLs and covered by the
client self-test, `ALERT( at_aiconsole, "TF<TAG> …" )` logs), CLAUDE.md branch/tag/PR rules. No guidelines are installed.

## 9. Risks

- **R1 — Death loses the reserve.** With clip-only death drops, a killer no longer collects the victim's reserve; MP ammo
  economy then relies on `ammo_*` entities, armouries and new weapons. This is the recommended reading (OQ-4), not CS
  behaviour (CS packs the reserve with the dropped gun).
- **R2 — Reserve without a weapon.** After G the player can hold e.g. 100 .45 ACP and no USP. That is intended ("do not drop
  player ammo"); the HUD hides the ammo panel when no weapon is active, exactly as today.
- **R3 — A new duplicate is now a large ammo source.** A map `weapon_hkusp` or USP armoury while holding the USP adds up to
  100 rounds (was 60). It is still capped at MaxCarry and an at-cap pick-up consumes nothing (P12c R1).
- **R4 — Old save games.** An SP save made before P12m restores armouries with their old `m_iCount`; the first take sets 0
  and hides, so the quantity is 1 from then on. Restored reserves above a new, lower cap cannot happen (all caps rose or
  stayed).

## 10. Open questions for the human (each has a recommended default the design already uses)

**All resolved 2026-11-29: the human replied "approve all"; every question takes the recommended answer given in it.**

- **OQ-1 [RESOLVED 2026-11-29: recommended answer approved] — "receive the exact backpack ammo": add or set?** Recommended: a new weapon **adds** its DefaultCarry to the
  reserve, capped at MaxCarry (the armoury sentence says "the total ammo cannot be greater than the number player can carry",
  which implies adding). For a player with an empty reserve both readings give exactly 100 / 30 / 30 / 32. The difference
  shows only when the player already has some of that ammo (e.g. 40 .45 ACP: add → 100, set → 100; 20 .357 + a new Colt:
  add → 50, set → 30).
- **OQ-2 [RESOLVED 2026-11-29: recommended answer approved] — The magazine is still loaded on top.** Recommended: a new weapon still arrives with a full magazine
  (USP `12 / 100`, Colt `6 / 30`, AWP `10 / 30`, M3 `8 / 32`); DefaultCarry is only the backpack.
- **OQ-3 [RESOLVED 2026-11-29: recommended answer approved] — MaxCarry counts the backpack only, not the clip.** Recommended: yes (the USP's DefaultCarry 100 equals the .45
  MaxCarry 100, which only works if the 12 loaded rounds are not counted). So a player can hold `12 / 100`.
- **OQ-4 [RESOLVED 2026-11-29: recommended answer approved] — Does "dropped" include dying (MP)?** Recommended: yes, every drop (G, `give` swap, death) carries only the clip;
  on death the reserve is lost with the player. Alternative: death boxes keep carrying the reserve as now (CS behaviour) and
  only G/`give` become clip-only — then `AssignReserveAmmo` and its tests stay (§7.1 row 8 is dropped).
- **OQ-5 [RESOLVED 2026-11-29: recommended answer approved] — Ammo box amounts.** Recommended: `ammo_45acp` 12, `ammo_357mag` 6, `ammo_338mag` 10, `ammo_12gauge` 8 stay as
  they are; only the caps change. Say if the boxes should grow with the new caps.
- **OQ-6 [RESOLVED 2026-11-29: recommended answer approved] — Naming.** The requirement uses "Max carry" both for the ammo cap and, in the second sentence, for the per-weapon
  amount (later "Default carry of Weapon_ class"). Recommended names: **MaxCarry** for the ammo type, **DefaultCarry** for
  the weapon (§4.1). The per-ammo "property" stays in the shared `tf_ammo` table rather than on `CBasePlayerAmmo` (§2.1),
  because the client HUD and weapons given without any ammo entity both need it.
- **OQ-8 [RESOLVED 2026-11-29: recommended answer approved] — Which acquisitions may still put the weapon in hand?** Recommended: (a) an **empty-handed** player gets the
  picked-up weapon deployed (otherwise the spawn loadout would leave the player holding nothing, and after G-dropping the last
  weapon a pick-up would stay holstered); (b) the **`give` command** (P11j) still deploys the given weapon: it is an explicit
  request and already calls `SelectItem` itself; (c) impulse 101 does not switch while a weapon is held. Every touch pick-up
  (map weapon, weaponbox, armoury, `game_player_equip`) never switches while a weapon is held. Say if `give` should also stop
  switching, or if an empty-handed pick-up should stay holstered.
- **OQ-7 [RESOLVED 2026-11-29: recommended answer approved] — Confirm the existing self-test changes in §7.1** (rows 1-8). This is the blocking item.
