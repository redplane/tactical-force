# P15cv: Hostage rescue - Rebels hunt the hostages, rescue or kill half wins, spawns by distance, hostages and zones on the minimap (goal, product owner)

- **Status:** **APPROVED by the human 2026-12-31. 11 of 11 questions resolved** (relayed by the coordinator). Q1-Q10 take their defaults, with
  one change from the human to Q9 (verbatim: "Rebel cannot know how many hostages are alive, only special force can know"); Q11 is answered
  against the default (no frag grenade for the Rebels in a hostage round). Q12 records the derived rules the main session added for consistency; Q13 (H133) is a later human decision that replaces H55 (Special Force may carry the frag grenade).
  Features: `features.md` section P15cv (F40-F45); tasks 59-64. The human wants speed: short evidence (about 3 rounds per map, one real-build
  smoke).
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal in its own folder, like `hostage-rescue-p15ct/`). Task id **P15cv** is free (the
  last used is P15cu, checked 2026-12-31). Decision ids continue the hostage series: **H121** onward (H1-H120 are taken).
- **Current rules** this changes: `CLAUDE.md` "Hostage rescue (P15cm, P15cq and P15ct ...)", `game/primext/TACTICAL_FORCE.md` "Hostage rescue on
  cs_ maps", decisions H1-H120 (`hostage-rescue/proposal.md`, `hostage-rescue-p15cq/proposal.md`, `hostage-rescue-p15ct/`,
  `p15cu-hostage-hp-ghost-ammo/`). The later decision wins.

## Request (human, 2026-12-31, verbatim)

> "- Only swap Special Force spawn point if their spawn points are too far from hostages location. In addition, rebel now cannot spawn at the
> rescue zone anymore, they must be spawn a bit further from rescue zone, but not near Special Force spawn. So rebel must defend the hostage rescue
> zone and hunt Special force.
> - Now special force can kill hostage even they are not being rescued. They can not Use hostage anymore, and they will prioritize killing
> hostages. If half of hostages are killed, Rebel will win the round.
> - Special force can only win if they kill all Rebel or rescue at least half of hostages.
> - Now, rebel cannot see hostages anymore, special force can always see hostage location.
> - Rebel and special force can see the hostage rescue zone on minimap."

## Clarifications already given by the human (binding)

- **C1.** In the second point "special force" means **the Rebels**: a Rebel may kill any hostage (being rescued or not) with **no punishment**; a
  Rebel can **no longer Use or lead** a hostage; **Rebel bots prioritize killing hostages**. Special Force keep Use, lead and rescue.
- **C2.** **No punishments at all** any more and no "who killed it" win order; only counts matter. With **N** hostages at round start:
  - the **Rebels win** as soon as **killed >= ceil(N / 2)** ("kill more than half number of hostage (rounding up)");
  - **Special Force win** as soon as **rescued >= ceil(N / 2)** ("rescue at least half (rounding half)"), or when **every Rebel is dead**;
  - every Special Force player dead -> the Rebels win; the clock runs out before Special Force reach the rescue target -> the Rebels win.
- **C3.** Minimap: the **Rebels never see a hostage**; **Special Force always see every living hostage's position**, whatever its state; **both
  teams see the rescue zones**.

## Goal

Turn the hostage round from "Rebels guard, Special Force escort, kills punished" into a race: Special Force must bring half of the hostages to a
rescue zone; the Rebels win by killing half of them (or by holding out until the clock ends). The Rebels lose all control of the hostages and do
not know where they are except by finding them; Special Force always know where every hostage is. Rebels start away from the rescue zone (and
away from Special Force), so they must both defend the zone and hunt Special Force and the hostages. Special Force start at their own spawns
unless those are too far from the hostages. The aim is a clear, fair objective for both teams, readable on the minimap, with no hidden penalties.

## Scope

**In:**
1. **Spawns (H81-H86, H113 reworked):** Special Force keep the map's own spawns unless those are too far from the hostages (Q1), then they spawn
   beside the hostages as today; Rebels spawn in a band around the rescue zones, outside them and away from Special Force (Q2).
2. **Round result (H25-H27, H60, H61 replaced):** the count rule of C2 (every hostage death counts, Q4); round-end texts and the HUD counters
   show the target (Q9).
