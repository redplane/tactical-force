# P15bb.4: bots split the team across bomb sites and escape zones from experience: architecture design

- **Task:** `p15bb4-bot-mission-team-split/` (renamed from `p15bb4-bot-divide-targets-flank`; no design was ever written for the withdrawn reading). Feature
  **F15bb.4** (human 2026-12-14, Q19 corrected).
- **Depends on:** none in this group. Builds on P15o phase C (bomb sites, the Rebel plan, the Special Force defence deal, `tf_bot_team`), P15ba.2 (VIP rounds),
  P15ba.6 (VIP bots, escape-zone nodes).
- **Branches:** fork `tf/p15bb4-bot-mission-team-split` from the latest `tf-base-N`; hl `features/p15bb4-bot-mission-team-split`.
- **Status: READY.** One fact the human should know (as_ maps, section 0.3), no open question.
- **Author:** architect agent, 2026-12-14. No production code.

## 0. What the code does today

### 0.1 Bomb defuse (`server/bot/tf_bot_team.cpp`, `game_shared/bot/tf_bot_goals.cpp`)

- **Rebels (T):** one **plan site** per round, picked once by `PickAttackSite( pathDist, sites, personality, sfNear, recent, roll )`: nearer sites, fewer Special
  Force near it, and the last two planted sites (`g_recent`) shape the weights. Every Rebel bot goes there (roles Carry / Rush / Escort / Fetch); a replan moves it
  once when two or more extra Special Force stand at it 20 s into the round, or when a new carrier is much nearer another site. There is no split.
- **Special Force (CT):** `g.defend[idx]` is dealt **round robin** over the sites (`dealt++ % sites`), a Rusher personality hunts (-1). Rotation: when the C4 comes
  within 1500 u of a site, half the defenders of the other sites move to it. Always an even split, never a stack.
- Memory across rounds: only `g_recent` (the last two plant sites, reset on map change). Nothing records deaths, defuses or explosions per site.

### 0.2 VIP rounds (`game_shared/bot/tf_bot_vip.cpp`, `server/bot/tf_bot_mission_run.cpp`)

- Rebels always **Hunt** the VIP (to his last seen position). Special Force escort him (`Escort` / `VipRoute`) or guard the zone (`Guard`, a rusher or a still human
  VIP). `tf_bot_map::VipZoneNodes` collects the goal nodes inside every `func_vip_safetyzone`.

### 0.3 The maps installed

- **as_oilrig has one escape zone**: every evidence log of P15ba (`TFBOT vip-zone nodes=1 source=goal zones=1 map=as_oilrig`). It is the only as_ map in the CS 1.6
  and CZ installs. So AC2 (2+ zones) cannot be shown on a real map: on as_oilrig the bots behave as today (AC5), and the two-zone decision is covered by
  self-tests and by a test-build virtual second zone used only by the decision (7.2 `vzone`), not by the VIP's escape. AC7 asks the architect to state this.
- 2-site de_ maps with waypoints: de_dust2_cz (sites A and B, used by every P15o / P15ba bot evidence run).

### 0.4 SyPB reference

