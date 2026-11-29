# P13a — Remove team play (`mp_teamplay`): implementation plan

Status: PLAN ONLY, awaiting approval. Design: `architecture-design.md` (approved 2026-11-30, "approve all").
Verified against the fork at `tf-base-49` (latest tag).

## 1. Branch / PR plan

1. Fork `redplane/PrimeXT`: branch `tf/p13a-remove-teamplay` from `tf-base-49`; PR into `master`; merge; tag **`tf-base-50`**
   (next free tag; P12z then branches from `tf-base-50` and takes `tf-base-51`).
2. `hl`: branch `features/p13a-remove-teamplay` from `main`; PR into `main` bumping the `game/primext` gitlink to
   `tf-base-50`, plus `settings.scr`, FGD text, this plan and `evidence/`. Not stacked (no unmerged dependency).
3. The untracked `plans/.../p12z-cs-player-model/` folder is not mine; I will not add it to my commit.

## 2. Changes

### Fork `game/primext` (files for overlap check with P12z)

| File | Change |
|---|---|
| `server/gamerules/teamplay_gamerules.h` | **delete** |
| `server/gamerules/teamplay_gamerules.cpp` | **delete** (CMake glob picks the removal up, no CMake edit) |
| `server/gamerules/gamerules.cpp` | drop `#include "teamplay_gamerules.h"` (l.25) and `g_teamplay` (l.37, 345-366); `InstallGameRules()`: `!deathmatch` -> `CHalfLifeRules`, else `CHalfLifeMultiplay`; log `TFGAMERULES rules=<singleplay\|multiplay> deathmatch=<n>` via `ALERT( at_console, ... )` |
| `server/gamerules/gamerules.h` | `IsTeamplay` comment only: "always FALSE in TF (P13a)"; team virtuals kept |
| `server/gamerules/multiplay_gamerules.cpp` | remove `extern int g_teamplay` (l.35) and the five `if ( g_teamplay )` log branches (l.367, 436, 676, 698, 730), keeping each free-for-all `else` body |
| `server/gamerules/singleplay_gamerules.cpp` | l.16 comment mentions `teamplay_gamerules.cpp`; tidy the comment only if it reads wrongly (no code change) |
| `server/game.h`, `server/game.cpp` | remove `teamplay`, `friendlyfire`, `teamlist`, `teamoverride`, `defaultteam` (definitions, externs, `CVAR_REGISTER`s) |
| `server/client.cpp` | remove `extern int g_teamplay` (l.62) and the `g_teamplay` branches (l.343, 654), keep the free-for-all bodies; `StartFrame`: `gpGlobals->teamplay = 0;` (l.825) |
| `server/world.cpp` | drop `#include "teamplay_gamerules.h"` (l.35); delete the `SF_WORLD_FORCETEAM` -> `CVAR_SET_FLOAT( "mp_defaultteam" ... )` block (l.834-841); keep `defaultteam`/`mapteams` key parsing and the flag `#define`, comment "parsed, ignored (P13a)" |
| `TACTICAL_FORCE.md` | one line under game rules: multiplayer is always free-for-all deathmatch (P13a); no team play |

Unchanged on purpose: the `CGameRules` team virtuals, `UTIL_TeamsMatch`, `m_szTeamName`, `server/entities/game_team_*`,
`game_score`, `tf_radar.cpp`, user messages `TeamInfo`/`TeamNames`/`TeamScore`, all `client/` files, the engine.
Small comment-only mentions (`game_team_master.{cpp,h}`, `game_score.h`, `tf_radar.cpp`, `util.cpp`) stay.

### `hl` repo

- `game/primext` gitlink bump to `tf-base-50`.
- **New** `content/tactical-force/settings.scr` (written from scratch, CRLF, `mainui` format, `VERSION 1.0`,
  `DESCRIPTION SERVER_OPTIONS`): `hostname`, `maxplayers`, `sv_password`, `mp_fraglimit`, `mp_timelimit`, `mp_falldamage`,
  `mp_weaponstay`, `mp_forcerespawn`, `mp_footsteps`, `mp_flashlight`, `mp_autocrosshair`; defaults copied from the
  registrations in `server/game.cpp` (I will re-check each cvar exists and its default before writing). No Teamplay,
  Friendly Fire or Team list. `scripts\build-game.bat` already copies `content\tactical-force` last, so no script edit.
- `content/tactical-force/tactical-force-cs.fgd` (CRLF kept, check with `file`): append " (TF: no team play; no effect)" to the
  descriptions of `game_player_team` and `game_team_set`, and " (TF: no team play; acts as a plain master)" to
  `game_team_master`. The armoury list and header are untouched (no weapon is added).
