# P11b — Remove the HEV suit; 100 HP: implementation plan

- **Phase:** PLAN ONLY. No code, branches or commits until the human approves.
- **Inputs:** `description.txt` (reviewed by the product-owner, F11.2), `architecture-design.md` (ready; the human
  approved the design and the self-test deletion, 2026-11-28), `../architecture.md`, and the fork at `tf-base-10`
  (checked: `git describe` = `tf-base-10`, P11a merged).
- **Existing tests touched:** see section 3. Two kinds, both flagged: (a) the approved `crosshair_selftest.cpp`
  change; (b) three P11a `tf_weapons_selftest` cases that the design itself says P11b updates (count 30 to 32,
  prefix rule, kind rule). I need your confirmation of (b). **Database impact:** none. **New environment
  variables:** none.
- **description.txt gate:** nothing to raise; the file is final. I do not edit it.

## 0. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p11b-remove-hev-suit` | tag `tf-base-10` | PR into `master` (merge commit), then tag `tf-base-11`. |
| `redplane/tactical-force` (`hl`) | `features/p11b-remove-hev-suit` | `main` | gitlink bump to `tf-base-11`, README Crosshair wording ("no suit or weapon" becomes "no weapon"; the Weapons section gets the HEV note), this plan with a results section, text-only `evidence/`. |

No stacking (P11a is merged). Commits end with the Co-Authored-By line. No Valve/CS content, no screenshots in git.
Engine untouched. I merge my own PRs once the checks pass.

**Step 0 (before coding; report any mismatch):**
1. Re-grep at `tf-base-10`: `WEAPON_SUIT` (28 hits in 17 files, listed in section 1), `SetSuitUpdate`/`EMIT_*_SUIT`
   (32 hits), `hasSuit` (4 hits), `gmsgBattery`, `removeSuit`. Line numbers in the design were taken at `tf-base-9`
   and have shifted; I work from the grep, not the numbers.
2. Extra finding to check: `client/crosshair_math.cpp:126` also reads `s.hasSuit` (the design lists only the
   header and `hud_crosshair.cpp`). It is edited too.
3. `ok` in `crosshair_selftest.cpp:147` is a positional initializer (`{ true, true, ... }`): deleting the field
   shifts every later member, so the initializer must lose exactly the `hasSuit` slot or all Visibility cases break.
4. Which `Battery` hooks exist: server `user_messages.{h,cpp}`, `player.cpp:4313`, client `battery.cpp`,
   `hud.h`/`hud.cpp`. Does any client code read the battery value (for example the HUD health or a scoreboard)?
5. Baseline counts to compare: `tf_crosshair_selftest`, `tf_accuracy_selftest` (78), `tf_weapons_selftest` (17).
6. Which maps are available: only `de_crossfire` exists here (no Half-Life maps), so I will again use a test map
   (a de_crossfire copy with extra entities, built with the node script in `.tools\p11a`) for the entity checks.

## 1. Changes (fork paths relative to `game/primext/`)

### Server

