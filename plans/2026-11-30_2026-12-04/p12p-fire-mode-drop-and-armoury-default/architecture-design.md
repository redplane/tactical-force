# P12p — Firing mode kept on drop; armoury pick-up firing mode: architecture design

- **Task:** P12p (`plans/2026-11-30_2026-12-04/p12p-fire-mode-drop-and-armoury-default/`). Requirement items 3 and 4 of the
  human's 2026-11-29 request (the same request adds the AUG A2 in P12r and the AR-10 in P12s).
- **Feature IDs:** none assigned (no product-owner pass). Suggested F12.13 "Firing mode kept on drop" and F12.14 "Armoury
  pick-up firing mode". `description.txt` is a DRAFT by the architect for the product-owner or the human to confirm.
- **Depends on (as merged):** P12i (`tf_trigger`, per-instance mode, save field, `tf-base-32`), P12o-A/B (`TFTrigger`
  message, HUD indicator, the FAMAS, `tf-base-38`/`tf-base-39`), P12e/P12m (armoury, quantity 1), P11d/P11j (G drop,
  death drop, give-replace). Latest fork tag: **`tf-base-39`**.
- **Status:** **ready** (no existing test changes; OQ-P1 and OQ-P2 resolved by the human 2026-11-29 at the recommended defaults).
- **Author:** architect agent, 2026-11-29. No production code written. Read (read only) at `tf-base-39`:
  `server/player.cpp` (`TF_DropItem` 4641, `TF_DropWeaponInBox` 4770, `TF_GiveNewItem` 5272, `AddPlayerItem` 3685,
  `UpdateClientData` `TFTrigger` 4017), `server/weapons.cpp` (`CWeaponBox::Touch` 1082, `PackWeapon` 1265,
  `CBasePlayerWeapon::AddToPlayer` 678, save field `m_iTriggerMode` 414), `server/entities/armoury_entity.cpp`
  (`ArmouryTouch`), `game_shared/weapon_context.{h,cpp}` (`SetTriggerMode`, `ApplyTriggerModeState`),
  `game_shared/weapons/tf_trigger_mode.h`, `client/weapon_predicting_context.cpp` (`ReadWeaponSpecificData` 224-250),
  `client/hud_firemode.cpp`.

## 1. Goal

A dropped weapon keeps its firing mode for whoever picks it up, and a weapon taken new from an `armoury_entity` starts in
Full-Auto when it supports it, otherwise Semi.

## 2. Findings

1. **Requirement 3 already holds by construction at `tf-base-39`; it has never been evidenced.** Every drop path packs the
   *same* weapon entity (and so the same `CBaseWeaponContext`, whose `m_iTriggerMode` is per instance) into a weapon box:
   G (`DropPlayerItem` → `TF_DropItem` → `TF_DropWeaponInBox` → `PackWeapon`), give-replace (`TF_GiveWeapon` →
   `TF_DropItem`) and the MP death drop (`player.cpp:531-557` → `PackWeapon`). `CWeaponBox::Touch` hands that entity to
   the new owner (`AddPlayerItem` → `AttachToPlayer`); nothing on that path (`AddToPlayer`, `AddWeapon`, `Deploy`)
   touches the mode. The save field (`weapons.cpp:414`) covers a weapon lying in a box. The new owner's client learns the
   mode from `weapon_data_t.m_iWeaponState` (prediction, `ApplyTriggerModeState`) and from `TFTrigger`
   (`m_iClientTriggerState` differs for the new owner, so it is sent). The P12o evidence `E-B10-persistence.txt` covers
   holster and save/load only; it does **not** contain a G-drop/pick-up or another-player pick-up run. This task therefore
   adds an explicit pick-up log line and the missing evidence, and fixes any defect the evidence finds (§6, rule R).
2. **A duplicate pick-up never transfers a mode.** A box whose weapon class the player already holds is refused (P12c
   "a dropped duplicate stays refused"), so no "merge" case exists.
3. **Requirement 4 is not observable with today's weapons** (USP, Colt, AWP, M3: Semi only; FAMAS: default already
   Full-Auto). It becomes visible only for a weapon whose default is not Full-Auto but which supports it. It is therefore
   specified as an explicit pure rule, covered by the self-test with test mode tables, and applied in the armoury path.
4. **Where the armoury creates the weapon.** `CArmoury::ArmouryTouch` → `CBasePlayer::TF_GiveNewItem( classname )`:
   `CreateEntityByName` → `DispatchSpawn` (the context is built with the registry default) → `DispatchTouch` (the player
   takes it). The mode must be set between `DispatchSpawn` and `DispatchTouch`, so the weapon is already in the right mode
   when `Deploy`/HUD/network first see it. `TF_GiveNewItem` is used only by the armoury.

## 3. Database / API / environment

