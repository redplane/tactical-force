# P15s — Team Deathmatch game mode: architecture design

- **Task:** P15s (`plans/2026-11-30_2026-12-04/p15s-team-deathmatch/`). New game mode `tf_mode tdm`.
- **Depends on:** **P15b** (mode strategy, `tf_mode`), **P15c** (teams, team spawns, models, scoreboard, `jointeam`, friendly fire), **P15f**
  (round phases, `TFRound`, clock), **P15h** (mission images), **P15j/P15l** (map reset, framed clock), **P15o** (bots, phase D random primary).
  All merged. Fork branch `tf/p15s-team-deathmatch` from **`tf-base-137`**, tag `tf-base-138`; hl branch `features/p15s-team-deathmatch`.
- **Status: READY.** The four answers in `description.txt` are final. Every coordinator default is settled below (section 0). No blocking question.
- **Author:** architect agent, 2026-12-04. Code at `tf-base-137`.
- **Reference (read only):** the human's own TFM plugin `cstrike\addons\amxmodx\scripting\examples\GamePlay_TeamDeathMatch.sma`
  (`fw_PlayerSpawnPost`: glow shell `kRenderFxGlowShell`, `kRenderNormal`, amount **16**, protection `PROTECTION_TIME` **3.0** s;
  `fw_PlayerTakeDamage`: only the *victim's* protection blocks damage, every player damage is blocked after the game end; `fw_PlayerKilled`:
  respawn task plus a respawn countdown for humans, not bots) and `TFM_MissionMessage.sma:276` (`TDM_game_over`: Rebel/T win -> the
  T-win images, CT win -> the CT-win images, a draw -> nothing).

## 0. Decisions (the coordinator defaults, settled)

