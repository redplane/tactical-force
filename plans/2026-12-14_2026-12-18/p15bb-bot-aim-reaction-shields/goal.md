# Goal: P15bb - bots aim better, react faster to being shot, and use the shield

Status: **APPROVED by the human on 2026-12-14** ("About the rest, I approve"). Open questions:
**23 of 23 resolved** (Q16 default confirmed by the human 2026-12-14, "Do it").
Feature list: `../features.md` (P15bb, F15bb.1-F15bb.7). Task folders: `p15bb1-...` to `p15bb7-...`
in this sprint (feature split approved by the human 2026-12-14, with the four product-owner choices: shield preference in task 1, blast turn only toward a known thrower, an escort may follow the VIP shield, Q16 VIP first).
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (this sprint). This group's folder is
`p15bb-bot-aim-reaction-shields/`; features (F15bb.x, in `../features.md`) and task folders
(`p15bb1-...`) were written after the human approved this goal (2026-12-14).
Numbering: P15bb is the next free group after P15ba (P15ba.1-.11 are done).

## Request (from the human, lightly translated)

1. "The BOT accuracy is low. Based on bot difficulty, bot accuracy must be increased; at most 90%
   for weapons other than bolt-action sniper rifles. For bolt action, accuracy can reach 100%.
   Mapping difficulty -> accuracy: 0: 40-60%, 1: 60-70%, 2: 70-85%, 3: 85-100%."
   (The message continues "For now, I still see in team death match," and breaks off; completed in
   the second message below.)
2. "When a bot is attacked, it has a delay to detect the attacker; speed that up. For hard &
   expert, it should be 0.5 second to notice and go back to attack."
3. "I want BOT to use shield as well. When a bot uses a shield, the nearby bot should use the
   shield as cover to attack."
4. "If a bot sees an enemy with a shield and another enemy without, the bot attacks the other
   instead of the shield holder."

Second message (2026-12-14, answers Q1 and adds requirements):

> "When I held a shield and there was a friendly bot nearby, both my friendly bot and the enemy bot
> changed to grenade, even though they could use guns to shoot each other. When I attacked a bot
> from behind, it took a long time to detect me (even on expert). I want hard & expert bots to
> react faster; they can divide up to attack the target, use equipment like the shield as cover,
> and not stand close to each other, to avoid a grenade hit."

5. Hard and expert bots react faster, including to an attacker behind them.
6. Bots of a team divide up to attack the target (clarified in Q19: on maps with several bomb sites
   or escape zones, the team decides from experience whether to stack on one or split across them).
7. Bots use equipment such as the shield as cover (same as point 3).
8. Bots do not stand close to each other, so one grenade cannot hit several.

## Goal

Make the multiplayer bots (the SyPB replacement, P15o) harder and more believable opponents:
their aim scales clearly with difficulty, they answer fire quickly instead of ignoring a shooter,
they can carry the ballistic shield and fight as a small team around it, they pick the
enemy they can actually hurt rather than wasting fire or grenades on a shield, they split the team
across bomb sites and escape zones as experience suggests, keep apart in a fight so one grenade cannot catch several of them, and a bot with a gun
target in plain view keeps shooting instead of switching to a grenade for no reason (Bug B1).

## Scope and assumptions

- In: points 1-8 above (point 6 as corrected in Q19) and Bug B1, for every bot difficulty (0 easy, 1 normal, 2 hard, 3 expert) on
  every multiplayer mode (classic, team rounds, VIP rounds).
- Bots are multiplayer only (human decision 2026-12-03): this is the agreed exception to the SP/MP
  parity rule. Single-player NPCs are out of scope unless Q7 says otherwise.
- Project rules stay: every shot still goes through the weapon's own spread and the sustained-fire
  accuracy rule (accuracy drops per shot, never preserved); the as_ ban (P15ba.4) and the
  fy_/aim_ melee-only rule (P15as.5) still apply to bots; a bot never fires with a teammate in its
  line of fire.
- Out: engine changes, new weapons or shields, new bot difficulty levels, a bot buy menu.

## Facts found in the code today (for the human's context)

- Aim, per difficulty (`tf_bot_profile.cpp`): accuracy rises from a start value to a top value
  over the time the bot keeps the target in its sights: easy 20 -> 55 % in 1.6 s, normal 35 -> 75 %
  in 1.1 s, hard 50 -> 88 % in 0.7 s, expert 65 -> 96 % in 0.4 s. "Accuracy %" is not a hit chance:
  it sets an aim error cone of 45 deg x (1 - accuracy). At 90 % the bot can still be off by up to
  4.5 deg (about 1.6 m at 20 m), at 60 % by 18 deg; the weapon spread comes on top. That is why
  the bots feel inaccurate even on expert. The same aim code is used by the single-player NPCs.