- `README.md`: no change unless it mentions `mp_teamplay` (it does not today; will re-grep).
- This `implementation-plan.md` and `evidence/` (logs for T1-T9).

## 3. Test cases

No new automated test and no existing test touched: everything removed is server-side rules wiring, and the self-test
suites live in the client DLL (checked: no `client/*_selftest.cpp` references team play). Verification:

| ID | Check | Pass |
|---|---|---|
| T1 | clean x64 release and dev builds (`scripts\build-game.bat`); all self-test suites | 0 errors, 0 failed |
| T2 | grep `game/primext/server` for `CHalfLifeTeamplay`, `g_teamplay`, `teamplay.value`, `friendlyfire`, `teamoverride`, `defaultteam.value`, `"mp_teamplay"`, `"mp_defaultteam"`, `teamplay_gamerules` | no matches |
| T3 | listen server `+maxplayers 4 +mp_teamplay 1 +map fy_dust_c11`, client B joins | `TFGAMERULES rules=multiplay deathmatch=1`; `mp_teamplay` unknown/ignored; no `Host_Error`; free-for-all damage and frags work |
| T4 | console `mp_teamplay`, `mp_friendlyfire` | unknown command (or inert menu cvar); rules stay multiplay |
| T5 | scoreboard on host and B after kills, death, disconnect/reconnect | flat list, no team headers; log lines in free-for-all format |
| T6 | load `fy_dust_c11` (and a CS map with `game_team_master` if present, else noted skipped) | no `mp_defaultteam` warning, no unknown entity/key warnings |
| T7 | Create Server -> Advanced | only the new options; frag limit applies |
| T8 | single-player `+map fy_dust_c11` | `TFGAMERULES rules=singleplay deathmatch=0`; plays as before |
| T9 | `scripts\smoke-map.bat fy_dust_c11 60` | no `Host_Error` |

Branch coverage of the changed code: `InstallGameRules` both branches (T3 multiplay, T8 singleplay); each of the 7
former `g_teamplay` log sites keeps only its free-for-all path (T5 exercises kill, connect, disconnect, and model-key lines).
T3 with a second client needs the dev install; if it cannot be run on this machine I will report which T-IDs were skipped.

## 4. Other impact

- Database / diagram: none. Environment variables: none (cvars removed: `mp_teamplay`, `mp_friendlyfire`, `mp_teamlist`,
  `mp_teamoverride`, `mp_defaultteam`). Save format unchanged.
- Existing tests touched: none.

## 5. Questions

1. Confirm the tag number: `tf-base-50` for P13a, P12z rebases/branches onto it and takes `tf-base-51`.
2. P12z overlap: P13a touches only server rules/cvar/world files and `TACTICAL_FORCE.md`. If P12z edits `TACTICAL_FORCE.md`
   (likely) or `server/client.cpp` (model key handling near l.343/654), expect a trivial merge; P12z should branch from
   `tf-base-50` after P13a merges.

## 6. Results (implemented; fork PR redplane/PrimeXT#50 merged, tag tf-base-50)

Evidence in `evidence/` (`t8-t9-sp-engine.log`, `t3-mp-engine.log`).
- T1 pass: clean x64 `scripts\build-game.bat` OK. No self-test suite run: no client file changed (design 7.1).
- T2 pass: grep finds none of the listed symbols in `server/` (only a comment in `singleplay_gamerules.cpp` names the deleted file).
- T3 pass (partial): listen server `+maxplayers 4 +mp_teamplay 1 +mp_friendlyfire 1`, second client connected; `TFGAMERULES rules=multiplay deathmatch=1`; `mp_teamplay`/`mp_friendlyfire` reported as unknown commands; no Host_Error. Combat/frag check not done (no input automation).
- T4 pass by log (unknown commands, rules stay multiplay); interactive console not used.
- T5, T7 SKIPPED: need an interactive GUI session (scoreboard, menu).
- T6 partial: no `mp_defaultteam` or unknown-entity/key warning on fy_dust_c11; no CS map with `game_team_master` tested.
- T8 pass: `TFGAMERULES rules=singleplay deathmatch=0`. T9 pass: `smoke-map.bat fy_dust_c11 60` logcheck OK.
- Deviation: `mp_footsteps` in `settings.scr` is an engine cvar (not registered in `game.cpp`); kept.
- Observed, not caused by P13a: client log line `CL_ParseUserMessage: No pfn ServerName 82`.
