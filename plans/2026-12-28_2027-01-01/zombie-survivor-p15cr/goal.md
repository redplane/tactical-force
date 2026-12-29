# P15cr: Zombie Survivor, zombie healing and skill changes, magazines in the loadout (goal, product owner)

- **Status:** APPROVED by the human 2026-12-29 (18 of 18 questions resolved). Human's answer (relayed by the coordinator): all 18 defaults
  approved, with one change to Q13: the points per extra magazine are rifle 3, marksman rifle 3, sniper rifle 4. The human: "Go ahead and I only
  care about the final result" (standing authorisation for this feature: the feature list and task division follow without another stop).
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal lives in its own folder, like `hostage-rescue-p15cq/`).

## Request (human, 2026-12-29, verbatim)

> "I want to have a new sub gameplay in zombie mode which is Survivor.
> The game play will be:
> - Each round, when the count down is over, randomly select some players to become human survivor, the human survivor will have unlimitted back
>   pack ammo. The rest will become zombies
> - The number of player become survivor will follow the same rule that picks the number of zombie in the current zombie game play
> - Zombie needs to kill all survivor to win the game (human survivor cannot be infected). Any player joins the game after the count down will
>   become spectator (same to the current zombie game play)
> - Also, in the current zombie game play, zombie can only recover up to 50% of its health (instead of full health), let say a zombie has HP 3000,
>   once the HP smaller than 1500, it can recover 300 HP and reach max at 1500.
> - Zombie skill will not cost HP anymore, I want the effect on the screen (FOV change, speed effect, ..) to show that zombie is speeding up. Once
>   the skill is over, it becomes normal.
> - In the game play vote screen, when players choose Zombie, there will be a menu to choose: Classic (class zombie game play), Survivor (Human
>   survivor gameplay) or Mix (mix all game play), the chance will be divided equally so random game play will be picked each round. This will be
>   updated in Create server menu too
> - Change the backpack ammo of all weapons, now, player can carry 2 magazine of rifle, 3 mags of smg , 5 mags of pistol and 2 mags of sniper or
>   markman rifle. This is the default amount given to play (not BOT). Player can increase the number of mags by equiping more in inventory
>   equipment, handgun will cost 1 point, smg will cost 2, rifle and sniper will cost 3, markman will cost 4. Player can equip more as long as they
>   have points.
>
> Make sure to work on different worktrees"

## Goal

Three changes, in one sprint item:

1. **A second kind of Zombie round, Survivor.** Today every Zombie round is the infection round (now called **Classic**): a few first zombies are
   picked and every human they hit becomes a zombie. In a **Survivor** round the pick is turned around: a few players are picked as **survivors**
   who cannot be infected and never run out of spare ammunition, and everybody else becomes a zombie at once. The zombies win only by killing every
   survivor. The host (Create Server) and the players (end-of-match vote) choose Classic, Survivor or **Mix** (each round is Classic or Survivor at
   random, half and half).
2. **Zombie balance, in every Zombie round:** a zombie heals only up to half of his health, and his sprint skill no longer costs health; instead the
   sprint shows on his screen (a wider view and a speed effect) and goes back to normal when it ends.
3. **Spare magazines become a loadout choice, in every game play:** a human player spawns with a small, fixed number of spare magazines for his
   weapon's kind (rifle 2, SMG 3, pistol 5, sniper or marksman rifle 2) instead of today's large ammo reserve, and may buy more magazines with the
   points of his 10-point loadout (pistol 1 point each, SMG 2, rifle 3, marksman 3, sniper 4: the request said rifle and sniper 3, marksman 4; the human changed it in Q13). Bots keep today's ammo.

Why: Survivor gives the Zombie game play a second, different round (few strong humans against a crowd); the healing and skill changes make zombies
less able to sit out damage and make the sprint free and readable; the magazine change makes ammunition a real choice that competes with weapons and
armour for loadout points.

## What exists today (facts from the code, for the architect to confirm)

