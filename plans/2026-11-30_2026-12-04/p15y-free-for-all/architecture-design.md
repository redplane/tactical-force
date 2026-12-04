# P15y - Free-for-all (FFA) deathmatch game mode: architecture design

- **Task:** P15y (`plans/2026-11-30_2026-12-04/p15y-free-for-all/`). New game mode `tf_mode ffa`.
- **Depends on:** **P15b** (mode strategy, `tf_mode`), **P15c** (players, models, `ScoreInfo`), **P15f / P15h / P15l** (phases, `TFRound`, mission images,
  map reset, framed clock), **P15o** (bots A-D), **P15s / P15s2** (team deathmatch: match flow, respawn, protection, glow shell, weapon stay time). All merged.
  Fork branch `tf/p15y-free-for-all` from **`tf-base-144`**, tag `tf-base-145`; hl branch `features/p15y-free-for-all`.
- **Status: READY** (`description.txt` written and agrees with this design, 2026-12-04; plan approved by the human). Every design question is answered (section 10, human
  2026-12-04), including the confirmed change of the `tf_mode_selftest` check `ffa -> Classic` (section 7.4).
- **Author:** architect agent, 2026-12-04. Code read at `tf-base-144` (`d92a5f0e`). Revised the same day with the human's answers: the limits are
  configuration (3.14), and the TDM / FFA score display (not the clock) moves to the top centre of the screen (3.13; this also changes team deathmatch).
- **Reference (read only):** the human's own TFM plugin `cstrike\addons\amxmodx\scripting\examples\GamePlay_FreeForAll.sma` (+ `TFM_MissionMessage.sma`
  `FFA_game_over`, `TFM_ScoreBoard.sma` `ShowScore_SM`, `TFM_Ace.sma`): round time 15 min, max score 30, score = kills of *other* players only (suicides
  never subtract, `iRealKill`), 3.0 s spawn protection with a **white** glow shell (`255 255 255`, amount 16), random spawn, all mission entities removed,
  the radar message blocked, every player damage blocked after the end, the end shows `GAME_OVER` to every human, the score HUD is
  `own kills / max score / highest score`. CS teams stay underneath (T and CT models), with friendly fire forced on.

## Requirement (the human's words, 2026-12-04, as relayed)

"I want free-for-all gameplay. Like team deathmatch, but now everyone can kill each other. Make sure the BOTs understand this and attack each other."

Answers (the human, 2026-12-04, relayed by the coordinator): "Number of kills and time will be in the configuration." "The scoreboard of TDM and FFA
must be at the top center of the screen." Every other proposed default (Q-Y1, Q-Y2, Q-Y4 .. Q-Y12) approved, including the `tf_mode_selftest` change.
"Scoreboard" here is read as the in-game match HUD (clock and scores); the Tab scoreboard is a full-screen overlay and is not moved.

## 1. Goal

A multiplayer Free-for-all mode that plays like Team Deathmatch (match clock, kill target, automatic respawn with protection, HUD, mission images, restart
on the same map) but with no teams: every player, human or bot, is everyone's enemy and scores for himself.

## 2. Findings

- **F1. Multiplayer `classic` is already an unstructured free-for-all.** `CClassicMode` handles no hook; `CHalfLifeMultiplay::PlayerRelationship` answers
  `GR_NOTTEAMMATE` for every pair; every player stays `Team::Unassigned` with the `terror` model; frags follow HL (a suicide or a world death is -1);
  respawn is a button press (a bot presses fire 1 to 3 s after death); `EntSelectSpawnPoint` (`server/player.cpp` ~2691) uses only
  `info_player_deathmatch` (on CS maps: the Rebel spawns only); no clock, no target, no restart (only HL `mp_timelimit` / `mp_fraglimit` -> intermission and
  map change). `tf_mode` already accepts `ffa` as a synonym of `classic` (`game_shared/tf_game_mode.cpp:55`, asserted by `tf_mode_selftest`).
  What the human asks for is therefore the TDM *structure* without teams, and a guarantee that bots fight each other.
- **F2. Where the bots decide friend or foe (SyPB port, `server/bot/`).** The port has no `pb_ffa`-style switch (the TFM plugin had to lock SyPB's
  `pb_ffa 1`): every friend/foe decision goes through the game rules, so the mode's `PlayerRelationship` answer is the single switch.
  - `tf_bot_perception.cpp` `IsHostilePlayer` (~line 58): a player is skipped only when `PlayerRelationship( bot, e ) == GR_TEAMMATE`. It gates both the
    `Seen` gathering and the `Server` (Q-B12) knowledge loop. With no teams every living player is hostile.
  - `tf_bot_perception.cpp` `FriendInLine` (~line 204): the hold-fire capsule only counts `GR_TEAMMATE` players, so `TFBOT holdfire ... why=teammate-in-line`
    never happens in FFA (an enemy in the line is just a target).
  - `tf_bot.cpp:321` close avoidance ("step aside for a teammate") and `tf_bot_manager.cpp:664` the `TFBOT friendly-damage` log are gated by `HasTeams()`.
  - `tf_bot_team.cpp`, `tf_bot_mission_run.cpp`: bomb defuse only (`GetMissionFacts` default = no mission -> roam and `HuntEnemy`).
  - `tf_bot_manager.cpp` class balancing compares `m_tfTeam`: all `Unassigned` -> balanced over all bots (fine); `RequestTeam` returns false in a mode
    without teams -> `tf_bot_add <team>` and `tf_bot_join_team` are ignored (fine, logged as today).
  - `ITfGameMode::IsSpawnProtected` (P15s) is mode-neutral: a bot skips a protected target in FFA too.
  **Conclusion: no friend/foe code change is needed;** FFA must answer `GR_NOTTEAMMATE` (the default) and keep every player `Unassigned`.
- **F3. Real bot defect that FFA exposes: memory overflow silences the bots.** `tf_bot::Memory` holds 16 entries (`kMax`); the `Server` loop notes every
  hostile player every tick; when full, `Note` evicts the entry with the oldest `time`. With more than 16 hostiles (FFA at `maxplayers` 18 or more; TDM at 32
  with Heard / Hit entries) the churn evicts fresh `Seen` entries, their `firstSeen` restarts and `CanAimAt` (reaction time) never becomes true: bots see
  enemies and never fire. FFA doubles the hostile count of TDM at the same `maxplayers`, so this must be fixed here (3.9).
- **F4. Anti-wallhack (P13q) has no team input.** `TF_Occlusion_Decide` is a per (client, entity) trace rule; bots are fake clients (no packets, exempt by
  decision 2026-12-03). Nothing changes. The glow shell of a protected player stays subject to it (shadow-only / culled behind walls), as in TDM.
- **F5. Radar.** `tf_radar.cpp SameSide` returns false for every pair when `IsTeamplay()` is false, so each player is his own side: the radar shows only
  the enemies he spots himself, no teammate dots. Correct for FFA without a change. (The TFM plugin blocked its radar in FFA: Q-Y10.)
- **F6. Other users of team membership, all correct with no teams:** `say_team` (`Host_Say`: only `GR_TEAMMATE` receivers, so only the sender sees it, HL
  deathmatch behaviour), the status-bar health of the aimed player (teammates only), `AddPointsToTeam` (unused), `ScoreInfo` team index 0, the classic
  scoreboard layout (`HasTeams` false), `DeathNotice`, the bomb visibility (`tf_bomb_vis`, bomb defuse only), `KeepsBombSites` false (sites and C4 removed).