- Bolt-action weapons in the game: AWP and Scout. The AR-10 and the Dragunov are semi-automatic
  marksman/sniper rifles (all four are on the as_ ban list).
- Reacting to being shot: a hit only tells the bot "damage came from that position"; it does not
  turn toward it. If the shooter is inside its 100 deg field of view, it must keep seeing him for
  its reaction time (easy 0.50, normal 0.35, hard 0.22, expert 0.12 s) before it may fire, turning
  at 150 / 240 / 360 / 540 deg/s, and its first shots are at the start accuracy. If the shooter is
  outside its view (behind or beside it), a bot on a mission (bomb carrier, escort, VIP, defuser...)
  ignores the hit, and any other bot walks toward the hit position (at most once per 4 s) and only
  fights once it happens to see him. So a bot shot from behind can take several seconds, or never,
  to answer: this is most likely what the human sees.
- Shields: no bot carries or picks up a shield today except the bot VIP (P15ba.6, P15ba.8 OQ-8.6; the
  human reversed this outside as_ maps on 2026-12-14, see Q12), who
  raises it while moving and lowers it to fight. P15ba.8 taught bots to fight a shield holder
  (aim at exposed parts, use AWP / grenades / flashbang, else back off while facing him; on as_
  maps never back off from the VIP). Today the target choice ignores shields: nearest first, +
  facing me, + shooting at me, and the VIP or a bomb carrier counts double.

## Bug B1 - bots switch to grenades when guns would do (reported by the human 2026-12-14)

Observed: the human held a shield with a friendly bot next to him; the enemy bot and his friendly
bot both switched to grenades although each could shoot the other with a gun.

- **Enemy bot:** expected from P15ba.8 as built. The human's shield showed no exposed part and the
  enemy bot's guns do not go through it, so the vs-shield decision (`DecideVsShield`,
  `game_shared/bot/tf_bot_shield.cpp`) chose throw-frag / throw-flash and the brain stopped it
  shooting (`tf_bot_brain.cpp`, `canAim = false`). It ignored the human's friendly bot, a gun target
  in view. Point 4 (prefer the enemy without a shield) removes the cause.
- **Friendly bot:** cause unknown. Not the shield tactic (the human is its teammate). Candidates:
  the P15ba.10 / P15ba.11 grenade opportunity firing because the enemy bot stood still while stuck
  in its vs-shield tactic, or a vs-shield path that does not filter teammates. An investigation item
  for the architect.
- Acceptance (to become criteria in the feature list):
  - With an enemy in view that its gun can hit, a bot never switches to a grenade or stops
    shooting because some other enemy holds a shield.
  - A bot never applies its vs-shield tactic to a teammate's shield.
  - A bot with a gun target in plain view at gun range keeps shooting rather than throwing, unless
    a grenade is clearly the better choice (when: Q18).
  - The human's scene (human with a shield, a friendly bot beside him, an enemy bot) is reproduced
    in a test-build evidence run: both bots shoot each other with guns.

## Open questions

Answers recorded 2026-12-14. Q1 and part of Q10 / Q12 came from the human's second and third
messages; the rest are the suggested answers, approved by the human ("About the rest, I approve").

### The broken-off sentence
- [x] **Q1.** "For now, I still see in team death match, ..." stops there. What did you see?
  **Answer:** with the human holding a shield and a friendly bot beside him, both the enemy bot and
  the friendly bot switched to grenades although guns would have worked; and a bot attacked from
  behind took a long time to notice him, even on expert. Recorded as Bug B1 (above) and folded into
  the reaction questions (Q8-Q11).

