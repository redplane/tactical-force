# P15bb.6: bots carry and use the ballistic shield: architecture design

- **Task:** `p15bb6-bot-shield-carriers/`. Feature **F15bb.6** (human 2026-12-14; Q12, Q13).
- **Depends on:** P15bb.1 (how the other bots treat a shield holder: with shield bots on every team, the hurtable-target preference and the B1 fix must be in
  first). Builds on P15ba.8 (the shield posture of any bot that carries a shield, D1 / D2 there), P15ba.6 (the bot VIP), P15ba.4 (the as_ ban), P15as.5
  (melee-only maps), P15o phase D (the rolled primary), P15az.5 (the shield).
- **Branches:** fork `tf/p15bb6-bot-shield-carriers` from the latest `tf-base-N` (after P15bb.1's tag); hl `features/p15bb6-bot-shield-carriers`.
- **Status: READY** once P15bb.1 is merged. D2 ("classic": one shared count in the modes without teams) approved by the human 2026-12-14.
- **Author:** architect agent, 2026-12-14. No production code.

## 0. What the code does today

- `GiveBotKit` (`server/bot/tf_bot_manager.cpp` line 54) runs at every round start (`OnRoundStart`, team-round modes) and at every spawn outside a round start
  (`OnBotSpawn`, respawn modes): the round grenades, then `GiveRolledPrimary`, which strips every HUD-slot-1 item without a drop and gives a primary rolled by
  the bot's class (skipped for the VIP and on melee-only maps). Bots also have the default HK USP and the knife.
- `tf_weapon_registry::BotMayCarry( Shield )` is **false** (P15az.5 D12) and is used by the weapon-pickup filters (`tf_bot_perception.cpp` lines 106 and 121);
  two self-tests pin it (`TestBotShieldNeverUsable`, `client/tf_shield_selftest.cpp` line 300). `WeaponUsable( kClassShield )` is false: the gun rating
  never selects it.
- `ShieldPostureStep` / `DecideShieldPosture` (P15ba.8) already work for **any** bot that carries a shield: raise it while moving or holding (Move, Hunt,
  SeekCover, Retreat, Camp, roaming), lower it to fight, to break an obstacle or to throw, face the threat while raised. Today only the bot VIP has one.
- Modes (`tf_game_mode::Mode`): Classic and FreeForAll (respawn, no teams), TeamDeathmatch (respawn, teams), Elimination (team rounds: fy_, aim_, cs_
  maps), BombDefuse (de_), VipAssassination (as_). `tf_loadout_server::CurrentMapRule()` is MeleeOnly on fy_ / aim_ maps; `tf_vip_server::Banned()` bans the
  shield for everyone but the VIP in a VIP round.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Where bot shields exist | Pure `ShieldBotsAllowed( mapRule, vipRound )`: **false** on a MeleeOnly map (fy_, aim_) and in a VIP round (as_: only the VIP, whose kit already holds the shield, P15ba.3); true everywhere else (Classic, FreeForAll, TeamDeathmatch, Elimination on cs_ maps or with `tf_dev_melee_only 0`, BombDefuse). | Q12, AC3. |
| D2 | How many, and when drawn | Pure `ShieldCountRoll( roll )` -> 1 (roll < 0.5) or 2. **Round modes** (Elimination, BombDefuse): drawn per team at every round start. **Respawn modes** (TeamDeathmatch, Classic, FreeForAll): drawn per team at the map start (the first bot kit after `LevelStart`) and kept for the map. In Classic and FreeForAll there are no teams: all bots form one group with one count. | Q12, AC1 / AC2. "Classic" in the human's answer is read as the respawn modes (the human was playing team deathmatch); the no-team modes get one server-wide count (approved by the human 2026-12-14: Classic and FreeForAll share one server-wide count of 1 or 2; recorded in TACTICAL_FORCE.md). |
| D3 | Who | Pure `PickCarriers( cands, n, count, rolls, out )`: a uniform random pick of `min( count, eligible )` among the **eligible bots** of the team: alive, not kicking, not the VIP, not carrying the C4 at the pick, any difficulty, any class. Humans never count and are never picked (AC edge cases). Round modes: in `OnRoundStart`, **before** the `GiveBotKit` loop (the C4 is given by the mode's round start, which runs first; the developer checks the order and, if it is the other way round, makes the pick read the C4 holder from `tf_bot_team::CarrierIndex()` after the give). Respawn modes: in `OnBotSpawn`, pure `SpawnTakesShield( livingCarriers, count )` = `livingCarriers < count` (living bot carriers of the team, the spawning bot excluded). | Q12 "picked at random among the team's bots up to that count"; AC2. |
| D4 | The kit of a carrier | `GiveBotKit` for a carrier calls the new `CTfBot::GiveShieldKit( pl, why )` **instead of** `GiveRolledPrimary`: the HUD-slot-1 items are stripped the same way (no drop), `weapon_ballisticshield` is given into the Primary slot, the bot keeps its pistol (HK USP, reserve by `RefillReserve`) and knife and gets its round grenades as any bot; the shield is selected at once (it starts raised). A non-carrier in a round mode gets the rolled primary as today, which also strips a shield it carried in the previous round. `m_shieldCarrier` is set while the bot holds a shield (also after a pick-up, D7) and cleared on death. | Q13: "like the bot VIP: shield up while moving, down to shoot with its pistol". |
| D5 | How it fights | Unchanged P15ba.8 posture (raise while moving, lower to fight, the 2 s hold, lower at once for an enemy Seen within 400 u) and the normal fight with the pistol (the only gun: the rating picks it). `WeaponUsable( shield )` stays false. | AC4. |
| D6 | "Leads the push" | Mission modes: a shield carrier gets a **forward** role in the mission assignment (`tf_bot_mission`): a Rebel carrier is never given Guard / Cover / Defend (it takes Rush toward the plan site, or Escort of the C4 carrier when the plan needs one); a Special Force carrier is never given Defend / Camp (it takes Hunt / Search, or, after a plant, the move to the site). Respawn modes and Elimination: today's hunt of the nearest known enemy (role None already walks to Server positions), with the carrier's hunt re-armed every 2 s instead of 4 s so it keeps pushing. | Q13 "it leads the push toward the objective or the enemy". The pure role tables gain one input, `shieldCarrier`. |
| D7 | Pick-up | Pure `MayPickUpShield( in )`: allowed when `ShieldBotsAllowed`, the item is a ballistic shield (`weapon_ballisticshield`, a weaponbox holding one, or an armoury with item 19), the bot's Primary slot is **empty**, its team's living bot carriers are fewer than the count, no enemy Seen, it is not the VIP and not banned (`tf_vip_server::Banned`, belt and braces for as_). Perception gets a separate shield scan (within 600 u, the same visibility test as the weapon scan) that is **not** gated by `tf_bot_pickup_weapons` (that cvar is about guns). The PickupItem task then walks to it; the existing touch / armoury code gives it. `BotMayCarry( Shield )` stays false (the gun pickup filters keep refusing shields), so its two pinned self-tests are unchanged. | Q12 "a bot may pick up a shield from the ground when its Primary slot is free and its team is under its count; never on as_ maps"; AC5. |
| D8 | Bots and SP / MP | Bots are multiplayer only; nothing in SP changes. | |

## 2. Database / API / network / environment

None. New real-game cvar: none (the count is the human's rule, 1 or 2 at random). Test build: `tf_dev_bot_shieldcount <0|1|2|-1>` (-1 = the random rule,
0 = none, for the regression runs) and the test command of 5.2.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_shieldcarry.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
enum class ShieldMapRule : unsigned char { Normal = 0, MeleeOnly };	// mirrors tf_map_loadout::MapRule's two values the rule reads
bool ShieldBotsAllowed( ShieldMapRule rule, bool vipRound );
int ShieldCountRoll( float roll );			// 1 or 2; NaN -> 1
bool ShieldCountPerRound( bool roundMode );		// true: drawn every round; false: once per map
struct CarrierCand { int ent; bool alive, isVip, carriesC4, kicking; };
int PickCarriers( const CarrierCand *c, int n, int count, const float *rolls, int *out );	// returns the number written (<= count, <= eligible)
bool SpawnTakesShield( int livingCarriers, int count );
struct ShieldPickupIn { bool allowed, itemIsShield, primaryFree, enemySeen, isVip, banned; int livingCarriers, count; };
bool MayPickUpShield( const ShieldPickupIn &in );
}
```

### 3.2 Mission roles (`game_shared/bot/tf_bot_mission.{h,cpp}`, `tf_bot_goals.cpp`)

The role inputs gain the trailing `bool shieldCarrier = false;`; with it the role tables skip Guard / Cover / Defend / Camp as D6 says. With it false every
existing result is unchanged (the existing mission self-tests pass as they are).

### 3.3 Server

- `server/bot/tf_bot_manager.{h,cpp}`: `int g_shieldCount[3]` (per team; index 0 = the no-team group), `int g_shieldCountMap = -1` (the map the respawn-mode
  count belongs to), `void AssignShieldCarriers( void )` (round modes, in `OnRoundStart` before the kit loop), the spawn rule in `OnBotSpawn`,
  `int LivingBotCarriers( int team )`; `GiveBotKit` branches to `GiveShieldKit`.
- `server/bot/tf_bot.h` / `tf_bot_loadout_run.cpp`: `void GiveShieldKit( CBasePlayer *pl, const char *why );` `bool ShieldCarrier() const;`
  `void SetShieldCarrier( bool )`; `ResetLife` clears it.
- `server/bot/tf_bot_perception.cpp`: the shield scan (D7) fills `pc.item` with `weaponClass = kClassShield` when `MayPickUpShield`; `BrainDecide` accepts that
  item for `PickupItem`.
- `server/bot/tf_bot_mission_run.cpp`: passes `shieldCarrier` to the role decision; the 2 s hunt re-arm (D6).
- `server/bot/tf_bot_shieldcarry_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botshieldcarry` (5.2) and the `tf_dev_bot_shieldcount` cvar.

### 3.4 Logs (both builds)

- `TFBOT shield-count team=<rebel|sf|all> count=<1|2> scope=<round|map> round=<n>` when drawn.
- `TFBOT shield-carrier slot=<n> team=<t> why=<round|spawn|pickup> carriers=<k>/<count>`.
- `TFBOT shield-skip why=<melee-only|vip-round|no-eligible>` once per round / map.
- The P15ba.8 `shield-posture` lines show the raise / lower.

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_shieldcarry.{h,cpp}` (new) | 3.1 |
| fork | `game_shared/bot/tf_bot_mission.{h,cpp}`, `tf_bot_goals.cpp` | 3.2 |
| fork | `server/bot/tf_bot_manager.{h,cpp}`, `tf_bot.h`, `tf_bot_loadout_run.cpp`, `tf_bot_perception.cpp`, `tf_bot_brain.cpp`, `tf_bot_mission_run.cpp`, `tf_bot_shieldcarry_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt` | 3.3 |
| fork | `client/tf_bot_selftest.cpp` | 5.1 |
| fork | `TACTICAL_FORCE.md` | "Bot shield carriers (P15bb.6)": D1-D7; the P15ba.6 / P15ba.8 sentences "no other bot gets a shield (OQ-8.6)" replaced (the human reversed it outside as_ maps on 2026-12-14) |
| hl | plan folder | implementation plan, evidence, gitlink bump |

## 5. Tests

### 5.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotShieldAllowed`: MeleeOnly -> false; VIP round -> false; both false -> true.
- `TestBotShieldCount`: roll 0, 0.49 -> 1; 0.5, 0.999 -> 2; NaN -> 1; per round only for round modes.
- `TestBotShieldPick`: count 2 of 5 eligible -> 2 distinct entities, the rolls decide which; count 2 with 1 eligible -> 1 (edge "fewer bots than the count");
  the VIP, a C4 carrier, a dead or kicking bot are never picked; count 0 -> none; the same rolls -> the same pick (deterministic).
- `TestBotShieldSpawnRule`: 0 / 1 living carriers with count 2 -> take; 2 -> no.
- `TestBotShieldPickup`: every gate of `MayPickUpShield` off one at a time -> false; all pass -> true.
- `TestBotShieldNeverUsable` (existing) unchanged and passing: `BotMayCarry( Shield )` stays false.
- The existing mission role self-tests pass unchanged (`shieldCarrier` false); a new case per role table: a carrier never gets Guard / Cover / Defend / Camp.

### 5.2 `tf_test_botshieldcarry <stage> [args]` (server, test build; `TFBOTSHIELDCARRYTEST stage=<s> ... ok|FAIL`)

- `count`: reads the drawn counts and the carriers of each team; ok when each team's living bot carriers equal `min( count, eligible bots )`, count in {1, 2}.
- `rounds <n>`: restarts n rounds (team-round mode); ok when the count per team took both values 1 and 2 at least once over n = 10 rounds and the carriers
  changed between rounds (random pick), no human ever counted.
- `spawn`: respawn mode (`tf_mode tdm`): kills the team's carriers; ok when the next spawning bots of that team take the shield until the count is reached.
- `pickup <bot#>`: strips the bot's primary, drops a shield 200 u in front of it (the team under its count); ok when the bot walks to it, holds it within 10 s
  and logs `why=pickup`. Then the same with the team at its count: ok when it does not.
- `push <bot#> <enemy#>`: the carrier walks toward a known enemy 1500 u away; ok when for 8 s of walking the shield is in hand in at least 80 % of the samples
  (the P15ba.8 `AdvanceWatch`), and once the enemy is Seen within 400 u the bot lowers it and fires its pistol within 2.5 s.
- `banned`: as_oilrig: ok when no bot but the VIP holds a shield after 3 round starts and a shield dropped in front of a Special Force bot is not picked up.
- `melee`: fy_dust_c11 (melee-only): ok when no bot holds a shield.

### 5.3 Existing tests that must change

None. (The P15ba.8 evidence regression item "no `vsshield` line in de_dust2_cz rounds" was an evidence expectation, not a test; with shield bots it no longer
holds, and P15bb.1's preference now governs those lines.)

### 5.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture, MP `+maxplayers 10`)

1. Self-tests green.
2. de_dust2_cz bomb defuse, 8 bots: `count`, `rounds 10`, `pickup`, `push` ok; screenshots (side and front) of a shield bot pushing with the shield up and of it
   firing its pistol with the shield lowered (on its back).
3. de_dust2_cz `tf_mode tdm`: `spawn` ok; 5 minutes of play: `shield-carrier ... why=spawn` lines keep each team at its count.
4. de_dust2_cz `tf_mode ffa`: one server-wide count, carriers logged with `team=all`.
5. as_oilrig: `banned` ok; fy_dust_c11: `melee` ok.
6. A 5-round de_dust2_cz match: round results, plants and defuses still happen; `vsshield` lines show the other team's bots fighting the shield bots (P15bb.1
   preference in action).
7. Real-build smoke: MP de_dust2_cz with bots for 2 rounds (shield bots present), as_oilrig 1 round, no `Host_Error`; SP fy_dust_c11 loads.

## 6. Risks

- A shield bot fights with a pistol only; it is weaker in a duel and stronger in a push. Balance is the human's to judge from the evidence match.
- The C4 order at the round start (D3): if the mode gives the C4 after the bots' kit, a shield carrier may get the C4; the evidence checks that the plant still
  happens (the PlantBomb task lowers nothing: the C4 is selected by `SelectC4`), and the developer applies the D3 fallback if not.

## 7. Done when

5.1 self-tests pass; the 5.2 stages are ok in the 5.4 runs with screenshots in the evidence folder; x64 test and real builds succeed; the real-build smoke run is
clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence; TACTICAL_FORCE.md updated.
