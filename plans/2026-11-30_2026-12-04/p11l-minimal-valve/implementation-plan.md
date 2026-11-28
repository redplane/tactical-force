# P11l - Implementation plan: minimal valve folder

Authority: `description.txt` (final, read-only) and `architecture-design.md`; OQ-L1..L9 at their defaults. The human told the team to implement straight after the plan. **Gate:** this task builds, tests and runs `--list` only; nobody runs `--apply` on `D:\Games` until the human confirms the exact list.

## 1. Changes
Fork `tf/p11l-minimal-valve` from `tf-base-19`, PR into `master`, tag `tf-base-20`:
- `tf_map_filter.{h,cpp}`: new kinds, `TF_FILTERED_HL_CLASSNAMES` (68 rows, never exported), `FilteredCount/FilteredAt`, `FindAny`, `IsRestorable`, `GroupName`, `ParseAllowList`, `Blocks`;
- `tf_loadout.{h,cpp}`: `BoxFate`, `DecideBoxFate`, `BoxFateName`;
- `server/entities/tf_removed_item.{h,cpp}` (`TF_FilterBlocks`), `server/game.{h,cpp}` (`tf_hl_allow`), `dll_int.cpp` (`DispatchSpawn`), `util.cpp` (`UTIL_PrecacheOther`), `monstermaker.{h,cpp}`, `client.cpp` (summary line with seven kinds);
- `weapons.{h,cpp}` (`CWeaponBox` has no model of its own; `SetModelOfContents` returns BOOL), `player.cpp` (`TF_DropWeaponInBox`, the legacy death box);
- `client/tf_weapons_selftest.cpp` (new functions only), `TACTICAL_FORCE.md`.
`hl` branch `features/p11l-minimal-valve`: gitlink to `tf-base-20`; `scripts/assets/hl_unused_assets.py` (scanner v2), `scripts/assets/hl-asset-scope.txt` (v2: groups), `scripts/clean-hl-dev-install.bat` (`--restore-group`, `--unkeep-group`), `scripts/assets/tests/test_hl_unused_assets_v2.py` (new classes; the P11k tests are untouched and pass), README, this folder (docs, evidence).

## 2. Deviations from the design (for the reviewer)
1. `tf_map_filter::Find` still searches the tombstone list only. The design said `Find` searches both lists, but the existing `TestFind` requires `Find("monster_tripmine")`, `monster_human_grunt`, `item_healthkit` and others to return nullptr, and the design also forbids changing existing tests. A new `FindAny` searches both lists and `Blocks` uses it.
2. The new Python tests are in a second module (`test_hl_unused_assets_v2.py`) instead of being appended to the P11k file; same classes, same fixtures, no existing test touched.
3. A `Determinism` test and a sorted iteration were added: the first draft's token changed between runs (a set iterated in hash order fed the "keep" reasons).
4. `ent_create` does not exist in this build: the filter smoke used `give <classname>` (legacy path -> `DispatchSpawn`) and `impulse 76`. The generated filter test map (E9) was not built; E8-style checks run on `de_crossfire` instead.
5. R3: the exported free functions of the dead files were checked by search (`StreakSplash`, `CSpiral::Create`, `CHornet`): no live caller outside `server/monsters` and the dead entity files. The scanner's `check_dead_code` found every dead-code `LINK_ENTITY_TO_CLASS` name in the filter header.

## 3. Test cases
C++ `tf_weapons_selftest`: filter-only list (68 rows, per kind 56/8/3/1, `FindAny`, kept names), allow list parsing, `Blocks`, counters for seven kinds, `DecideBoxFate`, registry world models. Python: scope v2 parsing and errors, pattern group, dead code and literals, sentence table and referenced sentences, mod text refs, engine sprites, companion of a protected model, group attribution, kept groups, dead-code consistency (exit 6), manifest groups, restore-group (refusals, two manifests), unkeep, CLI, determinism.
Smoke without the move: SP on de_crossfire (filtered classes removed, map weaponbox removed, `tf_hl_allow npcs` lets NPCs spawn, G drop and give). After the move (E4-E11) waits for the human's confirmation.

## 4. Database / env
None. New server cvar `tf_hl_allow`.
