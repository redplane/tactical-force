# P15o — SyPB bots that play the mission: architecture design

- **Task:** P15o (`plans/2026-11-30_2026-12-04/p15o-sypb-bots/`). Feature ID **F15.15** (proposed; the product owner assigns the real one).
- **Request (human, verbatim):** "I want to add bot in the game, for now, we already imported SyPB, use it. Make sure the SyPB respect the game mission."
- **Depends on:** P14b (waypoint navigation, `tf-base-73`), P14e (test build), P13q (anti-wallhack), P15b to P15i and P15l (bomb defuse: mode,
  teams, C4, plant / defuse, rounds, notification, result, radar visibility, round HUD / map reset), P15k (the bot empty-weapon policy, already
  in `tf-base-126`). Fork branches from the latest `tf-base-N` (today `tf-base-126`), hl branches `features/p15o-...` (section 13).
- **Revision 2026-12-03 (human, Q-B1 changed):** "bot is only for multi play, for single play, we already have npc". Bots exist only under
  `CHalfLifeMultiplay`; the single-player rules class refuses them (section 0 Q-B1, 2, 6.5, 7, 8, 10, 11, 12, 13, 14; phase-A changes in 13.1).
- **Revision 2026-12-03 (human, bot knowledge relaxed):** "I want to lenient to bot, no need to anti wallhack". The bots' brain may know enemy
  and bomb positions without seeing them (section 0 Q-B12 / Q-B13, 2, 3, 5, 6.3, 6.6, 8, 10, 12, 13.2). **Unchanged:** the P13q / P15i rules for
  **human clients** (server culling in `AddToFullPack`, the bomb entity / sound / radar gates): a human's client still never receives a hidden entity.
- **Revision 2026-12-03 (human, unlimited reserve + walk-over pickup):** "Bot is a fake player, so yes, he will pick up the weapon the same way as
  human. Also, for bot, they will have unlimited backpack ammo". Walk-over pickup is decided (6.10, Q-B18); new Q-B20 and 6.9.3 (unlimited reserve,
  phase D).
- **Revision 2026-12-03 (human, Q-B13 decided + bot classes):** last-seen fire through obstacles and the low-magazine rule (6.9), bot classes
  with a random primary every round (6.10); both form the new **phase D** (13, 13.3). Finding: TF bullets have **no wall penetration** (Q-B14).
  Q-B14 to Q-B19 decided the same day: a fourth class (Sub-machine gunner), no weapon pickups by bots.
- **Status: APPROVED — the human accepted every section 0 default on 2026-12-03 ("defaults OK").** No product-owner pass; the main session
  wrote `description.txt`. Phase A is ready for the developer.
- **Author:** architect agent, 2026-12-03. Code read at `tf-base-126` (hl `main` `8ef0789`). No production code.
- **References:** **[SyPB]** `CCNHsK-Dev/SyPB` at `4c364fb` (the commit P14b ported from; cloned read-only to the session scratchpad on 2026-12-03):
  `Project SyPB/SyPB_BOT/source/basecode.cpp` (task stack `PushTask :2044`, `TaskComplete :2267`, `CheckTasksPriorities :1974`, `SetConditions :1728`,
  `FindItem :722`, `RateGroundWeapon :643`, `RunTask :3441`, `RunPlayerMovement :5904`, `CheckBombAudible :5864`, `OutOfBombTimer :6020`,
  `ReactOnSound :6067`, `IsBombDefusing :6191`), `navigate.cpp` (`FindGoal :33`, `ChooseBombWaypoint :1332`, `FindDefendWaypoint :1378`,
  `FindCoverWaypoint :1485`, `FacePosition :2600`, `CheckCloseAvoidance :2127`), `combat.cpp` (`LookupEnemy :186`, `IsFriendInLineOfFire :531`,
  `DoFirePause :667`, `FireWeapon :704`, `IsWeaponBadInDistance :1079`, `SelectBestWeapon :1728`, `CheckReload :1842`), `control.cpp` (`CreateBot :78`,
  `MaintainBotQuota :444`, `RemoveFromTeam :577`, `KillAll :651`, `Bot::NewRound :983`), `waypoint.cpp` (`InitTypes :1165`: goal / camp / sniper /
  terrorist / counter point lists). **[FWGS]** `engine/xash3d-fwgs/engine/server/sv_client.c:562` (`SV_FakeConnect`), `sv_frame.c:949`
  (`SV_InactivateClients`: fake clients are dropped on every map change), `sv_init.c:802-824` (`maxplayers 1` -> `deathmatch 0`; `coop 1` -> `deathmatch 0`
  with several slots). **[TF]** the P14b, P14c/d, P15b-P15l designs and `game/primext/TACTICAL_FORCE.md`.

---

## 0. Questions for the human (answer before the developer starts)

| # | Question | Architect default (used by this design if accepted) |
|---|---|---|
| **Q-B0** | **Product-owner pass first?** There is no `description.txt`. P13i/P13o/P14 went straight to the architect. | **No product-owner pass**; the main session writes `description.txt` from this design's section 1 and section 13 after approval (P14 precedent). Say "PO first" to change that. |
| **Q-B1** | **Single-player.** A plain single-player game runs with `maxplayers 1` (no free client slot); the single-player rules class (`CHalfLifeRules`) can also run with several slots under `+coop 1 +maxplayers N`. | **DECIDED (human, 2026-12-03; replaces the earlier default): "bot is only for multi play, for single play, we already have npc".** Bots exist only under `CHalfLifeMultiplay` (bomb defuse and MP classic). Under `CHalfLifeRules`, **including `coop 1` with `maxplayers N`**, `tf_bot_add` refuses with one log line and a console message, and `tf_bot_quota` is ignored (one log line per map when it is above 0). **This is a human-decided exception to the SP/MP parity rule:** bots are a multiplayer feature; single-player uses the NPCs (P14c-P14r). The parity evidence for bots is the check that single-player refuses them (10.2 A2). |
| **Q-B2** | **Who fights whom in classic mode** (no teams: MP classic). | Free-for-all, like a classic MP player today: a bot fights every living player (humans and bots) and every NPC hostile to players. Alternative: bots and humans on one side against NPCs only (co-op). |
| **Q-B3** | **Default quota.** | `tf_bot_quota 0`: no bot unless asked. `tf_bot_quota_mode normal` (the number is bots; `fill` = humans + bots). One slot is always kept free for a human (`tf_bot_keep_slot 1`). |
| **Q-B4** | **Bot names.** | A committed list `content/tactical-force/data/bots/names.txt` of 32 neutral call signs (Alpha, Bravo, ... ; no real people, no Valve/CS names); a duplicate gets ` (2)`. Missing file: `Bot 1`, `Bot 2`, ... The scoreboard shows the name only (no "BOT" tag: the client scoreboard is not changed). |
| **Q-B5** | **Buying.** TF has no money and no buy menu (P15f Q-F3). | **Bots do not buy.** They get what players get (the spawn loadout, the C4, survivors keep their weapons) and **pick up** weapons from armouries and the floor (SyPB `FindItem` / `RateGroundWeapon`), with `tf_bot_pickup_weapons 1`. A buy system is a separate task; bots would then port SyPB `PerformWeaponPurchase`. **Pickup part replaced by Q-B18 (2026-12-03): bots no longer pick up weapons (`tf_bot_pickup_weapons 0`); phase D gives them a class primary instead.** |
| **Q-B6** | **Difficulty levels.** | Four: 0 easy, 1 normal (default), 2 hard, 3 expert (table in 6.6). The bot's aim error is **added on top** of the weapon's spread and the sustained-fire rule, never instead of them. No level reads hidden information (5.1). |
| **Q-B7** | **Map without a waypoint file** (`fy_dust_c11` has none) or a `.pwf` without goal waypoints. | No `.pwf`: bots are still added (the round flow and the scoreboard work) but **hold** (6.8): they turn to sounds and fight what they see, move only in a straight line to a seen point the hull probe accepts, never plant or search; one `TFBOT nav=none` line per map. A `.pwf` without goal waypoints: bomb-site nodes are **derived from the map's bomb targets** (6.4). An automatic waypoint generator (SyPB has one) is a later task. |
| **Q-B8** | **Radio and chat.** SyPB has radio commands and chat. TF has no radio. | **Not ported.** Bots need no radio: since Q-B12 every bot reads enemy and bomb positions directly (5); a team shares its plan ("we go to site A") through the team board, which needs no message. |
| **Q-B9** | **After the round end** (the 5 s restart delay). | Bots keep fighting what they see (players can), but start no mission task (no plant, defuse, pickup of the C4). |
| **Q-B10** | **Licence of the SyPB code.** Finding: SyPB's repository `LICENSE` is **GPL-3.0**, but every source file at `4c364fb` carries the **MIT** notice of SyPB / YaPB ("Copyright (c) 2003-2023, by HsK-Dev Blog ... Copyright (c) 2003-2009, by Yet Another POD-Bot Development Team. Permission is hereby granted ..."). P14b recorded GPL-3.0 only. | Treat the port as **GPL-3.0** (the stricter one; TF's files are GPLv3+, so it is compatible) **and** keep the MIT notice, which MIT requires: every ported file's header names the SyPB file and carries the two copyright lines plus "MIT notice: see licenses/NOTICE.txt"; `NOTICE.txt` gets the full MIT text once. The same header fix is applied to the four P14b nav files that were ported earlier (in phase A). Personal, non-commercial project; the fork is public, so the GPL source condition is met. |
| **Q-B12** | **Bot knowledge (anti-wallhack for bots).** | **DECIDED (human, 2026-12-03): "I want to lenient to bot, no need to anti wallhack".** The bots' brain may read every living enemy's position and the bomb's kind and position (carried, dropped, planted) at any time, both teams (5). The P13q / P15i rules for human clients are unchanged. |
| **Q-B13** | **Do bots fire at enemies they do not see?** | **DECIDED (human, 2026-12-03): "No, but if the bot sees the enemy before the enemy hide behind the wall, he can try shooting through wall, but if the weapon is low of ammo, the bot must switch to other weapon or hide to reload".** No general wallbang. Exception: an enemy the bot **itself saw** and lost behind an obstacle within a short window may be shot at through that obstacle (6.9.2). Low magazine: the bot stops firing and switches to a loaded secondary or takes cover and reloads (6.9.1). Phase D. |
| **Q-B14** | **TF bullets have no wall penetration** (every weapon fires "one hit (no wall penetration)"; `TestBackPenetration` is the back-weapon model check, unrelated). | **DECIDED (human, 2026-12-03, as proposed):** breakable-only last-seen fire: the bot fires through an obstacle only when the trace from its gun to the enemy hits nothing but breakables (`func_breakable` / glass with health > 0) or nothing. Never at a solid wall. CS-style penetration for all weapons is not scheduled (it would be its own task). |
| **Q-B15** | **What "40 - 70% chance they use the weapon" means.** | **DECIDED (human, 2026-12-03, as proposed):** each bot draws its own preference `p` once, uniformly in [40, 70] %, when it is created (fixed for its life, shown by `tf_bot_list`). Each round (or spawn in a non-round mode) the primary comes from its class category with probability `p`, else uniformly from the primaries outside that category. |
| **Q-B16** | **Weapon categories.** | **DECIDED (human, 2026-12-03): "MP7, P90, Mac-10 are SMG, so there will be a class named Sub-machine gunner".** Four classes: Shotgunner {M3, XM1014}, Rifleman {AK-47, FAMAS G2, AUG A2}, Sniper {AWP, Dragunov, AR-10}, Sub-machine gunner {MP7, P90, MAC-10}. Every primary belongs to exactly one class. |
| **Q-B17** | **Class assignment.** | **DECIDED (human, 2026-12-03, as proposed):** balanced per team over the **four** classes: a new bot takes the class with the fewest bots of its team (ties by `tf_bot_class_weights`, then random); in classic (no teams) across all bots. `tf_bot_add` accepts an explicit class (`shotgunner`, `rifleman`, `sniper`, `smg`). A bot keeps its class for its life. |
| **Q-B18** | **Pickups, secondary, C4, non-round modes.** | **DECIDED (human, 2026-12-03):** pickups, verbatim: "Next round, bot will receive a random weapons, so no". **Main session's reading (the human may correct it):** bots do **not** pick up weapons from the floor or armouries, primaries or secondaries; `tf_bot_pickup_weapons` defaults to **0** (kept for tests) and the pickup class bonus is dropped. The C4 fetch (mission task R2) is not a weapon pickup and is unaffected. As proposed: the secondary and the C4 are kept at the round's strip; MP classic gives a class primary at every spawn; human players are not affected. This replaces the pickup part of Q-B5. **Walk-over pickup (human, 2026-12-03): "Bot is a fake player, so yes, he will pick up the weapon the same way as human."** A bot that touches a weapon gets it through the normal player touch rule, exactly like a human; only steering toward items is off. |
| **Q-B19** | **Low-magazine threshold and last-seen window.** | **DECIDED (human, 2026-12-03, as proposed):** low = clip <= max( 1, 20 % of the magazine ) (AK-47 6 of 30, AWP 1 of 10, M3 1 of 8); window after losing sight: easy none, normal 1.0 s, hard 1.5 s, expert 2.0 s (6.9). |
| **Q-B20** | **Bot ammo.** | **DECIDED (human, 2026-12-03): "for bot, they will have unlimited backpack ammo".** Bots never run out of **reserve** ammo for any weapon they hold (class primary, secondary, picked-up weapons); the magazine still empties and is reloaded, so 6.9.1 still applies. Humans unaffected. Design 6.9.3: the bot controller tops up the reserve; shared weapon code unchanged; `tf_bot_unlimited_ammo` (default 1). Phase D. |
| **Q-B11** | **Split.** This is too large for one PR. | Three phases, three fork tags, three hl PRs (section 13): **A** bot players (manager, movement, navigation, roam), **B** perception and combat, **C** the bomb-defuse mission. The product owner may turn them into folders P15o / P15p / P15q; until then they live in this one folder. |

