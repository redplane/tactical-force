# P15ao: M4A1 (weapon_m4a1, CS armoury item 6) on the human's models and the named 11-animation set: implementation plan

Status: **IMPLEMENTED** (plan approved by the human 2026-12-08). Fork PR redplane/PrimeXT#172, tag `tf-base-171`.
Spec: `architecture-design.md` in this folder (questions resolved by the human 2026-12-08: asset code `m4a1`, sounds from the pack
`Downloads\_3895-\sound`, everything else the design defaults; section 8.2 changes approved; no `description.txt` / `features.md` entry, waived).
Template: `game_shared/weapons/sg552.{h,cpp}` minus the burst, `ak47.{h,cpp}`, `mac10.h`.

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15ao-m4a1` from tag `tf-base-170`; PR into `master`; merge; tag `tf-base-171`.
- `hl`: branch `features/p15ao-m4a1` from `main`; PR into `main` (gitlink bump to `tf-base-171`). Not stacked (no unmerged dependency).
- Work in a git worktree of `hl` with its own `dist`; never the human's `dist\x64`; agent runs use the no-mouse-capture / no-focus switch; the
  human's game is never touched.
- No database, no API, **no new environment variable for the game**. One new optional import-script variable, `TF_M4A1_SOUND_DIR`
  (documented in the script header and the README import table; not secret).

## Changes

### Fork (`game/primext`, branch `tf/p15ao-m4a1`)

New:
- `game_shared/weapons/m4a1.h` and `m4a1.cpp`: constants of design section 6 (`WEAPON_M4A1 36`, `M4A1_CODE "m4a1"`, `M4A1_P_MODEL`, hold `ak47`,
  clip 30, give 30, carry 90, ammo `556nato`, weight 25 / 3.4 kg, cycle 0.0875, reload 3.05, dry delay 0.2, damage 32, range modifier 0.97,
  distance 8192, `M4A1_CHAMBER true`, shells, tracer, modes Semi + Full-Auto born Full-Auto with `static_assert( IsValidDef )`, fallback shoot
  times, `M4A1_NAMED_ANIMS true`, `M4A1_LAST_SHOT_ANIM -1`, shell offsets); `m4a1::KickFor` (CS order: moving, air, ducking, standing) and the
  four `CsKickParams`; `CM4A1WeaponContext` (no burst: `PrimaryAttack` dry click or one round with `SendNamedShootAnim( m_iClip == 0 )`,
  `ConsumeShotSpread`, `NoteShotResult`, `PlaybackFireEvent`, cycle, `tf_recoil::CsKickBack`; `Deploy` / `Reload` / `WeaponIdle` on the named set;
  `FallbackAnimLength`; `EmptySound`; `WeightKg`; kick direction in `iuser3`). No sequence-index enum. Defaults for sustained fire and no
  rate-of-fire range (constructor carries the SG 552's comment).
- `server/weapons/weapon_m4a1.h` / `.cpp`: `CM4A1`, `LINK_ENTITY_TO_CLASS( weapon_m4a1, CM4A1 )`; Spawn uses `M4A1_P_MODEL` + `FallInit`; Precache:
  v_, p_, `TF_AMMO_SHELL( M4A1_AMMO )`, fire sound, dry click, the six baked sounds (`weapons/m4a1/m4a1_Deploy`, `_Boltpull`, `_Clipout`, `_Magtap`,
  `_Clipin`, `_Boltforward`).
- `client/events/m4a1_fire_event.h` / `.cpp`: `CM4A1FireEvent` (fire sound pitch 94 + rand(0..15), tracer from attachment 0, shell).

Changed:
- `game_shared/item_info.h`: append `BULLET_PLAYER_556_M4A1`.
- `game_shared/weapons/tf_weapon_registry.cpp`: include + row (Rifle, `M4A1_P_MODEL`, 3.4 kg, last shot -1, hold `ak47`, named anims).
- `game_shared/weapons/tf_armoury.cpp`: include + appended row `{ 6, "weapon_m4a1", "M4A1" }` (existing `At( 0..16 )` indices unchanged).
- `game_shared/weapons/tf_accuracy.cpp`: include, `kM4A1` Rifle profile (CS unsilenced formula) + registry row; no `kSustainedRegistry` row. The
  "hypothetical M4A1" doc comment in `tf_accuracy.h` and `README.md` reworded (smaller edit of the two options).
- `game_shared/weapons/tf_ballistics.cpp` (row `32 / 0.97 / 8192`), `tf_carry.cpp` (`{ WEAPON_M4A1, 90 }`), `tf_occlusion.cpp` (`case 36:` in the
  assault-rifle flash row), `game_shared/bot/tf_bot_loadout.cpp` (Rifleman row).
- `client/weapon_predicting_context.cpp` (`case WEAPON_M4A1:`), `client/events/game_event_manager.{h,cpp}` (hook `"m4a1"`), `server/weapons.cpp`
  (`UTIL_PrecacheOtherWeapon( "weapon_m4a1" )`), `server/entities/armoury_entity.cpp` (header comment, item 6).
- `TACTICAL_FORCE.md`: "M4A1 (P15ao, tf-base-171)" section; the 5.56 NATO ammo row lists the M4A1.
- No CMake change (globs), no `delta.lst` change (id 36 fits the 6-bit range), no `ammohistory.h` change (HUD position 14).

### hl (`features/p15ao-m4a1`)

- `content/tactical-force/tactical-force-cs.fgd` (**CRLF kept; verify with `file`; edit without git-bash `sed -i`**): item 6 label becomes
  `6: "weapon_m4a1 (CS M4A1) [TF]"`; header comment line lists `6 M4A1` in item order. **FGD change listed in the PR.**
- **New** `content/tactical-force/sprites/weapon_m4a1.txt` (SG 552 layout, `weapons/m4a1/select_m4a1`, `select-active_m4a1`, `ammo/556nato/hud_556nato`).
- **New** `content/tactical-force/events/m4a1.sc`.
- **New data file `content/tactical-force/data/weapons/weapon_m4a1.json`**: `backWeapon` slot 0 row and `ground` row (see "Back and ground rows").
  **Listed in the PR.**
- `scripts/import-dev-assets.bat` (code `m4a1`, 10-file all-or-nothing block after the SG 552 block; header comment and file counts updated; new
  `TF_M4A1_SOUND_DIR` default `%USERPROFILE%\Downloads\_3895-\sound\weapons`; `call :skin m4a1`; sources are copied and hashed only, nothing run):

  | Source | Destination | SHA-256 |
  |---|---|---|
  | `%TF_M4A1_SOUND_DIR%\m4a1_unsil-1.wav` | `sound\weapons\m4a1\m4a1.wav` | `4572a6c631f3ce0308c9ad8e21fbe48ba5b75f2a3fbb42c2d10209cf246f3a4b` |
  | `...\m4a1\m4a1_deploy.wav` | `sound\weapons\m4a1\m4a1_Deploy.wav` | `675f0d511733196c8571a58f2a9f940d6a64b0af5d24ab7297c80f5ccbddb707` |
  | `...\m4a1\m4a1_boltpull.wav` | `sound\weapons\m4a1\m4a1_Boltpull.wav` | `1af502f80faca31013453627db642ae12276f6a00bfceba05780e46ccc1d6b30` |
  | `...\m4a1\m4a1_clipout.wav` | `sound\weapons\m4a1\m4a1_Clipout.wav` | `663cb048007a888e448e9c5bd21fbce231030517b3957686cd60ea9b78f1a3fe` |
  | `...\m4a1\m4a1_clipin.wav` | `sound\weapons\m4a1\m4a1_Clipin.wav` | `070856d4260075f97b210087f5dc194031242a15e8f45c5c5530590f52bcee7f` |
  | `...\m4a1\m4a1_magin.wav` | `sound\weapons\m4a1\m4a1_Magtap.wav` (substitute) | `36ed160819b3c98c6387f240ed9b2cb24e480a9b7905c8173d9a79965920301c` |
  | `...\m4a1\m4a1_boltrelease.wav` | `sound\weapons\m4a1\m4a1_Boltforward.wav` (substitute) | `32032f7b96eb35e3a4e202f7a8b592915f55d48faec8d0e4d4e01750bbc5f986` |
  | `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\m4a1\dryfire_m4a1.wav` | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` |
  | `%CS%\sprites\640hud2.spr` | `sprites\weapons\m4a1\select_m4a1.spr` | `465187f66fa38d4fcc93a2026968af85baff09887255843126e428c02aca61d4` |
  | `%CS%\sprites\640hud5.spr` | `sprites\weapons\m4a1\select-active_m4a1.spr` | `80d03d13bedf261bbe20753e26540746dc4c59addd2cce1273bf14b0d15a321c` |

  (First seven hashes computed 2026-12-08 from the pack. The pack also has `m4a1-1.wav` and `m4a1_unsil-2.wav`; not used. The silencer, gungrab,
  gunmove and magdrop files are not used.)
