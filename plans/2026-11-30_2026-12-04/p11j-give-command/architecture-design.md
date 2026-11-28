# P11j — `give <weapon-code>` with slot replacement: architecture design

- **Task:** P11j (`plans/2026-11-30_2026-12-04/p11j-give-command/`). **There is no `description.txt` yet.** The
  architect does not write it. The product-owner (or the human) creates it; the proposed content is in §12.
- **Feature ID:** proposed F11.10.
- **Depends on:** P11i (`tf-base-18`: two Secondary weapons to swap) → P11h; it reuses P11d's drop and slot rule.
  Fork branch `tf/p11j-give-command` from `tf-base-18`, tagged `tf-base-19`. **Blocks:** nothing.
- **Status:** **ready** (design accepted by the human, 2026-11-28). **Existing tests that must change: none** (§7).
  OQ-J1..J4 are resolved at their defaults (§11). It waits only for the `description.txt` (product-owner, from §12).
- **Requirement (the human, relayed by the coordinator, 2026-11-28):** `give hk-usp`, `give colt-python`. Before
  giving, check the weapon's slot. If the player already has a weapon in that slot, drop it (the P11d drop), then give
  the new one. It must work in SP and MP; say who may use it in MP; say how it coexists with the existing `give`.
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-16`
  and `engine/xash3d-fwgs` at the pinned gitlink, read only.

## 1. Goal

`give` accepts a TF weapon code (or that weapon's classname). If the weapon's HUD slot is occupied, it drops the
occupant the way G does, then gives the new weapon and selects it. Every other argument keeps today's `give`
behaviour.

## 2. Findings

1. **The engine owns the console name; the game owns the behaviour.**
   - FWGS registers `give` on the client with a NULL handler (`engine/client/cl_main.c:3763`). That means "forward to
     the server".
   - The server game handles it in `ClientCommand` (`server/client.cpp:401-408`): if `g_flWeaponCheat != 0`, it runs
     `GiveNamedItem( CMD_ARGV(1) )`.
   - So the new behaviour **extends the existing server handler**. There is no second command and no engine change.
2. **The cheat gate:** `g_flWeaponCheat = CVAR_GET_FLOAT( "sv_cheats" )` is read **once, at world spawn**
   (`server/world.cpp:842`). Setting `sv_cheats 1` takes effect at the next map load. Impulse 101 and `fov` use the
   same gate.
3. **Autocomplete:** the engine completes `give <Tab>` with the base names of `sprites/<prefix>*.txt`, which are
   classnames (`engine/common/con_utils.c:517-546`). Codes such as `hk-usp` cannot be completed without an engine
   change, so classnames must keep working. After P11k removes the HL `weapon_*.txt` files, the list shows only TF
   weapons.
4. **`GiveNamedItem`** (`player.cpp:3286`) creates the entity at the player and dispatches it.
   - P11a's filter makes removed HL classes return −1 there.
   - P11d's `CanHavePlayerItem` slot rule refuses a second weapon in a full slot, so **`give weapon_hkusp` while holding
     a USP gives nothing today** (P11d E5).
5. **The P11d drop** is `DropPlayerItem( name )`. Its guards (dead, observer, intermission, `CanDrop`), reload cancel,
   switch, `TF_DropWeaponInBox` and reserve-ammo packing all live inside it. Nothing exposes "drop *this* item"
   separately.

## 3. Coexistence decision

**Decision: one `give`, two paths, chosen by the argument.**

| Argument | Path |
|---|---|
| a TF weapon **code** (`hk-usp`, `colt-python`; case-insensitive) | **TF give** (slot replacement) |
| a TF weapon **classname** (`weapon_hkusp`, `weapon_coltpython`) | **TF give** as well. Autocomplete produces classnames, and a player must not get two behaviours for the same weapon |
| anything else (`ammo_45acp`, `item_healthkit`, `weapon_question`, removed HL classnames, ...) | **legacy** `GiveNamedItem`, unchanged. Removed HL classes are still refused by the P11a filter |
| no argument | prints the usage and the list of TF weapon codes |

The alternative was a separate command (`tf_give`). It was rejected: the human asked for `give`, and two commands for
one job is worse.

## 4. Design

### 4.1 Weapon code registry: `game_shared/weapons/tf_weapon_registry.{h,cpp}` (new, both DLLs)

```cpp
namespace tf_weapon_registry {
struct WeaponEntry { const char *code; const char *classname; int weaponId; };
// rows: { HKUSP_CODE, "weapon_hkusp", WEAPON_HKUSP }, { COLTPYTHON_CODE, "weapon_coltpython", WEAPON_COLTPYTHON }
// (TF_DEV_TESTS builds add { "tf-devprimary", "weapon_tf_devprimary", WEAPON_TF_DEVPRIMARY })
const WeaponEntry *FindByCode( const char *code );            // case-insensitive; nullptr / "" -> nullptr
const WeaponEntry *FindByClassname( const char *classname );  // case-insensitive
const WeaponEntry *Resolve( const char *arg );                // FindByCode, then FindByClassname
int  Count();
const WeaponEntry &At( int index );
}
```

- The slot is **not** stored here. It is read at run time from `CBaseWeaponContext::ItemInfoArray[ weaponId ].iSlot`,
  the same value P11d's `CanHavePlayerItem` uses. One source of truth.
- A new weapon adds one row. The weapon task adds it, and the self-test checks that each row's code passes the
  convention.

### 4.2 Pure decision: `tf_loadout` (extends P11d)

```cpp
namespace tf_loadout {
enum class GiveAction { Give, DropThenGive, RemoveThenGive, Refuse };
// itemsInSlot = how many items the player carries in the target slot (0..n)
GiveAction DecideGive( int itemSlot, int itemsInSlot );
//   rule == nullptr (unknown slot)           -> Give
//   itemsInSlot < rule->maxItems             -> Give           (for example Grenade with 3 of 4)
//   full and rule->droppable                 -> DropThenGive   (Primary, Secondary, Equipment)
//   full and not droppable                   -> RemoveThenGive (Melee: a future knife is replaced, not thrown) — OQ-J3
}
```

`Refuse` is reserved for the state guards below. The pure function never returns it, which keeps the function free of
player state.

### 4.3 Server: `CBasePlayer` (`server/player.{h,cpp}`)

```cpp
// P11j: drop one specific item, exactly as the G key does (P11d §3.3 steps 2-6). Returns false if a guard refused.
bool TF_DropItem( CBasePlayerItem *pItem );
// P11j: the TF give path. Returns false (and prints why) if refused.
bool TF_GiveWeapon( const tf_weapon_registry::WeaponEntry &entry );
```

- **Refactor, not a rewrite:** `DropPlayerItem( name )` keeps its signature. It finds the item, runs the guards and
  then calls `TF_DropItem( item )`. G behaviour is unchanged (P11d's E-tests still apply).
- `TF_GiveWeapon( entry )`:
  1. **Guards, giving `Refuse`:** the player is dead, an observer or spectator, or `g_fGameOver`. It prints
     `give: not now` to the player's console.
  2. `slot = ItemInfoArray[ entry.weaponId ].iSlot`. Collect the items in that slot over all `m_rgpPlayerItems` lists.
     This is the same counting loop as P11d's `CanHavePlayerItem`; extract it into
     `int TF_CountItemsInSlot( int slot, CBasePlayerItem **out, int maxOut )`, used by both.
  3. `DecideGive( slot, count )`:
     - **DropThenGive:** for each item in the slot (one today), `TF_DropItem( item )`. This includes **the same
       weapon** (`give hk-usp` while holding a USP drops the old one and gives a fresh one, OQ-J2). If a drop is
       refused, stop and print the reason.
     - **RemoveThenGive:** `RemovePlayerItem` + `Kill` for each item. Nothing reaches the floor.
     - **Give:** nothing to do first.
  4. `GiveNamedItem( entry.classname )`, then `SelectItem( entry.classname )`, so the new weapon is in hand (OQ-J4).
  5. Print to the player's console: `give: dropped <old code>, gave <new code>` or `give: gave <code>`. Log at
     `at_aiconsole`: `TFGIVE player=%d code=%s slot=%d action=%s`.
- **Order matters, and it is correct:**
  - the old weapon box leaves the player 10 units forward at 400 u/s (P11d) and only becomes touchable once it is on
    the ground;
  - by then the new weapon fills the slot, so the box's `Touch` is refused by the slot rule and the box stays on the
    floor;
  - the new weapon's entity is created at the player's origin and picked up at once (the slot is free at that
    moment).
- **Ammo** follows P11d unchanged:
  - the dropped weapon takes its clip and **all** reserve of its ammo type;
  - the new weapon arrives with its default clip (USP 12, Colt 6) and no reserve unless the player already had that
    ammo type;
  - so `give hk-usp` on top of a USP leaves a fresh 12 and the reserve goes into the box (OQ-J2 discusses this).

### 4.4 `ClientCommand` (`server/client.cpp:401`)

```
else if give:
	if !TF_CheatsAllowed(): print "give: requires sv_cheats 1" and return        (OQ-J1)
	if CMD_ARGC() < 2: print usage + the registry codes and return
	entry = tf_weapon_registry::Resolve( CMD_ARGV(1) )
	entry ? player->TF_GiveWeapon( *entry ) : player->GiveNamedItem( STRING( ALLOC_STRING( CMD_ARGV(1) ) ) )   // legacy
