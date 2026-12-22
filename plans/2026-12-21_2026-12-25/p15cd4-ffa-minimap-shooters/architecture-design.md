# P15cd.4: In Free For All a shooter within 25 m shows on the minimap: architecture design

- **Task:** P15cd.4 (`plans/2026-12-21_2026-12-25/p15cd4-ffa-minimap-shooters/`). Derived from the human's requirement 4 (2026-12-22). Multiplayer
  only (single-player has no other players; its NPC markers are unchanged).
- **Depends on:** none. Independent of P15cd.1 to P15cd.3 (no shared file).
- **Branches:** fork `tf/p15cd4-ffa-minimap-shooters` from the latest `tf-base-N` (tf-base-314 at writing); hl `features/p15cd4-ffa-minimap-shooters`.
- **Status: BLOCKED — awaiting human confirmation** of the existing self-test changes listed below: they pin the P15by.1 rule "FFA shows no player
  marker", which the human's requirement reverses. Q4.1 (the classic mode) and Q4.2 (bots) have designed defaults and do not block.
- **Author:** architect agent, 2026-12-22. Code read at fork `8bfaca53` (tf-base-314). No production code.

## Goal

The radar policy of a multiplayer game play without teams treats every other player as an enemy, so the P15by.1 heard-shot reveal (25 m, 3 s, frozen
at the firing position, flashed and dead hearers excluded) works in Free For All exactly as in the team game plays.

## Findings (code)

- The policy: `tf_radar_rules::PolicyFor( multiplayer, hasTeams, coop )` (`game_shared/tf_radar_rules.cpp:14`): MP without teams (FFA, classic) gets
  `{ teammates false, heardEnemies false, monsters false }`; that was the P15by.1 decision D3 ("FFA: nothing for players"), approved then.
- Even with `heardEnemies` on, FFA would still show nothing, because every relation goes through teams: FFA players are `tf_teams::Team::Unassigned`
  (`server/gamerules/tf_ffa_mode.cpp:80`), so `Hears` returns `Unassigned` (`tf_radar_rules.cpp:63`), the send loop requires `teamed`
  (`server/tf_radar.cpp:564`) and `RelationOf( ... ) == Enemy` (line 568), and the dev audit checks the same (`tf_radar.cpp:790`, 796).
- The client draws whatever enemy entries the server sends (`client/minimap_markers.cpp:421`, red, frozen); it has no mode filter. No client change.
- The bots' shot news (`BotGetsShotNews`) follows `policy.heardEnemies && Heard`; the bot-team sharing (`ShareShotNews`) uses team relations, so with
  no teams nobody is told by a teammate.

## Decisions

| # | Decision |
|---|---|
| D4.1 | `Policy` gains `everyoneEnemy`. `PolicyFor`: MP without teams and not coop -> `{ teammates false, heardEnemies true, monsters false, everyoneEnemy true }`. MP with teams, SP and coop: unchanged (`everyoneEnemy` false). |
| D4.2 | New `RelationIn( policy, indexA, teamA, indexB, teamB )`: with `everyoneEnemy`, two different valid player indices are `Enemy` and the same index `None`; otherwise `RelationOf( teamA, teamB )`. Every relation test in the radar server (send loop, bomb-carrier side, audit) uses it. |
| D4.3 | `Hears` and `RevealBook::NoteShot` take a trailing `bool everyoneEnemy = false`: when true, the team checks (`Unassigned`, `Teammate`) are skipped; Self, Dead, Suppressed, Far, Flashed apply as today, in the same order. `CTFRadar::OnShot` passes `pol.everyoneEnemy`. |
| D4.4 | Send loop (`CTFRadar::Think`, `tf_radar.cpp:564`): a living receiver gets heard enemies when `pol.heardEnemies && alive && ( teamed || pol.everyoneEnemy )`; the enemy test is `RelationIn`. Teammates stay team-only (FFA has none). The bomb-carrier candidate stays `pol.teammates`-gated (no bomb in FFA). |
| D4.5 | Same range, hold and flash rule as the team game plays: the cvars `tf_radar_shot_hear_range_m` (25) and `tf_radar_reveal_hold` (3) are shared, no FFA-specific setting. |
| D4.6 | Anti-wallhack (P13q): only the frozen firing position of a heard shot is sent, as in the team game plays; no live position, no new data. |
| D4.7 | Bots (Q4.2 default): a bot that hears a shooter in FFA learns him (`BotGetsShotNews` is true once `heardEnemies` is on). `ShareShotNews` unchanged: no teammates, nobody else told. A human is never told by a bot. |
| D4.8 | The classic mode (Q4.1 default): it is the other team-less multiplayer mode and P15by.1 treated it like FFA; D4.1 covers it the same way. |
| D4.9 | The dev audit (`tf_radar.cpp` audit, test build): "no player entry for an unassigned receiver" becomes "... unless the policy is everyone-enemy"; the enemy check uses `RelationIn`. The `TFRADARPOLICY` line gains `everyone=<0|1>`. |

## Open questions for the human (do not block; the defaults are designed)

