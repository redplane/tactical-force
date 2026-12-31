# P15ct: Hostage rescue - reversed spawns, Rebels defend the rescue zone, bots fire at once, enemies not "unkillable" (goal, product owner)

- **Status:** APPROVED by the human 2026-12-29 (15 of 15 questions resolved). Human's answers (relayed by the coordinator), verbatim: Q12 "I want
  the penetration like counter strike"; the TF-only guns "Take the nearest"; every other question "about the rest, I approve". With them the
  human confirmed the approved decisions this overrides (proposal section 6) and the listed test changes (proposal section 5).
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal lives in its own folder, like `hostage-rescue-p15cq/`). Task id **P15ct** is free
  (not used in `plans/`, `CLAUDE.md` or `TACTICAL_FORCE.md` before 2026-12-29).
- **Design:** `hostage-rescue-p15ct/proposal.md` (the architect's design, written as task 39's `architecture-design.md` and moved here by the
  product owner so that task folders 39-44 hold the six tasks, like P15cq's `proposal.md`). Its section 7 records the answers.

## Request (human, 2026-12-29, verbatim)

> "I see the BOT in hostage rescue is very dumb. Even I chose expert level, but so many times BOT just stand and look at each other before opening
> fire. I want they to be more aggressive and react as fast as possible when they see the enemy. I want to reverse the spawn point of Special force
> and rebel in this game play, I want the Special Force to spawn using location of Rebel and vice versa. That means, the Special Force must escort
> the hostage to the hostage rescue zone. The rebel must be spawned randomly (use spawn point file) near the hostage rescue zone, some of them will
> move to the hostage rescue zone to prevent special force from rescuing the hostage, some of them will go and hunt the special force and the
> rescuing hostage."

Later: "so many times I saw the enemy (Rebel or Special Force) were hard to kill, it was nearly impossible. Check why".

## Goal

1. **Bots react at once.** A bot that sees an enemy shoots as soon as its difficulty's reaction and turn allow; no rule silently holds its fire
   (the fire-mode switch, the long pause after a burst while moving, a shared trace budget that blinds every bot, a guard walking back with the
   trigger released). These causes are general, so the fix applies to every game play with bots.
2. **Enemies die from a believable number of hits.** Body armour reduces a bullet's damage per weapon as in Counter-Strike (today every armoured
   hit is halved, so an armoured enemy needs about twice the hits), and the server's hit boxes are shown to sit on the drawn player model.
3. **Reversed spawns in a hostage round.** Special Force start where the Rebels started (beside the hostages) and must escort them to the rescue
   zone; the Rebels start at random points near the rescue zone, from a spawn point file.
4. **Rebel bots split** into zone holders, who defend the rescue zone, and hunters, who go out to ambush and hunt the Special Force escort and the
   hostage being rescued.
5. **Special Force bots escort** the hostages from where they start to the zone, with leaders, escorts ahead of them and flankers on other routes.

Why: the human finds hostage-rescue bots passive and enemies nearly unkillable; reversing the spawns turns the round into a real escort under
pressure.

## What exists today (facts from the proposal, for the developer to confirm)

- Expert reaction 0.12 s, turn 540 deg/s (`tf_bot::kDifficulty`); fire is withheld on top of it by: the fire-mode switch hold of up to 1.5 s
  (P15cf.4, C1), the burst pause of up to 1 s while moving (P15bb.3a, C2), a 600 traces/s budget shared first come first served (C3, to be
  measured), a Rebel guard walking back to its post without firing (C4), the hostage line-of-fire geometry (C5).
- Armour penetration is 1.0 for every weapon (P15bv.3 Q-PEN), so health takes half of every armoured hit; hard and expert bots always wear armour.
- Hostage rescue (P15cm, P15cq, H1-H80): Rebels spawn at `info_player_deathmatch` beside the hostages, Special Force at `info_player_start` beside
  the rescue zone; every Rebel bot guards a hostage group (H37, H64), hunters split off only during a rescue (H65, H78), Special Force bots attack
  by up to 3 routes to the hostages (H68). On the installed cs_ maps the hostages are 1-22 m from the T spawn and the zone 1-8 m from the CT spawn
  (90 m on cs_siege); the CSDM spawn files have 0-3 points within 15 m of a zone on most maps, and cs_militia_cz / cs_office_cz have none.

## Scope and assumptions