| File | Change |
|---|---|
| `game_shared/cdll_dll.h`, `game_shared/item_info.h` | Remove `WEAPON_SUIT`; comment that bit 31 is reserved and unused; `WEAPON_ALLWEAPONS` becomes the real weapon bits. |
| `server/player.h`, `server/player.cpp` | `RemoveAllItems( BOOL removeCycler = TRUE )` (no `removeSuit`; callers at `player.cpp` x3 and `multiplay_gamerules.cpp` updated; `player_weaponstrip` passes only the cycler flag, `SF_REMOVE_SUIT` ignored). Delete `SetSuitUpdate`, the playlist members and their `DATADESC` entries, the `SUIT_*` constants and every call (28 sites). Death flatline removed. `CheckSuitUpdate` becomes `CheckGeiger` (only `UpdateGeigerCounter()`; a design decision, the human can overrule). Flashlight no longer needs the suit (`FAllowFlashlight()` still applies). Impulse 101 drops `item_suit` and `item_battery`. Stop sending the `Battery` message in `UpdateClientData`. `CBasePlayer::Spawn` already sets health 100, armour 0 (criterion 1: test only). |
| `server/sound.cpp` (+ header) | Remove `EMIT_SOUND_SUIT`, `EMIT_GROUPNAME_SUIT`, `EMIT_GROUPID_SUIT`. |
| `server/user_messages.{h,cpp}` | Remove `gmsgBattery` and its registration (both ends go together). |
| `server/gamerules/gamerules.cpp`, `multiplay_gamerules.cpp` | Spawn-spot "start with suit" branch removed; MP `PlayerSpawn` drops `AddWeapon( WEAPON_SUIT )`; `RemoveAllItems` call updated. |
| `game_shared/weapons/tf_map_filter.h` | Two rows: `X( item_suit, HEVItem )`, `X( item_battery, HEVItem )`. Count 30 to 32. |
| `server/entities/item_suit.{h,cpp}`, `item_battery.{h,cpp}` | Delete (the P11a tombstone exports both names; the log counts them under "HEV items"). |
| `server/entities/func_recharge.cpp` | `Use` plays `items/suitchargeno1.wav` and gives nothing; juice logic and `armorvalue` writes removed. |
| `server/entities/func_healthcharger.cpp` | Suit check removed (heals anyone up to 100). |
| `server/entities/item_healthkit.cpp`, `item_longjump.cpp`, `item_antidote.cpp`, `item_security.cpp` (if it has a suit/HEV line), `item_generic.cpp` (+ `.h` flag stays defined but ignored) | Suit checks and HEV sentences removed. |
| `server/items.cpp` | `ITEM_SUIT` case removed. |
| `server/weapons.cpp` | `W_Precache`: drop the `item_suit` and `item_battery` lines. |

### Client

| File | Change |
|---|---|
| `client/ammo.cpp`, `health.cpp`, `hud_flashlight.cpp`, `ammohistory.h` | Remove every `HasWeapon( WEAPON_SUIT )` gate (weapon selection, ammo HUD, health HUD, flashlight indicator, null-bits mask). |
| `client/battery.cpp`, `client/hud.h`, `client/hud.cpp` | Remove `CHudBattery` (member, Init/VidInit, message hook). |
| `client/crosshair_math.h`, `crosshair_math.cpp` | Remove `VisState::hasSuit` and its term in `ComputeVisibility`. "No weapon hides" stays. |
| `client/hud_crosshair.cpp` | Remove the `vs.hasSuit = ...` line. |

### Tests and docs

| File | Change |
|---|---|
| `client/crosshair_selftest.cpp` | Approved: delete the case "Visibility no suit -> Hidden" (line 156); remove the `hasSuit` slot from the `ok` initializer (line 147). Nothing else changes. |
| `client/tf_weapons_selftest.cpp` | Section 2.1. |
| `TACTICAL_FORCE.md` | New section: no HEV suit, `Battery` message gone, geiger kept, `func_recharge` inert. |

## 2. Test cases

### 2.1 `tf_weapons_selftest` (client, `TF_DEV_TESTS`)

New cases:
- `Find( "item_suit" )` and `Find( "item_battery" )` return non-null with kind `HEVItem`; mixed case `ITEM_Suit` found.
- Kept names return nullptr: `item_healthkit`, `item_longjump`, `item_antidote`, `item_security`, `item_generic`,
  `func_recharge`, `func_healthcharger`.
- Counters: `NoteRemoved( HEVItem )` is counted (already covered in P11a; I keep it and add: after two HEVItem
  notes `RemovedCount( HEVItem )` is 2 and `RemovedTotal()` includes it).
- The 32 names are all present: weapons 17, ammo 13, HEV 2 (counted through the X-macro).

Updated P11a cases (these are my own P11a tests; the design names these changes; **please confirm**):
- `Count == 30` becomes `Count == 32`.
- "every name starts with weapon_ or ammo_" becomes "weapon_, ammo_ or item_".
- "kind matches the prefix" gains `item_` means `HEVItem`.
- "17 weapons and 13 ammo rows" stays (the HEV rows are not counted there).

Expected result: all PASS; total goes from 17 to about 22 (I will report the real number).

### 2.2 `tf_crosshair_selftest`
Approved deletion of one case; the other cases keep their expected values. PASS count drops by exactly 1 (I will
report before and after). "no weapon -> Hidden" remains and covers the remaining rule.

