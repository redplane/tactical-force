# P13a — Remove team play (`mp_teamplay`): multiplayer is always free-for-all: architecture design

- **Task:** P13a (`plans/2026-11-30_2026-12-04/p13a-remove-teamplay/`). The human decided it on 2026-11-30 ("Remove
  mp_teamplay, I don't need that"). The decision came through the coordinator while P12z was being designed, with no
  product-owner pass. `description.txt` was written by the architect and only restates those words.
- **Feature ID:** none assigned. Suggested F13.1 "Free-for-all only".
- **Depends on:** nothing new. It starts from the latest `tf-base-N` (`tf-base-49` today) and is **independent of P12z**.
  Either task can merge first, and each takes the next free `tf-base-N` when it merges. Recommended order: **P13a first**,
  because it has no open decision while P12z waits on OQ-Z1.
- **Status:** **ready: design approved by the human 2026-11-30 ("approve all")** (no existing test changes, no blocking question).
- **Author:** architect agent, 2026-11-30. No production code written. Read (read only) at `tf-base-49`:
  `server/game.{h,cpp}` (cvars), `server/gamerules/{gamerules.{h,cpp},multiplay_gamerules.cpp,teamplay_gamerules.{h,cpp},singleplay_gamerules.cpp}`,
  `server/client.cpp` (62, 340-356, 650-670, 825), `server/world.cpp` (35, 639, 830-842, 905-922), `server/util.cpp:2137`,
  `server/tf_radar.cpp`, `server/player.cpp` (1435, 3203), `server/entities/{game_team_master,game_player_team,game_score}.*`,
  `server/user_messages.cpp`, `client/{scoreboard,hud_msg,death}.cpp`, `engine/xash3d-fwgs/engine/server/sv_main.c:77`
  and `3rdparty/mainui/menus/dynamic/ScriptMenu.cpp:499-514` (read only), `D:\Games\valve\settings.scr`,
  `scripts/build-game.bat`, `content/tactical-force/tactical-force-cs.fgd`.

## 1. Decision: its own task (not folded into P12z)

Recommended and chosen: **a separate task, P13a**. The reasons:

1. **A different subsystem.** P12z is about rendering and animation. P13a is game rules, cvars and the server menu
   script. Each can be reviewed, smoke-tested and reverted alone, and a P12z animation regression never has to be
   untangled from a rules change.
2. **It is not blocked.** P12z waits for OQ-Z1 (the scoped sequence set). P13a can merge now.
3. **No coupling.** P12z no longer needs a team-play guard: it forces the `model` key to `terror` **unconditionally** in
   multiplayer, because team play no longer exists. If P12z merges first, `mp_teamplay 1` would briefly fight the forced
   key (team play would re-assign teams from `terror`). Nobody uses team play, and P13a removes it, so neither order breaks
   anything that is in use.

## 2. Findings: what team play touches

| Item | Where | Used by | Fate |
|---|---|---|---|
| `CHalfLifeTeamplay` (team list, team assignment from the `model` key, `TeamInfo`/`TeamNames`/`TeamScore` sends, friendly-fire rule, team-change kill) | `server/gamerules/teamplay_gamerules.{h,cpp}` | `InstallGameRules` only (`gamerules.cpp:350-356`); included by `gamerules.cpp:25`, `world.cpp:35` | **remove** |
| `mp_teamplay` (`teamplay` cvar) | `game.cpp:36, 740`, `game.h:25` | `InstallGameRules`; `StartFrame` copies it to `gpGlobals->teamplay` (`client.cpp:825`) | **remove**; `gpGlobals->teamplay = 0` |
| `mp_friendlyfire` | `game.cpp:39, 750`, `game.h:28` | `teamplay_gamerules.cpp:403` only (free-for-all always damages) | **remove** |
| `mp_teamlist`, `mp_teamoverride`, `mp_defaultteam` | `game.cpp:46-48, 757-759`, `game.h:37-39` | `teamplay_gamerules.cpp` only; `world.cpp:834-841` *writes* `mp_defaultteam` from the worldspawn flag | **remove**, including the two `CVAR_SET_FLOAT( "mp_defaultteam" … )` lines. Otherwise every map load would warn about a missing cvar |
| `g_teamplay` global | `gamerules.cpp:37`; read in `client.cpp:343, 654` and `multiplay_gamerules.cpp:367, 436, 676, 698, 730` (only to pick the log-line format) | logs only | **remove**; keep the free-for-all format of each log line |
| `CGameRules` team API (`IsTeamplay`, `GetTeamID`, `PlayerRelationship`, `GetTeamIndex`, `GetIndexedTeamName`, `IsValidTeam`, `ChangePlayerTeam`) | `gamerules.h` | `util.cpp:2140` `UTIL_TeamsMatch`, `entities/game_team_master.cpp`, `entities/game_player_team.cpp`, `player.cpp:1435` (`ScoreInfo` team index), `multiplay_gamerules.cpp` (`ScoreInfo`, `PlayerRelationship`), `tf_radar.cpp:72, 243` (P9 minimap) | **keep**. The base and multiplay implementations already give free-for-all answers (no teams, `IsTeamplay` FALSE, team index −1 → 0 on the wire). The callers keep compiling and behave as in free-for-all today |
| `CBasePlayer::m_szTeamName` (saved), `TeamID()` | `player.{h,cpp}` | the team API above, `ScoreInfo` | **keep** (stays empty; the save layout is unchanged) |
| Map entities `game_team_master`, `game_team_set`, `game_player_team`, `game_score` flag "team" | `server/entities/` | CS/HL maps | **keep**. In free-for-all, `game_team_master` is a master that always passes (`UTIL_TeamsMatch` TRUE), `game_player_team` calls the no-op `ChangePlayerTeam`, and `game_score` with the team flag adds to the player only. Maps that contain them still load with no "unknown entity" warnings |
| worldspawn keys `defaultteam`, `mapteams` | `world.cpp:905-922` | `defaultteam` → `SF_WORLD_FORCETEAM` → `mp_defaultteam`; `mapteams` → `pev->team` (read only by team play) | **keep parsing them as handled and ignored** (no warnings on CS maps). Drop the `mp_defaultteam` write (row above) |
| User messages `TeamInfo`, `TeamScore`, `TeamNames` | `user_messages.cpp:27-101`, client hooks | sent only by `CHalfLifeTeamplay` | **keep registered**. After the removal nothing sends them. Removing them would change the message table on both DLLs and gain nothing. Dead but harmless |
| Client scoreboard team grouping, `GameMode` byte, death-notice team colours | `client/scoreboard.cpp:111-230`, `hud_msg.cpp:210-214`, `death.cpp` | driven by `GameMode` (= `IsTeamplay()` = 0) and `TeamInfo` | **keep, unchanged**. With `GameMode` 0 the scoreboard always draws the flat player list, as free-for-all does today |
| Engine `teamplay` cvar ("Quake only") | `engine/…/sv_main.c:77` | the engine | **untouched** (the engine is never edited). The game no longer reads it |
| Server-options menu | the mod has no `settings.scr`, so the menu reads `valve\settings.scr`, which offers **Teamplay**, **Friendly Fire** and **Team list**. `mainui` also *creates* every cvar named in that file (`CSCR_LoadDefaultCVars`) | the Create Server → Advanced menu | **add the mod's own `content/tactical-force/settings.scr`** (§3.3) |
| FGD | `tactical-force-cs.fgd:1783-1830` (team entities) | level editor | **keep the entities** and note in their descriptions that they have no team effect in TF (§3.4) |

## 3. Design

### 3.1 Game rules (`server/gamerules/`)

- **Delete** `teamplay_gamerules.h` and `teamplay_gamerules.cpp`. The CMake glob `gamerules/*.cpp` picks up the change
  with no edit. Remove the `#include "teamplay_gamerules.h"` lines in `gamerules.cpp` and `world.cpp`.
- `InstallGameRules()`: `!deathmatch` → `CHalfLifeRules`; otherwise → `CHalfLifeMultiplay`. That also merges the two
  identical "vanilla deathmatch" branches. Log once: `TFGAMERULES rules=<singleplay|multiplay> deathmatch=<n>`
  (`ALERT( at_console … )`, so it shows without `developer`).
- Remove `g_teamplay` (its definition, the `extern`s in `client.cpp:62` and `multiplay_gamerules.cpp:35`, and every
  `if ( g_teamplay ) { …model… } else { … }` log branch; keep the `else` body).
- `gamerules.h`: the team-API virtuals stay. The `IsTeamplay` comment changes to "always FALSE in TF (P13a)".

### 3.2 Cvars (`server/game.{h,cpp}`, `server/client.cpp`, `server/world.cpp`)

- Remove the definitions, `extern`s and `CVAR_REGISTER`s of `teamplay` (`mp_teamplay`), `friendlyfire`
  (`mp_friendlyfire`), `teamlist` (`mp_teamlist`), `teamoverride` (`mp_teamoverride`) and `defaultteam`
  (`mp_defaultteam`).
- `StartFrame`: `gpGlobals->teamplay = 0;` instead of copying the cvar. The engine puts it in the server info `team` key.
- `world.cpp`: delete the `SF_WORLD_FORCETEAM` → `CVAR_SET_FLOAT( "mp_defaultteam" … )` block. Keep the `defaultteam` and
  `mapteams` key parsing (handled, no effect) and keep the flag `#define` with the comment "parsed, ignored (P13a)".
- Effect of `+mp_teamplay 1` on the command line or in a `.cfg` file: the game no longer registers the cvar, so the engine
  reports an unknown command (or `mainui` holds an inert client cvar of that name). Nothing reads it, and the rules are
  always multiplay.

### 3.3 Server-options script (`content/tactical-force/settings.scr`, new, committed, `hl` repo)

- Our own file, **written from scratch** (not a copy of Valve's file), in the `mainui` script format (`VERSION 1.0`,
  `DESCRIPTION SERVER_OPTIONS`, one `"cvar" { "Prompt" { TYPE } { "default" } }` block per option). It lists only cvars
  the game registers: `hostname`, `maxplayers`, `sv_password`, `mp_fraglimit`, `mp_timelimit`, `mp_falldamage`,
  `mp_weaponstay`, `mp_forcerespawn`, `mp_footsteps`, `mp_flashlight`, `mp_autocrosshair` (all checked in
  `server/game.cpp`). Defaults are the ones registered in `game.cpp`, and prompts are plain English. There is **no
  Teamplay, Friendly Fire or Team list**.
- `scripts\build-game.bat` already copies `content\tactical-force` last (line 45), so the file reaches
  `dist\x64\tactical-force\settings.scr` and wins over `valve\settings.scr`. The menu rewrites this file in `dist` when the
  user saves options. That is fine because `dist/` is ignored by git.
- CRLF line endings, like the other content text files.

### 3.4 FGD (`content/tactical-force/tactical-force-cs.fgd`, `hl` repo)

- Append to the descriptions of `game_player_team`, `game_team_master` and `game_team_set`: " (TF: no team play; no
  effect)" and for `game_team_master` " (TF: no team play; acts as a plain master)". The entities stay so that CS maps
  still compile and load. CRLF is kept. This is not a weapon change, so the armoury list is untouched.

