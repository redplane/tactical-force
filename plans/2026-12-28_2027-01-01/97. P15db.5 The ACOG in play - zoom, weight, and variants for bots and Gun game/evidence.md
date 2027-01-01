# Evidence - 97. P15db.5 The ACOG in play (F78)

PrimeXT PR #507 (merge `c63a8066`), tag `tf-base-506` (on top of P15db.4 `tf-base-504` and P15dc.3 `tf-base-505`). Test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`, private dist `D:\big-projects\hl\.tools\p15db5`, ACOG models installed from `TF_REBUILT_DIR`), short runs, one real-build smoke run. Screenshots and logs are in `D:\big-projects\hl\.tools\p15db5\evidence\` (git-ignored, never committed).

## Builds
- x64 test build: clean. x64 real build: clean. Real-build smoke run (`smoke-map.bat de_dust2 40`, kind `game`, quiet): `logcheck: engine log OK (0 warnings)`.

## Self-tests (test build)
- `tf_attach_selftest`: 111 passed, 0 failed (22 are new `P15db.5` lines: scope row, zoom toggle, weight, pool build, draw, Gun game line).
- In a Gun game listen-server match (`engine-selftests-gungame.log`): `tf_gungame_selftest` 84, `tf_killcam_selftest` 347, `tf_loadout_selftest` 659, `tf_bot_selftest` 2778, `tf_weapons_selftest` 1308, `tf_accuracy_selftest` 413, `tf_weapon_anim_selftest` 199, `tf_crosshair_selftest` 221, `tf_hud_selftest` 239, `tf_shield_selftest` 79, `tf_melee_selftest` 168, `tf_grenade_selftest` 184, `tf_survivor_selftest` 71, `tf_vip_selftest` 72, `tf_zombie_selftest` 304, `tf_ghost_selftest` 157, `tf_scope_selftest` 166 (unchanged), all with 0 failed; `tf_test_gungame spawn` 9, `roll` 3, `notes` 7, `kept` 12, `multikill` 2, `carry` 12, `extras` 7, all 0 failed.

## AC1 / AC2 / AC4: the zoom is the AUG A3's (single-player, de_dust2)
- `tf_test_give 1 weapon_m4a1 acog`, right button: `TFSCOPE zoom=1 fov=55 side=client` and `side=server`, `TFATTACHTEST stage=zoom ... fov=55 want=55 mountZoomed=1 aimingScoped=1 pass=1`, the AUG A3's click `weapons/aug-a3/zoom_aug-a3.wav`; right button again: `fov=0 ... pass=1`.
- Screenshots `zoom-acog-m4a1-sp.png` (ACOG M4A1, 30/90) and `zoom-aug-a3-sp.png` (AUG A3, 30/120), same place and view: the reticle overlay, the circle, the FOV and the hidden view model match; the pixel difference of the scope region is 0.083 / 255 on average with no pixel differing by more than 24 (only the ammo counter and the debug text differ).
- A plain MP5 after the right button: `fov=0 mountZoomed=0 aimingScoped=0` (nothing happens, AC2).
- Remote client (two game instances, the second connects to the listen server): the server logs `stage=zoom player=2 ... fov=55 mountZoomed=1 pass=1`, the client's own log has `TFSCOPE zoom=1 fov=55 side=client` (predicted) and the AUG A3 click; screenshot `zoom-acog-remote-client.png` shows the overlay on the ACOG M4A1. The zoom ending on reload, holster start, holster and the mounted scope's death path use the same `DropMountZoom` that the self-tests (`TestAcogZoomToggle`) drive step for step against an AUG A3 context.

## AC3: the weight (test build, SP, de_dust2)
| In hand | maxspeed | penalty |
|---|---|---|
| ACOG M4A1 (3.40 + 0.45 kg), unzoomed and zoomed | 133.078 | 14.422 |
| AUG A3 (4.00 kg, no zoomed penalty) | 132.516 | 14.984 |
| plain MP5 (3.40 kg, same weight as the plain M4A1) | 134.763 | 12.737 |

