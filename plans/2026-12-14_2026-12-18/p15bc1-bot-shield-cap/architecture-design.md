# P15bc.1: the number of shield bots follows the team size: architecture design

- **Task:** `p15bc1-bot-shield-cap/`. Feature **F15bc.1** (human 2026-12-15; goal Q1-Q10).
- **Depends on:** none in P15bc. Builds on P15bb.6 (bot shield carriers, done, tf-base-231). Independent of P15bc.2 (see 8 for the shared files).
- **Branches:** fork `tf/p15bc1-bot-shield-cap` from the latest `tf-base-N` (tf-base-231 today); hl `features/p15bc1-bot-shield-cap`.
- **Status: READY - 5.3 confirmed by the main session on the human's authorization, 2026-12-15** (the existing self-test `TestBotShieldCount` and two stages of `tf_test_botshieldcarry` pin the
  P15bb.6 "1 or 2" rule that this task replaces: the human asked for exactly that change).
- **Author:** architect agent, 2026-12-15. No production code.

## 0. What the code does today (tf-base-231)

- `tf_bot::ShieldCountRoll( roll )` (`game_shared/bot/tf_bot_shieldcarry.cpp`) returns 1 for a roll below 0.5, else 2 (NaN -> 1); `kShieldMaxCount` = 2.
- `server/bot/tf_bot_manager.cpp`: `DrawShieldCount( group, scope, round )` (line 100) draws with `ShieldCountRoll`, applies the test cvar
  `tf_dev_bot_shieldcount` (-1 random, 0..2 forced), stores `g_shieldCount[group]` and logs `TFBOT shield-count team=.. count=.. scope=.. round=..`.
  `ShieldCountFor( group )` (line 112) draws on first use and then keeps the count (`g_shieldCountDrawn`): respawn modes keep it for the whole map.
  `AssignShieldCarriers` (line 925, called first in `OnRoundStart`) draws per team at every round start (line 942) and picks carriers with `PickCarriers`
  (rolls array sized `kShieldMaxCount`). `GiveBotKit` gives the shield kit to a round pick, or (respawn modes, late joiner) when `SpawnTakesShield(
  LivingBotCarriers( group, self ), ShieldCountFor( group ))`. `ShieldPickupOk` uses the same count for the ground pick-up. `LevelStart` resets it all.