- **Q4.1** The human named free-for-all. The classic mode (no teams; reached only with `tf_mode classic` from the console, not a Create Server game
  play) behaved like FFA in P15by.1. **Proposed default: it gets the same reveal** (one rule for "no teams").
- **Q4.2** P15by.1 said "free-for-all: no change for bots". With the reveal on, a bot that hears a shot within 25 m learns the shooter's firing position,
  as in the team game plays (the bot knows what a human's minimap would show him). **Proposed default: yes.** Alternative: humans only.

## Database changes / API changes / Environment variables

None (no new cvar; the existing range and hold cvars apply).

## Contract

```cpp
// game_shared/tf_radar_rules.h
struct Policy { bool teammates; bool heardEnemies; bool monsters; bool everyoneEnemy; };	// P15cd.4: everyoneEnemy = MP without teams (FFA, classic)
Policy PolicyFor( bool multiplayer, bool hasTeams, bool coop );
Relation RelationIn( const Policy &p, int indexA, int teamA, int indexB, int teamB );	// everyoneEnemy: different valid indices -> Enemy, same -> None; else RelationOf( teamA, teamB )
HearResult Hears( const Member &hearer, int shooter, int shooterTeam, const float shotPos[3], float rangeU, bool suppressed, bool everyoneEnemy = false );
// RevealBook
int NoteShot( int shooter, int shooterTeam, const float pos[3], float now, const Member *members, int n, float rangeU, bool suppressed, HearResult *results,
	bool everyoneEnemy = false );
```

## Files to change (fork `redplane/PrimeXT`)

- `game_shared/tf_radar_rules.h`, `.cpp` (D4.1 to D4.3).
- `server/tf_radar.cpp` (D4.3, D4.4, D4.9; `OnShot`, the send loop in `Think`, `LogPolicy`, the `tf_test_radar_audit` audit, the `tf_test_radar_shot` policy).
- `client/minimap_selftest.cpp` (tests below).
- `game/primext/TACTICAL_FORCE.md`: the minimap section (FFA now reveals heard shooters). hl: gitlink bump, this plan, evidence.

## Tests to define

Client self-test `tf_minimap_selftest` (`client/minimap_selftest.cpp`, test build):
- `TestRadarPolicy`: MP + teams unchanged (`everyoneEnemy` false); MP without teams -> heard enemies and everyone-enemy, no teammates, no monsters;
  SP -> monsters only; coop without teams -> monsters only, `everyoneEnemy` false; coop with teams -> all three, `everyoneEnemy` false.
- New `TestRelationIn`: everyone-enemy: (1, team 0) vs (2, team 0) Enemy, (1) vs (1) None, index 0 or 33 None; team policy: falls back to
  `RelationOf` (1/1 Teammate, 1/2 Enemy, 0/1 None).
- New `TestHearsEveryoneEnemy`: unassigned members, shooter 1 at the origin: a hearer at 20 m Heard, at 30 m Far, flashed Flashed, dead Dead, the
  shooter Self, suppressed Suppressed; the same members without the flag: Unassigned (today's behaviour kept for team policies).
- New `TestRevealBookFfa`: `NoteShot( ..., everyoneEnemy true )` records the 20 m hearer, not the 30 m one; `Classify` Heard within 3 s, Hidden after.
- `TestBotShotNews`: under the FFA policy a Heard bot gets the news; under SP it does not.
- `TestShareShotNews`: unassigned bots under the FFA policy: nobody is told besides the hearer (no teammates).

Existing tests that must change (the reason the task is BLOCKED):

| Test | Today | Change | Why |
|---|---|---|---|
| `TestRadarPolicy` "MP without teams (FFA, classic) -> nothing" (`minimap_selftest.cpp:597-598`) | nothing | heard enemies + everyone-enemy | requirement 4 reverses P15by.1 D3 |
| `TestBotShotNews` "no news under the FFA / classic and SP policies" (line 770) | FFA no news | FFA news, SP none | Q4.2 default |

In-game evidence (test build, `scripts\run.bat`, `TF_LOADOUT_DIR` scratch):
1. MP `+maxplayers 6 +tf_mode ffa +map de_dust2_cz +tf_bot_quota 4`: `TFRADARPOLICY mode=ffa teammates=0 enemies=1 monsters=0 everyone=1`; a bot firing
   within 25 m: red marker screenshot, `TFRADARHEAR ... result=heard`, `TFRADARREVEAL ... state=heard` then `hidden why=expired` after 3 s; a bot firing
   beyond 25 m: no marker (`result=far`); the host flashed: `result=flashed`; the radar audit (`tf_test_radar_audit`) PASS.
2. The same in TDM: unchanged (one screenshot, the audit PASS).
3. Single-player `+map` a map with NPCs: the NPC markers unchanged.
4. Real-build smoke run (quiet engine.log, no Host_Error).

## Done when

The self-tests and the radar audit pass; the FFA evidence shows the reveal within 25 m and none beyond; TDM and SP unchanged; x64 real and test builds
are clean; the real-build smoke run is clean; `TACTICAL_FORCE.md` updated.


## Resolved by the human (2026-12-22, "Approve all")

All questions of this design are resolved as proposed (the designed defaults stand), and the existing-test changes it lists are approved. Decided by the human 2026-12-22.