SyPB (CCNHsK-Dev/SyPB `4c364fb`) keeps per-waypoint "experience": the damage each team took between waypoints and a per-team goal value raised when a team
reached or lost a goal there; goal choice prefers goals with a better team value. P15o did not port it. This design **does not port SyPB code**: it keeps
per-target counters in the same spirit (outcomes at each target, decayed, turned into weights). Since nothing is copied, no new credit line is needed; the
TACTICAL_FORCE.md section names SyPB as the inspiration. If the developer copies any SyPB function, it gets the usual credit in the file header and
`content/tactical-force/licenses/NOTICE.txt`.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What is remembered (AC3) | Pure `tf_bot::TargetExperience`, one per map, per target (bomb site or escape zone, at most `kMaxSites` 4), per team: `deaths` (players of the team killed within `kTargetRegion` 1024 u of the target's centre; humans count: the team lost them there), `wins` and `losses` decided at the target, and for de_ `plants`, `defuses`, `explosions`, `attackedNoPlant` (the Rebels' plan site of a round they lost without planting), `presence` (the share of the living Special Force within 1024 u of each site 20 s into the live round, the moment the existing replan reads); for as_ `escapes` (the VIP escaped through the zone), `vipKills` (the VIP killed within 1024 u of it). Each counter is a float; at every round end all counters are multiplied by `kExpDecay` 0.8 before the round's events are added, so the last few rounds weigh most. Kept in memory in `tf_bot_team`, reset on map change (`tf_bot_team::Reset`, already called from `LevelStart`); never saved. | AC3 / AC4 and the approved assumption "per map, in memory, reset on map change". |
| D2 | The loss score | Pure `LossScore( exp, team, target )`: Special Force at a site: `3 explosions + 1 plants + 0.5 deaths - 2 defuses - 0.25 enemy deaths`; Rebels at a site: `2 attackedNoPlant + 0.5 deaths - 1 plants - 3 explosions - 0.25 enemy deaths`; Rebels at a zone: `3 escapes + 0.5 deaths - 2 vipKills`. A higher score = "my team lost there". | AC3: "the bots shift toward the targets where their team lost". |
| D3 | Special Force at a de_ map (AC1, defenders) | Pure `DecideDefence( in )` -> a mode and a count per site. Weight per site `w = 1 + max( 0, LossScore )`; shares = w / sum. **Stack** when the top share is at least `kStackShare` 0.6: the top site gets every defender but `max( 0, sites - 1 )` (one watcher at each other site when there are enough bots), else **Split** with counts by the largest-remainder rule (every site at least one when there are at least as many defenders as sites). An empty experience gives equal weights: an even split, like today's round robin (AC4). Defenders = the living Special Force bots that are not Rushers (Rushers keep hunting, as today); the rotation on the C4 approach stays. | AC1: "guard one site with most of the team or split across the sites". |
| D4 | Rebels at a de_ map (AC1, attackers) | The plan site: today's `PickAttackSite` weights times `ExpAttackFactor( t ) = clamp( 1 - 0.3 x LossScore( Rebel, t ) + 0.5 x ( 1 / sites - presence[t] ) x sites, 0.25, 3 )` (fewer losses and less Special Force presence seen there -> more likely). Pure `DecideAttack( in )` -> **Stack** (every non-carrier Rebel bot to the plan site, as today) or **Split**: when there are at least `kSplitMinBots` 4 Rebel bots and the two best factors are within 20 % of each other, a roll below `kAttackSplitChance` 0.35 splits: about one third (`floor( n / 3 )`, at least 1) goes to the second site as a second attack, the rest with the carrier to the plan site. The carrier, a fetcher and an escort of the carrier always go with the plan site. The existing replan rules move only the plan-site group. | AC1: "which site to attack (all together or split)". Variety at equal odds; a clear loser site is avoided. |
| D5 | Rebels in a VIP round with 2+ zones (AC2) | Pure `DecideZoneGuard( in )`: guards = `ceil( n / 2 )` of the living Rebel bots (the rest keep hunting the VIP, today's behaviour); zone weights `w = 1 + max( 0, LossScore( Rebel, zone ))`, then the same Stack / Split rule as D3 (`kStackShare` 0.6). A guard gets the new Rebel order **Guard / Zone z** (`VipOrder::Goal::Zone` with a zone index; the existing Guard role and camp node code near the zone, `PickCamp` around the zone centre). 1 zone: no guard, every Rebel hunts (AC5, today). | AC2. |
| D6 | One target, no waypoints, unreachable (AC5, edge cases) | `SiteCount() <= 1` or zones <= 1: nothing changes (today's code path, no split line). No waypoint file: `SiteCount() == 0` already (today's classic behaviour), the decision logs `TFBOT split skipped why=no-waypoints` once per map. A target whose nodes have no path from the team's spawn area (path distance < 0 from the team's spawn node) gets weight 0 and is never chosen; if that leaves one target, the one-target rule. | Edge cases. |
| D7 | Too few bots | 1 bot: Stack on the best target (D3 / D5) or the plan site (D4). 0 bots: no decision. | Edge case "1 bot: it picks one target". |
| D8 | Roles kept | The C4 carrier, the fetcher, the defuser, the VIP and his escorts keep their roles; the split deals only the remaining bots (D3 defenders, D4 non-carrier Rebels, D5 Rebels). Every difficulty uses it (team strategy, approved assumption). | Edge case; approved assumptions. |
| D9 | When it runs | Once per round, on the first 2 Hz `tf_bot_team::Update` of the **live** phase (the existing `ResetBoard` point), with the experience as of the end of the last round. The plan logs at once. | One decision per round, AC6. |
| D10 | Where the events come from | New hooks: `tf_bot_team::OnPlayerKilled( victimTeam, victimPos )` (the death region), `tf_bot_team::OnRoundEnd( winnerTeam, reason )` (reason: bomb exploded, defused, eliminated, time, VIP escaped, VIP killed), called from the team-round base of the modes (`CTeamRoundModeBase` round end and `PlayerKilled`, multiplayer only). Plants are already seen by `Update` (`g.recorded`); the escape zone of an escape is the zone box that holds the VIP at the end (`tf_bot_map::InVipZone`). | AC3. |
| D11 | Bots and SP / MP | Bots and the round modes are multiplayer only; nothing in SP changes. | |

