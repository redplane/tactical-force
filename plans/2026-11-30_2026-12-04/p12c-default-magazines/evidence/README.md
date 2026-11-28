# P12c evidence

Dev build (`-DTF_DEV_TESTS`) of fork branch `tf/p12c-default-magazines` from `tf-base-25`, x64, `developer 2`. SP on `de_crossfire`, listen server on `fy_dust_c11` (+maxplayers 4) with a second client. Screenshots are 420x130 crops of the HUD corners.

| ID | Result | File |
|---|---|---|
| E1 | clean x64 release build (`scripts\build-game.bat x64`) and dev build OK. `tf_weapons_selftest` 239/0 (was 219 + new `TestDefaultMagazines` and the approved 24 to 60), `tf_accuracy` 107/0, `tf_scope` 60/0, `tf_crosshair` 81/0, `tf_minimap` 48/0, `tf_hud` 34/0 | `E1-E7-sp-filtered.log` |
| E2 | spawn: HUD 12 \| 60; `TFMAG new weapon_hkusp clip=12 reserve=0->60 mags=5 cap=100` | `E2-spawn-hud.png`, log |
| E3 | `give colt-python`: `TFMAG new weapon_coltpython clip=6 reserve=0->30 cap=36`; `give awp`: `clip=10 reserve=0->30 mags=3 cap=30`; the USP and Colt were dropped by the swap with their reserve (`TFDROP ... reserve=60` / `30`) | log |
| E4 | holding a new USP (12 \| 60), `impulse 101` (a new `weapon_hkusp` through the map pick-up path): `TFMAG duplicate weapon_hkusp clip=12 reserve=60->100`; a second `impulse 101` at the cap logs nothing (item refused and removed by impulse 101, R1). Dropped duplicate: in the first SP run the player walked over a box holding a dropped USP while holding a Colt in the slot: `TFDROP slot 1: weapon_coltpython refused (refuse)`, and the box with the USP and its 60 reserve was taken with no `TFMAG` line (E5). The dropped-duplicate refusal for a USP-over-USP is covered by the `DecidePickup` self-test (1, 0, true, false) only; it was not walked in game | log; the "box taken" lines are from the first SP run (see below) |
| E5 | dropped weapon pick-up: `TFDROP box taken: weapon_hkusp by Player` / `box ammo: 45acp 60 of 60 taken` and no `TFMAG` line (first SP run; the walk is timing dependent and did not pick the box up in the second run, whose log is kept) | text here |
| E6 | cap: `give ammo_45acp` until 100, USP dropped, `give hk-usp` in the free slot: `TFMAG new weapon_hkusp clip=12 reserve=100->100`; HUD 12 \| 100 | log, `E7-after-load-hud.png` |
| E7 | SP save at 12 \| 100 and load: HUD 12 \| 100, no `TFMAG` line after the load | `E7-after-load-hud.png` |
| E8 | listen server + client B: 4 spawns/respawns (host, B, B after `kill`, host after `kill`) each `TFMAG new ... reserve=0->60`; no `Host_Error`/`Sys_Error` on either side | `E8-listen-host-filtered.log`, `E8-listen-clientB-filtered.log` |
| E9 | `impulse 101` end result: reserve 100 (the `reserve=60->100` duplicate line, then `GiveAmmo(max)`) | log |
| release | release build SP run: no `Host_Error`, `TFMAG` line at spawn | here |

NOT run: a per-player HUD screenshot of client B (only the console log was checked); USP-over-USP dropped-duplicate walk in game (self-test only); a map-placed weapon entity (no map in the install places one; `impulse 101`/`give` use the same `GiveNamedItem -> DispatchTouch` path).