### 3.5 Docs

- `game/primext/TACTICAL_FORCE.md`: one line under game rules: "Multiplayer is always free-for-all deathmatch (P13a);
  there is no team play."
- `README.md` (`hl`): if it mentions `mp_teamplay`, remove it (today it does not).

## 4. Database / API / environment

- **Database changes:** none. Save files: unchanged (`m_szTeamName` kept).
- **API changes:** none (no HTTP API). Game protocol: no message removed. `TeamInfo`/`TeamNames`/`TeamScore` are no longer
  sent, and `GameMode` is always 0.
- **Environment variables:** none. **Cvars removed:** `mp_teamplay`, `mp_friendlyfire`, `mp_teamlist`,
  `mp_teamoverride`, `mp_defaultteam`.

## 5. Contract summary

| Symbol | Change |
|---|---|
| `CHalfLifeTeamplay` | removed |
| `CGameRules *InstallGameRules()` | same signature; returns only `CHalfLifeRules` or `CHalfLifeMultiplay` |
| `extern int g_teamplay` | removed |
| `cvar_t teamplay, friendlyfire, teamlist, teamoverride, defaultteam` | removed |
| `CGameRules` team virtuals, `UTIL_TeamsMatch`, `CBasePlayer::TeamID`, `m_szTeamName` | kept, unchanged |
| Log tag | `TFGAMERULES` (new) |