3. **Rebels and hostages:** a Rebel can no longer Use, lead, send home or scare-by-Use a hostage; the states and behaviours that depended on
   Rebel control are removed or changed (Q5); no punishments (H58, H59, H62 and the memory refusal H30 go, Q6); frags and the kill-feed row (Q3).
4. **Bots:** Rebel bots prioritize killing hostages while still holding the zone and hunting Special Force (Q7); Rebel bots no longer protect
   hostages (the `RebelProtects` / hold-fire for hostages is gone for them); Special Force bots keep the escort plan and the hold-fire rule for
   every hostage.
5. **Minimap (P15cq.7 replaced):** Special Force (Q8) see every living hostage, Rebels none; both teams see the rescue zones.
6. **HP bar (P15cu.1, P15cu.2):** follows the new control (Q10).
7. **Ghost on cs_ maps:** the ghosts are the Rebels, so every rule above binds them (ghost bots' cs_ mission becomes killing hostages).

**Out:**
- Single-player (no hostages, H3, unchanged). Hostage navigation, strict follow, hand-over, never-stall (P15ct.7, P15ct.10), the trait models,
  the kill cam replay of hostages, the Special Force escort plan (P15ct.5) and the Special Force bot hold-fire rule stay as they are, except where
  a question below says otherwise.
- No new game mode or Create Server setting; the round time (5:00) is unchanged.
- No engine change.

## Decisions this overrides (the later decision wins)

| Area | Overrides | What changes |
|---|---|---|
| Spawns | P15ct.3 (H81-H86, H113): always swapped, Rebels at a point near a rescue zone | swap only when too far; Rebels in a band away from the zone and from Special Force |
| Win order | H25-H27, H60, H61 (`DecideHostage` by who killed the last hostage; every living hostage rescued) | count rule of C2 |
| Rebel control | P15cq.3 (H57, H75-H77): Rebel Use, Led by a Rebel, Going home, hold spot return; H103 Rebel-led trail | gone; Rebels cannot Use hostages |
| Lost hostage | P15cq.5 (H70-H72): goes home when a Rebel sees / aims / uses | changed by Q5 |
| Punishments | P15cq.4 (H58, H59, H62), H30 (refusal memory) | gone (C2); H31-H33 by Q6 |
| Rebel bots | P15ct.4 (H87, H88): holders / hunters protecting un-led hostages | Rebel bots hunt hostages first (Q7) |
| Minimap | P15cq.7 (H75): a hostage shows to the team that controls it | Special Force: every living hostage always; Rebels: never; zones for both |
| Weapon rules | H54 (Rebel frag), H55 (no Special Force frag) | Rebels: no frag in a hostage round (Q11); Special Force: the frag allowed (Q13, H133) |
| HP bar | P15cu.1 (H115-H120) Rebel leader case | no Rebel leader any more (Q10) |
| Anti-wallhack | radar sends only what is seen or heard (P13q, P15cd.4) | **a human-named exception**, like the nemesis radar (P15cs.3): Special Force are sent every living hostage's radar position through walls (positions only, never a model the culling holds back); the Rebels' radar messages never hold a hostage position |

## Constraints (facts from the requirement)

- Multiplayer only, Windows x64, Default and Ghost game plays on cs_ maps and `tf_mode hostage` on any map, bots and humans alike.
- Rescue zones of every kind (brush, `info_hostage_rescue` point, 4 m round `info_player_start` when the map has neither) must show on the minimap.
- Maps differ a lot in where hostages, zones and the two teams' spawns are; the spawn rules must work on every cs_ map we ship, including maps
  where the Special Force spawns are inside or next to the rescue zone (the usual cs_ layout) and the Rebel band would then be "near Special Force".

## Open questions (all 11 resolved 2026-12-31, plus Q12 derived and Q13 a later human decision)

- [x] **Q1 (H121). When is a Special Force spawn "too far" from the hostages?**
  Default: measure the walking route (hostage / bot navigation, waypoints win as always) from each Special Force spawn point to the nearest
  hostage at round start, and take the average. **Keep the own spawns when it is at most 60 m (about 16 s of running); swap beside the hostages
  (today's P15ct.3 rule) when it is longer**, or when no route exists. Decided once per map load, logged (`TFHOSTAGE spawns swap=0|1 route=<m>`).
  On most stock cs_ maps (Special Force start at the rescue zone, the hostages at the far side) this means a swap, as today.
  **Answer (2026-12-31): default.** Swap when the average route is over 60 m or there is no route.

- [x] **Q2 (H122). Where do the Rebels spawn?**
  Default: at a random free point whose walking route to the **nearest rescue zone is 15 to 40 m** (outside every zone), at least **30 m (route
  and straight line) from every Special Force spawn point in use**, with no line of sight to them, and at least **20 m from every hostage** (so the
  round opens with a race, not a kill at the spawn). Points come from the map's spawn file / CSDM points / generated points as P15ct.3 does
  (generated files are regenerated for the new band; a hand-recorded point that breaks the band is skipped and the set is completed in memory).
  When fewer than 8 points fit, the limits relax step by step (Special Force distance first to 20 m, then the zone band to 10-60 m), logged; the
  Rebels never spawn inside a zone or beside the Special Force spawns.
  **Answer (2026-12-31): default.** 15-40 m of route from a zone and outside it, at least 30 m from and out of sight of the Special Force spawns, at least 20 m from every hostage, relaxed step by step when fewer than 8 points fit.

- [x] **Q3 (H123). Frags and the kill feed for a hostage death.**
  Default: the kill-feed row stays for every hostage death (killer, weapon, hostage). Frags: a **Rebel who kills a hostage +1** (like the +1 a
  Special Force leader gets for a rescue), a **Special Force player who kills a hostage -1** (scoreboard only, no other penalty), the world 0.
  No kill medal for a hostage, as today.
  **Answer (2026-12-31): default.** Rebel +1, Special Force -1, the world 0, kill-feed row (see Q12 for who receives it), no medal.

- [x] **Q4 (H124). Which deaths count toward the Rebels' "killed"?**
  Default: **every hostage death counts** (a Rebel, a Special Force player, a grenade, a fall or any world damage), per C2. A hostage rescued is
  never counted as killed. (Because both targets are ceil(N / 2), the round always ends by one of them before the other becomes impossible.)
  **Answer (2026-12-31): default.** Every hostage death counts.

- [x] **Q5 (H125). Hostage behaviour now that Rebels have no control.**
  Default: the states are **Held** (at its spot), **Led by Special Force**, **Lost**, **Escaping alone**, **Rescued**, **Dead** (Going home and Led
  by a Rebel are removed). A Held or Lost hostage **never moves toward the Rebels**: a Lost one takes cover by its trait (coward runs, then cowers;
  neutral and brave take cover near where its leader died) and **waits for Special Force**. The **zone run alone stays** (P15ct.8 reach 80 / 50 / 30
  m and its safety rules, a Rebel nearby still stops it) and a hostage that reaches a zone alone **counts as rescued** for the Special Force target.
  A hostage still shows the scared pose when it sees a Rebel and still reacts to a gunfight as today (no new flight from Rebels); a Rebel's Use on a
  hostage does nothing.
  **Answer (2026-12-31): default.**

- [x] **Q6 (H126). Hostage memory.**
  Default: **remove** the refusal of a Special Force player who killed a hostage (H30, a punishment) and **remove** the 10-point obey drop when a
  following hostage dies (H31-H33), since hostage deaths now decide the round by themselves and the drop would compound a Rebel lead. The call
  rolls (brave 80 %, neutral 50 %, coward 0 % beyond 2 m) stay.
  **Answer (2026-12-31): default.** Both memory rules removed; the call rolls stay.

- [x] **Q7 (H127). What Rebel bots do.**
  Default: keep the split into **zone holders** and **hunters** (P15ct.4 counts), but **hunters go for the hostages first**: each hunter picks the
  nearest hostage group it can reach and kills hostages there (shooting Special Force on the way and whoever guards them); a led hostage or its
  leader is a target whenever seen; when no hostage is reachable or left to find, a hunter hunts Special Force. **Holders** stay within 15 m of
  their zone and shoot Special Force and any hostage that comes into sight. Bots know the hostages' **start positions** (map knowledge, as a human
  player learns the map) but follow a hostage that moved only by sight or sound, never through walls. Rebel bots no longer hold fire for hostages.
  Ghost bots on cs_ maps follow the same plan (with their sneak style).
  **Answer (2026-12-31): default.**

- [x] **Q8 (H128). Who sees hostages and zones on the minimap.**
  Default: **living, dead and spectating Special Force players** see every living hostage (pale-yellow marker, live at the radar rate, through
  walls, any state), a **team-less spectator** sees them too, **Rebels** (alive, dead or spectating on their team) **never**; bots get no radar
  message. **Rescue zones** are drawn on every player's minimap (both teams and spectators, all round, from the first frame of the round) as a green
  outlined area in the zone's real shape (a brush's footprint, a 128 u square, a 4 m circle). Anti-wallhack exception as in the table above,
  logged (`TFRADARHOSTAGE`, a leak line must never appear).
  **Answer (2026-12-31): default.**