- **In:** the bot fire fixes (every game play), per-weapon armour penetration (every game play, single-player too: armour is a shared rule), a
  test-build hit-box overlay, the hostage-round spawn swap with Rebel spawn points near the zone and a tool to record them, Rebel holders and
  hunters, the Special Force escort, logs, self-tests, evidence, documents.
- **Multiplayer only** for everything that is about bots or the hostage round (bots exist only in multiplayer; the hostage round is multiplayer
  only, H3). The armour change applies in single-player and multiplayer alike.
- **Out:** the sustained-accuracy rule (K3, kept), bot crouching and shields (K4, K5), the weapon rules of a hostage round (H54-H56 kept), the
  round time and win rules (kept), a fix of misplaced hit boxes (a separate task, only if the overlay shows a mismatch), any engine change.
- **Process:** every task in its own git worktree; the human's checkout and `dist\x64` are never touched; evidence uses the test build with
  `TF_LOADOUT_DIR` set to a scratch folder; every PR gets a real-build smoke run.

## Constraints that affect the stack

- None new: game code only (PrimeXT fork), no engine change, no `tf_version.h` change, no wire-message change.
- The Rebel spawn files are our own data (coordinates), so they may be committed under `content/tactical-force/maps/`; no Valve content is
  committed.
- Navigation-node spawn points follow "waypoints always win" (`tf_nav_source::Choose`); `TestNavSourcePriority` keeps passing.

## Open questions (15 of 15 resolved)

Numbered as in the proposal, section 7. Each answer is also a hostage-rescue decision number (H81-H95) so that later documents can cite it; the
later decision wins over H1-H80.