---

## 1. Goal

Bots are real players (a client slot, a team, the scoreboard, the real weapons, the round flow) driven by a brain ported from SyPB onto the
existing P14b navigation core; they play the bomb-defuse mission (Rebels carry, plant and guard the C4; Special Force defend, hunt, search and
defuse) and obey every game rule. Per Q-B12 (human) the bots' brain may know hidden enemy and bomb positions; it still fires only at what it sees (Q-B13),
and human clients keep the anti-wallhack rule.

## 2. Findings (verified at `tf-base-126`)

1. **The stock engine API is enough.** `pfnCreateFakeClient` (FWGS `SV_FakeConnect`) gives an edict in a free slot with `FL_CLIENT | FL_FAKECLIENT`,
   state `cs_spawned`, userinfo `name` and `model gordon`. It does **not** call the game's `ClientConnect` / `ClientPutInServer`: the game calls
   them itself (the classic HL bot pattern). `pfnRunPlayerMove( edict, viewangles, forward, side, up, buttons, impulse, msec )` runs the real
   `CmdStart` / `PlayerPreThink` / `PM_Move` / `PlayerPostThink` (so the weapons, the freeze, the plant step and pmove all apply). Fake clients get
   no network messages, no entity packets (`sv_frame.c:935`: `AddToFullPack` never runs for them) and never time out. `kick #<userid>` works on
   them. **No engine change is needed.**
2. **Fake clients are dropped on every map change** (`SV_InactivateClients`, `sv_frame.c:966`). The game must re-add its bots on the new map
   (SyPB `MaintainBotQuota` does the same).
3. **Single-player:** `maxplayers 1` -> one slot, no bot possible. `coop 1` with `maxplayers > 1` -> `deathmatch 0` -> `CHalfLifeRules` (single-player
   rules class) with several slots. Per Q-B1 (human) bots are refused there too; the test is `g_pGameRules->IsMultiplayer()` (`CHalfLifeRules`
   returns FALSE, `CHalfLifeMultiplay` TRUE), not the slot count.
4. **The game already expects bots:** `CBasePlayer::EmptyWeaponPolicy` gives fake clients the bot policy (auto reload and switch, P15k); the radar
   (`tf_radar.cpp:241`) and the mission image (`tf_mode.cpp:605`) skip sending to fake clients; the C4 goes to a random Rebel, bots included.
5. **Navigation:** `tf_nav_world::FindPath`, `NearestReachableNode`, `HullProbe`, `ReportStuck`, the `ILinkCost` hook and `tf_nav::PathFollower`
   are agent-agnostic; `kAbilityPlayerLike` (all seven abilities) is reserved for bots. The `.pwf` flags are parsed (`kNodeGoal`, `kNodeCamp`,
   `kNodeSniper`, `kNodeTerrorist`, `kNodeCounter`, `kNodeCrouch`, `kNodeLadder`).
6. **`de_dust2_cz.pwf`** (477 waypoints): 5 goal waypoints (2 at site A around (1088, 2498, 114), 3 at site B around (-1400, 2700, 20)), 29 camp,
   35 crouch, 40 crossing, 5 terrorist-only and 6 counter-only waypoints. `tf_breaktest.pwf` exists; `fy_dust_c11` has none.
7. **Team flags in SyPB** (`basecode.cpp:3553`, `waypoint.cpp:1180`): a camp waypoint flagged for the other team is not camped on; the team lists
   feed `FindGoal`'s offensive / defensive picks. Paths are not restricted by them.
8. **SyPB "cheats" (allowed again by Q-B12):** `CheckBombAudible` returns the planted bomb's position for every bot of skill > 90 and otherwise by a
   radius (the beep is a public sound in CS); `FindGoal` gives CT bots `g_waypoint->GetBombPosition()` directly; `LookupEnemy` falls back to
   `IsShootableThruObstacle` (shooting through walls at a target it does not see). In TF the beeps reach only allowed clients (`TFBombSnd`,
   P15e 3.9). Q-B12 (human) allows bot omniscience, so the first two come back in a simpler form (the bot reads the bomb directly, 5); the third
   stays out by Q-B13.
9. **Information sources a human really has** (the old contract; since Q-B12 they are no longer a limit for bots, kept as a record): his own view; the radar (teammates always, enemies spotted by
   a living teammate, the bomb per `tf_bomb_vis::AllowsClient`); sounds in his hearing range (`CSoundEnt`, which the player code already fills
   with weapon and movement noise); the damage direction (`Damage` message: the inflictor origin); the public bomb state (`TFBomb`: planted, elapsed,
   timer; the "The bomb has been planted!" centre print); the map's bomb sites (radar badges). `TFRadar_IsSpottedBy` / `TFRadar_IsPointSpottedBy`
   (view cone + clear line) and `tf_bomb_vis::AllowsClient` are callable server functions.
10. **Weapons:** no buy system; the spawn loadout is `TF_GiveDefaultLoadout` (USP + reserve); armouries reset every round (P15f).
11. **Death:** a bot dies through `CBasePlayer::Killed` like any player (MOVETYPE_TOSS, the body falls and settles; `PlayerDeathThink`). It is not a
    `CNpcBase`, so the NPC grounding rule's code is not touched, but the rule's evidence is still required (10.2).

## 3. Decision: how bots are built

| Option | Verdict |
|---|---|
| **A. Run SyPB itself** (its Metamod DLL) | Rejected. Needs Metamod (not in our install), is written for Counter-Strike (CS weapon ids, CS user messages, CS team and buy logic, `cstrike` offsets), cannot see TF's rules, and would read every entity, which breaks the anti-wallhack rule. |
| **B. A player-model NPC** (`CBaseNpcPlayer`, P14r) | Rejected. It has no client slot, no scoreboard row, no team in the round counts, its own magazine instead of the real weapon code, so it would not "be a player". |
| **C. Port SyPB's bot brain into the game DLL, drive fake clients through the stock engine API** | **Chosen.** Bots are `CBasePlayer` edicts created by `pfnCreateFakeClient`; a server-side controller (composition, not a `CBasePlayer` subclass: no save layout change, no class factory change in `ClientPutInServer`) decides and calls `pfnRunPlayerMove` every frame. Every rule (freeze, teams, friendly fire, plant / defuse, weapons, sustained-fire accuracy, empty-weapon policy, round counts) applies because the bot goes through the same code as a human. |

**What is ported from SyPB `4c364fb`** (rewritten: no globals, no Metamod, no CS ids; pure where possible):