## 2. Database / API / network / environment

None (the experience is in memory only). No real-game cvar. Test build: `tf_dev_bot_vzone <x> <y> <z> <radius>` (a virtual second escape zone for the decision
only, 7.2) and the command of 7.2.

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_split.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr float kTargetRegion = 1024.0f, kExpDecay = 0.8f, kStackShare = 0.6f, kAttackSplitChance = 0.35f, kAttackNearTie = 0.2f;
constexpr int kSplitMinBots = 4;
enum class TargetKind : unsigned char { Site = 0, Zone };
struct TeamExp { float deaths, enemyDeaths, plants, defuses, explosions, attackedNoPlant, presence, escapes, vipKills; };
struct TargetExperience { int targets; TargetKind kind; TeamExp team[2][kMaxSites]; int rounds; };	// team 0 Rebel, 1 Special Force
void ResetExperience( TargetExperience &e, int targets, TargetKind kind );
void DecayExperience( TargetExperience &e );					// x kExpDecay, rounds++
enum class ExpEvent : unsigned char { Death = 0, Plant, Defuse, Explode, AttackedNoPlant, Escape, VipKill };
void AddEvent( TargetExperience &e, int team, int target, ExpEvent ev, float amount = 1.0f );	// out-of-range team / target ignored; Death also adds enemyDeaths to the other team
void SetPresence( TargetExperience &e, const float *sfShare, int targets );	// a running average (0.5 old + 0.5 new)
float LossScore( const TargetExperience &e, int team, int target );		// D2
enum class SplitMode : unsigned char { None = 0, Stack, Split };
const char *SplitModeName( SplitMode m );				// "none" "stack" "split"
struct DefenceIn { const TargetExperience *exp; int team; int targets; const bool *reachable; int bots; };
struct DefenceOut { SplitMode mode; int count[kMaxSites]; float share[kMaxSites]; int top; };
DefenceOut DecideDefence( const DefenceIn &in );			// D3 / D5 (team 1 sites, team 0 zones)
float ExpAttackFactor( const TargetExperience &e, int target );		// D4
struct AttackIn { const float *planWeights; int targets; const bool *reachable; int bots; float roll; };	// planWeights: PickAttackSite weights x ExpAttackFactor
struct AttackOut { SplitMode mode; int plan, second; int secondCount; };
AttackOut DecideAttack( const AttackIn &in );				// D4
int ZoneGuardCount( int rebelBots, int zones );				// ceil( n / 2 ) when zones >= 2, else 0
}
```

### 3.2 Existing pure code

- `tf_bot::PickAttackSite` unchanged; the caller multiplies its `weightsOut` by `ExpAttackFactor` and re-draws with the same roll (a helper
  `PickWeighted( weights, n, roll )` in `tf_bot_split`).
- `tf_bot::VipOrder` / `DecideVip`: `VipSelf` gains the trailing `int guardZone = -1;` (the zone this Rebel guards, D5); with -1 every existing result is
  unchanged (the P15ba.6 self-tests pass as they are). With a zone: `Role::Guard`, `TaskId::Camp`, goal Zone, `zone = guardZone`.

### 3.3 Server

- `server/bot/tf_bot_team.{h,cpp}`: the `TargetExperience` of the map (sites or zones), the round decision (D9) for both teams, the per-bot deal
  (`DefendSite( idx )` from the D3 counts, `AttackSite( idx )` new for the Rebel split group, `GuardZone( idx )` new), the presence sample at 20 s, the hooks
  `OnPlayerKilled` / `OnRoundEnd`, `const tf_bot::TargetExperience &Experience()`.
- `server/bot/tf_bot_mission_run.cpp`: a Rebel bot of the second group walks to `AttackSite( idx )` (Rush role, its own site); a VIP-round Rebel with
  `GuardZone( idx ) >= 0` passes it to `DecideVip`; the zone camp uses the zone's centre.
- `server/bot/tf_bot_map.{h,cpp}`: `int VipZoneCount()`, `Vector VipZoneCentreOf( int z )`, `int VipZoneOf( const Vector &p )` (the zone index for a point),
  and the test-build virtual zone.
- `server/gamerules/tf_mode.cpp` / the team-round base (`CTeamRoundModeBase`), `tf_vip_mode.cpp`: call the D10 hooks at the round end and in `PlayerKilled`.
- `server/bot/tf_bot_split_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botsplit` (7.2).

### 3.4 Logs (both builds, AC6)

- `TFBOT split map=<map> round=<n> team=<sf|rebel> kind=<site|zone> mode=<stack|split> alloc=<A:3,B:1> exp=<A:loss=1.8,d=2.0,pl=1.0,df=0.0,ex=1.0;B:...> rounds=<k>`
  once per team per round.
- `TFBOT split-attack round=<n> plan=<A> second=<B|-> second-count=<k> factors=<A:1.20,B:0.85> roll=<r>`.
- `TFBOT exp-update map=<map> round=<n> winner=<team> reason=<reason> target=<A|-> events=<plant,explode,...>` at every round end.
- `TFBOT split skipped why=<one-target|no-waypoints|unreachable>` once per map (or when it changes).

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_split.{h,cpp}` (new) | 3.1 |
| fork | `game_shared/bot/tf_bot_vip.{h,cpp}` | 3.2 (`guardZone`) |
| fork | `server/bot/tf_bot_team.{h,cpp}`, `tf_bot_mission_run.cpp`, `tf_bot_map.{h,cpp}`, `tf_bot_split_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt` | 3.3 |
| fork | `server/gamerules/tf_mode.cpp`, `tf_team_round_mode.cpp`, `tf_vip_mode.cpp` | the D10 hook calls |
| fork | `client/tf_bot_selftest.cpp` | 7.1 |
| fork | `TACTICAL_FORCE.md` | "Bots split the team by experience (P15bb.4)": D1-D10, the as_oilrig one-zone note, SyPB as inspiration |
| hl | plan folder | implementation plan, evidence, gitlink bump |

