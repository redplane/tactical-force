# P11a — Remove all Half-Life weapons: implementation plan

- **Phase:** PLAN ONLY. No code, branches or commits until the human approves.
- **Inputs:** `description.txt`, `architecture-design.md` (revision 2, status ready; the human approved the design and
  the self-test change in §7.1 on 2026-11-28), `../architecture.md`. I checked the fork at `tf-base-9`
  (`git describe` = `tf-base-9`).
- **Existing tests touched:** ONE, approved: `client/tf_accuracy_selftest.cpp` (design §7.1). No other test changes.
  **Database impact:** none. **New environment variables:** none (no new cvar either).
- **description.txt gate:** nothing to raise. It is an architect DRAFT awaiting the product-owner. I do not edit it and
  I did not touch `goal.md` or `features.md`.

## 0. Branch and PR plan

| Repo | Branch | Base | Content |
|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p11a-remove-hl-weapons` | tag `tf-base-9` | One PR into `master` (commits per milestone M1..M5), merge commit, then tag `tf-base-10`. |
| `redplane/tactical-force` (`hl`), PR 1 | `features/p11a-remove-hl-weapons` | `main` | gitlink bump to `tf-base-10`, `CLAUDE.md` ("Weapon assets" line), README "Accuracy" rewording, this plan, `evidence/` (text logs only). |
| `redplane/tactical-force` (`hl`), PR 2 (docs) | `features/p11-plans` | `main` | The uncommitted P11 planning files (see the decision below). |

**Decision on the uncommitted files.**
- `CLAUDE.md`: goes in the **P11a PR** (as you asked).
- The P11 plan files (`architecture.md` edit, and the folders `p11a-remove-hl-weapons/` (`description.txt`,
  `architecture-design.md`), `p11b-remove-hev-suit/`, `p11c-hk-usp/`, `p11d-weapon-drop-and-slots/`, plus `goal.md`
  and `features.md` once the product-owner has finished them): a **separate docs PR**. Reason: they describe four
  tasks, three of which are not delivered by this PR, and the product-owner is still editing two of them. A mixed
  PR would make the code review noisy and would block P11a on someone else's edit. The two PRs touch disjoint
  files, so they can merge in either order. My own `implementation-plan.md` for P11a goes in the P11a PR.
- I will not open the docs PR until you say the product-owner is done (I will not stage `goal.md` / `features.md`
  before that).

Commit messages end with the Co-Authored-By line. No Valve/CS content, no large screenshots (they stay in
`.tools\p11a\`). The engine submodule is not touched. No branch or tag deletions. I merge my own PRs once their
checks pass (standing authorisation).

**Step 0 (before coding; report any mismatch, do not work around it):**
1. Re-verify the file:line references of design §2 against `tf-base-9` (client.cpp, player.cpp, weapons.cpp,
   multiplay_gamerules.cpp, weapon_predicting_context.cpp, dll_int.cpp:194, mapents.cpp:223, cbase.cpp:1716-1731).
2. Build the classname list from the source, not from the design: grep every `LINK_ENTITY_TO_CLASS` in the files to
   be deleted (`weapon_*.cpp`, `ammo_*.cpp`, `crossbow_ammo.cpp`, `crossbow_bolt.cpp`, `monster_satchel.cpp`) and
   check that each classname and alias is a row of `TF_REMOVED_HL_CLASSNAMES`, except `crossbow_bolt` and
   `monster_satchel` (internal entities, design §2.3, not map-placed; if a map places one, report it). Also grep
   every `.bsp` entity lump in `valve\maps` (via `scripts\maps\bspcheck.py`) for `weapon_*` / `ammo_*` classnames
   and check they are all covered. Any gap is a design change, so I stop and report.
3. Confirm the `client/CMakeLists.txt` `file(GLOB)` picks up `events/*.cpp` (line 86) and that `game_shared/weapons`
   and `server/weapons|entities` are globbed (design §2.1), so deletions need no CMake edit. The only CMake edits are
   adding `tf_weapons_selftest.cpp` (client sources list, next to `tf_accuracy_selftest.cpp`, line 29) and
   checking whether the new `game_shared/weapons/tf_map_filter.cpp` is covered by the glob in both DLLs.
4. Confirm `mapents.cpp:223` ignores a `-1` from `DispatchSpawn`, and check the other `DispatchSpawn` callers
   (`cbase.cpp:1731`, `player.cpp:3647`) for use of the returned entity after the call.
5. Record the pre-change baseline: `tf_accuracy_selftest` PASS count (expected 78 per the P10b plan; I will use the
   actual number) and `tf_crosshair_selftest` / `tf_minimap_selftest` counts, so I can prove they are unchanged.

## 1. Changes by milestone (fork paths relative to `game/primext/`)

The build must stay green at the end of every milestone (`scripts\build-game.bat`, plus a `TF_DEV_TESTS` build).

### M1: filter and tombstone (additive; nothing removed yet)

| File | Change |
|---|---|
| `game_shared/weapons/tf_map_filter.h` | NEW. Namespace `tf_map_filter`: `RemovedKind { HLWeapon, HLAmmo, HEVItem }`, `RemovedClass`, `TF_REMOVED_HL_CLASSNAMES( X )` (30 rows: 17 weapons, 13 ammo), `Find`, `Count`, `NoteRemoved`, `ResetCounters`, `RemovedCount`. To add P11b's `item_suit` / `item_battery`: one new row each with `HEVItem`; nothing else changes. |
| `game_shared/weapons/tf_map_filter.cpp` | NEW. Table generated from the X-macro; `Find` is case-insensitive (`Q_stricmp`), returns nullptr for nullptr and `""`; counters are file-static ints indexed by kind; `NoteRemoved` ignores an out-of-range kind. Compiled into both DLLs. No engine calls, so the client self-test can use it. |
| `server/entities/tf_removed_item.cpp` | NEW (lands in M3, see below). `class CTFRemovedItem : public CBaseEntity` with `Spawn()` = `UTIL_Remove( this )`; `LINK_ENTITY_TO_CLASS( <name>, CTFRemovedItem )` per row, expanded from the same X-macro (so exports and filter cannot drift). |
| `server/dll_int.cpp` | At the very start of `DispatchSpawn` (line 194): if `Find( STRING( pev->classname ) )` matches, `NoteRemoved( kind )`, log at `at_aiconsole` (`TF map filter: removed <classname> at (x y z)`), `UTIL_Remove( pEntity )`, return -1. Must run before any precache or `Spawn()`. |
| `server/client.cpp` | `ServerActivate`: one `ALERT( at_console, "TF map filter: removed %d Half-Life entities (%d weapons, %d ammo, %d HEV items)\n" )`, then `ResetCounters()`. Also `ResetCounters()` at world spawn so a changelevel restarts at 0. |

In M1 the real weapon classes still exist, so their `LINK_ENTITY_TO_CLASS` would duplicate the tombstone exports
(a link error). So M1 contains only `tf_map_filter.*`, the `dll_int.cpp` filter and the `client.cpp` log, and
`tf_removed_item.cpp` lands in M3 together with the deletions. In M1 the filter already works (it runs before the
real class spawns and returns -1), which lets me test it early.

### M2: decouple the world entities that stay (no behaviour change except RPG guidance)

| File | Change |
|---|---|
| `server/entities/monster_tripmine.{h,cpp}` | Inline the constants it used from `weapons/tripmine.h` into `entities/monster_tripmine.h`; drop the include. |
| `server/entities/monster_snark.{h,cpp}` | Same, from `weapons/snark.h`. |
| `server/entities/rpg_rocket.{h,cpp}` | Remove the `CRpg` launcher handle, `GetLauncher`, and the laser-guidance code (`rpg_rocket.cpp:30,135,147,225`). `CreateRpgRocket( Vector origin, Vector angles, CBaseEntity *owner )`. The rocket flies straight. |
| `server/entities/func_tankrocket.cpp` | Update the `CreateRpgRocket` call (lines 21, 37) to the new signature. |

### M3: delete the weapons and clean every reference

Delete (for `w` in crowbar, glock, python, mp5, shotgun, crossbow, rpg, gauss, egon, hornetgun, handgrenade, satchel,
tripmine, snark):
- `game_shared/weapons/<w>.{h,cpp}`;
- `server/weapons/weapon_<w>.{h,cpp}` (keep `cycler_weapon.*`);
- `client/events/<w>_*_event.{h,cpp}` (crossbow_fire, crowbar_swing, egon_fire, egon_stop, gauss_fire, gauss_spin,
  glock_fire, hornetgun_fire, mp5_fire, python_fire, rpg_fire, shotgun_fire, snark_throw, tripmine_deploy; the
  shared `base_game_event`, `game_event_utils` and `game_event_manager` stay);
- `server/entities/ammo_*.{h,cpp}` (10 pairs), `crossbow_ammo.*`, `crossbow_bolt.*`, `monster_satchel.*`.

Add `server/entities/tf_removed_item.cpp` (as in M1's table).

Edit:

| File | Change |
|---|---|
| `client/events/game_event_manager.{h,cpp}` | Remove the `Register*Events` declarations and calls for the deleted events. |
| `client/weapon_predicting_context.cpp` | Drop the 14 includes (`:23-36`), the 14 `case`s (`:343-394`) and the egon/gauss `weapon_data_t` reads and writes (`:300-312`). Keep `default: return nullptr;`. |
| `server/client.cpp` | Drop the includes (`:39-43`), the weapon-specific `GetWeaponData` branches (`:1675-1695`), the RPG branch (`:1769`), and the `DeactivateSatchels` call (`:139`). |
| `server/combat.cpp` | Remove `DeactivateSatchels` (`:1666-1695`). |
| `server/gamerules/multiplay_gamerules.cpp` | Remove the `DeactivateSatchels` call (`:635`) and the HL default give in `PlayerSpawn` (`:521-550`: crowbar, Glock, 68 9mm). Add a comment that P11c inserts the TF loadout. |
| `server/player.cpp` | Drop the egon/gauss includes (`:41-42`) and timer branches (`:2632-2645`); impulse 101 (`:3866-3891`) gives only `item_suit` / `item_battery` (P11b removes those, P11c adds the USP). |
| `server/weapons.cpp` | `W_Precache`: remove the weapon and ammo precache lines (`:307-357`). Keep `weaponbox`. |
| `server/monsters/barney.cpp` (`:601-603`), `hgrunt.cpp` (`:119-133`, `:695-703`), `agrunt.cpp` (`:1096`) | Remove the `DropItem` calls for HL weapons and `ammo_ARgrenades`. Keep the gun-bodygroup change. |
| `game_shared/weapons/tf_accuracy.cpp` | Remove `kGlock`, `kPython`, `kMP5`, `kShotgun` and their registry rows. `kRegistry` is a `constexpr` array and cannot be zero-length in C++, so it gets one `{ 0, nullptr }` sentinel row (`GetProfile( 0 )` still returns nullptr, and the lookup loop skips it). Keep the archetype code and the header comment. Remove constants only the four profiles used (`kM3Cone`, `kShotgunSecondaryRatio`, ...) only if nothing else uses them. |
| `client/CMakeLists.txt` | No edit for deletions (GLOB); add `tf_weapons_selftest.cpp` in M4. |

After M3 the developer greps for every removed symbol (`WEAPON_CROWBAR`..`WEAPON_SNARK`, `C*WeaponContext`,
`DeactivateSatchels`, `CRpg`, `GetLauncher`, `ammo_*` constants, `weapons/<w>.h`) across `server`, `client`,
`game_shared`, `pm_shared`, `common`, `utils`, and reports any hit outside the files above (risk R1).

### M4: self-tests

| File | Change |
|---|---|
| `client/tf_accuracy_selftest.cpp` | **Approved change, design §7.1.** Remove the 14 weapon includes. Add file-local fixtures `kFixtureGlock18` (Pistol, semi and burst tiers), `kFixtureDeagle` (Pistol), `kFixtureMP5Navy` (Shots), `kFixtureM3` (Fixed), with the same numbers and [RGD] citations as the profiles that were removed from `tf_accuracy.cpp`. The fixtures replicate the extension factors (`kExtMove` 1.5, `kExtDuck` 0.5, `kExtAir`, the Glock burst moving = standing x 1.5) as local constants, because the originals live in `tf_accuracy.cpp`'s anonymous namespace. Every existing pure-function case (`TierBase`, `NextAccuracy*`, `ConsumeShot`, `ProfileTable`, `Sequences`, `FrameRate`, `Helpers`) runs against the fixtures with the same expected values. Replace `TestGetProfile`: ids 0..31 return nullptr; -1 and `MAX_WEAPONS` return nullptr. |
| `client/tf_weapons_selftest.cpp` | NEW, `TF_DEV_TESTS` only, command `tf_weapons_selftest`: `PASS`/`FAIL <case>` per case and a summary. Registered the same way as `TF_Accuracy_RegisterSelfTest` (a `TF_Weapons_RegisterSelfTest()` call at the existing registration site). |
| `client/CMakeLists.txt` | Add `"tf_weapons_selftest.cpp"` after `tf_accuracy_selftest.cpp`. |

### M5: docs

| File | Change |
|---|---|
| `TACTICAL_FORCE.md` (fork) | HL weapons gone; the map-filter list and how to add a row. |
| `README.md` (`hl`) | "Accuracy" section: drop the per-weapon CS mapping (no profile exists until P11c); keep the archetype instructions, the tester cvars and the shot-group method; fix the sentence in the Crosshair section ("Weapons without an accuracy profile react to movement only") only if it is now misleading. |
| `CLAUDE.md` (`hl`) | The already-uncommitted "Weapon assets" line, unchanged. |
| `plans/.../p11a-remove-hl-weapons/evidence/` | Text logs E1-E8, plus the classname-count output for each map. |

## 2. Test cases

There is no automated test framework. Tests are the in-game `TF_DEV_TESTS` console self-tests plus logged smoke runs.
The branch coverage target is every branch of the new code (below), checked by case design, since the self-tests
cannot report coverage (same as P10a / P10b).

### 2.1 `tf_weapons_selftest` (new, `client/tf_weapons_selftest.cpp`), 3 groups, one case per line

| Function / branch | Cases |
|---|---|
| `Find` match | each of the 30 names returns non-null with the expected kind (17 `HLWeapon`, 13 `HLAmmo`) |
| `Find` case-insensitivity | `WEAPON_9mmHandgun`, `WEAPON_9MMHANDGUN`, `Ammo_357` found |
| `Find` miss | kept names return nullptr: `monster_tripmine`, `monster_snark`, `func_tankrocket`, `rpg_rocket`, `weaponbox`, `cycler_weapon`, `weapon_question`, `monster_human_grunt`, `item_healthkit`; also future TF names `weapon_hkusp`, `ammo_45acp`; near-miss `weapon_9mm` (prefix) and `weapon_9mmhandgunx` (suffix) return nullptr |
| `Find` null / empty | `nullptr` and `""` return nullptr |
| `Count` | equals 30 (P11b updates to 32) |
| counters | `ResetCounters` then all three `RemovedCount` are 0; `NoteRemoved( HLWeapon )` x2 and `HLAmmo` x1 give 2 / 1 / 0; `NoteRemoved( HEVItem )` gives HEVItem 1; reset again gives 0; an out-of-range kind does not crash and changes nothing |
| list integrity | no duplicate names (case-insensitive); every name starts with `weapon_` or `ammo_` (P11b adds `item_`); every entry's kind matches its prefix |

### 2.2 `tf_accuracy_selftest` (changed, approved)

- Same case names and expected values as before for `TierBase`, `NextAccuracy` (Pistol, Shots, Fixed), `ConsumeShot`,
  `ProfileTable`, `Sequences`, `FrameRate`, `AdvanceAge`, `Quantize`, `ResetState`, now bound to the local fixtures
  (the PASS count of those groups equals the baseline from Step 0.5 minus the old `GetProfile` cases).
- New `GetProfile` cases: ids 0..31 return nullptr (32 checks folded into one case, as before); -1 and
  `MAX_WEAPONS` return nullptr; the `DevSetProfileOverride` path still returns the override and falls back to nullptr
  when cleared.
- Expected result: all PASS; the total changes by exactly the `GetProfile` case delta, which I will report.
- I do not change any expected number to make a case pass. If a fixture does not reproduce a number, I stop.

### 2.3 Untouched tests, re-run for proof

`tf_crosshair_selftest`, `tf_minimap_selftest`: same PASS counts as the Step 0.5 baseline.

### 2.4 Smoke evidence (design §7.3; logs in `evidence/`, screenshots in `.tools\p11a\`, not committed)

| ID | Run | Pass condition |
|---|---|---|
| E1 | `scripts\build-game.bat` and a `TF_DEV_TESTS` configure | clean x64 build, no new warnings |
| E2 | `tf_accuracy_selftest`, `tf_weapons_selftest`, plus the two untouched self-tests | all PASS |
| E3 | SP `+map c1a0`, `c1a1`, `c1a2`, `c2a1`, `developer 1` | no `Host_Error`; no engine `No spawn function` line for any listed classname; one `TF map filter: removed N ...` line per map, N equals the listed classnames counted in that map's entity lump (via `scripts\maps\bspcheck.py` or a `.tools` script); no weapon or ammo on the floor |
| E3b | same, `developer 2` | one per-entity `removed <classname>` line per entity, matching N |
| E4 | kill a Barney and a human grunt (`impulse 76`) | nothing dropped, no "NULL Ent" line |
| E5 | a map with `monster_tripmine` and one with `func_tankrocket` (found with `bspcheck.py`) | tripmine beam explodes on touch; tank rockets fly straight and explode; neither is counted by the filter |
| E6 | `sv_cheats 1`, `developer 2`: `give weapon_9mmhandgun`, `impulse 101`, `give ammo_357` | nothing given, no error; each `give` logs one filter removal; `impulse 101` gives only the suit items |
| E7 | listen server `+maxplayers 4 +map de_crossfire` and a second client (2 instances at most, each in its own install folder, as in P10a) | both spawn with no weapon; HUD and crosshair hide correctly; no `Host_Error` |
| E8 | `changelevel c1a0a` from c1a0 | the count restarts (no carry-over) |
| E9 (added) | `game_player_equip` path: a `.tools` test map or an existing map that has one, run with `developer 2` | the HL items it lists are filtered, other entries still given, no error |

## 3. Risks and open points

- **R1** (design): a deleted header is still used somewhere; mitigation is the grep in M3 and E1.
- **R3** (design): a missing classname; mitigation is Step 0.2 and the E3 log grep. I strengthen it by reading the
  real `LINK_ENTITY_TO_CLASS` list rather than copying the design's list.
- **Empty registry:** a zero-length `constexpr` array is ill-formed; the sentinel row above handles it. P11c adds
  rows and may drop the sentinel.
- **Fixture duplication:** the CS numbers now live in two places until P11c (test fixtures and, later, real
  profiles). Intentional per the human's decision (test-only data); the fixtures are labelled as such.
- **`game_player_equip` with a removed item:** `GiveNamedItem` receives a removed entity (-1). Step 0.4 checks it; if
  the caller dereferences the result without a check, I add a guard in that caller and report it as a small
  addition to the design.
- **Nothing else needs approval**; if Step 0 contradicts the design I stop and report instead of working around it.

## 4. Report fields (filled in at the end of phase 2)

Phase, task, files, DB diagram (no), env vars (none), self-test results with PASS counts, build status (no lint step
in this project), fork PR and `hl` PR links (stacked: no; both target their default branch), tag `tf-base-10`.

## 5. Result (phase 2, 2026-11-28)

- Fork PR redplane/PrimeXT#10 merged, tag `tf-base-10`. hl PR bumps the gitlink.
- Deviations from the plan: all milestones landed in one fork commit; the tripmine and snark constants are inlined
  in their `.cpp` files, not their headers; `client/entity.cpp` (egon beam update) and `server/combat.cpp` (satchel
  include) also needed edits; `GiveNamedItem` returns early when `DispatchSpawn` refuses the entity.
- Builds: release (`scripts\build-game.bat x64`) and `TF_DEV_TESTS` clean. Self-tests: `tf_accuracy_selftest` 78/0,
  `tf_weapons_selftest` 17/0. Smoke E1, E2, E3 (test map), E6, E7, E8 pass; E4 and E5 only partly verifiable (see
  `evidence/NOT-VERIFIED.txt`).
- Finding: `func_break.cpp` has a `pSpawnObjects` table that names HL weapons and ammo (indexes 3..21). It is left
  unchanged so map `spawnobject` indexes keep their meaning; the filter silently refuses the removed ones.
