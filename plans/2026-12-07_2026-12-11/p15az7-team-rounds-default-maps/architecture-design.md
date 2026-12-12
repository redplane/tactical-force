# P15az.7: team rounds on fy_, aim_ and cs_ maps: architecture design

- **Task:** P15az.7 (`plans/2026-12-07_2026-12-11/p15az7-team-rounds-default-maps/`). Feature F15az.7 (the human's answer of 2026-12-11: "Default game play
  is team round" on fy_, aim_, cs_ and de_ maps).
- **Depends on:** P15az.1 (the shared elimination rows of the round decision). Builds on P15b (modes), P15c (teams), P15f / P15h / P15j (rounds, mission
  image, map reset), P15o (bots), P15ax.3 / P15ax.4 (best of N, next map, Create server form), P15as.5 (melee-only spawn).
- **Branches:** fork `tf/p15az7-team-rounds` from the latest `tf-base-N` (after P15az.1); hl `features/p15az7-team-rounds`.
- **Status: READY.** The existing self-test checks that change (section 8.2) pin the old "fy_ / aim_ / cs_ = deathmatch" behaviour that the human's answer
  replaces; they are the direct consequence of his decision and are listed for the record (the coordinator relays them with this design).
- **Author:** architect agent, 2026-12-11. No production code.

## 0. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | A new mode or bomb defuse without a bomb | A new mode **`tf_game_mode::Mode::Elimination = 4`** (wire value of `TFMode`; name `"elimination"`, game description "Tactical Force - Team Rounds"). The round machinery moves out of `CBombDefuseMode` into a shared base **`CTeamRoundModeBase : CTeamModeBase`**; `CBombDefuseMode` keeps only the bomb (mission) on top of it, and **`CEliminationMode : CTeamRoundModeBase`** has no mission. | One round implementation for every team-round map (SP/MP and code-reuse rules); a bomb-defuse mode with "no bomb" flags would scatter `if( hasBomb )` through 700 lines, and its name, its bomb-site filter and the bots' mission facts would all be wrong on fy_. |
| D2 | Which maps | `FromMapName`: `de_` -> BombDefuse; `fy_`, `aim_`, `cs_` -> Elimination (cs_ still reports `Missing::Hostage` in the log: its mission is not implemented); every other name -> Classic (as_, es_ keep their "not implemented" log). | The human's list. as_ / es_ / awp_ / ka_ / unprefixed maps were not named; they keep deathmatch (a one-row change later). |
| D3 | Setting words | `tf_mode` `elimination`, `rounds`, `teamrounds` -> Elimination (source `setting`). | A host can force team rounds on any map, like `de` / `tdm` / `ffa`. |
| D4 | The round decision without a mission | `tf_round_rules::DecideElimination( const Counts &c, bool clockExpired, bool roundsWithOneTeam )`: nobody on a team -> none; one-team rule off and one team empty -> none; the elimination rows of P15az.1 (`Eliminated( c, false )`: sf-eliminated, rebels-eliminated, all-dead, a team of one included); then the clock expired -> **Draw, `Why::TimeUp`** (new, name `"time-up"`). The mode passes `roundsWithOneTeam = true`, like bomb defuse. | Counter-Strike: on a map with no objective, time running out is a round draw. On cs_ maps CS gives the Terrorists the round when the hostages are not rescued, but with no hostages that would reward hiding; a draw is the fair default and becomes the hostage rule when hostages exist. |
| D5 | Single-player | **Elimination becomes Classic in SP** (`Resolve` downgrades it like bomb defuse, team deathmatch and free-for-all; log `TFMODE singleplayer: elimination is multiplayer only, using classic map=<name> source=<prefix|setting>`). SP fy_ / aim_ keep the melee-only spawn (that rule is map-based, mode-independent). | Rounds need two teams of players. In SP there is one player, and his opponents are NPCs, which are not on a team, do not respawn and are not counted by the round rules; bots (which would fill the teams) are multiplayer only (human 2026-12-03). The human already recorded this exception for bomb defuse (2026-12-03); team rounds are the same kind of rule, so the same exception applies. Every gameplay rule inside a round (weapons, damage, the shield, loadouts) stays shared and identical. |
| D6 | Bots | `CEliminationMode::GetMissionFacts` returns `hasMission = false` with the real phase, round and clock (so the bots' mission code, which needs bomb sites, stays off and they hunt and roam as in team deathmatch, and the freeze is respected through the shared `g_roundFrozen`). `tf_bot_manager::RoundStartBegin` / `OnRoundStart` are called by the shared base, so the round primary roll (skipped on melee-only maps) is unchanged. | Bots already fight the other team in team modes; nothing new to teach them. |
| D7 | The melee-only rule | Unchanged and mode-independent: `tf_loadout_server::Equip` applies it at every equip, including the shared base's round restart. | P15as.5 already re-equips at a bomb-defuse round start (proved on de_ with `tf_dev_melee_only 1`). |
| D8 | Create server form | `DefaultPlay` becomes `{ BombDefuse = 0, Deathmatch = 1, MeleeTeamRounds = 2, TeamRounds = 3 }` (value 2 was MeleeDeathmatch, which no map produces any more); labels "bomb defuse", "deathmatch", "team rounds, melee only", "team rounds"; `RoundsActive( Default, map )` true for de_, fy_, aim_, cs_. OK still writes `tf_rounds_target` when the Rounds rows are active. | The form must tell the truth about what Default plays (P15ax.4). |
| D9 | Next map | Unchanged: the next map is a random one of the same prefix kind (P15ax.3), so a fy_ match goes on to another fy_ map. | |
| D10 | Evidence runs that need deathmatch on fy_ | Other tasks' evidence runs in MP on `fy_dust_c11` that relied on respawning now set `+tf_mode classic`. Proposed wiring note (CLAUDE.md and the three agent blocks, next to the fy_ / aim_ melee note): "On fy_, aim_, cs_ maps a multiplayer game plays team rounds (P15az.7); an evidence run that needs deathmatch respawns sets `tf_mode classic`." The coordinator applies it with the human's approval of this design. | Keeps later evidence runs from stalling on "the dead wait for the next round". |

## 1. Goal

A Default multiplayer game on a fy_, aim_ or cs_ map plays Counter-Strike team rounds decided by elimination and the round clock, through one shared
round base used by bomb defuse too.

## 2. Database / API / environment

Database: none. API: none. Network: `TFMode` carries the new value 4 (a byte; old clients do not exist: the handshake requires the same build).
`TFRound`, `TFMission`, `TeamInfo` unchanged. Environment variables: none. Cvars: none new (`tf_mode` gains words).

## 3. Contract

### 3.1 `game_shared/tf_game_mode.{h,cpp}`

```cpp
enum class Mode : unsigned char { Classic = 0, BombDefuse = 1, TeamDeathmatch = 2, FreeForAll = 3, Elimination = 4 };
bool HasTeams( Mode m );		// BombDefuse, TeamDeathmatch, Elimination
bool PlaysTeamRounds( Mode m );		// P15az.7: BombDefuse and Elimination (P15az.2's team score display, the round clock, the Create server Rounds rows ask this)
// FromMapName: de_ -> BombDefuse; fy_ / aim_ / cs_ -> Elimination (cs_: missing = Hostage); as_ / es_ -> Classic with their missing mode; else Classic
// Resolve: Elimination is downgraded to Classic in single-player (spDowngraded, requested = Elimination)
const char *Name( Mode m );		// + "elimination"
```

`FromSetting`: `elimination`, `rounds`, `teamrounds` -> Elimination. The prefix source rule (`isPrefix`) includes fy_ and aim_.

### 3.2 `game_shared/tf_round_rules.{h,cpp}`

```cpp
enum class Why : unsigned char { None = 0, TargetBombed, BombDefused, SfEliminated, RebelsEliminated, AllDead, TargetSaved, TimeUp };	// TimeUp appended
Decision Eliminated( const Counts &c, bool bombPlanted );	// P15az.1: rows 4 to 6 (shared by Decide and DecideElimination)
Decision DecideElimination( const Counts &c, bool clockExpired, bool roundsWithOneTeam );	// D4
const char *WhyName( Why w );	// + "time-up"
```

### 3.3 Server modes (`server/gamerules/`)

- New `tf_team_round_mode.{h,cpp}`: `class CTeamRoundModeBase : public CTeamModeBase` with everything round-related now in `CBombDefuseMode` (phases,
  `m_inRound`, `HandleJoiners`, `CountRound`, `RoundThink`, `GoIdle`, `GoLive`, `EndRound`, `StartRound`, `RespawnSurvivor`, `FPlayerCanRespawn`,
  `SkipSpawnLoadout`, the target latch and `CheckMatch`, `RoundBytes` / `KillLimitByte` = the target, `EndRoundDev`), with protected hooks:

```cpp
protected:
	virtual tf_round_rules::Decision DecideRound( const tf_round_rules::Counts &c, bool clockExpired ) = 0;	// bomb: Decide( c, bomb state, ... ); elimination: DecideElimination
	virtual bool ClockStopped( void ) const { return false; }		// bomb: a planted bomb stops the clock
	virtual void OnRoundRestart( int &removed ) {}				// bomb: remove planted bombs, strip the C4
	virtual void OnRoundStarted( CBasePlayer **rebels, int nRebels ) {}	// bomb: give the C4 to a random Rebel
	virtual void OnRoundEnded( const tf_round_rules::Decision &d ) {}	// bomb: hide the bomb icon
	virtual const char *MatchKind( void ) const = 0;			// "bomb-defuse" / "elimination" (RequestMatchEnd, logs)
```

- `CBombDefuseMode : CTeamRoundModeBase` keeps the bomb events, bomb sites, bomb facts and the hooks above; **behaviour and log lines unchanged**.
- New `CEliminationMode : CTeamRoundModeBase` (in `tf_mode.cpp` next to the others or its own file): `Kind() Elimination`, description "Tactical Force - Team
  Rounds", `DecideRound` = `DecideElimination( c, clockExpired, true )`, `MatchKind` "elimination", `GetMissionFacts` (D6), `KeepsBombSites` false.
- `tf_mode::Create( Mode::Elimination )` returns it. `tf_mode::RoundFrozen()` reads the shared base's freeze flag.

### 3.4 Client

- `client/hud_round_clock.cpp`: the bomb-defuse branch (clock, freeze colour, "BEST OF N") runs for `PlaysTeamRounds( mode )`; the bomb-state parts read
  `m_tfBombState`, which stays 0 on elimination maps.
- P15az.2 `tf_score_panel::PanelFor`: Teams for `PlaysTeamRounds( mode )` in Freeze / Live / Ended (the coordinator already told its developer; if P15az.2
  merges first with a de_-only rule, this task changes that one line and its test case).
- Minimap: the bomb-site filter (`SetBombSiteMode`) stays bomb-defuse-only (unchanged: `KeepsBombSites( Elimination )` false).

### 3.5 Create server (`game_shared/tf_create_server.{h,cpp}`, `menu/tf_create_server_menu.cpp`)

`DefaultPlay`, `DefaultPlayFor`, `DefaultPlayLabel`, `MapEntry`, `RoundsActive` as D8; the form needs no layout change (the rows already exist).

## 4. Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_game_mode.{h,cpp}` | 3.1 |
| `game_shared/tf_round_rules.{h,cpp}` | 3.2 (`Eliminated` itself is added by P15az.1) |
| `server/gamerules/tf_team_round_mode.{h,cpp}` (new), `server/gamerules/tf_mode.{h,cpp}` | 3.3 |
| `server/CMakeLists.txt` | the new file |
| `game_shared/tf_create_server.{h,cpp}`, `menu/tf_create_server_menu.cpp` | 3.5 |
| `client/hud_round_clock.cpp` (and P15az.2's `tf_score_panel.cpp` if needed) | 3.4 |
| `client/tf_mode_selftest.cpp`, `client/tf_bomb_selftest.cpp`, `client/tf_create_server_selftest.cpp` | section 8 |
| `game/primext/TACTICAL_FORCE.md` | "Game modes": the table row; new section "Team rounds on fy_, aim_, cs_ (P15az.7)"; "Create server": the labels |
| hl: `CLAUDE.md` and the three agent wiring blocks | the D10 note, after approval |

## 5. Edge cases

- One human, no bots, on fy_ in MP: he is put on a team, round 1 starts; he dies -> the other (empty) team wins (P15az.1), mission failed, restart.
- Nobody on a team (only spectators / unassigned): Idle, no clock (as bomb defuse).
- The melee-only rule with `tf_dev_melee_only 0` (test build): full loadouts at every round start.
- A cs_ map with hostage entities: they are kept by the map filter (as today) and do nothing; the log names the missing hostage mode.
- A late joiner after 20 s waits as a dead player (no respawn), as bomb defuse.
- `changelevel` from fy_ to de_: the mode is re-resolved per map (unchanged).
- A level with no team spawn points: `CTeamModeBase::GetPlayerSpawnSpot` falls back as today (logged once).

## 6. SP / MP

Inside a round every gameplay rule is the shared one. The rounds themselves are MP only (D5, recorded exception, same as bomb defuse 2026-12-03); SP
evidence shows the unchanged classic play and the melee-only spawn on fy_.

## 7. Logs

`TFGAMERULES ... mode=elimination source=prefix map=fy_dust_c11`; `TFMODE singleplayer: elimination is multiplayer only, using classic ...`; the TFROUND lines of
bomb defuse (no give-c4 line; `TFROUND restart removed bombs=0 ...` keeps its form) with `why=time-up` for a clock draw; `TFROUND match end ...`.

## 8. Tests

### 8.1 New self-test cases (test build)

- `tf_mode_selftest`: `FromMapName` fy_dust_c11 / FY_x / aim_map / cs_office -> Elimination (cs_ with Missing::Hostage); de_ -> BombDefuse; awp_india,
  as_oilrig, es_trinity, crossfire -> Classic; `FromSetting` elimination / rounds / teamrounds / ROUNDS; `Resolve` MP fy_ -> Elimination/prefix, SP fy_ ->
  Classic downgraded with requested Elimination, `tdm` on fy_ -> TeamDeathmatch; `HasTeams` and `PlaysTeamRounds` for all five modes; `Name( Elimination )`.
- `tf_bomb_selftest` `TestRoundDecideElimination`: a Rebel alive and every Special Force dead -> Rebel; the mirror; a lone Rebel dead with nobody on SF ->
  SF; both teams dead -> draw; clock expired with both alive -> Draw/TimeUp; elimination beats the clock; nobody on a team -> none; one-team rule off with
  one team empty -> none; `WhyName( TimeUp ) == "time-up"`.
- `tf_create_server_selftest`: the new `DefaultPlayFor` / labels / `MapEntry` / `RoundsActive` cases.

### 8.2 Existing tests that must change (consequence of the human's answer; listed for the record)

| Test | Today | After |
|---|---|---|
| `client/tf_mode_selftest.cpp:78` cs_ / as_ / es_ -> Classic | cs_ expected Classic + Hostage | cs_ expected Elimination + Hostage; as_ / es_ unchanged |
| `client/tf_mode_selftest.cpp:80` fy_ aim_ awp_ dm_ ka_ -> Classic | fy_ and aim_ Classic | fy_ and aim_ Elimination; awp_ dm_ ka_ unchanged |
| `client/tf_mode_selftest.cpp:99`, `:100`, `:116`, `:141`, `:257` (Resolve on cs_x / fy_x with no setting) | Classic, not downgraded (SP and MP) | MP: Elimination/prefix; SP: Classic, `spDowngraded` true, requested Elimination; line 141 `requested == Mode::Classic` becomes Elimination; line 257 "no setting in single-player is unchanged" becomes "is downgraded" for fy_x (the check keeps an unprefixed map for the unchanged case) |
| `client/tf_create_server_selftest.cpp:50-62` (`TestDefaultPlay`, `RoundsActive`) | cs_ deathmatch, fy_ / AIM_ MeleeDeathmatch, label "deathmatch, melee only", `MapEntry` "fy_dust_c11: deathmatch, melee only", Rounds only on de_ | cs_ TeamRounds, fy_ / AIM_ MeleeTeamRounds, labels per D8, `MapEntry` "fy_dust_c11: team rounds, melee only", Rounds active on de_ / fy_ / aim_ / cs_ |

The developer runs the full self-test before the change and lists any other failure of this kind in the PR (for example a bot or loadout test that
started an MP fy_ scenario expecting respawns).

### 8.3 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, 1600x900, no mouse capture)

1. Self-tests green.
2. MP `fy_dust_c11` `+maxplayers 6`, two bots per team: `TFGAMERULES mode=elimination`; round 1 starts; knives only (`TFLOADOUT equip ... map-rule=melee-only`,
   `TFBOT loadout ... skipped why=melee-only-map`); a dead bot does not respawn until the restart; a team wiped -> `TFROUND end winner=<team>
   why=<..>-eliminated`, mission images; the armouries back (`TFROUND restart ... armouries=<n>`); screenshots of the clock and the top-centre team score.
3. `tf_dev_round_time 3` -> `why=time-up` draw, "Round draw" text.
4. The host alone on a team, no bots: `tf_dev_kill 1` -> the round ends (P15az.1 on an elimination map).
5. A cs_ map (if none is installed, copy a test map to `cs_tftest.bsp` in the worktree dist only): full loadouts, the same rounds, `Missing::Hostage` log line.
6. Create server form (`tf_dev_createserver state` / `map`): the labels of de_, fy_, aim_, cs_ and another map; Rounds rows active for the first four.
7. Match end after the target (`+tf_rounds_target 5`, `tf_dev_round_restart rebel` x3): `TFROUND match end`, `TFNEXTMAP kind=fy_`.
8. SP `fy_dust_c11`: `TFMODE singleplayer: elimination is multiplayer only, using classic`; NPC play as before; melee-only spawn.
9. Regression: MP `de_dust2_cz` bomb defuse round (plant, explode, defuse) with unchanged log lines; MP `+tf_mode tdm` on fy_ unchanged.
10. Real-build smoke: SP and MP fy_ and de_ load, no `Host_Error`.

## 9. Done when

Every self-test passes (8.2 changes as listed); x64 test and real builds succeed; the evidence of 8.3 is in the plan; bomb defuse is unchanged; fork PR
merged and tagged; hl gitlink bumped; TACTICAL_FORCE.md and (after approval) the D10 note updated.