- **F7. TDM structure.** `CTeamModeBase` (`server/gamerules/tf_team_mode.{h,cpp}`) mixes the team machinery with the mode-neutral round tools (phase
  fields, `SendRound`, `SendMission`, `CleanUpMapCommon`, `RespawnDead`, `Active()` for `tf_dev_round_*`, the dev step pump). `CTeamDeathmatchMode` holds
  the respawn / protection / glow / countdown bookkeeping as private arrays. The pure timing rules (`tf_tdm_rules::RespawnDue`, `RespawnCountdown`,
  `Protected`, `DamageBlock`, `kRespawnDelay`, `kProtectSeconds`, `kEndSeconds`, `kGlowAmount`, `kWeaponStaySeconds`) are mode-neutral.
- **F8. Order of the kill hooks.** `CHalfLifeMultiplay::PlayerKilled` calls `Mode()->PlayerKilled` *before* it changes `pev->frags`; a frag-based decision
  therefore runs in the next `Think` (as TDM's decision does).

## 3. Design

### 3.0 Proposed decisions (each tied to an open question in section 10)

| # | Topic | Proposed default |
|---|---|---|
| D1 | Selection (Q-Y1, Q-Y2) | New mode `tf_mode ffa` (also `freeforall`), wire value `Mode::FreeForAll = 3`, log name `free-for-all`. `classic` and `dm` stay classic. No map prefix selects FFA (non-`de_` maps stay classic). |
| D2 | Settings (Q-Y3, answered: "in the configuration") | Server cvars `mp_ffa_timelimit` (minutes) and `mp_ffa_fraglimit`, their values set in the shipped config file **`tf_modes.cfg`** (10 min, 30 frags) together with the TDM ones; details, ranges and clamping in 3.14. HL `mp_timelimit` / `mp_fraglimit` keep their map-level meaning. |
| D3 | Match flow | TDM's: `Idle` (nobody connected and spawned) -> `Live` (clock) -> `Ended` (5 s, `kEndSeconds`) -> restart -> `Live`. A lone player plays a match (clock runs out to a draw at 0). |
| D4 | Scoring (Q-Y4) | Score = `pev->frags`. While `Live` a kill of **another player** is +1; a suicide, a world / fall death and any death outside `Live` change nothing (TFM `iRealKill`, TDM Q4). Done through a new mode hook `FragDelta` in `CHalfLifeMultiplay::PlayerKilled` (3.5), so the scoreboard, the HUD and the decision read one number. Frags and deaths reset at each match start. |
| D5 | Win (Q-Y5) | Each `Live` frame: a player at or over the frag limit wins (`frag-limit`; two at once: higher frags, equal: the earlier to reach it). Clock out: the highest frags wins (`time-score`); a tie above 0 goes to the player who **reached that score first** (`time-first-reach`, a kill sequence number, not wall time); top score 0 -> **draw** (`time-draw`). |
| D6 | Match end (Q-Y6) | Winner sees `mission_success`, every other human `mission_failed` (P15h images; bots nothing). Draw: centre text "Round draw", no image. Player damage blocked in `Ended`. After 5 s: TDM restart (shared clean-up, frags 0, everyone respawns, clock restarts with latched settings). |
| D7 | Respawn (Q-Y8) | TDM: automatic **7 s** after death, `FPlayerCanRespawn` always false, `Respawning in N` centre text for humans, none for bots; weapons dropped on death. |
| D8 | Protection (Q-Y8) | TDM rules: 3.0 s on every `Live` spawn, player damage to the protected victim refused (self too), world damage applies, a protected player's own damage counts, ends at 3 s / death / disconnect / restart. Glow shell **white `255 255 255`, amount 16** (TFM FFA), the P15s glow-shell render pass unchanged. |
| D9 | Weapon stay (Q-Y9) | A weaponbox disappears **15 s** after the drop (as TDM, `WeaponStayTime`). |
| D10 | Spawns (Q-Y11) | Any spawn of **both** classes (`info_player_deathmatch` and `info_player_start`). Pure pick (3.7): among the free spots (nobody within 128 u) take one at random from those whose distance to the nearest living other player is in the top third; all occupied -> the farthest spot and the classic telefrag; none at all -> the classic code. |
| D11 | Models (Q-Y7) | Every player stays `Team::Unassigned`; the model is picked once per slot at its first spawn of the map: `sas` when installed and fewer players have it than `terror`, else `terror` (variety only, no meaning). Kept until disconnect or map change. |
| D12 | Teams UI | No team menu exists (teams are the `jointeam` console command); in FFA `jointeam` prints `jointeam: no teams in free-for-all`. No `TeamInfo`, `GameMode` byte 0, classic scoreboard layout. |
| D13 | HUD (Q-Y12; human: top centre) | The framed clock (match time left, red in the last 10 s) stays at the bottom centre; the TDM score frames are re-used: left `YOU` = own frags, right `TOP` = the leader's frags, the frag limit in a middle frame (TFM: own / max / highest). Own number gold (255 200 60) while the local player leads, else the HUD colour. **The score frames (not the clock: human 2026-12-04 "do not change the round time position"; the middle frame is the limit) sit at the top centre of the screen, in FFA and in TDM** (3.13). Tuned by screenshot. |
| D14 | Radar (Q-Y10) | Unchanged: own sightings only (F5). |
| D15 | Bots | No friend/foe change (F2). Memory fix + capped server knowledge (3.9), which apply in every multiplayer mode. |
| D16 | SP | Multiplayer only: in single-player `tf_mode ffa` runs classic with `TFMODE singleplayer: free-for-all is multiplayer only, using classic map=<m> source=setting` (section 4). |
| D17 | Bomb sites | Removed as in every non-bomb mode (`KeepsBombSites` false). |

### 3.1 Mode resolution (`game_shared/tf_game_mode.{h,cpp}`, both DLLs)

`Mode::FreeForAll = 3`; `FromSetting`: `ffa`, `freeforall` -> FreeForAll (trimmed, any case); `classic`, `dm` -> Classic (unchanged); `Name` ->
`"free-for-all"`; `HasTeams(FreeForAll)` false; `KeepsBombSites` false; `Resolve` downgrades FreeForAll to Classic in single-player (`spDowngraded`,
`requested` = FreeForAll). The prefix table is unchanged.

### 3.2 Base split: `CMatchModeBase` (new, `server/gamerules/tf_match_mode.{h,cpp}`)

`CTeamModeBase` is split, behaviour byte-identical for bomb defuse and TDM:

- **`CMatchModeBase : ITfGameMode`** takes the mode-neutral part of `CTeamModeBase`: phase fields (`m_phase`, `m_phaseEnd`, `m_liveStart`, `m_liveEnd`,
  `m_round`, `m_winner`), `Think` (dev pump, `RoundThink()` unless `g_fGameOver`), `InitHUD` (TFMode, `SendRound`, `SendModeState`), `SendRound` (bytes 5 to 7
  from the new virtual `RoundBytes`), `SendMission`, `CleanUpMapCommon`, `RespawnDead`, static `Active()` (replaces `CTeamModeBase::Active()`, so
  `tf_dev_round_restart`, `tf_dev_round_time`, `tf_dev_round_when` also drive FFA), `DevEndRound`, `DevSetClock`, `DevAddStep` / `DevPump`.
- **`CTeamModeBase : CMatchModeBase`** keeps the teams (index, models, auto-assign, `jointeam`, `RequestTeam`, team spawns, relationship, friendly fire,
  TeamInfo resend, `m_score[3]`, `SendMissionResults( round, Winner )`, `PlayersOnTeams`, `CountTeams`, `ApplyTeam`, `m_joined`). Its `RoundBytes` writes
  Rebel score, SF score, `KillLimitByte()` exactly as today.

### 3.3 Shared respawn and protection tracker (`server/gamerules/tf_respawn_protect.{h,cpp}`, new)

The per-slot bookkeeping of `CTeamDeathmatchMode` (`m_protectUntil`, `m_protectStart`, `m_deadAt`, `m_countdown`, `m_nextBlockLog`, `StartProtect`,
`EndProtect`, `ClearGlow`, the protection / respawn / countdown part of `UpdatePlayers`) moves into `tf_respawn_protect::Tracker`, which takes the glow colour
and a log prefix (`"TFTDM"` / `"TFFFA"`) and a per-mode "team" log field callback, so every existing `TFTDM respawn` / `protect start` / `protect end` /
`damage blocked` line stays byte-identical. TDM and FFA both own one `Tracker`. It calls the existing pure rules in `tf_tdm_rules` (`RespawnDue`,
`RespawnCountdown`, `Protected`, `DamageBlock`): they are mode-neutral and are not renamed (no churn in the TDM tests).

### 3.4 `CFreeForAllMode : CMatchModeBase` (`server/gamerules/tf_ffa_mode.{h,cpp}`, new)

| Hook | Behaviour |
|---|---|
| `Kind` / `GetGameDescription` | `FreeForAll` / `"Tactical Force - Free for All"`. |
| `HasTeams` | false (inherited default). `PlayerRelationship` not overridden: `GR_NOTTEAMMATE` for every pair (F2). |
| `OnLevelStart` | `tf_map_reset::Seal()`; tracker, model picks, reach sequence cleared. |
| `AssignTeam` | forces `m_tfTeam = Unassigned`, `m_szTeamName = ""`, `pev->team = 0` (defensive: nothing carries a team into FFA). |
| `PlayerModelKey` / `PlayerModelPath` | D11 (`tf_ffa_rules::PickModel`, chosen at the slot's first spawn). |
| `ClientCommand` | `jointeam` -> `jointeam: no teams in free-for-all`, handled. |
| `GetPlayerSpawnSpot` | D10 via `tf_ffa_rules::PickSpawn`; log (developer 2) `TFFFA spawn player=<i> class=<cls> nearest=<u> free=<n>`. |
| `RoundThink` | `Idle`: a connected spawned player -> `StartMatch`. `Live`: nobody -> `Idle`; `Tracker::Update` (protection end, 7 s respawns, countdown); leader changed -> `SendRound`; `tf_ffa_rules::Decide` -> `EndMatch`. `Ended`: after 5 s -> `StartMatch` (or `Idle`). |
| `PlayerSpawn` | `Live`: `Tracker::StartProtect` (white glow); otherwise glow cleared. |
| `PlayerKilled( victim, killer )` | tracker death; in `Live` and killer is another player: `m_reach[k] = ++m_seq`, leader dirty, `TFFFA kill` line; otherwise `TFFFA nokill why=<self|world|not-live>`. Frags themselves are changed by the rules class (3.5). |
| `FragDelta` | D4: `Live` and killer is another player -> +1; everything else 0. |
| `FPlayerCanRespawn` | always false. |
| `FPlayerCanTakeDamage` | `DamageBlock( attackerIsPlayer, victimProtected, phase == Ended )`; no friendly-fire rule (no teams). |
| `WeaponStayTime` | 15 s (D9). |
| `IsSpawnProtected` | the tracker. |
| `ClientDisconnected` | tracker slot, model pick and reach of the slot cleared. |
| `StartMatch` | latch settings; `m_round++`; phase `Live` before the respawns; `CleanUpMapCommon` + `TFFFA restart removed ...`; every connected player: frags 0, deaths 0, `ScoreInfo` to all, `m_reach` 0, `RespawnDead`; `TFFFA start`; `SendMission(None)`; `SendRound`. |
| `EndMatch( decision )` | phase `Ended`, 5 s; per-human images (`tf_mission_result::ResultForFfa`), or "Round draw"; `TFFFA end` + `TFMISSION` line; `SendRound`. |
| `RoundBytes` | top score, top slot (the winner after a player win), frag limit (3.10). |

`tf_mode::Create` returns it for `Mode::FreeForAll`; `tf_mode::RegisterCvars` calls `tf_ffa_mode::RegisterCvars`.

### 3.5 Frag hook (shared rules code, both rules classes)

`ITfGameMode::FragDelta( CBasePlayer *victim, CBaseEntity *killer, int defaultDelta ) const` (default: `defaultDelta`). `CHalfLifeMultiplay::PlayerKilled`
asks it in its three branches (self -1, player `IPointsForKill`, world -1) and adds the answer instead. Classic, bomb defuse and TDM return the default, so
their frags are unchanged. `CHalfLifeRules` (single-player) keeps no frags and does not call it; SP never runs FFA (section 4). A map `game_score` entity
still adds frags through `AddPoints` (it does not move the reach order; noted in `TACTICAL_FORCE.md`).

### 3.6 Win decision (pure, `game_shared/tf_ffa_rules.{h,cpp}`)

`Decide( const PlayerScore *s, int n, int fragLimit, bool clockExpired )` with `PlayerScore { int slot; int frags; unsigned reach; }` (reach 0 = never scored).
Order: any player with `frags >= fragLimit` -> the highest frags, equal: the lowest non-zero reach (`frag-limit`); else with the clock out: top frags > 0 and
unique -> `time-score`; tied -> lowest reach (`time-first-reach`); top 0, or no player -> draw (`time-draw`); else no decision. `Leader( s, n )` = the same
ordering without limits (slot 0 when nobody has scored).

### 3.7 Spawn pick (pure, same file)

`PickSpawn( const SpawnCand *c, int n, float roll, bool &telefrag )`, `SpawnCand { bool free; float nearestEnemy; }` (`nearestEnemy` = distance to the nearest
living other player, `kNoEnemy` 1e9 when none). Free spots: k = ceil(free / 3); eligible = every free spot whose distance is at least the k-th largest (ties
included); `roll` in [0,1) picks uniformly among them. No free spot: the spot with the largest distance, `telefrag = true`. n == 0: -1. The server side gathers
up to 128 spots of both classes (origin not zero, the TDM `PickSpot` rule) and applies the telefrag as `PickSpot` does.

### 3.8 Models

`PickModel( int terrorCount, int sasCount, bool sasInstalled )` -> `Terror` or `Sas` (D11). The model index path of P15c (`m_iTfModelIndex`, renderer body
hacks for both models, the back-weapon virtual `Bomb` on `sas.mdl`) is reused unchanged.

### 3.9 Bots (`game_shared/bot/tf_bot_knowledge.{h,cpp}`, `server/bot/tf_bot_perception.{h,cpp}`)

No friend/foe change (F2). Two fixes so bots fight in a crowded FFA, applied in every multiplayer mode (bots are multiplayer only):

- **Eviction by rank** (`Memory::Note` when full): rank `Server` 0 < `Heard` 1 < `Radar` / `Team` 2 < `LastSeen` (and a `Seen` entry older than `kSeenStale`)
  3 < `Hit` 4 < fresh `Seen` 5. The lowest rank goes first, the oldest within a rank. A note whose rank is below every stored entry's is dropped, so a
  `Server` note never evicts a fresh sighting. (`Bomb` is not an entry: `NoteBomb` has its own slot.) The two existing capacity checks still hold
  (all-`Seen` -> oldest dropped; 16 with `Server` entries).
- **Server knowledge capped** at the nearest `tf_bot::kServerKnowMax = 8` hostile players per tick (`tf_bot::NearestK( const float *dist, int n, int k,
  int *out )`, pure: n <= k all, otherwise the k nearest, ties the lower index, NaN last). The pre-aim already uses the nearest. With 8 or fewer hostiles
  nothing changes.
- `tf_bot_perception::IsHostile( CBasePlayer *bot, CBaseEntity *e )` is exposed (today `IsHostilePlayer` in an anonymous namespace) for `tf_test_ffa`.
- Log (aiconsole, once per bot per 5 s when it happens): `TFBOT memory full slot=<i> dropped=<source> kept-seen=<n>`.

### 3.10 Messages

`TFMode` carries 3. `TFRound` stays **8 bytes**; in FFA: phase, seconds left, match number, winner (`Winner::None`, `Draw`, or the new
**`Winner::Player = 4`**, name `"player"`), **top score**, **top slot** (the winner when `Ended` with a player win), **frag limit**. Sent on every phase change,
every leader / top-score change (from `RoundThink`, after the frags were updated) and in `InitHUD`. Bomb defuse and TDM bytes unchanged.

### 3.11 Client

- `hud.h`: `m_tfTopScore`, `m_tfTopSlot` (read from bytes 5-6 when `m_tfMode == 3`; `m_tfWins` keeps its team meaning), comment of `m_tfRoundWinner` gains 4.
- `hud_round_clock.cpp`: FFA branch like TDM's: clock while `Live`, then `HUD_DrawFfaScorePanel( own, top, limit, leader )` in `Live` and `Ended`; `own` =
  `g_PlayerExtraInfo[local].frags` clamped 0..999, `leader` = local index == `m_tfTopSlot`. Both the TDM and the FFA branch draw the score frames at the top (3.13); the clock stays at the bottom.
- `hud_panels_draw.cpp` / `hud_panels.h`: `HUD_DrawFfaScorePanel` draws into `hud_panels::LayoutTdm` frames built on the top clock (no new frame shape);
  labels `YOU`, `TOP` and the limit in a middle frame (3.13).
- `scoreboard.cpp`: classic layout (no change needed: `HasTeams(FreeForAll)` false); the header reads `Free for all` instead of `Player` (D12), rows sorted by
  frags as HL does.
- `tf_mission_result`: `ResultForFfa( bool isWinner, bool draw )` -> Success / Failed / None.

### 3.12 Logs (both builds)

`TFFFA start match=<n> players=<n> timelimit=<min> fraglimit=<n> t=<s>` · `TFFFA setting <cvar>=<raw> used=<v>` · `TFFFA kill match=<n> killer=<i>
victim=<i> frags=<n> reach=<seq> bot-killer=<0|1> bot-victim=<0|1>` · `TFFFA nokill killer=<i> victim=<i> why=<self|world|not-live>` · `TFFFA leader
slot=<i> frags=<n>` · `TFFFA end match=<n> winner=<slot|draw> why=<frag-limit|time-score|time-first-reach|time-draw|dev> top=<n> t=<s>` · `TFFFA restart
removed boxes=<n> armouries=<n> bodies=<n>` · `TFFFA respawn ...`, `TFFFA protect start|end ...`, `TFFFA damage blocked ...` (the TDM fields; no team
field) · `TFFFA idle` · `TFMISSION round=<n> winner=player success=<n> failed=<n>` · developer 2 `TFFFA spawn ...` · bots `TFBOT memory full ...`.

### 3.13 Score display at the top centre (TDM and FFA; human 2026-12-04, revised twice the same day)

**Revisions (human, 2026-12-04).** (1) "Do not change the round time position": the round clock stays exactly where it was before P15y (bottom centre,
`hud_panels::LayoutClock` bit for bit) in every mode. (2) The top-centre score display keeps the three-frame shape of the first TDM screenshot, but the middle
frame shows the **kill (frag) limit to win** instead of the round time: TDM `[SF 11] [100] [REB 14]`, FFA `[YOU 8] [30] [TOP 8]`; the "FIRST TO n" text is dropped
in both modes. (The first version of this section moved the whole match HUD, clock included, to the top.)

- **Layout (pure, `client/hud_panels.{h,cpp}`):**
  - `LayoutClock( m )` is unchanged (no anchor parameter).
  - `ScoreAnchor( m )`: a `ClockLayout` with the bottom clock's sizes (digits, padding, row height) whose `box` is the **middle frame**: `2 * pad + 3 * digitW`
    wide (room for a limit up to 3 digits), centred, `y = Margin( H )`. `LayoutTdm( m, ScoreAnchor( m ), 0 )` then gives the two outer score frames mirrored
    one clock padding to each side of it (the label rectangle it also returns is unused here; `LayoutTdm` and `TestTdmLayout` are untouched).
  - `ScoreHudBounds( m )`: the three frames as one rectangle.
  - `TopRightReserve( m )`: the screen corner used by the death notices (HL `death.cpp`: right-aligned from `W`, `DEATHNOTICE_TOP` 32, 4 lines of 20 px)
    and the test-build tag (`W - 8`, y 6): `x = W - round( 0.30 W )`, `y = 0`, to `W`, height `32 + 4 * 20 + 4`.
  - `DeathNoticeTop( m, const Rect &scoreHud )`: 32 when the score display does not meet `TopRightReserve`; otherwise its bottom + `Margin( H )`.
    `death.cpp` uses it while the mode is TDM or FFA (`gHUD.m_tfMode` 2 or 3); in every other mode it stays 32.
  - The radar (P9, top left, `MinimapMath::Layout( Diameter( tf_minimap_size, H ), BorderWidth( H ))`, margin 16 px) must not meet the score display at the
    default size; a player who enlarges the radar with `tf_minimap_size` past the default on a narrow screen may make them meet (accepted).
- **Drawing:** `HUD_DrawClockPanel( text, r, g, b )` unchanged (bottom). The middle frame is a panel box in the clock frame's style with the limit in the ammo-row
  digits (HUD colour), centred, **no clock icon and no text** (the chosen look: the plain number). `HUD_DrawTdmScorePanel` and `HUD_DrawFfaScorePanel` draw the
  three frames. `hud_round_clock.cpp`: TDM and FFA draw the clock (Live only) at the bottom as before and then the score display (Live and Ended, hidden while the
  Tab scoreboard is open and while the player is dead: human decision 2026-12-04); bomb defuse is untouched.
- **Tab scoreboard (human, 2026-12-04):** the score display is always shown, also while the Tab scoreboard is open and while the player is dead. In TDM and FFA the
  scoreboard is drawn BELOW it: `hud_panels::ScoreboardTop( m, shown )` = the bottom of `ScoreHudBounds` + `Margin( H )` (never less than HL's 15), used as the
  scoreboard's first-row y (`HUD_ScoreboardTop()` in `scoreboard.cpp`); in every other mode, and when no score display is drawn (Idle), it stays at 15.
  `tf_hud_selftest` `TestScoreboardBelowScore` checks no overlap at the 8 resolutions.
- **What else is at the top and why it does not collide:** the radar (top left; checked), death notices and the TEST BUILD tag (top right; push-down rule), the
  P15g bomb notification (bomb defuse only), the centre print and the P15h mission image (centred on the screen, below the frames; judged on screenshots).
- **TDM is changed by this task:** its score frames move to the top, the kill limit moves into a middle frame, `FIRST TO` goes; its clock, logic, messages and logs
  do not. `TACTICAL_FORCE.md` "Team deathmatch (P15s)" HUD line is updated.

### 3.14 Limits in the configuration (human 2026-12-04)

- **The file:** **`content/tactical-force/tf_modes.cfg`** (new, committed, CRLF), copied to `dist\x64\tactical-force\tf_modes.cfg` by the existing
  `scripts\build-game.bat` content copy (no script change). It holds the match settings of the team modes with a comment per line:
  `mp_ffa_timelimit 10`, `mp_ffa_fraglimit 30`, `mp_tdm_timelimit 10`, `mp_tdm_killlimit 100` (the TDM values move into the same file; their meaning is
  unchanged).
- **When it runs:** the server DLL queues `exec tf_modes.cfg` once per process in `GameDLLInit`, after the cvars are registered. The engine loads the game
  DLL during host start (`SV_Init` -> `SV_InitGame`), so the queued line runs at the first command-buffer pass, **before** `config.cfg`, the command line
  (`+mp_ffa_fraglimit 50`), the Create Server menu, the console and the operator's `server.cfg` / `listenserver.cfg` (executed by `CHalfLifeMultiplay` at
  every map load). Each of those therefore overrides the shipped values, and a value changed at the console survives map changes (the file is not run
  again). Log (both builds): `TFCONFIG exec tf_modes.cfg` (`TFCONFIG missing tf_modes.cfg, using built-in defaults` when absent).
- **Built-in defaults:** the cvar registration defaults stay 10 / 30 (and 10 / 100 for TDM), equal to the file, so a missing file changes nothing.
- **Ranges and clamping (code, both builds):** the values are read at each match start (a change applies at the next match, `tf_dev_round_restart` to
  apply at once in a test). `mp_ffa_timelimit` is clamped to **10..30** minutes (fractions kept), `mp_ffa_fraglimit` to **10..100** (fractions cut); a
  value that is not a number uses the built-in default. A value outside its range is used clamped and logged once per match start:
  `TFFFA setting mp_ffa_fraglimit=500 used=100`. The ranges are code constants (`tf_ffa_rules::kMin* / kMax*`, the TDM ones unchanged), documented in the
  file's comments and in `TACTICAL_FORCE.md`; widening a range is a code change.

## 4. Single-player / multiplayer parity

FFA is a **multiplayer game mode**, the same recorded exception as bomb defuse (P15f Q-F1) and team deathmatch (P15s D15): the exception is the *mode
resolution*, not a gameplay rule implemented in one rules class. Single-player is not affected: `tf_mode ffa` in SP resolves to classic with the `TFMODE
singleplayer` line (today `ffa` already means classic there, so SP behaviour is literally unchanged). Everything FFA does lives in the mode strategy that
both rules classes delegate to; the one shared-code addition (`FragDelta`) sits in the multiplayer frag code because single-player keeps no frags. The bot
memory fix is multiplayer-only by the recorded decision "bots are multiplayer only" (2026-12-03) and applies identically in every multiplayer mode.
The non-trivial cases are covered in multiplayer: a kill with other players alive, a human and bots, two humans (second client), a crowded server (Y8).

## 5. Database / API / environment

Database: none. API: none. Environment variables: none, no secrets.
**Server cvars (both builds):** `mp_ffa_timelimit` (10, 10..30), `mp_ffa_fraglimit` (30, 10..100), values shipped in `tf_modes.cfg` (3.14).
**Test build only (`#ifdef TF_DEV_TESTS`):** `tf_dev_ffa_score <slot> <frags>` (sets frags and a new reach sequence, ScoreInfo + TFRound), `tf_dev_ffa_kill
<victim> <killer>` (real `Killed` path with the killer credited, the damage rules bypassed; killer 0 = world), cvar `tf_dev_ffa_protect_seconds` (0 = 3 s),
server self-test `tf_test_ffa`. `tf_dev_round_time`, `tf_dev_round_restart`, `tf_dev_round_when` work in FFA through `CMatchModeBase::Active()`.

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/tf_game_mode.{h,cpp}` | `Mode::FreeForAll = 3`; words `ffa` (moved from classic), `freeforall`; `Name`; SP downgrade. |
| `game_shared/tf_round_rules.{h,cpp}` | `Winner::Player = 4`, `WinnerName` "player". |
| `game_shared/tf_ffa_rules.{h,cpp}` (new) | clamps, `FragDelta` rule, `Decide`, `Leader`, `PickSpawn`, `PickModel`, `WhyName`, `kGlowWhite`. |
| `game_shared/tf_mission_result.{h,cpp}` | `ResultForFfa`. |
| `game_shared/bot/tf_bot_knowledge.{h,cpp}` | eviction rank; `NearestK`; `kServerKnowMax`. |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | `tf_ffa_rules.cpp`; server: `tf_match_mode.cpp`, `tf_respawn_protect.cpp`, `tf_ffa_mode.cpp`. |
| `server/gamerules/tf_mode.h` | `FragDelta` hook; comment. |
| `server/gamerules/tf_mode.cpp` | `Create` FFA; dev round commands via `CMatchModeBase::Active()`; register FFA cvars. |
| `server/gamerules/tf_match_mode.{h,cpp}` (new) | `CMatchModeBase` (3.2). |
| `server/gamerules/tf_team_mode.{h,cpp}` | derive from `CMatchModeBase`; moved members removed; `RoundBytes`. |
| `server/gamerules/tf_respawn_protect.{h,cpp}` (new) | `tf_respawn_protect::Tracker` (3.3). |
| `server/gamerules/tf_tdm_mode.cpp` | use the tracker (logs byte-identical). |
| `server/gamerules/tf_ffa_mode.{h,cpp}` (new) | `CFreeForAllMode`, `tf_ffa_mode::Create`, `RegisterCvars`, dev commands, `tf_test_ffa`. |
| `server/gamerules/multiplay_gamerules.cpp` | `PlayerKilled` uses `FragDelta`. |
| `server/gamerules/gamerules.cpp` | SP downgrade log names `free-for-all`. |
| `server/bot/tf_bot_perception.{h,cpp}` | capped Server knowledge; `IsHostile` exposed; memory-full log. |
| `client/hud.h`, `client/hud_msg.cpp`, `client/hud_round_clock.cpp` | FFA fields and drawing. |
| `client/hud_panels.h`, `client/hud_panels.cpp` | `ScoreAnchor`, `ScoreHudBounds`, `LayoutTdm` label side, `TopRightReserve`, `DeathNoticeTop` (3.13); `LayoutClock` unchanged. |
| `client/hud_panels_draw.cpp` | `HUD_DrawClockPanel` anchor; `HUD_DrawTdmScorePanel` on the top clock; `HUD_DrawFfaScorePanel`. |
| `client/death.cpp` | death-notice top from `DeathNoticeTop` in TDM / FFA. |
| `client/scoreboard.cpp` | FFA header text. |
| `server/game.cpp` | `GameDLLInit`: queue `exec tf_modes.cfg` once, `TFCONFIG` line (3.14). |
| `client/tf_mode_selftest.cpp`, `client/tf_bot_selftest.cpp`, `client/hud_panels_selftest.cpp` | section 7. |
| `TACTICAL_FORCE.md` | new "Free for all (P15y)"; "Game modes (P15b)" table (`ffa` row); bot memory rank under "Bots, phase B". |

hl: **`content/tactical-force/tf_modes.cfg`** (new, 3.14), this design, `implementation-plan.md`, evidence folder, gitlink bump; the `CLAUDE.md` / agent
wiring need no change. No FGD, back-weapon, ground-row,
import-script or NPC change (no weapon, no model, no NPC; Q-Y6 alternative would add one import row).

## 7. Tests to define

### 7.1 Client self-tests (test build)

| Test | Branches |
|---|---|
| `tf_mode_selftest` `TestModeFfaSetting` | `ffa`, `FFA`, ` ffa `, `freeforall` -> FreeForAll known; `ff`, `ffax`, `ffa x` unknown -> Classic; `classic`, `dm` -> Classic. |
| `TestModeFfaResolve` | `ffa` on `de_x`, `fy_x`, `sm_x` MP -> FFA / setting; no setting on `sm_x` -> Classic / default; SP `ffa` -> Classic, `spDowngraded`, `requested` FFA; `Name(FFA)`; `HasTeams(FFA)` false; `KeepsBombSites(FFA)` false. |
| `TestFfaClamps` | time NaN, -1, 5, 10, 12.5, 30, 45 -> 10, 10, 10, 10, 12.5, 30, 30; frags NaN, -5, 9, 10, 29.9, 100, 101 -> 30, 10, 10, 10, 29, 100, 100. |
| `TestFfaFragDelta` | live + other player -> +1; self -> 0; world -> 0; not live + other player -> 0. |
| `TestFfaDecide` | below limit, clock running -> none; one at limit -> him (`frag-limit`); two over, higher wins; two equal over -> lower reach; clock out unique top -> `time-score`; tie -> lower reach `time-first-reach`; all 0 -> draw; n == 0 + clock out -> draw; reach 0 never beats a scored reach. `Leader`: nobody scored -> 0; tie -> lower reach. |
| `TestFfaPickSpawn` | n 0 -> -1; one free -> it; 9 free with distances -> only the top third (ties included) ever chosen over rolls 0, 0.5, 0.999; all occupied -> farthest + telefrag; no enemies (all `kNoEnemy`) -> every free spot reachable. |
| `TestFfaModel` | sas missing -> terror; terror 2 sas 1 -> sas; equal -> terror. |
| `TestFfaMission` | `ResultForFfa` winner / loser / draw. |
| `tf_bot_selftest` `TestBotKnowledge` (+) | full of fresh Seen + Server note -> dropped, Seen kept, `CanAimAt` still true; full with one Server entry + Seen note -> the Server entry goes; stale Seen ranks as LastSeen (evicted before Hit); equal rank -> oldest; the two existing capacity checks unchanged. |
| `TestBotNearestK` | n < k; n > k picks the k nearest; ties lower index; NaN last; k 0 -> none. |
| `tf_hud_selftest` `TestScoreHudTop` (new; revised 2026-12-04) | at 640x480, 800x600, 1024x768, 1280x1024, 1600x900, 1920x1080, 2560x1440, 3840x2160: the three frames (`ScoreAnchor( m ).box` and the two `LayoutTdm( m, ScoreAnchor( m ), 0 )` frames) at `y == Margin`, the bottom clock's row height and digits, the middle one 3 digit cells + 2 paddings wide, side by side without overlap, the middle one centred and the outer two mirrored (within 1 px), inside the screen, not meeting the bottom clock frame; `ScoreHudBounds` clear of the default radar square (gap >= `Margin`); either it does not meet `TopRightReserve`, or `DeathNoticeTop` >= its bottom + `Margin`. |
| `TestClockStaysBottom` (new; revised 2026-12-04) | `LayoutClock( m )` ends `Margin( H )` above the screen bottom and is centred at every resolution (the clock did not move); `LayoutTdm` around it still puts the label above. |
| `TestDeathNoticeTop` (new) | HUD clear of the reserve -> 32; HUD meeting it -> HUD bottom + `Margin`; empty rect -> 32. |

### 7.2 Server self-test `tf_test_ffa` (test build; FFA `Live`, living player 1 and at least two living bots)

`HasTeams` false and every player `Unassigned`; `PlayerRelationship( botA, botB )` and `( botA, host )` == `GR_NOTTEAMMATE`; `tf_bot_perception::IsHostile`
true for bot->bot and bot->host; `FPlayerCanTakeDamage( botB, botA )` true with `mp_friendlyfire 0` (protections ended first); `FPlayerCanRespawn` false;
`WeaponStayTime` 15; after `RespawnDead( host )`: protected, glow white / 16 / `kRenderFxGlowShell`; an enemy cannot hurt him, he hurts an unprotected enemy;
protection moved back -> glow cleared, damage allowed; `DevKill( botA by host )` -> host frags +1 and reach increased; `DevKill( botB by botB )` -> frags
unchanged; world kill -> unchanged; 16 spawn picks on `de_dust2_cz` return spots of both classes; `jointeam` answered "no teams". Prints
`tf_test_ffa: N passed, 0 failed`. Regression in the same build: `tf_mode_selftest`, `tf_bot_selftest`, `tf_hud_selftest`, `tf_test_tdm`, `tf_test_round`,
`tf_bomb_selftest` all pass.

### 7.3 Logged runs (test build `TF_EXPECT_KIND=test`, separate dist, agent runs without mouse capture or focus steal)

Base: `scripts\run.bat x64 +maxplayers 8 +tf_mode ffa +map de_dust2_cz`, `tf_bot_quota 6`.

| Run | Shows |
|---|---|
| Y1 bots fight each other | 3 min natural play: >= 10 `TFFFA kill` lines with `bot-killer=1 bot-victim=1`, >= 5 distinct bot killer/victim pairs; `TFBOT fire` lines with bot targets; no `holdfire why=teammate-in-line`, no `TFTEAM` line, no `friendly-damage`. |
| Y2 former teammates (bots) | First `+tf_mode tdm`: `tf_bot_add rebel - - Alpha`, `tf_bot_add rebel - - Bravo`, host `jointeam 1` -> `TFTEAM join ... team=rebel` for all three. Then `tf_mode ffa; changelevel de_dust2_cz`, re-add `tf_bot_add - - - Alpha` and `Bravo`. `tf_dev_bot_place` Alpha and Bravo 600 u apart facing each other: `TFBOT fire slot=<Alpha> target=<Bravo>` (and the reverse) and a `TFFFA kill` between them within 10 s; side-view screenshot of the exchange. |
| Y3 human kills a former teammate | Same server: Alpha placed in front of the host, `tf_dev_bot_pause 1`; the host shoots with real weapon fire: `TFFFA kill killer=1 victim=<Alpha> frags=1`; screenshots of the HUD (`YOU 1`) and the Tab scoreboard (host 1 kill). |
| Y4 frag limit and restart | Two humans (second client). `mp_ffa_fraglimit 10`, `tf_dev_ffa_score 1 9`, `tf_dev_ffa_kill <bot> 1` -> `end winner=1 why=frag-limit`; host screenshot `mission_success`, second client `mission_failed`; 5 s later `TFFFA start match=2`, `TFMAPRESET`, frags 0 on the scoreboard, every player respawned protected. |
| Y5 time-out | `tf_dev_ffa_score 2 5`, `tf_dev_ffa_score 3 5` (3 reaches later), `tf_dev_round_time 5` -> `winner=2 why=time-first-reach`; then at the next match start `tf_dev_round_when <m> live 0.5 server "tf_dev_round_time 2"` -> `winner=draw why=time-draw`, "Round draw" screenshot, no image. |
| Y6 respawn and protection | >= 10 `TFFFA respawn` lines `after=7.0x`; `Respawning in N` screenshot; `tf_dev_ffa_protect_seconds 30`: side-view screenshot of a white glow; shooting him: `damage blocked why=victim-protected`, health unchanged; default 3 s: `protect end after=3.0x why=time`. |
| Y7 spawns | developer 2: >= 20 `TFFFA spawn` lines with both `class=info_player_deathmatch` and `class=info_player_start`; no spawn with `nearest` < 128 except a logged telefrag. |
| Y8 crowded server (memory fix) | `+maxplayers 20`, `tf_bot_quota 18`, 3 min: every bot fires at least once (`TFBOT fire` per slot), >= 20 `TFFFA kill` lines; `tf_dev_bot_knows <bot>` shows `Seen` entries kept while 16 entries are in use; `TFBOT memory full` lines show only `dropped=server|heard`. |
| Y9 SP | `scripts\run.bat x64 +tf_mode ffa +map fy_dust_c11`: `TFGAMERULES ... mode=classic source=setting` and `TFMODE singleplayer: free-for-all ...`; no `TFFFA`; HL SP death flow. |
| Y11 config file | `dist\x64\tactical-force\tf_modes.cfg` present; start: `TFCONFIG exec tf_modes.cfg`; first match `TFFFA start ... timelimit=10 fraglimit=30`; with `+mp_ffa_fraglimit 50` on the command line -> `fraglimit=50` (the command line wins); `mp_ffa_fraglimit 500` at the console + `tf_dev_round_restart` -> `TFFFA setting mp_ffa_fraglimit=500 used=100`; `mp_ffa_timelimit 5` -> `used=10`; file renamed away -> `TFCONFIG missing ...` and the same 10 / 30. TDM the same with its two cvars. |
| Y12 score display at the top centre | Screenshots, FFA and TDM, at 1600x900 (default window), 1920x1080 and 1024x768 (`TF_WINDOW_SIZE`), `developer 0`: the three frames (score, limit, score) at the top centre with the radar (top left), 4 death notices and the TEST BUILD tag (top right) in view, nothing overlapping, the clock at the bottom centre where it always was; the last 10 s in red; the match-end mission image and "Round draw"; a dead human's `Respawning in N`. Bomb defuse screenshot: its clock at the bottom centre. Judged by eye. |
| Y10 regressions | TDM: 2 min with bots, `TFTDM kill`, `respawn`, `protect` lines byte-identical in format, `tf_test_tdm` passes; bomb defuse: one round (P15f lines unchanged); `+tf_mode classic` MP: `mode=classic`, HL respawn by button. |
| Real-build smoke | Real build, listen server `+tf_mode ffa` with bots, 3 min: kills, respawns, protection lines; `tf_dev_ffa_score` unknown command; no `Host_Error`. |

### 7.4 Existing tests that must change

- `client/tf_mode_selftest.cpp:57-58` `"FromSetting: classic, dm, ffa -> Classic"`: `Setting( "ffa", Mode::Classic, true )` becomes `Setting( "ffa",
  Mode::FreeForAll, true )` and the message `"FromSetting: classic, dm -> Classic; ffa -> FreeForAll"`. Reason: D1 moves the word `ffa` to the new mode.
  **Confirmed by the human 2026-12-04** (approved with Q-Y1).
- No other existing check changes: the two bot-memory capacity checks still hold under the rank rule; `HasTeams` checks gain a case only; the `TFRound` size
  is unchanged; `tf_hud_selftest` `TestTdmLayout` keeps all its checks (it lays out on the bottom clock, where the limit label is still above the frame,
  3.13) and the existing clock checks use `LayoutClock( m )`, which is unchanged.
- NPC death rule: not touched (no NPC change).

## 8. Contract

```cpp
// game_shared/tf_game_mode.h (changes)
enum class Mode : unsigned char { Classic = 0, BombDefuse = 1, TeamDeathmatch = 2, FreeForAll = 3 };	// TFMode wire value

// game_shared/tf_round_rules.h (change)
enum class Winner : unsigned char { None = 0, Rebel, SpecialForce, Draw, Player };	// Player: P15y, the winner slot is in TFRound byte 6

// game_shared/tf_ffa_rules.h (new)
namespace tf_ffa_rules
{
constexpr float kDefaultTimeLimitMin = 10.0f, kMinTimeLimitMin = 10.0f, kMaxTimeLimitMin = 30.0f;
constexpr int kDefaultFragLimit = 30, kMinFragLimit = 10, kMaxFragLimit = 100;
constexpr float kNoEnemy = 1.0e9f;
struct Rgb { unsigned char r, g, b; };
constexpr Rgb kGlowWhite = { 255, 255, 255 };	// TFM GamePlay_FreeForAll fm_set_rendering
float ClampTimeLimit( float minutes );	// 10..30, NaN -> 10
int ClampFragLimit( float value );	// 10..100, fractions cut, NaN -> 30
int FragDelta( bool live, bool killerIsOtherPlayer );	// +1 or 0
struct PlayerScore { int slot; int frags; unsigned reach; };	// reach: kill sequence of the last scored kill, 0 = none
enum class Why : unsigned char { None = 0, FragLimit, TimeScore, TimeFirstReach, TimeDraw };
struct Decision { tf_round_rules::Winner winner; int slot; Why why; };	// winner Player + slot, Draw, or None
Decision Decide( const PlayerScore *s, int n, int fragLimit, bool clockExpired );
int Leader( const PlayerScore *s, int n );	// slot, 0 when nobody scored
const char *WhyName( Why w );	// "frag-limit", "time-score", "time-first-reach", "time-draw"; "" otherwise
struct SpawnCand { bool free; float nearestEnemy; };
int PickSpawn( const SpawnCand *c, int n, float roll, bool &telefrag );	// index, -1 when n == 0
enum class Model : unsigned char { Terror = 0, Sas };
Model PickModel( int terrorCount, int sasCount, bool sasInstalled );
}

// game_shared/tf_mission_result.h (addition)
Result ResultForFfa( bool isWinner, bool draw );	// Success / Failed / None (draw)

// game_shared/bot/tf_bot_knowledge.h (additions)
constexpr int kServerKnowMax = 8;
int EvictionRank( const Entry &e, float now );	// 0 Server .. 5 fresh Seen
int NearestK( const float *dist, int n, int k, int *out );	// returns the count written

// server/gamerules/tf_mode.h (addition)
virtual int FragDelta( CBasePlayer *victim, CBaseEntity *killer, int defaultDelta ) const { return defaultDelta; }

// server/gamerules/tf_match_mode.h (new)
class CMatchModeBase : public ITfGameMode
{
public:
	CMatchModeBase();
	~CMatchModeBase() override;
	static CMatchModeBase *Active( void );
	void InitHUD( CBasePlayer *pl ) override;
	void Think() override;
#ifdef TF_DEV_TESTS
	void DevEndRound( void );
	void DevSetClock( float seconds );
	bool DevAddStep( int round, tf_round_rules::Phase phase, float delay, int target, const char *cmd );
#endif
protected:
	tf_round_rules::Phase m_phase; float m_phaseEnd, m_liveStart, m_liveEnd; int m_round; tf_round_rules::Winner m_winner;
	virtual void RoundThink( void ) = 0;
	virtual void EndRoundDev( void ) = 0;
	virtual void RoundBytes( int &b5, int &b6, int &b7 ) const = 0;	// TFRound bytes 5..7
	virtual void SendModeState( CBasePlayer *pl ) {}
	void SendRound( CBasePlayer *to );
	void SendMission( CBasePlayer *to, tf_mission_result::Result r );
	void CleanUpMapCommon( int &boxes, int &armouries, int &bodies );
	void RespawnDead( CBasePlayer *p );
};
// CTeamModeBase : public CMatchModeBase (team members unchanged; RoundBytes writes Rebel, SF, KillLimitByte())

// server/gamerules/tf_respawn_protect.h (new)
namespace tf_respawn_protect
{
struct Style { const char *logPrefix; bool (*glow)( CBasePlayer *pl, unsigned char rgb[3] ); const char *(*teamField)( CBasePlayer *pl ); };	// teamField null: no " team=" field
class Tracker
{
public:
	explicit Tracker( const Style &s );
	void Clear( void );
	void OnSpawn( CBasePlayer *pl, bool live, float protectSeconds );
	void OnDeath( CBasePlayer *pl );
	void OnDisconnect( CBasePlayer *pl );
	void EndForRestart( CBasePlayer *pl );
	bool IsProtected( const CBasePlayer *pl ) const;
	// each Live frame: protection ends, respawns due (respawn callback), countdown text to humans
	void Update( float now, float protectSeconds, bool (*inMatch)( CBasePlayer * ), void (*respawn)( CBasePlayer *, void * ), void *ctx );
	bool BlockDamage( CBasePlayer *victim, CBaseEntity *attacker, bool matchEnded );	// logs "<prefix> damage blocked ..." (1 s per attacker)
};
}

// server/gamerules/tf_ffa_mode.h (new)
namespace tf_ffa_mode
{
ITfGameMode *Create( void );
void RegisterCvars( void );	// mp_ffa_timelimit, mp_ffa_fraglimit; test build: tf_dev_ffa_score, tf_dev_ffa_kill, tf_dev_ffa_protect_seconds, tf_test_ffa
}

// server/bot/tf_bot_perception.h (addition)
bool IsHostile( CBasePlayer *bot, CBaseEntity *e );	// the one friend/foe gate (PlayerRelationship != GR_TEAMMATE, alive, not self)

// client/hud_panels.h (addition)
void HUD_DrawFfaScorePanel( int ownFrags, int topFrags, int fragLimit, bool localLeads );	// P15y: YOU | frag limit | TOP at the top centre
void HUD_DrawClockPanel( const char *text, int r, int g, int b );	// unchanged: the clock stays at the bottom (human 2026-12-04)
namespace hud_panels
{
ClockLayout ScoreAnchor( const Metrics &m );	// P15y: the bottom clock's sizes, box = the middle (limit) frame at the top centre: the two score frames are laid out around it (LayoutTdm)
Rect ScoreHudBounds( const Metrics &m );	// the three frames
Rect TopRightReserve( const Metrics &m );			// death notices + TEST BUILD tag corner
int DeathNoticeTop( const Metrics &m, const Rect &scoreHud );	// 32, or below the score frames when it meets the reserve
}

// server/game.cpp GameDLLInit (P15y 3.14): queue "exec tf_modes.cfg\n" once, log TFCONFIG
// content/tactical-force/tf_modes.cfg: mp_ffa_timelimit 10, mp_ffa_fraglimit 30, mp_tdm_timelimit 10, mp_tdm_killlimit 100 (commented, CRLF)
```

## 9. Acceptance criteria

1. `tf_mode ffa` on a multiplayer map runs Free-for-all (`TFGAMERULES ... mode=free-for-all source=setting`); `classic` / `dm` still run classic; bomb sites and the C4 are removed.
2. No teams: every player is `Unassigned`, `jointeam` says there are none, every player can damage and kill every other player (`mp_friendlyfire` is irrelevant).
3. Bots target and shoot every other player and every other bot, including bots that were teammates in a previous team mode on the same server; they never hold fire for a "teammate".
4. A kill of another player while the match is live adds 1 to the killer's frags; suicides and world deaths change nothing; frags and deaths restart at 0 with each match.
5. A player reaching `mp_ffa_fraglimit` wins at once; when `mp_ffa_timelimit` runs out the top score wins, a tie goes to the player who reached it first, 0 is a draw. The winner sees `mission_success`, every other human `mission_failed`; a draw shows "Round draw". 5 s later the map and scores reset and a new match starts on the same map.
6. A dead player respawns 7 s after death at a spawn of either class away from enemies, protected for 3 s with a white glow; his own damage counts.
7. The HUD shows the match clock, own frags, the top score and the frag limit; the scoreboard lists the players by frags.
7a. In team deathmatch and free-for-all the score display (three frames: score, kill / frag limit, score; no clock, no "FIRST TO" text) is at the top centre and overlaps neither the radar, the death notices nor the TEST BUILD tag; the round clock stays at the bottom centre in every mode (human 2026-12-04).
    notices nor the TEST BUILD tag; bomb defuse keeps its bottom clock.
7b. The time and frag limits come from `tf_modes.cfg` (10 min, 30 frags), can be overridden by the command line, console, menu or `server.cfg`, are
    clamped to 10..30 min and 10..100 frags with a log line, and apply at the next match.
8. With 18 or more bots every bot still fires (the memory fix).
9. Single-player is unchanged (`tf_mode ffa` runs classic with the `TFMODE singleplayer` line).
10. Team deathmatch and bomb defuse behave exactly as before (Y10, their self-tests).
11. Test-only commands exist only in the test build; the real-build smoke run passes with no `Host_Error`.

## 10. Questions: all answered (human, 2026-12-04)

- **Q-Y0 (gate):** the product owner writes `description.txt` (in progress). The only remaining block.
- **Q-Y1 Selection:** approved: new mode on `tf_mode ffa` (also `freeforall`); `ffa` leaves classic; the `tf_mode_selftest` change of 7.4 is confirmed.
- **Q-Y2 Default for maps:** approved: non-`de_` maps stay classic; no `sm_` prefix.
- **Q-Y3 Limits:** **changed by the human: "Number of kills and time will be in the configuration."** Cvars `mp_ffa_timelimit` / `mp_ffa_fraglimit`
  with 10 min / 30 frags shipped in `tf_modes.cfg`, ranges 10..30 / 10..100 clamped at match start (3.14).
- **Q-Y4 .. Q-Y12:** approved as proposed (suicides never subtract; tie to the first to reach; success / failed images; mixed models; 7 s respawn, 3 s
  protection, white glow; 15 s weapon stay; radar kept; spawns of both classes away from enemies; `YOU` / frag limit / `TOP` in three top-centre frames, the clock at the bottom).
- **New requirement:** "The scoreboard of TDM and FFA must be at the top center of the screen." Designed in 3.13 (TDM changes too).

## 11. Done when

Both builds compile clean (x64); `tf_mode_selftest`, `tf_bot_selftest`, `tf_hud_selftest` (with `TestScoreHudTop`, `TestClockStaysBottom`,
`TestDeathNoticeTop`), `tf_test_ffa` and the regression self-tests (`tf_test_tdm` included) pass; runs Y1-Y12 logged with the screenshots (former teammates
fighting, the human's kill on the HUD and scoreboard, the mission images, the white glow, the countdown, the draw text, the TDM and FFA match HUD at the top
centre at three resolutions with nothing overlapping, bomb defuse's clock unchanged) approved by the human; the real-build smoke passes;
`content/tactical-force/tf_modes.cfg` shipped; `TACTICAL_FORCE.md` updated (FFA, TDM HUD position, `tf_modes.cfg`); fork PR merged and tagged
`tf-base-145`; hl PR (gitlink, `tf_modes.cfg`, plan, evidence) merged.
