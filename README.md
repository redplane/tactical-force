# Tactical Force

A free (non-commercial) Half-Life modification built on the PrimeXT game code and the stock Xash3D FWGS
engine. Windows x64 only for now (x86 is deferred, see `plans/2026-11-23_2026-11-27/primext-investigation.md`).

## Clone and submodules

Install Git LFS once (`git lfs install`) before cloning: binary assets under `content/` are stored in LFS.

```
git clone --recursive https://github.com/redplane/tactical-force.git
cd tactical-force
git submodule update --init --recursive   # if you cloned without --recursive
```

| Submodule | What |
|---|---|
| `engine/xash3d-fwgs` | Xash3D FWGS engine (upstream, unmodified, pinned) |
| `game/primext` | `redplane/PrimeXT` fork (PrimeXT game code, pinned tag `tf-base-1` or later) |
| `game/primext/external/vcpkg`, `external/tracy` | nested submodules of PrimeXT (dependencies) |
| `game/primext/external/mainui_cpp` | `redplane/mainui_cpp` fork of FWGS mainui (branch `tf-menu`, pinned to the engine's mainui commit); built with the game into `tactical-force\bin\menu_amd64.dll`, which the engine loads before its own `menu.dll` (P15aq.2: the "Loadouts" screen lives in `game/primext/menu/`) |

`game/primext/external/vcpkg` needs its git history (vcpkg resolves versions from it), so do not shallow-clone it.

## Requirements

- Windows 10/11 x64, Visual Studio 2022 Build Tools (C++ workload; CMake and Ninja come with it).
- Python 3 for the engine build (waf), SDL2 development files in `.tools\SDL2_VC` (see `scripts\build-engine.bat`).
- A Half-Life installation (the `valve` folder), read-only. Default `D:\Games`, override with `HL_ROOT`.
- An OpenGL 3.x class GPU with GLSL (the PrimeXT renderer needs it).
- Internet access for the first game build (vcpkg downloads and builds PhysX, about 5 to 10 minutes).

## Build and run (x64)

```
scripts\build-engine.bat x64      REM run from a plain cmd, without vcvars
scripts\build-game.bat            REM PrimeXT DLLs + runtime data into dist\x64\tactical-force: the REAL game (no test commands)
scripts\build-game.bat x64 test   REM the TEST game (self-tests, tf_test_*, tf_dev_*, debug cvars; "TEST BUILD" tag), see below
scripts\build-tools.bat           REM map/model compilers into dist\x64\tactical-force\devkit (needed for maps)
scripts\build-maps.bat            REM compile content\tactical-force-src\maps\*.map into dist (see docs\map-pipeline.md)
scripts\run.bat x64 +map <map>    REM e.g. +map de_dust2 (tf_ maps such as +r_sun_allowed 2 +map tf_lighttest exist only after build-game.bat x64 test)
scripts\dev-model-pad.bat 3100    REM dev smoke only (TF_DEV_TESTS build, P13n): stage 3100 placeholder models, then run with +tf_dev_model_pad 3100; "0" removes them
```

The real game build (`scripts\build-game.bat`) makes `dist\x64` self-contained: `scripts\install-valve-data.bat` copies the
Half-Life data the game needs from `%HL_ROOT%\valve` into `dist\x64\valve` (a mirror: it leaves out `cl_dlls`, `dlls`, `hw`,
`overviews`, `maps`, the player's `config.cfg`, the Steam files and `game.icns`, and keeps the engine's `extras.pk3`) and writes
`dist\x64\TacticalForce.bat`, which starts the game with a double-click (`xash3d.exe -game tactical-force`, extra arguments such as
`+map fy_dust_c11` are passed on). `dist` is git-ignored: the Half-Life data is never committed. The test build does not copy it;
`run.bat` reads it from `HL_ROOT` with `-rodir`.

Multiplayer on one PC: `scripts\run.bat x64 +maxplayers 4 +map <map>`, then start a second instance from
a second copy of `dist\x64` with `-port 27016 +connect 127.0.0.1`.

Everything is written to git-ignored folders (`dist\`, `.tools\`). Half-Life data is never copied into the repo.

### Maps: Condition Zero maps and tf_ test maps (P15by.1)

`scripts\import-dev-assets.bat` also installs every Condition Zero map that SyPB has a waypoint for (41 maps on top of `as_oilrig` and
`de_dust2_cz`): `scripts\assets\cz_maps.py` reads the committed manifest `scripts\assets\cz-maps.tsv` (names and SHA-256 only, pinned to SyPB_Waypoint
commit `6d152c98`) and copies each map all-or-nothing, with its `.pwf`, WADs, sky, models, sprites and sounds from `TF_CZ_ROOT\cstrike`, never over an
existing file. The waypoints come from `TF_SYPB_WAYPOINT_DIR`; one command downloads them (the import itself never uses the network):
`python -I scripts\assets\cz_maps.py fetch --manifest scripts\assets\cz-maps.tsv --dest %USERPROFILE%\Downloads\SyPB_Waypoint`.

`tf_` maps (`tf_lighttest`, `tf_flashtest`, ...) are test-build only: `scripts\build-maps.bat` keeps them in `.tools\testmaps\x64\maps`,
`scripts\build-game.bat x64 test` installs them into `dist\x64\tactical-force\maps`, and `scripts\build-game.bat` (the real game) moves them out again.

`de_crossfire` (a third-party CS map that sat in the Half-Life base folder) is retired through the clean-up tool, never deleted:
`scripts\clean-hl-dev-install.bat --list retired`, then `--apply retired` with the printed token.

The material sounds (footsteps and bullet impacts, `scripts\materials.def`) come from the Half-Life base folder the engine mounts read-only (`player\pl_step1-4.wav`, `debris\concrete1-3.wav`, ...); nothing is imported for them, and the clean-up tool keeps what `materials.def` names (P15ca.5).

### Test build vs real game (P14e)

`scripts\build-game.bat [x64]` builds the real game; `scripts\build-game.bat x64 test` (or `set TF_BUILD_KIND=test`) builds the test game
(CMake option `TF_TEST_BUILD`, macro `TF_DEV_TESTS`) in its own CMake folder `.tools\build\primext-x64-test`, installed into the same
`dist\x64\tactical-force`; the kind installed last is in `dist\x64\tactical-force\bin\BUILD_KIND.txt`. `run.bat` prints it, the game logs
`TFBUILD kind=game|test`, and the test game draws a small "TEST BUILD" tag at the top right. The real game has no self-test, `tf_test_*`,
`tf_dev_*` or debug cvar. `set TF_EXPECT_KIND=test` makes `run.bat` refuse a real build (used by evidence runs).

## Minimap

A circular HUD minimap is drawn in the top-left corner on every map (generated at load from the BSP, no
overview image needed). Console variables (client, saved): `tf_minimap` (0/1), `tf_minimap_size` (0 = auto,
else 128..480 px), `tf_minimap_zoom` (units from the centre to the rim, default 1500), `tf_minimap_rotate`
(1 rotates with the view, 0 is north-up), `tf_minimap_alpha`, `tf_minimap_texel`, `tf_minimap_slice_step`,
`tf_minimap_slice_above`, `tf_minimap_slice_below`, `tf_minimap_cache`, `tf_minimap_debug` (1 logs, 2 shows
the unsliced map). Server: `tf_radar`, `tf_radar_hz`, `tf_radar_fov` (teammate and spotted-enemy data).
Commands: `tf_minimap_rebake`, `tf_minimap_dump` (writes `minimap_dump\<map>_full.tga` and the current
slice into the game folder, for checking only). With `gl_renderer 0` (engine renderer) the minimap is hidden.
Objectives come from `func_bomb_target`, `info_bomb_target` and `info_tf_objective` (key `label`); see
`game\primext\TACTICAL_FORCE.md`. The minimap has no text label.


## Weapons (Half-Life weapons removed, P11a)

The 14 Half-Life player weapons and their ammo pickups are gone from both DLLs. A map that still places them
loads normally: the game removes those entities on purpose at map load (and when `give` or `game_player_equip`
asks for one), using an explicit list of removed classnames. With `developer 1` the console prints one line per
map, `TF map filter: removed N Half-Life entities (...)`; `developer 2` also lists each entity. Wall tripmines,
monster snarks and rocket turrets still work; NPCs drop no weapon. The player spawns with the HK USP (see below). The HEV suit is gone too (P11b): every player spawns with 100 HP, no armour and no HEV voice, and the HUD needs no suit.
Details and how to extend the list: `game\primext\TACTICAL_FORCE.md`. A dev build (`-DTF_DEV_TESTS`) also has
`tf_weapons_selftest`.

**Drop and slots (P11d).** G (a `drop` command) throws the active weapon forward with its loaded rounds only (the reserve ammo stays with you); walk over it to take it back (the dropper can too). G is bound once at game start, only if nothing is
bound to `drop` yet; a player who bound `drop` to another key keeps it. You carry at most one weapon per slot (Primary
key 1, Secondary key 2): a weapon whose slot is full is not picked up, and none of its ammo is taken; ammo above the
100-round limit stays in the box. In multiplayer, dying drops both the primary and the secondary weapon, each in its own box,
with its loaded rounds only; the dead player's reserve is lost. Dropped weapons disappear
after `tf_weapon_staytime` seconds in multiplayer (server cvar, default 300; 0 or a negative value means never; maximum
3600) and stay in single-player (they are saved). After a drop with no weapon left, the ammo counter and crosshair hide. Picking up a weapon never switches to it: press its slot key. Only an empty-handed player gets the weapon in hand.

**Bullet tracer (P11e).** The HK USP tracer starts at the muzzle you see (the view model's barrel; for other players and in third
person the weapon in their hand), a short distance out, and is a short streak that ends at the impact point. Console variables
(client side): `tf_tracer_offset` (default 32 units in front of the muzzle, 0..256), `tf_tracer_length` (default 64 units, 8..600),
`tf_tracer_speed` (default 6000 units/s, 1000..20000); these three are saved. Bad values are clamped and a non-numeric value uses the
default. `tf_tracer_debug 1` prints one `TFTRACER` line per shot (source, muzzle, start, impact). Weapon models follow the
convention that attachment 0 is the muzzle and attachment 1 the shell ejection.

**Shells (P11h).** Every weapon has a fixed, read-only "ejects shells" property (default: yes; the HK USP ejects). A weapon that sets it to no never spawns a shell, for the shooter or for other players. `developer 2` prints a `TFSHELL eject|skip ent=N` line per shot. Details: `gameprimextTACTICAL_FORCE.md`.

## Colt Python and the .357 Magnum ammo (P11i)

`weapon_coltpython` (code `colt-python`) is a semi-automatic six-round revolver in the Secondary slot (key 2), the same slot as the HK USP, so the one-weapon-per-slot rule (P11d) lets you hold only one of the two. Damage follows the CS 1.6 Desert Eagle (54, falling off 0.81x per 500 units); recoil, spread and fire rate follow Half-Life's `weapon_357`: a fixed 1 degree cone (no movement, jump or burst penalty, so the crosshair stays constant), a -10 degree view punch and 0.75 s between shots. Deliberate differences from the Desert Eagle: 6 rounds, a 2.7 s reload that always fills to 6 (no chambered round), and no wall penetration. It ejects no shells. It fires the new `.357 Magnum` ammo (`357mag`, carry 60; `ammo_357mag` gives 6) with one of two fire sounds picked at random per shot. Players still spawn with the HK USP. Place it with `weapon_coltpython` or give it with a cheat. Since P15av its models are the human's own (`build_colt-python`, installed by `call :skin colt-python`) on the named 11-animation set: the first draw plays `draw_initial`, later draws `draw` / `draw_empty`, the last round `shoot_empty` then `idle_empty`, a reload `reload` / `reload_empty` (2.85 s, to 6, never 7) and a switch away `holster` first. Its assets come from `scripts\import-dev-assets.bat` (env var `TF_COLT_ADDON_DIR`) and are never committed. Details: `game\primext\TACTICAL_FORCE.md`.

**Movement speed (P11p).** The top running speed is Counter-Strike's base 250 (Half-Life used 320): 250 minus the held weapon's speed penalty, never below a walking floor of 120. The HK USP, the Colt Python, the dev primary and no weapon have no penalty (250); `sv_maxspeed` stays 320 (a lower server value still wins), and acceleration, stopping and the walk key are unchanged. With `developer 2` the log shows `TFSPEED max=... penalty=... weapon=...` on each change. Details: `gameprimextTACTICAL_FORCE.md`.

## AWP and the .338 Lapua Magnum ammo (P11o)

`weapon_awp` (code `awp`) is a bolt-action sniper rifle in the Primary slot (key 1). Handling follows the CS 1.6 AWP: 115 damage with range falloff (0.99x per 500 units), a 1.45 s bolt cycle, one shot per press, 10 rounds, a 2.9 s reload that always fills to 10 (no chambered round), and no wall penetration. It fires the new `.338 Lapua Magnum` ammo (`338mag`, carry 60; `ammo_338mag` gives 10) and ejects one big rifle shell 0.55 s after each shot. Players still spawn with the HK USP; give it with `give awp`.

**Scope.** The right mouse button toggles ONE zoom level (field of view 40) with a click and a lower mouse sensitivity. A scoped shot drops the zoom and it comes back after the bolt (not while a reload is queued or the magazine is empty with reserve: the zoom would flash and drop again, P12i); a reload, a switch, a drop or death ends it; a dry click keeps it. While zoomed the game draws a CS-style scope (a round view and a black surround, with the high resolution `scope_awp` reticle sprite in the centre; no other cross lines) and the `v_` model is hidden. The default Half-Life crosshair is never drawn while zoomed. The scope is always drawn, whatever `hud_draw` says (the rest of the HUD still obeys it). There is no crosshair when not zoomed. The unscoped spread is the scoped spread + 0.08.

**Movement blur (mandatory).** While zoomed and moving (in the air, on a ladder, or upright above 10 u/s) the scope (the circle and the reticle) is softly blurred (about 5 px at 1080p), fading over 0.15 s; standing still or crouched on the ground it is sharp. Only the scope blurs: the 3D world seen through it and the rest of the HUD stay sharp. The blur never makes the scope more transparent than 0.25 opacity, and the black surround stays fully opaque. The blur cannot be turned off by any setting (`gl_posteffects`, `hud_draw` ... have no effect on it).

**Recoil and accuracy (P12g).** Every shot kicks the view 8 degrees up plus up to 1.5 degrees sideways, scoped or not, and the view returns smoothly to the pre-shot aim within the 1.45 s bolt. The shot itself always goes where you aimed. Accuracy is a range: scoped on the ground it is 98 % best / 95 % worst crouched, 98 % / 92 % standing, 85 % / 70 % moving at the zoomed top speed (150 u/s; spread = 0.25 x (1 - accuracy)), worst when you fire the moment the bolt allows and best 2.45 s after the previous shot. Switching away and back does not settle it faster. Unscoped adds 0.08 to the spread, in the air it is 0.85 (0.93 unscoped). `tf_spread_log 1` and `tf_spread_debug 1` log `TFSPREAD ... settle=` and `TFKICK` lines. Details: `gameprimextTACTICAL_FORCE.md`.

**Speed (P11p rule).** The AWP's speed penalty takes the base 250 to 210, and to 150 while zoomed (never below the floor 120). With `developer 2` the log shows `TFSPEED ... zoomed=<0|1>`, `TFSCOPE zoom=...`, `TFSCOPE blur ...` and `TFSCOPE viewmodel hidden=...`.

Its assets come from `scripts\import-dev-assets.bat` (env var `TF_AWP_ADDON_DIR`, plus the Counter-Strike install) and are never committed; without them the game still starts and `run.bat` warns. Details: `game\primext\TACTICAL_FORCE.md`.

## FAMAS G2 and the 5.56 NATO ammo (P12o-B)

`weapon_famasg2` (code `famas-g2`, `give famas-g2`) is a CS 1.6 FAMAS-style bullpup rifle in the Primary slot (key 1, after the M3). **30 rounds and a chambered round**: a reload with rounds left fills to 30 + 1, an empty reload to 30; a new FAMAS brings 30 loaded and 90 reserve (carry limit 180 = 6 magazines). Ammo is the new `5.56 NATO` (`556nato`, `ammo_556nato` gives 30). Three firing modes, switched with **T** (`switch_fire_mode`, only while the weapon is idle): **Semi** (one round per click, 0.0825 s apart, 1 bullet on the HUD), **Full-Auto** (the default, 0.0825 s, 2 bullets) and **Burst** (3 rounds per pull at 0, 0.05 and 0.15 s, next pull after 0.55 s, 3 bullets). Damage 30 per bullet (every Burst round 34), CS kick and accuracy (Full-Auto adds 0.01 spread). The mode is kept through weapon switches, drop (G, death drop, a replaced weapon), pick-up by any player and save/load (P12p); a new FAMAS starts in Full-Auto. The armoury display item 20 gives it (quantity 1; map `tf_armourytest`, built by `scripts\build-maps.bat tf_armourytest`, has the test displays).

Its model and sounds come from a third-party download (`TF_FAMAS_ADDON_DIR`, default `%USERPROFILE%\Downloads\famasrel`) and the Counter-Strike install, through `scripts\import-dev-assets.bat` (all 14 FAMAS files or none), and are never committed. Since P15am its v_ model is the human's right-handed model (`build_famas-g2`, installed by `call :skin famas-g2`) on the named 11-animation set (draw_initial, shoot / shoot_empty, reload / reload_empty, holster, found by name). Details: `game\primext\TACTICAL_FORCE.md`.

## M3 pump shotgun and the 12-gauge ammo (P12d)

`weapon_m3` (code `m3`, `give m3`) is the Counter-Strike M3 pump shotgun in the Primary slot (key 1, after the AWP in the slot list). 8 shells loaded and 32 in reserve, 0.875 s between shots (one shot per click, P12i: holding Fire does not repeat), a view kick of 4 to 6 degrees (8 to 11 in the air), top speed 230 (P11p penalty 20), the dynamic crosshair with the P10a shotgun spread (0.0675 standing, it never widens under sustained fire). It fires the new `12-gauge` ammo (`12gauge`, carry 64; `ammo_12gauge` gives 8; Half-Life's `ammo_buckshot` stays blocked) and ejects one shell at the pump 0.45 s after each shot.

**Pellets.** Each shot is 6 small traces within the cone, out to 3000 units (nothing beyond). Per pellet, body hit: 15 HP up to 15 m, falling linearly to 1 HP at 50 m, 1 HP beyond (1 m = 39.37 units). Head x4, stomach x1.25, legs x0.75 apply on top; six body pellets are at most 90 HP. With `developer 2` each pellet logs `TFSHOT hit <class> hitgroup=<n> distance=<u> damage=<hp>`.

**Reload.** Shells go in one at a time (start 0.55 s, 0.45 s per shell, then a 1.0 s pump) up to 8 or until the reserve is empty; reload does nothing with a full magazine or no reserve. Unlike CS, pressing or holding Fire while a shell is going in lets that shell finish, then plays the pump and fires nothing; pressing Fire right after the reload starts (before a shell goes in) goes straight to the pump with no shell. Clicks during the pump are ignored, and after it a fresh press fires (holding Fire through it does not). Switching, dropping, dying or `give` stops a reload; shells already in stay. Log: `TFRELOAD m3 <from>-><to> ...`.

Its model and sounds come from a third-party download (`TF_M3_ADDON_DIR`, default `%USERPROFILE%\Downloads\benelli_super_90`) and the Counter-Strike install, through `scripts\import-dev-assets.bat` (all 12 M3 files or none), and are never committed; without them the game still starts and `run.bat` warns. Details: `game\primext\TACTICAL_FORCE.md`.

**Console command `give` (P11j).** With `sv_cheats 1` (read live, any player in multiplayer), `give hk-usp` or `give colt-python` (code or classname, any letter case) drops the weapon you hold in that slot the way G does (its loaded rounds go in the box, the reserve stays with you), then gives the new weapon and selects it. Without cheats it prints `give: requires sv_cheats 1`; dead players, spectators and intermission are refused with `give: not now`; `give` alone lists the codes. Every other `give` argument works as before; removed Half-Life items stay unobtainable. Details: `gameprimextTACTICAL_FORCE.md`.

## Glock 18 pistol (P15bw.1, replaces the Glock 17 of P14m)

`weapon_glock18` (code `glock-18`, `give glock-18` or `give weapon_glock18`, HUD name GLOCK 18) is the Counter-Strike Glock 18 in semi-automatic mode (no burst mode, human decision) in the Secondary slot (key 2, position 2, after the USP and the Colt Python); it replaced the Glock 17 in P15bw.1 (same weapon id and armoury item 24; a saved loadout or an older client naming the Glock 17 is read as the Glock 18). 20 rounds loaded plus one in the chamber (a reload with a round left gives 21) and 90 in reserve of the 9mm ammo (9x19mm; the carry limit is 90 for every 9 mm weapon, the Glock 18, MP5 and TMP share one pool; a box gives 30, entity `ammo_9mm`), one shot per trigger pull with 0.15 s between shots, no view kick. Each hit does 28 with the CS range modifier 0.75: 28 at point blank, 24 at 250 units, 21 at 500, 15 at 1000, 11 at 1500 (head shot 112). The last round plays `shoot_empty` and the slide stays back until the reload or a weapon switch. It has the default sustained-fire accuracy loss (1 % per pull, never below 70 %, back in 1.5 s standing still). NPCs do not carry it. The armoury display item 24 gives it, and the CS `game_player_equip` key `weapon_glock18` gives it.

Its model is the human's own CS:S conversion (`build_glock18`, kept at the CS:S position with its fov 74 view-model block) and its sounds come from the CSO2 Glock download (`TF_GLOCK18_SOUND_DIR`, default `%USERPROFILE%\Downloads\cso2_glock_v1\sound\weapons\glock`; personal use only) and the Counter-Strike install, through `scripts\import-dev-assets.bat` (all 8 Glock 18 files or none, plus the 4 shared 9 mm ammo files), and are never committed. The import script never deletes the old `glock-17` files of an older dev install. Details: `game\primext\TACTICAL_FORCE.md`.

The models are installed as `models/weapons/glock-18/{v,p}_glock-18.mdl` by `call :skin glock-18 glock18` and use the named 11-animation set (first draw, empty slide, empty reload, holster before a switch).

## SG 552 assault rifle (P15q)

`weapon_sg552` (code `sg-552`, `give sg-552`, HUD name SG 552) is the Counter-Strike SG 552 without its scope: no zoom, no secondary fire. Primary slot (key 1, position 12), 30 rounds plus a chambered round (a reload with a round left gives 31, from empty 30), 90 in reserve of the shared 5.56 NATO ammo (FAMAS, AUG), Semi, Full-Auto and a 3-round Burst (`T` cycles them), born in Full-Auto. CS values: damage 33, range modifier 0.955, cycle 0.0825 s, CS spread and kick (unzoomed); default sustained-fire accuracy (1 % per shot, 70 % minimum, 1.5 s). Armoury item 5. Its v_ and p_ models are the human's right-handed models (`build_sg552`, installed as `models/weapons/sg-552/{v,p}_sg-552.mdl` by `call :skin sg-552 sg552`) on the named 11-animation set; the fire sound, the three sounds the model plays and the select icons come from the Counter-Strike install. It is drawn on the back when another weapon is in hand (`data/weapons/weapon_sg552.json`). Weapon id 33: the back weapon id is 6 bits since this weapon.

## M4A1 assault rifle (P15ao)

`weapon_m4a1` (code `m4a1`, `give m4a1`, HUD name M4A1) is the Counter-Strike M4A1 without its silencer: no silencer, no secondary fire. Primary slot (key 1, position 14), 30 rounds plus a chambered round (a reload with a round left gives 31, from empty 30), 90 in reserve of the shared 5.56 NATO ammo (FAMAS, AUG, SG 552), Semi and Full-Auto (`T` toggles), born in Full-Auto. CS unsilenced values: damage 32, range modifier 0.97, cycle 0.0875 s, CS spread and kick; default sustained-fire accuracy (1 % per shot, 70 % minimum, 1.5 s). Armoury item 6. Its v_ and p_ models are the human's right-handed models (`build_m4a1`, installed as `models/weapons/m4a1/{v,p}_m4a1.mdl` by `call :skin m4a1`) on the named 11-animation set; the sounds come from the human's sound pack (`TF_M4A1_SOUND_DIR`; the pack has no Magtap or Boltforward sound, `m4a1_magin.wav` and `m4a1_boltrelease.wav` play in their place) and the dry click and the select icons from the Counter-Strike install. It is drawn on the back when another weapon is in hand (`data/weapons/weapon_m4a1.json`). Weapon id 36.

## Scout sniper rifle (P15ap)

`weapon_scout` (code `scout`, `give scout`, HUD name SCOUT) is the Counter-Strike Steyr Scout, a bolt-action 7.62 NATO sniper rifle with one zoom level (FOV 40; right mouse toggles, a scoped shot drops the zoom and it returns after the bolt). Primary slot (key 1, position 15, the last free Primary position), 10 rounds plus a chambered round (a reload with a round left gives 11, from empty 10), 30 in reserve of the 7.62 NATO ammo shared with the Dragunov, Semi only, 1.25 s between shots, damage 75, range modifier 0.98, 3.6 kg (134.0 u/s in hand, 94.7 u/s zoomed). Accuracy is like the AWP's (the same settle profile, timed to its own bolt; human decision 2026-12-09), sustained fire loses 1 % per shot down to 70 %, back in 1.5 s standing still (1.2 s crouched). The round that empties the magazine leaves its shell in the chamber (no shell is ejected). Armoury item 8. Its v_ and p_ models are the human's right-handed models (`build_scout`, installed as `models/weapons/scout/{v,p}_scout.mdl` by `call :skin scout`) on the named 11-animation set; the sounds come from the human's sound pack (`TF_SCOUT_SOUND_DIR`; the draw also plays `holster-1.wav` and `dryfire_pistol.wav`, installed by the MAC-10 block) and the dry click, zoom click and select icons from the Counter-Strike install. It is drawn on the back when another weapon is in hand (`data/weapons/weapon_scout.json`). Weapon id 37. The Primary slot is now full: the next Primary weapon must raise `MAX_WEAPON_POSITIONS`.

## Knife (P15as.1)

`weapon_knife` (code `knife`, `give knife`, HUD name KNIFE) is the first melee weapon: the Melee slot (key 3, position 0), no ammo, no magazine, never reloads, never dry-fires. Primary attack slashes like the Counter-Strike knife: 35 damage on every slash wherever it lands (no backstab, no headshot or body-part multiplier), reach 1.2 m with a hull check so a near miss still connects, the next slash 0.4 s after a hit (a wall included) or 0.35 s after a miss, a held button keeps slashing, only the first target along the aim is hit. Armour and friendly fire work as for a bullet. A switch asked during a slash is queued until the slash animation ends (1.2 s; a switch in idle is at once). The knife is **not droppable** (G does nothing, a death drops no knife) and adds no weight penalty (147.5 u/s run, 68.75 u/s walk). Its v_ and p_ models are the human's own (`build_knife`, installed as `models/weapons/knife/{v,p}_knife.mdl` by `call :skin knife`, the 6-animation melee set `idle`, `slash`, `draw`, `stab_start`, `stab_release`, `holster`); the sounds and the two HUD cells are the Counter-Strike knife files (`CS_ROOT`, installed under `sound/weapons/knife/` and `sprites/weapons/knife/`; the zombie keeps its own copies), all through `scripts/import-dev-assets.bat` and never committed. A map's `game_player_equip` `weapon_knife` key gives it (FGD label "Give Knife [TF]"). The stab (secondary attack), the loadout and spawn, bots and the fy_ / aim_ rule are the later P15as tasks. `CPlayerBaseMelee` is the base class of every melee weapon (it carries the droppable property). Details: `game/primext/TACTICAL_FORCE.md`.

## AK-47 assault rifle (P14v)

`weapon_ak47` (code `ak-47`, `give ak-47`) is the Counter-Strike AK-47 in the Primary slot (key 1, position 10, after the XM1014), Semi and Full-Auto (`switch_fire_mode`), born in Full-Auto. Since P15u it uses the human's right-handed models (`models\weapons\ak-47\`, from the skins folder `build_ak-47`) on the named 11-animation set (idle, idle_empty, draw, draw_initial, draw_empty, shoot, shoot_empty, reload, reload_empty, holster, holster_empty). 30 rounds loaded plus a chambered round (a reload with rounds left gives 31) and 90 reserve of the new 7.62x39mm ammo (`ammo_762x39`, box 30, carry limit 180, used by no other weapon), 0.0955 s between shots, damage 36 (35 at 500 units, 30 at 4096), the CS spread and view kick. It loses accuracy faster than the other rifles: 2 % per shot, never below 70 %, back in 1.5 s standing still (1.2 s crouched, paused while moving). It is held with the Counter-Strike `ak47` third-person hold, drawn on the back and on the floor like the other Primary weapons, and NPCs do not carry it. The armoury display item 4 gives it.

Its models come from a third-party download (`TF_AK47_ADDON_DIR`, default `%USERPROFILE%\Downloads\avto_kalash_47\Avto_Kalash_47`; readme: skin wannabe, redistributed by Zhadow!) and its sounds and icons from the Counter-Strike install, through `scripts\import-dev-assets.bat` (all 13 AK-47 files or none), and are never committed. Details: `game\primext\TACTICAL_FORCE.md`.

## MAC-10 sub-machine gun (P14w)

`weapon_mac10` (code `mac-10`, `give mac-10`) is the Counter-Strike MAC-10 in the Primary slot (key 1, position 11, after the AK-47), Semi and Full-Auto (`switch_fire_mode`), born in Full-Auto. 30 rounds plus a chambered round (a reload with a round left gives 31, from empty 30), shooting the existing .45 ACP ammo it shares with the HK USP (one reserve of at most 100: a new MAC-10 brings 30 loaded rounds and tops the reserve up to 90, so a player who already carries the USP's 100 gets no extra), 0.07 s between shots, damage 29 (26 at 250 units, 15 at 1500), the CS spread (walking does not widen it) and view kick. It keeps the default sustained-fire accuracy: 1 % lost per shot, never below 70 %, back in 1.5 s standing still (1.2 s crouched, paused while moving). It is held one-handed like the Counter-Strike TMP (the `onehanded` third-person set the pistols use), drawn on the back and on the floor like the other Primary weapons, and NPCs do not carry it. The armoury display item 3 gives it. Every weapon now names its third-person hold in one place (`<W>_HOLD_EXT` in its header, also read by the weapon registry and the player-model NPCs); the MP7 keeps the MP5 hold for now.

Its models and most sounds come from a third-party download (`TF_MAC10_ADDON_DIR`, default `%USERPROFILE%\Downloads\m10new2\normal-sling\V_models`; INFO.txt: Ritual Ent., Valve Soft., Ja_To_On_098 / Ja_Exe / Gaben_WT; the Condition Zero textures) and its trigger click, icons and shell from the Counter-Strike install, through `scripts\import-dev-assets.bat` (all 12 MAC-10 files or none, among them the model's bolt-pull sound `weapons\mac10_boltpull.wav` from Counter Strike RED, `TF_FIREMODE_SOUND_DIR`), and are never committed. Details: `game\primext\TACTICAL_FORCE.md`. Since P15an its v_ and p_ models are the human's right-handed ones (skins folder `build_mac10`, installed as `models\weapons\mac-10\{v,p}_mac-10.mdl` by `call :skin mac-10 mac10`) on the named 11-animation set (first draw, empty bolt, empty reload, holster before a switch); every MAC-10 file now lives under `mac-10` (the class stays `weapon_mac10`).

## XM1014 semi-automatic shotgun (P14l)

`weapon_xm1014` (code `xm1014`, `give xm1014`) is the Counter-Strike XM1014 semi-automatic shotgun in the Primary slot (key 1, position 9, after the Dragunov). 7 shells loaded and 32 in reserve (the same 12-gauge ammo as the M3, no chambered round), one shot per trigger pull with 0.25 s between shots, 6 pellets with the CS cone 0.0725, a view kick of 3 to 5 degrees (7 to 10 in the air). Each pellet does 12 (80 % of the M3's 15, rounded down) up to 15 m, falling linearly to 1 at 50 m, 1 up to 3000 units, nothing beyond. Shells go in one at a time like the M3 (start 0.55 s, 0.3 s per shell, then the cock), and a shot interrupts the reload. It has the default sustained-fire accuracy loss (1 % per pull, never below 70 %, back in 1.5 s standing still) and no last-round animation. NPCs do not carry it. The armoury display item 12 gives it.

Its model and sounds come from a third-party download (`TF_XM1014_ADDON_DIR`, default `%USERPROFILE%\Downloads\xm1014_iiopn_xaxaxaxa`) and the Counter-Strike install, through `scripts\import-dev-assets.bat` (all 9 XM1014 files or none; the 12-gauge icon and shell come from the M3 block), and are never committed. Details: `game\primext\TACTICAL_FORCE.md`.

## Serbu Super-Shorty pump shotgun (P15ca.9)

`weapon_serbu` (code `serbu-shorty`, `give serbu-shorty`) is the Serbu Super-Shorty, a short pump shotgun in the **Secondary** slot (key 2, position 7). 3 shells and no chambered round (a reload always fills the tube to 3, shell by shell, from empty or from 1 or 2), 0.875 s between shots, and the M3's damage: 6 pellets of 15 up to 15 m, falling linearly to 1 at 50 m, nothing beyond 3000 units, with the M3's cone, kick and 12-gauge ammo (shared with the M3 and XM1014: a new Serbu brings 3 loaded and 32 in reserve, a loadout spawn tops the pool up to 64). Default sustained-fire accuracy (a pull is one shot). About 2.2 kg. It costs 5 points in the loadout menu ("Serbu Super-Shorty"), is never drawn on the back, and bots never get it or pick it up. Counter-Strike has no armoury item for it: a mapper gives it with the `weapon_serbu` key of `game_player_equip` (or `give serbu-shorty`).

Its v_ and p_ models are the human's (skins folder `build_serbu-shorty`, installed as `models\weapons\serbu-shorty\{v,p}_serbu-shorty.mdl` by the `call :skin serbu-shorty` line, with the 14-animation shotgun set and the Counter-Strike: Source view block, fov 74). It has no sounds of its own: `scripts\import-dev-assets.bat` copies the M3's fire, pump and insert-shell sounds, the dry click and the M3 HUD icon under the Serbu's file names (all 6 Serbu files or none; the 12-gauge icon and shell come from the M3 block), and they are never committed. Details: `game\primext\TACTICAL_FORCE.md`.

## Spectator mode (P15ca.15)

A dead human in a team round (bomb defuse, team rounds, VIP) watches the round until the next one instead of staring at his corpse. The server setting `tf_spectate_mode` decides what he may see: `team` (Team locked, the default) the living players of his own team, `all` (Inter-team locked) the living players of any team, `free` (Free look) any living player and a free camera. Fire = next player, Alt-fire = previous, Space = next view (first person, chase, free camera in Free look). The view starts 3 s after the death on the killer (if allowed) or the nearest allowed player; when the watched player dies the view stays on him 2 s, then moves on. The server puts the spectator's camera point on the watched player's eye, so the anti-wallhack culling is the watched player's. The Create server form has a Spectate drop-down (remembered, sent as `tf_spectate_mode`). Team deathmatch, free-for-all, classic and single-player do not spectate. Details: `game/primext/TACTICAL_FORCE.md`, "Spectator mode (P15ca.15)".
## End-of-match vote (P15ca.17)

When a multiplayer match ends (bomb defuse and the other round maps, Team Deathmatch, Free For All) the humans vote on a menu screen for the next game play (Default, Team Deathmatch, Free For All), then for one of up to 6 maps that fit it: 4 s of the result, 10 s and 12 s of voting (a stage closes 1 s after everybody voted), 3 s showing the winner. A tie goes to the current game play or to chance, no vote keeps the current game play or picks a map at random, bots never vote. The voted game play sets `tf_mode` before the map loads. Server cvar `tf_map_vote` (default 1; 0 keeps the random next map); with no human connected there is no vote. Escape hides the screen, `tf_vote_menu` brings it back. Details: `game\primext\TACTICAL_FORCE.md`.

## Firing modes and the reload rule (P12i)

Every weapon states the firing modes it supports (flags: **Semi**, one shot per click, and **Full-Auto**, a held Fire repeats at the cycle time) and is in exactly one of them; the game refuses any mode the weapon does not support. The HK USP, Colt Python, AWP and M3 all support Semi only and start in it, so **holding Fire never repeats a shot, M3 included** (it is still at most one shot per cycle time, and a release and a new press is needed for the next one). The FAMAS G2 supports Semi, Full-Auto and Burst; see below for the mode switch (P12o).

**A reload never cuts a shoot animation short.** A reload can start only after the shoot animation of the last shot has played to its last frame (HK USP 0.37 s, Colt Python 0.74 s, AWP 1.91 s, M3 1.06 s; the length is read from the view model). R pressed earlier is **queued**: no sound, animation or message, the reload starts by itself the moment the animation ends (several presses are one reload; a full magazine or no reserve still does nothing). A new shot moves the queued reload to the end of its own animation; switching weapon (even away and back), dropping, dying or `give` cancels it. A dry click starts no shoot animation, so R right after one reloads at once. The automatic reload of an empty weapon waits for the last-round animation too. Developer logs: `TFANIM shoot`, `TFRELOADQ queued|moved|start|nothing|cancel|auto`. Details: `game\primext\TACTICAL_FORCE.md`.

**Burst, `switch_fire_mode` and the indicator (P12o).** A third mode, **Burst**, fires several rounds per pull (the weapon states how many and the timing), then the trigger latches like Semi; each burst round plays its own animation and sound; a holster, drop, death or empty clip ends the burst. The console command **`switch_fire_mode`** (default key **T**; the spray moved to **J**, existing configs are migrated once, `tf_binds_version`) cycles Semi -> Full-Auto -> Burst among the modes the weapon supports. It works only when the weapon is idle (no reload, burst, deploy, held Fire, pending cycle timer or shoot animation); otherwise it is silently ignored. A switch plays `sound/weapons/select-fire-mode.wav` (nearby players hear it). A row of bullet icons above the ammo panel shows the mode: **1 bullet = Semi, 2 = Full-Auto, 3 = Burst**; each bullet lies horizontally (tip left), is 0.5 x the ammo panel height long, and the row is right-aligned above the panel. No weapon has Burst yet (the FAMAS G2 is a later task). Developer logs: `TFTRIGGER switch|switch-refused`, `TFBURST`, `TFBINDS`. Details: `game\primext\TACTICAL_FORCE.md`.

## AUG A3 (P12r, P15w, P15ca.1)

`weapon_aug` (code `aug-a3`, `give aug-a3`; weapon_aug is the Counter-Strike name, so a CS map's `game_player_equip` key `weapon_aug` gives it) is a Steyr AUG A3 marksman rifle with its integral optic, in the Primary slot (key 1, after the FAMAS). It handles like the CS 1.6 AUG: 30 rounds and a chambered round (a reload with rounds left fills to 30 + 1), 5.56 NATO ammo (a new AUG brings 30 loaded and 90 reserve; the rate of fire is a whole RPM picked once per rifle in 650 to 750, P15x), damage 32 per bullet, CS kick and accuracy (the same cone in both modes), move speed 240. Two firing modes, switched with **T**: **Semi** and **Full-Auto** (the default; 0.0825 s between shots, 0.135 s while zoomed). **Right click** toggles one zoom level (FOV 55, as the CS AUG): the scope overlay with the AUG reticle, the movement blur, the hidden view model and the hidden crosshairs are the AWP's, but a shot does not drop the zoom; a reload, a weapon switch and death do. While not zoomed the dynamic crosshair is shown. The armoury display item 7 (the CS AUG, four of them on `fy_dust_c11`) gives it, starting in Full-Auto. Since P15ca.1 it replaces the AUG A1 (`weapon_auga1`, code `aug-a1`, which no longer exists; a saved loadout that names it loads as the AUG A3), which had replaced the AUG A2 (P15w): the view model is the human's right-handed CS:GO AUG A3 (it carries the P15bu.1 view-model block, fov 74) on the named 11-animation set (idle, idle_empty, draw, draw_initial, draw_empty, shoot, shoot_empty, reload, reload_empty, holster, holster_empty).

Its models are the human's (`TF_SKINS_DIR\build_aug-a3\{v,p}_aug-a3.mdl`, copied to `models\weapons\aug-a3\`), its fire and reload sounds come from a third-party download (`TF_AUGA3_SOUND_DIR`; the fire sound is converted to 16-bit mono), its click and icons from the Counter-Strike install and its reticle from the scopes pack `TF_SCOPE_ADDON_DIR`, all through `scripts\import-dev-assets.bat` (all 12 AUG sound and sprite files or none) and never committed. Details: `game\primext\TACTICAL_FORCE.md`.

## AR-10 (P12s)

`weapon_ar10` (code `ar-10`, `give ar-10`) is a semi-automatic sniper rifle in the Primary slot (key 1, after the AUG A3). It handles like the CS 1.6 SG550: 30 rounds and a chambered round (a reload with rounds left fills to 30 + 1, from empty to 30), 5.56 NATO ammo (a new AR-10 brings 30 loaded and 90 reserve), damage 70 per bullet, 0.25 s between shots, **Semi only** (**T** is refused), move speed 210 (150 zoomed). There is **no crosshair while not zoomed**. **Right click** toggles one zoom level (FOV 40): the AWP-style scope overlay with the AR-10's own reticle, the movement blur, the hidden view model and crosshairs and the zoom click; a shot keeps the zoom, a reload, a weapon switch and death drop it. Spread: very tight right after a rest, wider just after a shot (back to rested within 0.94 s), wide while moving or in the air, plus a little more unscoped. The armoury display item 21 (the ReGameDLL SG550 item) gives it; retail CS maps do not contain it, so test it with `tf_dev_armoury 21`.

Its model and sounds come from the third-party "AR-10 Ultra Pack" (`TF_AR10_ADDON_DIR`, plus the Counter-Strike install and the scopes pack `TF_SCOPE_ADDON_DIR`) through `scripts\import-dev-assets.bat` (all 11 AR-10 files or none) and are never committed. The pack has no draw sound, so the draw is silent (one missing-sound line per map in the developer console). Details: `game\primext\TACTICAL_FORCE.md`.

## HK MP7 (P13b)

`weapon_tmp` (code `tmp`, `give tmp`) is the Counter-Strike TMP, a machine pistol in the Secondary slot (key 2, position 5, after the Five-seveN; P15bn.1: it replaces the pistol and combines with any primary; bots may spawn with it as their secondary, 1 in 4), Semi and Full-Auto (`switch_fire_mode`), born in Full-Auto. 30 rounds plus a chambered round (a reload with a round left gives 31, from empty 30), shooting the 9 mm ammo it shares with the Glock 18 and the MP5 (limit 90: a new TMP brings 30 loaded rounds and 90 in reserve), 0.07 s between shots, damage 20 (17 at 430 units), the CS spread and view kick. It keeps the default sustained-fire accuracy (1 % lost per shot, never below 70 %, back in 1.5 s standing still). It is not suppressed (a normal report, a bright flash, tracers; its shot is the Counter-Strike `mp5-1` sound renamed). Held one-handed like the Counter-Strike TMP, drawn on the back and on the ground, chosen in the loadout, found in the Counter-Strike armoury item 1 (it gives the TMP in Full-Auto) and carried by bots of the sub-machine gunner class (multiplayer only). Its models are the human's own (`build_tmp`, `call :skin tmp`); its sounds and icons come from the installed Counter-Strike through `scripts\import-dev-assets.bat` (7 files, all-or-nothing; the Counter-Strike has no TMP reload sounds, so the MP5's clip and slide sounds play under the TMP names). Details: `game\primext\TACTICAL_FORCE.md`.

`weapon_deagle` (code `deagle`, `give deagle`) is the Counter-Strike Desert Eagle in the Secondary slot (key 2, position 3, after the Glock 18), Semi only (one round per pull, the fire-mode key is refused). 7 rounds plus a chambered round (a reload with a round left gives 8, from empty 7) of a new ammo type, .50 AE (limit 35, a box gives 7; a new Desert Eagle brings 7 loaded rounds and 21 in reserve), 0.225 s between shots, damage 54 (45 at 430 units), a 2 degree view kick per shot and the CS spread (air 1.5, moving 0.25, ducking 0.115, standing 0.13, times 1 minus the accuracy; a shot costs (0.4 minus the time since the last shot) times 0.35, never below 0.55). It keeps the default sustained-fire accuracy (1 % lost per shot, never below 70 %, back in 1.5 s standing still). Held one-handed, lying on the ground with its own model, chosen in the loadout and found in the Counter-Strike armoury item 29; the Colt Python moved to the Tactical Force armoury item 101. Bots keep the HK USP. Its models are the human's own (`build_deagle`, `call :skin deagle`; the v_ model was recompiled so it plays `weapons\deagle_*.wav`); its sounds come from the Desert Eagle download (`TF_DEAGLE_SOUND_DIR`) and the Counter-Strike install through `scripts\import-dev-assets.bat` (13 files, all-or-nothing). Details: `game\primext\TACTICAL_FORCE.md`.

`weapon_galil` (code `galil`, `give galil`) is the Counter-Strike Galil in the Primary slot (key 1, position 18), Semi and Full-Auto (born in Full-Auto, T switches; Semi fires one round per trigger pull at the same cycle; P15ay.4). 35 rounds plus a chambered round (a reload with a round left gives 36, from empty 35) of 5.56 NATO shared with the FAMAS G2, AUG A1, AR-10, SG 552 and M4A1 (limit 180; a new Galil brings 35 loaded rounds and 105 in reserve), 0.0875 s between shots, damage 30 (range modifier 0.98) and the CS spread and recoil. It keeps the default sustained-fire accuracy (1 % lost per round, never below 70 %, back in 1.5 s standing still). Held with the rifle grip, carried on the back, lying on the ground with its own model, chosen in the loadout, carried by rifleman bots and found in the Counter-Strike armoury item 22. Its models are the human's own IWI Galil ACE 23 (`build_galil`, `call :skin galil`; P15br.1, 2026-12-16; the v_ model plays `weapons\galil_*.wav`); its sounds come from the ACE 23 Galil download (`TF_GALIL_SOUND_DIR`; 3 stereo files installed as mono) and the Counter-Strike install through `scripts\import-dev-assets.bat` (7 files, all-or-nothing). Details: `game\primext\TACTICAL_FORCE.md`.

`weapon_ump45` (code `ump-45`, `give ump-45`) is the Counter-Strike UMP45 in the Primary slot (key 1, position 20), Semi and Full-Auto (born in Full-Auto, T switches; Semi fires one round per trigger pull at the same cycle). 25 rounds plus a chambered round (a reload with a round left gives 26, from empty 25) of .45 ACP shared with the HK USP and the MAC-10 (limit 100; a new UMP-45 brings 25 loaded rounds and 75 in reserve), 0.1 s between shots, damage 30 (range modifier 0.82), the CS spread and recoil, about 3.0 kg (136.3 u/s in hand). It keeps the default sustained-fire accuracy (1 % lost per round, never below 70 %, back in 1.5 s standing still). Held with the MP5 grip, carried on the back, lying on the ground with its own model, chosen in the loadout, carried by sub-machine-gunner bots and found in the Counter-Strike armoury item 23. Its models are the human's own (`build_ump45`, `call :skin ump-45 ump45`); its sounds come from the UMP-45 download (`TF_UMP45_SOUND_DIR`) and the Counter-Strike install through `scripts\import-dev-assets.bat` (8 files, all-or-nothing). Details: `game\primext\TACTICAL_FORCE.md`.

`weapon_fiveseven` (code `five-seven`, `give five-seven`) is the FN Five-seveN (Counter-Strike Five-SeveN handling) in the Secondary slot (key 2, position 4), Semi only (one round per trigger pull, T refused). 20 rounds plus a chambered round (a reload with a round left gives 21, from empty 20) of 5.7x28 mm shared with the P90 (limit 100; a new Five-seveN brings 20 loaded rounds and 60 in reserve), 0.15 s between shots, damage 20 (range modifier 0.885), the CS spread and a 2 degree kick per shot, about 0.75 kg (144.7 u/s in hand). It keeps the default sustained-fire accuracy (1 % lost per round, never below 70 %, back in 1.5 s standing still). Held one-handed, lying on the ground with its own model, chosen in the loadout (shown as Five Seven since P15bq.1) and found in the Counter-Strike armoury item 27; bots keep the HK USP and never get it. Its models are the human's own (`build_five-seven`, `call :skin five-seven`); its sounds come from the Five-seveN download (`TF_FIVESEVEN_SOUND_DIR`) and the Counter-Strike install through `scripts\import-dev-assets.bat` (8 files, all-or-nothing). Details: `game\primext\TACTICAL_FORCE.md`.

`weapon_elite` (code `beretta-m9`, `give beretta-m9`; P15ca.8) is the Beretta M9, one 9 mm pistol that keeps the Counter-Strike class name `weapon_elite` (maps and the armoury Elites item give it; it is one gun, not the CS pair), in the Secondary slot (key 2, position 6), Semi only (T refused). 15 rounds plus a chambered round (a reload with a round left gives 16, from empty 15) of 9 mm shared with the Glock 18, MP5 and TMP (limit 90; a new Beretta M9 brings 15 loaded rounds and 90 in reserve), 0.15 s between shots, damage 40 (the CS Elites 36 plus 10 %), range modifier 0.75, the CS Elites spread and a 2 degree kick per shot, about 1.1 kg. It keeps the default sustained-fire accuracy. Held one-handed, lying on the ground with its own model, chosen in the loadout for 2 points and found in the Counter-Strike armoury item 26; bots keep the HK USP and never get it. Its models are the human's own (`build_beretta-m9`, `call :skin beretta-m9`); its sounds come from the Glock sound download (`TF_BERETTAM9_SOUND_DIR`) and the Counter-Strike install through `scripts\import-dev-assets.bat` (9 files, all-or-nothing). Details: `game\primext\TACTICAL_FORCE.md`.

`weapon_p228` (code `p228`, `give p228`; P15ca.13) is the SIG P228, the Counter-Strike class name (maps, `game_player_equip` and the armoury item 28 give it), in the Secondary slot (key 2, position 8), Semi only (T refused). 13 rounds plus a chambered round (a reload with a round left gives 14, from empty 13) of its own .357 SIG ammo (new ammo type, limit 52, `ammo_357sig` boxes of 13; a new P228 brings 13 loaded rounds and 39 in reserve, a loadout spawn fills the reserve to 52), 0.15 s between shots, damage 32 (the CS P228), range modifier 0.8, distance 4096, the CS P228 spread and a 2 degree kick per shot, about 1.0 kg. It keeps the default sustained-fire accuracy. Held one-handed, lying on the ground with its own model, chosen in the loadout for 2 points and found in the Counter-Strike armoury item 28; bots keep the HK USP and never get it. Its models are the human's own (`build_p228`, `call :skin p228`); its 6 sounds are the human's prepared files in `TF_SKINS_DIR\build_p228\sound\weapons\p228` (pinned rows, a second exception to "models only"; `copy_sounds.py` is never run) and the rest comes from the Counter-Strike install through `scripts\import-dev-assets.bat` (13 files, all-or-nothing). Its HUD select icon is the Counter-Strike P228 cell, the same one the Beretta M9 shows (one secondary at a time). Details: `game\primext\TACTICAL_FORCE.md`.

Team choice (P15ca.16): Create server and Join server have a "Team" drop-down (Auto, Rebel, Special Force; Create: Default and Team Deathmatch, Join: a selected team game) remembered for both screens and sent as the hidden user-info key `_tfteam`; a human spawns on his chosen team on every map (Auto balances as before). A human who has a team cannot change it in game (`jointeam` is refused; test build `tf_dev_team_change 1` lifts it), and a fill-bot removed for a joining human comes from the team with more players. Details: `game\primext\TACTICAL_FORCE.md`.
**Killcam (P15ca.14).** When another player or a bot kills you in multiplayer you see your own death for 1.5 s, then a replay of the last 5 seconds through your killer's eyes (his view model, his shots, the players he could see; nothing else is sent to you while it plays). Press Space to skip it. The kill that ends a round or a match is replayed to everyone on the server, and the next round (or the end-of-match screen) waits for it. `tf_killcam 0` on the server turns both off. Details: `game\primext\TACTICAL_FORCE.md`.

`weapon_mp7` (code `mp7`, `give mp7`) is a suppressed submachine gun in the Primary slot (key 1, after the AR-10). It handles like the CS 1.6 MP5 Navy: 30 rounds and a chambered round (a reload with rounds left fills to 30 + 1, from empty to 30), 4.6x30mm ammo (a new MP7 brings 30 loaded and 90 reserve, carry limit 120), damage 26 per bullet (range modifier 0.84), 0.075 s between shots, **Semi and Full-Auto** (born in Full-Auto, **T** switches), move speed 250, no tracer and no muzzle light (suppressed). The armoury display **item 0** (the CS MP5 Navy, also an `armoury_entity` with no `item` key) gives it.

Its model and reload sounds come from the third-party "HK MP-7 PDW" download (`TF_MP7_ADDON_DIR`, plus the Counter-Strike install) through `scripts\import-dev-assets.bat` (all 13 MP7 files or none) and are never committed. Details: `game\primext\TACTICAL_FORCE.md`.

## FN P90 (P13c)

`weapon_p90` (code `p-90`, `give p-90`) is a submachine gun in the Primary slot (key 1, after the MP7). It handles like the CS 1.6 P90: 50 rounds and a chambered round (a reload with rounds left fills to 50 + 1, from empty to 50), 5.7x28mm ammo (a new P90 brings 50 loaded and 100 reserve, carry limit 100), damage 21 per bullet (range modifier 0.885), 0.066 s between shots, **Semi and Full-Auto** (born in Full-Auto, **T** switches), move speed 245, tracer and muzzle flash. The armoury display **item 2** (the CS P90) gives it.

Its model and sounds come from the third-party "Short Fuse's P90" download (`TF_P90_ADDON_DIR`, plus the Counter-Strike install) through `scripts\import-dev-assets.bat` (all 14 P90 files or none; since P15aj the files are named `p-90`, the fire sound is `sound\weapons\p-90\p-90.wav`, and the v_ model is the human's `build_p90\v_p90.mdl` on the named 11-animation set, installed as `models\weapons\p-90\v_p-90.mdl`) and are never committed. Details: `game\primext\TACTICAL_FORCE.md`.

## Dragunov (P13d)

`weapon_dragunov` (code `dragunov`, `give dragunov`) is a semi-automatic sniper rifle in the Primary slot (key 1, after the P90). It hits like the CS 1.6 G3SG1: damage 80 (range modifier 0.98), 10 rounds and a chambered round (a reload with rounds left fills to 10 + 1, from empty to 10), 7.62 NATO ammo (a new Dragunov brings 10 loaded and 30 reserve, carry limit 90), 0.25 s between shots, **Semi only**, move speed 129.9 u/s (90.6 zoomed). **No crosshair while not zoomed**; **right click** toggles one zoom level (FOV 40) with the scope overlay and the zoom click; a shot keeps the zoom, a reload, a weapon switch and death drop it. It never keeps its accuracy under sustained fire: each shot costs 5 %, down to a **65 %** floor, and standing still recovers it in 1.5 s (1.2 s crouched). The armoury display **item 9** (the CS G3SG1) gives it; `fy_dust_c11` has none, so test it with `tf_dev_armoury 9`.

Since P15ar its v_ model is the human's right-handed model (`build_dragunov`, installed by `call :skin dragunov`) on the named 11-animation set. Its p_ model, sounds and icons come from the third-party Dragunov download (`TF_DRAGUNOV_ADDON_DIR`, plus the Counter-Strike install and the scopes pack `TF_SCOPE_ADDON_DIR`) through `scripts\import-dev-assets.bat` (all 16 Dragunov files or none) and is never committed. Details: `game\primext\TACTICAL_FORCE.md`.

## Counter-Strike weapon displays (`armoury_entity`, P12e)

On Counter-Strike maps the weapon displays (`armoury_entity`) give Tactical Force weapons when you walk over them: item 7 gives the AUG A3, 8 the Scout, 10 the AWP, 3 the MAC-10, 4 the AK-47, 5 the SG 552, 6 the M4A1, 11 the M3, 12 the XM1014, 20 the FAMAS G2, 21 the AR-10, 22 the Galil, 23 the UMP-45, 24 the Glock 18, 25 the HK USP, 26 the Beretta M9, 27 the Five-seveN, 28 the P228 and 29 the Desert Eagle, each as a new weapon, and the Tactical Force item 101 gives the Colt Python (full magazine plus its reserve: USP 100, Desert Eagle 21, Five-seveN 60, Beretta M9 90, P228 39, Galil 105, UMP-45 75, Colt Python 30, AWP 30, M3 32, FAMAS 90, AUG 90, AR-10 90, AK-47 90, MAC-10 90, never above the carry limit). A different weapon already in that slot refuses the pick-up and the display stays; the same weapon gives ammo only. Each display holds exactly one pick-up (the map's `count` key is ignored). **Firing mode (P12p):** a weapon taken new from a display starts in Full-Auto if it supports it, otherwise Semi (a take that only gives ammo changes nothing); `give`, the spawn loadout and map weapons keep the weapon's own default. Displays with any other item are removed when the map loads, with one console line (on `fy_dust_c11`: 16 of 64 remain, among them the 4 AUG ones since P12r). An empty display comes back only when the map restarts in multiplayer, never in single-player. Details: `game\primext\TACTICAL_FORCE.md`.

## HK USP and the .45 ACP ammo (P11c)

The player spawns with the HK USP (Secondary slot, key 2): 12 rounds loaded and 100 in reserve, in single-player and
multiplayer (a fresh weapon holds 12; a reload with a round still loaded gives 12 + 1 = 13 because of the chambered round, a
deliberate Tactical Force deviation from CS 1.6; a reload from empty gives 12). It behaves like the Counter-Strike 1.6 unsilenced USP: strictly semi-automatic (one shot per press, at
most one every 0.15 s), 12-round magazine, reload 2.7 s, damage 34 falling off 0.79x per 500 units (head x4, stomach
x1.25, legs x0.75 on players), a 2 degree view kick per shot, no secondary fire. Ammo is the data-driven `.45 ACP`
type (max 100, `ammo_45acp` pickup gives 12 and stays on the ground when you are full). Details and the code layout:
`game\primext\TACTICAL_FORCE.md`.

**Weapon animation set and right-handed models (P15p).** No view model is mirrored any more: every `v_` model is drawn as authored (right-handed). The HK USP is the first weapon moved to the human's new models and to the common 11-animation set (idle, idle_empty, draw, draw_initial, draw_empty, shoot, shoot_empty, reload, reload_empty, holster, holster_empty): the first time a USP is drawn (a new weapon: the spawn loadout, a give; a dropped USP that was already drawn does not play it again when picked up) it plays the initial draw, an empty USP shows its empty slide (the last shot plays `shoot_empty`, then `idle_empty`), reloads play `reload` or `reload_empty`, and switching to another weapon plays the holster first. Draw, reload and holster times come from the model (draw 0.57 s, first draw 1.03 s, reload 1.88 s and 2.67 s from empty, holster 0.43 s). The other weapons keep their models, animations and instant switch, but now look left-handed until their new models arrive. The new USP models are copied by `scripts\import-dev-assets.bat` from the skins folder (`TF_SKINS_DIR`) and are never committed. Details: `game\primext\TACTICAL_FORCE.md`.

**Create server (P15bs.1, P15bs.2).** Multiplayer > Create server asks for the game play first (Default, Team Deathmatch, Free For All), then lists only the maps of that game play by name. Default is the round play: the server detects the mission from the map prefix (`de_` bomb defuse, `as_` VIP assassination, `cs_` / `fy_` / `aim_` team rounds), and its list holds those maps only; Team Deathmatch and Free For All list every map. Default has a Round time field (`m:ss`, 1:00 to 9:00, default 2:30) and the Rounds (best of N) row; Team Deathmatch and Free For All have a kill limit (TDM 50 / 100 / 150, FFA 15 / 30 / 60) and a time limit (10 / 15 / 30 min). "Fill with bots" (off by default) and a Bot difficulty list fill the free slots up to Players, one slot kept free. With Fill with bots on, "Auto kick bot when real player joins" (checked by default, server setting `tf_bot_auto_kick`) decides whether a joining real player makes a bot leave; unchecked, no bot is ever kicked for a human and a full server refuses the next one. Every choice except the password is remembered. Details: `game\primext\TACTICAL_FORCE.md`.

**Test map `fy_dust_c11`.** A Counter-Strike map (long sight lines, for testing the AWP). `scripts\import-dev-assets.bat` copies `fy_dust_c11.bsp` (looked for in `TF_MAP_FY_DUST_DIR`, default `%USERPROFILE%\Downloads\fy_dust_c11`), `cs_dust.wad` and the six `blue` sky images (from `CS_ROOT\cstrike`) into the dev install, hash-checked; then `scripts\run.bat x64 +map fy_dust_c11` (add `+maxplayers 4` for a listen server). CS-only entities (`armoury_entity`, `info_map_parameters`) are ignored. Nothing is committed (git-ignored); without the import `run.bat` prints a note.

**Dev assets.** The USP's models, sounds and HUD sprites come from a downloaded add-on and a Counter-Strike install.
They are never committed. `scripts\import-dev-assets.bat [x64]` copies 282 files (the USP, the Colt Python, the Glock 18, the SG 552 sounds and icons, the M4A1 sounds and icons (P15ao: `TF_M4A1_SOUND_DIR`), the Scout sounds, icons and reticle (P15ap: `TF_SCOUT_SOUND_DIR`), the AK-47, the MAC-10, the C4 (P15d: `TF_C4_ADDON_DIR`, the models and click from the "this_cannot_be_god_until_you_relea" pack, the other sounds and HUD sprites from the Counter-Strike install), the AWP, the M3, the XM1014, the FAMAS G2, the AUG A3 sounds and icons, the AR-10, the HK MP7, the FN P90, the Dragunov, the Counter-Strike player models `terror.mdl` (Rebel) and `sas.mdl` (Special Force), the switch sound, the bomb-planted notification image `gfx\iconsomb_notification.tga` (P15g: `TF_TFM_TGA_DIR`), the 16 kill mark images `gfx\icons\killmarks\*.tga` (P15ca.6: the plugin's `KILL_MARK\NORMAL` set from `TF_TFM_TGA_DIR`, all or nothing) and their ammo, plus the test maps `fy_dust_c11`, `de_dust2_cz` with its SyPB waypoint file `maps\de_dust2_cz.pwf` and `as_oilrig` (P15ba.1, the Condition Zero VIP map: 10 files from `TF_CZ_ROOT`, its waypoint `maps\as_oilrig.pwf` from `TF_NAV_WAYPOINT_DIR` and the VIP player model `models\player\vip\vip.mdl`; `as_` maps play VIP-assassination team rounds in multiplayer) and the Counter-Strike `decals.wad`, which replaces the Half-Life one on every map) into `dist\x64\tactical-force`, renamed
to the weapon-code convention (`models\weapons\hk-usp\v_hk-usp.mdl` ...), only if each file's SHA-256 matches the pinned
value; it never writes to the source folders. `scripts\build-game.bat` runs it at the end and only prints
`WARNING: dev assets not imported` on failure; `scripts\run.bat` warns when `v_hk-usp.mdl` is missing. Without the assets
the game still starts and runs, but the USP is invisible and silent. Exit codes: 0 all copied, 6 a hash mismatch (that
file is skipped), 7 a source file is missing.

## Accuracy (bullet spread)

Bullet spread reacts to movement, being airborne, crouching and sustained fire, with the same values in
single-player and multiplayer. The model has three archetypes, each taken from Counter-Strike 1.6: pistol
(accuracy window), rifle/SMG (shots fired) and fixed cone. The only weapon with a profile is the HK USP (pistol:
standing 0.0080 at rest up to 0.0400 in sustained fire, ducking x0.8, moving 0.0180, airborne 0.0960, back to rest
1.46 s after the last shot). The CS Glock-18, Desert Eagle, MP5 Navy and M3 numbers live only in the dev self-test, as
test fixtures that exercise all three archetypes. View punch is unchanged. Client prediction uses the same shared
code as the server.

Tester cvars: `tf_spread_debug 1` (client) draws the current spread readout at the top right (`[predicted]` or
`[server]` with `cl_lw 0`) and logs one `TFSPREAD client ...` console line per predicted shot; `tf_spread_log 1`
(server) logs `TFSPREAD server ...` per counted shot and per reset. Shot-group method: `sv_cheats 1`, `sv_aim 0`,
`tf_spread_log 1`, stand 256 units from a flat wall, compare the RMS and maximum of `(dx, dy)` from the log per
`tier` (`stand`, `duck`, `walk`, `move`, `air`). A dev build (`-DTF_DEV_TESTS`) also has `tf_accuracy_selftest`.

Adding a weapon's accuracy profile: profiles are data, not code paths. In
`game\primext\game_shared\weapons\tf_accuracy.cpp` add one `constexpr Profile` (archetype `Pistol` = Glock/Desert
Eagle formula, `Shots` = MP5/rifle formula, `Fixed` = constant cone; tiers air/moving/ducking/standing, accuracy
range, window and rate or shots divisor/base/max/decay) and one row in `kRegistry` (weapon id plus profile, plus
the weapon's header include). In the weapon's fire code call `ConsumeShotSpread( tf_accuracy::FireMode::Primary )`
(after the empty, underwater and clip checks) and pass the result to `FireBullets`, then `NoteShotResult( dir )`.
The model, networking, prediction, the `tf_spread_debug` readout and the P10b crosshair need no change. A
documentation-only M1911 (Pistol) and M4A1-like (Shots) example is in the comment at the top of `tf_accuracy.h`.

## Crosshair

The stock Half-Life crosshair is replaced by three CS-style crosshairs driven by the real bullet spread (see
Accuracy): style 0 = four lines, 1 = lines + centre dot, 2 = circle + centre dot. The circle radius is the spread in
pixels (exact up to the CS maximum, 15 units of a 480-line screen, about 34 px at 1080p); the lines approximate it
with CS-like movement factors, decay and shot fade, and are capped at the same CS maximum. Weapons without an
accuracy profile react to movement only. The stock zoom crosshair is shown only while zoomed. It is hidden with
`crosshair 0`, when dead, observing, at intermission, with the HUD hidden (`hud_draw 0`), or with no weapon.
A new weapon needs no crosshair code: it uses its accuracy profile.

Console variables (client side, saved in `config.cfg`; a server cannot change them; invalid values are clamped):

| Cvar | Default | Range | Meaning |
|---|---|---|---|
| `tf_crosshair_style` | 0 | 0..2 | 0 lines, 1 lines + dot, 2 circle + dot |
| `tf_crosshair_size` | 5 | 1..40 | line length, 480-line units |
| `tf_crosshair_thickness` | 1 | 0.5..10 | line and ring thickness, 480-line units |
| `tf_crosshair_gap` | 0 | -4..20 | extra gap, added after the CS cap |
| `tf_crosshair_color` | `50 250 50` | 0..255 x3 | colour |
| `tf_crosshair_alpha` | 130 | 25..255 | real transparency of every part (lines, dot, ring, outline); the fire dip lowers it to 60 % |
| `tf_crosshair_outline` | 0 | 0/1 | black outline |
| `tf_crosshair_dot` | 2 | 0.5..8 | dot diameter (styles 1 and 2) |
| `tf_crosshair_dynamic` | 1 | 0/1 | 0 keeps the resting size (display only) |

Test aids: `tf_spread_debug 1` logs one `TFCROSS shot` line per shot (`circle_tan` is the circle drawn before the
shot, in spread units, to compare with the logged `dx`, `dy`); `tf_spread_debug 2` also logs visibility changes. A dev
build (`-DTF_DEV_TESTS`) has `tf_crosshair_selftest` and `tf_test_profile <weaponId> <sourceWeaponId|clear>`.

## Dev install clean-up (P11k, P11l: a minimal valve folder)

The Half-Life files in `%HL_ROOT%\valve` (default `D:\Games`) that the mod no longer uses can be moved out of the way with
`scripts\clean-hl-dev-install.bat`. It treats `valve` as the mod's base only: stock Half-Life started from the same folder would miss
its weapons, NPCs and sounds. It finds the files in `models`, `sound` and `sprites` that nothing references any more (live game code, the
engine, the menu, the mod's text files, HUD lists, sentences that code or maps play, sounds baked into models that stay, the maps played and
the dev-asset import) and tags each with the **groups** that would need it (`scripts\assets\hl-asset-scope.txt`):

| Group | What | Comes back with |
|---|---|---|
| `weapons` | Half-Life weapon, ammo and HEV models, sounds, HUD lists, and the weapon box model | the files only |
| `grenades` | grenade, snark and tripmine models and sounds | files + `+tf_hl_allow grenades` |
| `items` | Half-Life pick-up models and sounds | files + `+tf_hl_allow items` |
| `npcs` | Half-Life monsters, their models, sprites and sound folders | files + `+tf_hl_allow npcs` |
| `voice` | the campaign announcer words and the HEV voice (`vox`, `fvox`, `holo`, `tride`) | files + `+tf_hl_allow voice` |
| `world` | unused props, gibs, effect sprites, ambient, door, button and debris sounds | the files only |

The game filters Half-Life NPCs, items, grenades and the announcer at spawn (maps that place them load without them; the map summary line
counts each kind), so nothing precaches the removed files. The weapon box has no model of its own: a dropped weapon shows its own world model.
Never touched: `gfx`, `resource`, the WADs, `maps`, `sound\common`, `sound\player`, `sound\UI`, and the mod's own folder.

1. `scripts\clean-hl-dev-install.bat --list` prints the files that would move (with their groups and sizes), the in-scope files that stay with
   the reason, a **summary by group**, a total and a `confirm token`. It changes nothing. It refuses (exit 6) if game code it treats as unused
   could still create an entity that is not filtered.
2. **Confirmation gate:** read the list. Only after you have confirmed that exact list, set `TF_CLEAN_CONFIRM` to the token and run
   `scripts\clean-hl-dev-install.bat --apply`. A changed install, code or kept group changes the token, so a stale confirmation is refused
   (exit 8). No agent runs `--apply` without your explicit confirmation.
3. `--apply` MOVES the files to `TF_HL_QUARANTINE_DIR` (default `.tools\hl-quarantine`, outside `HL_ROOT`) and writes `manifest-<time>.txt`
   (path, size, SHA-256, groups). Nothing is deleted; emptying the quarantine is your own step.
4. `--restore <manifest>` puts every file of one manifest back (same path, checked SHA-256) and refuses to overwrite a different file.
5. **Bring one group back:** `--restore-group <group>` restores that group from every manifest (byte for byte, no token needed), marks it
   *kept* so the next list does not propose it again, and prints what to do next. For `npcs`, `items`, `grenades` and `voice` also start
   the game with the setting, set before the map loads: `scripts\run.bat x64 +tf_hl_allow npcs +map <map>` (`all` or several names, for
   example `npcs,items`). Restore the files first: without them the game asks for missing files. `--unkeep-group <group>` clears the mark; the
   next `--list` then proposes that group again, behind the same confirmation.

Tests run against throw-away folders only: `python -I -m unittest discover -s scripts\assets\tests`.

## Black Ops NPCs (P14c)

Since P15a no NPC spawns by itself and none is ever placed on a player spawn point; a Black Ops soldier (the Opposing Force Male Assassin, bare-handed, holding a random SMG or sniper p_ model) appears only where a map places one, or in the test build through `tf_dev_npc_spawn` (in front of you; the old name `tf_npc_spawn` was removed in P15n). On a map that has waypoints (`de_dust2_cz`) they walk the map along the waypoints (walk and run only: they never jump or swim) and drop their weapon when they die. P14d: they see and hear you, chase along the waypoints, stop to fire their gun in bursts (SMG) or single shots (sniper rifle) with the weapon's own accuracy (the sustained-fire rule included), reload, search for a lost target and then patrol again; NPCs of the same team never fight each other. Server settings (both builds): `tf_npc` (1), `tf_npc_reaction` (1.0, 0.25 to 4: scales their reaction time). The test build adds `tf_dev_npc_spawn [count] [weapon-code] [side] [team=n] [min=percent] [max=percent] [reserve=n] [dist=u]`, `tf_npc_killall`, `tf_npc_info`, `tf_npc_attack` (0 = they only patrol), `tf_npc_patrol_run` (1 = patrol at the run speed), `tf_npc_goto [index|nearest]` (puts you next to an NPC, looking at it), `tf_npc_debug` and the client `tf_npc_selftest`. To watch one up close: `sv_cheats 1`, `tf_npc_attack 0`, `tf_npc_patrol_run 1`, `tf_npc_info`, `tf_npc_goto nearest` (or a listed index). The model comes from a third-party download (`TF_BLACKOPS_MODEL_DIR`) through `scripts\import-dev-assets.bat` and is never committed; without it no NPC spawns and `run.bat` notes it. The player's top speed is now 225 minus a weight penalty per weapon (5.714 u/s per kg; the AWP 7 kg gives 185). Details: `game\primext\TACTICAL_FORCE.md`.

## Environment Variables

| Name | Purpose | Required | Default | Example |
|---|---|---|---|---|
| `HL_ROOT` | Folder containing the Half-Life `valve` directory (`run.bat`; `import-dev-assets.bat` also reads `valve\models` for the ammo model, falling back to `CS_ROOT\valve\models`) | optional | `D:\Games` | `D:\Games` |
| `TF_SKINS_DIR` | The human's re-authored right-handed weapon models: `build_<code>\v_<code>.mdl` and `p_<code>.mdl` (P15p; today `build_hk-usp`); read by `import-dev-assets.bat`, which copies exactly those two files per weapon over the install's models with no hash pin (a re-run picks up an updated model; a missing folder or file prints a `SKIP skin` line, the old model stays). `raw\` only through `:skinsound` lines, never `.bak` or `output\`; also the pinned P228 sounds in `build_p228\sound\weapons\p228` (P15ca.13); read-only for us | optional | `D:\big-projects\tactical-force\skins` | `D:\big-projects\tactical-force\skins` |
| `TF_USP_ADDON_DIR` | The downloaded HK USP add-on's `czero_addon` folder (unsilenced version), read by `import-dev-assets.bat` | optional | `%USERPROFILE%\Downloads\01_usp_compact\czero_addon` | `D:\assets\01_usp_compact\czero_addon` |
| `TF_COLT_ADDON_DIR` | The downloaded Colt Python add-on's `cstrike` folder, read by `import-dev-assets.bat` | optional | `%USERPROFILE%\Downloads\colt_python_-_updated_2\Colt Python .357\cstrike` | `D:\assets\colt-python\cstrike` |
| `TF_AWP_ADDON_DIR` | The downloaded AWP add-on folder (holds `models` and `sound`), read by `import-dev-assets.bat` | optional | `%USERPROFILE%\Downloads\cso2_awp_on_unkn0wn_animation` | `D:\assets\awp` |
| `TF_SCOPE_ADDON_DIR` | The `1main\sprites` folder of the third-party "High resolution scopes" pack (holds `scope_awp.spr`, the scope reticle), read by `import-dev-assets.bat` | optional | `%USERPROFILE%\Downloads\high_resolution_scopes_f1905\High resolution scopes\1main\sprites` | `D:\assets\scopes\1main\sprites` |
| `TF_M3_ADDON_DIR` | The downloaded M3 (Benelli Super 90) folder (holds `v_m3.mdl`, `p_m3.mdl` and `sounds`), read by `import-dev-assets.bat`; any missing or different file skips the whole M3 block | optional | `%USERPROFILE%\Downloads\benelli_super_90` | `D:\assets\m3` |
| `TF_FAMAS_ADDON_DIR` | The downloaded FAMAS G2 folder (holds `v_famas.mdl`, `p_famas.mdl` and `sound`), read by `import-dev-assets.bat`; any missing or different file skips the whole FAMAS block (13 files) | optional | `%USERPROFILE%\Downloads\famasrel` | `D:\assets\famas` |
| `TF_AUGA3_SOUND_DIR` | The AUG A3 download's `sound\weapons\aug` folder (holds `aug-1.wav` and the six `aug_*.wav`; P15ca.1, replaces `TF_AUGA1_SOUND_DIR`), read by `import-dev-assets.bat`; any missing or different AUG source skips the whole AUG block (12 files) | optional | `%USERPROFILE%\Downloads\csgo_aug\GO_AUG\cstrike\sound\weapons\aug` | `D:\assets\csgo_aug\sound\weapons\aug` |
| `TF_AR10_ADDON_DIR` | The downloaded AR-10 Ultra Pack `cstrike` folder (holds `models` and `sound\weapons`), read by `import-dev-assets.bat`; any missing or different AR-10 source skips the whole AR-10 block (11 files) | optional | `%USERPROFILE%\Downloads\ar_-10_ultra_pack\AR -10 Ultra Pack\cstrike` | `D:\assets\ar10\cstrike` |
| `TF_MP7_ADDON_DIR` | The downloaded HK MP7 folder (holds `models` and `sound`), read by `import-dev-assets.bat`; any missing or different MP7 source skips the whole MP7 block (13 files) | optional | `%USERPROFILE%\Downloads\cz_mp5_darkelfas_navy_seal_tactica\[CZ MP5] DarkElfa's Navy Seal Tactical HK MP-7 PDW` | `D:\assets\mp7` |
| `TF_P90_ADDON_DIR` | The downloaded FN P90 folder (holds `models` and `sound\weapons`), read by `import-dev-assets.bat`; any missing or different P90 source skips the whole P90 block (14 files) | optional | `%USERPROFILE%\Downloads\short_fuse_s_p90_on_iiopn_anims` | `D:\assets\p90` |
| `TF_DRAGUNOV_ADDON_DIR` | The downloaded Dragunov `DRAGUNOV` folder (holds `Model-1` and `Sounds`), read by `import-dev-assets.bat`; any missing or different Dragunov source skips the whole Dragunov block (15 files) | optional | `%USERPROFILE%\Downloads\_3860-\DRAGUNOV` | `D:\assets\DRAGUNOV` |
| `TF_GLOCK18_SOUND_DIR` | The CSO2 Glock download's `sound\weapons\glock` folder, read by `import-dev-assets.bat`; any missing or different source skips the whole Glock 18 block (8 files) | optional | `%USERPROFILE%\Downloads\cso2_glock_v1\sound\weapons\glock` | `D:\assets\cso2_glock_v1\sound\weapons\glock` |
| `TF_M4A1_SOUND_DIR` | The M4A1 sound pack's `sound\weapons` folder (holds `m4a1_unsil-1.wav` and `m4a1\m4a1_*.wav`; the pack the human's v_ model came from; read as data only), read by `import-dev-assets.bat`; any missing or different M4A1 source skips the whole M4A1 block (10 files) | optional | `%USERPROFILE%\Downloads\_3895-\sound\weapons` | `D:\assets\_3895-\sound\weapons` |
| `TF_SCOUT_SOUND_DIR` | The Scout sound pack's `sound\weapons` folder (holds `scout_fire-1.wav` and `scout_*.wav`; the pack the human named, "By: Ritual Ent., Ja_To_On_098/Ja_Exe/Gaben_WT", no licence: personal dev install only; read as data only), read by `import-dev-assets.bat`; any missing or different Scout source skips the whole Scout block (12 files) | optional | `%USERPROFILE%\Downloads\scoutnew11\V_models\czero_addon\sound\weapons` | `D:\assets\scoutnew11\V_models\czero_addon\sound\weapons` |
| `TF_UMP45_SOUND_DIR` | The UMP-45 sound download's `sound\weapons\ump45` folder (holds `ump45-1.wav`, `ump45_clipout.wav`, `ump45_clipin.wav`, `ump45_boltpull.wav`, `ump45_boltslap.wav`; P15bf.1), read as data only by `import-dev-assets.bat`; any missing or different file skips the whole UMP-45 block with one line | optional | `%USERPROFILE%\Downloads\acogump\sound\weapons\ump45` | `D:\downloads\acogump\sound\weapons\ump45` |
| `TF_GALIL_SOUND_DIR` | The ACE 23 Galil download's `sound\weapons\galil` folder (holds `galil-1.wav`, `Boltpull.wav`, `Clipout.wav`, `Clipin.wav`; P15br.1, supersedes the P15ay.2 download), read as data only by `import-dev-assets.bat`; any missing or different file skips the whole Galil block with one line | optional | `%USERPROFILE%\Downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil` | `D:\downloads\ace23-galil_mrdfps\custom\Galil\sound\weapons\galil` |
| `TF_FIVESEVEN_SOUND_DIR` | The Five-seveN sound download's `sound\weapons\fiveseven` folder (holds `fiveseven-1.wav`, `fiveseven_magout.wav`, `fiveseven_magin.wav`, `fiveseven_maghit.wav`, `fiveseven_sliderelease.wav`; P15bl.1), read as data only by `import-dev-assets.bat`; any missing or different file skips the whole Five-seveN block with one line | optional | `%USERPROFILE%\Downloads\cso2_fiveseven\cso2_fiveseven\sound\weapons\fiveseven` | `D:\downloads\cso2_fiveseven\sound\weapons\fiveseven` |
| `TF_BERETTAM9_SOUND_DIR` | The Glock sound download's `sound\weapons\glock` folder used for the Beretta M9 (holds `glock18-1.wav`, `magin.wav`, `magout.wav`, `slideback.wav`, `slideforward.wav`, `sliderelease.wav`; P15ca.8), read as data only by `import-dev-assets.bat`; any missing or different file skips the whole Beretta M9 block with one line | optional | `%USERPROFILE%\Downloads\335_glock_2\sound\weapons\glock` | `D:\downloads\335_glock_2\sound\weapons\glock` |
| `TF_DEAGLE_SOUND_DIR` | The Desert Eagle sound download's `sound\weapons` folder (holds `deagle-1.wav`, `Draw.wav`, `slideforward.wav`, `clipout.wav`, `Clipthrow.wav`, `clipin.wav`; P15ay.1), read as data only by `import-dev-assets.bat`; any missing or different file skips the whole Desert Eagle block with one line | optional | `%USERPROFILE%\Downloads\mills_deagle_iiopn_anims\sound\weapons` | `D:\downloads\mills_deagle\sound\weapons` |
| `TF_AK47_ADDON_DIR` | The downloaded AK-47 folder (`Avto_Kalash_47`, holds `models\v_ak47.mdl` and `p_ak47.mdl`; the pack has no sounds, those come from `CS_ROOT`), read by `import-dev-assets.bat`; any missing or different AK-47 source skips the whole AK-47 block (13 files) | optional | `%USERPROFILE%\Downloads\avto_kalash_47\Avto_Kalash_47` | `D:\assets\avto_kalash_47\Avto_Kalash_47` |
| `TF_MAC10_ADDON_DIR` | The downloaded MAC-10 `normal-sling\V_models` folder (holds `1_CSCZ\czero_addon\models` and `SOUNDS\czero_addon\sound\weapons`; the trigger click, icons and shell come from `CS_ROOT`), read by `import-dev-assets.bat`; any missing or different MAC-10 source skips the whole MAC-10 block (11 files) | optional | `%USERPROFILE%\Downloads\m10new2\normal-sling\V_models` | `D:\assets\m10new2\normal-sling\V_models` |
| `TF_XM1014_ADDON_DIR` | The downloaded XM1014 folder (holds `models` and `sound\weapons`), read by `import-dev-assets.bat`; any missing or different XM1014 source skips the whole XM1014 block (9 files) | optional | `%USERPROFILE%\Downloads\xm1014_iiopn_xaxaxaxa` | `D:\assets\xm1014_iiopn_xaxaxaxa` |
| `TF_MP7_SOUND_DIR` | The Counter Strike RED `cstrike\sound\weapons\TFM_WPN` folder (holds `MP7-1.wav`, the MP7 fire sound), read by `import-dev-assets.bat`; part of the all-or-nothing MP7 block | optional | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound\weapons\TFM_WPN` | `D:\assets\TFM_WPN` |
| `TF_PLAYER_MODEL_DIR` | The folder holding `terror.mdl`, the Counter-Strike player model (P12z), read by `import-dev-assets.bat`, which installs it as `models\player\terror\terror.mdl` (the SHA-256 must match the pin, otherwise the file is skipped); without it the game falls back to `models\player.mdl` | optional | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\terror` | `D:\cs\cstrike\models\player\terror` |
| `TF_HOSTAGE_EP1_DIR` | Folder of the Half-Life 2 EP1 hostage models (`hostageA.mdl`, `hostageC.mdl`), installed as the coward hostage models | optional | `%USERPROFILE%\Downloads\hostages_ep1_ca\hostages` | `D:ssets\hostages_ep1_ca\hostages` |
| `TF_HOSTAGE_CSO_DIR` | Folder of the CSO hostage models (`hostageA.mdl` mechanic, `hostageB.mdl` salesman), installed as the brave and neutral hostage models | optional | `%USERPROFILE%\Downloads\cso_hostages_cz\models` | `D:ssets\cso_hostages_cz\models` |
| `TF_PLAYER_MODEL_SAS_DIR` | The folder holding `sas.mdl`, the Counter-Strike player model (P15c, the Special Force model of the bomb defuse mode; `sasT.mdl` is not needed), read by `import-dev-assets.bat`, which installs it as `models\player\sas\sas.mdl` (the SHA-256 must match the pin, otherwise the file is skipped); without it the game falls back to `terror.mdl` (Special Force then uses the terror model) | optional | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\sas` | `D:\cs\cstrike\models\player\sas` |
| `TF_FIREMODE_SOUND_DIR` | The folder holding `Hecate_boltup.wav` (the fire-mode switch click, P12o), read by `import-dev-assets.bat`, which installs a repaired copy (the file declares a data chunk 77 bytes longer than it is) as `sound\weapons\select-fire-mode.wav` after checking both hashes | optional | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound` | `D:\assets\cs\sound` |
| `TF_HL_QUARANTINE_DIR` | Where `clean-hl-dev-install.bat --apply` moves files (must not be inside `HL_ROOT`) | optional | `.toolshl-quarantine` | `D:ackuphl-quarantine` |
| `TF_CLEAN_CONFIRM` | The confirmation token printed by `clean-hl-dev-install.bat --list`; needed for `--apply` only, set after the human confirmed the list | required for `--apply` | none | the 64-hex token |
| `CS_ROOT` | A Counter-Strike install (its `cstrike` folder is read), used by `import-dev-assets.bat` | optional | `C:\Games\Counter-Strike Half-Life Edition` | `D:\Games\CS16` |
| `TF_MAP_FY_DUST_DIR` | The folder holding the downloaded `fy_dust_c11.bsp`, read by `import-dev-assets.bat` | optional | `%USERPROFILE%\Downloads\fy_dust_c11` | `D:\assets\maps\fy_dust_c11` |
| `TF_MAP_DUST2CZ_DIR` | The Counter Strike RED `cstrike` folder holding `maps\de_dust2_cz.bsp`, the WADs, `gfx\env` and `models\props`, read by `import-dev-assets.bat` | optional | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike` | `D:\cs-red\cstrike` |
| `TF_SYPB_WAYPOINT_DIR` | The folder holding the downloaded SyPB `.pwf` waypoint files of the Condition Zero maps (P15by.1), read by `import-dev-assets.bat` (`cz_maps.py install`); each file is SHA-256 checked against `scripts\assets\cz-maps.tsv`; a missing file skips that map and names the one `cz_maps.py fetch` command that downloads them | optional | `%USERPROFILE%\Downloads\SyPB_Waypoint` | `D:\dl\sypb` |
| `TF_CZ_ROOT` | A Condition Zero install (its `cstrike` folder holds `maps\as_oilrig.bsp`, `tswad.wad`, `gfx\env\blue*.tga`, `models\orange.mdl`, `models\orangeT.mdl` and the VIP player model `models\player\vip\vip.mdl`; P15ba.1), read by `import-dev-assets.bat`; any missing or different as_oilrig map source skips the whole as_oilrig map unit (10 files), the VIP model is its own row | optional | `C:\Games\Counter-Strike Condition Zero` | `E:\Games\CZ` |
| `TF_CSDM_SPAWNS_DIR` | The CSDM 2.1.2 download's `addons\amxmodx\configs\csdm` folder holding the `<map>.spawns.cfg` spawn point files (P15bk.1), read by `import-dev-assets.bat`: `de_dust2_cz.spawns.cfg` is a pinned row, every other `*.spawns.cfg` of at most 64 KiB is copied into `maps\` without overwriting an existing file; a missing folder is reported and the rest of the import completes | optional | `%USERPROFILE%\Downloads\csdm-2.1.2\addons\amxmodx\configs\csdm` | `D:\downloads\csdm-2.1.2\addons\amxmodx\configs\csdm` |
| `TF_NAV_WAYPOINT_DIR` | The folder holding downloaded SyPB `.pwf` waypoint files (`de_dust2_cz.pwf`, `as_oilrig.pwf`), read by `import-dev-assets.bat` | optional | `%USERPROFILE%\Downloads` | `D:\downloads\SyPB_Waypoint\Waypoints` |
| `TF_BLACKOPS_MODEL_DIR` | The folder holding `massn.mdl` (the CBG Male Assassins HQ model, P14c), read by `import-dev-assets.bat` into `models\npc\blackops\blackops.mdl` | optional | `%USERPROFILE%\Downloads\cbg_s_male_assassins_hq_\[CBG]'s Male Assassins [HQ]\gearbox\models` | `D:\dl\massn` |
| `TF_WINDOW_SIZE` | The window size `WxH` of the game started by `scripts\run.bat` (windowed; passed as the engine flags `-width` and `-height`) | optional | `1600x900` | `1280x720` |
| `TF_NO_MOUSE` | Set to `1` to start the game from `scripts\run.bat` with the stock engine cvar `m_ignore 1` and `-nowriteconfig`: the game neither grabs nor hides the mouse (for evidence and smoke runs; unset = unchanged); on the test build it also makes the log verbose, on the real game the log stays quiet (P15bz.2) | optional | unset | `1` With it `run.bat` does not pass `-noch`: the engine's crash handler stays on (P15at). On a crash the engine shows a modal `Sys_Crash` box and only then writes the stack to `engine.log`, so `start-unfocused.ps1` sets the Windows error mode (no GPF / critical-error box), reads the box text into `<dist>\crash-dialog.txt`, presses its OK button (so the stack reaches `engine.log`), ends its own game process after a short grace (never another process) and reports `CRASH` with exit code 1 (`run.bat` returns it); a non-zero exit code or a `Sys_Crash` / `Crash: address` / `Sys_Error` / `Host_Error` line in `engine.log` also reports `CRASH`. The game still takes no mouse and no focus (the script hands the foreground back; its last line says how many times). The engine's own `Sys_Error` / `Sys_Warn` boxes are still not dismissed (they cannot be suppressed without editing the engine), so avoid them with guards. A normal (human) run of `run.bat` is unchanged, except that `TF_NO_MOUSE=1` also selects the verbose log level (P15bz.1, see `TF_DEV_LOG`).
| `TF_DEV_LOG` | The log level of `scripts\run.bat` (P15bz.1): `1` verbose (`-dev 2 -log -console +con_notifytime 3`: engine developer messages, every `TF...` line, `engine.log`), `0` quiet (`-log +con_notifytime 0`, no `-dev`, no `-console`: no debug text on screen, no console over the single-player loading screen; in multiplayer the engine switches its console on by itself, so the few engine lines printed while the loading screen is up still show; `engine.log` still holds a crash stack). Unset = automatic: the test build (and an unknown kind) is verbose, the real game is quiet. P15bz.2: the real game (kind `game`) is ALWAYS quiet, `TF_DEV_LOG` and `TF_NO_MOUSE` do not change that (debug output only in the test build; the real game's client also forces the engine debug display cvars such as `s_show` and `r_speeds` to 0, so a value saved in `config.cfg` shows nothing). `run.bat` echoes `run: log=<level> (<reason>)` | optional | unset (automatic) | `1` |
| `TF_BUILD_KIND` | Which game `build-game.bat` builds when no kind argument is given: `game` (real) or `test` (P14e) | optional | `game` | `test` |
| `TF_EXPECT_KIND` | `run.bat` refuses to start (exit 1) when the installed build kind (`bin\BUILD_KIND.txt`) differs; used by evidence runs | optional | not set | `test` |
| `VCPKG_ROOT` | vcpkg used by `build-game.bat` / `build-tools.bat` | optional | the one set by the VS environment, else `game\primext\external\vcpkg` (bootstrapped) | `C:\vcpkg` |
| `VCPKG_DEFAULT_BINARY_CACHE` | vcpkg binary cache directory | optional | `.tools\vcpkg-cache` | `D:\cache\vcpkg` |
| `PYTHON` | Python for the engine build (`build-engine.bat`) and for the map pipeline (`build-maps.bat`, `smoke-map.bat`) | optional | `%LOCALAPPDATA%\Programs\Python\Python314\python.exe` | `C:\Python312\python.exe` |
| `SMOKE_DIST` | Copy of `dist\x64` that `smoke-map.bat` runs from (so a running game is not disturbed) | optional | the repo's `dist\x64` | `D:\p5-run\x64` |
| `TF_SKY_PACK_DIR` | P15ck.3: the human's sky pack folder that `scripts\import-dev-assets.bat` reads the 14 weather skies from (never committed; a missing folder skips the sky block and the game then uses each map's own sky) | optional | `%USERPROFILE%\Downloads\counter_strike_sky` | `D:\assets\counter_strike_sky` |
| `TF_7ZIP` | P15ck.3: 7-Zip, which unpacks the three 1024 px skies at import (missing: only those three skies are skipped) | optional | `C:\Program Files\7-Zip\7z.exe` | `D:\tools\7-Zip\7z.exe` |
| `TF_FFMPEG` | P15ck.10: the ffmpeg executable of `scripts\record-clip.ps1` and `scripts\make-clip.py` (a portable build in the git-ignored `.tools`, never committed; missing: exit code 2) | optional | `.tools\ffmpeg\bin\ffmpeg.exe` | `C:\tools\ffmpeg\bin\ffmpeg.exe` |
| `TF_AUDIO_DEVICE` | P15ck.10: the DirectShow loopback capture device `scripts\record-clip.ps1` records sound from (for example a virtual cable's output); unset = a silent clip | optional | unset | `CABLE Output (VB-Audio Virtual Cable)` |

No secrets are used.

## Licences

The mod is free to distribute only. The licence texts (Valve Half-Life 1 SDK licence, GNU GPL v3, PhysX
BSD-3, Dear ImGui and fmt MIT) are in `content/tactical-force/licenses/` and are copied next to the game
(`dist\x64\tactical-force\licenses`). See `NOTICE.txt` there. Half-Life game data belongs to Valve and is not
part of this repository.
