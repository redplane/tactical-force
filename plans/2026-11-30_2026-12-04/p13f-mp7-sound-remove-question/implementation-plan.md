# P13f - implementation plan (developer, 2026-11-30)

Given directly by the human (relayed by the coordinator); the stop-for-approval gate is waived as for the P13 batch ("the human wants the result"). `description.txt` is new (change note: no product-owner or architect pass).

## Changes

Fork `redplane/PrimeXT`, branch `tf/p13f-mp7-sound-remove-question` from `tf-base-55`, PR into `master`, merge, tag `tf-base-56`:

| Path | Change |
|---|---|
| `server/weapons/cycler_weapon.cpp` | remove `LINK_ENTITY_TO_CLASS( weapon_question, CWeaponCycler )` |
| `game_shared/weapons/tf_back_weapon.cpp` | refitted placement rows (below) |
| `client/render/gl_studio_draw.cpp` | `tf_backweapon_debug 3` prints `TFBACK fit` (box centre and root origin relative to the player) |
| `client/events/mp7_fire_event.cpp`, `TACTICAL_FORCE.md` | comments and docs: the MP7 sound, weapon_question, the back-weapon fit |

`hl`, branch `features/p13f-mp7-sound-remove-question`: `scripts/import-dev-assets.bat` (the MP7 block takes `MP7-1.wav` from `%TF_MP7_SOUND_DIR%` in place of the CS `tmp-1.wav`; still 14 files, all or nothing), `README.md` (env row), gitlink -> `tf-base-56`, this folder.

## 1. MP7 sound

`...\cstrike\sound\weapons\TFM_WPN\MP7-1.wav` (SHA-256 `5d79edb1...aa88`): RIFF PCM, mono, 22050 Hz, 16-bit, 0.96 s, data chunk fits the file: usable as it is, no conversion. It is the only MP7 sound in the folder (no reload, draw or other MP7 sounds there), so the three reload sounds stay the model's own (`tmp_*.wav` as `mp5_*`). New optional variable `TF_MP7_SOUND_DIR` (the TFM_WPN folder).

## 2. weapon_question

It is the **weapon cycler** (`cycler_weapon`, a P11a-kept dev viewer entity in `server/weapons/cycler_weapon.cpp`): the code registered a second entity name `weapon_question` for it ("saverestore issues") and forces the runtime classname and the HUD name to `weapon_question` so the HUD can select it. The registered name is what the console `give` completion lists. References checked: the FGD has `cycler_weapon` only; the self-tests only use the string as a "not in the removal list" name (still true); `scripts/assets` keeps `sprites/weapon_question.txt` (the HUD sprite of the cycler: left alone, nothing deployed uses it). Fix: remove the alias registration; `give weapon_question` now says `Attempted to create unknown entity type`. The `cycler_weapon` entity and its runtime HUD name remain (a map using it still works; a SP save/load of a spawned cycler would not find the class by its runtime name: dev-only, no TF map uses it).

## 3. Back weapon snug against the back

Cause found by measuring: the `w_` models are **flat** (sequence-0 bounding boxes are 2 to 3 units thick in Z, 20 to 45 in X/Y: they lie on the ground). The first rows (P13e) pointed the long axis diagonally but left the model's Z axis sideways, so each weapon stood edge-on: partly inside the body and partly up to 20 units off it. The Bomb bone is also about 5 units inside the back surface (mid back, x -4.8 relative to the player origin).
Fix: compute rows, not guess them: native Z -> straight back; native long axis (X or Y by the box extents) -> up and left across the back; angles per long-axis class (shared), origin per weapon from the box centre so the box centre is 0.5 unit behind the back surface (x -11 in the player frame, from the idle sequence box) at 14 units above the player origin (8 for the AR-10 and the Dragunov). Judged by the distance from the back plane to the nearest and farthest corner of the model's box, plus screenshots on `tf_lighttest` (a lit map) from behind and from the side, standing, crouching, running and jumping, all eight primaries.
Before / after (nearest, farthest corner, units; negative = inside the body): before nearest -2.1..-14.3, farthest +5.0..+21.7; after nearest -0.4..+0.6, farthest +2.6..+4.1.

## Tests

No new test logic (the existing `TestBackWeapon` already guards the table: finite values, one row per weapon, a row for every non-pistol weapon). Dev self-tests re-run; smoke: SP `give weapon_question` and an MP7 shot (the new sound), the pose screenshots, release build and `smoke-map`. No existing test changed.

## Database / environment

No database. New optional variable `TF_MP7_SOUND_DIR` (import script only, README table).