- **Database changes:** none (no database). Save/restore: no new field (the P12i `m_iTriggerMode` field already carries it).
- **API changes:** none (no HTTP API). Game protocol: none (no new message, field or event).
- **Environment variables / cvars:** none.

## 4. Design

### 4.1 Pure rule (`game_shared/weapons/tf_trigger_mode.h`, changed, header-only)

```cpp
namespace tf_trigger
{
// P12p (requirement 4): the mode of a weapon taken NEW from an armoury_entity. Priority Full-Auto > Semi; a mask with neither
// (a Burst-only weapon, none exists) keeps the weapon's own default. Always returns a supported flag for a valid def.
constexpr TriggerMode ArmouryMode( const ModeDef &d );
}
```

`ArmouryMode( d )` = `kFullAuto` if `IsSupported( d, kFullAuto )`, else `kSemi` if `IsSupported( d, kSemi )`, else
`d.defaultMode`. "Supports multiple modes" in the requirement collapses into this priority: a weapon with Full-Auto gets
Full-Auto; any other weapon gets Semi when it has it (single-mode Semi weapons are unchanged).

### 4.2 Armoury path (`server/player.{h,cpp}`, `server/entities/armoury_entity.cpp`, changed)

- `bool CBasePlayer::TF_GiveNewItem( const char *classname, bool armouryMode = false );` — a trailing parameter (the
  only caller passes `true`). After `DispatchSpawn` succeeds and before `DispatchTouch`: if `armouryMode` and the entity is
  a `CBasePlayerWeapon` with a context, `ctx->SetTriggerMode( tf_trigger::ArmouryMode( ctx->TriggerModeDef() ))` (cannot
  fail: the rule returns a supported flag) and log at developer 2
  `TFTRIGGER armoury-default w=<code> mode=<name> default=<name>`.
- `CArmoury::ArmouryTouch` calls `TF_GiveNewItem( map->classname, true )`.
- A take that turns into ammo only (same class held) kills the created entity: its mode is irrelevant and the held
  weapon's mode is not touched.

### 4.3 Drop path (`server/weapons.cpp`, changed: logging only)

- `CWeaponBox::Touch`: after `pItem->AttachToPlayer( pPlayer )` for a `CBasePlayerWeapon` with a context, log at
  developer 2 `TFTRIGGER pickup w=<code> mode=<name> player=<n> source=box` (next to the existing `TFDROP box taken` line).
- `CBasePlayer::TF_DropWeaponInBox`: log `TFTRIGGER drop w=<code> mode=<name> player=<n>` before `PackWeapon`.
- No behaviour change is planned. **Rule R:** if any evidence run (§7.2) shows a different mode after a pick-up (server
  log, client log or HUD), the developer stops, records the failing run and the cause in the evidence README, fixes it in
  this task (the fix stays inside the drop/pick-up path: no change to the `tf_trigger` rules) and re-runs the whole §7.2
  set.

### 4.4 What does not change

`give`, the spawn loadout, map-placed `weapon_*` entities and MP weapon respawns keep the registry default (requirement 4
names only the armoury; OQ-P1). The FAMAS default stays Full-Auto (P12o-B); the armoury result for it is Full-Auto too.

## 5. Contract

| Unit | Contract |
|---|---|
| `tf_trigger` | `constexpr TriggerMode ArmouryMode( const ModeDef &d )` |
| `CBasePlayer` | `bool TF_GiveNewItem( const char *classname, bool armouryMode = false )` |
| Logs (developer 2) | `TFTRIGGER armoury-default w= mode= default=`, `TFTRIGGER drop w= mode= player=`, `TFTRIGGER pickup w= mode= player= source=box` |
| Invariant | a weapon entity's mode changes only by `switch_fire_mode`, a save load, or (once, at creation) the armoury rule |

## 6. Files to create / change

Fork `redplane/PrimeXT`, branch `tf/p12p-fire-mode-drop-armoury` from `tf-base-39`, tag **`tf-base-40`**:

| Path | Change |
|---|---|
| `game_shared/weapons/tf_trigger_mode.h` | `ArmouryMode` (§4.1) |
| `server/player.h`, `server/player.cpp` | `TF_GiveNewItem` parameter and mode set (§4.2); drop log (§4.3) |
| `server/entities/armoury_entity.cpp` | pass `true` |
| `server/weapons.cpp` | pick-up log (§4.3) |
| `client/tf_trigger_selftest.cpp` | new `TestArmouryMode` (§7.1) |
| `TACTICAL_FORCE.md` | "Firing modes": drop/pick-up keeps the mode; armoury rule |

`hl`, `features/p12p-fire-mode-drop-armoury`: gitlink → `tf-base-40`; `README.md` (one line each for the two rules); this
folder's `implementation-plan.md` and `evidence/`.

## 7. Tests to define

