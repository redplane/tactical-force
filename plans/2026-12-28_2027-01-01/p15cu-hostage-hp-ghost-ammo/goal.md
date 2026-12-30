# P15cu: Hostage HP bar, Ghost without shield and one-hit knife, no Special Force snipers in Ghost, ammo bought by calibre (goal, product owner)

- **Status:** **APPROVED by the human 2026-12-30.** All 24 questions and the 6 sub-questions resolved. Last answer (verbatim): "7b. Agree, in
  addition, when the knife hits the shield, the hit shield sound must be emitted. For the rest, defaults are ok" (Q7a, Q7b, Q10a, Q11a, Q19a,
  Q21a take their defaults; 7b adds the shield-hit sound). Zombie headshots (asked separately) stay as now: no change. Features: `features.md`
  section P15cu (F31-F39); tasks 48-56.
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal in its own folder, like `zombie-nemesis-p15cs/`). Task id **P15cu** is free (not
  used in `plans/`, `CLAUDE.md`, the agent blocks or `TACTICAL_FORCE.md` at `tf-base-448`, checked 2026-12-30). Code facts below were read at
  `tf-base-448`.

## Request (human, 2026-12-30, verbatim)

> "In addition, when a hostage is controlled (used) by any one, he and his team members can see hostage HP bar. The hp bar will be visible in kill
> cam as well.
>
> Also, in ghost game play, I dont want ghosts to be able to use shield anymore, but they can equip kevlar or kevlar and helmet. They cannot one hit
> one kill like now, just take the knife damage as usual. So, ghosts must be more careful, try sneak attack as much as possible.
>
> In ghost mode, special force should not use sniper or semi auto sniper, they will utilize rifle, shotgun, sub machine gun as primary weapon
>
> Also, in the equipment, instead of using primary ammo, secondary ammo,.. Now, I want a list of ammo type, so player can equip, 1 point for all ammo
> type with quantity depends on type of ammo, for example: 10 for .338, 30 for 5.56, 30 for 9mm, 30 for .45 acp. About the rest, i want suggestion"

## Goal

Four independent changes, each shippable on its own:

1. **Hostage HP bar (F-A):** while a hostage is led by someone, that player and his team see how hurt it is (a health bar), live and in the kill
   cam, so an escort knows when to protect it and the guards know when theirs is in danger.
2. **Ghost rebalance (F-B):** ghosts lose the shield and the one-hit knife but may wear armour; a ghost's knife does 1.5 x damage from behind
   (Q10); Special Force may now carry the shield (Q7); ghost bots sneak, attack from behind, use the flashbang to flank and play the map's
   mission first (Q11).
3. **Ghost Special Force weapons (F-C):** in a Ghost match the Special Force fight with rifles, shotguns and sub machine guns (and the shield,
   Q7), never a sniper or marksman rifle (AWP, Scout, AR-10, Dragunov, AUG A3; Q13), so a ghost cannot be picked off at long range through a scope.
4. **Ammo by calibre (F-D):** the Equipment tab sells ammunition as a list of ammo types (1 point per pack, the pack size set per type) instead of
   "extra magazines for the Primary / Secondary".

## Decisions this overrides (the later decision wins)

