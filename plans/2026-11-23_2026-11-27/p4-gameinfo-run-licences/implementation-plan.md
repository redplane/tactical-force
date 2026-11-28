# P4 plan: gameinfo, run.bat and licence texts for PrimeXT

Source: `../primext-investigation.md` section 7 P4, Q3 accepted. Stacked on P3.

## Changes
- `content/tactical-force/gameinfo.txt`: PrimeXT keys (`gamedir "tactical-force"`, `gamedll "bin/server.dll"`,
  `dllpath "bin"`, `max_edicts 2048` and the other limits, `hull0..3`, `internal_vgui_support`, `sp_entity`,
  `mp_entity`, `basedir "valve"`).
- `scripts/run.bat`: x64 default, x86 deferred, checks `tactical-force\bin\server_amd64.dll`, adds `-log`.
- `content/tactical-force/licenses/`: `VALVE-HL1-SDK-LICENSE.txt`, `GPL-3.0.txt`, `PhysX-BSD-3-Clause.txt`,
  `imgui-MIT.txt`, `fmt-MIT.txt`, `NOTICE.txt`. They are copied into `dist\x64\tactical-force\licenses` by build-game.bat.

## Tests
1. Fresh `build-engine.bat x64` + `build-game.bat` + `run.bat x64 +map de_crossfire`: log shows
   "Dll loaded for game Tactical Force", PrimeXT renderer v37, no `Host_Error`, `status` works.
2. Listen server: `run.bat x64 +maxplayers 4 +map de_crossfire` plus a second client joins (2 players).
3. `licenses\` present in `dist`. Game not left running.
Data note: this machine's Half-Life folder has only `de_crossfire` (no campaign), so that map is the smoke map.
