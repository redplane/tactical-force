# P15cq: hostage rescue, second pass (the human's feedback of 2026-12-28)

**Status: APPROVED by the human 2026-12-28, with changes.** Section 8 turns his answers into decisions H54-H80; where section 8 and sections
3 to 7 differ, **section 8 wins** (sections 3, 5 and 7 are already updated to it; section 6 is kept as the record of what was asked).
**Nothing is pending:** the human resolved the Q7 / Q9 point (H63 and H78 rewritten: Rebel bots may shoot a hostage that Special Force
leads, never one under Rebel control or Lost) and approved the Q23 default (H79), 2026-12-28. Written by the architect in place of the
product owner (the requirement came straight from the human). The per-task `architecture-design.md` files are written (tasks 15 to 25).

Code read at fork `tf-base-416` (P15cm.9). Earlier decisions: `plans/2026-12-21_2026-12-25/hostage-rescue/proposal.md` section 8 (H1-H53).

## 1. The request (human, 2026-12-28, in intent)

Observation: the Rebel bots go out and attack the Special Force, which is bad because the Rebels are weapon-limited.

1. Rebels may carry explosive grenades again (H48's grenade limit removed).
2. Rebels **defend** the place where the hostages are held instead of going out to attack.
3. Punishments for the next round: a Rebel who kills a hostage that is **not** being rescued spawns with his secondary and melee only, no
   grenades; a Rebel may kill a hostage that a Special Force member is rescuing freely; the Special Force member who was leading a hostage
   that gets killed spawns with his secondary and melee only, no grenades.
4. Special Force bots split up and attack by different routes (today they all take the same way). Overrides H52 for this aspect only.
5. Hostages appear in the kill cam (today they do not).
6. New hostage models replace the Condition Zero `hostage.mdl`: cowards use the EP1 pack (`hostages_ep1_ca\hostages`), brave and neutral
   hostages the CSO pack (`cso_hostages_cz\models` hostageA and hostageB); their crouch animations are used.
7. Rescue-zone seeking: a brave or neutral hostage that sees a rescue zone within 20 m runs to it, a coward within 10 m. In a gunfight near
   the zone brave / neutral hostages flee to cover; a coward runs at random and may run toward the attacker.
8. Leader killed: a coward runs to a random place, and back to the Rebel spawn when it is near a Rebel; a brave one takes cover near where its
   leader died and goes back to the Rebel spawn only when a Rebel points a gun at it. (Neutral: not said, Q15.)
9. **(added 2026-12-28)** Hostages on the minimap by who controls them: a held hostage on the Rebels' minimap only; led by a Special Force
   member, on the Special Force minimap only; its Special Force leader killed, off the Special Force minimap until it is made to go back. New
   Rebel action: a Rebel walks up to a hostage and presses Use, and it follows him back. Whoever last used the hostage and leads it, his team
   sees it.

## 2. Findings (verified in the code)

- **H48 ban** is one allow-list, `tf_hostage_ban::RebelMayCarry` (`game_shared/tf_hostage_ban.h`), applied by `CHostageMode::WeaponBanned`
  (`server/gamerules/tf_hostage_mode.cpp`) to the spawn loadout, the pick-up and the bots' pools. Frag and flashbang are one registry class,
  `WeaponClass::Grenade`, so both are banned today. Adding `WC::Grenade` to the allow-list restores both; the primary limit (no rifle,
  marksman, sniper, machine gun) stays. `TestHostageBan` pins the grenade ban (must change).
- **Rebel bots go out** because only `kHostageGuardShare` = 70 % of the Rebel bots guard (`tf_bot_team::HostageUpdate`,
  `tf_bot::HostageGuardCount`); the other 30 % hunt, and a guard's `Camp` task is under `FightEnemy` (85), which chases a seen enemy with no
  leash. A guard holds within `kGuardRadius` 10 m of its group.
- **Punishment today:** `tf_hostage_memory::MapMemory` keeps the Special Force hostage killers (H32 refusal), the following-death count (H33
  obey drop) and **one** pending penalised player (H34: the last-hostage killer, 80 %, `PenaltyLoadout`: secondary or HK USP + melee). The new
  rule needs a **list** of penalised players and a "being rescued" fact at the moment of the killing damage.
- **Same route for every Special Force bot:** the P15cm.7 planner (`tf_bot_flank`) knows one main and at most **one** second route, and calls
  it a flank only when the last 15 m of the two share no link and it is at most 2.5 x longer; otherwise "waves" on the **one main route**. Every
  bot that is not a flanker walks the same shortest path. The H52 evidence logs show mostly `waves` plans on the cs_ maps.
- **Kill cam:** the replay records player slots, map brush entities and grenades only (`server/tf_killcam_server.cpp`). During a replay
  `tf_killcam::LiveEntityReachesWatcher` holds every live player **and NPC** back from the watcher, so hostages are neither replayed nor live:
  they vanish. A new NPC track (like the grenade track: model index, origin, angles, sequence, frame, alive) fixes it.
- **Models (inspected read-only from the downloads, header and sequence tables only; nothing executed):**
  - EP1 `hostageA.mdl` (texture `hostage-worker01`) and `hostageC.mdl` (`hostage-worker03`): 34 bones, 67 sequences, all in sequence group 0.
    `hostageA01.mdl` / `hostageC01.mdl` are **76-byte IDSQ stubs** (a header only, no animation): no sequence uses group 1, so they are not
    needed (the "2 models" are hostageA and hostageC).
  - CSO `hostageA.mdl` (texture `CSO_Hostage_Mechanic`) and `hostageB.mdl` (`CSO_Hostage_Salesman`): 35 bones, the same 67 sequences, one
    sequence group. **`hostageC.mdl` is byte-identical to `hostageA.mdl` and `hostageD.mdl` to `hostageB.mdl`** (same SHA-256): nothing is lost
    by importing only A and B.
  - Every model: one skin, body parts `studio` (1) and `eyelids` (2). The idles, cower and crouch idles are not flagged looping (the code
    re-picks them when they end).
  - The 67 sequences: `idle_1..8`, `idle_following_1..5`, `walk`, `walk_back`, `run`, `jump`, `fall`, `crouch_idle_1`, `crouch_walk`,
    `crouch_die_1..2`, `afraid_idle_scared_1..3`, `afraid_idle_following_1..3`, `afraid_walk`, `afraid_run_1..4`, `afraid_crouch_idle_1..2`,
    `afraid_crouch_walk`, `cower_into_1..3`, `cower_loop_1..3`, `cower_exit_1..3`, `sneak_idle_1..3`, `sneak_walk`, `die_1_head`,
    `die_2_head`, `die_1_gut`, `die_2_gut`, `die_1_chest`, `die_1..3`, `flinch_1..3`, `flinch_left_arm`, `flinch_right_arm`,
    `flinch_left_leg`, `flinch_right_leg`, `wave`, `yes`, `no`.
  - None of today's `tf_hostage_rules::SeqName` first names (`idle1`, `fear1`, `eye_wipe`, `cowering_in_corner`, `run1` ...) exist in them:
    the name table is rewritten (section 4).
- **Characteristic and model:** `tf_hostage_rules::ModelFor( Trait )` is the single mapping H14 prepared for per-trait models; the trait is drawn
  at every round start, so the model is set at every round start too. The mapper's `model` key wins today when the file is installed (Q12).
- **Rebel Use** today: `DecideCall` returns `ScaredOnly` for a non-Special Force caller (H19). **Leader death** today: the hostage stops and
  stays (H23).
- **Minimap:** `tf_radar` sends each client its own entry list (`CTFRadar::SendTo`: entity index, flags, position); the bomb already has a
  per-team rule (`tf_bomb_rules::RadarBombFlags`). Flag bits 4, 5 and 7 are free. No hostage entry exists (P15cm.5 "no hostage on the minimap").

- **(added with the answers) One ban for loadout and pick-up:** `ITfGameMode::WeaponBanned( pl, weaponId )` serves the spawn loadout
  (`tf_vip_server::ApplyBan`), the pick-up (`tf_vip_server::RefusesBanned` from `CGameRules::CanHavePlayerItem`), the bots' kit
  (`tf_bot_loadout_run`, `tf_bot_grenade_run`) and the bots' pick-up targets (`tf_bot_perception`). H54-H56 need the loadout and the pick-up
  verdicts apart: a second virtual, `PickupBanned`, defaulting to `WeaponBanned` (every other mode unchanged).
- **Bot pick-up today:** off by default (`tf_bot_pickup_weapons` 0), only for a bot with no mission role (`Role::None`), and perception offers
  the **nearest** visible weapon within 600 u, not the strongest; the brain then asks `ShouldPickUp( current primary class, item class )`.
- **Round result:** `tf_round_rules::DecideHostage` row (a) reads only the last killer's team (`HostageCounts::lastKiller`); H60 needs one more
  latched fact, whether a Special Force member led that hostage when it died. The penalty today is applied in
  `tf_hostage_server::ApplyPenalty` (from `OnRoundBegun`, after the respawns and the bots' kit): the new list of punished players uses the
  same place.
- **Rescue check:** `CNpcHostage::MonsterThink` checks the zone only while it follows a leader, for any leader; a Rebel-led hostage must never
  be rescued and an Escaping-alone one must be (H73).

## 3. What is replaced and what is kept

| Earlier decision | P15cq |
|---|---|
| H5, H6 (CZ `hostage.mdl` + groups, mapper `skin` / `model`) | **Replaced**: per-trait models (P15cq.2, H66); mapper `model` / `skin` / `body` ignored for hostages (H67) |
| H4 (`monster_scientist` shows the scientist model) | **Replaced** (H67): it becomes a hostage with its trait's model |
| H14 (trait hidden; one mapping function) | **Kept, as planned by H14**: the mapping now returns different models, so a coward can be recognised by its look (H66) |
| H19 (a Rebel's Use only scares) | **Replaced** (H76): a Rebel's Use within 2 m makes it follow him home |
| H21, H22 (gunfight: coward flees, neutral pauses, brave ignores) | **Kept**, plus the zone rule (H74): near a rescue zone brave / neutral take cover too |
| H23 (crouch with the leader: no; leader dies: it stays) | **Replaced**: crouches with its leader (H69); leader-killed behaviour per trait (P15cq.5, H70-H72) |
| H25(a), H26, H27 (every hostage dead: the last killer's team loses) | **Changed** (H60): a Rebel who kills the last hostage **while a Special Force member leads it** wins the round for the Rebels; every other row kept |
| H25(b)-(e) | **Kept** (H61): Special Force lose unless every living hostage is rescued (the clock-out rule) |
| H32 (a hostage refuses a Special Force killer at 50 %) | **Kept** |
| H33 (obey chance drops 10 points per following death) | **Kept** |
| H34 (last-hostage killer: 80 %, secondary + melee next round) | **Removed**, replaced by the P15cq.4 punishments (H57-H59, H62) |
| H37 (Rebel bots split over the groups, 70 % guard, never aim at a hostage on purpose, keep firing through) | **Changed** (H64, H65): every Rebel bot guards from within 15 m; hunters split off when a hostage is being rescued; Rebel bots protect every hostage not led by Special Force (hold fire, frag care) and may shoot a Special Force-led one; hunters target the leader or his hostage (H63, H78) |
| H48 (Rebel: secondaries, shotguns, SMGs, knife, shield; no grenade; pick-up refused) | **Changed** (H54-H56): the Rebel loadout adds the frag grenade (the flashbang stays banned); the Rebel pick-up ban is lifted; the Special Force loadout and pick-up lose the frag |
| H52 (no more bot-rescue tuning) | **Overridden for the route split only** (P15cq.10, H68); the rescue escort itself is not retuned |
| P15cm.5 (no hostage on the minimap) | **Replaced** (P15cq.7, H75) |

## 4. Proposed animation mapping (task P15cq.2)

Found by name, the first name present wins, a random pick among the numbered variants (as the knife or idles today).

| Hostage state | Sequences |
|---|---|
| Held, calm | `idle_1` .. `idle_8` |
| Following, standing | `idle_following_1` .. `_5` |
| Scared (a Rebel seen, a gun aimed, H10 / H11), standing | `afraid_idle_scared_1` .. `_3` |
| Following during a gunfight / after leader-lost | `afraid_idle_following_1` .. `_3` |
| Walk / run | `walk` / `run` |
| Scared walk / run (flee, coward random run, going home under a Rebel's gun) | `afraid_walk` / `afraid_run_1` .. `_4` |
| Backing away (H32 refusal) | `walk_back` |
| Crouched idle / walk (crouch link, leader crouched) | `crouch_idle_1` / `crouch_walk` |
| Neutral gunfight pause, waiting in cover | `afraid_crouch_idle_1` .. `_2`, moving to it `afraid_crouch_walk` |
| Coward cowering (H22) | `cower_into_N` -> `cower_loop_N` (repeated) -> `cower_exit_N` when it gets up |
| Brave / neutral moving to cover and waiting there | `sneak_walk` / `sneak_idle_1` .. `_3` |
| Yield (sees Special Force, H8) | `wave` |
| Call obeyed / refused (H16, H32, gunfight refusal) | `yes` / `no` |
| Flashbang (H12) | `afraid_idle_scared_2` (no eye-wipe sequence exists) |
| Pain | by hit group: `flinch_left_arm`, `flinch_right_arm`, `flinch_left_leg`, `flinch_right_leg`, else `flinch_1` .. `_3` |
| Death | crouched: `crouch_die_1` .. `_2`; head: `die_1_head` / `die_2_head`; stomach: `die_1_gut` / `die_2_gut`; chest: `die_1_chest`; else `die_1` .. `_3` (the NPC base's lie-on-the-floor rule applies to every one) |
| Jump / fall | `jump` / `fall` |

## 5. Hostage control (tasks P15cq.3, P15cq.4, P15cq.7)

One pure state per hostage, `tf_hostage_control::Control`, decides who sees it on the minimap, whether its death punishes and how the last
hostage's death decides the round. **"Being rescued" is exactly "Led by Special Force"** (H57).

| State | Comes from | Minimap | A Rebel who kills it | The Special Force leader |
|---|---|---|---|---|
| **Held** | round start; back within 3 m of its hold spot | Rebels | punished | - |
| **Going home** | made to go back by a Rebel (his Use, his gun aimed at a brave one, a coward or neutral near a Rebel) | Rebels | punished | - |
| **Led by a Rebel** | a Rebel's Use within 2 m | Rebels | punished | - |
| **Led by Special Force** | a successful Special Force call (from that moment, H59); it stays so while that leader lives: paused (neutral), stopped by his second Use, cowering after fleeing from him | Special Force | free (not punished); the last hostage: the Rebels win (H60) | punished when it dies, whoever killed it (H59) |
| **Lost** | its Special Force leader died | nobody | punished | - |
| **Escaping alone** | it runs to a rescue zone it saw (item 7) | nobody | punished (H57) | - |
| Rescued / dead | - | nobody | - | - |

A Special Force player who kills a hostage in **any** state is punished (H58). The hold spot is the hostage's own spot at the round start
(where the map holds it, usually by the Rebel spawn); "go back to the Rebel spawn" means walk back to that spot (H77). A Rebel-led hostage is
never rescued by entering a zone; an Escaping-alone hostage is rescued on arrival (no frag to anybody).

## 6. Open questions for the human (each with the proposed default)

**Weapons and punishment**
- **Q1. Grenades.** H48 banned frag **and** flashbang. *Default:* both are allowed again for Rebels; the primary limit (secondaries, shotguns,
  sub machine guns, knife, shield) stays.
- **Q2. How sure the punishment is.** H34 used 80 %. *Default:* 100 %, the next round only.
- **Q3. "Being rescued".** *Default:* the hostage is in state "Led by Special Force" (section 5) or "Escaping alone" at the moment of the killing
  damage (a grenade's thrower, the C4's planter, as H27). Lost, Held, Going home and Led by a Rebel are not being rescued: a Rebel who kills it
  is punished.
- **Q4. A Special Force player who kills a hostage himself.** *Default:* also punished next round (secondary + melee, no grenades), whatever its
  state, on top of the kept H32 refusal.
- **Q5. The leader's punishment.** *Default:* the Special Force leader of a hostage in "Led by Special Force" is punished when it dies, whoever
  killed it (a Rebel, a teammate, himself, a grenade, the world). Only the current leader; a punished player is punished once per round however
  many hostages he lost.
- **Q6. H34 (last-hostage killer, 80 %).** *Default:* removed; the new rules replace it. H25(a) / H27 (every hostage dead: the last killer's team
  loses the round), H32 and H33 are kept. Bots are punished exactly like humans.
- **Q7. Rebel bots and a rescued hostage.** Killing one is now free for a Rebel. *Default:* Rebel bots still never aim at a hostage on purpose
  and keep the H37 "keep fighting through" rule; they also do not throw a frag whose blast would reach a hostage that is not being rescued (it
  would punish them).

**Bots**
- **Q8. Punished bot.** *Default:* a bot spawns with the punishment loadout like a human (HK USP when it has no secondary).
- **Q9. Rebel defence.** *Default:* every Rebel bot is a guard (70 % -> 100 %), spread over the hostage groups and, inside a group, over its
  entrances (the approach links the Special Force routes use), at cover within 10 m; it fights from there and chases a seen enemy at most 8 m
  beyond its guard area, then returns. With no hostage left alive in a group, its guards join the nearest other group; with none left at all
  they hunt as today. A Ghost match on a cs_ map (Rebels are ghosts) keeps its P15cf ghost behaviour.
- **Q10. Special Force route split.** *Default:* up to 3 routes to the target group that differ in their last 15 m (relaxed from "share no
  link" to "share at most 25 % of the length"), each up to 2.5 x the shortest; the bots are dealt over them (at least one per route, nearest
  start first), every group holds at its last cover until all groups are in place or 20 s pass, then all push together. One route only: the two
  waves of today. A leading bot (escorting hostages) is not part of the split.
- **Q13. Bots and the coward's look.** A human can now tell a coward by its model. *Default:* a Special Force bot also knows a hostage "looks
  like a coward" (what any player sees) and does not try far calls on it (it walks to 2 m). The trait itself is still never sent to clients.
- **Q23. Rebel bots taking a hostage home.** *Default:* a Rebel guard that sees a hostage that is Lost or Escaping alone within its guard area
  plus 20 m, with no enemy in sight, walks to it, presses Use at 2 m and leads it home, then returns to its post. Bots do not use the "aim a gun
  at a brave hostage" trick (one mechanism, no risk of a misfire); a brave hostage that a bot happens to aim at still obeys the item 8 rule.

**Hostage behaviour and models**
- **Q11. The coward is recognisable.** With per-trait models a player can tell a coward (EP1 workers) from a brave or neutral one (CSO
  mechanic / salesman); brave and neutral share one pool and cannot be told apart. H14 planned exactly this. *Default:* accept. Each hostage
  picks one model of its trait's pool at random at the round start. The CSO hostageC / hostageD (identical copies) and the EP1 `*01.mdl` stubs
  are not imported. The models install to `models/npc/hostage/coward_a.mdl`, `coward_c.mdl`, `brave_neutral_a.mdl`, `brave_neutral_b.mdl`
  (names to confirm in the design) through `scripts\import-dev-assets.bat` rows with SHA-256 (new `TF_HOSTAGE_EP1_DIR` and
  `TF_HOSTAGE_CSO_DIR`, defaulting to the two Downloads folders); the CZ rows are removed; never committed.
- **Q12. The mapper's `model`, `skin` and `body` keys and `monster_scientist`.** *Default:* ignored; every hostage (and every cs_ scientist that
  becomes one) shows its trait's model, skin 0, body 0.
- **Q14. Crouching.** H23 chose "does not crouch with its leader". *Default:* reversed: a follower crouches and crouch-walks while its leader
  is crouched, and always on a crouch link.
- **Q15. Neutral hostage whose leader is killed (not said).** *Default:* like the brave one (cover within 15 m of where its leader died, waits
  crouched there), but it goes home when a Rebel **sees** it within 10 m (no aimed gun needed): between the coward and the brave.
- **Q16. Coward whose leader is killed.** *Default:* it runs (afraid run) to a random reachable spot 8 to 20 m away, makes up to 2 more such
  runs, then cowers where it is; as soon as a living Rebel is within 5 m or in its sight within 10 m, it goes home.
- **Q17. The brave going home.** *Default:* only a Rebel's gun aimed at it (the H11 aim rule, Rebels only, 15 m, 0.3 s); a Special Force member
  can call any Lost hostage again with the normal call rules.
- **Q18. Zone seeking (item 7).** *Default:* only a hostage that follows nobody and does not cower (Held, Lost; not Going home, not led): it
  "sees" a zone when there is a line of sight from its eyes to a point inside the zone within the trait's range (20 m brave / neutral, 10 m
  coward) and a hostage route to it; it then runs there and is rescued on arrival (the leader's +1 frag goes to nobody; Q20). A held hostage
  next to a zone at the round start (rare map) also runs.
- **Q19. Gunfight near the zone.** *Default:* a brave or neutral hostage running to a zone (or standing in sight of one) with a gunfight (H21: a
  shot, impact or blast in the last 3 s) within 10 m of itself or of the zone takes cover (the H22 picker, out of sight of the fight, within
  15 m), waits 3 s of quiet, then runs on. A coward in the same case runs to random spots 5 to 10 m away; each pick has a 25 % chance to be
  toward the nearest shooter (it may run at a Rebel).
- **Q20. Minimap, the in-between states.** *Default:* section 5's table: Lost and Escaping alone show to **nobody**; a hostage made to go home
  shows to the Rebels from the moment it turns back (not only when it arrives); a Special Force leader's stopped or cowering hostage stays on
  the Special Force minimap while he lives. The audience of a team's hostage markers is the same as its teammate markers (living and dead
  members of that team; no spectator rule change); the positions go only to that team's clients (anti-wallhack: the entry is never in another
  team's message); the H24 entity culling of a following hostage is unchanged.
- **Q21. A Rebel's Use.** *Default:* within 2 m it always works, for every trait, no roll (the hostage is his prisoner); from 2 to 15 m it only
  scares (as H19). While a **living** Special Force member leads it, a Rebel's Use only scares (he must kill the leader, or the hostage); a
  Special Force call can take a Rebel-led hostage with the normal rules.
- **Q22. Where a Rebel-led hostage ends.** *Default:* within 3 m of its hold spot it becomes Held again; the Rebel's second Use stops it and it
  walks the rest of the way home on its own (a Rebel cannot move hostages to a new hiding place).

**Process**
- **Q24. Existing self-tests that must change** (blocked until you confirm): `TestHostageBan` (grenades allowed); `TestHostageSequences` and
  `TestHostageModelComplete` (the new names and models); `TestHostageTrait` / `ModelFor` (a model per trait); `TestHostageMemory`,
  `TestPenaltyLoadout`, `TestRolls` (H34 removed, the penalty list); `TestDecideCall` (a Rebel's close Use now leads); `TestFollowStep`
  (crouch with the leader, if it pins H23); `TestReactToFight` (the zone rule for brave / neutral); the `tf_bot_selftest` guard share row
  (70 % -> 100 %) and the flank `DecideSplit` / `IsFlank` rows (Q10); the import check of the CZ hostage rows.
  *Default:* approve these changes.

## 7. Tasks (dependency order)

| # | Id | Title | Depends on |
|---|---|---|---|
| 15 | P15cq.1 | Weapon rules of a hostage round: Rebels frag only, Special Force no frag, Rebels pick up anything, Rebel bots take a stronger weapon | - |
| 16 | P15cq.2 | New hostage models per characteristic, with their crouch and scared animations | - |
| 17 | P15cq.3 | Hostage control: a Rebel leads a hostage home, and who controls a hostage | 16 |
| 18 | P15cq.4 | Killing a hostage: next-round punishments and the last-hostage round result (replaces H34, changes H25(a)) | 17 |
| 19 | P15cq.5 | When its leader is killed: coward, neutral and brave hostages | 16, 17 |
| 20 | P15cq.6 | Hostages run to a rescue zone they see, and take cover in a fight near it | 19 |
| 21 | P15cq.7 | Hostages on the minimap of the team that controls them | 17 |
| 22 | P15cq.8 | Hostages in the kill cam | 16 |
| 23 | P15cq.9 | Rebel bots defend the hostages, hunters chase a rescue, guards take strays home | 15, 17, 18, 19 |
| 24 | P15cq.10 | Special Force bots attack by different routes | 23 |
| 25 | P15cq.11 | Acceptance in Default and Ghost on cs_ maps, and the documents | all |

Every task: multiplayer only (hostage rescue is multiplayer only, H3), humans and bots under the same rules, test build for evidence
(`tf_test_hostage` stages, `TFHOSTAGE` / `TFBOTH` / `TFBOTFLANK` / `TFRADAR` / `TFKILLCAM` / `TFLOADOUT` lines, `TF_LOADOUT_DIR` scratch), a
real-build smoke per PR, waypoints always win (`TestNavSourcePriority` kept), the NPC death-on-the-floor rule shown for every new death
sequence, no weapon added, `tf_version.h` untouched, third-party models never committed. Fork branches `tf/p15cq<n>-<slug>` from the latest
`tf-base-N` tag at the start of each task (P15cp tasks tag in parallel), one `hl` PR per task bumping the gitlink.

## 8. Decisions (the human's answers, 2026-12-28)

The human answered every question (the Q7 / Q9 point and Q23 resolved later the same day). Numbering continues the P15cm decisions (H1-H53).

| # | From | Decision |
|---|---|---|
| H54 | Q1 (changed) | **Rebel loadout** in a hostage round: secondaries, shotguns, sub machine guns, melee, the shield **and the frag (explosive) grenade**. The flashbang, rifles, marksman rifles, sniper rifles and machine guns stay banned **for the loadout**. **Replaced by H131 (P15cv).** |
| H55 | Q1 (new) | **Special Force** in a hostage round may not carry an explosive grenade, for the hostages' safety: their only grenade is the flashbang. Loadout **and pick-up** (the human asked "may an SF member pick up a frag?"; the architect's answer, in line with the reason: **no**). Bots too (their grenade pool). **Replaced by H133 (P15cv).** |
| H56 | Q1 (new) | **Rebel pick-up ban lifted**: a Rebel may pick up any weapon from the ground (ground item, weaponbox, armoury), also one banned from his loadout. The loadout ban still applies at every spawn (a picked-up rifle does not come back next round). Rebel bots go for a **stronger weapon they see and can reach** (P15cq.1). A Ghost Rebel keeps the Ghost rule (P15cf.6). |
| H57 | Q3 (clarified) | **Being rescued = a living Special Force member leads it** (state "Led by Special Force"). Lost (leader killed), Held, Going home, Led by a Rebel and **Escaping alone** are not being rescued. **Replaced by H125 (P15cv).** |
| H58 | Q2, Q4 | Punishment, certain (100 %), the **next round only**: secondary (HK USP when none) + melee, no primary, no grenade. A **Rebel** whose damage kills a hostage that is not being rescued; a **Special Force** player whose damage kills a hostage in any state (H32 refusal also kept). **Replaced by H126 (P15cv).** |
| H59 | Q5 | The **Special Force leader** of a hostage that dies while he leads it is punished the same way, whoever killed it (a Rebel, a teammate, himself, a grenade, the world). He is in charge from the moment he starts leading it. Once per round however many hostages. **Replaced by H126 (P15cv).** |
| H60 | Q6 (changed) | **Last hostage** (every hostage of the round dead, none rescued: H26 kept): killed by a **Rebel while a Special Force member leads it -> the Rebels win**; killed by a Rebel while it is not being rescued -> the Rebels lose (as before); killed by Special Force -> the Rebels win (as before); the world -> draw (as before). `tf_round_rules::DecideHostage`. **Replaced by H124 (P15cv).** |
| H61 | Q6 | Every other round row stays: (b) every living hostage rescued, at least one -> Special Force; (c), (d) elimination; (e) the clock out with a living hostage not rescued -> Rebels. H34 removed. **Replaced by H124 (P15cv).** |
| H62 | Q8 | Bots are punished exactly like humans. **Replaced by H126 (P15cv).** |
| H63 | Q7 (resolved, replaces the Q7 default) | **Which hostages a Rebel bot protects:** every hostage that is **not** led by Special Force (Held, Going home, Led by a Rebel, **Lost**, Escaping alone: killing it would punish him, H58). For those a Rebel bot never aims at them and **holds fire and frags when one is in or near the line of fire** (the P15cm.6 hold-fire care, now for Rebel bots too; this reverses the 2026-12-27 "Rebels keep firing through" change for these hostages only). A hostage **led by Special Force** does not limit a Rebel bot: it may fire through it, and the hunters may shoot it on purpose (H78). Frags: the blast must not reach a protected hostage; a Special Force-led hostage does not limit the throw. **Replaced by H127 (P15cv).** |
| H64 | Q9 (changed) | Every Rebel bot guards the hostage groups (100 %), from cover **within 15 m** of its group, spread over the groups and their entrances; a guard chases a seen enemy at most 8 m beyond its 15 m area. **Replaced by H127 (P15cv).** |
| H65 | Q9 (new) | When a hostage is **being rescued**, some Rebel bots split off as **hunters**: they chase the Special Force leader and may shoot him or the hostage he leads (H78). The rest keep guarding. **Replaced by H127 (P15cv).** |
| H66 | Q11 | Per-trait models: coward = EP1 `hostageA` / `hostageC`; brave and neutral = CSO `hostageA` (mechanic) / `hostageB` (salesman); a random one of the trait's pool at every round start; a coward is recognisable (accepted). CSO C / D (copies) and the EP1 `*01.mdl` stubs are not imported. |
| H67 | Q12 | The mapper's `model`, `skin` and `body` keys are ignored for hostages; a cs_ `monster_scientist` becomes a hostage with its trait's model. |
| H68 | Q10 | Special Force bots use up to 3 different routes to the target (last 15 m sharing at most 25 % of the length, each at most 2.5 x the shortest), at least one bot per route, **spread so that no route is overcrowded**; the groups hold until all are in place or 20 s, then push together; one route only: the two waves. |
| H69 | Q14 | A follower crouches and crouch-walks while its leader is crouched, and always on a crouch link. |
| H70 | Q15 | Lost neutral: cover within 15 m of where its leader died; goes home when a Rebel sees it within 10 m (or presses Use, H76). **Replaced by H125 (P15cv).** |
| H71 | Q16 | Lost coward: up to 3 runs to random reachable spots 8-20 m away, then cowers; goes home when a living Rebel is within 5 m or in its sight within 10 m. **Replaced by H125 (P15cv).** |
| H72 | Q17 | Lost brave: cover within 15 m of where its leader died; goes home only when a Rebel aims a gun at it (H11 rule, Rebels only) **or presses Use** on it; Special Force can call any Lost hostage again. **Replaced by H125 (P15cv).** |
| H73 | Q18 | Zone seeking: a hostage that follows nobody and does not cower (Held, Lost) runs to a zone it sees (line of sight to a point inside, a hostage route) within 20 m (brave / neutral) or 10 m (coward); Escaping alone while it runs; rescued on arrival. |
| H74 | Q19 | On the way, a gunfight within 10 m of the hostage or the zone: brave / neutral take cover, wait 3 s of quiet, run on; a coward runs to random spots 5-10 m away, each pick 25 % toward the nearest shooter. |
| H75 | Q20 | Minimap: section 5's table; Lost and Escaping alone: nobody; Rebel-visible from the moment it turns home; the audience is that team's teammate-marker audience; positions never sent to the other team. **Replaced by H128 (P15cv).** |
| H76 | Q21 | A Rebel's Use within 2 m always works (every trait, no roll; also sends a Lost brave or neutral home); 2-15 m only scares; never on a hostage a living Special Force member leads; Special Force can take a Rebel-led hostage with the normal call. **Replaced by H125 (P15cv).** |
| H77 | Q22 | Within 3 m of its hold spot a Rebel-led or going-home hostage is Held again; the Rebel's second Use stops it and it walks home alone. **Replaced by H125 (P15cv).** |
| H78 | Q7 / Q9 (resolved) | **The hunters' target:** the Special Force leader **or** the hostage he leads. Choice (pure `tf_bot::HunterPick`): the led hostage when killing it **wins the round** (it is the last living hostage and none was rescued: H60 gives the Rebels the round); else the led hostage when it is within 5 m of a rescue zone and the leader cannot be shot now (no line of fire, or a protected hostage in the line); else the leader (killing him makes his hostages Lost, the guards then take them home, and his followers are not used up: a killed hostage brings the Special Force nearer to row (b)). **Replaced by H127 (P15cv).** |
| H79 | Q23 (approved) | A Rebel guard leads a Lost or Escaping-alone hostage it sees within its area + 20 m home (Use at 2 m) when no enemy is in sight; no aim trick. **Replaced by H127 (P15cv).** |
| H80 | Q24 | Every listed self-test change is approved, including those the new answers bring (each design lists them). |
