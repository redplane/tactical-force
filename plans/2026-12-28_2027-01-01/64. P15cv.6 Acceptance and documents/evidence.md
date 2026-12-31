# 64. P15cv.6 Acceptance and documents - evidence (short; the human said "Go faster")

Test build (`TF_EXPECT_KIND=test`, PrimeXT `tf-base-472` plus the P15cv.6 fix), `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout` (empty scratch), `run.bat` 1600x900, `TF_NO_MOUSE=1`, the worktree's own dist (a copy of the main dist, never `dist\x64` of the main checkout), 9 bots + the human host (5 v 5), `mp_roundtime 1.0`. One cfg per map: `evidence/p15cv6_accept*.cfg` (the host plays Special Force for about 2.5 minutes with the stage `weapons`, a `give weapon_m61`, then Rebel for about 2.5 minutes with the stage `rebel-use`, a screenshot every 20 s). Log extracts: `evidence/A1_office_default_extract.txt`, `A2_italy_default_extract.txt`, `A3_office_ghost_extract.txt`; screenshots in `evidence/screenshots/` (looked at by me: counters, minimap markers, zone outline).

## Self-tests (A2 run, cs_italy)

`tf_bot_selftest: 2371 passed, 0 failed` (2367 + the 4 checks of the P15cv.6 hold-cone block), `tf_hostage_selftest: 586 passed, 0 failed, 0 skipped`, `tf_mode_selftest: 377 passed, 0 failed`.

## A1 cs_office, Default (6 rounds: 2 dev restarts for the team switch, 4 natural)

- `TFHOSTAGE spawns swap=1 route=117.2 keep=60 sf=info_player_deathmatch ... rebel=zone-gen band=default points=12`; **33 `spawn-band` lines, every one `step-fit=0`** (zone route 16.9-37.8 m, Special Force route 39.8 m or more and straight line 31.6 m or more, hostage 38.5 m or more, `sight=0`).
- Natural results: R2 Special Force `hostages-rescued` (45.8 s, target 2 of 4, `target-reached kind=rescued`), R3 Rebels `hostages-not-rescued` (clock), R5 Rebels `hostages-not-rescued`, R6 Special Force `hostages-rescued` (53.8 s); a Rebel hunter killed one hostage in R6 (`killed ent=114 by=3 team=rebel frag=+1 dead=1/2`).
- Rebel bots: `TFBOTH split holders=2 hunters=2`, `hunt-target ... source=start`, `hunter ... goal=known-group` (155 hunt lines).
- Rebel Use: `TFHOSTAGE use team=rebel ent=212 dist=3.1m result=ignored` and 10.0 m `ignored`; stage `rebel-use: ok`.
- Frags: stage `weapons: ok default rules wrong=0` (Rebel frag refused in loadout and pick-up `TFLOADOUT hostage-ban refused ... weapon_m61 via=pickup team=1`, Special Force frag kept; the host SF `give weapon_m61` kept it); `TFBOTH holdfrag slot=2 radius=315 hostages=4` (a Special Force bot held a frag).
- Counters and kill feed: `TFHOSTAGE sent counts ... to=1 team=sf` only (the host while on SF); no send with `team=rebel` in the whole log (0 of 0). `TFRADARHOSTAGE client=1 team=2 ... shown=1` (Special Force sees the hostages), `team=1 ... shown=0` (the Rebel host sees none), no `leak`.
- Screenshots: `A1-office-sf-counters-hostage-markers.jpg` (SF: ALIVE 4, RESCUED 0 / 2, DEAD 0 / 2, hostage markers on the minimap), `A1-office-sf-minimap-counters.jpg`, `A1-office-rebel-no-counters-zone-only.jpg` (Rebel: no counters, the green zone outline on the minimap, no hostage marker).

## A2 cs_italy, Default (6 rounds: 2 dev restarts, 4 natural)

- `swap=1 route=140.6`, `rebel=zone-gen points=12`; 33 `spawn-band` lines, every one `step-fit=0`.
- Natural results: R2, R3, R5, R6 Rebels `hostages-not-rescued` (Special Force bots did not finish an escort in 60 s; H52 stands); R2 a Rebel hunter killed a hostage (`killed ent=152 by=3 team=rebel frag=+1 dead=1/2`). Hunters reach the hostage groups and hear them (`TFBOTH intel ... source=heard|seen`).
- `rebel-use: ok` (3 m and 10 m ignored), `weapons: ok`, `sent counts` only `to=1 team=sf` (6 sends, none to a Rebel), no `leak`.
- Screenshot `A2-italy-sf-hostage-marker-counters.jpg`.