| Part | Overrides | What changes |
|---|---|---|
| F-A | P15ca.20 "no tag in the kill cam" (for hostages only); nothing in H1-H113 is reversed | a new bar; hostages had no health display |
| F-B | **P15cf.6** (ghost may carry a shield on de_ / cs_; ghost has no armour, Armor slot cleared), **P15cg.4** (Special Force never carry a shield in a Ghost match), **P15cg.7** (a ghost's knife kills at once, `kOneHitDamage`), **P15cj.1** "70 % of ghost bots carry the shield" and the shield approach styles Back / Front, parts of **P15cf.10** (ghost bot targets and approach) | ghosts: no shield, keep the Armor slot, knife damage x 1.5 from behind; Special Force may carry the shield again (Q7) |
| F-C | P15cf.6 / P15cg.4 (Special Force kept every Primary but the shield) | Special Force lose the AWP, Scout, AR-10, Dragunov and AUG A3 in a Ghost match, as loadout and pick-up |
| F-D | **P15cr.3** (extra magazines per Primary / Secondary, priced by gun kind: pistol 1, SMG 2, rifle 3, marksman 3, sniper 4, shotgun 2, Serbu 1; profile keys `primaryMags` / `secondaryMags`; wire v4) | ammo packs per calibre, 1 point each. The free spare magazines at spawn (P15cr.2) are kept unless the human says otherwise (Q16) |

## What exists today (facts from the code at tf-base-448, for the architect to confirm)

- **Hostage:** one control state per hostage (`tf_hostage_control`: Held, Going home, Led by a Rebel, Led by Special Force, Lost, Escaping alone,
  Rescued, Dead); 100 HP for every trait (so health says nothing about the trait). `TFHostage` carries only counts and kill-feed rows; the minimap
  shows a hostage to the controlling team only (P15cq.7). The kill cam replays the hostages the killer could see (P15cq.8, model / pose only, no
  health), with two team streams already (`chunks` / `chunksTeam`). Teammates already get a name tag with health and armour bars (P15ca.20,
  `TFTags`: health % only to teammates, drawn only when visible, within 52 m, never in the kill cam, scope or flash).
- **Ghost:** `tf_ghost_rules::FilterLoadout` keeps Melee, Flash and a shield Primary (not on as_), clears Secondary, Explosive, other Primaries and
  the **Armor** slot; Rebel bots get no armour (`GiveBotArmour`, ghost branch). The knife one-hit kill is `MeleeOneHitKills` / `MeleeHitDamage`
  (`kOneHitDamage` 1000, slash and stab alike, Rebel on Special Force only). Without it the knife does slash **35**, stab **up to 80** (by charge),
  a bot against a human **+20 %** (42 / 96), armour lets **90 %** of melee through; there is **no back-stab bonus** in our knife. So a Special Force
  player at 100 HP with armour dies to a full stab plus one slash (72 + 31.5), a bot ghost's full stab alone does 86. Armour has no speed effect.
  Ghost bots already attack from behind and flee when they cannot win (P15cf.10), charge flashed enemies (P15cl.4) and group-rush (P15cl.5).
- **Weapon classes (registry):** Sniper rifle = **AWP, Scout, AR-10, Dragunov**; Marksman rifle = **AUG A3** (full auto, 650-750 RPM, scoped);
  Rifle = AK-47, FAMAS G2, Galil, M4A1, SG 552; SMG = MAC-10, MP5, MP7, P90, UMP-45; Shotgun = M3, XM1014. The hostage round already bans
  classes per team at spawn and on pick-up (`tf_hostage_ban`), the pattern F-C would reuse.
- **Magazines:** P15cr.2 gives a human spare magazines at spawn (rifle / marksman / sniper 2, SMG 3, pistol 5, Primary shotgun 3 tubes, Serbu 5
  tubes), summed per ammo type = his carry limit for the life; P15cr.3 sells extra magazines per slot. Bots keep the full reserve and buy nothing.

## Ammo types our guns use (from `tf_ammo.cpp` and each weapon header) and the proposed pack (Q18)

Rule behind the proposal: **1 pack = one magazine of the rifle / SMG / sniper that uses the calibre** (the human's anchors .338 = 10, 5.56 = 30,
9 mm = 30, .45 ACP = 30 all fit it), and **two magazines (two cylinders) for a calibre only pistols use**, since the 9 mm and .45 anchors already
give a pistol 1.5 to 2.5 magazines a point.

| Ammo type | Guns (magazine) | Proposed pack (rounds / 1 point) | What one pack is | Old P15cr.3 price for the same |
|---|---|---|---|---|
| .338 Lapua Magnum | AWP (10) | **10** (human) | 1 AWP magazine | 4 points |
| 7.62 NATO | Scout (10), Dragunov (10) | **10** | 1 magazine | 4 points |
| 5.56 NATO | M4A1, FAMAS G2, SG 552, AUG A3, AR-10 (30), Galil (35) | **30** (human) | 1 magazine (6/7 of a Galil one) | 3 points |
| 7.62x39 mm | AK-47 (30) | **30** | 1 magazine | 3 points |
| 9x19 mm | MP5, TMP (30), Glock 18 (20), Beretta M9 (15) | **30** (human) | 1 MP5 / TMP, 1.5 Glock, 2 M9 magazines | 2 (SMG) / 1 per pistol magazine |
| .45 ACP | MAC-10 (30), UMP-45 (25), HK USP (12) | **30** (human) | 1 MAC-10, 1.2 UMP, 2.5 USP magazines | 2 (SMG) / 1 per pistol magazine |
| 4.6x30 mm | MP7 (30) | **30** | 1 magazine | 2 points |
| 5.7x28 mm | P90 (50), Five-seveN (20) | **30** (human Q18; proposed 50) | 3/5 of a P90, 1.5 Five-seveN magazines | 2 (SMG) / 1 per pistol magazine |
| .357 SIG | P228 (13) | **26** | 2 magazines | 2 points |
| .50 AE | Desert Eagle (7) | **14** | 2 magazines | 2 points |
| .357 Magnum | Colt Python (6) | **12** | 2 cylinders | 2 points |
| 12-gauge | M3 (8), XM1014 (7), Serbu (3) | **8** | 1 M3 tube, 1.1 XM1014, 2.7 Serbu tubes | 2 (M3 / XM1014) / 1 per Serbu tube |

Note for the human: with 1 point per pack, ammunition becomes 2 to 4 times cheaper than P15cr.3 (a rifle magazine was 3 points, an AWP magazine
4). That follows from "1 point for all ammo type"; the pack sizes above are the only lever left to balance it.

## Scope and assumptions

- **In:** the four parts above; bots where a part touches them; logs, self-tests (test build) and evidence as usual, a real-build smoke run per PR;
  `CLAUDE.md`, the agent blocks and `TACTICAL_FORCE.md` updated at the end.
- **Multiplayer only:** F-A (hostage rounds are MP only, H3), F-B and F-C (Ghost is MP only). **F-D applies to single-player and multiplayer alike**
  (the loadout is the same in both, SP/MP parity).
- **Out (proposed):** a health display for hostages that nobody leads; new
  weapons or ammo types; changes to the free spare magazines at spawn (unless Q16 says so); changes to bot ammunition; changes to the Zombie,
  Survivor and Nemesis rules beyond what F-D implies.

## Constraints that affect the stack

- Anti-wallhack: a hostage's health must reach only the clients the rule allows, and never say anything about its characteristic (trait). Nothing
  new may be sent about a hidden entity beyond what the team already knows (P13q, P15cq.7).
- F-D changes the saved profile (`loadouts.json`) and the loadout wire; old profiles must still load. `game_shared/tf_version.h` is not changed
  unless the human says so (Q22).
- Every gameplay rule of F-D is the same in single-player and multiplayer.

## Open questions (24 of 24 resolved, 6 of 6 sub-questions resolved)

Each question has a recommended default; answer by number. Hostage answers are also decisions **H115+** (H114 is taken by P15ct.9, hit boxes):
Q1 = H115, Q2 = H116, Q3 = H117, Q4 = H118, Q5 = H119, Q6 = H120. The human's answers of 2026-12-30 were relayed by the coordinator, verbatim
per number.

### A. Hostage HP bar (F-A)

- [x] **Q1 (H115). Which hostages count as "controlled (used)".** Only a hostage **led** by a living player: Led by a Rebel, Led by Special Force
  (also the strict follow and the H104 hand-over). Not Held, Going home, Lost, Escaping alone or cowering.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q2 (H116). Who sees the bar.** The leader and every member of his team, alive, dead or spectating on that team; a team-less spectator sees
  every led hostage's bar; never the other team; bots receive nothing; the health is sent only to those clients.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q3 (H117). Where and how it looks.** Above the hostage's head in the teammate tag's look (P15ca.20): one health bar, 64 px, 1 px black
  outline, no armour bar, no name, filled pale yellow (the hostage's minimap colour); drawn under the name-tag rules (in the packet, a clear line
  of sight, within 52 m, not in a scope or a flash white-out, not with the HUD hidden). Nothing on the HUD panel.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q4 (H118). When control ends or changes.** The bar goes at once when the hostage is stopped, rescued, killed (no bar on a body) or becomes
  Lost / Escaping alone; a take-over by the other team moves the bar to the new leader's team in the same moment.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q5 (H119). The kill cam.** In the personal and the final kill cam a replayed hostage (only those the killer could see, P15cq.8) shows the
  bar with its health at that moment when at that moment it was led by a member of the **watcher's** team.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q6 (H120). Single-player.** Nothing (single-player has no hostages, H3).
  - **Answer (human 2026-12-30):** "Correct" (default).

### B. Ghost (F-B)

- [x] **Q7. No shield for ghosts.** No ghost, human or bot, spawns with, picks up or is given a shield, on any map; a ghost profile's shield is
  cleared at spawn (no refund, no message); the 70 % ghost-bot shield and the Back / Front shield approach styles (P15cj.1) are removed; the
  flashbang part of P15cj.1 and the concussion immunity stay.
  - **Answer (human 2026-12-30):** "Now, special force can carry shield". So: ghosts never have a shield, and **Special Force may carry the
    shield again in a Ghost match** (P15cg.4 reversed): from the loadout, a pick-up or an armoury, as in every other game play (the as_ VIP ban
    of P15ba.4 still applies on as_ maps). Two follow-ups below.
- [x] **Q7a (new). Special Force bots and the shield.**
  - *Default:* Special Force bots do **not** carry a shield (the general bot rule `BotMayCarry` false, as in every game play but the old ghost
    bots); only Special Force humans can. *Alternative:* a share of Special Force bots carries one in a Ghost match (that needs new bot shield
    fighting, which no Special Force bot has today).
  - **Answer (human 2026-12-30):** default (Special Force bots carry no shield; only humans).
- [x] **Q7b (new). The shield against a ghost's knife.**
  - *Today's shield rule (P15az.6) gives:* the shield stops 80 damage of a knife hit whose line crosses it, in hand (the front) **and on the back**
    (a Special Force player holding his pistol with the shield on his back is covered from behind). A knife hit is at most 80 (x 1.5 from
    behind = 120 for a stab, 52 for a slash, Q10), so in hand the front is immune to the knife, and on the back only a full stab from behind
    gets through (40 points).
  - *Default:* keep the shield rule as it is (a shield on the back covers the back); ghost bots go for the uncovered side (the back of a shield
    in hand, the front of a shield on the back) or pick another target. *Alternative:* a shield on the back does not stop a knife (it still
    stops bullets).
  - **Answer (human 2026-12-30):** "Agree, in addition, when the knife hits the shield, the hit shield sound must be emitted" (default kept; and **every knife hit the shield
    stops or reduces, in hand or on the back, plays the shield-hit sound at the contact point, in every game play, single-player and multiplayer**).
- [x] **Q8. Ghost armour.** A ghost keeps the Kevlar (2 points) or Kevlar + Helmet (3 points) of his loadout, on every Ghost map; same armour model
  as everybody; no effect on speed, opacity, shadow or sound.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q9. Ghost bots and armour.** The ordinary bot rule (P15bv.2): hard and expert always, easy and normal 70 %, kind rolled.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q10. Knife damage of a ghost.** The plain knife (slash 35, stab up to 80, a bot against a human +20 %, armour takes 10 %); the one-hit kill
  of P15cg.7 is removed.
  - **Answer (human 2026-12-30):** "The damage will be multiplied by 1.5 while attacking from behind". So a knife hit from behind does **x 1.5**
    (slash 35 -> 52.5, a full stab 80 -> 120; a bot against a human also +20 %: 63 / 144); through armour (90 %) a full stab from behind does
    108 and kills a 100 HP player, a slash from behind does 47. Follow-up below.
- [x] **Q10a (new). What "from behind" is, and whose knife.**
  - *Default:* "from behind" = the attacker's eye is in the victim's **rear 90 degree arc** (within 45 degrees of straight behind his body's
    facing, measured flat, height ignored), checked at the moment the hit lands; slash and stab alike; x 1.5 before the bot bonus and the
    armour. It applies **only to a ghost's knife on a Special Force player in a Ghost match** (the request is about ghosts); every other knife
    and game play is unchanged. *Alternatives:* a wider rear arc (120 degrees); or every knife in every game play (players, bots and zombies,
    the Nemesis hand too).
  - **Answer (human 2026-12-30):** default (rear 90 degree arc, a ghost's knife on Special Force in a Ghost match only).
- [x] **Q11. Ghost bots: careful, sneaky, mission first.**
  - **Answer (human 2026-12-30):** "They will prefer attacking from behind, they prefer moving sneaky, for now, what I saw was even there are
    several special force member, ghosts always ran straight to them, that will made them be killed. In cs_ map, I didnt see Ghost used
    flashbang to flank the position. They will prioritize the mission like killing VIP in as_ map, placing bomb in de_ map, kill rescueing
    hostages or special forces in cs_ map. For other maps which dont have missions, they focus on ambushing and killing special force members".
  - *Folded into the goal (ghost bots, F-B):* (1) they approach a target from behind (around his back, out of his view) and prefer moving still /
    slow and unseen; (2) they **never run straight at a group**: no approach while two or more Special Force players can see the way in; they
    wait, flank or pick a lone target; (3) they use the flashbang to flank a held position on every map (cs_ included), then go in from the side
    or back; (4) **mission first:** as_ the VIP, de_ planting the bomb, cs_ the Special Force players escorting hostages (Q11a), then any
    Special Force player; a map with no mission (no bomb site, no VIP, no hostages): ambush and kill Special Force players. Special Force bots are
    unchanged.
- [x] **Q11a (new). "Kill rescuing hostages" on cs_ maps.**
  - *Default:* ghost bots hunt the **Special Force player who leads hostages** first, and knife the led hostage itself only where the
    Rebel hunter rule already allows it (P15cq.9 `HunterPick`: the last living hostage with none rescued, or a hostage within 5 m of a zone while
    the leader cannot be reached); they never hurt a hostage that Special Force does not lead (that is punished, H58). *Alternative:* ghosts go
    for the led hostages first (killing a hostage while Special Force leads it is not punished and, if it is the last, wins the round for the
    Rebels, H60).
  - **Answer (human 2026-12-30):** default (hunt the escort leader first; a led hostage only under the `HunterPick` rule).
- [x] **Q12. Ghosts on a hostage map (cs_).** Asked by the human: "What rules ?". Explanation:
  - On a cs_ map with hostages a Ghost match is also a hostage round (H45): the ghosts are the Rebels who hold the hostages, Special Force try to
    rescue them. The question was whether the new ghost rules (no shield, armour allowed, knife x 1.5 from behind, the new bot behaviour) apply
    there too without changing any hostage rule. The hostage rules that then also bind a ghost: a ghost's weapons stay the ghost kit (the
    hostage weapon list H54 does not add guns to him); a ghost can lead a hostage home with Use within 2 m like any Rebel (H75-H77); a ghost who
    kills a hostage that Special Force does not lead is punished next round and that loses the round if it was the last one (H58, H25-H27); the
    hostage HP bar (Q1-Q5) works for ghosts as for any Rebel; Special Force carry no frag grenade (H55) and now also no sniper rifle (Q13).
  - *Default:* yes, every rule above holds on cs_ hostage maps, and no hostage rule changes for ghosts.
  - **Answer (human 2026-12-30):** "Yes" (default: every hostage rule binds a ghost on a cs_ hostage map; no hostage rule changes).
- [x] **Q13. Special Force weapons banned in a Ghost match.** AWP, Scout, AR-10, Dragunov and the AUG A3; Special Force keep rifles (AK-47, FAMAS
  G2, Galil, M4A1, SG 552), shotguns (M3, XM1014), SMGs (MAC-10, MP5, MP7, P90, UMP-45) and, now, the shield (Q7).
  - **Answer (human 2026-12-30):** "Yes, sniper rifles are bad choices in ghost gameplay" (default, the AUG A3 banned too).
- [x] **Q14. Loadout and pick-up, humans and bots.** A banned Primary is cleared at spawn (no refund); no Special Force player (human, bot, the
  VIP) picks one up or is given one; bots never choose one; every Ghost map; ghosts unchanged.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q15. Telling the player.** One chat note at spawn, to him only, once per map ("Sniper rifles are not allowed for Special Force in Ghost").
  - **Answer (human 2026-12-30):** "Correct" (default).

### D. Ammo bought by calibre (F-D)

- [x] **Q16. What the list replaces.** Only the "Primary magazines" / "Secondary magazines" cards (P15cr.3); the free spare magazines at spawn
  (P15cr.2) stay.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q17. Price and amount.** 1 point per pack; several packs of a type ("-" / "+"); no cap but the 10-point budget; grenades and armour stay
  separate.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q18. Pack sizes.** .338 10, 7.62 NATO 10, 5.56 30, 7.62x39 30, 9 mm 30, .45 ACP 30, 4.6x30 30, .357 SIG 26, .50 AE 14, .357 Magnum 12,
  12-gauge 8, and 5.7x28 **30**.
  - **Answer (human 2026-12-30):** "For .57x28, 1 point can only buy 30, not 50"; the other sizes as proposed (the table above is updated).
- [x] **Q19. Which ammo types the list shows.** Asked by the human: "Explain to me". Explanation:
  - The Equipment tab gets one row per ammo type. Two ways to choose the rows:
    - **(Default) only the ammo of your own guns.** With an M4A1 and an HK USP you see two rows, "5.56 NATO" and ".45 ACP". Guns that share an ammo
      type share one row (MP5 + Glock 18: one "9 mm" row; M3 + Serbu: one "12-gauge" row). With only a knife or a shield you see none. If you
      swap the M4A1 for an AK-47, the 5.56 packs you bought go away (their points come back) and a "7.62x39" row appears.
    - **(Alternative) all 12 ammo types, always.** You could also buy, say, 7.62x39 packs without an AK-47, to have ammunition ready for an
      AK-47 you hope to pick up from the floor later; the points are wasted if you never find one.
  - **Answer (human 2026-12-30):** "No, 5.56 Nato is still there, so Ak47 cannot use them. Treat the ammo box is a separate item, so only
    display a small warning text in ammo box like: (No gun compatible) if both secondary and primary cannot use that ammo". So: **an ammo pack
    is a separate item of the loadout**, kept whatever the guns; changing or removing a gun never drops a pack or gives points back; a pack's
    card shows a small warning **"(No gun compatible)"** when neither the Primary nor the Secondary of the loadout uses that ammo type.
- [x] **Q19a (new). Which rows the list shows.**
  - *Default:* **all 12 ammo types, always** (packs can be bought without a matching gun, Q19); the types used by the loadout's Primary and
    Secondary first, the rest after them in the order of the ammo table; a type with packs and no matching gun shows "(No gun compatible)"; a type
    with no packs and no matching gun shows the warning too. *Alternative:* only the loadout's ammo types plus every type that already has packs.
  - **Answer (human 2026-12-30):** default (all 12 types, the loadout's types first, the warning on the rest).
- [x] **Q20. Carry limit.** Asked by the human: "Explain to me". Explanation:
  - Since P15cr.2 every human has a most-he-can-carry for each ammo type, for the whole life: today it is the free spare magazines (an M4A1: 2
    magazines = 60 rounds of 5.56). An ammo box or a gun on the floor only fills him up to that number, never above.
  - *Default:* what he buys raises that number. An M4A1 with 3 packs of 5.56: 60 free + 90 bought = he spawns with 150 spare rounds and can
    carry 150 (picking up ammunition refills him to 150, never more). Picking up a gun of an ammo type he did not start with still raises the
    number by that gun's free spare magazines (today's rule). *Alternative:* bought rounds are given at spawn but the limit stays at the free
    spare magazines, so once he has shot below it he can never refill above it (bought ammunition is a one-time extra).
  - **Answer (human 2026-12-30):** "Correct" (default: bought rounds raise the carry limit).
- [x] **Q21. A gun removed at spawn by a rule** (fy_ / aim_ melee only, the hostage weapon rules, the as_ ban, the Ghost rules).
  - *Default:* the packs of an ammo type that no remaining gun uses are lost for that life (no points back, as today for the removed gun
    itself); packs still count when another gun of his loadout uses that ammo type (an MP5 removed, the Glock 18 kept: the 9 mm packs stay).
  - **Answer (human 2026-12-30):** "No, they wont, the ammo still with player, when they pick up a weapon that can use the ammo, beside the
    backpack ammo goes with weapon, they can see the additional ammo that they bring to the game". So: **packs are never lost.** A player spawns
    with every bought pack even when no gun of his uses it (no matching gun in the loadout, or the gun removed by a rule) and carries it for the
    life; when he picks up a gun of that ammo type, the pack rounds become that gun's reserve **on top of** the ammo that came with the picked-up
    gun, and the HUD ammo panel shows the total.
  - *How this fits Q20 and the P15cr.2 pick-up raise (folded into the goal):* a type's carry limit = the free spare magazines of his loadout's
    guns of that type + his bought rounds of that type (a type with no gun: only the bought rounds, all carried from the spawn). Picking up the
    first gun of a type his loadout did not give still raises that limit by the gun's own free spare magazines (P15cr.2, once per weapon class),
    so the gun's own ammo comes in on top of the packs. Example: no AK-47 in the loadout, 2 packs of 7.62x39 = 60 rounds carried; he picks up an
    AK-47 (30 in the magazine) from a body that also carried 60 spare: limit 60 + 60 = 120, reserve 60 + 60 = 120, total 150 with the magazine.
- [x] **Q21a (new). Pack ammo when the player dies.**
  - *Default:* as today for any ammunition: the gun he drops at death carries his reserve of its own ammo type (pack rounds included); ammunition
    of a type no gun of his uses is not dropped (no loose ammo box is left on the floor). *Alternative:* the unused pack ammunition is dropped
    as an ammo box anybody can pick up.
  - **Answer (human 2026-12-30):** default (the dropped gun carries its own type's reserve, pack rounds included; no loose ammo box for unused types).
- [x] **Q22. Saved profiles and older clients.** Asked by the human: "Explain to me". Explanation:
  - Players' loadouts saved today hold "extra magazines" (for example "AK-47 + 1 extra magazine", which cost 3 points). That way of buying goes
    away, so those saved loadouts must be turned into the new packs.
  - *Default:* each saved extra magazine becomes enough packs of that gun's ammo to give at least the same rounds (1 AK-47 magazine = 30 rounds
    = 1 pack of 7.62x39, now 1 point instead of 3; 2 USP magazines = 24 rounds = 1 pack of .45 ACP). The new way is always cheaper, so a saved
    loadout never goes over its 10 points; nobody has to redo his loadouts. A game client that still has the old menu can still join and play
    with its extra magazines (the server converts them the same way), and the game's version number does not change. *Alternative:* saved extra
    magazines are simply dropped (set to 0) and players buy packs again.
  - **Answer (human 2026-12-30):** "Correct" (default: old extra magazines become packs with at least the same rounds; old clients still play;
    no version change).
- [x] **Q23. Bots, Survivor and Nemesis.** Bots unchanged; the Survivor round's unlimited reserve and the Nemesis round's normal reserve apply
  as today.
  - **Answer (human 2026-12-30):** "Correct" (default).
- [x] **Q24. What the menu shows.** One card per ammo type ("5.56 NATO - 30 rounds - 1 point", "-" / "+", "Packs: N"); the Primary / Secondary
  rows read "M4A1 - 2 spare magazines + 60 rounds"; pre-join only. (Q19: a card also shows "(No gun compatible)" when needed.)
  - **Answer (human 2026-12-30):** "Correct" (default).