- Nobody counts the people of a team: the count never depends on the team size. This is the human's report (team of 4, 2 shield bots).
- What already satisfies this task: `SpawnTakesShield` and `MayPickUpShield` already refuse at or above the count and never strip (AC6, AC7 for respawn
  modes); `LivingBotCarriers` only counts bots, so a human with a shield never uses up the count (AC8); `ShieldsOn` keeps as_ and fy_ / aim_ out (AC9).

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | The table | Pure `ShieldCapRow( people )`: row 0 = 0..3 people, row 1 = 4..8, row 2 = 9..16, row 3 = 17..24, row 4 = 25 or more (a negative input is row 0). `ShieldCapOfRow( row )` = 1, 1, 2, 3, 4. `ShieldRowName( row )` = `1-3`, `4-8`, `9-16`, `17-24`, `25+` (the log). `kShieldMaxCount` becomes 4. | Q4 reading; AC1, AC2. |
| D2 | The draw | Pure `ShieldCountDraw( people, roll )`: row 0 -> 1 when `roll < kShieldSmallTeamChance` (0.30), else 0; other rows -> `floor( roll x ( cap + 1 ))`, clamped to 0..cap (every whole number 0..cap equally likely). A NaN or negative roll -> 0 (the safe side: no shield); a roll of 1 or more -> the row's top value (cap for rows 1-4, 0 for row 0). Replaces `ShieldCountRoll`, which is removed. | Q1, Q2; AC1, AC2. |
| D3 | Who are "people" | Server `ShieldPeopleOf( group )`: every connected client 1..maxClients that is a player, not an HLTV proxy (`FL_PROXY`) and not a bot being kicked; in a team mode only those whose `m_tfTeam` is the group (Rebel 1, Special Force 2; Unassigned never counts); in classic and free-for-all (group 0) every such client. Dead players count; a human holding a shield counts. | Q5, Q6; AC8. The game has no spectator team: an Unassigned player in a team mode is "not yet on a team". |
| D4 | Round modes (bomb defuse, elimination) | Unchanged timing: `AssignShieldCarriers` draws per team at every round start, now with `ShieldCountDraw( ShieldPeopleOf( group ), roll )`, then picks `min( count, eligible )` (`PickCarriers` unchanged; its rolls array grows to 4). A join or leave during the round changes nothing (the round's count is kept; a late joiner uses `SpawnTakesShield` against it, as today). The round start re-issues every living bot's kit (P15bb.6 D4: a non-carrier gets the rolled primary, which replaces a shield it kept from the previous round), so a round's bot carriers equal its pick: this is the round kit, not a strip in the sense of AC7. | Q7; AC3 (at most 1 in every round for a team of 4), AC4. |
| D5 | Respawn modes (team deathmatch, classic, free-for-all) | The first draw stays at the first bot kit of the map (`ShieldCountFor`). New: the manager remembers the row it drew for (`g_shieldRow[group]`, -1 = none). Pure `ShieldCountRedraw( drawnRow, people )` = `drawnRow < 0 \|\| ShieldCapRow( people ) != drawnRow`. `ShieldCountFor` redraws (scope `redraw`) when it is true; and the manager checks every drawn group once per second (`Frame`, respawn modes only), so a join, leave or team change is logged when it happens, not only at the next spawn. Within the same row the count is kept. | Q7; AC5. |
| D6 | A smaller count | No code takes a shield away: a carrier keeps it until it dies (respawn modes) or the next round kit (round modes, D4). `SpawnTakesShield` and `MayPickUpShield` (unchanged) refuse while living bot carriers >= count, so no new bot gets one until the carriers are below the count. Count 0: no bot takes or picks one up. | Q8, Q9; AC6, AC7. |
| D7 | The test cvar | `tf_dev_bot_shieldcount` (test build) accepts -1 (the random rule) or a forced 0..4 (was 0..2). A forced count still logs people and row. | Regression runs. |
| D8 | as_, fy_ / aim_ | Unchanged (`ShieldsOn`, `ShieldBotsAllowed`): the VIP is outside the count, melee-only maps have no shield bot. | Q10; AC9. |
| D9 | The log | `TFBOT shield-count team=<rebel\|sf\|all> people=<n> row=<1-3\|4-8\|9-16\|17-24\|25+> cap=<c> count=<k> scope=<round\|map\|redraw> round=<n>` (both builds). The `shield-carrier` and `shield-skip` lines are unchanged. | AC10. |

## 2. Database / API / network / environment

None. No new real-game cvar (the table is the human's rule). Test build: `tf_dev_bot_shieldcount` range widened (D7). No version change.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_shieldcarry.{h,cpp}` (pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr int kShieldMaxCount = 4;			// was 2: the top row of the table
constexpr int kShieldRowCount = 5;
constexpr float kShieldSmallTeamChance = 0.30f;		// row 0 (1-3 people): 1 shield bot with this chance, else none
int ShieldCapRow( int people );				// D1: 0 (<= 3), 1 (4-8), 2 (9-16), 3 (17-24), 4 (>= 25)
int ShieldCapOfRow( int row );				// D1: 1, 1, 2, 3, 4; a row outside 0..4 is clamped
const char *ShieldRowName( int row );			// D1: "1-3", "4-8", "9-16", "17-24", "25+"
int ShieldCountDraw( int people, float roll );		// D2: row 0 -> roll < 0.30 ? 1 : 0; else floor( roll * ( cap + 1 )) clamped to 0..cap; NaN / negative -> 0
bool ShieldCountRedraw( int drawnRow, int people );	// D5: true when nothing was drawn (-1) or the people moved into another row
// removed: int ShieldCountRoll( float roll );
// unchanged: ShieldMapRule, kShieldPickupRange, ShieldBotsAllowed, ShieldCountPerRound, CarrierCand, PickCarriers, SpawnTakesShield, ShieldPickupIn, MayPickUpShield
}
```

The header comment is updated (the count follows the team size).

### 3.2 Server (`server/bot/tf_bot_manager.{h,cpp}`)

- New in the anonymous namespace: `int g_shieldRow[3]` (-1 = not drawn; reset in `LevelStart`), `int ShieldPeopleOf( int group )` (D3),
  `float g_shieldCheckAt` (the 1 s check of D5).
- `DrawShieldCount( int group, const char *scope, int round )`: reads `people = ShieldPeopleOf( group )`, draws `ShieldCountDraw( people, RANDOM_FLOAT( 0.0f, 0.9999f ))`,
  applies the forced test value 0..`kShieldMaxCount`, stores `g_shieldCount[group]` and `g_shieldRow[group] = ShieldCapRow( people )`, logs D9.
- `ShieldCountFor( int group )`: as today, plus in a respawn mode (`!ShieldRoundMode()`), for a group already drawn, `ShieldCountRedraw( g_shieldRow[group],
  ShieldPeopleOf( group ))` -> `DrawShieldCount( group, "redraw", round )`.
- `tf_bot_manager::Frame`: once per second, in a respawn mode with `ShieldsOn`, call `ShieldCountFor( g )` for every group already drawn (0 in the no-team
  modes, 1 and 2 in team deathmatch). Nothing else changes in `GiveBotKit`, `AssignShieldCarriers` (besides the D4 draw), `LivingBotCarriers`,
  `ShieldPickupOk`.
- `tf_bot_manager.h` (test build accessors, next to `ShieldCountOf`): `int ShieldRowOf( int group );` `int ShieldPeopleCount( int group );`

### 3.3 Test command (`server/bot/tf_bot_shieldcarry_test.cpp`, `#ifdef TF_DEV_TESTS`)

`TF_Bot_ShieldCarryNoteRound` records, per group and round, the people, row and count (the `seen` table grows to 5 rows x 5 counts). Stages: see 5.2.

### 3.4 Docs

`TACTICAL_FORCE.md`: "Bot shield carriers (P15bb.6, F15bb.6)" (around line 2115): the "How many and when" bullet replaced by D1-D6 (with "P15bc.1, human
2026-12-15"), the log bullet by D9, the test-build bullet lists the new self-tests and stages; the opening sentence "1 or 2 per team at random" and the
P15ba.6 bot-VIP paragraph (line 1981, "1 or 2 per team") say "a number that follows the team size (P15bc.1)".

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_shieldcarry.h`, `game_shared/bot/tf_bot_shieldcarry.cpp` | 3.1 |
| fork | `server/bot/tf_bot_manager.cpp`, `server/bot/tf_bot_manager.h` | 3.2 |
| fork | `server/bot/tf_bot_shieldcarry_test.cpp` | 3.3, 5.2 |
| fork | `client/tf_bot_selftest.cpp` | 5.1 (new tests called right after `TestBotShieldRoles` in the runner) |
| fork | `TACTICAL_FORCE.md` | 3.4 |
| hl | `plans/2026-12-14_2026-12-18/p15bc1-bot-shield-cap/` | implementation plan, evidence; gitlink bump of `game/primext` |

No CMake change (the bot sources are globbed). No FGD, weapon data or asset change.

## 5. Tests

### 5.1 Self-tests (`client/tf_bot_selftest.cpp`, test build)

- `TestBotShieldCapRows` (new): `ShieldCapRow` for 0, 1, 3 -> 0; 4, 8 -> 1; 9, 16 -> 2; 17, 24 -> 3; 25, 32, 64 -> 4; -5 -> 0 (each boundary 3/4, 8/9,
  16/17, 24/25 checked on both sides); `ShieldCapOfRow` 0..4 -> 1, 1, 2, 3, 4 and -1 / 9 clamped; `ShieldRowName` of every row.
- `TestBotShieldCount` (rewritten, see 5.3): `ShieldCountDraw` for row 0 (people 1, 2, 3): roll 0 and 0.2999 -> 1, 0.30 and 0.9999 -> 0; over the 1000 rolls
  `i / 1000` 300 +-1 give 1 (the 30 % rate). Rows 1-4 (people 4, 9, 17, 25): over the 1000 rolls `( i + 0.5 ) / 1000` every value 0..cap appears, each
  `1000 / ( cap + 1 )` times within +-1, and none above the cap; a team of 4 (the human's case) never draws above 1. NaN and -1 -> 0; 1.0 and 7.0 -> the
  row's top (cap; 0 for row 0). `ShieldCountPerRound` as before.
- `TestBotShieldRedraw` (new): `ShieldCountRedraw( -1, 4 )` true; `( 1, 4 )`, `( 1, 8 )` false (same row); `( 1, 9 )`, `( 1, 3 )` true; `( 2, 16 )` false,
  `( 2, 17 )` true; `( 4, 40 )` false.
- `TestBotShieldSpawnRule` (extended, existing cases unchanged): `SpawnTakesShield( 0, 4 )`, `( 3, 4 )` true, `( 4, 4 )` false; a smaller count than the
  carriers (`( 2, 1 )`, `( 1, 0 )`) -> false (no new carrier, D6).
- `TestBotShieldPickup` (extended, existing cases unchanged): count 0 -> false; living carriers above the count (3 of 2) -> false; 3 of 4 -> true.
- `TestBotShieldPick` (extended, existing cases unchanged): count 4 of 6 eligible -> 4 distinct; count 4 of 2 eligible -> 2 (the edge "fewer eligible bots
  than the count").
- Unchanged and passing: `TestBotShieldAllowed`, `TestBotShieldRoles`, `TestBotShieldNeverUsable`.

### 5.2 `tf_test_botshieldcarry <stage>` (server, test build; `TFBOTSHIELDCARRYTEST stage=<s> ... ok|FAIL`)

- `count` (changed, 5.3): per group prints people, row, cap, count, eligible bots, carriers. Ok when `people` equals a fresh recount, `0 <= count <= cap(row)`,
  and: round modes `carriers == min( count, eligible )`; respawn modes `carriers <= max( count, kept )` where `kept` is the living carriers the last
  lowering redraw found (recorded by the manager; 0 when none), and `carriers + dead bots of the group >= min( count, eligible )` as today.
- `rounds start|check` (changed, 5.3): over the rounds since `start`, ok when every group's drawn count never exceeded its row's cap, the bot carriers of a
  round never exceeded its count, and for a group in row 1 (4-8 people) both 0 and 1 were drawn (12 rounds: a miss has probability 2 x 0.5^12).
  It prints, per group, how often each count was drawn (the evidence of "some rounds with none").
- `redraw <group> <n>` (new, respawn modes): records the group's row, count and living carriers, then adds n bots to that group (`tf_bot_add` on its team;
  in the no-team modes plain adds); `redrawcheck <group>` ok when a `shield-count ... scope=redraw` line was logged with the new row, and every carrier
  recorded before is still holding its shield if it is alive (no strip). `redraw <group> -<n>` kicks n non-carrier bots of the group (moving down a row).
- Unchanged: `spawn` / `spawncheck` (its `want` is `min( count, eligible )`, which already accepts 0), `pickup`, `push`, `faceoff`, `watch`, `holders`,
  `banned`, `melee`, `reset`.

### 5.3 Existing tests that must change (confirmed 2026-12-15)

- `TestBotShieldCount` (`client/tf_bot_selftest.cpp` line 2779): pins `ShieldCountRoll` (0 / 0.49 -> 1, 0.5 / 0.999 -> 2, NaN -> 1). The function is
  removed and the rule is replaced by the human's table (AC2 "This replaces the P15bb.6 1 or 2"); the test is rewritten as in 5.1.
- `tf_test_botshieldcarry count` and `rounds check` (`server/bot/tf_bot_shieldcarry_test.cpp` lines 91, 105, 135): require a count of 1 or 2 and both values
  over the rounds; with the new rule 0 is valid and a team of 4 never draws 2. Changed as in 5.2.

### 5.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` = `<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture, MP)

1. Self-tests green.
2. **The human's case, round mode:** de_dust2_cz bomb defuse, `+maxplayers 10`, the host joins Rebel (god / notarget, out of the fight), `tf_bot_quota 7`
   (3 Rebel bots + host = 4 people, 4 Special Force bots): `rounds start`, 12 rounds (`mp_roundtime` short or `tf_test` round restarts as in P15bb.6),
   `rounds check` ok; per round `count` ok; the log shows `people=4 row=4-8` for Rebel every round, never more than 1 Rebel shield bot, at least one
   round with `count=0`.
3. **A larger team, round mode:** de_dust2_cz, `+maxplayers 24`, 22 bots (11 a side, row 9-16): 8 rounds, `count` ok every round, counts within 0..2.
4. **Team deathmatch:** de_dust2_cz `tf_mode tdm`, `+maxplayers 20`, 6 bots + host (Rebel 4 people): `count` ok; `redraw 1 6` (Rebel goes to 10 people,
   row 9-16) then `redrawcheck 1` ok; `redraw 1 -6` back to row 4-8, `redrawcheck 1` ok (carriers above a count of 0 or 1 keep their shields until they die);
   5 minutes of play: `shield-carrier ... why=spawn` lines never take a group above its count.
5. **Free-for-all:** de_dust2_cz `tf_mode ffa`, 6 bots + host: one `team=all people=7 row=4-8` draw, carriers 0 or 1.
6. as_oilrig 2 rounds: `banned` ok; fy_dust_c11: `melee` ok (no draw, `shield-skip` logged).
7. A 5-round de_dust2_cz match with the default settings: plants and defuses still happen (no regression of P15bb.6 / P15bb.7).
8. **Real-build smoke:** MP de_dust2_cz with bots for 2 rounds (the `shield-count` line shows people and row), `tf_mode tdm` 2 minutes, no `Host_Error`;
   SP fy_dust_c11 loads.

## 6. Risks

- A team of 4 now often has no shield bot (half the draws); that is the human's rule. The 30 % rate for 1-3 people only shows over many rounds: the
  self-test proves it, the live runs only show that both outcomes occur.
- A redraw while carriers are alive can leave a group above its new count for a while (D6, by design: nobody loses a shield).

## 7. Done when

5.1 self-tests pass; the 5.2 stages are ok in the 5.4 runs with the logs in the evidence folder; x64 test and real builds succeed; the real-build smoke run is
clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence; TACTICAL_FORCE.md updated.

## 8. Files shared with P15bc.2

`client/tf_bot_selftest.cpp` (different tests, different places in the runner), `TACTICAL_FORCE.md` (different sections), `server/bot/tf_bot_manager.cpp`
(this task: the shield-count code and one call in `Frame`; P15bc.2: one registration and one test-frame call). The edits do not overlap; the task merged
second rebases on the first's tag (a textual merge only).