| # | Topic | Decision |
|---|---|---|
| D1 | Selection | Only `tf_mode tdm` (also `teamdeathmatch`, any case, trimmed). No map prefix gives TDM (the table is unchanged). Wire value `Mode::TeamDeathmatch = 2`, log name `team-deathmatch`. |
| D2 | Settings | **`mp_tdm_timelimit`** (minutes, default **10**, clamped **10..30**, fractions kept, NaN -> 10) and **`mp_tdm_killlimit`** (default **100**, clamped **50..150**, fractions cut, NaN -> 100). Server cvars, both builds, read once at each match start (a change applies to the next match); a clamped value logs `TFTDM setting <name>=<raw> used=<value>`. HL's map-level `mp_timelimit` / `mp_fraglimit` (default 0) keep their meaning (map change). `mp_freezetime`, `mp_roundtime`, `mp_maxrounds`, `mp_round_restart_delay` are bomb-defuse only. |
| D3 | Match flow | Phases reuse `tf_round_rules::Phase`: `Idle` (nobody on a team, no clock) -> `Live` (the match clock) -> `Ended` (**5 s**, `kEndSeconds` = the P15h image hold) -> restart -> `Live`. No freeze. A match runs with one team empty (as P15f Q-F1b): a lone player sees the clock run out to a 0-0 draw and a restart. |
| D4 | Scoring (Q4) | A death adds 1 to the killer's team only when the killer is a player on a team and the victim is on the *other* team. Suicide, world, fall, team kill (only possible with `mp_friendlyfire 1`), a team-change death and every kill outside `Live` score nothing. Per-player frags/deaths stay the HL rules (scoreboard only). |
| D5 | Win | Each frame in `Live`: a team at or over the kill limit wins (`kill-limit`). Clock out: the higher score wins (`time-score`); equal and above 0: the team that made the **first enemy kill of the match** wins (`time-first-kill`; the team is recorded at the time of the kill, a later team change does not move it); 0-0 (or equal with no first kill, only reachable by the dev score command): **draw** (`time-draw`). |
| D6 | Match end (Q2) | Win: the P15h images per player (winning team `mission_success`, losing team `mission_failed`, bots and unassigned nothing). Draw: centre text **"Round draw"**, no image. Player-vs-player damage is blocked in `Ended` (TFM). Dead players wait. After 5 s: restart. |
| D7 | Restart | Team scores 0, first kill cleared, **per-player frags and deaths 0** (ScoreInfo to all), the shared map clean-up (weaponboxes, armouries, corpses, `tf_map_reset::RestoreAll`, `TFMapReset`), every player on a team respawns fresh (`RespawnDead`: alive or dead; humans the USP loadout, bots their rolled primary), clock restarted with the latched settings. Same map, no intermission. |
| D8 | Respawn (Q3) | Automatic, **7.0 s after death** (`kRespawnDelay`), at the player's team spawn (P15c `GetPlayerSpawnSpot`), in `Live` only. `FPlayerCanRespawn` is always false in TDM, so no button press respawns early (bots' fire press too) and the HL death cam never starts. The mode respawns through the shared `RespawnDead` (the body was copied to the body queue by `PlayerDeathThink` long before 7 s; if not, logged `body=0`). A dead **human** gets the centre text `Respawning in N` once per second (N = 7..1); bots get none (TFM). Weapons are dropped on death by the existing `PackDeadPlayerItems` (weaponbox lifetime unchanged, 120 s) and can be picked up. |
| D9 | Respawn loadout (Q3) | Humans: `TF_GiveDefaultLoadout` (USP + reserve) as every spawn. Bots: the same plus `tf_bot_manager::OnBotSpawn` rolls the class primary on every spawn, exactly as in classic today (TDM never calls `RoundStartBegin` / `OnRoundStart`). |
| D10 | Protection (Q3) | Every spawn of a player on a team while the phase is `Live` (respawn, match restart, late joiner) starts **3.0 s** of protection (`kProtectSeconds`). While protected: **damage whose attacker is a player is refused** (every weapon; also self). World damage (falls, `trigger_hurt`, the spawn telefrag of `PickSpot`) still applies. **Damage dealt *by* a protected player counts** (the human's TFM plugin did the same; the protection is short and spawns are team-separated). The protection ends at 3 s, at death, at disconnect and at a restart (which starts a new one). |
| D11 | Glow (Q3) | While protected: `pev->renderfx = kRenderFxGlowShell`, `rendermode = kRenderNormal`, `renderamt = 16` (TFM), `rendercolor` **Special Force (0 70 255) blue, Rebel (220 20 20) red**; all reset to 0 when the protection ends. The P13q anti-wallhack overrides it with shadow-only for a hidden player (a glow never shows through a wall). **PrimeXT's studio renderer has no glow-shell pass** (only `gl_scene.cpp` passes `renderamt` through): this task adds one (section 3.6). Colours and thickness are judged on screenshots. |
| D12 | Bots | Unchanged team behaviour: `PlayerRelationship` (P15c) already makes teammates non-hostile, so bots never target teammates; `GetMissionFacts` stays the default (no mission), so they roam and `HuntEnemy` with the lenient server knowledge (P15o Q-B12). One addition: a bot does not pick a **protected** enemy as its fight target (it still knows and pre-aims at it), via `ITfGameMode::IsSpawnProtected`. A protected bot may fire (D10). |
| D13 | HUD | The P15l framed clock (bottom centre) shows the match time left `mm:ss` (red in the last 10 s); a score frame of the same height on each side: **left Special Force, right Rebel**, label (`SF` / `REB`, 5x7 code font) and a 3-digit score in the team HUD colour (SF 110 165 255, Rebel 255 110 90); above the clock a small label `FIRST TO <limit>` (code font, soft white). Shown in `Live` and `Ended` (in `Ended` the clock frame hides, the scores stay). Final look tuned on screenshots. |
| D14 | Scoreboard | TDM is a team mode on the client (`tf_game_mode::HasTeams`): both team rows always shown, SF first, P15c colours. A TDM team row shows the **team score** (from `TFRound`) in the kills column (not the frag sum) and the average ping as classic; the bomb-defuse "wins" column stays bomb-defuse only. |
| D15 | SP | Multiplayer only (human-decided exception, like bomb defuse): in single-player `tf_mode tdm` runs classic with `TFMODE singleplayer: team-deathmatch is multiplayer only, using classic map=<m> source=setting`. |
| D16 | Bomb sites | Removed as in every non-bomb-defuse mode (`KeepsBombSites` false, P15b 3.5; the C4 is filtered at load). |

## 1. Goal

A multiplayer Team Deathmatch mode: two teams (Special Force, Rebel) score enemy kills toward a kill limit inside a match clock; the winner is shown
with the mission images, then the map and scores reset and a new match starts; dead players respawn after 7 s with 3 s of glowing protection.

## 2. Findings

- `CBombDefuseMode` (`server/gamerules/tf_mode.cpp`, ~830 lines) holds both the **team machinery** (team index, models, auto-assign, `jointeam`,
  `RequestTeam`, team spawns with `PickSpot`, relationship, friendly fire, TeamInfo resend, disconnect) and the **round machinery** (phase fields,
  `SendRound`, `SendMission`, the per-player mission images, the map clean-up, `RespawnDead`, the dev step pump and dev clock). Only the C4,
  bomb state, late-join window, survivors' keep and the CS win table are bomb specific. This task factors the shared part out (3.1); bomb-defuse
  behaviour and every bomb-defuse log line stay byte-identical.
- Respawn: `PlayerDeathThink` only respawns through `FPlayerCanRespawn` + a button; bomb defuse already respawns from the mode (`RespawnDead`).
- Bot respawn: `CTfBot::RunDead` presses fire when `DEAD_RESPAWNABLE`; with `FPlayerCanRespawn` false it never is, and the mode respawns it.
- `TF_GiveDefaultLoadout` + `OnBotSpawn` in `CHalfLifeMultiplay::PlayerSpawn` already give the Q3 loadouts.
- The client's team checks are `gHUD.m_tfMode == 1` (scoreboard, clock); radar team logic is server-side by `m_tfTeam` (works unchanged).
- `TFRound` (7 bytes) carries phase, seconds left, round, winner and two team counts (bytes): it fits TDM scores (<= 150).
- No existing test asserts behaviour that TDM changes (the mode self-tests only gain checks).

## 3. Design

### 3.1 Shared team-round base (`server/gamerules/tf_team_mode.{h,cpp}`, new)

`CTeamModeBase : ITfGameMode` takes, unchanged in behaviour, everything of `CBombDefuseMode` that is not bomb specific: `HasTeams`,
`GetTeamIndex`, `PlayerModelKey/Path`, `AssignTeam`, `ClientCommand` (jointeam), `RequestTeam`, `GetPlayerSpawnSpot` + `PickSpot`,
`PlayerRelationship`, `FPlayerCanTakeDamage` (friendly fire; the bomb blast exemption becomes the virtual `TeamDamageExempt()`, true in bomb
defuse while `tf_bomb::BlastInProgress()`), `InitHUD` (TFMode, TeamInfo, `SendRound`), `Think` (dev pump, `RoundThink()` unless
`g_fGameOver`, TeamInfo every 3 s), `ClientDisconnected` (team cleared), and the round tools: phase fields, `m_round`, `m_score[3]` (bomb defuse:
round wins; TDM: team kills), `SendRound`, `SendMission`, `SendMissionResults(winner)` (the per-player P15h images + `TFMISSION` line),
`CleanUpMapCommon` (weaponboxes, armouries, `bodyque` hidden, `tf_bomb_vis::Reset`, `tf_map_reset::RestoreAll`, `TFMapReset`, `TFMAPRESET`
line), `RespawnDead`, `PlayersOnTeams`, `CountTeams`, the late-join flag `m_joined`, and (test build) `DevEndRound`, `DevSetClock`,
`DevAddStep` / `DevPump`. A static `Active()` replaces `CBombDefuseMode::Active()` so `tf_dev_round_restart`, `tf_dev_round_time` and
`tf_dev_round_when` work in **both** team modes (in TDM "round" = match number; `restart` ends the match as a draw now).

`CBombDefuseMode : CTeamModeBase` keeps the bomb events, C4, `CountRound`, `HandleJoiners`, `RespawnSurvivor`, `StripC4`, its `RoundThink`,
`StartRound` and `EndRound` (calling the base helpers), `GetMissionFacts`, `CanHavePlayerItem`, `SkipSpawnLoadout`, `KeepsBombSites`.
`tf_mode::RoundFrozen()` stays bomb-defuse only.

### 3.2 Pure rules (`game_shared/tf_tdm_rules.{h,cpp}`, new; both DLLs)

Clamps (D2), `ScoreFor` (D4), `MatchScore` + `AddKill` (first kill recorded once), `Decide` (D5, the order: kill limit (both over: higher score,
equal: first kill, none: draw), then clock), `RespawnDue` / `RespawnCountdown` (D8), `Protected` (D10), `DamageBlock` (D10 + D6:
`MatchEnded` blocks player damage), `GlowColour` / `HudColour` (D11, D13), `WhyName`. Contract in section 7.

### 3.3 `CTeamDeathmatchMode : CTeamModeBase` (`server/gamerules/tf_tdm_mode.{h,cpp}`, new)

| Hook | Behaviour |
|---|---|
| `Kind` / `GetGameDescription` | `TeamDeathmatch` / `"Tactical Force - Team Deathmatch"`. |
| `OnLevelStart` | `tf_map_reset::Seal()`; per-player arrays cleared. |
| `RoundThink` | `Idle`: a player on a team -> `StartMatch`. `Live`: nobody on a team -> `Idle`; respawn every dead team player whose `RespawnDue`; send the countdown text to dead humans when N changes; end the protection of players past `Protected`; `Decide` -> `EndMatch`. `Ended`: after `kEndSeconds` -> `StartMatch` (or `Idle` if nobody). |
| `PlayerSpawn` | phase `Live` and player on a team: protection start (`m_protectUntil`, glow on, log). |
| `PlayerKilled( victim, killer )` | protection/glow off; `m_deadAt = now`; in `Live`: `ScoreFor` -> `AddKill`, `SendRound` to all, `TFTDM kill` / `nokill` line. The decision is taken in the same frame's `Think`. |
| `FPlayerCanRespawn` | always false (D8). |
| `FPlayerCanTakeDamage` | base friendly-fire answer, then `DamageBlock` (victim protected / match ended); a block logs `TFTDM damage blocked` (rate-limited 1 s per attacker). |
| `IsSpawnProtected` | `m_protectUntil[idx] > now`. |
| `ClientDisconnected` | protection and timers of the slot cleared, then the base. |
| `StartMatch` | D7; phase set to `Live` **before** the respawns (so they are protected); latched settings; `TFTDM start` line; `SendRound`. |
| `EndMatch( decision )` | phase `Ended`, `m_phaseEnd = now + 5`, winner; `SendMissionResults` or "Round draw"; `TFTDM end` line; `SendRound`. |
| `KillLimitByte` | the latched kill limit (bomb defuse: 0). |

`tf_mode::Create` returns `CTeamDeathmatchMode` for `Mode::TeamDeathmatch` (via `tf_tdm_mode::Create()`); `tf_mode::RegisterCvars` registers
`mp_tdm_timelimit`, `mp_tdm_killlimit` and the TDM dev commands.

### 3.4 Messages

`TFRound` grows from 7 to **8** bytes: + `byte kill limit` (0 in bomb defuse). In TDM: phase Idle/Live/Ended, seconds left (match clock, or the
end delay), round = match number, winner, Rebel score, SF score, kill limit. Sent `MSG_ALL` on every phase change and every scored kill, `MSG_ONE`
in `InitHUD` (a late joiner sees the scores). `TFMode` carries 2. `TFMission` unchanged.

### 3.5 Client

- `tf_game_mode::HasTeams(Mode)` (BombDefuse, TeamDeathmatch) replaces `m_tfMode == 1` where it means "teams" (scoreboard rows, order, colours,
  `ShowTeamRow`); `== 1` stays where it means the bomb (bomb notify, radar sites, bomb clock, wins column).
- `hud_round_clock.cpp`: reads the 8th byte into `gHUD.m_tfKillLimit`; draws in bomb defuse as today; in TDM draws D13 via the new pure layout
  `hud_panels::LayoutTdm` (score frames left and right of the clock frame, same height and baseline, gap = the clock padding, symmetric about the
  screen centre; limit label centred above the clock) and `HUD_DrawTdmScorePanel`.
- `scoreboard.cpp`: D14.

### 3.6 Glow-shell render pass (client renderer, fork only; the engine is not touched)

After the solid studio list, every visible studio entity with `curstate.renderfx == kRenderFxGlowShell` (not in shadow/subview passes, never the
view model, never a shadow-only entity) draws its meshes a second time with the `GLOW_SHELL` directive of `glsl/forward/scene_studio_vp.glsl`
/ `scene_studio_fp.glsl`: bones and skinning as the scene pass, position pushed along the vertex normal by `renderamt * kShellUnitsPerAmt`
(GoldSrc convention; start 0.1 u per unit -> 1.6 u at 16), colour `rendercolor` times a rim term `0.35 + 0.65 * (1 - |N.V|)^2`, additive
blend (`GL_ONE, GL_ONE`), depth test on, depth write off. The shader handle is cached per material (`mstudiomaterial_t::forwardGlowShell`,
`ShaderGlowShellForward`). Test build: `tf_dev_glowshell_units` overrides `kShellUnitsPerAmt` for the screenshot tuning.

### 3.7 Logs (both builds)

`TFTDM start match=<n> players=<n> rebels=<n> sf=<n> timelimit=<min> killlimit=<n> t=<s>` · `TFTDM setting <cvar>=<raw> used=<v>` ·
`TFTDM kill match=<n> killer=<i> victim=<i> team=<rebel|sf> score=<r>-<s> first=<0|1>` · `TFTDM nokill killer=<i> victim=<i>
why=<self|world|teammate|unassigned|not-live>` · `TFTDM end match=<n> winner=<rebel|sf|draw> why=<kill-limit|time-score|time-first-kill|time-draw|dev>
score=<r>-<s> first=<rebel|sf|none> t=<s>` · `TFTDM restart removed boxes=<n> armouries=<n> bodies=<n>` (+ the shared `TFMAPRESET`) ·
`TFTDM respawn player=<i> team=<t> after=<s> bot=<0|1> body=<0|1>` · `TFTDM protect start player=<i> team=<t> colour=<r g b> seconds=<s>` ·
`TFTDM protect end player=<i> after=<s> why=<time|death|disconnect|restart>` · `TFTDM damage blocked attacker=<i> victim=<i>
why=<victim-protected|match-ended>` · `TFTDM idle` · client `TFROUND client ... limit=<n>` · bot `TFBOT skip-target slot=<i> enemy=<i>
why=protected` (aiconsole, once per enemy life).

## 4. Database / API / environment

Database: none. API: none. Environment variables: none, no secrets. **Server cvars** (both builds): `mp_tdm_timelimit` (10), `mp_tdm_killlimit`
(100), clamps in D2. **Test build only** (`#ifdef TF_DEV_TESTS`): `tf_dev_tdm_score <rebel> <sf>` (set the team scores; the first kill is not
changed), `tf_dev_tdm_kill <victim> <killer>` (kills the victim with the killer credited through the real `Killed` -> `PlayerKilled` path, bypassing
the damage rules), cvar `tf_dev_tdm_protect_seconds` (0 = 3 s; e.g. 30 for glow screenshots), cvar `tf_dev_glowshell_units`, server self-test
`tf_test_tdm`; the existing `tf_dev_round_time`, `tf_dev_round_restart`, `tf_dev_round_when`, `tf_dev_kill` now also drive TDM.

## 5. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/tf_game_mode.{h,cpp}` | `Mode::TeamDeathmatch = 2`; words `tdm`, `teamdeathmatch`; `Name` "team-deathmatch"; `HasTeams(Mode)`; `Resolution::requested`; SP downgrade of TDM. |
| `game_shared/tf_tdm_rules.{h,cpp}` (new) | 3.2. |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | add `game_shared/tf_tdm_rules.cpp`. |
| `server/gamerules/tf_mode.h` | `virtual bool IsSpawnProtected( const CBasePlayer *pl ) const { return false; }`; `tf_mode::Create` comment. |
| `server/gamerules/tf_team_mode.{h,cpp}` (new) | `CTeamModeBase` (3.1). |
| `server/gamerules/tf_mode.cpp` | `CBombDefuseMode` derives from the base; `Create` TDM; dev commands via `CTeamModeBase::Active()`; register the TDM cvars/commands. |
| `server/gamerules/tf_tdm_mode.{h,cpp}` (new) | `CTeamDeathmatchMode`, `tf_tdm_mode::Create`, `RegisterCvars`, TDM dev commands, `tf_test_tdm`. |
| `server/gamerules/gamerules.cpp` | SP downgrade log names `res.requested`. |
| `server/user_messages.cpp` | `TFRound` size 8. |
| `server/bot/tf_bot_perception.cpp` | skip a protected enemy as fight target (D12). |
| `client/hud.h`, `client/hud_round_clock.cpp` | `m_tfKillLimit`; TDM drawing. |
| `client/hud_panels.h`, `client/hud_panels.cpp`, `client/hud_panels_draw.cpp` | `LayoutTdm`, `HUD_DrawTdmScorePanel`. |
| `client/scoreboard.cpp` | D14. |
| `client/render/gl_studio.h`, `client/render/gl_studio_draw.cpp`, `client/studio_material.h` | glow-shell pass (3.6). |
| `game_dir/glsl/forward/scene_studio_vp.glsl`, `scene_studio_fp.glsl` | `GLOW_SHELL` directive. |
| `client/tf_mode_selftest.cpp`, `client/hud_panels_selftest.cpp` | section 6. |
| `TACTICAL_FORCE.md` | "Team deathmatch (P15s)" (settings, flow, scoring, respawn, protection, glow, HUD, logs, dev commands); "Game modes (P15b)" table gains `tdm`. |

hl: this design, `implementation-plan.md`, the evidence folder, the gitlink bump. No FGD, back-weapon, ground-row or NPC change (no weapon, no NPC).

## 6. Tests to define

**Self-tests** (client, test build):

| Command / test | Branches |
|---|---|
| `tf_mode_selftest` `TestModeTdmSetting` | `tdm`, `TDM`, ` tdm `, `teamdeathmatch` -> TeamDeathmatch known; `td`, `tdmx`, `tdm x` unknown -> Classic. |
| `TestModeTdmResolve` | `tdm` on `de_x` / `fy_x` MP -> TDM/setting; `tdm_x` with no setting -> Classic/default; SP `tdm` -> Classic, `spDowngraded`, `requested` TDM; SP `de` -> `requested` BombDefuse; `Name(TDM)`; `HasTeams` (BD, TDM true; Classic, (Mode)9 false); `KeepsBombSites(TDM)` false. |
| `TestTdmClamps` | time: NaN, -1, 5, 10, 12.5, 30, 45, +inf -> 10, 10, 10, 10, 12.5, 30, 30, 30; kills: NaN, -5, 49, 50, 99.9, 150, 151 -> 100, 50, 50, 50, 99, 150, 150. |
| `TestTdmScoreFor` | enemy kill each way -> killer's team; self; world (killer Unassigned); teammate; victim Unassigned -> none. |
| `TestTdmMatchScore` | first `AddKill` records the team; later kills of the other team leave it; `AddKill(Unassigned)` no change. |
| `TestTdmDecide` | below limit, clock running -> None; Rebel / SF at limit -> win `kill-limit`; both over: higher wins, equal -> first kill, equal no first -> draw; clock out: higher Rebel / higher SF -> `time-score`; equal > 0 with first Rebel / first SF -> `time-first-kill`; equal > 0 no first -> draw; 0-0 -> draw `time-draw`. |
| `TestTdmTiming` | `RespawnDue` 6.99 false, 7.0 true, NaN false, negative false; `RespawnCountdown` 0 -> 7, 0.01 -> 7, 6.5 -> 1, 7 -> 0; `Protected` 0 true, 2.99 true, 3.0 false, negative false, NaN false. |
| `TestTdmDamageBlock` | world attacker -> None (also protected victim); player attacker + protected victim -> VictimProtected (self too); protected attacker -> None (damage counts, D10); match ended + player attacker -> MatchEnded; match ended + world -> None. |
| `TestTdmColours` | SF glow blue, Rebel glow red, Unassigned -> false; HUD colours likewise. |
| `tf_hud_selftest` `TestTdmLayout` | at 640x480, 1600x900, 1920x1080, 3840x2160: both score frames have the clock's height and y, do not overlap it, are mirror images about the screen centre, lie inside the screen; the limit label is above the clock frame. |

**Server self-test** `tf_test_tdm` (test build; needs TDM, a living player 1 and a bot on each team): `FPlayerCanRespawn` false; after a forced
respawn `IsSpawnProtected` true and `renderfx/rendercolor/renderamt` set to the team glow; `FPlayerCanTakeDamage` false from an enemy to the
protected player, true from the protected player to an unprotected enemy; after the protection end (spawn time moved back) glow cleared and
damage allowed; a teammate still refused (`mp_friendlyfire 0`); `tf_dev_tdm_kill` of an enemy adds 1 to the killer's team, a self kill adds 0.
Prints `tf_test_tdm: N passed, 0 failed`. Regression in the same build: `tf_mode_selftest`, `tf_bomb_selftest`, `tf_test_round`, `tf_bot_selftest`,
`tf_hud_selftest` all pass.

**Logged runs** (test build `TF_EXPECT_KIND=test`, `scripts\run.bat x64 +maxplayers 8 +tf_mode tdm +map de_dust2_cz`, bots `tf_bot_quota 5`,
agent runs without mouse capture or focus steal, separate dist):

| Run | Shows |
|---|---|
| T1 kill limit + restart | `mp_tdm_killlimit 50`; natural bot play ~2 min: `TFTDM kill` lines on both teams, no `TFBOT friendly-damage`; `tf_dev_tdm_score 49 10`, then `tf_dev_tdm_kill <sf bot> <rebel bot>` -> `end winner=rebel why=kill-limit`; screenshots: host on Rebel sees `mission_success` (and a second human client on SF sees `mission_failed`); 5 s later `TFTDM start match=2`, scores 0-0, `TFMAPRESET`, every player respawned, frags 0 on the scoreboard; HUD screenshot before and after. |
| T2 time win | `tf_dev_tdm_score 3 5`, `tf_dev_round_time 5` -> `winner=sf why=time-score`. |
| T3 tie-break | at a match start: `tf_dev_tdm_kill <rebel bot> <sf bot>` (first=sf), `tf_dev_tdm_score 4 4`, `tf_dev_round_time 5` -> `winner=sf why=time-first-kill`. |
| T4 0-0 draw | `tf_dev_round_when <match> live 0.5 server "tf_dev_round_time 2"` (no kill can happen: everyone is protected for 3 s) -> `winner=draw why=time-draw`, "Round draw" screenshot, no image, restart. |
| T5 7 s respawn | >= 10 `TFTDM respawn` lines (humans via `tf_dev_kill 1`, bots by play) with `after=7.0x`; screenshot of `Respawning in N`; the host respawns with the USP only; bots' `TFBOT ... primary` lines on respawn. |
| T6 protection and glow | `tf_dev_tdm_protect_seconds 30`: screenshots (side view, 1600x900) of a Special Force bot glowing blue and a Rebel bot glowing red; shooting a protected enemy: `damage blocked why=victim-protected`, its health unchanged; then default 3 s: `protect end after=3.0x why=time` and damage applies after. |
| T7 late joiner / jointeam | a second human client joins mid-match: spawns at once, protected, receives the current scores; `jointeam 2` from Rebel: death, no score change, respawn after 7 s at the Special Force spawn. |
| T8 SP fallback | `scripts\run.bat x64 +tf_mode tdm +map fy_dust_c11` (single-player): `TFGAMERULES ... mode=classic source=setting` and the `TFMODE singleplayer: team-deathmatch ...` line; no `TFTDM`, no clock, HL SP death flow. |
| T9 bomb-defuse regression | `+map de_dust2_cz` (no `tf_mode`), 2 rounds (one with `tf_dev_round_time 5`): the P15f/P15h/P15l lines unchanged (`TFROUND start/live/end`, `TFMISSION`, `TFMAPRESET`), C4 given, clock and bomb icon as before. |
| Real-build smoke | real build, listen server `+tf_mode tdm` with bots, 3 minutes: TFTDM kills, respawns, protection lines; `tf_dev_tdm_score` is an unknown command; no `Host_Error`. |

**Existing tests that must change:** none (checks are added only; the TFRound size is not asserted anywhere).
NPC death rule: not touched (no NPC change).

## 7. Contract

```cpp
// game_shared/tf_game_mode.h (changes)
enum class Mode : unsigned char { Classic = 0, BombDefuse = 1, TeamDeathmatch = 2 };	// TFMode wire value
bool HasTeams( Mode m );	// BombDefuse, TeamDeathmatch
struct Resolution { Mode mode; Source source; Missing missing; bool spDowngraded; Mode requested; };	// requested: before the SP downgrade

// game_shared/tf_tdm_rules.h
namespace tf_tdm_rules
{
using tf_teams::Team;
using tf_round_rules::Winner;
constexpr float kDefaultTimeLimitMin = 10.0f, kMinTimeLimitMin = 10.0f, kMaxTimeLimitMin = 30.0f;
constexpr int kDefaultKillLimit = 100, kMinKillLimit = 50, kMaxKillLimit = 150;
constexpr float kRespawnDelay = 7.0f, kProtectSeconds = 3.0f, kEndSeconds = 5.0f;	// kEndSeconds == tf_mission_result::kHoldSeconds
constexpr int kGlowAmount = 16;	// TFM fm_set_rendering amount
float ClampTimeLimit( float minutes );	// 10..30, NaN -> 10
int ClampKillLimit( float value );	// 50..150, fractions cut, NaN -> 100
Team ScoreFor( Team killer, Team victim, bool selfOrWorld );	// the scoring team, Unassigned = none
struct MatchScore { int rebel, sf; Team firstKill; };
void AddKill( MatchScore &s, Team scorer );	// +1; firstKill set once; Unassigned: no change
enum class Why : unsigned char { None = 0, KillLimit, TimeScore, TimeFirstKill, TimeDraw };
struct Decision { Winner winner; Why why; };
Decision Decide( const MatchScore &s, int killLimit, bool clockExpired );
const char *WhyName( Why w );	// "kill-limit", "time-score", "time-first-kill", "time-draw"; "" otherwise
bool RespawnDue( float secondsDead );	// >= 7; NaN / negative false
int RespawnCountdown( float secondsDead );	// ceil( 7 - s ) clamped 0..7
bool Protected( float secondsSinceSpawn, float protectSeconds );	// 0 <= s < protect
enum class Block : unsigned char { None = 0, VictimProtected, MatchEnded };
Block DamageBlock( bool attackerIsPlayer, bool victimProtected, bool matchEnded );
struct Rgb { unsigned char r, g, b; };
bool GlowColour( Team t, Rgb &out );	// SF 0 70 255, Rebel 220 20 20; false otherwise
bool HudColour( Team t, Rgb &out );	// SF 110 165 255, Rebel 255 110 90; false otherwise
}

// server/gamerules/tf_mode.h (addition)
virtual bool IsSpawnProtected( const CBasePlayer *pl ) const { return false; }

// server/gamerules/tf_team_mode.h
class CTeamModeBase : public ITfGameMode
{
public:
	CTeamModeBase();
	~CTeamModeBase() override;
	static CTeamModeBase *Active( void );
	bool HasTeams() const override { return true; }
	int GetTeamIndex( const char *teamName ) override;
	const char *PlayerModelKey( CBasePlayer *pl ) const override;
	const char *PlayerModelPath( CBasePlayer *pl ) const override;
	void AssignTeam( CBasePlayer *pl ) override;
	bool ClientCommand( CBasePlayer *pl, const char *cmd ) override;
	bool RequestTeam( CBasePlayer *pl, int arg, const char *why ) override;
	bool GetPlayerSpawnSpot( CBasePlayer *pl, CBaseEntity *&spot ) override;
	int PlayerRelationship( CBaseEntity *pl, CBaseEntity *target, int defaultAnswer ) override;
	bool FPlayerCanTakeDamage( CBasePlayer *pl, CBaseEntity *attacker, bool defaultAnswer ) override;
	void InitHUD( CBasePlayer *pl ) override;
	void Think() override;
	void ClientDisconnected( CBasePlayer *pl ) override;
#ifdef TF_DEV_TESTS
	void DevEndRound( void );			// ends the round / match as a draw now (why "dev")
	void DevSetClock( float seconds );
	bool DevAddStep( int round, tf_round_rules::Phase phase, float delay, int target, const char *cmd );
#endif
protected:
	tf_round_rules::Phase m_phase; float m_phaseEnd, m_liveStart, m_liveEnd; int m_round;
	tf_round_rules::Winner m_winner; int m_score[3]; bool m_joined[33];
	virtual void RoundThink( void ) = 0;
	virtual void EndRoundDev( void ) = 0;		// DevEndRound's mode-specific draw
	virtual bool TeamDamageExempt( void ) const { return false; }
	virtual int KillLimitByte( void ) const { return 0; }
	void SendRound( CBasePlayer *to );
	void SendMission( CBasePlayer *to, tf_mission_result::Result r );
	void SendMissionResults( tf_round_rules::Winner w );
	void CleanUpMapCommon( int &boxes, int &armouries, int &bodies );
	void RespawnDead( CBasePlayer *p );
	int PlayersOnTeams( void );
	void CountTeams( CBasePlayer *except, int counts[3] );
};

// server/gamerules/tf_tdm_mode.h
namespace tf_tdm_mode
{
ITfGameMode *Create( void );
void RegisterCvars( void );	// mp_tdm_timelimit, mp_tdm_killlimit; test build: tf_dev_tdm_score, tf_dev_tdm_kill, tf_dev_tdm_protect_seconds, tf_test_tdm
}

// client/hud_panels.h (addition)
struct TdmLayout { Rect sf, rebel, limitLabel; };
TdmLayout LayoutTdm( const Metrics &m, const ClockLayout &clock, int limitLabelW );
```

## 8. Acceptance criteria

1. `tf_mode tdm` on a multiplayer map runs Team Deathmatch (`TFGAMERULES ... mode=team-deathmatch source=setting`); no map prefix selects it; bomb sites and the C4 are removed.
2. Players are on Special Force / Rebel with P15c spawns, models, auto-assign and `jointeam`; friendly fire stays off.
3. Only enemy kills add 1 to the killer's team; suicides, world deaths, team kills and team changes never change a team score.
4. A team reaching `mp_tdm_killlimit` (default 100, 50..150) wins at once; at the end of `mp_tdm_timelimit` (default 10 min, 10..30) the higher score wins, equal scores go to the team of the match's first enemy kill, 0-0 is a draw ("Round draw", no image). Setting changes apply at the next match.
5. At the match end the winners see `mission_success`, the losers `mission_failed`; ~5 s later scores and the map reset and everyone respawns on the same map.
6. A dead player respawns automatically 7 s after death at his team spawn (humans see a countdown); a human gets the USP loadout, a bot its random primary; dropped weapons can be picked up.
7. Every spawned player is immune to player damage for 3 s and glows blue (Special Force) or red (Rebel) for exactly that time; his own damage counts.
8. The HUD shows the match clock with both team scores and the kill limit; the scoreboard shows the team scores.
9. Bots fight only enemies and keep playing across respawns and restarts.
10. In single-player `tf_mode tdm` runs classic with the `TFMODE singleplayer` line.
11. Bomb defuse behaves exactly as before (T9 and its self-tests).
12. Test-only commands/cvars exist only in the test build; the real build smoke run passes with no `Host_Error`.

## 9. Done when

Both builds compile clean (x64); `tf_mode_selftest`, `tf_hud_selftest`, `tf_test_tdm` and the regression self-tests pass; runs T1-T9 logged with the
screenshots (mission images, HUD, scoreboard, both glow colours, countdown, draw text) approved by the human; real-build smoke passes;
`TACTICAL_FORCE.md` updated; fork PR merged and tagged `tf-base-138`; hl PR (gitlink, plan, evidence) merged.
