# P15ay.1: implementation plan (developer, 2026-12-10)

Task: `plans/2026-12-07_2026-12-11/p15ay1-deagle/` (`description.txt` + `architecture-design.md`, status READY). Phase: planned and implemented in one run: the human said "I only care about the final result",
which the coordinator relayed as approval of the requirement, the design and this plan (defaults D6, D10, D12, D13 and Q1-Q4 stand). Closest template: P15aw (the TMP), with the Glock 17 for the pistol shape and the Colt Python for the view kick.
Base: `main` 02db425, `game/primext` at `tf-base-196`. Fork branch `tf/p15ay1-deagle` from `tf-base-196`, tag `tf-base-197`; hl branch `features/p15ay1-deagle`;
worktree `D:\big-projects\hl-p15ay1` with its own `dist` (never the human's `dist\x64`), `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `TF_EXPECT_KIND=test` (and `game` for the smoke).

## 0. CS numbers checked against ReGameDLL (the design asks for it)

`wpn_deagle.cpp` (the copy in `.tools\p10a`) and `weapons.h`, and `weapontype.h` fetched from `rehlds/ReGameDLL_CS` at `1f16a7f25c14225931f8df1abc51f68d18ded839`: `DEAGLE_MAX_CLIP 7`, `DEAGLE_DEFAULT_GIVE 7`, `DEAGLE_WEIGHT 7`,
`MAX_AMMO_50AE 35`, `AMMO_50AE_BUY 7`, `DEAGLE_DAMAGE 54`, `DEAGLE_RANGE_MODIFER 0.81`, `DEAGLE_RELOAD_TIME 2.2`, distance 4096, cycle `0.3 - 0.075`, dry click 0.2 s, spread air 1.5 / moving 0.25 / ducking 0.115 / standing 0.13 times
`1 - accuracy`, accuracy clamp [0.55, 0.9] with `( 0.4 - dt ) * 0.35`, `punchangle.x -= 2`, `onehanded`, one round per pull (`++m_iShotsFired > 1`). **Every number matches the design; no deviation.** The CS files are not committed.

## 1. Changes

Model (outside both repos, never committed; the human's folder, written only for this, D11): `D:\big-projects\tactical-force\skins\build_deagle`: backup `v_deagle_before_sound_names.mdl` (SHA-256 `9e238fc6...` = the old model), `v_sequences.json` (event paths of D10, the `Clipinsert`
events removed), `make_v_qc.py` -> `v_deagle.qc`, `studiomdl` -> `v_deagle.mdl` (SHA-256 `3b716178...`), `v_compile.log` (no error). Read back from the compiled file: the event strings are exactly `weapons/deagle_draw.wav` (3), `deagle_slideforward.wav` (2), `deagle_clipout.wav` (2),
`deagle_clipthrow.wav` (2), `deagle_clipin.wav` (2); no capitalised path, no `Clipinsert`; 11 sequences with the lengths of design section 3 (`TestDeagleNamedSet` reads them back from the installed model).

Fork `game/primext` (branch `tf/p15ay1-deagle`):
- New: `game_shared/weapons/deagle.{h,cpp}` (`CDeagleWeaponContext : CBasePlayerGun`, the Glock 17 shape plus `AddPlayerPunchangle( DEAGLE_PUNCH_X )`; `DEAGLE_*` constants with their [RGD] sources), `server/weapons/weapon_deagle.{h,cpp}` (`CDeagle`,
  `LINK_ENTITY_TO_CLASS( weapon_deagle )`, no `w_` model, precaches the five model sounds), `server/entities/ammo_50ae.{h,cpp}` (`CAmmo50AE`, the `ammo_9mm` pattern), `client/events/deagle_fire_event.{h,cpp}` (`CDeagleFireEvent`).
- Edited: `client/events/game_event_manager.{h,cpp}`, `client/weapon_predicting_context.cpp`, `game_shared/item_info.h` (`BULLET_PLAYER_50AE_DEAGLE` appended), `game_shared/weapons/{tf_ammo (id 28 `50ae`), tf_ballistics, tf_accuracy (`kDeagle`, Pistol kind, no `SustainedFor` row),
  tf_carry, tf_weapon_registry, tf_occlusion (case 41), tf_armoury.{h,cpp}}`, `game_shared/tf_loadout_choice.cpp` (Secondary row), `server/weapons.cpp`, `server/entities/armoury_entity.cpp` (comment), `server/client.cpp` (a dev-command comment), `TACTICAL_FORCE.md`.
  `tf_armoury`: the row at index 3 is `{ 29, "weapon_deagle", "Desert Eagle" }`; `{ kTfItemBase + 1, "weapon_coltpython", "Colt Python" }` is appended (index 21).
- CMake: the GLOBs pick up the new `.cpp` files (verified: built, including `server/entities/`).
- Bots: no change (D13). No `SustainedFor` row (defaults). No back row (a pistol).

hl repo (branch `features/p15ay1-deagle`):
- `content/tactical-force/data/weapons/weapon_deagle.json` (new: `ground` row only), `content/tactical-force/sprites/weapon_deagle.txt` (new), `content/tactical-force/events/deagle.sc` (new),
  `content/tactical-force/tactical-force-cs.fgd` (**armoury `29: "weapon_deagle (CS Desert Eagle) [TF]"`, new `101: "weapon_coltpython [TF]"`, header comment (29 Desert Eagle, the TF items 100 HK MP7 and 101 Colt Python), `game_player_equip` key `weapon_deagle` reads "Give Desert Eagle [TF]"; CRLF kept, edited in binary mode and checked with `file`**).
- `scripts/import-dev-assets.bat`: env `TF_DEAGLE_SOUND_DIR`, the all-or-nothing Desert Eagle block (13 files, SHA-256 pinned, hashes read on this machine), `call :skin deagle`, header list and totals 310 -> 323.
- `README.md` (Desert Eagle paragraph, armoury paragraph, the env var row), the gitlink bump, this plan, `evidence/`, and the task folders `p15ay1-deagle` / `p15ay2-galil` with `features.md` and `goal.md` (they were untracked in the main checkout).
- Never committed: anything from `build_deagle`, the Desert Eagle sound download or the Counter-Strike install.

Data rows: `ground`: the automatic row of `tf_dev_groundweapon_start deagle save`, `{ -7.4, -41.1, 51.1 } / { -3.3, -4.2, -173.4 }` (the gun lies on its side, centred, resting on the floor), judged on screenshots (standing view, close side view, other side, top view).

## 2. Tests (the in-game self-tests of the test build)

New: `TestDeagle` (`tf_weapons_selftest.cpp`: constants, asset names and lengths, registry row, `Resolve`, back / ground ids, ammo `50ae` row, chamber math, bullet row, accuracy profile, armoury `Find( 29 )` / `Find( 101 )`-link / `ArmouryMode` / `Decide`, `GetItemInfo`, context, loadout catalogue),
`TestDeagleContext` (`tf_trigger_selftest.cpp`: `DeagleSim`; default sustained values, Semi (a held trigger fires one round, clicks never closer than 0.225 s), the fire-mode key refused, the dry click, the -2 kick per round, every chamber branch (3 -> 8, 7 -> 8, 8 refused, 0 -> 7, no reserve, 1 reserve), first deploy `draw_initial` then `draw`, shoot-animation end,
R during the shoot animation queued), `TestDeagleNamedSet` (`tf_weapon_anim_selftest.cpp`: every fallback role, the installed model's nine lengths within 1 ms), `TestDeagleProfile` (`tf_accuracy_selftest.cpp`: equal to `kFixtureDeagle`, the resting and worst spreads, default sustained), the `TestMuzzleFlash` row `{ WEAPON_DEAGLE, 21, 1 }`.
`TestMigratedModelsComplete`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestLoadoutCatalogueCoversRegistry` pass with the Desert Eagle rows (routine; `TestBackWeapon` / `TestBackPenetration` need no row).

Existing tests touched (design 8.2, approved with the request; no check was weakened):
- non-routine (they encode "item 29 is the Colt Python" / "101 is unmapped" / "28 is unmapped"): `TestArmoury` (`Find( 29 )` is `weapon_deagle` with `DEAGLE_P_MODEL`, registry link 41; a new check for `Find( 101 )` = `weapon_coltpython`, `At( 21 )`, link 26, `Find( 102 ) == NULL`);
  the MP7 check `Find( 101 ) == NULL` -> `Find( 102 ) == NULL`; `tf_ammo::ById( 28 ) == NULL` removed from the unmapped list (it keeps 15, 32, -1).
- counts: `tf_armoury::Count()` 21 -> 22 (x4, two of them the design did not list), `tf_ammo::Count()` 15 -> 16 test build / 12 -> 13 real build (x6: one listed, five of the same kind), `tf_weapon_registry::Count()` 28 -> 29 (x2), loadout catalogue 22 -> 23, Secondary 3 -> 4 (two checks: the catalogue and the filter),
  `TestGunBase` guns 20 -> 21.
- the "one context per registry weapon" lists (5 in `tf_weapons_selftest.cpp`, `TestHoldExtRegistry`, the player-anim reload rows, the NPC code -> hold list of `tf_npc_selftest.cpp` (**one the design did not list**: `{ "deagle", "onehanded" }`)), `TestNonMigratedUnchanged` (the Desert Eagle joins the migrated list).
- not changed (verified): `tf_accuracy_selftest.cpp` ids-with-a-profile loop (it covers ids 0..31 only; the Desert Eagle is 41, as the TMP), `tf_bot_selftest.cpp`.

## 3. Branch / PR plan

Fork PR `tf/p15ay1-deagle` -> `redplane/PrimeXT` `master`, merge, tag `tf-base-197`; hl PR `features/p15ay1-deagle` -> `main` bumps `game/primext` to `tf-base-197`. Database: none.
Environment variables: one new, `TF_DEAGLE_SOUND_DIR` (README table, import script header). P15ay.2 (the Galil) is stacked on `tf-base-197` afterwards.

## 4. Results (2026-12-10)

- Test build clean; every self-test suite 0 failed (`evidence/log-selftests.txt`: `tf_weapons_selftest` 1088, `tf_trigger_selftest` 806, `tf_weapon_anim_selftest` 163, `tf_accuracy_selftest` 370, `tf_loadout_selftest` 203, `tf_npc_selftest` 372 passed); `TestMigratedModelsComplete` and
  `TestDeagleNamedSet` (the installed model's nine lengths) not skipped. Note for the next developer: this machine lacks several third-party downloads (the AWP, FAMAS, C4 ... models), so the worktree dist was completed with those p_ models copied read-only from the human's `dist` (the self-test
  `P13p precache` needs every registry p_ model); the Desert Eagle files come only from `scripts\import-dev-assets.bat` (`skin deagle: v_deagle.mdl copied`, `p_deagle.mdl copied`, the 13-file block).
- SP (`evidence/log-play-sp.txt`): select (`holster` 0.467 s then `draw_initial` 1.367 s, the model's slide sound), one round per held pull (`TFSHOT fire`, `TFSHOT punch pitch=-2`), `switch_fire_mode` refused (`TFTRIGGER switch-refused`), reload with 3 left -> 8 (`reload` 1.929 s, `deagle_clipout` / `clipthrow` / `clipin`
  heard, no `S_LoadSound` warning), eight shots to empty (the last plays `shoot_empty`, then `idle_empty`) and one dry click, empty reload -> 7 (`reload_empty` 2.238 s, `deagle_slideforward` heard), drop (G) with the TMP carried (the TMP is selected, `TFDROP weapon_deagle ... reserve-left`).
- MP with a second client (`evidence/log-play-mp.txt`): the host runs the same sequence under the multiplayer rules; the second client (player 2, SAS model) draws, fires and reloads the Desert Eagle (`p=2` lines; third-person screenshots: one-handed hold, muzzle flash, ejected shell);
  `ammo_50ae` (`give`) adds 7 up to 35 (`TF ammo pickup: .50 AE 24 -> 31 -> 35`).
- Armoury (`log-armoury-sp.txt`, `log-armoury-mp.txt`, `log-armoury-sp-colt-101.txt`): item 29 with the secondary slot free gives the Desert Eagle (`take-weapon`), again with it held is refused at the carry cap (ammo only); item 101 refused with the Desert Eagle held (`refuse-slot-full`), gives the Colt Python with
  the slot free; item 29 refused with the Colt Python held. `tf_dev_armoury 101` and `29` keep both (`TFARMOURY kept item=29 (Desert Eagle)`, `item=101 (Colt Python)`). `fy_dust_c11` is not installed on this machine (its dev hash differs, the human edited it), so it was not loaded; `de_dust2_cz` has no item-29 armoury.
- Real build (`real-build-sp-smoke.txt`, `real-build-mp-smoke.txt`): `BUILD_KIND game`, SP and MP map load, spawn with the Desert Eagle from the scratch profile, three rounds, reload 4 -> 8, no `tf_dev_*` command, no self-test output, no `Host_Error`.
- Screenshots (small JPEGs in `evidence/`): first person idle / reload tilt / shot with the ejected shell (4 frames); third person in hand and muzzle flash (second client); the armoury item 29 display; the ground rows (standing, close side, top).
- Not done: the Colt Python HUD icon stays the CS Desert Eagle one (design Q3); bots keep the HK USP (D13); a MP screenshot of a dropped Desert Eagle (the ground row is checked by `TestGroundDataFiles` / `TestGroundPlacedMeshes` and the SP screenshots).
