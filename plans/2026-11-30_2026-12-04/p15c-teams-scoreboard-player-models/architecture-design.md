# P15c — Teams, team spawns, team scoreboard, sas / terror player models: architecture design

- **Task:** P15c (`plans/2026-11-30_2026-12-04/p15c-teams-scoreboard-player-models/`). Feature ID **F15.3**.
- **Depends on:** **P15b** (`ITfGameMode`, `CBombDefuseMode` skeleton, `TFMode`). Through it P13a, P12z, P13e/j/l/m.
  Fork branch `tf/p15c-teams-scoreboard-player-models` from P15b's tag; hl branch `features/p15c-teams-scoreboard-player-models`.
- **Status: READY after P15b** (Q-C1 to Q-C3 answered by the human on 2026-12-03, all as proposed). Bomb defuse, and so teams, exist in multiplayer only (P15b 3.1, P15f Q-F1).
- **Author:** architect agent, 2026-12-03. Code at `tf-base-110`; models read as data only (headers parsed by a scratch script, `python -I`).
- **References:** [RGD] ReGameDLL_CS `1f16a7f2` (team numbers TERRORIST 1 / CT 2; CTs spawn on `info_player_start`, Ts on
  `info_player_deathmatch`; `multiplay_gamerules.cpp:945-1000` team counts); the human's TFM `TFM_ScoreBoard.sma` (a top-of-screen TGA score
  panel, `TFM_TGA/SCOREBOARD/SCOREBOARD_DM_TDM.tga`) for Q-C1.

## 0. Questions (answered by the human 2026-12-03)

| # | Question | Answer |
|---|---|---|
| **Q-C1** | **Which "scoreboard"?** | **[human] (A):** the existing Tab scoreboard (`client/scoreboard.cpp`, the HL team layout that is still in the code): a team header row per team ("Special Force", "Rebel") with the round wins and total frags, then its players. **(B)** the human's TFM style: a always-visible top-of-screen score panel (team scores + round time) drawn from `SCOREBOARD_DM_TDM.tga` — a separate HUD task with its own asset import. (A) is in this task; (B) is not wanted now. |
| **Q-C2** | **Joining a team.** CS opens a team menu; TF has no VGUI menu. | **[human] as proposed:** auto-assign at join (the smaller team; a tie goes to Rebel), plus the console command **`jointeam <1|2|0>`** (1 Rebel, 2 Special Force, 0 auto; CS numbering). Changing team while alive kills the player (no frag change); he respawns on his new team at the next round (P15f; before P15f lands, at the normal respawn). No team-size limit, no auto-balance. A team menu UI is a later task. |
| **Q-C3** | **Friendly fire.** | **[human] as proposed:** off, as the CS default (`mp_friendlyfire 0`): bullets and the C4 blast do not hurt teammates. A setting `mp_friendlyfire` (0 default) to turn it on. Falls, `trigger_hurt` and own damage still apply. |

## 1. Goal

In bomb defuse every player is on Rebel (CS Terrorists, `terror.mdl`, spawns on `info_player_deathmatch`) or Special Force (CS
Counter-Terrorists, `sas.mdl`, spawns on `info_player_start`); the scoreboard groups players under those two names; the classic mode is unchanged.

## 2. Findings

### 2.1 Models (Counter Strike RED, read only)

| File | SHA-256 | Notes |
|---|---|---|
| `cstrike\models\player\sas\sas.mdl` (1 756 516 B) | `bc6a196a22a5cd3f3924dffff620d287794984c044dcf7a0c8388a93b38a9942` | internal `SAS\sas.mdl`, **35 bones, 111 sequences (same names, same order as terror.mdl), 4 textures inside**, body parts `studio` + `backpack` (2 models), attachments 0/1 on the hands as terror. **No `Bomb` bone**: its extra bones are `-- L Elbow`, `-- R Elbow`, `Object04` (a child of `Bip01 Spine`, the backpack). |
| `cstrike\models\player\sas\sasT.mdl` (725 392 B) | `963d58c0349292cb046aafbf704cfad36b258f44752ea816c902de1fd1731b9d` | a texture-only file (5 textures). The engine loads a `T` file only when the main model has 0 textures; `sas.mdl` has 4, so `sasT.mdl` is **not needed** and not imported. |
| `cstrike\models\player\terror\terror.mdl` | `77429810fbee2efa2fa796871832ddfcbebf0eb7b6e9846f030309f1a8235fa0` | **already imported** by P12z (same hash, row at `scripts/import-dev-assets.bat:503`); 33 bones incl. `Bomb` (child of `Bip01 Spine2`); body 1 = the C4 backpack. |