## 5. Edge cases

- A round that ends by time with no plant: the Rebels' plan site gets `attackedNoPlant`; deaths count where they happened.
- A death outside every region: not counted for any target.
- Two regions overlap (small maps): the nearer centre gets the death.
- Bots added or kicked mid-map: the counts are recomputed from the living bots at each decision; the experience keeps going.
- Humans on the team: never dealt (they play their own game) but their deaths count in the experience.
- A team with only humans: no decision for it.

## 6. Risks

- The weights are hand-set (D2-D4); the evidence shows the shift after injected losses; tuning after real matches is a follow-up.
- The Rebel second group makes the attack weaker at the plan site; the split happens only with 4+ Rebel bots and near-equal odds.

## 7. Tests

### 7.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotExpUpdate`: `ResetExperience` zeroes; `AddEvent` per event and team (Death adds the enemy's `enemyDeaths`); out-of-range ignored; `DecayExperience`
  multiplies by 0.8 and counts rounds; `SetPresence` averages; `LossScore` for each team and kind with hand-computed values.
- `TestBotSplitDefence`: empty experience, 4 bots, 2 sites -> split 2 / 2 (AC4); 3 explosions at A -> stack at A (3 / 1); a mild loss at A -> split 3 / 1 with
  mode split; 1 bot -> stack on the top site (D7); 1 reachable site of 2 -> all there, mode none; 3 sites, 2 bots -> the two top sites; zones (team 0) the same rule.