- `scripts/run.bat`: one warning line when `models\weapons\m4a1\v_m4a1.mdl` is missing. `README.md`: an M4A1 entry and the `TF_M4A1_SOUND_DIR` row.
- Gitlink `game/primext` -> `tf-base-171`; `evidence/` of this folder.
- Nothing from `skins\build_m4a1`, the sound pack or the CS install is committed.

## Back and ground rows (weapon_m4a1.json)

Started with `tf_dev_backweapon_start m4a1` / `tf_dev_groundweapon_start m4a1 save`, hand-tuned with the `tf_dev_backweapon_*` /
`tf_dev_groundweapon_*` commands. Screenshots (back: right side and behind-right, standing; ground: standing view and close side view), each placed
**side by side with the SG 552 / AK-47 reference** and checked by eye before it is reported; the magazine must not sit against the spine (turn 180
degrees about the barrel if it does, as P15an). Approval is the human's, by screenshot.

## Test cases (self-tests, test build only; design section 8.1)

- `client/tf_weapons_selftest.cpp` `TestM4A1`: constants; asset macros (v_, p_, fire, dryfire, select sprites with code `m4a1`); registry row (all fields);
  id 36 within the back / ground max id and pose round trip; `556nato` row, `DefaultCarryFor( 36 ) == 90`, `tf_ammo::Count()` unchanged; chamber
  `ReloadTarget` 31 / 30; ballistics 32 / 31 / 31 / 30 / 28 / 26 / 24; armoury `Find( 6 )`, `ModelFor`, `At( 17 ).item == 6`; accuracy profile exists;
  muzzle-flash type equals the SG 552's; no NPC spec; ItemInfo (slot 0, position 14, clip 30, id 36, select on empty); `iItemSlot() == 1`,
  `UsesNamedAnims()`, `PlayerWeaponModel()`, `EmptySound()`, default ammo 30, `WeightKg()`; speed penalty 12.74 (134.8 u/s in hand); no rate-of-fire
  range (`RangeFor( 36 )` is `kNone`, context min / max 0).