- [x] **Q9 (H129). HUD counters and round-end texts.**
  Default: the ALIVE / RESCUED / DEAD frames show the target, e.g. **RESCUED 1 / 2** and **DEAD 1 / 2** (ALIVE unchanged), for both teams; the
  round-end texts become "Special Force rescued enough hostages", "The Rebels killed enough hostages", plus the existing elimination and
  clock texts ("Special Force failed to rescue the hostages" for the clock).
  **Answer (2026-12-31): default with a change.** The human, verbatim: "Rebel cannot know how many hostages are alive, only special force can know". The ALIVE / RESCUED / DEAD counters (with the targets, e.g. RESCUED 1 / 2) are sent to and drawn for **Special Force (alive, dead or spectating on the team) and team-less spectators only**; a Rebel (ghosts included) is sent **no** hostage counter message and sees no counters. The round-end texts as proposed, shown to everyone when the round ends.

- [x] **Q10 (H130). The hostage HP bar.**
  Default: unchanged for Special Force (a hostage led by a Special Force player shows its bar to his team, live and in the kill cam); **Rebels
  never see a hostage HP bar** (there is no Rebel leader any more). It is not extended to every hostage.
  **Answer (2026-12-31): default.**

- [x] **Q11 (H131). Weapon rules of a hostage round.**
  Default: **keep them as they are** (H54-H56: Rebels secondaries, shotguns, SMGs, knife, shield and the frag grenade; Special Force no frag). Note
  for the human: a Rebel's frag grenade thrown into a group of hostages may reach the kill target at once; the alternative is to take the frag
  grenade away from the Rebels in a hostage round (they would keep the flashbang ban, so no grenade at all).
  **Answer (2026-12-31): against the default.** **No frag grenade for the Rebels in a hostage round**: cleared from the loadout at spawn and refused as a pick-up (floor, weapon box, armoury, `give`), humans and bots, ghosts included. Special Force: see Q13 (H55 replaced: Special Force may carry the frag grenade). Flashbang rules unchanged (Rebels none, H54; ghosts keep theirs, P15cu.3; Special Force keep theirs). The rest of H54-H56 is unchanged.