- [x] **Q1 (H81) Swap scope:** only in hostage rounds on maps that have hostages? [yes; a map with no hostage keeps today's spawns]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q2 (H82) Ghost on cs_ maps:** the ghosts (Rebels) also start near the zone and Special Force at the hostages? [yes, same rule]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q3 (H83) `tf_mode hostage` on a non-cs_ map with hostages:** same swap? [yes]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q4 (H84) Spawn file:** (a) our own per-map Rebel spawn file `maps/<map>.hostage-spawns.cfg` recorded in game, then the CSDM points near the
  zone, then navigation nodes near the zone, then the CT spawn [default]; (b) only the CSDM file with a wider radius; (c) only the CT spawn points.
  - **Answer (human 2026-12-29):** default (a) approved.
- [x] **Q5 (H85) How near is "near the zone":** [within 25 m (flat, 3 m up or down) of a zone; at least 8 points per map]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q6 (H86) May a Rebel spawn inside the rescue zone?** [no]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q7 (H87) Split:** [half of the Rebel bots rounded up hold the zone (at least one per zone while bots last), the rest hunt; a single bot
  holds]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q8 (H88) Strays:** who takes a Lost or Escaping-alone hostage home? [hunters only; holders never leave the zone]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q9 (H89) Special Force roles:** one leader per hostage group, escorts ahead on the leader's route, the rest flank to the zone? [yes]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q10 (H90) Bot reaction fixes R1-R6:** every game play or only hostage rounds? [every game play]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q11 (H91) Weapons (H54-H56):** keep "Rebels: no rifles, Special Force: no frag"? [keep, decide after playing]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q12 (H92) Armour (K1):** per-weapon Counter-Strike armour penetration [default], or keep 1.0 and give hard / expert bots armour only 70 %
  of the time, or both?
  - **Answer (human 2026-12-29):** "I want the penetration like counter strike": per-weapon Counter-Strike armour penetration; the bots' armour
    chances are unchanged. This reverses P15bv.3 Q-PEN. For the TF-only guns (AR-10, Dragunov, MP7, Serbu, Colt Python, Beretta M9): "Take the
    nearest": each takes the ratio of its nearest Counter-Strike twin.
- [x] **Q13 (H93) Sustained accuracy while moving (K3):** [keep "recovery paused while moving"]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q14 (H94) Round time:** 5:00 stays for the escort? [yes]
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q15 (H95) Win rules:** unchanged (H25-H27, H60, H61)? [yes]
  - **Answer (human 2026-12-29):** default approved.

Also confirmed with these answers: the overrides of proposal section 6 (H29 reworded to "4 m round `info_player_start`", the team spawns of a
hostage round, H37 / H64 / H65 / H78 / H79 / H63 geometry / H68 / H49 / H52, P15cf.4 D4.4, P15bb.3a, P15bv.3 Q-PEN) and every existing test change
listed in proposal section 5.

## Addendum 2026-12-29: hostages follow their rescuer strictly (F28, task 45, decisions H96-H103)

Request (human 2026-12-29, verbatim): "I saw that the hostages didnt follow the special force member well. So now, I want them to follow
strictly to the one who rescued them." With it: "I only care about the final result. Do it" (run P15ct to the end on defaults). The architect
set the defaults below in `45. P15ct.7 Hostages follow their rescuer strictly/architecture-design.md`; they are recorded here as decisions
(the later decision wins over H1-H95). Multiplayer only (the hostage round, H3).

- [x] **H96 Who "the one who rescued it" is:** the Special Force member whose call made it follow. Strict follow lasts until it is rescued, he
  stops it (second Use), he dies, leaves or changes team (then Lost, H70-H72, unchanged).
  - **Decision:** architect default, under the human's "I only care about the final result" (2026-12-29).
- [x] **H97 No take-over while it follows its rescuer:** another Special Force member's call gets the new result `taken` (head shake, no lock);
  after the rescuer's stop any member may call it again; a Rebel still cannot take a Special Force-led hostage (H76). Overrides H18 / H20 for a
  following hostage.
  - **Decision:** architect default (2026-12-29).
- [x] **H98 No gunfight reaction while it follows its rescuer:** no neutral pause, no coward flight to cover (scared follow pose only); a
  hostage not following or led by a Rebel keeps H21 / H22; the call rules are unchanged; a flashbang still blinds it. Overrides H21 / H22 for a
  hostage that follows its Special Force rescuer.
  - **Decision:** architect default (2026-12-29).
- [x] **H99 It walks his path:** a trail of the rescuer's own positions (with his crouch, air, ladder and water state), straight cuts to a later
  trail point when clear, the hostage graph only where a hostage cannot walk the trail, then back on it. Overrides H23's "plan a route to the
  leader".
  - **Decision:** architect default (2026-12-29).
- [x] **H100 Distance and order:** single file on his trail in call order, the first 1.5 m behind him, each next 1.1 m further back; they stop
  at their place when he stops and move off when he moves. Overrides H23's 1.5-3 m band, and H43's tie-break and H51's turn queue between
  followers of the same rescuer.
  - **Decision:** architect default (2026-12-29).
- [x] **H101 Pace:** his speed (walk, run, crouch-walk; H69 kept), catch-up up to 1.15 x a man's run = 169.6 u/s (4.31 m/s) standing, 56.5 u/s
  crouched (from `tf_speed`, no CS number). Overrides H23's "walks up to 5 m, runs beyond".
  - **Decision:** architect default (2026-12-29).
- [x] **H102 Never stands stuck:** less than 16 u of progress in 1 s -> slide, then after 1 s the graph to a trail point 3 m further on, then
  after 3 s in all the hop toward him; a bot rescuer's turn-back (H50) is the last resort; no teleport, ever. Overrides P15cm.6b's 2.5 s grace
  for a strict follower.
  - **Decision:** architect default (2026-12-29).
- [x] **H103 Every led hostage moves this way** (H99-H102 also for a hostage a Rebel leads home); H97 and H98 apply only to a hostage that
  follows its Special Force rescuer.
  - **Decision:** architect default (2026-12-29).
- [x] **Confirmed:** the change of two existing test stages that follow from H97 / H98: `tf_test_hostage takeover` (expects `taken`, then a
  take-over only after the rescuer's stop) and `tf_test_hostage gunfight-neutral` (its leader becomes a Rebel bot, so it keeps pinning H21; the
  Special Force case moves to the new `strict-fight` stage).
  - **Answer (human 2026-12-29, follow-up answer 1):** "As long as the rescuer alive, hostage will follow him and ignore other rescuer":
    confirms H97 and the `takeover` change; the coordinator recorded `gunfight-neutral` as approved with it.

Accepted consequences of "strictly" (named, not asked): a rescuer who stands still or goes AFK keeps his hostages until he is killed or stops
them; a rescuer killed mid-escort hands them over (H104) or leaves them Lost (H70-H72); hostages never pick a new leader by themselves except
by the hand-over.

## Addendum 2026-12-29 (second): the human's follow-up answers 1-4 (decisions H104-H112)

Human's answers (2026-12-29, verbatim, relayed by the coordinator): "1. As long as the rescuer alive, hostage will follow him and ignore other
rescuer 2. Hostage will follow rescuer, the coward ones just run randomly when rescuer dies and there is no other special force member nearby
3. Special force will prioritize rescueing hostage and take them to the rescue zone 4. I dont see hostages run to the rescue zone when it is
safe, I want them to be more active". With the earlier "I only care about the final result. Do it", the architect's defaults below are recorded
as decisions (the later decision wins over H1-H103). Designs: task 45 section 2a (H104), task 46 `architecture-design.md` (H105-H109, new task
46, feature F29), task 43 section 4 (H110-H112). Multiplayer only (the hostage round, H3).

- [x] **H104 Hand-over when the rescuer dies (answer 2, task 45):** at his death (or leaving / team change) and for the next 2 s, a hostage that
  was following him follows the nearest other living Special Force member within 10 m of it with a line of sight from its eyes, at once, with no
  roll, whatever its trait; a member it refuses (H32) is skipped; handed-over followers join the end of his file in their old order; a hostage
  the rescuer had stopped is not handed over. Only when nobody qualifies is it Lost and acts by its trait: a coward runs randomly (H70), a
  neutral or brave takes cover (H71, H72). Overrides H70-H72 (they now apply only when no member qualifies) and the "never pick a new leader"
  consequence above.
  - **Decision:** architect default on the human's answer 2 (2026-12-29).
- [x] **H105 Reach by route, not by sight (answer 4, task 46):** a hostage runs to a rescue zone whose hostage route is at most 80 m (brave),
  50 m (neutral) or 30 m (coward); it does not need to see the zone. Overrides H73's 20 m / 10 m line-of-sight reach.
  - **Decision:** architect default on the human's answer 4 (2026-12-29).
- [x] **H106 Who may run:** a hostage that follows nobody and is Held or Lost (also cowering), not blinded, not stopped by its Special Force
  rescuer; a Going-home hostage may run once Held; not while a living Special Force member it sees is within 20 m. Overrides H73's "not
  cowering".
  - **Decision:** architect default (2026-12-29).
- [x] **H107 Safe:** (a) no shot, impact or blast within 15 m in the last 3 s (brave) / 5 s (neutral) / 8 s (coward); (b) no living Rebel seen
  (H9) in that window and none within 8 m (ghosts included); (c) no living Rebel within 10 m of any route point with a line of sight to it;
  (d) no living Rebel within 12 m of the zone with a line of sight to it. Server-side only, never sent to a client.
  - **Decision:** architect default (2026-12-29).
- [x] **H108 On the way:** checked every 0.5 s; a fight within 15 m of the hostage or the zone, a Rebel seen within 15 m, or (c) / (d)
  failing: a brave or neutral takes cover and runs on when safe again, a coward scatters (H74) and waits for its window; a Rebel's Use within
  2 m still leads it (H76), a Special Force call still takes it (strict follow, H96); rescued alone with no frag (H74); a Rebel who kills it is
  punished (P15cq.4). Extends H74.
  - **Decision:** architect default (2026-12-29).
- [x] **H109 Never at the round start:** no run in the first 10 s of Live.
  - **Decision:** architect default (2026-12-29).
- [x] **Changed tests for H105 (approved as a direct consequence of answer 4; flagged in the final report so the human can veto):**
  `TestSeesZone` is removed with the line-of-sight reach and replaced by `TestRunReach` and `TestMayRun`; the out-of-range step of
  `tf_test_hostage zonerun-<trait> [fight]` places the hostage beyond the new route reach (reach + 5 m, or `--` with the reason).
  - **Answer:** recorded as approved by the coordinator under the human's answer 4 (2026-12-29); the human may veto.
- [x] **H110 Rescue first (answer 3, task 43):** while a hostage needs rescue (alive, not rescued, not followed by a Special Force member) no
  Special Force bot hunts or roams after kills; two of every three spare bots are escorts (flankers = rest / 3); the flankers' push only clears
  the leader's way into the zone; the bots hunt only when no hostage needs rescue and none is led. Overrides the P15cq ordering where a bot with
  no hostage task hunted, and task 43's first split (rest / 2).
  - **Decision:** architect default on the human's answer 3 (2026-12-29).
- [x] **H111 A leader never leaves the lead to fight:** he shoots while walking his route, stops at most 2 s for an enemy within 15 m, never
  chases, never leaves his route by more than 3 m, never turns back for a kill or a dropped weapon; he waits or goes back only for a lagging
  hostage.
  - **Decision:** architect default (2026-12-29).
- [x] **H112 Re-fetch at once:** every 0.5 s each hostage that needs rescue gets one fetcher (the nearest escort or flanker of its group by
  route, else any Special Force bot without followers), who walks to it, calls it (normal rolls; to 2 m for a coward or a cowering one) and
  leads it; a hostage escaping alone gets the nearest escort as cover within 5 m, between it and the nearest known Rebel, who calls it only when
  a Rebel sees it; a hostage handed over by H104 needs no fetch.
  - **Decision:** architect default (2026-12-29).

## Addendum 2026-12-29 (third): generated Rebel spawn points (decision H113)

Human's requirement (2026-12-29, verbatim, relayed by the coordinator): "if the spawn point are very few near hostage rescue zone (to spawn
Rebel), during the map load, calculate and generate randomly, then update the spawn point for future use". The human asked only for the
result; the architect's defaults (task 41 `architecture-design.md`, ADDENDUM A) are recorded as the decision. Multiplayer only (H3).