- `TestBotSplitAttack`: empty experience with equal plan weights, 6 bots, roll 0.1 -> split (second count 2), roll 0.9 -> stack; 3 bots -> stack whatever the roll;
  a clearly worse site (factor below 80 % of the best) -> stack; an unreachable site never chosen; `ExpAttackFactor` clamps to 0.25..3.
- `TestBotZoneGuard`: `ZoneGuardCount` (1 zone -> 0 for any n; 2 zones: 1 -> 1, 4 -> 2, 5 -> 3); `DecideVip` with `guardZone` -> Guard / Camp / Zone; with -1 every
  P15ba.6 case unchanged.
- Existing self-tests unchanged and passing (`TestBotGoalsMission`, `TestBotMissionRebel`, `TestBotMissionSf`, `TestBotVipDecide`).

### 7.2 `tf_test_botsplit <stage> [args]` (server, test build; `TFBOTSPLITTEST stage=<s> ... ok|FAIL`)

- `dump`: prints the map's experience table.
- `inject <team> <target> <event> <n>`: adds events (the evidence's way to force "losses at one site" without playing 10 rounds).
- `decide`: runs the decision now and prints the allocation; ok when it matches the pure decision for the current experience and the living bots.
- `deal`: after the live phase starts, ok when every Special Force bot's `DefendSite` matches the allocation (the Rushers excepted) and the Rebel second group's
  `AttackSite` is the second site.
- `vzone <x> <y> <z> <r>` (as_oilrig): adds the virtual second zone for the decision only; ok when the next round logs `kind=zone` with an allocation over 2 zones and the
  guards walk toward their zone (their task is Camp near it within 20 s).

### 7.3 Existing tests that must change

None.

### 7.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `run.bat` 1600x900, no mouse capture, MP `+maxplayers 12`)

1. Self-tests green.
2. de_dust2_cz, 10 bots, 6 rounds from a fresh map: round 1 logs `mode=split alloc=A:x,B:y` with an even deal (AC4); every round has one `exp-update` and one
   `split` line per team (AC6).
3. The shift (AC3): `inject sf A explode 3` then the next round: the Special Force allocation moves toward A (`mode=stack` or a larger A count) and the Rebel plan
   factors favour B; screenshots from above of the defenders at A at 20 s into the round. Then `inject rebel B attackednoplant 3`: the Rebel factors move back.
4. A 10-round de_dust2_cz match with no injection: the table of modes, allocations and outcomes per round (`evidence/extract-split.txt`).
5. as_oilrig (one zone, section 0.3): 3 rounds, no `split ... kind=zone` line and the P15ba.6 behaviour (Rebels hunt; `split skipped why=one-target`) (AC5);
   then `vzone` on the same map for the two-zone path.
6. A map without waypoints (a de_ map with no `.pwf` in the dev install, or `tf_bot_sites_nogoals` with the file renamed in the worktree): `split skipped
   why=no-waypoints`, the bots behave as today.
7. Real-build smoke: MP de_dust2_cz 2 rounds, as_oilrig 1 round, no `Host_Error`; SP fy_dust_c11 loads.

## 8. Done when

7.1 self-tests pass; the 7.2 stages are ok in the 7.4 runs with the logs and screenshots in the evidence folder; x64 test and real builds succeed; the
real-build smoke run is clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence; TACTICAL_FORCE.md updated.