- `client/tf_accuracy_selftest.cpp` `TestM4A1Profile`, `TestM4A1Sustained`: Rifle kind; acc 0.2 / 0.3045 / 0.3364 / 0.4227 / 0.5909 / 0.8682 / 1.0
  by counted shot; spread standing and ducking 0.02 x acc, moving 0.035 + 0.07 x acc, air 0.035 + 0.4 x acc; Full-Auto equals Semi; `SustainedFor( 36 )`
  is the default; 30 shots from 100 end at 70 and stay; recovery 1.5 s standing, 1.2 s crouched, none while moving.
- `client/tf_trigger_selftest.cpp` `TestM4A1Context`: Semi + Full-Auto, born Full-Auto, toggle (no Burst); Full-Auto held trigger every 0.0875 s;
  Semi one round per press; one dry click per press at clip 0, 0.2 s; `shoot_empty` on the last round and `shoot` otherwise (by name); `KickFor`
  order (moving beats air beats ducking, else standing); kick direction round trip; reload 31 with rounds, 30 from empty; drop with the pistol
  carried selects the pistol, in **both SP and MP rules** (P14z non-trivial case); re-pick keeps clip.
- `client/tf_weapon_anim_selftest.cpp` `TestM4A1NamedSet`: `UsesNamedAnims()`; fallback lengths per role; with the installed model (SKIP if absent)
  draw 0.567, draw_initial 1.3, shoot 0.6, reload 2.5, reload_empty 3.033, holster 0.433 within 1 ms.
