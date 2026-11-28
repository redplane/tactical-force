# P11b — Remove the HEV suit; 100 HP: architecture design

- **Task:** P11b (`plans/2026-11-30_2026-12-04/p11b-remove-hev-suit/`). The requirement is in `description.txt`
  (an architect DRAFT; the product-owner owns it).
- **Feature ID:** proposed F11.2.
- **Depends on:** P11a (merge order; shared files). **Blocks:** P11c.
- **Status:** **ready.** Deleting the self-test case `client/crosshair_selftest.cpp:156` ("Visibility no suit
  -> Hidden", §7.1) was approved by the human on 2026-11-28 (relayed by the coordinator).
- **Revision 2 (2026-11-28):** `item_suit` and `item_battery` are removed through P11a's explicit map-load
  filter (new rows of kind `HEVItem`), not by self-removing classes. This keeps one mechanism for all removed
  Half-Life items.
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-9`.

## 1. Goal

Remove the HEV suit as a concept: no `WEAPON_SUIT` bit, no suit gating, no HEV voice and no armour sources.
Every player spawns with 100 HP.

## 2. Findings

1. **The suit is weapon bit 31** (`WEAPON_SUIT = MAX_WEAPONS - 1`, `game_shared/cdll_dll.h:25`; the
   `WEAPON_ALLWEAPONS` mask is in `item_info.h:26`). It is given by:
   - `item_suit` (`entities/item_suit.cpp:45`);
   - the spawn-spot flag 1 (`gamerules.cpp:73-77`);
   - the MP spawn (`multiplay_gamerules.cpp:526`);
   - impulse 101 (`player.cpp:3867`).
2. **Server gates on `HasWeapon( WEAPON_SUIT )`:**
   - the death flatline `player.cpp:256`;
   - `RemoveAllItems` (`:722-770`, with a `removeSuit` parameter used by `player_weaponstrip` `:5247`);
   - `CheckSuitUpdate` (`:2324`, which also gates the Geiger counter) and `SetSuitUpdate` (`:2386`);
   - the flashlight (`:3680`);
   - `func_healthcharger.cpp:81`, `func_recharge.cpp:84`, `item_battery.cpp:49`, `item_generic.cpp:35`,
     `item_longjump.cpp:38`, `item_suit.cpp:33`.
3. **HEV voice:** 28 `SetSuitUpdate` / `EMIT_*_SUIT` sites in `player.cpp`, plus `item_antidote`,
   `item_battery`, `item_longjump`, `item_suit` and `sound.cpp` (the `EMIT_SOUND_SUIT` / `EMIT_GROUPNAME_SUIT`
   helpers). Multiplayer already mutes the voice (`player.cpp:2329,2389`).
4. **Client gates:**
   - `ammo.cpp:400` (weapon slot selection) and `:809` (ammo HUD);
   - `battery.cpp:77` (armour HUD), `health.cpp:199` (health HUD), `hud_flashlight.cpp:96`;
   - `hud_crosshair.cpp:134` → `VisState::hasSuit` (`crosshair_math.h:47`);
   - `ammohistory.h:45` (the null-bits mask).
5. **Health is already 100:** `CBasePlayer::Spawn` sets `pev->health = 100`, `armorvalue = 0`,
   `max_health = health` (`player.cpp:2900-2905`). Criterion 1 needs no change, only a test.
6. **Armour absorption** (`ARMOR_RATIO`, `player.cpp:324-381`) is inert with `armorvalue == 0`.

## 3. Design

**Remove the concept rather than auto-granting the bit.** Auto-granting the bit (CS's own approach) would keep
every gate. A strip (`player_weaponstrip`, `RemoveAllItems`) would then remove the "suit" and hide the HUD,
and HEV voice code would stay reachable in SP. Removing the bit makes criteria 3 and 7 true by construction.

Server:
- Delete `WEAPON_SUIT`. Bit 31 stays reserved and unused; a comment in `cdll_dll.h` says so.
  `WEAPON_ALLWEAPONS` becomes all weapon bits.
- `RemoveAllItems( BOOL removeCycler = TRUE )`: drop the `removeSuit` parameter and its branches. Update the
  callers (`player.cpp:586,691`, `multiplay_gamerules.cpp:471`, `player_weaponstrip` `:5247`). The
  `SF_REMOVE_SUIT` flag is ignored (criterion 9).
- `CGameRules::GetPlayerSpawnSpot`: remove the "start with suit" branch (criterion 9). MP `PlayerSpawn`:
  remove `AddWeapon( WEAPON_SUIT )`.
- **HEV voice removed entirely:**
  - delete `SetSuitUpdate`, the suit playlist members (`m_rgSuitPlayList`, `m_flSuitUpdate`,
    `m_iSuitPlayNext`, `m_rgiSuitNoRepeat`, `m_rgflSuitNoRepeatTime` and their DATADESC entries), the
    `SUIT_*` constants (`player.h:48-57`) and every call;
  - delete the `EMIT_SOUND_SUIT` / `EMIT_GROUPNAME_SUIT` / `EMIT_GROUPID_SUIT` helpers in `sound.cpp`;
  - the death flatline goes;
  - `CheckSuitUpdate` is renamed `CheckGeiger` and keeps only the ungated `UpdateGeigerCounter()` call.
    Geiger clicks are an environmental cue, not HEV voice (a decision; the human can say otherwise).
- Flashlight: ungated. `FAllowFlashlight()` still applies in MP (`mp_flashlight`).
- **Entities:**
  - `item_suit` and `item_battery`: their classes are **deleted**. Two rows are added to P11a's
    `TF_REMOVED_HL_CLASSNAMES` list: `X( item_suit, HEVItem )` and `X( item_battery, HEVItem )`. The
    tombstone class exports them and `DispatchSpawn` refuses them at map load and at runtime. The developer
    log counts them in the "HEV items" column (criteria 2, 5).
  - `func_recharge`: kept as a brush entity. `Use` plays the deny sound `items/suitchargeno1.wav` (from the
    Half-Life base, already precached) and gives nothing; the juice logic and `armorvalue` writes go
    (criterion 5).
  - `func_healthcharger`: the suit check is removed (criterion 6). `item_healthkit`: its HEV sentence goes.
  - `item_longjump`, `item_antidote`, `item_security`, `item_generic`: the suit checks and HEV sentences go.
    `item_generic`'s `SF_ONLY_IF_IN_SUIT` flag is ignored (criterion 8).
  - `items.cpp:65` (`ITEM_SUIT` case of the item-by-index spawner): removed.
- Impulse 101: remove `item_suit` and `item_battery`.

Client:
- Remove every `HasWeapon( WEAPON_SUIT )` gate listed in §2.4.
- `CHudBattery`: removed from the HUD list (`hud.h` member, `Init` / `VidInit` in `hud.cpp`) and its
  `gmsgBattery` hook. The server **stops sending** `Battery` messages (`player.cpp` `UpdateClientData`): with
  no armour the message carries nothing.
- `crosshair_math.h`: remove `VisState::hasSuit` and its rule in `ComputeVisibility`.
  `hud_crosshair.cpp:134` goes. "No weapon → hidden" stays.

## 4. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API. Network: the `Battery` user message is **no longer sent**. Its registration
  may stay (harmless) or go; the developer removes both the server send and the client hook. No
  `weapon_data_t` or delta change.
- **Environment variables:** none.

## 5. Contract

```cpp
// server/player.h
void RemoveAllItems( BOOL removeCycler = TRUE );   // was ( BOOL removeSuit, BOOL removeCycler = TRUE )
void CheckGeiger( void );                          // was CheckSuitUpdate(); only the geiger counter
// removed: SetSuitUpdate, SUIT_* constants, the suit playlist members
// client/crosshair_math.h: struct VisState loses `bool hasSuit;`
// game_shared/cdll_dll.h: WEAPON_SUIT removed; bit 31 reserved
```

## 6. Files to create / change (fork, branch `tf/p11b-remove-hev-suit` from `tf-base-10`)

| Path | Change |
|---|---|
| `game_shared/cdll_dll.h`, `game_shared/item_info.h` | `WEAPON_SUIT` removed, mask updated |
| `server/player.{h,cpp}` | §3 server items |
| `server/sound.cpp` (+ its header) | suit sound helpers removed |
| `server/gamerules/gamerules.cpp`, `multiplay_gamerules.cpp` | spawn-spot flag, MP suit grant, `RemoveAllItems` call |
| `game_shared/weapons/tf_map_filter.h` | two `HEVItem` rows |
| `server/entities/item_suit.*`, `item_battery.*` | delete (exported by the P11a tombstone instead) |
| `func_recharge.*`, `func_healthcharger.cpp`, `item_healthkit.cpp`, `item_longjump.cpp`, `item_antidote.cpp`, `item_generic.cpp`, `server/items.cpp` | §3 entities |
| `server/weapons.cpp` | `W_Precache`: remove the `item_suit` and `item_battery` precache lines |
| `client/ammo.cpp`, `health.cpp`, `battery.cpp`, `hud_flashlight.cpp`, `hud.h`, `hud.cpp`, `ammohistory.h` | gates removed, battery element removed |
| `client/crosshair_math.h`, `client/hud_crosshair.cpp` | `hasSuit` removed |
| `client/crosshair_selftest.cpp` | **changed test** (§7.1, approved) |
| `client/tf_weapons_selftest.cpp` | added cases (§7.2) |
| `TACTICAL_FORCE.md` | no HEV suit |

In `hl` (branch `features/p11b-remove-hev-suit`): the gitlink bump to `tf-base-11`. In the README Crosshair
section, "with no suit or weapon" becomes "with no weapon". Plus `evidence/`.

## 7. Tests to define

### 7.1 Existing test that changes (approved by the human, 2026-11-28, relayed by the coordinator)

- `client/crosshair_selftest.cpp:156`: `s.hasSuit = false → Hidden` must be **deleted**, because the field no
  longer exists. The `ok` baseline state in the same file must stop setting `hasSuit = true`. Why: the
  requirement removes the suit. The "no weapon → hidden" case stays and covers the remaining rule.

### 7.2 Added cases in `tf_weapons_selftest` (from P11a)

- `tf_map_filter::Find( "item_suit" )` and `( "item_battery" )` → kind `HEVItem`.
- `Find( "item_healthkit" )`, `( "item_longjump" )`, `( "func_recharge" )`, `( "func_healthcharger" )` → nullptr
  (kept).
- `Count()` is 32. The list-integrity check now also accepts the `item_` prefix.

The rest of the change is a removal. The criteria are checked by the smoke runs.

### 7.3 Smoke evidence (logs in `evidence/`)

| ID | Run | Pass condition (criterion) |
|---|---|---|
| E1 | build (+ `TF_DEV_TESTS`), `tf_crosshair_selftest`, `tf_weapons_selftest` | clean build; all PASS (§7.1, §7.2) |
| E2 | SP `+map c1a0` (has `item_suit`), `developer 2` | HUD visible from the first frame; health shows 100; no armour number; no suit on the floor; the filter line counts the map's `item_suit` / `item_battery` under "HEV items"; no HEV logon; no `Host_Error` (1, 2, 3, 7) |
| E3 | SP: take fall damage, low health, drown briefly | no HEV sentence in the console sound log (`s_show 1`) (7) |
| E4 | SP `c1a1` area with a `func_recharge` and a `func_healthcharger`, after taking damage | recharge: deny sound, armour stays 0; health charger heals to 100 and not beyond (5, 6) |
| E5 | `impulse 100` with no suit | flashlight on/off works and the HUD indicator shows (4) |
| E6 | a `player_weaponstrip` with `SF_REMOVE_SUIT` (from `scripts/maps` test map, or `ent_create`) | no error; HUD stays (9) |
| E7 | a map with `item_longjump` (c1a4 area) or `give item_longjump` | picked up and working with no suit and no voice (8) |
| E8 | listen server + second client on de_crossfire; kill and respawn | 100 HP on every spawn; no flatline; HUD fine on both clients; no `Host_Error` (1, 10) |

## 8. Risks

- **R1:** a save game from before P11b has the suit bit and HEV members in its DATADESC. Restoring it may
  warn about unknown fields. This is accepted: there is no public release.
- **R2:** maps whose scripts wait for the suit pickup (`item_suit` with `target`) never fire that target. The
  default is to accept this; it is the same family as OQ-P6.

## 9. Done when

- The fork PR is merged and tagged `tf-base-11`, and the `hl` PR bumps the gitlink.
- §7.1 and §7.2 are done. E1-E8 pass with logs. No `Host_Error` in SP or MP.
- No Valve/CS content is committed. The engine is untouched.
- The conventions followed are: PrimeXT style, the fork branch, tag and gitlink rules.