### 1. Accuracy
- [x] **Q2. What does "accuracy %" mean?** (a) today's aim-error cone with new numbers, or (b) a hit
  chance. **Answer:** (b): the % reads as roughly the share of aimed shots that land on the target's
  body at normal fighting range (before the weapon's spread and the sustained-fire drop); the bot
  aim error is rescaled so it reads that way. Bots only.
- [x] **Q3. How is the range used?** **Answer:** as today: the low value on first sight, rising to
  the high value while the bot stays on the target.
- [x] **Q4. The 90 % cap.** **Answer:** expert is 85-90 % for every gun except the AWP and the Scout
  (85-100 %); hard 70-85 %, normal 60-70 %, easy 40-60 %. The AR-10 and the Dragunov are not
  bolt-action (capped at 90 %).
- [x] **Q5. Which weapons.** **Answer:** the same table for every gun (a shotgun pull is one aimed
  shot); knife attacks and grenade throws unchanged.
- [x] **Q6. Headshots and tap fire.** **Answer:** unchanged (headshot share 5 / 15 / 30 / 45 %,
  tap-fire as today).
- [x] **Q7. Single-player NPCs.** **Answer:** unchanged; only bots change.

### 2. Reacting to being shot
- [x] **Q8. What the 0.5 s measures.** **Answer:** from the first hit to the first aimed shot back,
  for hard and expert.
- [x] **Q9. Easy and normal.** **Answer:** easy 1.2 s, normal 0.8 s.
- [x] **Q10. Attacker not in view.** **Answer:** the bot turns toward where the shot came from (it
  does not only remember the position) and fights if it then sees the attacker; if the attacker
  stays hidden, it takes cover (no blind shots). A bot on a mission (bomb carrier, defuser, VIP,
  escort) shoots back too, then resumes its task. Damage with no shooter (a fall, world damage)
  causes no turn. Applies to every difficulty with its own time (Q8, Q9).
- [x] **Q11. First shots back.** **Answer:** at the low accuracy, rising as today (Q3).

### 3. Bots carry the shield, teammates use it as cover
- [x] **Q12. Which bots carry a shield, and how often?** **Answer:** "About the shield, in
  assassination only the VIP can carry it, but in other game modes a bot can equip a shield and use
  it." and "How many shield bots: random, 1 or 2."
  - as_ maps (VIP rounds): only the VIP carries a shield; the P15ba.4 ban stays, no other bot gets
    or picks up one. fy_ / aim_ maps: melee-only (P15as.5), no shield.
  - Every other mode (classic, team rounds): each team has 1 or 2 shield bots, the count drawn at
    random at each round start in team rounds and at map start in classic.
  - Who: the carriers are picked at random among the team's bots up to that count (in classic, a
    bot that spawns while its team has fewer living shield carriers than the count takes the
    shield). Any difficulty may carry one. Human players never count toward the bots' number.
  - Pick-up: a bot may pick up a shield from the ground when its Primary slot is free and its team
    is under its count; never on as_ maps.
- [x] **Q13. The shield bot's weapon and behaviour.** **Answer:** like the bot VIP: shield up while
  moving, down to shoot with its pistol; it leads the push toward the objective or the enemy.
- [x] **Q14. "Use the shield as cover".** **Answer:** one teammate bot follows close behind a shield
  holder and fires past him (never through him). A human shield holder also attracts a bot
  follower. If the holder dies, the follower fights normally.

### 4. Preferring the target without a shield
- [x] **Q15. How strong is the preference.** **Answer:** always the enemy without a shield, unless
  the shield holder is very close, he is the only one shooting at the bot, or the bot holds a gun
  that hurts him through the shield.
- [x] **Q16. The VIP** (shield) and an escort without a shield both in view: who does a Rebel bot
  attack? **Confirmed by the human 2026-12-14:** the VIP stays first
  for Rebels; the objective outweighs the shield preference (keeps the 2026-12-13 decision that
  bots never back off from the VIP).

### Priority
- [x] **Q17. Order and priority.** **Answer:** 1) Bug B1 and the reaction to being attacked (Must),
  2) accuracy (Must), 3) target preference and the mission team split (Should), 4) teammate spacing (Should),
  5) bot shield carriers and shield cover (Should).

### Added 2026-12-14 (second message)
- [x] **Q18. When is a grenade allowed over a gun?** **Answer:** only when 2 or more enemies are
  bunched together or the enemy is behind cover; otherwise a bot with a gun target in view shoots.
  **Refined by the human 2026-12-15** (after the P15bb.1 evidence): no bunched-group throw when one
  of the group is a gun target the bot is already shooting; it keeps shooting (follow-up P15bb.1a).
- [x] **Q19. "Divide up" / "split up".** **Answer (human, 2026-12-14, corrects the earlier reading):**
  "'Split up' means, for mission gameplay like bomb defuse and VIP assassination, bots split the
  team to guard if there is more than 1 bomb site or VIP escape zone. Depending on their experience
  (could refer to the SyPB code) they decide whether to go to a specific target or split the team.
  About the rest, I agree." So: on a de_ map with 2 or more bomb sites or an as_ map with 2 or more
  escape zones, the bot team decides each round whether to stack on one site / zone or split across
  them, from per-map experience of past rounds (in the style of SyPB's experience tables). The
  earlier reading (spread fire over the enemies in view, flank one enemy) is **withdrawn**: the
  human did not ask for it, and the minor "do not all pick the same enemy" tie-break is dropped too.
- [x] **Q20. Difficulties for team tactics.** **Answer:** hard and expert only (shield cover,
  spacing). The mission team split (Q19) is team strategy and applies at every difficulty
  (assumption, approved with the split change 2026-12-14).
- [x] **Q21. Spacing distance.** **Answer:** about 4 m between teammates, relaxed in narrow passages
  and doorways.
- [x] **Q22. Spacing vs shield cover.** **Answer:** the one shield follower is the spacing exception.
- [x] **Q23. When spacing applies.** **Answer:** only in a fight or when an enemy is known nearby.