- `client/hud_panels_selftest.cpp` `TestWeaponSlotTableM4A1`: pistol + M4A1 (slot 0, position 14) + the METER (13): `GetFirstPos( 0 )`, no shared cell.
- Registry-driven loops that must pass unchanged with the new row, data file and model: `TestMigratedModelsComplete`, `TestBackWeapon`,
  `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponNames`, `TestLastShotInstalledModels`.

## Existing tests touched (approved by the human 2026-12-08; design section 8.2)

1. `tf_trigger_selftest.cpp` `TestModeTable` (:218-224): M4A1 into the `mp7Rows` branch; `Count()` 22 -> 23; `mp7Rows` 5 -> 6.
2. `tf_trigger_selftest.cpp` ArmouryMode (:703-707): M4A1 into the Full-Auto list.
3. `tf_trigger_selftest.cpp` `TestLastShotRegistry` (:2226-2240): row `{ WEAPON_M4A1, -1, "M4A1" }`; `Count()` 22 -> 23.
4. `tf_weapons_selftest.cpp:888`: armoury `Count()` 17 -> 18.
5. `tf_weapons_selftest.cpp:2385-2389`: `i != 6` in the "every other item" loop; `Count()` 17 -> 18.
6. `tf_weapon_anim_selftest.cpp:463-465` (`TestNonMigratedUnchanged`): M4A1 joins the named-set id list.
7. `tf_npc_selftest.cpp:952`: literal row for the M4A1 code with hold `ak47`.
8. `tf_player_anim_selftest.cpp:966-975`: `CM4A1WeaponContext m4( L() )` and `{ &m4, M4A1_HOLD_EXT }`.
9. `tf_player_anim_selftest.cpp:316-317`: reload-rate row `{ "M4A1", "ak47", M4A1_RELOAD_TIME }`.
10. `tf_bot_selftest.cpp:977`, `:990`: pool count 12 -> 13; Rifleman check adds `weapon_m4a1`.
11. `tf_player_anim_selftest.cpp:579` `kPrimaryCodes`: add `"m4a1"` **and `"sg-552"`** (Q-M9 approved). If the SG 552 then fails the penetration test,
    I stop and report (no SG 552 re-tune in this task).
12. `tf_view_tilt_selftest.cpp:118-122`: row for the M4A1 v_ model (recommended).
13. Count checks at `tf_weapons_selftest.cpp:146` / `:716` / `:740`: changed only if a count actually moves (not expected); recorded if so.

Any other existing check the new rows break: I stop and ask before touching it. No test is edited to make code pass.

## Verification

