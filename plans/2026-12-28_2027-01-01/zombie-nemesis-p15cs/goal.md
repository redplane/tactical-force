# P15cs: Zombie Nemesis, a third kind of Zombie round (goal, product owner)

- **Status:** APPROVED by the human 2026-12-29 (20 of 20 questions resolved). Human's answer (relayed by the coordinator), verbatim: "Q16. No
  unlimited spare ammo. About the gravity, only change to 0.8 when nemesis uses skill, otherwise, it will be normal. About the rest, I approve".
  Q16 takes the alternative, Q11 is changed, every other default is approved.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal lives in its own folder, like `zombie-survivor-p15cr/`). Task id **P15cs** is free
  (not used in `plans/`, `CLAUDE.md` or `TACTICAL_FORCE.md` on 2026-12-29).

## Request (human, 2026-12-29, verbatim)

> "I want a sub gameplay in zombie mode which called Nemesis.
> After the count down, a nemesis (super zombie) will be chosen to a player, this nemesis will have 10000 HP, recover 75% HP (unlike zombie), it
> has zombie speed and lighter gravity (0.8).
> Nemesis can know human position on mini map,
> Nemesis will not infect human, it will kill human instead.
> Same as zombie, depends on the number of player, a number of nemesis will be chosen"

## Goal

A third kind of Zombie round, **Nemesis**, next to Classic (infection) and Survivor (P15cr). At the end of the countdown a few players (as many as
the first zombies of a Classic round) become **nemeses**: super zombies with 10000 health, the zombie's speed, lighter gravity (0.8), healing up to
75 % of their health, and a minimap that shows them where every living human is. Everybody else stays human. A nemesis does not infect: his hits
kill humans. The host (Create Server) and the players (end-of-match vote) can choose it like Classic and Survivor, and Mix can roll it.

Why: a "boss" round, few very strong hunters who always know where the humans are against a team of humans who must hold together and focus fire,
which plays differently from both the infection round and the Survivor round.

## What exists today (facts from the code, for the architect to confirm)

- **Zombie types (P15cr.5):** `tf_zombie_type::ZombieType` = Classic, Survivor, Mix; a round `RoundKind` = Classic or Survivor; Mix rolls 50 / 50
  each round (`RoundKindFor`), announced in the countdown ("Classic round" / "Survivor round"). Host cvar `tf_zombie_type`, Create Server row
  "Zombie type" (only for Zombie), the vote's kind row under the Zombie tile (a Zombie voter with no kind counts Mix), one-shot
  `tf_zombie_type_vote`, server list "Zombie (Survivor)" (key `sv_tf_zombie_type`).
- **Countdown and pick:** 20 s countdown; first-zombie count (`FirstZombieCount`) 1 for 2-8 living players, 2 for 9-15, 3 for 16-29, 4 from 30,
  preferring players not picked last round; fewer than 2 living players: "Waiting for players". Late joiners spectate until the next round.
- **Zombie class row** (`tf_zombie_class`): health 2500 (+1000 per other player for a first zombie, at most 8000), run 250 u/s, walk 68.75,
  crouch +10 % (silent), the hand = the knife with a zombie hand model (slash 35, stab up to 80; armour takes 10 % of melee), the sprint skill
  (275 u/s, 10 s, 20 s cooldown, free since P15cr.1, screen widening effect), healing 300 HP every 3 s while still, not attacking and unhurt for
  3 s, up to `HealCap` = 50 % of the start health; red blink for humans below 20 %. A new class is "one row plus its skill handler".
- **Knockback on zombies (P15cp.4):** a shove of 4.5 m/s (bullet, knife at 30 damage) / 6.0 m/s (explosion at 100), at most one per 0.75 s, with a
  0.25 s stagger; none during a climb.
- **Survivor round (P15cr.4):** everybody but the survivors becomes a zombie; a zombie's hand damages like the knife; a dead player waits for the
  next round; survivors have unlimited spare ammunition (physics key `tfsv`); humans never carry the shield in a Zombie match.
- **Minimap and anti-wallhack:** an enemy is shown on the minimap only as a heard shooter within 25 m (frozen 3 s); the server never sends a model
  a human client cannot see (bots exempt). No player today sees enemies' live positions on the radar.