- [x] **Q12 (H132). Derived by the main session for consistency with the Q9 answer (recorded as derived, not asked).** Rebels (alive, dead or
  spectating on their team; ghosts included) are **not sent the kill-feed row of a hostage death** (a Rebel who killed a hostage still gets his
  +1 frag on the scoreboard); Special Force and team-less spectators get the row. The round-end text is shown to everyone as the round ends.
  Rebels therefore learn the hostage situation only by what they see, the scoreboard frags and the round result.

- [x] **Q13 (H133). Special Force and the frag grenade (new human decision 2026-12-31, after the answers above).** The human, verbatim: "Now I
  want special force can carry explosive grenade". **REPLACES H55** (Special Force carry no frag in a hostage round): Special Force may carry the
  frag grenade in a hostage round, from the loadout and from pick-ups (floor, weapon box, armoury, `give`), humans and bots alike. The Rebels still
  carry **no** frag in a hostage round (Q11 stands for them). Special Force bots may throw frags but keep the hold-fire rule for hostages: a bot
  never throws a frag whose blast radius would reach a hostage (at the expected landing point, by the grenade's `<W>_BLAST_RADIUS_M`). A frag a
  human throws that kills a hostage counts toward the Rebels' killed total (Q4) and costs him -1 frag (Q3).

- [x] **Q14 (H134). A spectator never joins a round in progress (human 2026-12-31).** The human, verbatim, answering the spectator loophole
  (a Rebel goes team-less spectator, sees the hostages and counts, then rejoins): "Spectator cannot join the round once the round starts".
  In a hostage round, a player who is a team-less spectator at any time after the round goes Live (joined as spectator, or switched to
  spectator) does not spawn until the next round: the 20 s late-join spawn does not apply to him (`jointeam` is accepted, he waits). Hostages
  and counts reset every round, so what he saw is worthless by then. Implemented in task 62 (P15cv.4, the minimap / who-knows task).

## Decisions H121-H134 (final, all tasks 59-64 merged; the later decision wins over H1-H120)

| Id | Source | Rule | Replaces |
|---|---|---|---|
| H121 | Q1, task 59 | Special Force keep `info_player_start` unless the average walking route from their spawns to the nearest hostage is over 60 m or missing; decided once per map load (`TFHOSTAGE spawns swap=0\|1`). | H81 (always swapped) |
| H122 | Q2, task 59 | Rebels (ghosts too) spawn in a band: 15-40 m of route from the nearest zone, outside every zone, at least 30 m (route and line) from and out of sight of the Special Force spawns in use, at least 20 m from every hostage; relaxed step by step (SF 20 m, then band 10-60 m) when fewer than 8 points fit; file v2, hand files never overwritten. | H82, H84-H86, H113 (Rebels near the zone) |
| H123 | Q3, task 61 | Frags: Rebel kills a hostage +1, Special Force -1, the world 0, rescue +1 for the leader; no kill medal. | H28 (-1 for any killer) |
| H124 | Q4, C2, task 61 | Every hostage death counts toward the Rebels' killed total. Target ceil( N / 2 ): Rebels win at killed >= target, Special Force at rescued >= target (a zone run counts) or every Rebel dead; every Special Force dead or the clock -> Rebels; the first target event wins. | H25-H27, H60, H61, H95 (win order by killer) |
| H125 | Q5, C1, task 60 | States Held, Led by Special Force, Lost, Escaping alone, Rescued, Dead; a Rebel's Use does nothing; a Lost hostage takes cover by trait and waits for Special Force; the zone run stays. | H19, H57 (Rebel half), H70-H72 (goes home), H75-H77, H103 (Rebel lead) |
| H126 | Q6, C2, task 60 | No punishments, no refusal memory, no obey drop; the call rolls stay. | H30-H33, H58, H59, H62 |
| H127 | Q7, task 63 | Rebel bots: holders and hunters by the P15ct.4 counts (ghosts too); hunters go for the hostage groups by start position, then by their own sight or sound; any hostage seen is shot (self-defence against Special Force first); holders shoot hostages in sight within their leash; no hold fire for hostages; with none left, hunt Special Force. | H37, H63 (Rebel half), H64, H65, H78, H79, H87, H88, the P15cu.6b ghost cs_ mission |
| H128 | Q8, task 62 | Every living hostage on the minimap of Special Force (alive, dead, spectating) and team-less spectators through walls (a named anti-wallhack exception, positions only); Rebels never; rescue zones on every player's minimap (green outline, real shape). | H75 (P15cq.7) |
| H129 | Q9, task 61 | Counters show the target (RESCUED 1 / 2, DEAD 1 / 2); counters go only to Special Force and team-less spectators; round-end texts for everyone. | P15cm.5 counters to all |
| H130 | Q10, task 60 | The HP bar only for Special Force-led hostages (Special Force and team-less spectators); Rebels never. | H115-H120 Rebel leader case |
| H131 | Q11, task 60 | Rebels carry no frag grenade in a hostage round (loadout cleared, pick-up refused; ghosts keep the flashbang). | H54 (Rebel frag) |
| H132 | Q12 (derived), task 61 | Rebels get no hostage kill-feed row; Special Force and team-less spectators do. | |
| H133 | Q13, task 60 | Special Force may carry the frag grenade (loadout and pick-up); their bots never throw one whose blast reaches a hostage. | H55 |
| H134 | Q14, task 62 | A player who is a team-less spectator after the round goes Live does not spawn until the next round. | the 20 s late-join spawn for him |

Task 64 finding (Special Force bot hostage kill, see `64. P15cv.6 Acceptance and documents/evidence.md`): a hold-fire margin bug, fixed in PrimeXT `tf/p15cv6-acceptance` (no new decision id).