- Clean x64 builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` (real). No lint step.
- All self-test suites pass (log in `evidence/log-selftests.txt`); counts reported per suite.
- In-game checks of design section 8.3 in **SP** (`+map fy_dust_c11`) and **MP** (`+maxplayers 4`, second client), logged to
  `evidence/log-play-{sp,mp}.txt`; include the 12 item-6 armouries of `fy_dust_c11` now spawning the M4A1, the drop-with-pistol case, and the six
  baked sounds playing (no missing-sound line for Magtap / Boltforward now).
- Real-build smoke run SP and MP (`evidence/real-build-{sp,mp}-smoke.txt`), no `Host_Error`.
- Screenshots: first person (shell leaves the port, reload tilt), back and ground rows (side by side with the reference).

## Database impact

None (no database, no diagram).

## Risks / notes

- `fy_dust_c11` now spawns 12 M4A1s on its item-6 armouries (previously removed): intended, visible in the evidence.
- Magtap and Boltforward are substitutes (`magin`, `boltrelease`); swappable by two import rows.
- The sound pack folder is untrusted data: only hashed and copied, nothing executed from it.
- The design doc was updated for the human's answers (`m4a1` everywhere, Q-M8 and Q-M9 resolution, section 9 rewritten for the pack, Status
  confirmed). `description.txt` untouched (none exists).

## Result (implemented 2026-12-08)

- Fork `redplane/PrimeXT` PR #172 merged, tag `tf-base-171` (merge commit 62fd0df4). hl branch `features/p15ao-m4a1`.
- Test build, SP `de_dust2_cz`, every `*_selftest` suite 0 failed (`evidence/log-selftests.txt`): tf_accuracy 349, tf_bomb 288, tf_bot 391, tf_corpse 35, tf_crosshair 211, tf_eye 71, tf_grenade 181, tf_hud 196, tf_meter 61, tf_minimap 122, tf_mode 165, tf_nav 145, tf_npc 372, tf_occlusion 54, tf_player_anim 184, tf_scope 139, tf_studio_blend 19, tf_trigger 699, tf_view_tilt 25, tf_weapon_anim 145, tf_weapons 983. The installed-model checks ran (no SKIP for the M4A1).
- In-game, SP and MP (`evidence/log-play-sp.txt`, `log-play-mp.txt`, listen server with a second client): `draw_initial` 1.3 s on the first draw, `draw` 0.567 s later, shots every 0.0875 s, last round then `idle_empty`, one dry click, `reload` 2.5 s (clip 26 -> 31), `reload_empty` 3.033 s (0 -> 30), `holster` 0.433 s, Semi / Full-Auto toggle, drop with the pistol carried selects the pistol, speed 134.76 u/s, `ammo_556nato` 55 -> 85, all six baked sounds play (Magtap / Boltforward from the substitutes), `fy_dust_c11` spawns 12 item-6 armouries as M4A1s, no `Host_Error`.
- Real build smoke, SP and MP (`evidence/real-build-{sp,mp}-smoke.txt`): 35 rounds, both reloads, drop, no `Host_Error`.
- Screenshots (`evidence/`): `back-m4a1-vs-ak47-right-behind-standing-crouch.jpg` (AK-47 left, M4A1 right), `ground-m4a1-vs-ak47-standing-and-side.jpg`, `firstperson-idle-fire-reload.jpg`.
- Rows: back row from `tf_dev_backweapon_fit m4a1 0.5 save` after placing the gun by eye lower along the spine (standing idle gap 0.84 u, flat side 0.7 degrees, crouch -0.74 u, crouch-walk -0.43 u; `TestBackPenetration` passes for `player` and `sas`); ground row from `tf_dev_groundweapon_start m4a1`.

## Deviations from the plan, for the human

1. **Existing tests changed beyond design 8.2** (same cause: one more registry row and item 6 now mapped): three `tf_armoury::Find( 6 ) == NULL` checks in `tf_weapons_selftest.cpp` (AUG, AK-47 and MAC-10 armoury tests) now test item 8; four "one context per registry weapon" lists in `tf_weapons_selftest.cpp` gained the M4A1 context. No expectation was loosened.
2. **Q-M9 `sg-552` not added to `kPrimaryCodes`**: it was added as approved and `P13j sg-552` fails (the P15q back placement penetrates the torso in some pose). Per the design (no SG 552 re-tune in this task) only `m4a1` was added. The SG 552 back row needs its own fix.
3. The vcpkg registry fetch hung (network), so the worktree build used an untracked `scripts/build-game-offline.bat` (`-DVCPKG_MANIFEST_INSTALL=OFF` and the main install's `vcpkg_installed`); not committed.
4. Many third-party dev sources (AWP, FAMAS, C4 and others) are not on this machine, so the worktree dist copied the missing model / sound / sprite files from the main dist read-only (no-clobber); nothing was written to the main dist.