- [x] **H113 Generated Rebel spawn points (task 41, F24):** when our spawn file and the CSDM points near a rescue zone give fewer than 8 Rebel
  points, the map load generates points near the zone (navigation nodes, waypoints always win, and random floor samples; each checked: a
  standing player fits, floor under it, no ledge, no liquid or hurt trigger, reachable, 96 u apart) up to 12, and saves them to
  `maps/<map>.hostage-spawns.cfg` in the game folder, marked generated; a later load reads that file and does not generate again; a generated
  file is regenerated when the map, the zones, the file version or the navigation availability changed; a hand-recorded file is never
  overwritten (completed in memory when short); `info_player_start` only when the generator cannot reach 8; under 50 ms; log `rebel=zone-gen`,
  `file-kind=` and one `TFHOSTAGE spawngen` line; a spawn file is committed only where the generated points look poor in screenshots (check
  cs_siege at least). Replaces the navigation-points source and the "commit a file for every cs_ map with fewer than 8 points" criterion.
  - **Decision:** architect default on the human's requirement (2026-12-29).

## Addendum 2026-12-30: hit boxes follow the drawn player pose (decision H114)

Task 40 (P15ct.2) showed with its hit-box overlay that the server traced a player's hit boxes in a different pose from the one his model is
drawn in (no gait layer, the wrong upper-body blend, no torso twist, the wrong time, a hull cache that ignores those inputs: legs up to 36 u
off while running, arms 7-26 u, head 1-9 u). The architect proposed a follow-up task; the human approved it 2026-12-30 (verbatim: "Ok,
approve"), with defaults and no questions (the complaint behind it: "enemies are nearly impossible to kill"). Design: task 47
`architecture-design.md`. Single-player and multiplayer, every game play.

- [x] **H114 Hit boxes = the drawn pose (task 47, F30):** a player's hit boxes are posed by the game with the client's own pose rule (sequence,
  gait layer, the 9-way upper-body blend, the torso twist, the cross-fades) at the time the shooter's client drew him (lag compensation of the
  whole pose, not only the origin); bots' shots, NPC shots and single-player use the current pose; the engine's hull cache (`r_studiocache`) is
  turned off at every map start and replaced by the game's own; drawn limbs outside the player's box can be hit; the CS shield box is dropped
  only on models whose last box is that shield box (terror, sas, vip as before; a zombie's back box is traced again); NPC hit boxes keep the
  engine pose; no engine change. No existing test changes; only if `tf_test_botaim ray` leaves its +-5 points is the bot aim calibration
  table (`ModelAccuracy`) re-measured, the approved hit shares stay; any other existing expectation that fails is a stop-and-report to the
  human. Overrides P15ct.2 R7 ("a fix is a separate task for the human to decide") and P15az.6 ("gamestate 1 for every player").
  - **Decision:** approved by the human 2026-12-30 on the architect's defaults.
- **Reported to the human, not changed:** `zombie.mdl` has every hit group 0 and no head box, so zombies take no headshots (gameplay balance;
  a separate decision for the human if he wants it).

## Approval

APPROVED by the human 2026-12-29 (answers above). Features F22-F27 in `features.md`, section P15ct; task folders 39-44.
Addendum 2026-12-29: F28 (task folder 45) on the human's "I only care about the final result. Do it"; decisions H96-H103 above; the
change of two existing test stages confirmed by the human's follow-up answer 1.
Second addendum 2026-12-29: the human's follow-up answers 1-4: H104 (task 45), F29 and task folder 46 (H105-H109), H110-H112 (task 43).
Third addendum 2026-12-29: H113 (task 41, F24), generated Rebel spawn points.
Addendum 2026-12-30: F30 (task folder 47) and H114, approved by the human ("Ok, approve").
Order: 39, 40, 41, 45, 46, 42, 43, 47, 44 (47 may run any time after 40).