| SyPB | TF module | What |
|---|---|---|
| `basecode.cpp` `PushTask`, `TaskComplete`, `RemoveCertainTask`, `CheckTasksPriorities`, `ResetTasks`, `GetCurrentTask` | `game_shared/bot/tf_bot_tasks` | the task stack with desires (pure) |
| `navigate.cpp` `FindGoal` (base mode, DE branch, tactic choice with aggression / fear), `ChooseBombWaypoint` (without the audible cheat), `FindDefendWaypoint`, `FindCoverWaypoint` (selection part) | `game_shared/bot/tf_bot_goals` | goal choice over candidate lists the server gives (pure) |
| `basecode.cpp` `SetConditions` (enemy / sound / damage reactions), `RunTask` (per-task transitions for the tasks kept), `OutOfBombTimer`, `IsBombDefusing` | `game_shared/bot/tf_bot_mission`, `server/bot/tf_bot_brain` | the mission decisions (pure) and their execution |
| `combat.cpp` `LookupEnemy` (target choice; without the through-wall fallback), `IsFriendInLineOfFire`, `DoFirePause`, `FireWeapon` (trigger handling), `IsWeaponBadInDistance`, `SelectBestWeapon`, `CheckReload` (only the "reload when no enemy and clip < 1/3" part; the empty magazine is P15k's bot policy) | `game_shared/bot/tf_bot_combat`, `server/bot/tf_bot_brain` | target scoring, fire decision, weapon preference (pure) |
| `basecode.cpp` `FindItem`, `RateGroundWeapon` | `game_shared/bot/tf_bot_combat` (rating), `server/bot/tf_bot_perception` (finding) | weapon pickup |
| `navigate.cpp` `FacePosition`, `SetStrafeSpeed`, `CheckCloseAvoidance`; `basecode.cpp` `RunPlayerMovement` (msec) | `game_shared/bot/tf_bot_steer` | turn-rate-limited aim, move vector -> forward / side, teammate avoidance (pure) |
| `control.cpp` `CreateBot`, `AddBot`, `MaintainBotQuota`, `RemoveFromTeam`, `RemoveRandom`, `KillAll`, `ListBots`, `Bot::NewRound` | `server/bot/tf_bot_manager`, `game_shared/bot/tf_bot_quota` | creation, quota (pure decision), kick, kill, list, per-round reset |
| personality `Normal` / `Rusher` / `Careful` (`m_agressionLevel`, `m_fearLevel`) | `game_shared/bot/tf_bot_profile` | personality rows |

**Not ported:** experience / danger tables (`Experience.cpp`), chat (`chatlib.cpp`), radio (`CheckRadioCommands`, `RadioMessage`), buying
(`PerformWeaponPurchase`), grenades, knife, shield, hostage / VIP / zombie modes, double jump, spray logos, the AMXX API, the waypoint editor and
auto-waypointing, `CheckBombAudible` (not needed: Q-B12 gives every bot the bomb's position directly, which is what `GetBombPosition` in `FindGoal`
did and **is** used, 6.3), `IsShootableThruObstacle` (Q-B13), the Metamod / engine glue (`interface.cpp`,
`engine.cpp`, `netmsg.cpp`: TF gives the bot its facts directly, see 5).

**Licence (Q-B10):** each ported file's header: `Portions ported from SyPB (CCNHsK-Dev), <SyPB file> @4c364fb. SyPB is GPL-3.0 (repository) with MIT
notices (files): Copyright (c) 2003-2023 HsK-Dev Blog; Copyright (c) 2003-2009 Yet Another POD-Bot Development Team. See licenses/NOTICE.txt.`;
fork commits carry `Ported-from: CCNHsK-Dev/SyPB@4c364fb <file>`; `content/tactical-force/licenses/NOTICE.txt`: the SyPB paragraph lists the bot
logic too and appends the MIT permission text once (GPL-3.0 text is already shipped).

## 4. Module layout (fork)

Pure modules are compiled into both DLLs (the client self-test exercises them), like `game_shared/nav` and `game_shared/npc`.

| Layer | File | Role |
|---|---|---|
| pure | `game_shared/bot/tf_bot_types.h` | `Difficulty`, `Personality`, `TaskId`, `Role`, `KnowSource`, `Fact` structs |
| pure | `game_shared/bot/tf_bot_profile.{h,cpp}` | difficulty rows (6.6), personality rows, clamps, `ParseDifficulty`, `ParseTeamArg` |
| pure | `game_shared/bot/tf_bot_names.{h,cpp}` | parse the names file, pick an unused name, make a duplicate unique |
| pure | `game_shared/bot/tf_bot_quota.{h,cpp}` | `QuotaStep`: how many bots to add or remove now (mode, humans, bots, maxplayers, keep-slot, team balance) |
| pure | `game_shared/bot/tf_bot_knowledge.{h,cpp}` | the bot's memory of enemies / bomb / sounds with source and time; forgetting; `CanAimAt`, `LastKnown` |
| pure | `game_shared/bot/tf_bot_tasks.{h,cpp}` | SyPB task stack |
| pure | `game_shared/bot/tf_bot_goals.{h,cpp}` | goal picks over node candidates (attack site, defend spot, camp, cover, search order) |
| pure | `game_shared/bot/tf_bot_mission.{h,cpp}` | the bomb-defuse and classic decision tables (6) |
| pure | `game_shared/bot/tf_bot_combat.{h,cpp}` | target scoring, fire decision, weapon rating per distance, zoom decision |
| pure | `game_shared/bot/tf_bot_steer.{h,cpp}` | aim turn, move vector to `forward` / `side`, buttons from `tf_nav::Steer`, msec |
| server | `server/bot/tf_bot_manager.{h,cpp}` | fake-client creation and removal, quota, map change, cvars and commands, the per-frame loop, `TFBOT` logs |
| server | `server/bot/tf_bot.{h,cpp}` | `CTfBot`: one controller per bot slot (EHANDLE to the player, profile, knowledge, task stack, nav state) |
| server | `server/bot/tf_bot_perception.{h,cpp}` | **the only code that looks at other entities** (5): sight, radar share, hearing, damage, bomb, items |
| server | `server/bot/tf_bot_brain.{h,cpp}` | runs the tasks: mission tick (10 Hz), combat, pickup; turns decisions into a move intent |
| server | `server/bot/tf_bot_nav.{h,cpp}` | `PathFollower` with `kAbilityPlayerLike`, re-plans, stuck reports, the per-map site table (6.4), no-waypoint hold (6.8) |
| server | `server/bot/tf_bot_actuator.{h,cpp}` | builds the user command and calls `pfnRunPlayerMove`; weapon select / drop through the same player functions a client command uses |
| client | `client/tf_bot_selftest.cpp` | `tf_bot_selftest` (test build) |
| data | hl `content/tactical-force/data/bots/names.txt` | bot names (Q-B4) |

**Hooks into existing code (small, listed in 11):** `StartFrame` (after `g_pGameRules->Think()`), `ClientDisconnect`, `ServerActivate`,
`ServerDeactivate`, `GameDLLInit` (cvars), `CBasePlayer::TakeDamage` (the damage direction for a bot victim), `ITfGameMode` (two new members, 7).

## 5. Bot knowledge (lenient, human decision Q-B12 of 2026-12-03)

### 5.1 Rule

The brain still reads the world only through `tf_bot::WorldView`, filled by `tf_bot_perception` (one place, easy to change later), but the view is
**no longer limited to what a human in the bot's seat could know**. One rule remains: **aiming and firing need the bot's own current sighting**
(Q-B13). Everything else may be used to choose goals, routes, look directions and tasks.

| Source (`KnowSource`) | Gives | Built with | Used for |
|---|---|---|---|
| `Seen` | enemy / NPC: position, velocity, weapon class, carries C4; refreshed each perception tick | view cone (`tf_bot_fov`, default 100) + a clear trace from the eye to the head, chest or origin (SyPB `CheckVisibility`); `FL_NOTARGET`, dead and same-team targets skipped | **the only source that allows aim and fire** (`CanAimAt`) |
| `Server` (new) | every living enemy player's and hostile NPC's position and whether he carries the C4 | the server's player and NPC lists, refreshed every perception tick (0.1 s); `FL_NOTARGET` skipped | hunting, routes, pre-aim, carrier tracking, role choice |
| `Bomb` | the bomb's kind (carried / dropped / planted) and position, **for both teams, always** | `tf_bomb_vis::Current` only (`AllowsClient` is **not** asked for bots any more) | fetch, guard, defuse, Special Force going straight to the planted bomb |
| `BombPublic` | planted / defused / exploded, elapsed, timer | the mode's facts (7) | timing: escape, defuse feasibility |
| `Heard`, `Hit` | as before (sound position, inflictor origin) | `CSoundEnt`, `TakeDamage` | turning toward a threat quickly (they now add little over `Server`, kept for reaction realism) |
| `Radar` | dropped (covered by `Server`) | none | none |
| `Map`, `Team` | sites, graph; teammates' positions and the team plan | site table (6.4), controllers | as before |

**Human clients unchanged:** `AddToFullPack` culling (P13q), `tf_bomb_vis::AllowsEntity` / `AllowsClient` for human clients (P15e 3.9 / P15i),
`TFBombSnd` and the radar gates are not touched. Bots never received packets anyway (fake clients); this decision changes only what the bot brain
reads on the server. Classic mode: `Server` gives every other living player (free-for-all, Q-B2) and every hostile NPC; no `Bomb`.

### 5.2 Memory

`tf_bot_knowledge::Memory` keeps up to 16 entries (entity index, source, position, time). `Server` entries are replaced every tick and never
counted as a sighting. `Seen` entries older than `reaction` (6.6) become `LastSeen`; entries are forgotten after `tf_bot::kForget` (8 s, `Hit` 3 s,
`Heard` 5 s; `Server` 0.5 s, it is refreshed anyway). `CanAimAt( e )` = a `Seen` entry of this tick first seen at least `reaction` seconds ago
(unchanged). `NoteBomb( kind, pos, now )` always stores the position. Perception runs at 10 Hz per bot, staggered; the trace budget
`tf_bot_trace_budget` covers only the `Seen` traces (the `Server` source costs no trace).

## 6. Behaviour

### 6.1 Every frame (all modes)

1. **Dead:** wait; when the rules allow a respawn (`FPlayerCanRespawn`), press `IN_ATTACK` after a random 1 to 3 s (HL `PlayerDeathThink` needs a
   button). Bomb defuse: dead players wait for the next round (P15f), so nothing happens until the restart.
2. **Brain tick** (10 Hz, staggered): perception -> knowledge -> `SetConditions` (new enemy, heard, hit, bomb news) -> task priorities -> current
   task step -> a **move intent** (goal point or path, stance, look target, trigger, use, weapon wanted).
3. **Every frame:** the nav follower (target point, style), `tf_bot_steer` (turn the view toward the look target at the difficulty's turn rate; the
   move direction relative to the view yaw -> `forward` / `side` at the wanted speed; jump / duck / use buttons; teammate avoidance), then
   `pfnRunPlayerMove` with `msec = clamp( frametime x 1000, 1, 100 )`.

### 6.2 Task stack (SyPB, ported)

`TaskId`: `Normal` (roam / go to goal), `Pause`, `MoveToPosition`, `PickupItem`, `Camp`, `PlantBomb`, `DefuseBomb`, `FightEnemy`, `HuntEnemy`
(SyPB `ACTIONFORENEMY`), `SeekCover`, `EscapeFromBomb`, `DestroyBreakable` (phase C, reuses P14g's `tf_npc_break`). Each has a desire 0..100; the
highest runs; `canContinue` tasks resume after an interruption (SyPB semantics). Desires: `EscapeFromBomb` 100, `DefuseBomb` 95, `PlantBomb` 89,
`FightEnemy` 85 (90 when hit in the last second), `SeekCover` 75, `HuntEnemy` 60, `PickupItem` 50, `Camp` 40, `MoveToPosition` 30, `Normal` 10,
`Pause` 5. Mission rules (6.3) may lower `FightEnemy` (a planting carrier who sees an enemy far away keeps planting when `planting time left` <
`reaction` x 2).

### 6.3 Bomb-defuse mission (multiplayer, `CBombDefuseMode`)

Facts per tick (7): phase, round seconds left, `BombPublic`, am I the carrier, the C4 kind and position (always, Q-B12), every enemy's position
(`Server`), the site table.

**Any phase:** `Freeze` -> no move, no fire (the rules enforce it too); the bot turns toward its first path node and picks its plan. `Ended`
(Q-B9) -> no mission task is pushed and running ones (`PlantBomb`, `DefuseBomb`, `PickupItem` of the C4) are dropped; fighting continues.
`Idle` -> classic roaming (6.5) without fire at teammates.

**Team plan (Rebels):** at the first Live tick the lowest-index living Rebel bot picks the attack site, shared with the Rebel bots as `Team`
knowledge; re-picked when the carrier changes and the new carrier is nearer to the other site by 30 %. **Revised (C1 showed every plant at the same
site):** the "least path distance + random 0..128" pick always gives the nearest site on `de_dust2_cz`. New pick (`PickAttackSite`): each site gets
the weight `1 / pathDist`, floored so no site is below 30 %; Rusher x2 on the nearest, Careful x2 on the one with fewer living Special Force within
1024 u (`Server`); the site planted at in the last two rounds gets x0.5; a seeded roll picks. Log `TFBOT plan ... weights=<a>,<b>`.

| Rebel state | Condition | Task (goal) | Ends |
|---|---|---|---|
| R1 Carry | carries the C4, not planted | `MoveToPosition` (a node of the plan site, 6.4) then, inside the zone (`tf_bomb::InZone`), `PlantBomb`: select `weapon_c4`, stand still, hold `IN_ATTACK` until `OnBombPlanted` | planted; enemy **seen** within 1500 u -> `FightEnemy`, then resume; the plant is aborted by the rules if he moves. **Revised (C1: 3 of 9 rounds without a plant):** inside the zone the carrier commits (no `FightEnemy` unless an enemy is seen within 600 u or he is hit); with `roundLeft` < 40 s he plants at the nearest zone point of any site (D-C3); a plant aborted 3 times at one spot moves him to another site node; the plan is re-picked when `Server` shows 2+ more living Special Force at the plan site than at the other |
| R2 Fetch | C4 dropped (`Bomb`, always known), I am the nearest living Rebel bot by path | `PickupItem` (the dropped C4's position) -> becomes R1 | picked up, or another Rebel is nearer by 25 % |
| R3 Escort | not the carrier, not planted | `MoveToPosition` toward the plan site, staying 256..768 u from the carrier when he is a bot; at the site `Camp` on camp nodes not flagged `kNodeCounter` | planted -> R4 |
| R4 Guard | planted, bomb left > escape time | `Camp` at `FindDefendWaypoint( bomb )`: a camp node (else any node) within 1024 u path distance with a clear line to the bomb, not used by a teammate | bomb left <= escape time -> R5 |
| R5 Escape | planted, bomb left <= escape time = path time out of `tf_bomb::BombRadius()` + 3 s (SyPB `OutOfBombTimer`) | `EscapeFromBomb` to the nearest node outside the radius | round end |

**Special Force:**

| SF state | Condition | Task (goal) | Ends |
|---|---|---|---|
| S1 Defend | not planted; role Defend (bots dealt in index order to site A, site B, A, B ...; Rusher personality takes Hunt instead) | `Camp` on camp / sniper nodes not flagged `kNodeTerrorist` within 1024 u of the site (sniper nodes only with a scoped weapon); moves to another one every 15..30 s (SyPB camp time). New (Q-B12): when the carrier (`Bomb` Carried / Dropped) comes within 1500 u path of a site, half the defenders of the other site rotate to it | planted -> S3 |
| S2 Hunt | not planted; role Hunt | `HuntEnemy` to the carrier's current position (`Bomb` Carried / Dropped), else the nearest enemy (`Server`), re-planned every 1 s | enemy seen -> `FightEnemy`; planted -> S3 |
| S3 Defuse | planted (the position is always known, Q-B12), I am one of the two nearest SF bots by path; the first defuses, the second covers and takes over if the first dies | `MoveToPosition` (the bomb) then `DefuseBomb`: look at the bomb, stand (or crouch when the bomb is low), hold `IN_USE` until `OnBombDefused`; others `Camp` at defend nodes around it | defused; bomb left < `kDefuseTime` + travel -> S5; enemy seen within 800 u and bomb left > `kDefuseTime` + 5 s -> fight first |
| S4 Search | **removed** (Q-B12: a planted bomb's position is always known). `PickSearchSite` stays in the pure module as the fallback for a bomb without a position (cannot happen today: `tf_bomb_vis::Current` always gives the entity) | none | none |
| S5 Escape | planted, the defuse cannot finish before the blast | `EscapeFromBomb` | round end |

S3 also applies to the non-defusing Special Force bots: they move to defend nodes around the bomb (cover) instead of searching, and clear the
Rebel guards (`Server` gives their positions; they still fire only on sight). C4 rules the bot never bends: a Special Force bot never tries to pick the C4 up (the rules refuse it anyway); a Rebel bot never drops the C4 on
purpose; nobody plants or defuses in `Freeze` or `Ended`.

### 6.4 Bomb sites from waypoints, with fallbacks

At level start (after `tf_nav_world::LevelInit` and `CBombDefuseMode::OnLevelStart`) `tf_bot_nav` builds one `SiteNodes` row per bomb target
(`func_bomb_target` brush bounds, else `info_bomb_target` + 256 u, the zone rule of `tf_bomb::InZone`):

1. **Goal waypoints** (`kNodeGoal`) whose floor point is inside the site (or within 384 u of its centre) belong to it; source `pwf`.
2. A goal waypoint that matches no site is ignored (`TFBOT sites ignored-goal node=<n>`).
3. A site with no goal waypoint gets the reachable nodes whose floor point is inside it; still none -> the nearest reachable node within 512 u of
   the centre, then the last step is a straight walk to the centre checked by `HullProbe`; source `derived`.
4. No site at all (a broken `de_` map): bomb-defuse bots behave as classic and log `TFBOT sites none`.
5. Defend / camp candidates per site: camp and sniper nodes within 1024 u path distance; none -> any nodes 256..1024 u from the centre with a clear
   line to it.
Site names: the radar's rule (`client/minimap_markers.cpp` `ParseWorldEntities`: the entity's `label` key, else A, B, C ... in entity-lump order, counting `func_bomb_target` / `info_bomb_target` / `info_tf_objective`), so a bot's plan and the human's radar badge agree; the server walks the entities in the same order. One line per map:
`TFBOT sites map=<m> count=<n> A=<nodes> (pwf|derived) B=<nodes> (pwf|derived)`.

### 6.5 Classic mode (MP classic only)

No teams, no bomb. Multiplayer only (Q-B1: the single-player rules class never has bots). `Normal` roaming to goals picked by
SyPB `FindGoal` tactics without the DE branch (camp, goal, forward, back-off nodes by personality), `PickupItem` for a better weapon (only with `tf_bot_pickup_weapons 1`, Q-B18), `FightEnemy`
against every visible living player and every NPC whose `IRelationship` toward the bot is hostile (Q-B2), `SeekCover` when health < 30 and an
enemy is seen, respawn as 6.1.

### 6.6 Combat and difficulty

- **Target:** the scored `Seen` enemy (distance, facing me, is shooting, carries the C4 / is defusing: x2); `FightEnemy` keeps it until lost for
  `reaction` x 3, then `HuntEnemy` to its **current** position (`Server`, Q-B12). It never fires at it unseen, except the last-seen fire of 6.9.2 (Q-B13).
- **Pre-aim (new, Q-B12):** while moving, the view leads toward the nearest `Server` enemy within 1500 u whose path passes the next corner (the
  look target is the corner point on the line toward him), so the bot faces the enemy when he comes into sight; the shot still waits for
  `CanAimAt` (the `reaction` delay applies, so difficulty keeps its meaning).
- **Aim:** the view turns at `turnRate`; the aim point is the chest (head with `headshot %`); the error is `tf_npc_aim::Deviate` with
  `CurrentAccuracy( min, max, aimTime, aimIn )` (the P14d pure functions), applied to the view angles before the shot. The weapon's own cone and the
  **sustained-fire rule** (`CBaseWeaponContext`, drop per shot, min accuracy, recovery standing still) then apply as for any player, because the bot
  fires the real weapon.
- **Trigger** (SyPB `FireWeapon` / `DoFirePause`, adapted): fire only if `CanAimAt` and the view is within the cone of the target; hold fire when
  `IsFriendInLineOfFire` (a 16 u capsule trace along the aim hits a teammate within the target distance, also with `mp_friendlyfire 1`); at
  distance > 1000 u with a non-sniper, tap (release until the weapon's current accuracy is back above `tapAccuracy`, so the sustained-fire loss is
  respected); Semi weapons release `IN_ATTACK` between rounds (the Semi latch); Burst is one press per burst; scoped weapons zoom (`IN_ATTACK2`)
  above 800 u and stand still before the shot.
- **Weapons:** `SelectBestWeapon` by `tf_bot_combat::RateWeapon( class, distance )` over what it carries (registry `WeaponClass`); reload when no
  enemy is known and the clip < 1/3; the empty magazine is P15k's bot policy (auto reload / switch). Pickup rating (only with `tf_bot_pickup_weapons 1`, off by default since Q-B18; SyPB `RateGroundWeapon`):
  replace the primary only by a better class row (Rifle > MarksmanRifle > SubmachineGun > Shotgun > SniperRifle for difficulties 0-1; SniperRifle
  first for a Careful bot at 2-3), never while an enemy is known.

| Difficulty | reaction (s) | turnRate (deg/s) | aim min / max (%) | aim-in (s) | headshot % | tapAccuracy (%) | hearing scale |
|---|---|---|---|---|---|---|---|
| 0 easy | 0.50 | 150 | 20 / 55 | 1.6 | 5 | 85 | 0.6 |
| 1 normal | 0.35 | 240 | 35 / 75 | 1.1 | 15 | 80 | 0.8 |
| 2 hard | 0.22 | 360 | 50 / 88 | 0.7 | 30 | 75 | 1.0 |
| 3 expert | 0.12 | 540 | 65 / 96 | 0.4 | 45 | 72 | 1.0 |

(Values are proposals for the human to tune by play; no level changes a knowledge source.)

### 6.7 Navigation

`CTfBot` owns a `tf_nav::PathFollower` and an `EdgeBlacklist`; paths are planned with `kAbilityPlayerLike` (jump links, crouch, ladders, water and
drops allowed: the bot moves through pmove, so it can do all of them). `Steer.style` maps to buttons: `Crouch` -> `IN_DUCK`, `Jump` -> `IN_JUMP`
on the link start (plus `IN_DUCK` in the air for a double-jump link), `Ladder` -> look up / down the ladder and `forward`, `Swim` -> `up` toward
the target height, `Drop` -> walk off. Stuck (`Steer.status == Stuck`): jump once, strafe once (SyPB `CheckTerrain`), then `ReportStuck` and re-plan,
as the NPC does. Teammates closer than 48 u ahead: strafe aside (SyPB `CheckCloseAvoidance`).

### 6.8 No waypoint file (Q-B7)

`tf_nav_world::Loaded()` false: one `TFBOT nav=none map=<m> (bots hold position)` line; bots stay at spawn, look around (turn to `Heard` / `Hit`
positions), fight `Seen` enemies, and walk only straight toward a `Seen` enemy or item when `HullProbe` accepts the whole segment; no plant, no
search, no site table.

### 6.9 Ammo discipline and last-seen fire (phase D, Q-B13 human)

#### 6.9.1 Low magazine

`low = clip <= max( 1, floor( 0.2 x maxClip ))` (`tf_bot_combat::MagazineLow`). Checked every brain tick for the weapon in hand:

| Situation | Action | Log |
|---|---|---|
| low, an enemy `Seen` or lost < 2 s ago, the secondary has a loaded magazine, enemy within 1200 u | release the trigger, switch to the secondary (`SelectItem`, the same path as the client's weapon command); fight with it; switch back and reload when no enemy is `Seen` for 2 s | `TFBOT ammo low slot= weapon= clip= action=switch` |
| low, an enemy known (`Seen` or `Server` within 1500 u), no loaded secondary or the enemy is farther | push `SeekCover` (SyPB `FindCoverWaypoint`: the nearest node within 512 u path with no clear line from any `Server` enemy within 1500 u), reload there (`IN_RELOAD`), resume the previous task when the reload ends | `... action=cover` |
| low, no enemy known within 1500 u | reload in place (`IN_RELOAD`; also SyPB `CheckReload`'s "clip < 1/3 and no enemy") | `... action=reload` |
| both weapons low and an enemy `Seen` within 400 u | keep firing (cover would be death) | `... action=last-stand` |

The empty magazine still follows P15k's bot policy (automatic reload / switch) as a safety net; 6.9.1 acts before the clip reaches 0, so it
normally never triggers. The human player's P15k policy (no automatic switch, manual reload) is unchanged.

#### 6.9.2 Last-seen fire through an obstacle

A bot may keep firing at an enemy it lost from sight when **all** hold (`tf_bot_combat::DecideLastSeenFire`, pure):
1. the bot itself had a `Seen` entry on that enemy (its own sighting, not `Server`) and lost it less than `lastSeenWindow` ago (difficulty row: easy
   0 = never, normal 1.0 s, hard 1.5 s, expert 2.0 s);
2. the aim point is the enemy's **current** chest position (`Server`, Q-B12), at most 2000 u away;
3. the shot can pass (Q-B14 default): a trace from the gun to the aim point hits only breakables (health > 0) or nothing; with "add penetration" it
   becomes the penetration rule of the weapon;
4. no teammate in the line of fire (6.6), the magazine is not low (6.9.1), the round phase allows firing;
5. at most `lastSeenRounds` rounds are fired (automatic 5, Semi / Burst 3, sniper and shotgun 1) per lost sighting.

The bot **gives up** when the window ends, the round budget is spent, the enemy is seen again (normal fire), the trace stops passing (a solid
wall), or the magazine is low. Logs: `TFBOT lastseen fire slot= target= since= rounds=`, `TFBOT lastseen stop slot= why=window|budget|seen|blocked|ammo`.
Sustained-fire accuracy and the aim error apply as usual (the shots are ordinary shots).

#### 6.9.3 Unlimited reserve ammo (phase D, Q-B20 human)

- **Where:** only in the bot controller. After `pfnRunPlayerMove` for a bot (so after its `PostThink` and weapon frame), `tf_bot_manager::Frame`
  calls `CTfBot::TopUpReserve()`: for each item the bot carries that has an ammo type (`PrimaryAmmoIndex() >= 0`; the C4 and other
  `Equipment` have none and are skipped), `m_rgAmmo[index] = tf_bot::ReserveTopUp( m_rgAmmo[index], maxClip, iMaxAmmo1(), enabled )`.
  `ReserveTopUp` (pure) keeps the reserve **at least one full magazine** (`min( maxClip, maxCarry )`, the P12m carry limit never exceeded) and
  leaves a larger reserve alone. Every reload therefore finds a full magazine's worth, every frame, so the bot can never run dry; the secondary and
  picked-up weapons are covered because the loop walks every carried item. Shared ammo types (two weapons on one ammo) are handled by the same slot.
- **Not touched:** `CBaseWeaponContext`, `tf_reload`, the weapon `.cpp` files, `GiveAmmo`, the human player's ammo. No network effect (fake
  clients receive no messages; the reserve is not part of the delta for other clients).
- **Death and drops:** the bot's weapon box packs what a player's drop packs (P11d / P14z2); because the controller keeps only a one-magazine
  floor (not the carry maximum), a human who picks up a dead bot's weapon gets at most about one magazine of reserve, as from a human's drop.
- **P15k:** the bot empty-weapon policy (`tf_empty_weapon::kBotPolicy`: automatic reload, automatic switch) is unchanged in code. With unlimited
  reserve an empty magazine always has a reserve to reload from, so the automatic reload always runs and the "no ammo at all -> switch" branch is
  never reached for a bot (it is still reached with `tf_bot_unlimited_ammo 0`). 6.9.1 normally reloads or switches before the magazine is empty.
  The human's P15k rule (an empty weapon stays in hand, reloaded by hand) is unchanged.
- **Sustained-fire accuracy:** unchanged. The shots, the drop per shot, the minimum accuracy and the recovery are the weapon's own; ammo has no
  effect on accuracy.
- **Setting:** `tf_bot_unlimited_ammo` (both builds, default 1; 0 = bots use ammo like players, for tests and comparison).
- **Log:** one `TFBOT ammo unlimited slot= weapon= floor=<n>` line per weapon per life (`at_aiconsole`), not per frame.

### 6.10 Bot classes and a random primary every round (phase D, human 2026-12-03)

Human: "I want to give bot random primary weapons. There will be some classes for BOTs: Shotguner (who prefer shotguns), Rifle man (who prefers rifle),
Sniper (who prefers sniper including semi-auto sniper). Bot will have 40 - 70% chance they use the weapon, for round base game, each new round, bot
will be given a new weapon (the old weapon will be stripped)."

- **Classes and categories (Q-B16, human):** `Shotgunner` {M3, XM1014}, `Rifleman` {AK-47, FAMAS G2, AUG A2}, `Sniper` {AWP, Dragunov, AR-10},
  `SubMachineGunner` {MP7, P90, MAC-10}; the primary pool = every registry row in HUD slot 1 (Primary) that the install has (classes Shotgun, Rifle,
  MarksmanRifle, SniperRifle, SubmachineGun), so every primary is in exactly one category; a category entry missing from the registry is skipped;
  an empty category -> any primary. A future primary weapon must be added to one category (pure table in `tf_bot_loadout`; `TestBotLoadout`
  fails when a registry primary is in no category).
- **Preference (Q-B15):** `p` drawn at creation, uniform in [`tf_bot_class_chance_min`, `tf_bot_class_chance_max`] (default 40, 70; clamped
  0..100, min > max swapped). Roll < `p` -> uniform in the category; else uniform in pool minus category (empty -> the category).
- **Assignment (Q-B17, human):** balanced per team over the four classes (fewest first, ties by `tf_bot_class_weights`, then random), or the
  `tf_bot_add` class argument; kept for life.
- **Round-based modes (bomb defuse):** a new mode event `ITfGameMode::OnRoundStart` hook point (after `RespawnSurvivor` / `RespawnDead` and the C4
  give, before `Freeze`) calls `tf_bot_manager::OnRoundStart()`: for each living bot, the current primary (in hand or on the back) is **removed**
  (`RemovePlayerItem` + kill, like `StripC4`; it is not dropped, so no weaponbox appears), then the rolled primary is given with a full magazine and
  the weapon's default reserve (P12c), and selected. The secondary and the C4 are kept. A bot that joins mid-round gets its roll at its spawn.
- **Non-round modes (MP classic):** at every bot spawn, after `TF_GiveDefaultLoadout`, the rolled primary is given and selected.
- **No weapon pickups (Q-B18, human; main session's reading):** "Next round, bot will receive a random weapons, so no". Bots never pick up a
  weapon from the floor or an armoury (primary or secondary): `tf_bot_pickup_weapons` defaults to 0 (setting it to 1 re-enables the phase-B pickup
  for tests, without any class bonus). **Walking over a weapon gives it through the normal player
  touch rule, exactly like a human (DECIDED, human 2026-12-03: "Bot is a fake player, so yes, he will pick up the weapon the same way as human")**;
  bots neither steer toward items nor avoid them. A weapon picked up this way gets unlimited reserve too (6.9.3) and is stripped at the next round
  like any primary. The C4 fetch (R2) is a mission task and stays.
- **Behaviour by class:** the existing rules already follow the weapon (sniper nodes and zoom only with a scoped weapon, 6.6); no extra per-class
  tactics in phase D.
- **Log:** `TFBOT loadout slot= class= p= roll= preferred=0|1 weapon= stripped=<weapon|none> why=round|spawn`.
- Players, the FGD, the back-weapon and ground data files are untouched (no new weapon).

## 7. Hooks into the rules and the round code

| Where | Change |
|---|---|
| `server/gamerules/tf_mode.h` | `ITfGameMode` gains `virtual bool RequestTeam( CBasePlayer *pl, int arg, const char *why ) { return false; }` (arg 0 auto, 1 Rebel, 2 Special Force; the body of `jointeam` moves there, `ClientCommand` calls it: one path for humans and bots) and `virtual void GetMissionFacts( tf_bot::MissionFacts &out ) const` (classic: `hasMission = false`; bomb defuse: phase, round seconds left, `BombPublic` state / elapsed / timer). `namespace tf_mode` gains `ITfGameMode *Active()` (the installed mode, or null). |
| `server/gamerules/tf_mode.cpp` | the two members in `CBombDefuseMode`; `jointeam` calls `RequestTeam`. No round rule changes: bots are players, so `CountRound`, the C4 carrier pick, the late-join rule, `SkipSpawnLoadout`, friendly fire and the mission image already treat them as players. |
| `server/client.cpp` | `StartFrame`: `tf_bot_manager::Frame()` after `g_pGameRules->Think()` (the phase is fresh) and before the radar; `ClientDisconnect`: `tf_bot_manager::OnDisconnect( pEdict )` first; `ServerActivate`: `tf_bot_manager::LevelStart()` after `tf_nav_world::LevelInit()`; `ServerDeactivate`: `tf_bot_manager::LevelEnd()`. |
| `server/game.cpp` | `GameDLLInit`: `tf_bot_manager::RegisterCvars()`. |
| `server/player.cpp` | `CBasePlayer::TakeDamage`: for a fake client, `tf_bot_manager::OnDamaged( this, inflictor, attacker )` (the `Hit` source). Nothing else: freeze, plant step, defuse, weapons and death are unchanged. |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | the new files; `game_shared/bot/*` in both. |

**Single-player refusal (Q-B1, human):** `tf_bot_manager::Add` first checks `g_pGameRules && g_pGameRules->IsMultiplayer()`. False (the
`CHalfLifeRules` class: plain single-player and `coop 1`) -> `TFBOT add refused why=singleplayer` (`at_console`) and the console message
`tf_bot_add: bots are multiplayer only (single-player uses NPCs)`; nothing is created. `Frame()` / `LevelStart()` skip the quota entirely under
`CHalfLifeRules`; when `tf_bot_quota` > 0 at level start they log once `TFBOT quota ignored why=singleplayer quota=<n>`. The cvar keeps its
value (a later multiplayer map uses it). No other code path differs between the rules classes, because no bot exists under `CHalfLifeRules`.

**Creation sequence** (`tf_bot_manager::Add`): refuse under the single-player rules class (above), when `maxplayers` is 1, when `QuotaStep` leaves no slot (keep-slot) or when
`pfnCreateFakeClient( name )` returns null; else `ClientConnect( e, name, "127.0.0.1", reject )` (refused -> `pfnServerCommand( "kick #<id>" )`),
`ClientPutInServer( e )`, set the controller, then `Mode()->RequestTeam( pl, teamArg, "bot" )` (classic: no-op) and let the normal spawn run.
The player model key is forced by the existing `TF_ForcePlayerModelKey` / `PlayerModelKey` (terror / sas). Removal: `kick #<userid>` (the engine
calls `ClientDisconnect`, the controller is freed in `OnDisconnect`).

**Map change:** the engine drops every fake client (finding 2); `LevelStart` clears the controllers and, 2 s after the level started (the host is
in), `QuotaStep` re-adds `tf_bot_quota` bots; bots added by `tf_bot_add` beyond the quota are **not** re-added (CS behaviour: `tf_bot_add` raises
`tf_bot_quota` by one when `tf_bot_quota_mode` is `normal`, so a typical "add 4 bots" survives the map change; Q-B3).

## 8. Settings, commands, data, logs

**Settings (server, both builds).**

| Name | Default | Meaning |
|---|---|---|
| `tf_bot_quota` | 0 | the number of bots kept on the server (Q-B3); clamped to `maxplayers - humans - tf_bot_keep_slot`; ignored under the single-player rules class (Q-B1) |
| `tf_bot_quota_mode` | `normal` | `normal` (bots = quota) or `fill` (humans + bots = quota) |
| `tf_bot_keep_slot` | 1 | slots kept free for humans (0..4) |
| `tf_bot_difficulty` | 1 | difficulty of new bots (0..3) |
| `tf_bot_join_team` | `any` | `any`, `t` / `rebel`, `ct` / `sf`: the team new bots ask for (bomb defuse only) |
| `tf_bot_pickup_weapons` | **0** (was 1; Q-B18) | 1 = bots pick up floor / armoury weapons (phase-B behaviour, kept for tests); the C4 fetch is not affected |
| `tf_bot_fov` | 100 | the bot's horizontal view cone (degrees, 60..140) |
| `tf_bot_trace_budget` | 600 | perception traces per second, all bots |
| `tf_bot_class_chance_min` / `_max` (D) | 40 / 70 | the range each bot's class preference `p` is drawn from (Q-B15) |
| `tf_bot_class_weights` (D) | `"1 1 1 1"` | relative weights Shotgunner, Rifleman, Sniper, Sub-machine gunner: the tie-breaker of the balanced assignment (Q-B17); a 0 weight never assigns that class automatically (an explicit `tf_bot_add` class still works); fewer than 4 numbers or a negative value -> the default |
| `tf_bot_random_primary` (D) | 1 | 0 = bots keep the default loadout (the phase-C behaviour; pickups follow `tf_bot_pickup_weapons`) |
| `tf_bot_unlimited_ammo` (D) | 1 | bots keep at least one full magazine of reserve for every carried weapon (6.9.3, Q-B20); 0 = ammo like players |

**Commands (server console, rcon; both builds).** `tf_bot_add [t|ct|rebel|sf|auto] [easy|normal|hard|expert|0-3] [shotgunner|rifleman|sniper|smg] [name]` (class from phase D; `smg` = Sub-machine gunner, also `submachinegunner`);
`tf_bot_kick <name|#userid|all|t|ct>`; `tf_bot_kill [all|t|ct]` (kills without frag change, as `jointeam` does); `tf_bot_list` (slot, name, team,
difficulty, personality, task, health). Unknown arguments print the usage and change nothing.

**Test build only (`#ifdef TF_DEV_TESTS`).** cvar `tf_bot_debug` (1: task / goal / plan log lines, 2: path and look-target lines drawn, knowledge
entries drawn as coloured boxes by source); commands `tf_dev_bot_pause 0|1` (brains idle, bots stand), `tf_dev_bot_knows <bot>` (dumps the
`WorldView`: every entry with its source), `tf_dev_bot_order <bot> <goto <node>|camp <node>|plant|defuse|hunt|clear>`, `tf_dev_bot_info <bot>`,
`tf_test_bot_vision` (the scripted visibility check of 10.2), client `tf_bot_selftest`.

**Data.** hl `content/tactical-force/data/bots/names.txt` (UTF-8, one name per line, `#` comments, max 31 chars, 32 names). Read through the engine
file system at `LevelStart`. No new JSON schema.

**Logs (both builds; `at_console` unless noted).** `TFBOT add slot= name= team= difficulty= personality=`, `TFBOT add refused why=singleplayer|no-slot|maxplayers-1|engine|connect`, `TFBOT quota ignored why=singleplayer quota=`,
`TFBOT kick slot= name= why=command|quota`, `TFBOT quota want= have= humans= mode=`, `TFBOT nav=none map=`, `TFBOT sites ...` (6.4),
`TFBOT plan team=rebel site=A by=<slot>`, `TFBOT plant start|done|abort slot= site= why=`, `TFBOT defuse start|done|abort slot= why=`,
`TFBOT bombknow slot= kind= source=server` (`at_aiconsole`, once per change of the bomb's kind; the `search` line is removed with S4),
`TFBOT task slot= task= goal=` (`at_aiconsole`, `tf_bot_debug` 1 in the test build).

**Network / save / engine:** no new user message, no `delta.lst` change, no save-format change (the controller is not saved: bots cannot exist in a
saved single-player game, `maxplayers 1`), no engine change.

## 9. Database / API / environment

Database: none (no persistent data; no ER diagram). API: none. Environment variables: none. Secrets: none.

## 10. Tests

### 10.1 Self-tests (`client/tf_bot_selftest.cpp`, test build, `tf_bot_selftest`)

| Test | Branches |
|---|---|
| `TestBotProfile` | the four rows (6.6) exactly; clamps (negative, > 3, NaN -> 1); `ParseDifficulty` ("easy".."expert", "0".."3", junk -> false); `ParseTeamArg` (t, ct, rebel, sf, auto, junk); personality rows. |
| `TestBotNames` | parse (comments, blanks, CRLF, > 31 chars cut, > 32 lines kept to 32); pick skips names in use; all used -> `Name (2)`; empty file -> `Bot 1..`. |
| `TestBotQuota` | `multiplayerRules` false -> nothing added or removed, for every quota / mode / slot combination (Q-B1); `normal` / `fill`; humans join and leave; keep-slot 0 / 1; `maxplayers` 1 -> refuse; quota above the free slots -> clamped; removes from the larger team first (bomb defuse), from the last added (classic); a map start re-adds the quota only. |
| `TestBotKnowledge` | each source stored with its time; `Seen` -> `LastSeen` after `reaction`; forgetting per source; `CanAimAt` false for `Radar` / `Heard` / `Hit` / `LastSeen` / a sighting younger than `reaction`; 16-entry limit drops the oldest; **Q-B12:** `Server` entries replaced each tick, never make `CanAimAt` true, forgotten after 0.5 s; `NoteBomb` always stores the position (the allowed / refused cases are removed). |
| `TestBotTasks` | push by desire, the highest runs, `canContinue` resume, `TaskComplete` pops, `RemoveCertainTask`, reset; desire table values. |
| `TestBotMissionRebel` | R1-R5 rows: carrier walks then plants only in zone; enemy near -> fight then resume; dropped C4 -> nearest fetches; the plan is shared and re-picked; guard below escape time -> escape; `Freeze` / `Ended` / `Idle` rows (Q-B9). |
| `TestBotMissionSf` | S1, S2, S3, S5 rows: role dealing; rotation of half the other site's defenders when the carrier nears a site; hunt the carrier's current position; planted -> the two nearest go (first defuses, second covers and takes over), the others cover; defuse impossible -> escape; never picks up the C4. (S4 search rows removed; `PickSearchSite` keeps its `TestBotGoals` row.) |
| `TestBotGoals` | `PickAttackSite` revised weights (30 % floor, personality x2, recent-site x0.5; over 1 000 seeded rolls both sites are picked); `FindGoal` tactics by personality (seeded rolls); `ChooseBombWaypoint` without position (nearest unvisited); `FindDefendWaypoint` (line, used, distance); team camp flags (a `kNodeCounter` camp node is never a Rebel camp, and the reverse). |
| `TestBotSites` | goal waypoints inside / near a site -> `pwf`; a goal outside every site ignored; no goal -> derived from nodes inside, then nearest within 512 u; no site -> none; A / B naming follows the radar's label rule (the `label` key, else lump order). |
| `TestBotCombat` | target scoring order; friend in line -> no fire (both `mp_friendlyfire` values); tap rule at > 1000 u against the weapon's current accuracy; Semi releases between rounds; zoom above 800 u for scoped weapons only; `RateWeapon` per class and distance; pickup never replaces with a worse class. |
| `TestBotCombat` change (D, Q-B18) | the pickup rows now run with pickups enabled explicitly; new row: pickups disabled (the default) -> `ShouldPickUp` false for every class pair; no class bonus in `RateWeapon`. P15o's own test, changed by the human's decision. |
| `TestBotSteer` | turn rate limit per difficulty; move direction vs view yaw -> forward / side signs (8 directions); style -> buttons (crouch, jump, ladder, swim, drop); msec clamp 1..100. |
| `TestBotAmmo` (D) | `MagazineLow` (20 % rule, the max( 1, ... ) floor, AK-47 / AWP / M3 / FAMAS values); the action table of 6.9.1 (switch, cover, reload, last-stand) incl. secondary empty, enemy far, no enemy. |
| `TestBotLastSeen` (D) | `DecideLastSeenFire`: own sighting required (a `Server`-only enemy never), the window per difficulty (easy never; edges), distance 2000 u, blocked trace -> no fire, breakable-only -> fire, teammate in line, low magazine, phase, the round budget per trigger mode; every give-up reason. |
| `TestBotLoadout` (D) | the four categories exactly; every registry primary in exactly one category (fails on a new primary without a class); pool = primaries in the registry; missing entries skipped; empty category -> pool; `p` clamps and swap; over 10 000 seeded rolls with p = 40 / 55 / 70 the preferred share is within +-2 points; a preferred roll never leaves the category, a non-preferred never enters it; balanced assignment over 4 classes per team (counts, weight ties, a 0 weight skipped, bad weights -> default) and the explicit class; parse of `shotgunner` / `rifleman` / `sniper` / `smg` / `submachinegunner` (case-insensitive, junk -> false). |
| `TestBotReserve` (D) | `ReserveTopUp`: below the floor -> floor = `min( maxClip, maxCarry )`; above -> unchanged; 0 -> floor; disabled -> unchanged; maxCarry smaller than the magazine -> maxCarry; maxClip 0 / negative (no magazine) -> unchanged; a weapon without an ammo type is skipped (caller rule, a table of registry rows: C4 skipped, every primary and pistol covered). |

### 10.2 Logged runs (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat x64 ...`, 1600x900)

Every run below is launched with `TF_NO_MOUSE=1` (human, 2026-12-03, two standing rules: the game window never becomes the active window and
never grabs or hides the mouse). `scripts\run.bat` then starts the game with `+m_ignore 1 -nowriteconfig` through `scripts\start-unfocused.ps1`
(not activated; a watcher hands the foreground back). Runs are driven by console commands and `tf_dev_round_when` steps, so none needs mouse
input or focus.

| Run | Expected evidence |
|---|---|
| **A1 MP classic** — `run.bat x64 +maxplayers 4 +map fy_dust_c11` (MP classic, no `.pwf`) and `+maxplayers 4 +tf_mode classic +map de_dust2_cz` (MP classic with `.pwf`) | `tf_bot_add` x2 in each: `TFBOT add`, scoreboard screenshot with both bots, bots roam (de_dust2_cz) / hold (`TFBOT nav=none`, fy_dust_c11), fight the host and each other (from phase B), die and respawn. Non-trivial case: a bot with a picked-up primary and the USP drops the primary when killed and the other bot picks it up. No single-player-rules run (Q-B1). |
| **A2 Single-player refuses bots** (Q-B1; the parity-rule evidence) | `+maxplayers 1 +map de_dust2_cz` (plain SP) and `+coop 1 +maxplayers 4 +map de_dust2_cz` (`TFGAMERULES rules=singleplay`): `tf_bot_add` -> `TFBOT add refused why=singleplayer` and the console message, no slot taken (`status`); `tf_bot_quota 3` set before the map -> `TFBOT quota ignored why=singleplayer quota=3`, still no bot after 10 s; NPCs still spawn (`tf_dev_npc_spawn 1`). |
| **A3 Refusals and control (MP)** | full server: `why=no-slot`; `tf_bot_kick all`, `tf_bot_kill ct`, `tf_bot_list` output; `tf_bot_quota 3` then `changelevel de_dust2_cz`: 3 bots back after the change (`TFBOT quota want=3 have=3`). |
| **B1 Line-of-sight fire** (relaxed by Q-B12) | `tf_test_bot_vision`: a bot with an enemy behind a wall has a `Server` entry and no `Seen` entry, walks / pre-aims toward him and **does not fire**; the enemy steps out -> `Seen`, the first shot comes no earlier than `reaction` after it. `notarget` host never targeted. Human-client check (unchanged rule): `tf_dev_vis_dump` for the human shows the hidden bot not sent (P13q). The radar-only part is removed. |
| **B2 Combat and accuracy** | bot vs bot on `de_dust2_cz` (`tf_mode classic`): kills logged; `tf_spread_log` lines for a bot's AK-47 show the 2 % drop per shot and recovery only standing still (the P10a rule, same as a player); a bot never fires with a teammate in line: `mp_friendlyfire 1` 3-round bomb-defuse run with 4 bots per team, `TFTEAM` / damage logs show zero bot-on-teammate damage outside the blast. |
| **B3 Death on the floor** (project rule, multiplayer) | bots killed standing and crouched on flat ground, on the stairs, at a ledge edge, mid-jump and falling over a drop (`tf_dev_kill` / `tf_dev_bot_order`); side screenshots show every body resting on the floor, none floating or sunk. |
| **C1 Mission, 9 rounds** — `+maxplayers 10 +map de_dust2_cz`, `tf_bot_quota 8` (4 v 4), host on Special Force with `notarget` watching (or `tf_bot_quota 9` and the host on a team) | **Added after the first C1 run:** plants at both sites over the 9 rounds (no site above 7 of 9 plants), a plant in at least 7 of the rounds the carrier survived the first 40 s, at least 2 bot defuses; `TFBOT plan`, `TFBOT plant start/done`, `TFMODE bomb planted planter=<bot>`, `TFBOT defuse start/done`, `TFMODE bomb defused defuser=<bot>` and at least one explosion over the 9 rounds; rounds ended by every reason except draw are expected; no bot moves or fires during `mp_freezetime 5` (positions logged at the freeze end equal the spawn points); no plant or defuse after `TFROUND end`; screenshots: a bot planting at A, Rebels guarding, a Special Force bot defusing. |
| **C2 Defuse** (replaces "bomb knowledge", Q-B12) | after a plant: `TFBOT bombknow kind=planted source=server` for every SF bot, the two nearest head straight to the bomb, `TFBOT defuse start` within (path time + 3 s), a `TFMODE bomb defused defuser=<bot>` in at least 2 of the 9 C1 rounds that had a plant; no `TFBOT search` line exists. Human client: a human Special Force player who does not see the bomb still gets no radar marker / entity / beep (P15i unchanged, `tf_dev_vis_dump`). |
| **C3 Dropped C4** | the carrier bot is killed before the plant (`tf_dev_kill`): the nearest Rebel bot fetches the C4 and plants; a Special Force bot walking over it does not pick it up (`TFC4 pickup refused` absent: bots never try). |
| **C4 Derived sites** | the `tf_breaktest` map or a `.pwf` copy with the goal flags cleared: `TFBOT sites ... (derived)` and a successful plant. |
| **D1 Classes and round loadout** | `+maxplayers 10 +map de_dust2_cz`, `tf_bot_quota 8`, 9 rounds: one `TFBOT loadout` line per bot per round; after each restart no old primary lies on the ground (no weaponbox at the spawns) and each bot holds the new one, the USP and (one Rebel) the C4; per-bot preferred share over the rounds summarised; screenshots of a Shotgunner, a Rifleman, a Sniper and a Sub-machine gunner with their weapons; with 8 bots each team holds all four classes (`tf_bot_list`); no `TFBOT` pickup of a floor weapon in the 9 rounds (`tf_bot_pickup_weapons 0`), the C4 fetch still happens when a carrier dies. |
| **D2 Classic spawn loadout** | `+maxplayers 4 +tf_mode classic +map de_dust2_cz`, 3 bots: each spawn gives a class primary (`why=spawn`); a bot walking past a dropped weapon does not go for it. |
| **D3 Low magazine** | `tf_dev_bot_order` a bot into a fight with a nearly empty AK-47: `action=switch` and pistol shots; without a secondary magazine: `action=cover`, the reload happens out of the enemy's line (screenshot), then the fight resumes. **Unlimited reserve (Q-B20):** with `tf_bot_unlimited_ammo 1` a bot fires 6 magazines of the AK-47 and 3 of its USP in one fight with no `action=switch` caused by an empty reserve (`tf_dev_bot_info` reserve never below one magazine after each reload; `TFBOT ammo unlimited` lines for both weapons and for a weapon picked up by walking over it); a human in the same run sees his own reserve go down normally; with `tf_bot_unlimited_ammo 0` the bot's reserve runs out and the P15k bot policy switches weapon (log). |
| **D4 Last-seen fire** | an enemy seen, then stepping behind (a) a solid wall: no shot, `TFBOT lastseen stop why=blocked`; (b) a breakable / glass panel: shots through it within the window (`TFBOT lastseen fire`), then `stop why=window|budget`; easy bot: never. |
| **Real-build smoke** (every phase) | `scripts\build-game.bat x64`, listen server `de_dust2_cz` with `tf_bot_quota 4`, two rounds, a second human client joins; no `Host_Error`, no `TFBOT` error lines; the test commands are unknown. |

### 10.3 Existing tests that must change

**None outside P15o** (Q-B12 changes P15o's own `TestBotKnowledge` / `TestBotMissionSf`, see 13.2). `tf_mode_selftest` checks the pure `tf_teams::FromJoinArg`, which `RequestTeam` keeps using; the `jointeam` behaviour is unchanged.
If the developer finds a test that must change, this design becomes BLOCKED until the human confirms.

## 11. Files to create / change

**Fork (`game/primext`).**

| File | Phase | Change |
|---|---|---|
| `game_shared/bot/tf_bot_types.h`, `tf_bot_profile.{h,cpp}`, `tf_bot_names.{h,cpp}`, `tf_bot_quota.{h,cpp}`, `tf_bot_steer.{h,cpp}` | A | new (pure) |
| `game_shared/bot/tf_bot_knowledge.{h,cpp}`, `tf_bot_combat.{h,cpp}`, `tf_bot_tasks.{h,cpp}` | B | new (pure) |
| `game_shared/bot/tf_bot_goals.{h,cpp}`, `tf_bot_mission.{h,cpp}` | C (goals roam part in A) | new (pure) |
| `server/bot/tf_bot_manager.{h,cpp}`, `tf_bot.{h,cpp}`, `tf_bot_actuator.{h,cpp}`, `tf_bot_nav.{h,cpp}` | A | new |
| `server/bot/tf_bot_perception.{h,cpp}`, `tf_bot_brain.{h,cpp}` | B (mission part in C) | new |
| `server/gamerules/tf_mode.{h,cpp}` | A (`RequestTeam`, `Active`), C (`GetMissionFacts`) | 7 |
| `server/client.cpp`, `server/game.cpp` | A | hooks (7) |
| `server/player.cpp` | B | `TakeDamage` hook |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | A-C | the new files |
| `client/tf_bot_selftest.cpp` | A-C | new, grows per phase |
| `server/bot/tf_bot_manager.cpp` | A | includes the single-player refusal (7, Q-B1) |
| `game_shared/nav/tf_nav_pwf.cpp`, `tf_nav_search.cpp`, `tf_nav_follow.cpp`, `tf_nav_graph.cpp` | A | header: the SyPB / YaPB MIT copyright lines (Q-B10); no code change |
| `TACTICAL_FORCE.md` | A-C | new section "Bots (P15o)": commands, settings, the bot knowledge (5, lenient since Q-B12; human clients keep P13q / P15i), the mission table, logs |
| `game_shared/bot/tf_bot_loadout.{h,cpp}` | D | new (pure): the four classes, categories, `p`, roll, balanced assignment |
| `server/bot/tf_bot.{h,cpp}`, `tf_bot_manager.cpp` | D | `CTfBot::TopUpReserve()` after each `pfnRunPlayerMove`; `tf_bot_unlimited_ammo`; the `TFBOT ammo unlimited` log (6.9.3) |
| `server/bot/tf_bot_manager.cpp` (B code) | D | `tf_bot_pickup_weapons` default 0 (Q-B18) |
| `game_shared/bot/tf_bot_combat.{h,cpp}`, `tf_bot_types.h`, `tf_bot_profile.{h,cpp}` | D | `MagazineLow`, ammo action, `DecideLastSeenFire`, `ShouldPickUp` gated by the setting (no class bonus); `BotClass` enum (4 classes); `lastSeenWindow` column |
| `server/bot/tf_bot_brain.cpp`, `tf_bot_perception.cpp`, `tf_bot_manager.cpp`, `tf_bot.{h,cpp}` | D | 6.9 execution, the breakable-only trace, `OnRoundStart`, spawn loadout, class / `p` on the controller, new cvars and `tf_bot_add` argument |
| `server/gamerules/tf_mode.{h,cpp}`, `multiplay_gamerules.cpp` | D | the round-start call to `tf_bot_manager::OnRoundStart()` (after respawns and the C4 give); the spawn hook for classic |

**hl.** `content/tactical-force/data/bots/names.txt` (new, A); `content/tactical-force/licenses/NOTICE.txt` (SyPB paragraph + MIT text, A);
`game/primext` gitlink bump per phase; `plans/.../architecture.md` P15o summary row (after approval). No FGD change (no weapon, no map entity).

## 12. Contract (signatures only)

```cpp
// game_shared/bot/tf_bot_types.h
namespace tf_bot
{
enum class Difficulty : unsigned char { Easy = 0, Normal, Hard, Expert };
enum class Personality : unsigned char { Normal = 0, Rusher, Careful };
enum class TaskId : unsigned char { Normal = 0, Pause, MoveToPosition, PickupItem, Camp, PlantBomb, DefuseBomb, FightEnemy, HuntEnemy, SeekCover, EscapeFromBomb, DestroyBreakable, Count };
enum class KnowSource : unsigned char { Seen = 0, LastSeen, Radar, Heard, Hit, Bomb, Team, Server };	// Radar unused since Q-B12; Server appended (no renumbering)
enum class Phase : unsigned char { NoMission = 0, Idle, Freeze, Live, Ended };	// mirrors tf_round_rules::Phase plus "classic"
enum class BombKind : unsigned char { None = 0, Carried, Dropped, Planted };
struct Vec3 { float x, y, z; };	// = tf_nav::Vec3
struct MissionFacts { bool hasMission; Phase phase; float roundLeft; int bombState; float bombElapsed, bombTimer; };	// public facts only, no position
}

// game_shared/bot/tf_bot_profile.h
namespace tf_bot
{
struct DifficultyRow { float reaction, turnRate, aimMin, aimMax, aimIn, headshot, tapAccuracy, hearing; };
struct PersonalityRow { float aggression, fear; };
const DifficultyRow &RowFor( Difficulty d );
const PersonalityRow &RowFor( Personality p );
Difficulty ClampDifficulty( float v );				// NaN / out of range -> Normal
bool ParseDifficulty( const char *s, Difficulty &out );
enum class TeamArg : unsigned char { Auto = 0, Rebel, SpecialForce };
bool ParseTeamArg( const char *s, TeamArg &out );		// t ct rebel sf auto any (case-insensitive)
}

// game_shared/bot/tf_bot_quota.h
namespace tf_bot
{
enum class QuotaMode : unsigned char { Normal = 0, Fill };
struct QuotaInput { int quota; QuotaMode mode; int humans, bots, maxPlayers, keepSlot, botsRebel, botsSf; bool teams; bool multiplayerRules; };	// multiplayerRules = g_pGameRules->IsMultiplayer()
struct QuotaStep { int add; int remove; int removeTeam; };	// removeTeam: 0 any / last added, 1 Rebel, 2 Special Force
QuotaStep Decide( const QuotaInput &in );			// !multiplayerRules or maxPlayers <= 1 -> nothing (Q-B1)
int FreeSlots( const QuotaInput &in );
}

// game_shared/bot/tf_bot_knowledge.h
namespace tf_bot
{
struct Entry { int ent; KnowSource src; Vec3 pos; float time, firstSeen; bool carriesC4; };
class Memory
{
public:
	void Reset();
	void Note( int ent, KnowSource src, const Vec3 &pos, float now, bool carriesC4 = false );
	void Age( float now, float reaction );				// Seen -> LastSeen, forget per source
	bool CanAimAt( int ent, float now, float reaction ) const;	// a Seen entry of this tick, first seen >= reaction ago
	const Entry *LastKnown( int ent ) const;
	const Entry *Best( float now ) const;				// newest Seen, else newest other
	void NoteBomb( BombKind k, const Vec3 *pos, bool allowed, float now );	// Q-B12: bots always pass allowed = true (the parameter stays for a later strict mode)
	bool BombPos( Vec3 &out ) const;
	int Count() const;
	static constexpr int kMax = 16;
};
}

// game_shared/bot/tf_bot_tasks.h
namespace tf_bot
{
struct Task { TaskId id; float desire; int data; float until; bool canContinue; };
class TaskStack
{
public:
	void Reset();
	void Push( const Task &t );				// replaces the same id
	void Complete();					// pops the current one
	void Remove( TaskId id );
	const Task &Current() const;				// Normal when empty
	static float DefaultDesire( TaskId id );		// 6.2
};
}

// game_shared/bot/tf_bot_mission.h
namespace tf_bot
{
enum class Team : unsigned char { None = 0, Rebel, SpecialForce };	// = tf_teams::Team values
enum class Role : unsigned char { None = 0, Carry, Fetch, Escort, Guard, Escape, Defend, Hunt, Defuse, Search, Roam };
struct SelfState { Team team; bool alive, carriesC4, inZone, enemySeen; float enemyDist; Personality pers; int defendSite; };
struct TeamState { int planSite; unsigned searchedMask; bool iAmNearestToC4, iAmDefuser; };
struct Order { Role role; TaskId task; int site; bool pressAttack, pressUse, wantC4; };
// pure: the R / S tables of 6.3 and the classic row of 6.5
Order Decide( const MissionFacts &f, const SelfState &s, const TeamState &t, BombKind knownBomb, bool bombPosKnown, float bombLeft, float escapeTime );
}

// game_shared/bot/tf_bot_goals.h
namespace tf_bot
{
struct Candidate { int node; float pathDist; bool campFlag, sniperFlag, teamT, teamCt, used, lineToTarget; };
int PickAttackSite( const float *pathDistToSite, int sites, Personality p, float roll );	// FindGoal DE branch
int PickDefendNode( const Candidate *c, int n, Team team, bool scoped, float roll );		// FindDefendWaypoint
int PickCampNode( const Candidate *c, int n, Team team, bool scoped, float roll );
int PickSearchSite( const float *pathDistToSite, int sites, unsigned searchedMask );		// ChooseBombWaypoint without a position
int PickRoamTactic( Personality p, float r0, float r1, float r2, float r3 );			// 0 back-off 1 camp 2 forward 3 goal
}

// game_shared/bot/tf_bot_combat.h
namespace tf_bot
{
struct TargetInfo { int ent; float dist; bool facingMe, shooting, carriesC4, defusing; };
int PickTarget( const TargetInfo *t, int n );
struct FireInput { bool canAim, inCone, friendInLine, frozen, semi, burst, scoped, zoomed; float dist, weaponAccuracy, tapAccuracy; bool triggerWasDown; };
struct FireOutput { bool attack, attack2; };
FireOutput DecideFire( const FireInput &in );
float RateWeapon( int weaponClass, float dist, Difficulty d, Personality p );			// tf_weapon_registry WeaponClass values
bool ShouldPickUp( bool pickupsEnabled, int carriedClass, int groundClass, Difficulty d, Personality p, bool enemyKnown );	// Q-B18: pickupsEnabled false -> false
}

// game_shared/bot/tf_bot_steer.h
namespace tf_bot
{
float TurnToward( float current, float wanted, float rate, float dt );	// degrees, shortest way, never overshoots
void MoveFromDirection( float viewYaw, float moveYaw, float speed, float &forward, float &side );
unsigned short ButtonsFor( int navStyle, bool attack, bool attack2, bool use, bool duck );	// tf_nav::MoveStyle values
unsigned char Msec( float frametime );				// 1..100
}

// game_shared/bot/tf_bot_loadout.h (phase D)
namespace tf_bot
{
enum class BotClass : unsigned char { Shotgunner = 0, Rifleman, Sniper, SubMachineGunner, Count };	// Q-B16 (human): 4 classes
struct PrimaryPool { int ids[16]; int count; };			// registry weapon ids of HUD slot 1 that are installed
void CategoryOf( BotClass c, const PrimaryPool &pool, PrimaryPool &out );	// the class's preferred ids present in the pool
float DrawPreference( float minPct, float maxPct, float roll );	// clamps 0..100, swaps min > max; returns p in [min, max]
int RollPrimary( BotClass c, float p, const PrimaryPool &pool, float rollPref, float rollPick, bool &preferred );	// -1 when the pool is empty
BotClass AssignBalanced( const int countsByClass[4], const float weights[4], float roll );	// fewest first, ties by weight, then roll; weight 0 skipped
bool ParseClassWeights( const char *s, float out[4] );		// "1 1 1 1"; false (out = default) on < 4 numbers or a negative one
BotClass ClassForPrimary( int weaponId, bool &found );	// every installed primary maps to one class
bool ParseBotClass( const char *s, BotClass &out );
int ReserveTopUp( int reserve, int maxClip, int maxCarry, bool enabled );	// Q-B20: max( reserve, min( maxClip, maxCarry )) when enabled and maxClip > 0, else reserve
bool MagazineLow( int clip, int maxClip );
enum class AmmoAction : unsigned char { None = 0, Switch, Cover, Reload, LastStand };
AmmoAction DecideAmmo( bool low, bool enemySeenRecently, bool enemyKnownNear, float enemyDist, bool secondaryLoaded, bool secondaryLow );
struct LastSeenInput { bool ownSighting; float sinceLost, window, dist; bool tracePasses, friendInLine, magazineLow, phaseAllowsFire; int roundsFired, roundBudget; };
enum class LastSeenStop : unsigned char { None = 0, Window, Budget, Seen, Blocked, Ammo };
bool DecideLastSeenFire( const LastSeenInput &in, LastSeenStop &why );
}

// server/bot/tf_bot_manager.h (phase D additions: void OnRoundStart( void ); void OnBotSpawn( CBasePlayer *bot );)
// server/bot/tf_bot_manager.h
namespace tf_bot_manager
{
void RegisterCvars( void );
void LevelStart( void );			// ServerActivate, after tf_nav_world::LevelInit
void LevelEnd( void );				// ServerDeactivate
void Frame( void );				// StartFrame
void OnDisconnect( edict_t *e );
void OnDamaged( CBasePlayer *victim, entvars_t *inflictor, entvars_t *attacker );
bool Add( tf_bot::TeamArg team, tf_bot::Difficulty d, const char *name, const char *why );	// false + TFBOT add refused (why=singleplayer under CHalfLifeRules)
int  Kick( const char *selector, const char *why );	// how many
bool IsBot( const CBasePlayer *pl );
}

// server/bot/tf_bot_perception.h
namespace tf_bot_perception
{
struct WorldView;	// the knowledge entries of this tick, the items, the bomb (only what 5.1 allows)
void Update( CTfBot &bot, float now );		// the only function that reads other entities
bool Sees( CBasePlayer *viewer, CBaseEntity *target );	// cone tf_bot_fov + head / chest / origin traces
}

// server/gamerules/tf_mode.h (additions)
class ITfGameMode { public:
	virtual bool RequestTeam( CBasePlayer *pl, int arg, const char *why ) { return false; }	// 0 auto, 1 Rebel, 2 Special Force
	virtual void GetMissionFacts( tf_bot::MissionFacts &out ) const;			// default: hasMission = false
};
namespace tf_mode { ITfGameMode *Active( void ); }
```

## 13. Proposed split (Q-B11)

| Phase | Fork branch / tag | Scope | Evidence | Depends on |
|---|---|---|---|---|
| **A — bot players** | `tf/p15o-a-bot-players` from `tf-base-126` -> `tf-base-127` | manager (add / kick / kill / list / quota / map change / names / difficulty / keep-slot, the single-player refusal of Q-B1), actuator (`RunPlayerMove`), `RequestTeam`, respawn press, navigation roam (6.5 roaming, 6.7, 6.8 hold), licence headers and NOTICE, `TestBotProfile` / `Names` / `Quota` / `Steer`; bots do **not** shoot yet | A1 (without fights), A2 (single-player refuses bots), A3, real-build smoke | — |
| **B — perception and combat** | `tf/p15o-b-bot-combat` -> `tf-base-128` | knowledge contract (5), perception, task stack, target / aim / trigger / friendly-fire / tap / zoom, weapon choice and pickup, `TakeDamage` hook, classic fighting (MP), `TestBotKnowledge` / `Tasks` / `Combat` | A1 (with fights), B1, B2, B3, real-build smoke | A |
| **C — the mission** | `tf/p15o-c-bot-mission` -> `tf-base-129` | site table (6.4), `GetMissionFacts`, the Rebel and Special Force tables (6.3), search / defuse / guard / escape / fetch, `DestroyBreakable` via P14g, `TestBotMissionRebel` / `Sf` / `Goals` / `Sites` | C1, C2, C3, C4, B3 repeated in bomb defuse, real-build smoke | B |
| **D — bot weapons** | `tf/p15o-d-bot-weapons` from C's tag -> `tf-base-131` (C took `tf-base-130`, D-C1) | the four classes and the random primary every round (6.10), `tf_bot_pickup_weapons` default 0 with walk-over pickup kept (Q-B18), unlimited reserve (6.9.3, Q-B20), low-magazine rule and last-seen fire (6.9), cvars, `tf_bot_add` class argument, `TestBotAmmo` / `LastSeen` / `Loadout` | D1, D2, D3, D4, real-build smoke | C |

### 13.1 Phase-A items that change with Q-B1 (the developer is implementing `implementation-plan-a.md`)

| Plan-A item | Change |
|---|---|
| Logs (the `TFBOT add refused why=...` line) | add `why=singleplayer` and the new line `TFBOT quota ignored why=singleplayer quota=<n>` |
| `Add` ("refuse for `maxplayers 1`, no free slot ...") | first check `g_pGameRules->IsMultiplayer()`; false -> refuse with the log line and the console message `tf_bot_add: bots are multiplayer only (single-player uses NPCs)` (design 7) |
| Quota in `LevelStart` / `Frame` (same paragraph) | skipped under `CHalfLifeRules`; `TFBOT quota ignored` once per map when the quota is above 0; the cvar keeps its value |
| `tf_bot_quota.{h,cpp}` (`QuotaInput`, `Decide`) | new field `bool multiplayerRules`; false -> add 0, remove 0 |
| `TestBotQuota` | add the `multiplayerRules == false` branch (nothing added or removed, every quota / mode / slot combination) |
| Run **A1 parity** | drop the `+coop 1 +maxplayers 4 +map de_dust2_cz` SP-rules run, the side-by-side SP-rules / MP log excerpt and "in both rule classes" from the non-trivial drop case; keep the two MP classic runs (`fy_dust_c11`, `tf_mode classic de_dust2_cz`); rename it "A1 MP classic" |
| Run **A2 refusals and control** | split: new **A2** = single-player refuses bots (plain `maxplayers 1` and `coop 1 +maxplayers 4`: `why=singleplayer`, console message, quota ignored, no slot taken, NPCs still spawn); the MP refusals and controls (full server `why=no-slot`, kick / kill / list, quota across `changelevel`, keep-slot) become **A3** |
| `TACTICAL_FORCE.md` ("SP-rules limits") | write: bots are multiplayer only (human, 2026-12-03); single-player, `coop 1` included, refuses them and ignores `tf_bot_quota`; single-player uses NPCs |
| Unchanged | the `maxplayers-1` reason (kept as a safety check), `RequestTeam`, actuator, navigation, names, licence headers, real-build smoke |

### 13.2 Items that change with Q-B12 (bot knowledge relaxed; phase C is in progress, A and B are merged)

**Phase C (developer's worktree, `implementation-plan-c.md`):**

| Plan-C item | Change |
|---|---|
| "Rules held" bullet | replace "the anti-wallhack contract (no bomb position unless ... no shooting through walls)" with "bots know enemy and bomb positions (Q-B12); they fire only on their own sight (Q-B13); human clients keep P13q / P15i" |
| **D-C7** (search by the radar rule) | **withdrawn.** A Special Force bot knows the planted bomb's position at once (`tf_bomb_vis::Current`, no `AllowsClient`) |
| `tf_bot_perception.cpp` `Bomb` source | read `tf_bomb_vis::Current` for every bot; `NoteBomb( kind, &pos, true, now )` always; remove the refused branch; add the `Server` source (5.1) for enemies |
| `tf_bot_types.h` | `KnowSource::Server` appended; `Role::Search` kept but unused |
| `tf_bot_team.{h,cpp}` | drop the searched-sites mask and the `TFBOT search` log; add the attack-site history (last two planted sites) for the revised `PickAttackSite`; the defuser slots become "first defuses, second covers / takes over" |
| `tf_bot_goals.{h,cpp}` | `PickAttackSite` revised weights (6.3); `PickSearchSite` kept (fallback) |
| `tf_bot_mission.{h,cpp}` | S2 hunts the carrier's current position; S3 whenever planted; S4 removed; S1 rotation; R1 commit / rush / re-pick rules (6.3; covers D-C3) |
| `tf_bot_brain.cpp` | pre-aim (6.6); `HuntEnemy` targets `Server` positions; fire still only on `CanAimAt` |
| `TestBotMissionSf` | as revised in 10.1 (S4 rows out, rotation and cover/take-over in) |
| `TestBotMissionRebel` | add: commit inside the zone, rush under 40 s, re-pick on 2+ more defenders, 3 aborts -> another node |
| `TestBotGoals` | add the revised `PickAttackSite` rows |
| Run **C2** | replaced by "C2 Defuse" (10.2); the wall test (SF bot beside the bomb behind a wall keeps `none`) is removed |
| Run **C1** | the added pass criteria of 10.2 (both sites, plant rate, 2+ defuses); re-run after the change |
| `tf_dev_bot_view` | still useful for screenshots; no longer needed as proof of knowledge |

**Phases A / B (merged; changes go into the phase-C PR, no separate PR):**

| Test / run | Change |
|---|---|
| `TestBotKnowledge` | relax: remove "`NoteBomb` refused -> no position stored"; add the `Server` rows (replaced each tick, never `CanAimAt`, 0.5 s forget). Keep every `CanAimAt` row: firing on sight only (Q-B13) |
| **B1** "Vision (anti-wallhack)" run | relax to "B1 Line-of-sight fire" (10.2): keep "no fire before own sighting + reaction"; remove the radar-only and "does not walk toward a hidden enemy" expectations; add the human-client culling check |
| `tf_test_bot_vision` command | keep; its expectation changes from "no knowledge" to "known (`Server`) but no fire" |
| `tf_dev_bot_knows` | keep; dumps now show `Server` entries |
| `TestBotCombat`, B2 friendly fire / accuracy, B3 corpses, A1-A3 | unchanged |

**Existing tests that must change (10.3 rule):** `TestBotKnowledge` and `TestBotMissionSf` are P15o's own tests, changed by this human decision
(Q-B12), so the human's message is the confirmation; no test outside P15o changes (`tf_occlusion_selftest`, `tf_bomb_selftest`, the P15i radar tests
stay as they are, because the human-client rules are untouched).

### 13.3 Why a phase D (not inside C)

Phase C is in the developer's worktree and is fixing the mission failures of C1 (site choice, defuse, missing plants); its runs judge the
mission. The new requests change what the bots carry and how they shoot, which would change C1's conditions half-way and mix two kinds of
failures in one evidence set. D builds on the finished C (its round start hook is the same restart path) and gets its own runs (D1-D4). If the
human wants one PR, D can be appended to C's branch after C1 passes; nothing in D changes a C contract.

Each phase: fork PR into `master`, tag, then an hl PR `features/p15o-<a|b|c|d>-...` bumping the gitlink (A also adds `names.txt` and NOTICE).
The tag numbers shift if another fork task lands first.

## 14. Done when

Per phase: x64 real and test builds are clean; `tf_bot_selftest` passes (and every existing self-test still passes); the phase's logged runs and
screenshots (section 10.2) are approved by the human, including the death-on-the-floor side screenshots and the single-player refusal check (A2; bots are multiplayer only, human decision Q-B1);
the real-build smoke passes with no `Host_Error`; `TACTICAL_FORCE.md`, `NOTICE.txt` and the sprint `architecture.md` are updated; the engine
submodule is untouched; PRs merged, tag pushed, gitlink bumped.