The ACOG costs 1.685 u/s (0.45 kg x 3.746 u/s per kg; the design text said "about 1.35", the real `kPenaltyPerKg` gives 1.69). Zoomed and unzoomed ACOG speeds are equal: the AUG A3 has no zoomed penalty (R1); `TestAcogWeight` compares `ZoomedExtraPenalty` with a real AUG A3 context.

## AC5: the pool
`TFVARIANT pool map=de_dust2 n=6 list=weapon_mp5navy:ACOG,weapon_mp7:ACOG,weapon_tmp:ACOG,weapon_galil:ACOG,weapon_m4a1:ACOG,weapon_sg552:ACOG` at every multiplayer map load, `TFVARIANT pool cleared` at the map end; single-player builds no pool (`stage=pool n=0 want=0 pass=1`); multiplayer `n=6 want=6 pass=1`.

## AC6 / AC7: bots
- A bot match (7 bots, `stage=bots`): `TFVARIANT draw player=3 bot=1 gun=weapon_mp7 variant=ACOG why=bot roll=0.949`, `player=5 ... weapon_tmp ... ACOG`; every bot's guns listed: ACOG MP7 and TMP carried, five HK USP with no ACOG (`hkuspAcog=0`). The 50 / 50 chance itself is pinned by `TestPoolDraw` (10 000 seeded rolls within 50 +/- 2 %).
- Bot zoom (`tf_test_bottactics`, 35 m line, the target stands still): ACOG M4A1 `check zoom ... fires=95 zoomed=95 hip=0`; AUG A3 control `fires=135 zoomed=135`; plain M4A1 `fires=116 zoomed=0 hip=116`; ACOG MP5 `fires=76 zoomed=76`; at 6 m (close band) the ACOG M4A1 `fires=379 zoomed=0 hip=379` as the AUG A3 (`373 / 0`). The bot's fov after the far test is `fov=55` (`stage=bots`).

## AC8: Gun game (Team Deathmatch, `tf_deathmatch_type gungame`)
- A forced roll (`tf_test_attach 1 roll 0.9`, `tf_dev_gungame_force weapon_m4a1`, `tf_dev_gungame_roll 1 1`): `TFVARIANT draw player=1 bot=0 gun=weapon_m4a1 variant=ACOG why=gungame roll=0.900`, `TFATTACHTEST stage=hand ... pass=1`; screenshot `gungame-new-weapon-m4a1-acog.png` shows the centre line "New weapon: M4A1 (ACOG)" and the ACOG on the gun; `gungame-acog-zoomed.png` the zoom in that match.
- The kept gun (P15dc.1, merged before this task): after `kill` and the respawn `TFGUNGAME keep player=1 weapon=weapon_m4a1`, `TFVARIANT draw ... variant=ACOG why=gungame roll=kept`, `stage=hand ... pass=1` (`gungame-kept-respawn.png`).
- A Default roll (`roll 0.1`): `variant=Default`, `stage=hand hand=0 pass=0` (plain gun, no zoom: `stage=zoom item=0 fov=0`). A bot's roll in the same match: `TFVARIANT draw player=3 bot=1 gun=weapon_galil variant=ACOG why=gungame roll=0.518`.

## Existing test touched
One line of the Gun game `notes` stage (`tf_test_gungame notes`, "three queued rolls: one line") builds its expected text with `RollTextWithVariant` and the player's variant; 7 / 7 pass.

## Left for the acceptance task (98)
- Documents: `CLAUDE.md` and the agent wiring blocks, `game/primext/TACTICAL_FORCE.md` for the zoom, the weight, the pool and the Gun game variant line; this task wrote none.
- A first-person spectator and kill cam view of an ACOG zoom were not run (they use the same gates as the AUG A3; `ReplayScoped( id, fov, item )` is covered by the unchanged `tf_killcam_selftest`); the Sequential order with a variant (the kept-gun path is the same code) was not run.
- An evidence screenshot of a bot's ACOG gun is the existing task 96 set (`other-player-*`); this task shows the bot's mounted item in the logs only.
