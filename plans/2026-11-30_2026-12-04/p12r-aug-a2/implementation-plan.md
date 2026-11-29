# P12r — AUG A2: implementation plan (developer, 2026-11-29)

Authorised by the human (relayed by the launcher): the design, OQ-R1..R7 at the architect's defaults and the five existing
self-test changes of design section 8.1 are approved; the work goes straight to implementation (no second approval stop).

## Changes

Fork `redplane/PrimeXT`, branch `tf/p12r-aug-a2` from `tf-base-41` (`5d997ca`), PR into `master`, tag `tf-base-42`:

| Path | Change |
|---|---|
| `game_shared/weapons/aug_a2.{h,cpp}` | new: `CAugA2WeaponContext : CScopedWeaponContext`, constants (id 19, `[RGD]` cited), `auga2::kKick*`, `KickFor`, `CycleTime` |
| `game_shared/item_info.h`, `tf_ballistics.cpp` | `BULLET_PLAYER_556NATO_AUG` (= 15), row 32 / 0.96 / 8192 |
| `game_shared/weapons/tf_accuracy.cpp` | profile `kAugA2` (Rifle, equal Semi / Full-Auto cone) + registry row |
| `tf_carry.cpp`, `tf_weapon_registry.cpp`, `tf_scope.cpp`, `tf_armoury.{h,cpp}` | one row each (carry 90; MarksmanRifle; FOV 55 row; armoury item 7 appended) |
| `server/weapons/weapon_auga2.{h,cpp}`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `server/client.cpp` | entity, precache, comment, include |
| `client/events/auga2_fire_event.{h,cpp}`, `game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp` | event, factory case |
| `client/*selftest*.cpp` | new cases (below) and the five approved changes |
| `TACTICAL_FORCE.md` | AUG A2 section |

`hl`, branch `features/p12r-aug-a2`: `content/tactical-force/events/auga2.sc`, `sprites/weapon_auga2.txt`;
`scripts/import-dev-assets.bat` (AUG block, 14 files, 82 -> 96; `TF_AUG_ADDON_DIR`, `TF_AUG_SOUND_DIR`); `README.md`;
gitlink -> `tf-base-42`; this folder's `evidence/`.

Deviation from the design text: the shoot animation is seeded by the clip count (the FAMAS rule, against `TFANIMSYNC`) instead of the command
seed; `TF_AUG_SOUND_DIR` defaults to `TF_FIREMODE_SOUND_DIR` (the same CS RED folder).

## Test cases

`tf_weapons_selftest` `TestAugA2` + net-extra round trip; `tf_accuracy_selftest` `TestAugA2Profile`; `tf_trigger_selftest` `TestAugContext`
(modes, Full-Auto 0.0825 / zoomed 0.135, Semi, zoom drops, kick, chamber, dry click) and `TestAugModelLength`; `scope_selftest`
`TestAugA2Scope`; `crosshair_selftest` `TestAugCrosshair`.

## Existing tests touched

Approved (design 8.1): trigger `TestModeTable` (count 6, AUG row separate), accuracy `TestGetProfile` (id 19), weapons world-model guard
(AUG branch), FAMAS armoury count (`Count() == 6`, item 20 keeps index 4), `TestArmoury` (item 7 mapped).

**Found during implementation, not in 8.1:** `tf_trigger_selftest.cpp` `TestArmouryMode` asserts that only the FAMAS row gives Full-Auto
(`want = ( weaponId == WEAPON_FAMASG2 ) ? kFullAuto : kSemi`). The AUG row (Semi + Full-Auto, default Full-Auto) gives Full-Auto by the
P12p rule, so this existing assertion fails. It needs `|| e.weaponId == WEAPON_AUGA2` and a message that names the AUG. APPLIED: approved by the coordinator under the human's standing instruction (the expectation is the human's own
P12p requirement: a display pick-up prefers Full-Auto when supported).

## Database / environment

No database. New variables (import script only, no secret): `TF_AUG_ADDON_DIR`, `TF_AUG_SOUND_DIR` (README table).

## Follow-up (human, 2026-11-30): stock CS fire sound

The human reversed OQ-R1: the main fire sound `sound/weapons/aug-a2/aug-a2.wav` now comes from the stock Counter-Strike install, `%CS_ROOT%\cstrike\sound\weapons\aug-1.wav` (SHA-256 `282f7370b8752b7b92f6f8b6ff5f5d140cde2548cf6a2b5fe37f4f8b97963476`, PCM mono 22050 Hz 8-bit, data chunk inside the file), instead of the CS RED `weapons\default\aug-1.wav`. Only the import-script row and its `:check` change (the other AUG sounds stay on `TF_AUG_SOUND_DIR`); no game code references the source path, so the fork is untouched.