- **Zombie game play** (`tf_mode zombie`, multiplayer only; `CZombieMode`, `tf_zombie_rules`, `tf_zombie_server`; `TACTICAL_FORCE.md` "Zombie game
  play" to "Zombie knockback"): Human side (team slot 2) and Zombie side (slot 1). Round clock 3:00 by default (`kDefaultZombieRoundSeconds`,
  Create Server round time wins), the first 20 s are the countdown (`kCountdownSeconds`, "Zombies appear in N", sounds 10..1); with fewer than 2
  living players it waits ("Waiting for players").
- **First-zombie count** (`FirstZombieCount`): 0 below 2 living players, **1 for 2-8, 2 for 9-15, 3 for 16-29, 4 from 30**. The pick avoids the
  previous round's first zombies when it can. A first zombie gets **min( 2500 + 1000 x other players, 8000 )** health; an infected human gets 2500.
- **Infection:** every hand hit of a zombie on a living human turns him into a zombie at once (no damage). A zombie's hand is the knife with the
  zombie hand model (knife slash 35, stab up to 80 damage; armour takes 10 % of melee).
- **Who wins (Classic):** every human infected or dead -> Zombies; every zombie dead after the pick -> Humans; clock out with a human alive ->
  Humans. A dead zombie waits for the next round. A player who joins before the pick spawns as a human; later he waits (spectates) until the next round.
- **Healing (P15ci.8):** 300 HP every 3 s while still, not attacking and unhurt for 3 s, **up to his start health** (`HealStep`, `maxHealth` =
  2500 or the first-zombie bonus health). Below 20 % of the start health he blinks red for humans.
- **Skill (P15ci.4):** the T key: sprint at 275 u/s for 10 s, 20 s cooldown after it ends, **costs 500 HP paid at once** (refused at 500 HP or
  less: "NOT ENOUGH HEALTH"); the press counts as being hurt (no healing for 3 s); **no FOV change** today; HUD bar "SPRINT 7.3 / READY IN 12 /
  READY". Zombie bots sprint only when their health after the cost stays above their flee level.
- **Game-play choice:** Create Server has a Game play row (Default, Team Deathmatch, Free For All, Ghost, Zombie); the end-of-match vote has a
  "Game play" stage (10 s, up to 5 tiles) then Map, Team, Weather. There is no sub-type of Zombie anywhere today.
- **Ammo today:** a gun is given loaded and its **ammo type** is filled to that type's carry limit at spawn (`tf_ammo` table): for example
  7.62x39 (AK-47) 180 = 6 magazines, 5.56 NATO 180 (shared by FAMAS, Galil, M4A1, SG 552, AUG A3 and AR-10), .45 ACP 100 (shared by the HK USP,
  MAC-10 and UMP-45), 9 mm 90 (shared by the Glock 18, Beretta M9, TMP and MP5), 5.7 mm 100 (Five Seven and P90), 7.62 NATO 90 (Dragunov and
  Scout), .338 60 (AWP), 12-gauge 64 (M3, XM1014, Serbu), .357 Magnum 60 (Colt Python), .50 AE 35 (Desert Eagle), .357 SIG 52 (P228),
  4.6x30 120 (MP7). Bots get the same fill. Pick-ups (dropped weapons, ammo boxes) refill up to the type's limit.
- **Weapon kinds in the code** (`WeaponClass` in the weapon registry) do not all match the names in the request: **Rifle** = AK-47, FAMAS G2,
  Galil, M4A1, SG 552; **Marksman rifle** = only the AUG A3; **Sniper rifle** = AWP, Scout, **AR-10, Dragunov**; **SMG** = MAC-10, MP5, MP7, P90,
  UMP-45; **Pistol** = HK USP, Colt Python, Glock 18, Desert Eagle, Five Seven, Beretta M9, P228, **and the TMP (a machine pistol) and the Serbu
  (a shotgun)**, both in the Secondary slot; **Shotgun** = M3, XM1014. There is no machine gun.