## 6. Files to create / change

Fork `game/primext` (branch `tf/p13a-remove-teamplay` from the latest `tf-base-N`):
- **Delete** `server/gamerules/teamplay_gamerules.h`, `server/gamerules/teamplay_gamerules.cpp`.
- Change `server/gamerules/gamerules.{h,cpp}`, `server/gamerules/multiplay_gamerules.cpp`, `server/game.{h,cpp}`,
  `server/client.cpp`, `server/world.cpp`, `TACTICAL_FORCE.md`.
- No client file changes.

`hl` (branch `features/p13a-remove-teamplay`): the gitlink bump, **new** `content/tactical-force/settings.scr`, the
`content/tactical-force/tactical-force-cs.fgd` descriptions, and this task's `implementation-plan.md` and `evidence/`.

## 7. Tests to define

### 7.1 Self-tests

**No new self-test.** Everything removed is server-only game-rules wiring with no pure logic to unit-test, and the
self-test suites run in the client DLL. The check is the build plus the in-game runs below, and a source check (T2).

### 7.2 Existing tests that must change

**None.** No self-test references team play, the removed cvars or `g_teamplay` (checked: `client/*_selftest.cpp`).

### 7.3 In-game checks (`developer 2` logs; evidence in `evidence/`)

| ID | Run | Pass condition |
|---|---|---|
| T1 | clean x64 release and dev builds; every self-test suite | 0 errors; 0 failed |
| T2 | source check in `game/primext/server` | no match for `CHalfLifeTeamplay`, `g_teamplay`, `teamplay.value`, `friendlyfire`, `teamoverride`, `defaultteam.value`, `"mp_teamplay"`, `"mp_defaultteam"`, `teamplay_gamerules` |
| T3 | listen server `scripts\run.bat x64 +maxplayers 4 +mp_teamplay 1 +map fy_dust_c11`, client B joins | `TFGAMERULES rules=multiplay deathmatch=1`; the console shows that `mp_teamplay` is unknown (or it is set and ignored); no `Host_Error`; the host and B fight free-for-all: B's shots damage the host and kill it, frags go +1 to B |
| T4 | the same server: the console command `mp_teamplay` / `mp_friendlyfire` | unknown command (or an inert menu cvar), and the rules stay multiplay (`TFGAMERULES` is not printed again, the scoreboard does not change) |
| T5 | scoreboard (Tab) on the host and on B after a few kills, a death and a disconnect/reconnect of B | the flat player list, with no team headers or team totals; names, frags, deaths and pings are right; B's slot clears on disconnect; death notices show the names with no team colour; the log lines use the free-for-all format (`<userid>` in place of the model) |
| T6 | map load of `fy_dust_c11` and of one CS map with `game_team_master` if one is on the dev install (otherwise skipped and noted) | no `mp_defaultteam` "cvar not found" warning; no unknown-entity or unknown-key warning for the team entities or the `defaultteam`/`mapteams` keys |
| T7 | Create Server → Advanced options in the menu | only the §3.3 options are listed (no Teamplay, Friendly Fire, Team list); changing the frag limit and starting the server applies it (`mp_fraglimit` in the console) |
| T8 | single-player `scripts\run.bat x64 +map fy_dust_c11` | `TFGAMERULES rules=singleplay deathmatch=0`; the game plays as before |
| T9 | `scripts\smoke-map.bat fy_dust_c11 60` (release) | no `Host_Error` |

