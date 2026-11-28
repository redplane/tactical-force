# P11i - Implementation plan: Colt Python and the .357 Magnum ammo

Authority: `description.txt` (final; criterion 4 updated 2026-11-28 for the human's Half-Life weapon_357 recoil/spread requirement) and
`architecture-design.md`. The human told the team to implement straight after the plan, without a separate approval stop.

## 1. Changes
Fork `redplane/PrimeXT`, branch `tf/p11i-colt-python` from `tf-base-17`, PR into `master`, tag `tf-base-18`:
- new `game_shared/weapons/colt_python.{h,cpp}`, `server/weapons/weapon_coltpython.{h,cpp}`, `server/entities/ammo_357mag.{h,cpp}`, `client/events/coltpython_fire_event.{h,cpp}`;
- rows: `tf_ammo.cpp` (id 17 `357mag`), `tf_ballistics.cpp` (`BULLET_PLAYER_357MAG` 54 / 0.81 / 4096), `tf_accuracy.cpp` (`kColtPython`, a Fixed profile with the 0.00873 cone), `item_info.h` (bullet enum);
- hooks: `game_event_manager.{h,cpp}`, `weapon_predicting_context.cpp`, `server/weapons.cpp` (precache);
- `client/entity.cpp`: a `TFMODELSOUND` developer-2 log in event 5004 (smoke evidence for bull_draw / bull_reload);
- self-tests: `tf_weapons_selftest.cpp` (`TestColtPython`, ammo guard 17 -> 18), `tf_accuracy_selftest.cpp` (`TestColtPython`, registry guard also excludes id 26); `TACTICAL_FORCE.md`.
HL requirement (recoil -10, cone 0.00873, 0.75 s) replaces the Desert Eagle values for those three only; source `a56747f^` `python.cpp` / `item_info.h:28`.
`hl` branch `features/p11i-colt-python`: `scripts/import-dev-assets.bat` (28 files, `TF_COLT_ADDON_DIR`), `scripts/run.bat`, `content/tactical-force/{sprites/weapon_coltpython.txt,events/coltpython.sc}`, README (section + env var), gitlink bump to `tf-base-18`, the docs of P11i/P11j/P11k and `architecture.md` / `features.md`, `evidence/`.

## 2. Test cases
Self-tests (`TF_DEV_TESTS`): ammo ByName/ById/integrity; GetBulletDef and DamageAtDistance; asset path macros and MAX_QPATH; FireSoundForRoll (0, 1, -1, 2, 99); constants (no chamber, no shells, 6 rounds, anim ids); reload math 0/3/6; map filter; Colt profile Fixed with 0.00873 in all tiers, after a burst, moving, secondary tier; cycle/punch constants. Existing tests changed (approved, OQ-I6): the two "no other id" guards.
Smoke (`developer 2`): E1 self-tests; E2 import twice + changed copy; E3-E6 SP (give, draw sound, 6 shots, no shells, both fire sounds, reload to 6, spread 0.0087 standing and moving, punch -10); E9 listen server + second client, `cl_lw` 1 and 0; E10 slot rule refusal.

## 3. Database / env
No database. New env var `TF_COLT_ADDON_DIR` (README table).
