# P15cm.1 evidence (2026-12-26)

Built and run from this task's own worktree (its own `dist\x64`, engine `bc1b451`, game fork `tf/p15cm1-hostage-mode`), scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1` (no mouse capture, no focus steal).
Scripts, configs and the raw logs are in `evidence/` (`run_evidence.sh <cfg> <log> +maxplayers 8 +map cs_office`).

## 1. Self-tests (test build, `cs_office` listen server, `evidence/extract-selftests.txt`)

| command | result |
|---|---|
| `tf_hostage_selftest` (new) | 61 passed, 0 failed |
| `tf_mode_selftest` (4 expectations changed, H40) | 270 passed, 0 failed |
| `tf_bomb_selftest` | 339 passed, 0 failed |
| `tf_create_server_selftest` | 135 passed, 0 failed |
| `tf_handshake_selftest` | 29 passed, 0 failed |
| `tf_spectate_selftest` | 43 passed, 0 failed |
| `tf_vip_selftest` | 72 passed, 0 failed |
| `tf_ghost_selftest` (1 expectation changed) | 125 passed, 0 failed |
| `tf_npc_selftest` | 372 passed, 0 failed |
| `tf_zombie_selftest` (1 probe changed) | 263 passed, 0 failed |
| `tf_hud_selftest` | 239 passed, 0 failed |

`tf_hostage_selftest` covers the zones (brush, point 128 u, spawn fallback 4 m, the cap), the map filter, the killer's team, the trait / model mapping, `DecideHostage` (every row, including the human's time-out rule: a living hostage not rescued at time 0 -> Rebels, 3 of 4 rescued included; zero alive at time 0 is decided by (a) or (b), never a draw), mode resolution (cs_, `tf_mode hostage|hr|rescue`, Ghost on cs_, single-player downgrade, TDM and Zombie on cs_), the Create Server / handshake / score panel / spectate / name tag mappings of mode 7.

## 2. Hostage rescue on `cs_office` (test build, 7 players: host + 6 bots, `evidence/extract-stages.txt`)

`TFGAMERULES rules=multiplay deathmatch=1 mode=hostage-rescue source=prefix map=cs_office`, `TFHOSTAGE zones func=2 info=0 fallback=0 map=cs_office`, 4 hostages from the map. Every `tf_test_hostage` stage `ok`:

```
status        ok mode=hostage-rescue round=1 phase=2 zones=2 hostages=4 alive=4 rescued=0 dead=0
zones         ok zones=2 centre-inside=1 farPt-inside=0
killone       ok ent=243 alive 4->3 dead 0->1 origin=(1784 734 -160)
reset         ok round=1->2 hostages=4 alive=4 rescued=0 dead=0 at-full-health=1
rescue        ok winner=sf why=hostages-rescued hostages=4 alive=0 rescued=4 dead=0
lastkill-rebel ok winner=sf why=last-hostage-killed ... killer=1
lastkill-sf   ok winner=rebel why=last-hostage-killed ... killer=2
lastkill-world ok winner=draw why=hostages-dead ... killer=0
timeout       ok winner=rebel why=hostages-not-rescued hostages=4 alive=4 rescued=0 dead=0
```

Every round start logs `TFHOSTAGE round=<n> hostages=4 removed=<n> created=4`: the hostages are put back from the map records.

## 3. The shell hostages in game (screenshots, `evidence/shots/`, `evidence/extract-shots.txt`)

- `1-hostages-spawned-a.jpg`, `2-hostages-spawned-b.jpg`: the hostages stand at their map positions at the round start.
- `3-corpse-side-1.jpg`, `4-corpse-side-2.jpg`, `5-corpse-top.jpg`, `6-other-hostages-after-kill.jpg`: after `tf_test_hostage killone` (the world kills one) the body lies flat on the floor, seen from the side and from above, while the other hostages stand (death-on-the-floor rule; the log line `TFHOSTAGE killed ent=66 ... alive=3 dead=1`).
- `7-after-reset-all-back.jpg`: after a round call-off every hostage stands again at its map position (`TFHOSTAGETEST reset: ok ... at-full-health=1`).

## 4. Other game plays and single-player (test build)

- Team Deathmatch on `cs_office` (`extract-tdm.txt`): `mode=team-deathmatch`, the 4 `hostage_entity` and the 2 `func_hostage_rescue` are removed (`TF map filter: removed hostage class ... mode=team-deathmatch`), no `TFHOSTAGE spawn`, `tf_test_hostage status` -> "not a hostage rescue round".
- Ghost on `cs_office` (`extract-ghost.txt`): `TFGHOST match=on mode=hostage-rescue`, `mode=hostage-rescue source=setting`, `TFHOSTAGE zones func=2`, stages ok.
- Single-player `cs_office` (`extract-sp.txt`): `mode=classic`, `TFMODE singleplayer: hostage-rescue is multiplayer only, using classic`, the 4 hostages and 2 zones removed, no error.

## 5. Real-build smoke run (`scripts\build-game.bat x64`, kind game)

- `scripts\smoke-map.bat cs_office 45` (single-player): `logcheck: engine log OK (0 warnings)` (`evidence/smoke-real-sp.txt`).
- A multiplayer listen server on `cs_office` with 4 bots for about 20 s (`evidence/log-real-mp-engine.txt`): `logcheck engine --map cs_office --quiet`: OK, no `Host_Error`, no crash line.

Nothing failed. Not done in this task (out of scope by design): the hostage's behaviour (P15cm.2, .3), HUD texts (P15cm.5), bots (P15cm.6, .7).
