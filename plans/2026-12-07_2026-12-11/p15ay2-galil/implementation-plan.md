# P15ay.2: implementation plan (developer, 2026-12-11)

Task: `plans/2026-12-07_2026-12-11/p15ay2-galil/` (`description.txt` + `architecture-design.md`, status READY). Phase: planned and implemented in one run: the human said "I only care about the final result", which the coordinator
relayed as approval of the requirement, the design and this plan (defaults D9, D10, D12, D13 and Q1-Q4 stand). Templates: P15aw (the TMP: header, server entity, event, tables, the self-test shape), P14v (the AK-47: Full-Auto-only,
the Rifle profile with offsets, `CsKickBack` order), P15ay.1 (the Desert Eagle: the model recompile and the registry-wide list edits), `build_deagle\make_p_deagle.py` (the p_ model build).
Base: `main` e3b237c, `game/primext` at `tf-base-197`. Fork branch `tf/p15ay2-galil` from `tf-base-197`, tag `tf-base-198`; hl branch `features/p15ay2-galil`; worktree `D:\big-projects\hl-p15ay1` (reused, its own `dist`; never the
human's `dist\x64`), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test` (and `game` for the smoke).

## 0. CS numbers checked against ReGameDLL (Q4: the design asked for it)

`wpn_galil.cpp` fetched from `rehlds/ReGameDLL_CS` at `1f16a7f25c14225931f8df1abc51f68d18ded839` and `weapons.h` (the copy in `.tools\p10a`): cycle `0.0875`; `FireBullets3( ..., 8192, 2, ... )` (penetration not modelled); spread air `0.04 + 0.3 * acc`,
moving (speed2D > 140) `0.04 + 0.07 * acc`, otherwise `0.0375 * acc` (no ducking term); `acc = shots^3 / GALIL_ACCURACY_DIVISOR (200) + 0.35`, max 1.25, 0.2 at Deploy and Reload; `GALIL_DAMAGE 30`, `GALIL_RANGE_MODIFER 0.98`, `GALIL_RELOAD_TIME 2.45`;
KickBack order moving (speed2D > 0) `1.0, 0.45, 0.28, 0.045, 3.75, 3.0, 7`, air `1.2, 0.5, 0.23, 0.15, 5.5, 3.5, 6`, ducking `0.6, 0.3, 0.2, 0.0125, 3.25, 2.0, 7`, standing `0.65, 0.35, 0.25, 0.015, 3.5, 2.25, 7`; hold `"ak47"`;
`NORMAL_GUN_VOLUME`, `BRIGHT_GUN_FLASH`; dry click 0.2 s; iSlot 0. **Every number matches the design (D5); no deviation.** (CS iPosition 17 and `ITEM_FLAG_NOFIREUNDERWATER` are not copied: TF positions and flags are its own, D3.)
One finding outside the design: `tf_bot::kPoolMax` was 16, the bot primary pool the server builds from the registry; the Galil is the 17th primary, so the pool would have silently dropped the last registry primary. Raised to 32 (`tf_bot_loadout.h`).

## 1. Changes

Models (outside both repos, never committed; the human's folder `D:\big-projects\tactical-force\skins\build_galil`, D12 / D13):
- v_ (D12): backup `v_galil_before_sound_names.mdl` (the old model, SHA-256 `7e32a381...`), `v_sequences.json` (the `ak47_*` paths -> `weapons/galil_boltpull.wav`, `galil_clipout.wav`, `galil_clipin.wav`), `make_v_qc.py` -> `v_galil.qc`, `studiomdl` -> `v_galil.mdl`
  (SHA-256 `c9cfb507...`), `v_compile.log` (no error). Read back (`check_mdl.py`): 11 sequences with the frame counts / fps of design section 3 and the events of its table; no `ak47_` path left.
- p_ (D13): new `make_p_galil.py` (template `make_p_deagle.py`, helpers `build_m4a1\mdllib`), `ref\p_galil_cz.mdl` (copy of the Condition Zero `p_galil.mdl`), `frame.bmp`, outputs `p_galil.qc`, `p_galil_1.smd`, `p_galil_anims\{idle,idle_empty}.smd`, `p_galil.mdl`, `p_compile.log`.

Fork `game/primext` (branch `tf/p15ay2-galil`):
- New: `game_shared/weapons/galil.{h,cpp}` (`CGalilWeaponContext : CBasePlayerGun`, the TMP shape with `tf_trigger::kFullAutoOnly` and the AK-47 kick order; `GALIL_*` constants with their [RGD] sources),
  `server/weapons/weapon_galil.{h,cpp}` (`CGalil`, `LINK_ENTITY_TO_CLASS( weapon_galil )`, no `w_` model, precaches the three model sounds), `client/events/galil_fire_event.{h,cpp}` (`CGalilFireEvent`).
- Edited: `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h` (`BULLET_PLAYER_556_GALIL` appended), `game_shared/weapons/{tf_ballistics, tf_accuracy (`kGalil`, Rifle kind, no `SustainedFor` row), tf_carry,
  tf_weapon_registry (`WeaponClass::Rifle`), tf_occlusion (case 42), tf_armoury.{h,cpp} (item 22 appended at index 22)}`, `game_shared/tf_loadout_choice.cpp` (Primary row), `game_shared/bot/tf_bot_loadout.{h,cpp}` (Rifleman row, `kPoolMax` 32),
  `server/weapons.cpp`, `server/entities/armoury_entity.cpp` (comment), `TACTICAL_FORCE.md`. CMake: the GLOBs pick up the new `.cpp` files.
- Not changed: no new ammo type (`556nato`), no `SustainedFor` row, no rate-of-fire range, `tf_npc_weapon.cpp` (NPCs out of scope).

hl repo (branch `features/p15ay2-galil`):
- `content/tactical-force/data/weapons/weapon_galil.json` (new: `backWeapon` slot 0 and `ground` rows), `content/tactical-force/sprites/weapon_galil.txt` (new), `content/tactical-force/events/galil.sc` (new),
  `content/tactical-force/tactical-force-cs.fgd` (**armoury `22: "weapon_galil (CS Galil) [TF]"`, header comment (items 20, 21, 22, 24, 25 and 29 added; 22 Galil kept), `game_player_equip` key `weapon_galil` reads "Give Galil [TF]"; CRLF kept, checked with `file`**).
- `scripts/import-dev-assets.bat`: env `TF_GALIL_SOUND_DIR`, the all-or-nothing Galil block (7 files, SHA-256 pinned, hashes read on this machine), `call :skin galil`, header list / exit-code line, totals 323 -> 330.
- `README.md` (Galil paragraph, armoury paragraph, the env var row), the gitlink bump, this plan, `evidence/`, the task folder `p15ay2-galil`.
- Never committed: anything from `build_galil`, the Galil sound download or the Counter-Strike install.

Data rows: `backWeapon` slot 0 and `ground`, started with `tf_dev_backweapon_start galil` and `tf_dev_groundweapon_start galil save`, hand-tuned on screenshots and compared side by side with a reference (the CS p_galil in third person; the AK-47 on the back).

## 2. Tests (the in-game self-tests of the test build)

New: `TestGalil` (`tf_weapons_selftest.cpp`: constants, asset names and lengths, registry row, `Resolve`, back / ground ids, ammo `556nato` shared row, chamber math, bullet row, accuracy profile, armoury `Find( 22 )` / `ArmouryMode` / `Decide`, `GetItemInfo`, context, catalogue),
`TestGalilContext` (`tf_trigger_selftest.cpp`: `GalilSim`; default sustained values, Full-Auto only (Semi / Burst / 0 / 3 refused, T cycle stays), a held trigger fires every 0.0875 s, the 35 rounds and a stop, the dry click one per press, every chamber branch (10 -> 36, 35 -> 36, 36 refused, 0 -> 35, no reserve, 1 reserve),
the CS kick (0.65, then 2 x 0.25 + 0.65), `KickFor` priority, first deploy `draw_initial` then `draw`, shoot-animation end, net extra), `TestGalilNamedSet` (`tf_weapon_anim_selftest.cpp`: every fallback role, the installed model's nine lengths within 1 ms), `TestGalilProfile` (`tf_accuracy_selftest.cpp`),
the `TestMuzzleFlash` row `{ WEAPON_GALIL, 22, 2 }`. `TestMigratedModelsComplete`, `TestWeaponDataFiles`, `TestBackWeapon`, `TestBackPenetration`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry` pass with the Galil rows (routine).

Existing tests touched (design 8.2, approved with the request; no check was weakened):
- non-routine (item 22 is no longer unmapped): `tf_weapons_selftest.cpp` `Find( 22 ) == NULL` -> `Find( 16 ) == NULL` (item_kevlar), and `i != 22` joins the mapped list of the "others" loop.
- counts: `tf_armoury::Count()` 22 -> 23 (x5), `tf_weapon_registry::Count()` 29 -> 30 (x2), loadout catalogue 23 -> 24 and Primary 16 -> 17 (the catalogue, the filter), bot primary pool 16 -> 17 (**needs the `kPoolMax` fix above**), `TestGunBase` guns 21 -> 22.
- the registry-wide lists: 5 "one context per registry weapon" lists in `tf_weapons_selftest.cpp`, `TestHoldExtRegistry` and the player-anim reload rows, the NPC code -> hold list of `tf_npc_selftest.cpp` (`{ "galil", "ak47" }`, one the design did not list), `TestNonMigratedUnchanged`
  (the Galil joins the migrated list), `TestModeTable` (the Galil is its own Full-Auto-only row, like the MP5's burst row) and the armoury-mode list, the bot "Rifleman = ..." check, the `TestMuzzleFlash` table.
- not changed (verified): `tf_accuracy_selftest.cpp` ids-with-a-profile loop (ids 0..31 only; the Galil is 42).

## 3. Branch / PR plan

Fork PR `tf/p15ay2-galil` -> `redplane/PrimeXT` `master`, merge, tag `tf-base-198`; hl PR `features/p15ay2-galil` -> `main` bumps `game/primext` to `tf-base-198`. Database: none.
Environment variables: one new, `TF_GALIL_SOUND_DIR` (README table, import script header).

## 4. Results (2026-12-11)

- Models (never committed): `v_galil.mdl` SHA-256 `c9cfb507...` (events only changed, `v_compile.log` clean, read back with `check_mdl.py`: 11 sequences, the frame counts / fps and events of design section 3, no `ak47_` path left); `p_galil.mdl` SHA-256 `bf9823c1...` (`p_compile.log` clean; `idle` and
  `idle_empty`, bones `Bip01 ...`, `galil`, `flash`, `bolt`, `silencer_mount`, `target_view`; attachments 0-5 in v_ order). **p_ size check (D13): the v_ gun is 35.0 units long, the CS p_ gun 41.1 (ratio 1.17, below the 25 % limit), so scale 1.0 (the human's 2026-12-08 rule) stands.**
  **Handedness fix found while judging screenshots:** the Desert Eagle recipe (fit the x-negated v_ gun) is wrong for the Galil, whose length axis is x (the Deagle's lateral axis is x): the first build held the gun turned round (muzzle at the stock end). `make_p_galil.py` now fits the v_ gun as is with a proper rotation
  (det +1: forward -> CS +x, up -> CS +y, left -> CS -z; the charging handle stays on the gun's right); the muzzle lands 1.5 units from the CS muzzle attachment. Judged on screenshots next to the CS p_ galil in third person standing and crouched (`evidence/third-person-galil-vs-cs-reference-standing-and-crouched.jpg`, top row CS, bottom row ours).
- Self-tests (`evidence/log-selftests.txt`): every suite 0 failed (`tf_weapons_selftest` 1105, `tf_trigger_selftest` 834, `tf_weapon_anim_selftest` 166, `tf_accuracy_selftest` 374, `tf_loadout_selftest` 203, `tf_bot_selftest` 409, `tf_npc_selftest` 372 passed); `TestMigratedModelsComplete` and `TestGalilNamedSet`
  (the installed model's nine lengths) not skipped. The first run found the `kPoolMax` limit (the two bot checks) and the missing data file (`TestWeaponDataFiles`, `TestBackWeapon`, the `TestGround*` group); both fixed. Note for the next developer: this machine still lacks several third-party downloads (39 of 330 import files), the worktree dist keeps the p_ models copied read-only from the human's `dist` (the `P13p precache` self-test needs them).
- SP (`evidence/log-play-sp.txt`): `draw_initial` 1.143 s with the bolt sound, Full-Auto held (a round every 0.083-0.100 s at 60 fps, damage 28 at 1210 u = 30 x 0.98^(1210/500)), `switch_fire_mode` refused (`TFTRIGGER switch-refused ... single-mode`), reload with 13 left -> 36 (`reload` 1.833 s), the 36th round plays `shoot_empty`,
  `idle_empty`, one dry click per press (never per frame), reload from empty -> 35 (`reload_empty` 2.633 s), drop (G) with the HK USP carried (the USP is selected). No `S_LoadSound` warning for `weapons/galil_*`.
- MP with a second client (`evidence/log-play-mp.txt`): both players spawn with the Galil (`draw_initial` p=1 and p=2), fire, reload (queued R while the shoot animation runs, `TFRELOADQ`), fire-mode key refused; the second client (SAS model) is seen in third person with the Galil (screenshot). Bots (`evidence/log-bots.txt`, MP only): a rifleman rolled `weapon_galil` (`TFBOT loadout slot=4 ... weapon=weapon_galil`) and drew it.
- Armoury (`evidence/log-armoury-sp.txt`): item 22 with the Galil held is refused at the carry cap, with an AK-47 held `refuse-slot-full` (the display stays), with the slot free `take-weapon` (`armoury-default mode=full-auto`); `tf_dev_armoury 16` is removed; `TFARMOURY kept item=22 (Galil)`.
- Real build (`evidence/real-build-sp-smoke.txt`, `real-build-mp-smoke.txt`): `BUILD_KIND game`, SP and MP map load, spawn with the Galil from the scratch profile, fire, reload, no `tf_dev_*` command, no self-test output, no `Host_Error`.
- Data rows (`content/tactical-force/data/weapons/weapon_galil.json`): `ground` the automatic row of `tf_dev_groundweapon_start galil save` (`{ 8.7, 47.6, 48.5 } / { -5.0, 172.8, -169.5 }`, the gun lies on its side, centred, resting on the floor; `TestGroundPlacedMeshes` passes); `backWeapon` slot 0 `{ -1.6, -42.6, -53.5 } / { 8.4, 5.4, -72.9 }` = the output of `tf_dev_backweapon_fit galil`
  started from the M4A1 row (the tool's own `_start` row put the gun far off the body, because the p_ model carries the Bip01 chain), flat side 0 degrees off the back, 0.5 u gap, judged right side and behind-right (`evidence/back-weapon-right-side-and-behind-right.jpg`).
- Not done / notes: the first-person shell offsets stay the project rifle value (`-8 / 10 / 6`, as the M4A1, SG 552, FAMAS G2; the shell leaves near the receiver in the six-frame series), not tuned further; a MP screenshot of a dropped Galil (the ground rows are checked by the self-tests and the SP screenshots); `fy_dust_c11` is not installed here.