### 7.1 New self-test cases (`client/tf_trigger_selftest.cpp`, `TestArmouryMode`, `TF_DEV_TESTS`)

| Case | Expected |
|---|---|
| `ArmouryMode( { kSemi, kSemi } )` (USP-like) | `kSemi` |
| `ArmouryMode( { kSemi | kFullAuto, kSemi } )` | `kFullAuto` (default Semi is overridden) |
| `ArmouryMode( { kSemi | kFullAuto, kFullAuto } )` | `kFullAuto` |
| `ArmouryMode( { kFullAuto, kFullAuto } )` | `kFullAuto` |
| `ArmouryMode( { 7, kSemi, burst } )`, `( { 7, kBurst, burst } )` | `kFullAuto` |
| `ArmouryMode( { kSemi | kBurst, kBurst, burst } )` | `kSemi` (Semi beats Burst) |
| `ArmouryMode( { kBurst, kBurst, burst } )` | `kBurst` (own default) |
| every registry row | the result is supported by the row (`IsSupported`); USP, Colt, AWP, M3 → Semi; FAMAS → Full-Auto |
| `static_assert` | `ArmouryMode` is usable in a constant expression |
| live context | a `CTriggerTestContext` with `{ kSemi | kFullAuto, kSemi }`: `SetTriggerMode( ArmouryMode( TriggerModeDef() ))` returns true and `GetTriggerMode() == kFullAuto` |

### 7.2 Smoke evidence (`evidence/`, developer 2, `sv_cheats 1`; full screenshots in `.tools/p12p/`, committed crops ≤ 150 KB)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 release and dev builds; every self-test suite | 0 failed (`E1-selftests.txt`) |
| E2 | SP `fy_dust_c11`: `give famas-g2`, T to Semi, G, walk over the box | `TFTRIGGER drop … mode=semi`, `pickup … mode=semi`; HUD 1 bullet; Fire held 1 s → one shot |
| E3 | SP: Burst, G, `save`, `load`, pick up | mode burst after the load and after the pick-up; 3-round burst |
| E4 | listen server `+maxplayers 4`, client B `cl_lw 1`: host A sets Semi, G; B picks up | host `pickup … player=B mode=semi`; B `TFTRIGGER`/`TFHUD firemode semi` on B's console; B's Fire held 1 s → one shot (`side=client` and `side=server` agree) |
| E5 | as E4 with B `cl_lw 0` | B's indicator 1 bullet (from `TFTrigger`); B fires Semi |
| E6 | MP death drop: B sets Burst, `kill`; A picks up the box | A fires 3-round bursts; indicator 3 bullets |
| E7 | give-replace: holding a Semi FAMAS, `give famas-g2` | the dropped box's FAMAS is Semi when picked up later; the new one is Full-Auto |
| E8 | armoury: `tf_armourytest` (item 20) and `tf_dev_armoury 20` on `fy_dust_c11` | `TFTRIGGER armoury-default w=famas-g2 mode=full-auto default=full-auto`; with the FAMAS held, a second item 20 → `take-ammo`, the held FAMAS keeps its mode (set Semi first) |
| E9 | release build `scripts\smoke-map.bat fy_dust_c11 60` | no `Host_Error` |

Existing tests that must change: **none** (searched every `client/*selftest*.cpp` for `TF_GiveNewItem`, `ArmouryTouch`,
`TriggerModeDef`; the new parameter has a default).

## 8. Done when

Clean x64 release and dev builds; all self-tests pass; E1-E9 logged (screenshots looked at and described, otherwise marked
NOT verified); no `Host_Error`; fork PR merged and tagged `tf-base-40`; `hl` PR bumping the gitlink merged.
Conventions followed: the fork's style (tabs, pure `game_shared/weapons/tf_*` rules shared by both DLLs, `TF<TAG>`
developer-2 logs), the CLAUDE.md branch/tag/PR rules. No guidelines are installed.

## 9. Risks

- **R-P1:** if E2-E7 reveal a client-only defect (e.g. a stale HUD state for the new owner), the fix may touch
  `client/hud_firemode.cpp` or the `TFTrigger` send condition; rule R keeps it inside this task.
- **R-P2:** requirement 4 has no visible effect until a weapon with default ≠ Full-Auto and Full-Auto support exists;
  only the self-test proves it today.

## 10. Open questions (all resolved by the human 2026-11-29 at the recommended defaults)

- **OQ-P1 — Scope of the "Full-Auto first" rule:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **armoury only** (the requirement's wording). Alternative:
  the same rule for `give`, the spawn loadout and map weapons (it would make it the registry default for all new weapons).
- **OQ-P2 — Burst-only weapons** **RESOLVED (human, 2026-11-29): the recommended default.** (none exist): recommended their own default. Alternative: refuse such a weapon in the
  armoury table (self-test).