- **Loadout:** 10 points (`kBudget`); weapon costs today: rifles 4-6, SMGs 2-3, pistols 2-5, AWP 6, Scout 5, Dragunov 5, AR-10 6, AUG 5, M3 4,
  XM1014 5, knife 0, M61 and flashbang 2 each per grenade (count 1-5), Kevlar 2, Kevlar + Helmet 3. The loadout screen has tabs (All, Primary,
  Secondary, Melee, Grenade, **Equipment** = the armour rows), a points bar and +/- count buttons for grenades.

## Scope and assumptions

- **In:** the Survivor round and the Mix choice; the Zombie sub-type in Create Server and in the end-of-match vote; the 50 % healing cap and the
  free, visible skill in every Zombie round; the new spare-magazine amounts and the bought magazines in the loadout for every human in every game
  play; logs, self-tests and evidence as usual (test build, SP and MP where the rule exists in both).
- **Multiplayer only** for everything Zombie (as today). The magazine change is a gameplay rule outside the Zombie mode, so it applies to
  **single-player and multiplayer alike** (the SP/MP parity rule) unless the human says otherwise (Q17).
- **Out (proposed):** new zombie classes, new survivor-only weapons or models, changes to the Classic round other than healing and the skill,
  changes to grenade counts, the knife, the shield or the C4, a bigger loadout budget, bot loadouts.