## 8. Done when

Clean x64 builds; all suites pass with no existing test changed; T1-T9 logged; no `Host_Error`; the fork PR is merged and
tagged with the next `tf-base-N`; the `hl` PR (gitlink, `settings.scr`, FGD, plan and evidence) is merged; nothing Valve
is committed (`settings.scr` is our own text).

## 9. Risks

- **R-A1 — A config still sets a removed cvar** (`valve\listenserver.cfg` or a user `server.cfg`): this gives an
  "unknown command" line and nothing else. T3/T4 cover it.
- **R-A2 — The menu still shows Teamplay** if `dist` keeps an old `settings.scr` written by the menu before this change.
  `build-game.bat` copies ours over it on every build. T7 checks it.
- **R-A3 — The P9 minimap's team branch** (`tf_radar.cpp:72, 243`) becomes dead code. It is kept on purpose (it is behind
  `IsTeamplay()`, which is always FALSE). It can be cleaned up in a later task if wanted.

## 10. Open questions (none; design approved by the human 2026-11-30, "approve all")

None that block the task. Removing the dead client-side team code (the scoreboard team grouping and the
`TeamInfo`/`TeamNames`/`TeamScore` messages and handlers) is left out on purpose. It would change both DLLs' message
tables and gain nothing visible. The human can ask for that clean-up later.