### 2.2 In-mod path (decided by the convention)

The stock engine draws `models/player/<model key>/<model key>.mdl` (P12z's documented exception to `models/npc/<code>/`), so the SAS model goes to
**`models/player/sas/sas.mdl`**, beside `models/player/terror/terror.mdl`. Import row in the existing player-model block, env var
`TF_PLAYER_MODEL_SAS_DIR` (default `...\cstrike\models\player\sas`), hash pinned above. Never committed.

### 2.3 Back weapon on `sas.mdl`

`tf_back_weapon::kAnchorBones` = `Bomb`, `Bip01 Spine2`, `Bip01 Spine` (`game_shared/weapons/tf_back_weapon.cpp:26`): on `sas.mdl` the chain picks
`Bip01 Spine2`, but every back row was tuned in the `Bomb` frame, so a Special Force player's back weapon would sit wrong. The two skeletons share the
Biped spine (same bone lengths for `Spine`..`Spine3`). **Design D6:** a "virtual Bomb" for a model without `Bomb`: `Spine2` x the rest-pose local
transform of terror's `Bomb` relative to `Spine2` (read once from `terror.mdl`'s bone table on the client, so nothing is hard-coded). The rows stay
one per weapon. `TestBackPenetration` runs on both models; if sas's thicker gear makes a weapon fail, a per-model correction (one origin/angles
pair for the model, in `data/players/sas.json`) is added and tuned on screenshots, never per weapon.

### 2.4 Code

- `server/client.cpp:973-985` precaches terror.mdl (fallback `models/player.mdl`); `server/player.cpp:723` `TF_ForcePlayerModelKey` forces `terror`;
  `player.cpp:2749` `SET_MODEL( g_pszTfPlayerModel )`, body 0.
- `player.cpp:2599-2672` spawn-spot selection (SP: `info_player_start`; MP: `info_player_deathmatch` with the telefrag check).
- `CBasePlayer::m_szTeamName` exists; `gmsgTeamInfo` / `gmsgTeamScore` / `gmsgGameMode` are registered (`server/user_messages.cpp:82-85`);
  `multiplay_gamerules.cpp:376-398` sends `ScoreInfo` with `GetTeamIndex( m_szTeamName ) + 1`.
- Client: `client/scoreboard.cpp` keeps the HL team path (`gHUD.m_Teamplay`, `g_TeamInfo`, `MAX_TEAM_NAME` 16: "Special Force" is 13 characters).

## 3. Design