### 2.3 Untouched, re-run
`tf_accuracy_selftest` 78/0; `tf_minimap_selftest` baseline.

### 2.4 Smoke (design 7.3; evidence in `evidence/`; screenshots in `.tools\p11b\`, not committed)

Test map = de_crossfire copy with `item_suit`, `item_battery`, `item_longjump`, `item_antidote`, `item_healthkit`,
`func_recharge`/`func_healthcharger` equivalents where a brush is not needed (these two need brush models: if the map
has none to reuse, I report them as not verifiable here, as in P11a), plus a `player_weaponstrip` with the remove-suit
flag and a `info_player_start` with the suit flag.

| ID | Run | Pass condition |
|---|---|---|
| E1 | release build and `TF_DEV_TESTS` build, three self-tests | clean; all PASS |
| E2 | SP test map, `developer 2` | HUD from the first frame, health 100, no armour HUD, no HEV logon, the filter line counts the `item_suit` / `item_battery` under "HEV items", no `Host_Error` |
| E3 | SP fall damage, low health, drowning, `s_show 1` | no HEV sentence in the sound log; death with no flatline |
| E4 | `func_recharge` / `func_healthcharger` after damage | recharge denies and armour stays 0; health charger heals to 100 and no more (if a brush is available) |
| E5 | `impulse 100` | flashlight works, HUD indicator shows |
| E6 | `player_weaponstrip` with the remove-suit flag; spawn flag on the spawn point | no error; HUD stays |
| E7 | `give item_longjump`, `give item_antidote` | picked up, no voice, no suit needed |
| E8 | listen server + second client; kill and respawn | 100 HP on every spawn, no flatline, no `Host_Error` |
| E9 (added) | `give item_suit`, `give item_battery`, `impulse 101` with `developer 2` | filter line per `give`; nothing granted; no error |

## 3. Risks and open points
- R1 (design): old saves have suit members. Accepted (no public release).
- R2 (design): maps that wait on `item_suit` pickup never fire its target. Accepted, same family as OQ-P6.
- Positional `VisState` initializer (Step 0.3) is the one place a silent test break is likely; I check the PASS count.
- Dropping `gmsgBattery` changes the user-message table order: client and server are built together, so it is
  consistent; I check that no later message index is hard-coded.
- Geiger counter stays without a suit (design decision; the human may overrule before coding).
- Only `de_crossfire` is installed, so real HL maps (c1a0 etc.) cannot be run; I will state what stays unverified.

## 4. Approval needed
1. Confirm the three P11a `tf_weapons_selftest` updates in section 2.1 (the design foresees them).
2. Confirm: geiger kept without a suit.

## 5. Result (phase 2, 2026-11-28)

- Fork PR redplane/PrimeXT#11 merged, tag `tf-base-11`. hl PR bumps the gitlink.
- Self-tests (dev build): `tf_crosshair_selftest` 72/0 (73 before: exactly 1 case fewer), `tf_accuracy_selftest` 78/0,
  `tf_weapons_selftest` 21/0 (17 before), `tf_minimap_selftest` 48/0. Release and dev builds clean.
- Smoke: map filter `removed 35 (18 weapons, 13 ammo, 4 HEV items)`; HUD shows 100 health with no suit from the first
  frame; flashlight works; `give item_suit` / `item_battery` filtered; no HEV sentence in the log; listen server with a
  second client, kill and respawn at 100 HP, no `Host_Error`. Gaps: `evidence/NOT-VERIFIED.txt`.
- Deviations: the design says the suit is bit 31; `WEAPON_SUIT` was bit 63 (`MAX_WEAPONS - 1`), so bit 63 is the
  reserved one. `WEAPON_ALLWEAPONS` (unused) was deleted instead of redefined. `TakeDamage` lost its whole HEV
  diagnosis loop (it only played sentences) and `m_bitsDamageType` / `m_bitsHUDDamage` are set directly.
  `items.cpp` lost both the `ITEM_BATTERY` and `ITEM_SUIT` cases. `func_break.cpp`'s `pSpawnObjects` still names
  `item_battery` (index 1): the filter refuses it silently, so map indexes keep their meaning.