- **Process:** every task is built in its own git worktree (the human's "Make sure to work on different worktrees"); the human's checkout and
  `dist\x64` are never touched.

## Constraints that affect the stack

- The Zombie sub-type must reach every client (HUD texts, the vote screen) and the server list the same way the Zombie mode does today, without
  changing `tf_version.h` unless the human says so.
- The loadout profile (`loadouts.json`) and the loadout wire message must carry the bought magazines; older saved profiles must still load
  (with no bought magazines).
- Several weapons share one ammo type (see above), so a per-weapon magazine count has to be turned into one reserve per ammo type.

## Open questions (18 of 18 resolved)

Each question has a proposed default; answering "defaults" accepts all of them. Answer by number.

### A. The Survivor round

- [x] **Q1. How many survivors, and who.** The request says the survivor count follows the first-zombie rule. Read literally that is **1
  survivor for 2-8 living players, 2 for 9-15, 3 for 16-29, 4 from 30**, everybody else a zombie (with 2 players: 1 survivor against 1 zombie).
  - *Proposed default:* exactly that rule. The pick is random among the living players at the end of the countdown, preferring players who were
    not survivors in the previous round (as the first-zombie pick does). Fewer than 2 living players: "Waiting for players", as in Classic.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q2. How a Survivor round ends.** The request gives only the Zombie win.
  - *Proposed default:* every survivor dead -> **Zombies win**; every zombie dead -> **Survivors win**; the clock runs out with a survivor alive
    -> **Survivors win** (as Classic: the humans win on time). Round time **3:00** like every Zombie round (the host's round time wins). A
    survivor who disconnects counts as dead. The same win sounds and win pictures as Classic (human / zombie).
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q3. Do dead zombies come back in a Survivor round?**
  - *Proposed default:* **no**, as in Classic: a killed zombie waits (spectates) until the next round, and so does a killed survivor (he does
    not turn into a zombie). Alternative: zombies respawn after a few seconds, so the survivors can only win on time.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q4. Strength of both sides in a Survivor round** (many zombies against few survivors).
  - *Proposed default:* every zombie starts with the class health **2500** (no first-zombie bonus, because they are not few); a zombie's hand
    **damages** a survivor like the knife (slash 35, stab up to 80; armour takes 10 % of melee); a survivor has **100 HP** and the armour of his
    loadout; the zombie side has the same speed, knockback, low-health blink and skill as in Classic.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q5. What a survivor carries, and what "unlimited back pack ammo" means.**
  - *Proposed default:* he keeps **his own loadout** from the countdown (the Zombie rule still removes the shield); his spare ammunition **never
    goes down**: a reload still takes the reload time and fills the magazine, but the reserve number stays the same (the HUD shows it as
    unlimited); this covers every gun he carries, also one he picks up; **grenades are not unlimited** (his loadout's count); bought magazines
    (section C) make no difference for him. A survivor bot gets the same unlimited reserve.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q6. What players see in a Survivor round.**
  - *Proposed default:* the countdown text reads "Survivors are chosen in N" (Classic keeps "Zombies appear in N"); at the pick each player sees
    a centre text "You are a SURVIVOR" or "You are a ZOMBIE" for 3 s; the scoreboard shows the two sides as Survivor and Zombie; the kill feed
    shows zombie kills of survivors with the zombie hand icon.
  - **Answer (human 2026-12-29):** default approved.

### B. Zombie healing and the skill (every Zombie round: Classic and Survivor)

- [x] **Q7. The 50 % healing cap.**
  - *Proposed default:* the cap is **half of the zombie's start health** (2500 -> 1250; a first zombie with 5000 -> 2500); he heals 300 HP every
    3 s under today's conditions (still, not attacking, unhurt for 3 s) only while below the cap and never above it (from 1100 he reaches 1250,
    not 1400); a zombie above the cap does not heal at all. The red low-health blink (below 20 %) is unchanged. It applies in Classic and Survivor.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q8. The free sprint and its screen effect.**
  - *Proposed default:* the sprint costs **no health** in Classic and Survivor ("NOT ENOUGH HEALTH" disappears; pressing T no longer blocks
    healing); speed 275 u/s, 10 s, 20 s cooldown are unchanged. While it runs **his own screen** shows: the view widens by **15 degrees** over
    0.3 s (and narrows back over 0.5 s when it ends), plus light speed streaks at the screen edges; nothing else changes on his screen, other
    players see nothing new (the existing sprint sound stays), and a spectator watching him in first person sees the same effect. Zombie bots use
    the skill whenever it helps (their health no longer matters for it).
  - **Answer (human 2026-12-29):** default approved.

### C. Choosing Classic, Survivor or Mix

- [x] **Q9. What Mix does.**
  - *Proposed default:* at the start of every round of a Mix match the server picks Classic or Survivor **50 / 50, independently** each round
    (the same kind may come several times in a row); the kind is announced to everybody **at the start of the round** (centre text "Classic
    round" / "Survivor round" during the countdown), so the humans know before the pick whether infection is coming.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q10. The end-of-match vote.**
  - *Proposed default:* in the existing "Game play" stage, clicking the **Zombie** tile shows a second row of three tiles under it: **Classic,
    Survivor, Mix** (no new stage, same 10 s). Zombie wins or loses on the total of its votes as today; if Zombie wins, the kind with the most
    votes among the Zombie voters wins (a tie is broken at random; a Zombie voter who picked no kind counts for **Mix**). A Zombie voter counts as
    "voted" for the early close only once he has picked a kind. The result shows as "Zombie (Survivor)" and so on. Bots never vote.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q11. Create Server.**
  - *Proposed default:* when Zombie is the game play a new row **Zombie type: Classic / Survivor / Mix** appears (hidden for the other game
    plays), default **Classic** (today's behaviour), remembered like the other rows, used for every map reached without a vote; a dedicated server
    sets it in its config; the server list shows "Zombie (Survivor)" and so on.
  - **Answer (human 2026-12-29):** default approved.

### D. Spare magazines and bought magazines (every game play)

- [x] **Q12. Do the magazine counts include the one in the gun?**
  - *Proposed default:* **no**: the gun is given loaded (as today) and the numbers are **spare** magazines in the backpack. A rifle player has
    30 in the gun + 2 x 30 spare = 60 spare rounds (today 180).
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q13. Which weapons are which kind, and the kinds you did not name.** The request names rifle, SMG, pistol, sniper and marksman. Proposed
  table (spare magazines at spawn / point cost of one extra magazine):

  | Kind | Weapons | Spare at spawn | Extra magazine |
  |---|---|---|---|
  | Rifle | AK-47, FAMAS G2, Galil, M4A1, SG 552 | 2 | 3 points |
  | Marksman rifle | AUG A3 | 2 | 4 points |
  | Sniper rifle | AWP, Scout, AR-10, Dragunov | 2 | 3 points |
  | SMG | MAC-10, MP5, MP7, P90, UMP-45, **TMP** (30-round machine pistol) | 3 | 2 points |
  | Pistol | HK USP, Colt Python (a "magazine" = a reload of 6), Glock 18, Desert Eagle, Five Seven, Beretta M9, P228 | 5 | 1 point |
  | Shotgun (Primary) | M3, XM1014 (a "magazine" = a full tube: 8 / 7 shells) | 3 | 2 points |
  | Shotgun (Secondary) | Serbu Super-Shorty (a full tube = 3 shells) | 5 | 1 point |
  | Not changed | knife, ballistic shield, M61 and flashbang (their count is already chosen 1-5), C4 | - | - |

  - *Proposed default:* the table as written. Please correct any line, especially: is the AR-10 and the Dragunov a sniper rifle (as the game
    has it today) or a marksman rifle (4 points)? Is the TMP an SMG (3 spare, 2 points) or a pistol (5 spare, 1 point)?
  - **Answer (human 2026-12-29):** default approved with one change: the points per extra magazine are **rifle 3, marksman rifle 3, sniper
    rifle 4** (the AWP, Scout, AR-10 and Dragunov cost 4 per extra magazine; the AUG A3 costs 3). The kinds stay as in the table (AR-10 and
    Dragunov sniper rifles, TMP an SMG); the spare counts at spawn are unchanged.
- [x] **Q14. Weapons that share one ammo type** (for example the HK USP and the UMP-45 both use .45 ACP; the Glock 18 and the MP5 both use 9 mm).
  - *Proposed default:* the reserve of an ammo type is the **sum** of what each carried weapon brings (USP 5 x 12 + UMP-45 3 x 25 = 135 rounds of
    .45 ACP), and either weapon may use it, as today.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q15. Is the spawn amount also the most he can carry?** (today a picked-up ammo box or dropped gun refills up to the ammo type's limit,
  for example 180 for the AK-47)
  - *Proposed default:* **yes**: a human's carry limit for an ammo type is what his loadout gave at spawn (spare + bought magazines); pick-ups
    refill only up to it. A gun he picks up that his loadout did not have raises the limit by **that gun's default spare magazines** (a picked-up
    AK-47 brings at most 2 x 30 more rounds). Grenade limits are unchanged.
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q16. Bots.** The request says the new amounts are "not BOT".
  - *Proposed default:* bots keep **today's full reserve and today's limits** in every game play and buy no magazines (their loadout is fixed).
    In a Survivor round a survivor bot has the unlimited reserve like a human survivor (Q5).
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q17. Where the magazine rule applies.**
  - *Proposed default:* to **every human in every game play**, single-player and multiplayer (also the humans of a Classic Zombie round, the
    Ghost game play, the VIP's kit and a hostage round), except a Survivor (Q5). On fy_ / aim_ maps nothing changes (only the melee weapon is given).
  - **Answer (human 2026-12-29):** default approved.
- [x] **Q18. Buying magazines in the loadout screen.**
  - *Proposed default:* the **Equipment** tab gets two rows, **Primary magazines** and **Secondary magazines**, each with the same +/- buttons as
    the grenade count, starting at **+0** (the free spare magazines of Q13 are always given and are not shown as a cost). Each extra magazine
    costs the point price of the weapon now in that slot (Q13) and counts against the same **10-point** budget as weapons, grenades and armour;
    there is no other limit (the points are the limit). The slot's row text shows the total, for example "AK-47 - 2 + 1 spare magazines". Changing
    or removing the weapon in a slot sets its extra magazines back to 0. The count is saved in the profile; an older saved profile loads with 0.
    The in-round loadout change (near the spawn) applies the new count like the rest of the loadout.
  - **Answer (human 2026-12-29):** default approved.

## Approval

APPROVED by the human 2026-12-29: "Go ahead and I only care about the final result" (every default, Q13 changed as recorded). The feature list
(`features.md`, section P15cr, F10-F15) and the task folders 27-32 follow under the same authorisation.