## A3 cs_office, Ghost (`+tf_mode ghost`; 6 rounds: 2 dev restarts, 4 natural)

- `swap=1 route=117.2 rebel=zone-file points=11` (the generated file saved by an earlier run), `TFBOTH split holders=2 hunters=2 zones=0:1,1:1 groups=0:1,1:1 ghosts=1` (the ghost bots join the split).
- Natural results: R2 Rebels `hostages-killed` at 51.9 s (ghost hunter slot 3 swung its knife at both hostages: `TFBOT ghost-hostage ... action=swing`, `killed ent=298 ... killed ent=285 ... dead=2/2`, `target=2`), R3 Special Force `hostages-rescued` (52.0 s), R5 and R6 Rebels `hostages-not-rescued`. No hostage killed by a Special Force player in A1, A2 or A3.
- The ghost keeps no frag (`weapons`: the Rebel side is the Ghost rule), `rebel-use: ok`; no `sent ... team=rebel`, no `leak`; 29 `TFBOTH holdfrag` lines (Special Force bots holding a frag near hostages).
- Finding fixed on the way: the `weapons` stage said `FAIL ... wrong=1` in the Ghost match because it expected the Special Force AWP allowed; the Ghost rule (P15cu.4) bans it for Special Force, which is the rule, so the stage now expects the ban in a Ghost match (`ghostSfSniper` in `server/tf_hostage_test.cpp`; test aid, test build only).
- Screenshot `A3-office-ghost-sf-counters-markers.jpg`.
- Remark, not changed: one stray bullet of a Special Force probe shot at nothing (slot 2, 233 u) flew on and hit a hostage at 658 u for 20 damage (not a kill). The hold-fire line stops 100 u past the target by design (H63 / P15ct.1 R5); a bullet that misses beyond that can still hit something far down the line.

## The Special Force bot hostage kill of task 63 (cs_office Ghost)

From the saved `engine-ghost.log` of that run: Special Force bot slot 8, the leader of hostage 66, fired a MAC-10 ghost-check shot (`TFBOT aim ... accuracy=24% cone=4.12deg ghost=1 source=check`, `TFBOT ghostcut ... dist=292`) at a ghost that was swinging at the hostage 1.2 m from him; `TFSHOT hit hostage_entity hitgroup=1 distance=214 damage=26`, then `TFHOSTAGE killed ent=66 by=8 team=sf frag=-1`. The hostage was in front of the target, so the hold-fire rule had to hold the shot. **Cause:** `HostageInLine` read the aim cone with `AimConeFor( ..., 2.0 s on target )` and the plain cone, narrower than the cone the shot really has (the ghost cut of `AimShot` widens it, and the ghost check path has only 0.3 s on target). **Fix** (PrimeXT PR 474): `GhostSfHoldConeDeg`, `timeOnTarget` passed by the ghost check path; test `TestGhostSfHitCut` (a hostage the plain margin missed is held by the new margin). Not unavoidable crossfire: the shot hit the hostage on its own line.

## Real-build smoke (AC2)

On the final merged source (PrimeXT `tf-base-473`, merge commit 33640a0): `scripts\build-game.bat x64` clean, `scripts\smoke-map.bat cs_office 45` (kind=game): "logcheck: engine log OK (0 warnings)".

## AC4: changed existing tests and evidence folders

Tests changed by tasks 59-63 with their decisions are listed in `game/primext/TACTICAL_FORCE.md` "Hostage rescue after P15cv" (tests changed across P15cv). Task 64 changes none; it adds a block to `TestGhostSfHitCut` and fixes the stage `weapons` expectation for a Ghost match. Evidence folders: `plans/2026-12-28_2027-01-01/59. P15cv.1 Spawns by distance/evidence/`, `60. P15cv.2 Rebels lose control of the hostages/evidence/`, `61. P15cv.3 Rescue or kill half wins/evidence/`, `62. P15cv.4 Minimap - hostages for Special Force, zones for both/evidence/`, `63. P15cv.5 Rebel bots hunt the hostages/evidence/` (+ `evidence.md`), and this task's `evidence/`.