```

`TF_CheatsAllowed()` is a new one-line server helper. It returns
`g_flWeaponCheat != 0 || CVAR_GET_FLOAT( "sv_cheats" ) != 0`, so `sv_cheats 1` works at once, without a map reload
(OQ-J1). It is used **only** by `give`; impulse 101 and `fov` keep their gate.

### 4.5 Who may use it (SP and MP)

| Mode | Who | Recommendation |
|---|---|---|
| SP | the player, when `sv_cheats` is 1 | as HL and CS today |
| Listen server / dedicated MP | **any** connected player, when `sv_cheats` is 1 on the server | as HL and CS `give`. `sv_cheats` is a server-only setting the host controls, so turning it on is consent for everyone. A host-only restriction would differ from every other cheat command and needs a "host" notion that dedicated servers do not have (OQ-J1) |

Without `sv_cheats`, nobody can use it, the host included. The message is printed to the caller only.

## 5. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API. The **console command contract changes** (it is the "API" of this task):

| Command | Status | Arguments | Success | Refusals (exact console text) |
|---|---|---|---|---|
| `give <code>` | **changed** (new path) | a TF weapon code, case-insensitive | slot occupant dropped (G behaviour) or removed (non-droppable), new weapon given and selected; `give: dropped <old>, gave <new>` or `give: gave <code>` | `give: requires sv_cheats 1`; `give: not now` (dead, observer, intermission); `give: cannot drop <code>` (a P11d guard refused) |
| `give <weapon_classname of a TF weapon>` | **changed** | as above | as above | as above |
| `give <other classname>` | unchanged | any entity classname | legacy `GiveNamedItem` | unchanged (silent), plus the new cheats message |
| `give` | **changed** | none | prints `usage: give <weapon-code or classname>` and `TF weapons: hk-usp colt-python` | — |

- **Environment variables / cvars:** none new. `sv_cheats` is an existing engine cvar.

## 6. Files to create / change (fork `tf/p11j-give-command` from `tf-base-18`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | **new** |
| `game_shared/weapons/tf_loadout.{h,cpp}` | `GiveAction`, `DecideGive` |
| `server/player.{h,cpp}` | `TF_DropItem` (extracted from `DropPlayerItem`), `TF_CountItemsInSlot`, `TF_GiveWeapon` |
| `server/gamerules/gamerules.cpp` | `CanHavePlayerItem` uses `TF_CountItemsInSlot` (same behaviour) |
| `server/client.cpp` | the `give` branch; `TF_CheatsAllowed` |
| `client/tf_weapons_selftest.cpp` | **new cases** (§7.1) |
| `TACTICAL_FORCE.md` | the command, the cheat rule, the registry |

`hl` (`features/p11j-give-command`): the gitlink bump to `tf-base-19`, a README "Console commands" entry, and
`evidence/`.

## 7. Tests to define

**Existing tests that must change: none.** The P11d smoke E5 ("`give weapon_hkusp` while holding one → refused") was
a **smoke** case, not a self-test, and is not re-run here. Its behaviour intentionally changes for TF classnames (now
drop-and-replace). It remains true for map pick-ups and weapon boxes, which still go through `CanHavePlayerItem`.
Recorded so the reviewer sees it; it is not an automated test edit.

### 7.1 `tf_weapons_selftest` (added cases)

| Function | Cases |
|---|---|
| `FindByCode` | `"hk-usp"`, `"HK-USP"` → USP / 16; `"colt-python"` → 26; `"hkusp"`, `"weapon_hkusp"`, `""`, `nullptr`, `"crowbar"` → nullptr |
| `FindByClassname` | `"weapon_hkusp"`, `"WEAPON_COLTPYTHON"` → found; `"hk-usp"`, `"weapon_9mmhandgun"`, `nullptr` → nullptr |
| `Resolve` | code → found; classname → found; `"ammo_45acp"` → nullptr (legacy path) |
| registry integrity | codes unique and convention-valid (`[a-z0-9-]`, 1..20 characters); classname == `"weapon_"` + the code without hyphens; IDs unique, ≥ 16, < 32; no classname on the P11a filter list |
| `DecideGive` | Secondary with 0 → Give; with 1 → DropThenGive; Primary 1 → DropThenGive; Melee 1 → RemoveThenGive; Melee 0 → Give; Grenade 3 → Give, 4 → RemoveThenGive (not droppable by G); Equipment 1 → DropThenGive; unknown slot 9 with 5 → Give |

### 7.2 Smoke evidence (logs in `evidence/`; `developer 2`)

| ID | Run | Pass condition |
|---|---|---|
| E1 | build + `TF_DEV_TESTS`; self-test | clean x64 build; all PASS |
| E2 | SP, `sv_cheats 0`: `give colt-python` | `give: requires sv_cheats 1`; nothing changes |
| E3 | SP, `sv_cheats 1` set **after** the map loaded: spawn with the USP (12 / 24), `give colt-python` | the USP lands in front as `w_hk-usp` with 12 + 24 inside; the Colt is in hand with 6; `TFGIVE ... action=DropThenGive`; walking over the USP box does nothing (slot full) |
| E4 | `give hk-usp` | the Colt is dropped and a fresh USP (12, reserve 0) is in hand; then G-drop it and pick up the old USP box → 12 + 24 back |
| E5 | `give HK-USP`, `give weapon_coltpython` | same path (code case and classname) |
| E6 | `give ammo_45acp`, `give item_healthkit`, `give weapon_9mmhandgun` | legacy behaviour: ammo given; health kit given; the HL pistol refused by the filter (one filter log line) |
| E7 | `give` with no argument | the usage line and `TF weapons: hk-usp colt-python` |
| E8 | dead, as a spectator, at intermission | `give: not now`; no box, nothing given |
| E9 | during a USP reload, `give colt-python` | the reload is cancelled (P11d); the dropped USP keeps its pre-reload clip |
| E10 | listen server + second client B, `sv_cheats 1` on the host: B runs `give colt-python` (`cl_lw 1`) | A sees B's USP box land and B holding the Colt; B's HUD shows 6; no prediction glitch (no ghost shots after the switch); then `sv_cheats 0` → B is refused |
| E11 | `give <Tab>` in the console | lists classnames (engine behaviour; codes are not completed: documented) |
| E12 | no `Host_Error` in any run | — |

## 8. Risks

- **R1:** with cheats on, repeated `give` calls litter the floor with boxes. In MP they expire after
  `tf_weapon_staytime`; in SP they stay (P11d criterion 9). Accepted: it is a cheat.
- **R2:** `TF_CheatsAllowed` reads `sv_cheats` live for `give` only, while impulse 101 still needs a map reload. This
  inconsistency is documented (OQ-J1 offers to align them).

## 9. Extensibility

A new weapon = one registry row (plus its own task). Slot, drop and replacement rules come from the slot table, so
a future primary rifle or knife works with no change here.

## 10. Done when

- The fork PR is merged and tagged `tf-base-19`, and the `hl` PR bumps the gitlink.
- The self-tests pass and E1-E12 pass with logs. No `Host_Error` in SP or MP.
- The engine is untouched; P11d's G-drop behaviour is unchanged (its smoke E3/E4 re-run once).

## 11. Open questions (all resolved 2026-11-28: the human accepted every default)

- **OQ-J1 — Who may use it in MP, and when cheats apply:** **Resolved (2026-11-28): default accepted.** Default: anyone, when the server's `sv_cheats` is 1, read
  live (no map reload) for `give`. The alternatives are host-only (listen server) or keeping the map-load read as for
  impulse 101.
- **OQ-J2 — Giving the weapon you already hold:** **Resolved (2026-11-28): default accepted.** Default: drop the old one and give a fresh one (literal reading: "if
  the player already has a weapon in that slot, drop it"). The reserve ammo goes into the dropped box (the P11d rule).
  The alternative is to refill the held weapon instead and drop nothing.
- **OQ-J3 — Non-droppable slots (future knife, grenades):** **Resolved (2026-11-28): default accepted.** Default: the occupant is removed, not thrown. The
  alternative is to refuse the give.
- **OQ-J4 — Switch to the new weapon:** **Resolved (2026-11-28): default accepted.** Default: yes, it is selected at once. The alternative is the HL rule (only
  if it is "better").

## 12. Proposed `description.txt` (for the product-owner / human to create)

Title: P11j — `give <weapon-code>` replaces the weapon in that slot.
User story: as a tester, I can type `give colt-python` to swap my pistol for the Colt, the same way as dropping it with G
and picking up the Colt.
Acceptance criteria:
1. `give <code>` works for every TF weapon code (`hk-usp`, `colt-python`), case-insensitive, and the TF weapon
   classnames behave the same.
2. If the weapon's slot is occupied, the occupant is dropped exactly as with G (clip and reserve inside, a pick-up-able
   box), then the new weapon is given and selected.
3. If the slot is free, the weapon is simply given and selected.
4. It needs `sv_cheats 1`, in SP and MP; in MP any player may use it while cheats are on; without cheats it prints a
   clear refusal.
5. Dead players, spectators and intermission: refused with a message, nothing changes.
6. Every other `give` argument behaves as before; removed Half-Life items stay unobtainable.
7. `give` with no argument prints usage and the list of codes.
