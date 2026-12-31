# P15ct: Hostage rescue - reversed spawns, Rebels defend the rescue zone, bots fire at once, enemies not "unkillable"

- **Task:** 39 (P15ct), a proposal for the human's decision. Feature IDs to be given by the product owner (no `description.txt` yet: the product owner writes it after the human answers section 7; this file must not be read as the task description).
- **Depends on:** P15cm (hostage rescue), P15cq.1-P15cq.11 (H54-H80), P15bk.1 (CSDM spawn files), P15bb.1-3 (bot fire, answer, accuracy), P15bv.3 (armour), P15cf.4-5 (bot weapon tactics, crouch).
- **Status: ANSWERED by the human 2026-12-29 (H81-H95, see `goal.md`)**: Q12 per-weapon Counter-Strike armour penetration, the TF-only guns take their nearest Counter-Strike twin, every other question its default; the overrides of section 6 and the test changes of section 5 are confirmed. Per-task designs: task folders 39-44 (`architecture-design.md`).
- **Code read:** PrimeXT `tf-base-445` (read in the `D:\big-projects\hl-p15cs6` worktree; the main checkout's submodule is still at `tf-base-440` and was not touched).
- **Goal:** in a hostage round Special Force start beside the hostages and must escort them to the rescue zone, Rebels start near the zone and split into zone holders and hunters; bots shoot as soon as their difficulty allows; enemies die from a believable number of hits.

The human's words (2026-12-29):
1. "I see the BOT in hostage rescue is very dumb. Even I chose expert level, but so many times BOT just stand and look at each other before opening fire. I want they to be more aggressive and react as fast as possible when they see the enemy."
2. "I want to reverse the spawn point of Special force and rebel in this game play, I want the Special Force to spawn using location of Rebel and vice versa. That means, the Special Force must escort the hostage to the hostage rescue zone."
3. "The rebel must be spawned randomly (use spawn point file) near the hostage rescue zone, some of them will move to the hostage rescue zone to prevent special force from rescuing the hostage, some of them will go and hunt the special force and the rescuing hostage."
4. (added) "So many times I saw the enemy (Rebel or Special Force) were hard to kill, it was nearly impossible. Check why."

Database changes: none. API changes: none (no HTTP API; the game's wire messages are unchanged unless noted). Environment variables: none.

---

## 1. Why bots "stand and look at each other" (root cause)

The difficulty's reaction time is not the problem: expert's sighting delay is 0.12 s (`tf_bot::kDifficulty`, `game_shared/bot/tf_bot_profile.h`: reaction 0.50 / 0.35 / 0.22 / 0.12 s, turn 150 / 240 / 360 / 540 deg/s). Fire is withheld by rules layered on top of it in `CTfBot::FightStep` (`server/bot/tf_bot_brain.cpp`). Found, ranked by how often they hit a fight:

| # | Cause | Where | Scope |
|---|---|---|---|
| C1 | **Fire-mode switch holds fire.** At 8 m or more a rifle bot wants Burst (FAMAS, SG 552) or Semi (AK-47, M4A1, Galil ...) (`WantedMode`, P15cf.4). While the weapon's mode differs, `WantTriggerMode` returns false and `out.attack = false`: the bot aims and does not shoot, pressing the mode key every 0.6 s, for up to 1.5 s (`kModeSwitchGiveUp`), and a deploy or a reload does not count toward the give-up. A bot's primary is re-given every round (`tf_bot_random_primary`), so every new rifle starts in its born mode (usually Full-Auto) and **the first contact of almost every round at 8 m+ starts with a hold**; crossing the 8 m band (with hysteresis) mid-fight switches back to Full-Auto, another hold. | `server/bot/tf_bot_tactics_run.cpp` `WantTriggerMode`; `tf_bot_brain.cpp` "`if( !modeOk ) out.attack = false`" | Every game play with rifles. In hostage rounds every Special Force bot (Rebels carry no rifles, H54) |
| C2 | **Burst pause while moving.** A full-auto bot fires `burstRounds` (expert 3) and then waits until the weapon's sustained accuracy is back to `burstResume` (expert 99 %). The weapon recovers only while its holder stands still, so a bot that is moving (closing in, following, side-stepping, the leash walk, a hostage escort) always waits the full `kBurstMaxPause` **1 s** after every 3 rounds. | `game_shared/bot/tf_bot_combat.cpp` `DecideFire` | Every game play; worst for moving SMG bots (all hostage-round Rebels) |
| C3 | **Perception trace budget starves sight (to be measured).** `tf_bot_trace_budget` is 600 traces per second shared by all bots, counted in a 1 s window that resets only when it ends (`TakeTrace`). `Sees` spends up to 3 traces per enemy in the view cone (head, chest, feet; a wall-blocked enemy costs all 3), every bot ticks at 10 Hz and at 20 Hz while answering a hit. With 10 bots and 2 blocked enemies in view on average that is the whole budget; once spent, **every bot is blind for the rest of the window**, its `Seen` entry goes stale after 0.25 s, `firstSeen` restarts at the next sighting and the reaction delay runs again. In a long face-off this gives intermittent "aim, stop, aim" with no shots. No log shows a denied trace today, so this is a hypothesis to confirm with a counter (R3). | `server/bot/tf_bot_perception.cpp` `TakeTrace`, `Sees`; `game_shared/bot/tf_bot_knowledge.cpp` `Note` / `CanAimAt` | Every game play; worse with more bots and in hostage rounds (more bots in a few rooms) |
| C4 | **A guard walks back without firing.** A Rebel guard that is outside its 15 m area and whose target is beyond the 23 m leash walks back to its post with the trigger released, even with the enemy in plain view (`GuardLeashStep`). | `server/bot/tf_bot_hostage_run.cpp` | Hostage rounds only (Rebel guards) |
| C5 | **Hostage line of fire.** A Special Force bot holds fire while any hostage's body capsule (16 u + 2 % of the distance, up to 40 u) is within the line from its eye to 100 u **past** the target; a Rebel does the same for every hostage Special Force does not lead (H37, H63). Guards stand next to the hostages, so a Special Force bot facing a guard at the hostage room often holds; the side step comes only after 0.8 s and is at most 64 u. The P15cq.11 natural 5 v 5 logs show few such holds (`TFBOTH holdfire` 4 and 3 lines in two runs, the line is throttled to 1 per second per bot), so it is a minor cause in natural rounds. | `tf_bot_perception.cpp` `HostageInLine`, `tf_bot_hostage.cpp` `HostageInLineOfFire`, `kHostageBeyondTarget` | Hostage rounds only |
| C6 | A leader (Special Force bot leading hostages) runs past an enemy farther than `kFightFirstDist` that has not hit it in the last second (P15cm.7). By design, but it reads as "looked and walked on". | `tf_bot_hostage_run.cpp` `SetHostageRole` | Hostage rounds only |

Checked and not a cause: the reaction rows, the turn rates (a 90 degree turn takes 0.17 s at expert), the view cone of `inCone` (4 degrees minimum), the teammate-in-line rule (only with a teammate really in the line), spawn protection (only Team Deathmatch and Free For All), the Special Force flank hold (a mission task at desire 30-40, a seen enemy's `FightEnemy` 85 wins).

**Conclusion:** C1, C2 and C3 are general (every game play with bots; hostage rounds show them most because the Special Force bots all carry rifles and the Rebels all carry SMGs). C4, C5, C6 are hostage-specific.

## 2. Why enemies are "nearly impossible to kill" (root cause)

The damage path was read end to end: `tf_bullets.cpp` (trace, shield stop, CS range falloff `DamageAtDistance`) -> `CBasePlayer::TraceAttack` (hit group, CS multipliers head x4, stomach x1.25, legs x0.75) -> `CBasePlayer::TakeDamage` (ghost concussion immunity, `FPlayerCanTakeDamage`, shield filter, armour `tf_armour::Absorb`) -> `CBaseMonster::TakeDamage`.

| # | Cause | Evidence | Scope |
|---|---|---|---|
| K1 | **Armour halves every bullet.** `tf_armour::PenetrationFor` returns 1.0 for every weapon (P15bv.3 Q-PEN: the human answered "use the defaults"), so health takes `0.5 x` every armoured chest, stomach, arm (and, with a helmet, head) hit; Counter-Strike multiplies that 0.5 by each weapon's armour ratio (AK-47 1.55 = 77.5 %, M4A1 1.4, AWP 1.95, Desert Eagle 1.5, P90 1.5, USP 1.0, ... the exact values to be copied from the CS sources). 100 armour soaks 25 % of each hit, so it never runs out within one life: an armoured player needs about **twice** the hits of an unarmoured one. **Hard and expert bots always wear armour, every round, half of them with a helmet** (`tf_bot::RollBotArmor`, `GiveBotArmour`; easy and normal 70 %). | At 20 m, chest hits to kill 100 HP + 100 Kevlar: AK-47 35 dmg -> 17.5 to health = **6 hits** (CS 4, no armour 3); M4A1 7 (CS 5); MP7 20 -> 10 = **10 hits**; P90 17 -> 8.7 = **12 hits** (CS 8); USP 24 -> 12 = 9 | Every game play; worst against hard / expert bots |
| K2 | **Hostage-round Rebels carry no rifles** (H54): a Rebel human fights armoured Special Force bots with SMGs, pistols and shotguns (10-12 SMG hits each, K1). | P15cq.1 | Hostage rounds (Rebel side) |
| K3 | **The human's own spread grows and does not come back while he moves.** Sustained accuracy drops 1 % per shot to 70 % and recovers only while standing still (1.5 s); moving pauses the recovery. At the 70 % floor every shot gets +0.03 spread (about 24 u at 20 m, against a body 10 u half-wide). A player who strafes all fight keeps the worst spread for the rest of his life. | `game_shared/weapons/tf_accuracy.h` (`kSustainedMaxSpread` 0.10, floor 70 %) | Every game play (a binding project rule; any change is the human's call) |
| K4 | **Hard and expert bots crouch to fire at 8 m and more** (P15cf.5): a smaller target with seams between the leg hit boxes; plus they retreat when outmatched. | P15cf.5 | Every game play |
| K5 | **Shield bots:** 0-1 shield bot per team of 4-8 (P15bb.6), also in hostage rounds; bullets stop at the shield. | `tf_bot::ShieldBotsAllowed` | Every team-round mode |

Checked and found correct: the player models `terror.mdl` / `sas.mdl` have 21 hit boxes with groups 1-7 and the Counter-Strike shield box (group 8, index 20, 27 x 8 x 44 u in front of the left arm); the engine skips index 20 because `CBasePlayer::PreThink` sets `pev->gamestate = 1` every frame (bots too: `pfnRunPlayerMove` runs PreThink), so no invisible shield eats bullets. No damage scaling by difficulty exists. No spawn protection in round modes. `FPlayerCanTakeDamage` only refuses team damage (mp_friendlyfire 0) and the FFA / TDM protection. The zombie / survivor code only notes damage outside a Zombie match (`tf_zombie_server::NoteDamage`, `MatchOn`), the 2500 HP and the unlimited reserve exist only in a Zombie match. The hostage hold-fire rule only affects whether a bot pulls the trigger, never damage. Not verified (needs a run): that the server's hit boxes (engine default bone setup: `sequence`, `frame`, `blending`, no gait layer) sit where the client draws the model for a running or crouched player; R7 adds a test-build check.

**Conclusion:** K1 is the main and general cause (about twice the hits against every armoured enemy, and hard / expert bots are always armoured); K2 makes it worse for a Rebel in a hostage round; K3 and K4 lower the human's hit share; K5 is occasional.

## 3. What the reversed spawns mean on the real cs_ maps

Measured from the BSP entity lumps and the CSDM files of the installed maps (`dist\x64\tactical-force\maps`): T = `info_player_deathmatch` (Rebel spawn today), CT = `info_player_start` (Special Force spawn today), distances between group centres, flat metres; "CSDM near zone" = points of `maps/<map>.spawns.cfg` within 10 / 15 / 20 / 30 m of a rescue zone.

| Map | Hostages | Zones | T to hostages | CT to zone | T to zone | CSDM points | CSDM near zone 10/15/20/30 m |
|---|---|---|---|---|---|---|---|
| cs_747 | 5 | 3 | 2 m | 27 m | 41 m | 26 | 6/10/14/18 |
| cs_assault | 4 | 0 (fallback) | 16 m | - | - | 20 | 4/6/6/7 (round the CT spawn) |
| cs_backalley | 4 | 2 | 13 m | 26 m | 13 m | 20 | 4/6/9/14 |
| cs_downed_cz | 4 | 1 | 22 m | 2 m | 66 m | 20 | 1/3/3/4 |
| cs_estate | 3 | 1 | 7 m | 1 m | 46 m | 20 | 0/2/3/4 |
| cs_havana(_cz) | 4 | 4 | 1 m | 27 m | 24 m | 20 / 32 | 1/3/8/15, 2/7/14/27 |
| cs_italy(_cz) | 4 | 1 | 15 m | 4 m | 108 m | 20 / 32 | 0/1/1/2, 1/2/2/4 |
| cs_militia | 4 | 1 | 16 m | 8 m | 83 m | 20 | 0/2/2/3 |
| cs_militia_cz | 4 | 1 | 18 m | 5 m | 82 m | **none** | - |
| cs_office | 4 | 2 | 12 m | 5 m | 80 m | 20 | 1/3/3/5 |
| cs_office_cz | 4 | 2 | 13 m | 5 m | 78 m | **none** | - |
| cs_siege | 4 | 1 | 10 m | **90 m** | 60 m | 20 | 0/0/4/8 |

So on Counter-Strike maps the hostages are next to the T spawn and the rescue zone next to the CT spawn. After the swap Special Force start 1-22 m from the hostages and must walk them 40-110 m back to the zone, which is where the Rebels now start: exactly the human's "Special Force must escort the hostage to the hostage rescue zone". The CSDM files are spread over the whole map and have few points near a zone (0-3 within 15 m on most maps), two maps have no file, and on cs_siege the CT spawn is 90 m from the zone. So "near the zone, from the spawn point file" cannot rely on the CSDM files alone (section 4, D3).

## 4. Proposed design (defaults; every one is open to the human, section 7)

### D1 The spawn swap (`Mode::HostageRescue`, multiplayer only)

- A new virtual `ITfGameMode::SpawnClassFor( tf_teams::Team ) const` (default `tf_teams::SpawnClass`) is the one place a team's spawn class comes from; `CTeamModeBase::GetPlayerSpawnSpot`, the bot chat "at our spawn / at their spawn" (`tf_bot_chat_server.cpp`) and the intermission join spots (`tf_intermission_server.cpp`) call it instead of `tf_teams::SpawnClass`. `tf_teams::SpawnClass` itself stays (the map's CT / T classes; `tf_mode_selftest` pins it).
- `CHostageMode` returns `info_player_deathmatch` for Special Force; Rebels spawn by D3. The swap applies when the map has at least one hostage record (`tf_hostage_server::RecordCount() > 0`); a map with no hostage keeps today's spawns (elimination rounds, H1). Ghost on a cs_ map is a hostage round too, so the ghosts (Rebels) spawn by D3 and Special Force at the hostages (Q2). `tf_mode hostage` on a non-cs_ map follows the same rule (Q3).
- Team colours, models and names do not change; only where each team stands at the round start.
- Log (both builds): `TFHOSTAGE spawns swap=1 sf=info_player_deathmatch rebel=<zone-file|zone-csdm|zone-nav|ct-spawn> points=<n> map=<m>` once per map; per spawn `TFHOSTAGE spawn player=<n> team=<t> source=<...> dist-zone=<m>` (developer 2).

### D2 The fallback rescue zone

H29's "4 m round a Special Force spawn" is anchored to the **map's CT spawn class `info_player_start`**, not to the team (`tf_hostage_server::BeginMap` already looks up `tf_teams::SpawnClass( SpecialForce )` = `info_player_start`, which stays that class). After the swap that area is where the Rebels start (cs_assault, the only installed cs_ map with no zone entity). Anchoring it to the new Special Force spawn would put the zone beside the hostages and end every round at once, so it is not offered. Text change only in the docs (H29 reworded); code unchanged except the comment.

### D3 Rebel spawn points near the rescue zone (`game_shared/tf_hostage_spawn.{h,cpp}`, pure; server `server/tf_hostage_spawn_server.{h,cpp}`)

Built once per map load after the zones (`tf_hostage_server::BeginMap`), in this order, stopping when at least `kMinZoneSpawns` (default 8, Q5) usable points exist:
1. **A Tactical Force hostage spawn file** `maps/<map>.hostage-spawns.cfg` (same 6 / 10-number line format and parser as the CSDM file, `tf_spawn_file::Parse`; team column 1 = Rebel; points the mapper or we authored; our own data, so it may be committed under `content/tactical-force/maps/`). Recorded in game with a test-build command `tf_dev_hostage_spawn_add | _list | _save` (the host's position and view).
2. **The CSDM file's points** within `kZoneSpawnRadius` (default 25 m flat, 3 m up / down) of any rescue zone.
3. **Navigation nodes** (the active source of `tf_nav_source::Choose`, waypoints win) within that radius, that a standing hull fits on, with a floor below (the P15bk.1 D7 checks), at least 96 u apart.
4. **`info_player_start`** (the CT spawn, today's Special Force spawn).
- Never inside a rescue zone box (Q6) and never within 2 m of a hostage. Points of sources 1-3 are hidden `tf_spawnfile_point`-like entities (never sent to clients).
- Pick per spawn: random among the free points (`tf_spawn_pick::Taken`, 64 u), so Rebels start in a different place each round; every point taken -> the least crowded one (no telefrag).
- Pure functions: `CollectNearZone( points, n, zones, nz, radius, out )`, `ThinOut( points, n, minGap )`, `Decide( fileUsable, csdmNear, navNear, ctSpawns ) -> Source`; pinned by a new `TestHostageSpawnSources` in `tf_mode_selftest`.

### D4 Rebel bots: zone holders and hunters (replaces P15cq.9's "every Rebel bot guards a hostage group")

- At the round start (`tf_bot_team`, live phase, once): of the n living non-ghost Rebel bots, `ZoneHolderCount( n )` = ceil( n / 2 ) hold the rescue zones (at least 1 per zone while bots last), the rest hunt (Q7). Ghost Rebel bots keep the Ghost behaviour (P15cf).
- **Holders** (`Role::HoldZone`, new; replaces `Role::GuardHostages` in hostage rounds): `DealGuards` over the zones (weight: the zones the escort routes of D5 reach); a post within `kGuardRadius` 15 m of the zone that sees one of its entrances (the P15cq.9 `PickGuardPost` with the zone as the centre; the entrances are now `EntranceOfRoute` of the escort routes hostage group -> zone, 15 m before the zone). Leash: `LeashAllowsChase` round the zone (15 + 8 m). **R4 applies: a holder walking back fires at a seen enemy in range.**
- **Hunters** (`Role::HuntRescue`, extended): before any hostage is led they move toward the hostage group along the escort routes (an ambush 15-30 m out from the hostages on route 1, then route 2 ...) and fight Special Force wherever seen (no leash); while a hostage is led by Special Force they chase the leader with today's `HunterPick` (H78: the leader, or the hostage on the last-hostage and near-zone cases). The P15cq.9 cap ("at most half the Rebel bots") becomes the D4 split itself.
- Unchanged: H63 hold-fire for protected hostages, H76 a Rebel's Use leads a hostage home, H79 strays (done by hunters only, holders never leave the zone for a stray: Q8), the pick-up rule (D9.9).
- Logs: `TFBOTH zone-split rebels=<n> holders=<h> hunters=<k> zones=<z>`, `TFBOTH holdzone slot= zone= post=`, `TFBOTH ambush slot= route= at=`.

### D5 Special Force bots: escort from the hostages (replaces P15cq.10's routes to the hostages in hostage rounds)

- They start next to the hostages: the P15cm.6 `DecideHostageTask` (GoTo, Call, LeadOut) runs from the first live tick.
- The round plan of `tf_bot_flank_server` is made from the **hostage group to the nearest reachable zone** (start = the group's centre node, objective = the zone's goal node) with the same route finder (up to 3 distinct routes, `KeepRoute`, `RoutesDistinct`).
- Roles: **leaders** (`Role::LeadOut`): the bots that got followers, default 1 leader per hostage group (Q9); **escorts** (`Role::Escort` reused): walk the leader's route 6-12 m ahead of him and stop when he lags (`LeaderLagAction` unchanged); **flankers**: the others, on routes 2 and 3, pushing to the zone to engage the holders when the leader is within 30 m of the zone, or at once when there is one route.
- The P15cq.10 group-hold / push rule stays for the planted-bomb retake (bomb defuse) only; in hostage rounds there is no hold at a cover spot before the push.
- H49 (no early fetch) becomes moot: the hostages are where the bots start.
- Logs: `TFBOTFLANK plan objective=zone routes= from=hostages`, `TFBOTH escort slot= leader= ahead=`.

### D6 Bot reaction fixes (R1-R6) - all game plays by default (Q10)

- **R1 (C1):** a bot never holds fire for a fire-mode switch while it has a target it can aim at: it fires in the mode it has; the switch happens only while no enemy has been Seen for 1 s (between contacts, and right after the round-start give, for the band `Medium`, the most common first contact). `WantTriggerMode` gains `bool targetInSight`. `TestWantedMode` and the P15cf.4 test stage `tf_test_bottactics ... check mode` change (an existing test changes: needs the human's confirmation, section 6).
- **R2 (C2):** the burst pause is capped by difficulty while the bot moves: `DifficultyRow::burstPauseMoving` easy 1.0, normal 0.6, hard 0.35, expert 0.2 s (standing still keeps `kBurstMaxPause` 1 s and the accuracy wait). `DecideFire` gets `bool moving`.
- **R3 (C3):** first a counter: `TFBOT trace-budget used=<n> denied=<n> bots=<n>` once per second when any trace was denied (both builds). Then: a denied trace is not a failed sight (`Sees` returns "unknown" and the bot keeps its last `Seen` state of that enemy for one more tick); the current target gets its trace first every tick; the budget is shared per bot (budget / living bots per second) instead of first come first served; default raised to 2000 (a line trace costs microseconds; to be measured, CPU at most +0.2 ms per frame with 20 bots).
- **R4 (C4):** a guard / holder walking back to its post fires at a Seen target within its weapon's useful range (the shot rules of `FightStep`), only the chase beyond the leash is refused.
- **R5 (C5):** the hostage line of fire tests the point the bot really aims at (head, chest or a shoulder, whichever is clear) with the bot's real aim cone at that distance (`BotAimConeDeg`) instead of 2 % of the distance, the 100 u past the target only inside that cone, and the side step starts after 0.3 s (not 0.8) and may go up to 128 u. H37 / H63 (who protects which hostage) are unchanged.
- **R6:** a first sighting within 30 degrees of the view turns at the answer-hit rate (`HitRowFor`: 720 hard / 900 expert deg/s; easy and normal unchanged).
- **Proof:** a test-build stage `tf_test_botreact <bot#> <target#> rifle|smg|pistol <m> [moving]` that logs `TFBOTREACT first-seen= first-shot= difficulty= weapon= dist= why-held=<none|mode|burst|budget|hostage|leash>`; acceptance: expert first shot within reaction + turn + 0.1 s (about 0.25-0.4 s) at 8, 15 and 30 m with a rifle, natural 5 v 5 hostage rounds on cs_office and cs_italy with `why-held` counts before and after.

### D7 Damage fixes (K1-K5)

- **K1:** `tf_armour::PenetrationFor( weaponId )` returns each weapon's Counter-Strike armour ratio (a table in `tf_armour.cpp`, values copied from the CS 1.6 / ReGameDLL sources; the TF-only guns get the ratio of their CS twin or a value the human names: AR-10, Dragunov (G3SG1's), MP7, Serbu, Colt Python, Beretta M9); pinned by a new `TestArmourPenetrationTable`. This reverses Q-PEN (P15bv.3, answered "use the defaults"). `TestArmour*` cases that assume 1.0 change (section 6). Alternative (Q12): keep 1.0 and give hard / expert bots armour with the same 70 % chance as easy / normal.
- **K2:** decided by the answer to Q11 (H54 Rebel weapons) once Rebels defend a zone at range.
- **K3:** no change proposed (binding rule); Q13 asks whether recovery may continue at a slower rate while walking.
- **K4, K5:** no change proposed.
- **R7 (verification):** a test-build overlay `tf_dev_hitboxes <player#>` draws the server's hit boxes of a player (the engine's studio hull for that entity this frame) over the client's model, to show they line up standing, running, crouched and crouch-walking, from screenshots; only if they do not line up does a fix task follow.

## 5. Tests to define

- `client/tf_mode_selftest.cpp`: `TestHostageSpawnSources` (every branch of `Decide`, radius, inside-zone and near-hostage exclusion, `ThinOut`), `TestSpawnClassFor` (hostage mode with / without hostages, Ghost, every other mode = `tf_teams::SpawnClass`).
- `tf_bot_selftest` (client): `TestZoneHolderCount` (n = 0..32, zones 1..4), `TestDealZones`, `TestEscortRoles`, `TestBurstPauseMoving`, `TestModeSwitchNoHold` (R1), `TestHostageLineAimPoint` (R5), `TestFirstSightTurn` (R6), `TestArmourPenetrationTable` (K1, in `tf_armour` tests).
- In-game (test build): `tf_test_hostage spawns` (every Rebel within the radius of a zone, every Special Force at an `info_player_deathmatch`, both teams on cs_office, cs_italy, cs_assault, cs_siege, cs_militia_cz), `tf_test_bot_hostage holdzone|hunt-ambush|escort`, `tf_test_botreact` (D6), `tf_dev_hitboxes` screenshots (R7).
- Evidence: natural 5 v 5 Default and Ghost on cs_office, cs_italy, cs_assault, cs_siege (rescues, kills per round, time from first sighting to first shot per difficulty, `why-held` counts, hits to kill an armoured bot per weapon); `TestNavSourcePriority` unchanged; real-build smoke run.
- **Existing tests that must change:** `TestWantedMode` / `tf_test_bottactics check mode` (R1: the bot no longer holds for the switch), `TestBotCombat` burst cases (R2), `TestArmour*` absorb cases with penetration 1.0 (K1), `TestHostageLineOfFire` (R5), `tf_test_bot_hostage guard`, `leash-*`, `hunt-*` (D4 replaces the group guards in hostage rounds), `TestBotSplit...` hostage-kind cases and the P15cq.10 flank stages for hostage rounds (D5). **BLOCKED - awaiting human confirmation** for each of these.

## 6. Approved decisions this overrides

| Decision | Today | Proposed |
|---|---|---|
| H29 (P15cm.1) | fallback zone 4 m round "any Special Force spawn" | 4 m round `info_player_start` (the map's CT spawn, now the Rebels' start) |
| Team spawns (P15c, H1-H3) | Rebel on `info_player_deathmatch`, Special Force on `info_player_start` | in a hostage round with hostages: Special Force on `info_player_deathmatch`, Rebels near the zone (D3) |
| H37, H64 (P15cq.9) | every Rebel bot guards a hostage group (15 m), entrances from the Special Force spawns | Rebels split into zone holders and hunters; posts round the zone, entrances from the escort routes |
| H65, H78 (P15cq.9) | hunters split off guards only while a rescue runs, at most half the Rebel bots | hunters from the round start (ambush on the escort routes), then today's chase and pick |
| H79 (P15cq.9) | any guard fetches a stray within its area + 20 m | hunters only (Q8) |
| H63 hold-fire geometry (P15cm.6 / P15cq.9) | capsule 16 u + 2 % distance, 100 u past the target, side step after 0.8 s, 64 u | real aim point and cone, side step after 0.3 s, up to 128 u (who is protected unchanged) |
| H68 (P15cq.10) | Special Force split over up to 3 routes **to the hostages**, hold and push together | up to 3 routes **from the hostages to the zone**: leaders, escorts ahead, flankers; no hold-and-push in hostage rounds |
| H49 (P15cm.7c) | no early fetch | moot (they start at the hostages) |
| H52 | no more bot-rescue tuning beyond P15cq | the escort plan of D5 is new bot-rescue logic (the human asked for it) |
| P15cf.4 D4.4 | a rifle bot holds fire up to 1.5 s to switch its fire mode | never holds with a target in sight (all game plays) |
| P15bb.3a | the burst pause waits up to 1 s whatever the bot does | capped while moving (all game plays) |
| P15bv.3 Q-PEN | armour penetration 1.0 for every weapon | per-weapon Counter-Strike armour ratios (or Q12's alternative) |
| H54 (P15cq.1) | Rebels: secondaries, shotguns, SMGs, knife, shield, frag | to be confirmed (Q11) |

## 7. Open questions for the human (defaults in brackets)

**ANSWERED by the human 2026-12-29:** Q12 as below; every other question (Q1-Q11, Q13-Q15) takes its default ("about the rest, I approve"); the TF-only guns of K1 take the armour ratio of their nearest Counter-Strike twin ("Take the nearest"). The overrides of section 6 and the listed test changes are confirmed with them.

1. **Q1 Swap scope:** only in hostage rounds on maps that have hostages? [yes; a map with no hostage keeps today's spawns]
2. **Q2 Ghost on cs_ maps:** do the ghosts (Rebels) also start near the zone and Special Force at the hostages? [yes, same rule]
3. **Q3 `tf_mode hostage` on a non-cs_ map with hostages:** same swap? [yes]
4. **Q4 Spawn file:** the CSDM files have 0-3 points within 15 m of the zone on most maps and none for cs_militia_cz / cs_office_cz. Do we (a) add our own per-map Rebel spawn file `maps/<map>.hostage-spawns.cfg` recorded in game, then the CSDM points near the zone, then navigation nodes near the zone, then the CT spawn [default], or (b) only the CSDM file with a wider radius, or (c) only the CT spawn points (`info_player_start`, already within 1-8 m of the zone on most maps, but 90 m away on cs_siege)?
5. **Q5 How near is "near the zone":** [within 25 m of a zone; at least 8 points per map]
6. **Q6 May a Rebel spawn inside the rescue zone?** [no]
7. **Q7 Split:** how many Rebel bots hold the zone and how many hunt? [half rounded up hold (at least one per zone), the rest hunt; one bot holds]
8. **Q8 Strays:** who takes a Lost or escaping hostage home now that the hostages start far from the Rebels? [hunters only; holders never leave the zone]
9. **Q9 Special Force roles:** one leader per hostage group, escorts ahead on the leader's route, the rest flank to the zone? [yes]
10. **Q10 Bot reaction fixes R1-R6:** every game play or only hostage rounds? [every game play: the causes C1-C3 are general]
11. **Q11 Weapons (H54-H56):** keep "Rebels: no rifles, Special Force: no frag" now that Rebels defend a zone at range and Special Force escort? [keep, decide after playing]
12. **Q12 Armour (K1):** per-weapon Counter-Strike armour penetration [default], or keep 1.0 and give hard / expert bots armour only 70 % of the time like easy / normal, or both? **ANSWERED by the human 2026-12-29: "I want the penetration like counter strike" -> per-weapon Counter-Strike armour penetration (K1 as designed); bot armour chance unchanged. This reverses P15bv.3 Q-PEN; the `TestArmour*` cases that assume 1.0 change accordingly.**
13. **Q13 Sustained accuracy while moving (K3):** keep "recovery paused while moving" [keep], or let it recover at half speed while walking (not running, not in the air)?
14. **Q14 Round time:** 5:00 stays for the escort? [yes]
15. **Q15 Win rules:** unchanged (clock out with a living hostage = Rebels; all Rebels dead = Special Force; H25-H27, H60, H61)? [yes]

## 8. Files to create / change (after the answers)

- Create: `game_shared/tf_hostage_spawn.{h,cpp}`, `server/tf_hostage_spawn_server.{h,cpp}`, `server/bot/tf_bot_react_test` stage additions or `server/bot/tf_bot_reaction_test.cpp` (`tf_test_botreact`), `server/tf_hitbox_debug.cpp` (test build, `tf_dev_hitboxes`).
- Change: `server/gamerules/tf_mode.h` (`SpawnClassFor`), `tf_team_mode.cpp`, `tf_hostage_mode.{h,cpp}`, `server/tf_hostage_server.cpp` (fallback comment, spawn build call), `server/bot/tf_bot_chat_server.cpp`, `server/tf_intermission_server.cpp`, `game_shared/bot/tf_bot_hostage.{h,cpp}` (holders, hunters, escort roles, line-of-fire aim point), `game_shared/bot/tf_bot_types.h` (`Role::HoldZone`), `server/bot/tf_bot_hostage_run.cpp`, `server/bot/tf_bot_team.cpp`, `server/bot/tf_bot_flank_run.cpp`, `game_shared/bot/tf_bot_flank.{h,cpp}` (objective zone), `server/bot/tf_bot_tactics_run.cpp` (R1), `game_shared/bot/tf_bot_combat.{h,cpp}` and `tf_bot_profile.h` (R2), `server/bot/tf_bot_perception.cpp` (R3, R5), `server/bot/tf_bot_brain.cpp` (R4, R6), `game_shared/tf_armour.cpp` (K1), `client/tf_mode_selftest.cpp`, the bot self-tests, `TACTICAL_FORCE.md` (spawn files, hostage rescue, bots sections), `CLAUDE.md` and the agent wiring blocks (the Hostage rescue bullet), and in `hl`: `content/tactical-force/maps/*.hostage-spawns.cfg` if Q4 (a).
- Suggested task split (for the product owner): P15ct.1 bot fire fixes R1-R4, R6 + the counter (general, first, quick win); P15ct.2 armour K1 + hit box check R7; P15ct.3 spawn swap D1-D3 + spawn file tool; P15ct.4 Rebel holders and hunters D4 + R5; P15ct.5 Special Force escort D5; P15ct.6 acceptance and documents.

## 9. Done when

The human has answered section 7; the product owner has written the P15ct task descriptions; each task's tests pass in the test build (self-tests, stages), the evidence shows the expert bot's first shot within about 0.4 s of a sighting with no `mode` / `burst` / `budget` holds, Special Force starting at the hostages and Rebels near the zone on the listed maps, an armoured bot dying in the CS number of hits; clean x64 real and test builds; a real-build smoke run with no `Host_Error`.

## 10. Decisions (the human's answers, 2026-12-29 to 2026-12-31)

The approved answers of `goal.md` (the human, 2026-12-29: Q1-Q15 = H81-H95; the follow-up answers 1-4 and "I only care about the final result" = H96-H112; the Rebel spawn requirement = H113; the hit-box approval 2026-12-30 = H114), written here in the format of the P15cq section 8. The later decision wins over H1-H80. REPLACED older decisions: H29 (reworded: 4 m round `info_player_start`), H37, H64, H65, H78's cap, H79 (Rebel guards -> holders and hunters), H63's hold-fire geometry, H68 in a hostage round (routes to the hostages -> the escort; it stays for the bomb retake), H49 (moot), H73's sight reach (H105), H18 / H20 / H21 / H22 / H23 / H43 / H51 for a hostage that follows its Special Force rescuer (H97-H103), H70-H72 (only when nobody qualifies, H104), P15cf.4 D4.4 (the mode hold), P15bb.3a (the burst pause while moving), P15bv.3 Q-PEN (armour penetration 1.0), P15az.6 "gamestate 1 for every player" (H114). Acceptance: `44. P15ct.6 Acceptance and documents/evidence.md`.

| # | From | Decision |
|---|---|---|
| H81 | Q1 | Swap scope: only a hostage round on a map with hostages; a map with no hostage keeps today's spawns (task 41). **Replaced by H121 (P15cv).** |
| H82 | Q2 | Ghost on a cs_ map: the ghosts (Rebels) also start near the zone, Special Force at the hostages. **Replaced by H122 (P15cv).** |
| H83 | Q3 | `tf_mode hostage` on a non-cs_ map with hostages: the same swap. **Replaced by H121 (P15cv).** |
| H84 | Q4 | Spawn file: our own `maps/<map>.hostage-spawns.cfg`, then the CSDM points near the zone, then navigation points, then the CT spawn (the navigation step is REPLACED by H113). **Replaced by H122 (P15cv).** |
| H85 | Q5 | Near the zone: within 25 m flat and 3 m up or down; at least 8 points per map. **Replaced by H122 (P15cv).** |
| H86 | Q6 | A Rebel never spawns inside a rescue zone. **Replaced by H122 (P15cv).** |
| H87 | Q7 | Split: half of the Rebel bots rounded up hold the zone (at least one per zone while bots last), the rest hunt; a single bot holds (task 42). **Replaced by H127 (P15cv).** |
| H88 | Q8 | Strays (Lost or Escaping alone) are taken home by hunters only; holders never leave the zone. **Replaced by H127 (P15cv).** |
| H89 | Q9 | Special Force roles: one leader per hostage group, escorts ahead on the leader's route, the rest flank to the zone (task 43). |
| H90 | Q10 | Bot reaction fixes R1-R6 apply to every game play with bots (task 39). |
| H91 | Q11 | Weapon rules H54-H56 stay (Rebels: no rifles; Special Force: no frag); decide after playing. |
| H92 | Q12 | Per-weapon Counter-Strike armour penetration (human: "I want the penetration like counter strike"); the bots' armour chances unchanged; the six TF-only guns take the nearest CS twin; REVERSES P15bv.3 Q-PEN (task 40). |
| H93 | Q13 | Sustained accuracy stays paused while moving. |
| H94 | Q14 | The round stays 5:00 for the escort. |
| H95 | Q15 | Win rules unchanged (H25-H27, H60, H61). **Replaced by H124 (P15cv).** |
| H96 | task 45 | The rescuer is the Special Force member whose call made it follow; strict follow lasts until it is rescued, he stops it, dies, leaves or changes team. |
| H97 | task 45 | No take-over while it follows its rescuer: another member's call is `taken`; overrides H18 / H20. |
| H98 | task 45 | No gunfight pause or flight while it follows its Special Force rescuer; overrides H21 / H22 for it. |
| H99 | task 45 | It walks his trail; the hostage graph only where it cannot walk the trail; overrides H23's route to the leader. |
| H100 | task 45 | Single file, first 1.5 m behind him, each next 1.1 m further; overrides H23's 1.5-3 m band, H43's tie-break, H51's queue between followers of one rescuer. |
| H101 | task 45 | His pace, catch-up up to 1.15 x a man's run (169.6 u/s, 56.5 u/s crouched); overrides H23's walk to 5 m / run beyond. |
| H102 | task 45 | Never stuck: slide, graph, hop; no teleport. |
| H103 | task 45 | Every led hostage moves this way (also one a Rebel leads home); H97 / H98 only for a Special Force rescuer. **Replaced by H125 (P15cv).** |
| H104 | answer 2 | Hand-over: when the rescuer dies, leaves or changes team, the hostage follows the nearest other living Special Force member within 10 m in its sight at once, else it is Lost and acts by its trait (H70-H72 only then). |
| H105 | answer 4 | A hostage runs to a rescue zone whose hostage route is at most 80 m (brave) / 50 m (neutral) / 30 m (coward); no line of sight needed; overrides H73's 20 m / 10 m sight reach (the human 2026-12-31: "accept current"). |
| H106 | task 46 | Who may run: nobody leads it, Held or Lost (cowering too), not blinded, not stopped by its rescuer, no Special Force member it sees within 20 m. |
| H107 | task 46 | Safe: no fight within 15 m for 3 / 5 / 8 s, no Rebel seen or within 8 m, none within 10 m of the route or 12 m of the zone with a line of sight. |
| H108 | task 46 | On the way: a fight, a Rebel seen within 15 m or an unsafe route sends a brave / neutral to cover and a coward scattering; extends H74. |
| H109 | task 46 | Never in the first 10 s of Live. |
| H110 | answer 3 | Rescue first: while a hostage needs rescue no Special Force bot hunts; two of every three spare bots are escorts. |
| H111 | task 43 | A leader never leaves the lead to fight: he shoots on the walk, stops at most 2 s for an enemy within 15 m, never chases or turns back. |
| H112 | task 43 | Re-fetch at once: every 0.5 s each hostage that needs rescue gets a fetcher; a hostage escaping alone gets an escort as cover. |
| H113 | addendum 3 | Generated Rebel spawn points at map load (navigation nodes + random floor samples, up to 12) saved to `maps/<map>.hostage-spawns.cfg` for later use; a hand file is never overwritten (task 41). **Replaced by H122 (P15cv).** |
| H114 | addendum 4 | Hit boxes = the drawn pose, lag-compensated as a whole; engine hull cache off (task 47); the human 2026-12-30: "Ok, approve". |

Reported to the human, not changed: `zombie.mdl` has no head hit group, so zombies take no headshot multiplier.