- **Gravity:** no per-player gravity is used by Tactical Force today (the engine supports one per entity).
- **Zombie bots** (P15ci.6, P15cp): rush and swarm, climb to high ground, go for lone humans; human bots retreat and focus fire.

## Scope and assumptions

- **In:** the Nemesis round kind and its type in Create Server, the vote, the server list and Mix; the nemesis (health, healing, speed, gravity,
  minimap, the killing hand); the humans' side of the round; bots on both sides; logs, self-tests and evidence as usual (test build, real-build
  smoke run).
- **Multiplayer only**, like every Zombie round (single-player has no Zombie mode).
- **Out (proposed):** changes to the Classic and Survivor rounds; new weapons; a nemesis-only weapon (CS Online's rocket launcher etc.); a
  bigger loadout; changes to other game plays.
- **Process:** every task in its own git worktree; the human's checkout and `dist\x64` are never touched.

## Constraints that affect the stack

- The new type and round kind must reach every client, the menu DLL (Create Server, vote) and the server list like Classic / Survivor do, without
  changing `tf_version.h` unless the human says so.
- The nemesis minimap is a **deliberate, human-named exception** to the anti-wallhack radar rule (only for nemesis players); every other client's
  messages must stay as today.
- Any nemesis model or sound is third-party: dev install only through `scripts\import-dev-assets.bat`, never committed.

## Open questions (20 of 20 resolved)

Each question has a proposed default; answering "approve all" accepts every default. Answer by number.

### A. Choosing Nemesis

- [x] **Q1. Nemesis as a fourth Zombie type.**
  - *Proposed default:* yes: **Classic / Survivor / Nemesis / Mix** in `tf_zombie_type`, the Create Server "Zombie type" row, the vote's kind
    row under the Zombie tile and the server list ("Zombie (Nemesis)"). The default type stays Classic.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q2. What Mix does now.**
  - *Proposed default:* each round Classic, Survivor or Nemesis at random, **one third each**, independently every round, announced during the
    countdown ("Nemesis round"). A Zombie voter with no kind still counts Mix.
  - **Answer (human 2026-12-29):** default approved.

### B. The round

- [x] **Q3. Everybody else.**
  - *Proposed default:* at the end of the countdown the nemeses are picked and **everybody else stays human** (no ordinary zombies in this round);
    it is nemeses against humans.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q4. How many nemeses, and who.**
  - *Proposed default:* the first-zombie table: **1 for 2-8 living players, 2 for 9-15, 3 for 16-29, 4 from 30**, random, preferring players who
    were not nemesis last round. Fewer than 2 living players: "Waiting for players".
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q5. A killed human.**
  - *Proposed default:* he **stays dead** (spectates) until the next round; he does not come back as a zombie or a nemesis. A killed nemesis
    also waits for the next round.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q6. Who wins.**
  - *Proposed default:* every human dead -> **Nemesis (Zombie side) wins** (`humans-killed`); every nemesis dead -> **Humans win**; the clock
    runs out with a human alive -> **Humans win**. Round time 3:00 like every Zombie round (the host's round time wins). A nemesis who
    disconnects counts as dead (no new pick). Same win sounds and pictures as Classic.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q7. What players see.**
  - *Proposed default:* countdown "Nemesis appears in N"; at the pick a centre text for 3 s, "You are the NEMESIS" to a nemesis and "The Nemesis
    has appeared" to the humans; scoreboard sides Human / Nemesis; the kill feed shows a nemesis kill with the zombie hand icon.
  - **Answer (human 2026-12-29):** default approved.

### C. The nemesis

- [x] **Q8. Health.**
  - *Proposed default:* **10000 HP fixed** for every nemesis, whatever the number of players or nemeses (no first-zombie bonus); no armour.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q9. "Recover 75 % HP".**
  - *Proposed default:* he heals **up to 75 % of his start health (7500)**, never above; the same conditions as a zombie (still, not attacking,
    unhurt for 3 s) and the same **300 HP every 3 s**; above 7500 he does not heal. The red low-health blink for humans below 20 % (2000) stays.
    (Alternative: a faster rate in proportion to his health, 1200 HP every 3 s.)
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q10. Speed and the skill.**
  - *Proposed default:* the Classic zombie's speeds: run **250 u/s**, walk 68.75 (silent), crouch +10 % (54 u/s, silent), and the same free
    **sprint skill** (275 u/s for 10 s, 20 s cooldown, the same screen effect).
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q11. Gravity 0.8.**
  - *Proposed default:* a living nemesis falls with **0.8 x the server gravity** (so he jumps about 25 % higher and lands later); everybody else,
    and a dead nemesis's body, keep normal gravity. Fall damage is computed as today from his landing speed (the lower gravity already makes it
    smaller).
  - **Answer (human 2026-12-29):** CHANGED: a nemesis has **normal gravity**; his gravity is **0.8 x the server gravity only while his sprint skill runs** (the 10 s of Q10) and returns to normal when it ends. Recorded details (proposed by the product owner on the coordinator's instruction): a switch in mid-air keeps his current velocity and only changes the gravity from that moment; death, the round end and a disconnect end the sprint and restore normal gravity at once; his body always falls with normal gravity; fall damage is computed as today from his landing speed.

- [x] **Q12. The minimap.**
  - *Proposed default:* a living nemesis sees **every living human on his minimap as a red marker at the human's real position, updated
    continuously** (as often as teammate markers), whatever the distance or the walls. Only the radar position is sent, never the human's model
    behind a wall (the anti-wallhack culling of models stays). Humans see a nemesis on their minimap only by the normal rules (he never shoots,
    so normally not at all). A dead nemesis, a spectator and the humans get nothing new.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q13. His hit on a human.**
  - *Proposed default:* the hand never infects; it does **double knife damage**: slash 70, stab up to 160 (armour takes 10 % of melee as
    usual), so two slashes or one full stab kill a 100 HP human. (Alternative: the knife's own damage, as a Survivor-round zombie.)
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q14. Knockback and stagger on him.**
  - *Proposed default:* the zombie shove at **half strength** (2.25 m/s bullet / knife, 3.0 m/s explosion, same scaling, same 0.75 s limit, none
    during a climb) and **no stagger**; a flashbang affects him like a Classic zombie.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q15. Look and sound.**
  - *Proposed default:* for now the **Classic zombie's player model, hand and sounds**, with his name tag and the scoreboard showing "Nemesis";
    a distinct nemesis model and sounds come later, when the human provides them (imported by `import-dev-assets.bat`, never committed).
  - **Answer (human 2026-12-29):** default approved.

### D. The humans

- [x] **Q16. Humans' loadout and ammunition.**
  - *Proposed default:* every human keeps his own loadout (no shield, as in every Zombie round) and has **unlimited spare ammunition like a
    Survivor** (the reserve never goes down; grenades are not unlimited), since the nemesis has 10000 HP. (Alternative: the normal spare
    magazines and carry limit of P15cr.2.)
  - **Answer (human 2026-12-29):** CHANGED to the alternative: **no unlimited spare ammunition**; humans have the normal spare magazines, bought magazines and carry limits of P15cr.2 / P15cr.3, and keep their own loadout without the shield.

### E. Bots

- [x] **Q17. Nemesis bots.**
  - *Proposed default:* a nemesis bot uses the zombie bot tactics (rush, climb, go for lone humans), knows every human's position (like his
    minimap), hunts the nearest reachable human, sprints whenever the skill is ready, and heals under the same rule.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q18. Human bots.**
  - *Proposed default:* the human-side bot tactics of a Zombie match (stay together, retreat, focus fire on the nemesis), no change.
  - **Answer (human 2026-12-29):** default approved.

- [x] **Q19. Bot chat.**
  - *Proposed default:* a nemesis bot uses the existing zombie taunts (no new lines); human bots chat as in a Zombie match.
  - **Answer (human 2026-12-29):** default approved.

### F. Everything else

- [x] **Q20. Anything not named stays as in a Classic round.**
  - *Proposed default:* yes: late joiners spectate until the next round, frags for kills as in Classic (a human who kills a nemesis gets the
    frag of a zombie kill), the weather, chat and vote rules unchanged; multiplayer only.
  - **Answer (human 2026-12-29):** default approved.

## Approval

APPROVED by the human 2026-12-29 ("About the rest, I approve"; Q11 and Q16 changed as recorded). The feature list (`../features.md`, section
P15cs, F16-F21) and the task folders 33-38 follow.