| # | Decision |
|---|---|
| D1 | **Teams (pure):** `game_shared/tf_teams.{h,cpp}`: `Team { Unassigned 0, Rebel 1, SpecialForce 2 }` (CS numbers), display names `"Rebel"`, `"Special Force"`, model keys `terror` / `sas`, spawn classes `info_player_deathmatch` / `info_player_start`, `AutoAssign( rebels, sf )`, `FromJoinArg`. |
| D2 | **Server state:** `CBasePlayer::m_tfTeam` (int, saved in SP), mirrored into `m_szTeamName` (the display name) and `pev->team` (1/2) so the HL team code paths (`GetTeamIndex`, `ScoreInfo`, death notices) work. `CBombDefuseMode` keeps no player list: it counts players by scanning clients. |
| D3 | **Join:** Q-C2. Auto-assign on the first `PlayerSpawn` of a player with `Unassigned`; `jointeam` via `ITfGameMode::ClientCommand`. Logs `TFTEAM join player=<n> team=<rebel|sf> reason=auto|command`, `TFTEAM change ... killed=1`. In the classic mode `jointeam` prints `jointeam: only in team modes` and every player stays `Unassigned`. |
| D4 | **Messages:** `GameMode` byte = `HasTeams()` (1 in bomb defuse, 0 classic; `CHalfLifeMultiplay::UpdateGameMode` and the SP `InitHUD` both send it); `TeamInfo( index, name )` to all on every join / change and to a new client for every player; `TeamScore( name, wins, 0 )` for both teams on connect and on every round end (P15f writes the wins). |
| D5 | **Models:** `PlayerModelKey` / `PlayerModelPath` return the team's key / path; `TF_ForcePlayerModelKey` and `CBasePlayer::Spawn` ask the mode first (classic: `nullptr` -> today's terror). `ClientPrecache` precaches `models/player/sas/sas.mdl` when the file exists; if missing, Special Force uses terror and logs `TFPLAYERMODEL missing path=models/player/sas/sas.mdl fallback=terror` once per map. Body 0 for both (P15d sets body 1, the backpack, on the Rebel carrying the C4). |
| D6 | **Back weapon on sas:** the virtual Bomb of 2.3 in `tf_back_weapon` (pure: `VirtualBombFromSpine2( spine2Matrix, bombLocal )`), client draw code uses it when the model has no `Bomb` bone but has `Bip01 Spine2`, and the terror local transform was read. A model with neither keeps today's chain. Screenshots (right side and behind-right, standing) of 3 primaries (AWP, AK-47, P90) on a Special Force player, side by side with the same weapon on a Rebel, approved by the human. |
| D7 | **Spawns:** `GetPlayerSpawnSpot` picks a free spot (the existing telefrag check) of the team's class, round-robin per team; if the class has none, the other class, logged `TFTEAM spawn fallback team=<..> class=<..>`; none at all -> today's code. SP: not reached (single-player always runs the classic mode, P15b 3.1). |
| D8 | **Damage and relations:** `PlayerRelationship` -> `GR_TEAMMATE` for the same team, `GR_NOTTEAMMATE` otherwise; `FPlayerCanTakeDamage` false between teammates unless `mp_friendlyfire` (Q-C3). NPC relationships are unchanged (test NPCs keep their own team numbers; mapping NPC teams to Rebel / Special Force is out of scope). |
| D9 | **Scoreboard (Q-C1 A):** the HL team layout, header "Teams", one row per team with its name, round wins (from `TeamScore`) and the team's frags/deaths, then its players. Order: Special Force first, then Rebel (by eye; the human may flip it). Team colours: the client team-colour table gets Special Force = blue-grey, Rebel = sand (the HL defaults are red/blue/yellow/green by team index): tuned on screenshots. Classic mode unchanged ("Player" header, no team rows). |

## 4. Database / API / environment

Database: none. API: none. Console contract: `jointeam <0|1|2>` (client command). **Settings:** `mp_friendlyfire` (server, default 0, both builds,
only read in team modes; Q-C3). Import env var `TF_PLAYER_MODEL_SAS_DIR` (optional, default above). No secrets.

## 5. Files to create / change

| File | Change |
|---|---|
| fork `game_shared/tf_teams.{h,cpp}` | new (D1). |
| fork `server/gamerules/tf_mode.cpp` (`CBombDefuseMode`) | D3-D8 hooks. |
| fork `server/player.{h,cpp}` | `m_tfTeam` (+ datadesc), `TF_ForcePlayerModelKey` and `Spawn` ask the mode, spawn-spot selection via `GetPlayerSpawnSpot`. |
| fork `server/client.cpp` | precache sas (D5). |
| fork `server/gamerules/multiplay_gamerules.cpp`, `singleplay_gamerules.cpp` | `UpdateGameMode` byte; `InitHUD` sends team state; `mp_friendlyfire` registration in the mode's `RegisterCvars`. |
| fork `game_shared/weapons/tf_back_weapon.{h,cpp}`, `client/tf_back_weapon_draw.cpp` | D6. |
| fork `client/scoreboard.cpp` | D9 colours / order. |
| fork `client/tf_mode_selftest.cpp` | tests below. |
| fork `client/tf_player_anim_selftest.cpp` | `TestBackPenetration` loops over terror **and** sas when sas is installed (else SKIP line). |
| fork `TACTICAL_FORCE.md` | "Bomb defuse: teams and player models". |
| hl `scripts/import-dev-assets.bat` | sas row (2.1), env var, header comment (file count +1). |
| hl `README.md` (dev assets list) | sas.mdl. |

## 6. Tests to define

| File | Test | Covers |
|---|---|---|
| `client/tf_mode_selftest.cpp` | `TestTeamTables` | names, keys, spawn classes for both teams; `Unassigned` and an out-of-range value -> `""` / nullptr. |
| same | `TestAutoAssign` | 0/0 -> Rebel; 1/0 -> SF; 0/1 -> Rebel; 2/2 -> Rebel; 3/5 -> Rebel; 5/3 -> SF. |
| same | `TestJoinArg` | `"0"` auto, `"1"` Rebel, `"2"` SF, `"3"`, `"-1"`, `"x"`, `""`, nullptr -> invalid. |
| same | `TestRelationship` (pure helper `tf_teams::SameTeam`) | same team, other team, Unassigned vs anything (never teammates). |
| `client/tf_weapons_selftest.cpp` | `TestVirtualBombAnchor` | identity Spine2 -> the local transform itself; a rotated/translated Spine2 -> composed matrix (3 fixed cases, 1e-4 tolerance); live: when both models are installed, the virtual Bomb on sas at idle frame 0 is within 1 u / 1 degree of terror's real Bomb at the same frame (same Biped spine), else SKIP. |
| `client/tf_player_anim_selftest.cpp` | `TestBackPenetration` (changed, see below) | terror and sas, every primary, the existing gap rule. |
| logged runs (test build) | listen server + 2nd client on `de_dust2_cz` (mode by prefix): auto-assign gives one Rebel, one SF; models terror / sas (screenshot each, third person); `jointeam 2` on the Rebel -> killed, `TFTEAM change`, next spawn on `info_player_start`; Tab scoreboard screenshot with both team rows; teammate bullets do no damage, enemy bullets do. SP on `de_dust2_cz`: classic (log `TFMODE singleplayer ...`), terror model, no team rows, `jointeam 2` prints `jointeam: only in team modes`. `fy_dust_c11`: everybody terror, no teams on the scoreboard (unchanged). |
| logged run | sas.mdl removed from the test dist: SF uses terror, one `TFPLAYERMODEL missing` line, no `Host_Error`. |
| real-build smoke | the listen-server run above without dev commands. |

**Existing tests that must change:** `TestBackPenetration` gains a second model (it is widened, not weakened; terror results unchanged). Included in
"the rest as proposed" approved by the human on 2026-12-03. No existing check is removed.

## 7. Contract

```cpp
// game_shared/tf_teams.h
namespace tf_teams
{
enum class Team : int { Unassigned = 0, Rebel = 1, SpecialForce = 2 };
const char *DisplayName( Team t );	// "Rebel", "Special Force"; "" otherwise
const char *ModelKey( Team t );		// "terror", "sas"; nullptr otherwise
const char *ModelPath( Team t );	// "models/player/terror/terror.mdl", "models/player/sas/sas.mdl"; nullptr otherwise
const char *SpawnClass( Team t );	// "info_player_deathmatch", "info_player_start"; nullptr otherwise
Team AutoAssign( int rebels, int specialForce );	// the smaller team; tie -> Rebel
bool FromJoinArg( const char *arg, Team &out, bool &autoPick );	// "0" auto, "1", "2"; false = invalid
bool SameTeam( Team a, Team b );	// false when either is Unassigned
}
// game_shared/weapons/tf_back_weapon.h (added)
namespace tf_back_weapon
{
// world = spine2 x bombLocal (3x4 row-major, PrimeXT matrix3x4 layout)
void VirtualBombFromSpine2( const float spine2[3][4], const float bombLocal[3][4], float out[3][4] );
}
```

## 8. Done when

Builds clean; self-tests pass (incl. both-model `TestBackPenetration`); the runs and screenshots of section 6 approved by the human (models, scoreboard,
back weapons on SF); real-build smoke passes; import script updated; TACTICAL_FORCE.md updated; PRs merged, tag, gitlink.
