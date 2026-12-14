# P15bb.1: bots shoot the enemy they can hurt; no needless grenade: architecture design

- **Task:** `p15bb1-bot-target-hurtable-enemy/`. Feature **F15bb.1** (Bug B1 and request 4, human 2026-12-14).
- **Depends on:** none in this group. Builds on P15ba.8 (shield tactics, `DecideVsShield`, `ShieldView`), P15ba.10 / P15ba.11 (bot grenades), P15ba.6
  (VIP target double), P15o phase B (target choice, fire rule).
- **Branches:** fork `tf/p15bb1-bot-target-hurtable-enemy` from the latest `tf-base-N` (today `tf-base-222`); hl `features/p15bb1-bot-target-hurtable-enemy`.
- **Status: READY.** OQ-1.1 approved by the human 2026-12-14 (the default designed below).
- **Author:** architect agent, 2026-12-14. No production code.

## 0. What the code does today (facts the design rests on)

- **Target choice** (`tf_bot::PickTarget`, `game_shared/bot/tf_bot_combat.cpp`): score = 2000 - dist, +300 facing the bot, +300 shooting, x2 for the C4 carrier,
  a defuser or the VIP. The shield is not looked at, so a shield holder facing the bot usually wins (nearest, facing).
- **Vs-shield** (`CTfBot::VsShieldStep`, `server/bot/tf_bot_shield_run.cpp`): runs for the target only when it has a `ShieldView`. Rules 3 / 4 (ThrowFrag,
  ThrowFlash) plan a throw; `FightStep` sets `canAim = false` for CloseIn, FallBack, ThrowFrag and ThrowFlash (`tf_bot_brain.cpp` line 420). Nothing looks at the
  other enemies in view.
- **ShieldView coverage** (`tf_bot_perception.cpp` lines 362-398): the loop takes the **two nearest Seen players** and then skips the ones without a box, so a
  holder that is the third-nearest Seen player gets no `ShieldView` and is treated as an ordinary enemy.
- **Teammates are already filtered:** `pc.seen` holds only `IsHostilePlayer` / hostile monsters (`PlayerRelationship == GR_TEAMMATE` is skipped) and the
  shield views are built from `pc.seen`, so the vs-shield path cannot run against a teammate's shield today. AC3 is therefore a **regression guard** (a
  self-test and a test stage), not a fix.
- **Grenades** (`CTfBot::GrenadeStep`, `tf_bot_grenade_run.cpp` line 501): with a target in view (`haveSeen`) only the Group opportunity (2+ Seen enemies within
  150 u) can form. Duel, Hunt, Route and Entry form only when nothing is in view, and the opportunity is dropped when the eye -> enemy line (ignoring bodies)
  is clear (`visibleOut`). Once planned, the **ThrowGrenade task (desire 88) outranks FightEnemy (85, 90 when hit)** and `ThrowStep` aborts before the
  release only on a timeout, a hit in the last 0.5 s, or a **different** enemy Seen within 300 u. The throw's own target coming back into plain view does not
  abort it.
- The Duel opportunity needs only **one** brain tick (0.1 s) without a sighting after a 3 s duel (`kDuelMinTime`, lowered from 6 by P15ba.11); `Sees()` traces
  with `dont_ignore_monsters`, so a teammate's body or a corner crossing the three sight lines for one tick ends the sighting.

## 1. Bug B1: the two causes

**Enemy bot (known).** The human's held shield covered every part, the enemy bot's guns do not go through it (only the AWP does), so `DecideVsShield` gave
ThrowFrag / ThrowFlash and `canAim = false`. It had picked the human because `PickTarget` ignores shields. Fixed by D2 (prefer the hurtable enemy) and D3.

**Friendly bot (root cause, found by code reading; no log of the human's session exists: `dist\x64\engine.log` of 2026-12-14 09:28 is a later session with
`developer 0`, no `TFBOT` lines).** The vs-shield path cannot reach a teammate (section 0). The friendly bot's grenade came from the **P15ba.10 / P15ba.11
Duel / Hunt opportunity combined with a throw that never yields to a gun target**:
1. The friendly bot dueled the enemy bot for 3 s or more (it could not hurt it much: the enemy bot stood still in its vs-shield tactic, and the human's body
   was often in the friendly bot's line, so `FriendInLine` held its fire).
2. For one perception tick the enemy bot was not Seen: the human's hull crossed the friendly bot's three sight traces (`dont_ignore_monsters`), or the
   enemy bot, walking in its CloseIn / flank step, passed a crate corner. `pick` became -1, `m_targetLostAt` was set.
3. In that tick `GrenadeStep` formed a **Duel** opportunity (`m_targetLostAt - m_targetSince >= 3`, lost less than 4 s ago). If the corner blocked the
   eye -> last-seen-chest line (`visibleOut` passes) the roll (0.9 hard, 1.0 expert) won and `PlanThrow` pushed ThrowGrenade (88).
4. The enemy bot was back in plain view 0.1 s later, but ThrowGrenade (88) outranks FightEnemy (85), and `ThrowStep` never aborts because its **own target**
   is seen again (the `enemy-near` abort skips `t.targetEnt`); the enemy bot was not shooting (`canAim = false` in its vs-shield tactic), so the `hit` abort
   never fired either. The friendly bot drew, aimed and pulled the pin at an enemy standing in plain view.

So candidate 1 of the goal is the cause ("the grenade opportunity firing because the enemy bot stood still in its vs-shield tactic"), widened: any one-tick
loss of sight after a 3 s duel can start it, and nothing cancels it when the target reappears. The fix is D4 (a throw yields to a gun target; a lost-sight
grace). Evidence item 7.4-3 reproduces the friendly bot's side on purpose (the human crosses the line) and shows the abort.

## 2. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What "a shield holder the bot cannot hurt" is | A Seen enemy is **shield-blocked** when he has a `ShieldView` and the bot has nothing that hurts him now: `exposedMask == 0`, no carried gun with ammo has `ThroughShieldDamage > 0` at the distance (`BestThroughWeapon`), and not (`meleeOpen` and the knife in hand). Every other Seen enemy is a **gun target** (no shield, a shield on his back with the front open, an exposed part, or an AWP that goes through). A Seen holder with no `ShieldView` this tick (more than 2 holders in view) is blocked when his shield is in hand and he faces the bot (`tf_shield::Carry::InHand` and the angle between his yaw and the line to the bot is at most 60 degrees, `kShieldFrontalDeg`), else a gun target. | AC1, edge case "a shield holder with an exposed part counts as a gun target". Uses the exact P15ba.8 rules. |
| D2 | The target preference (AC1, Q15, Q16) | `PickTarget` gains three per-candidate flags (trailing members with defaults, so every existing initialiser and `TestBotVipTarget` stay valid): `shieldBlocked`, `shieldException`, and the existing `isVip` / `carriesC4`. When **at least one candidate is not demoted**, a candidate is **demoted** (skipped) when `shieldBlocked && !shieldException && !isVip && !carriesC4 && !defusing`. Among the rest the P15o score applies unchanged (the VIP and C4 x2 included). When every candidate is demoted (only blocked holders in view), all are candidates again: P15ba.8 tactics as today (edge case). `shieldException` = the holder is within `kShieldPreferCloseDist` **250 u** (6.4 m), or he is the **only** Seen enemy with `shooting && facingMe`. (The third Q15 exception, "a gun that hurts him through the shield", already makes him a gun target, D1.) | Request 4 and Q15. Q16 (confirmed 2026-12-14): the VIP keeps his P15ba.6 double and his shield never demotes him; the bomb carrier and a defuser keep theirs. The pinned rule "the double is not unbounded" (`TestBotVipTarget`) is kept: a VIP at 1900 u still loses to a shooter at 100 u. |
| D3 | No throw and no fallback because of a shield while a gun target is in view (AC2) | `VsShieldStep` passes the new `ShieldFightIn::gunTargetElsewhere` (another Seen enemy that is a gun target, D1). With it set, `DecideVsShield` skips rules 3 and 4 (ThrowFrag, ThrowFlash) and the flank window. If the result is then CloseIn or FallBack and the holder is **not** the VIP, the brain **demotes this holder for `kShieldDemoteTime` 1.5 s** (`m_demoteEnt`, `m_demoteUntil`; `PickTarget` treats him as demoted even with his exception) and re-picks at once, so the bot shoots the gun target. With the VIP (D11 of P15ba.8: Press, never FallBack) nothing changes. | AC2: "never switches to a grenade or stops shooting because another enemy holds a shield". |
| D4 | A gun target in plain view is shot, not grenaded (AC4, Q18) and the B1 friendly-bot cause | New pure rule `tf_bot::GrenadeOverGun( in )`: a grenade may be planned or kept only when the opportunity is **Group** (2+ Seen enemies within `kGroupRadius` 150 u: "bunched") or **no gun target is in view** ("behind cover"). Applied in three places: (a) `GrenadeStep` returns before forming any opportunity when `!GrenadeOverGun`; (b) `ThrowStep`, phases Draw / Aim / Pull, aborts with `why=gun-target` when a gun target is in view, the bot can aim at him (`CanAimAt` with its reaction) and he is within its gun's reach (`kGunTargetRange` 2500 u, the perception sphere), unless the throw is a Group throw (the pin goes back in, P15af); (c) `VsShieldStep` via D3. The Duel and Hunt opportunities also need the target **unseen for `kGrenadeLostGrace` 0.6 s** (`now - m_lastSeenAt >= 0.6`), so a one-tick loss of sight never starts a throw. ThrowGrenade keeps its desire 88. | Q18: "only when 2 or more enemies are bunched together or the enemy is behind cover". Section 1: the throw outranks the fight and never yields. |
| D5 | A teammate in the line (the B1 scene) | When `FightStep` has held fire with `why=teammate-in-line` for `kFriendLineSidestep` 0.8 s on the same target, the bot side-steps up to 64 u perpendicular to its aim (the side with the larger clearance, a hull trace and a floor trace 24 u ahead, never off a ledge or into a teammate), facing the target (`m_face`), then stands again. The no-fire rule itself is unchanged: a bot never fires with a teammate in its line. Hard and expert only? **No: every difficulty** (it is a fire-line fix, not a team tactic). | AC5: the two bots shoot each other with guns; without it the friendly bot can stand behind the human for the whole duel. |
| D6 | Teammate's shield (AC3) | No code change (section 0); a self-test pins it at the pure level (the preference only reads hostile candidates) and a server test stage pins it end to end (`teammate`, 7.2). | AC3. |
| D7 | Perception: the right holders get a `ShieldView` | The 5 Hz shield loop picks the **two nearest Seen players that have a box** (`BoxFor` first, then distance), not the two nearest players. `SeenInfo` gains `shieldCarry` (0 none, 1 in hand, 2 on back) and `frontal` (D1 fallback). | D1 needs the view for the holders, not for whoever is nearest. |
| D8 | Bots and SP / MP | Bots are multiplayer only (the agreed exception); single-player NPC code is not touched. SP gets a real-build smoke load only. | Bots-MP-only decision 2026-12-03. |

**OQ-1.1: approved by the human 2026-12-14 ("Approve all"): the default below (the 1.5 s demotion) is kept.** AC1's exception "the shield holder is very close" and AC2 pull against each other: a very close holder whose shield
covers everything cannot be shot, so "attacking" him means the P15ba.8 close-in / fallback, which stops the bot shooting the other enemy. Default designed
(D2 + D3): a holder within 250 u is still chosen, but as soon as his tactic would be CloseIn or FallBack while a gun target is in view, he is demoted for 1.5 s and
the bot shoots the gun target; so in practice "very close" matters when nothing else is in view, or when the bot can hurt him (knife reach, an exposed part).
Alternative: let a holder within 250 u keep the bot (it backs off from him even with a gun target in view). The human may pick the alternative; it is one
branch in D3.

## 3. Database / API / network / environment

None. No new cvar in the real game. Test build: new stages of the existing `tf_test_botshield` and `tf_test_botgrenade` commands (7.2).

## 4. Contract

### 4.1 `game_shared/bot/tf_bot_combat.{h,cpp}` (pure)

```cpp
constexpr float kShieldPreferCloseDist = 250.0f;	// u: a blocked holder this near keeps his place in the target choice (Q15 "very close")
constexpr float kShieldFrontalDeg = 60.0f;		// D1 fallback for a holder with no ShieldView
constexpr float kShieldDemoteTime = 1.5f;		// D3
struct TargetInfo { int ent; float dist; bool facingMe, shooting, carriesC4, defusing; bool isVip = false;
	bool shieldBlocked = false;	// P15bb.1 D1: a holder the bot cannot hurt now
	bool shieldException = false;	// P15bb.1 D2: within kShieldPreferCloseDist, or the only enemy shooting at the bot
	bool demoted = false; };	// P15bb.1 D3: forced out for kShieldDemoteTime (wins over the exception, never over the VIP)
// unchanged scoring; P15bb.1: when any candidate is not demoted, the demoted ones are skipped (see D2). Returns -1 when none.
int PickTarget( const TargetInfo *t, int n );
bool TargetDemoted( const TargetInfo &t );	// shieldBlocked && !shieldException && !isVip && !carriesC4 && !defusing, or demoted && !isVip
```

### 4.2 `game_shared/bot/tf_bot_grenade.{h,cpp}` (pure)

```cpp
constexpr float kGrenadeLostGrace = 0.6f;	// s: a Duel / Hunt opportunity needs the enemy unseen this long
constexpr float kGunTargetRange = 2500.0f;
struct GunVsGrenadeIn { Opportunity opp; bool gunTargetInView; };
bool GrenadeOverGun( const GunVsGrenadeIn &in );	// true: opp == Group, or no gun target in view; false otherwise (opp None -> false)
```
`DecideGrenade` is unchanged (its self-test stays as it is).

### 4.3 `game_shared/bot/tf_bot_shield.{h,cpp}` (pure)

`ShieldFightIn` gains the trailing member `bool gunTargetElsewhere = false;`. `DecideVsShield`: with it set, rules 3 and 4 and the running flank window are
skipped (CloseIn needs `grenadeTooFar`, which then counts as false). Every other branch is unchanged, so `TestBotShieldTactic` passes as it is.

### 4.4 Server

- `server/bot/tf_bot.h`: `SeenInfo` gains `int shieldCarry; bool frontal;`; `CTfBot` gains `int m_demoteEnt = 0; float m_demoteUntil = 0;
  float m_lineHeldSince = -1; int m_lineHeldEnt = 0; float m_sidestepUntil = 0; float m_sidestepYaw = 0;` and
  `bool GunTargetInView( CBasePlayer *pl, float now, int exceptEnt ) const;` (a Seen enemy, not shield-blocked, `CanAimAt` with `ReactionNow`, within
  `kGunTargetRange`).
- `server/bot/tf_bot_perception.cpp`: D7.
- `server/bot/tf_bot_brain.cpp`: `BrainDecide` fills the new `TargetInfo` flags (blocked from `ShieldViewOf` + `BestThroughWeapon` + knife, or the frontal
  fallback; the exception; `demoted` from `m_demoteEnt`), logs a changed pick caused by the preference; `FightStep` adds the D5 side-step.
- `server/bot/tf_bot_shield_run.cpp`: `BestThroughWeapon` and the blocked test move into one helper `bool ShieldBlocked( CBasePlayer *pl, const ShieldView &sv,
  float dist )` used by the brain and `VsShieldStep`; `VsShieldStep` sets `gunTargetElsewhere` and applies the D3 demotion.
- `server/bot/tf_bot_grenade_run.cpp`: D4 (a), (b) and the lost-sight grace.

### 4.5 Logs (both builds)

- `TFBOT target slot=<n> pick=<ent> skipped-shield=<ent,...> why=prefer-hurtable` on a pick that the preference changed (at most 1/s per bot).
- `TFBOT vsshield ... note=gun-elsewhere` and `TFBOT vsshield slot=<n> demote=<ent> for=1.5 why=<close-in|fallback>`.
- `TFBOT throw slot=<n> kind=<k> result=aborted why=gun-target target=<ent>` (the existing abort line with the new reason).
- `TFBOT throw-skip slot=<n> why=gun-target` (at most 1/s) when `GrenadeOverGun` stops an opportunity.
- `TFBOT sidestep slot=<n> target=<ent> why=teammate-in-line dir=<left|right> dist=<u>`.

## 5. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/bot/tf_bot_combat.{h,cpp}` | 4.1 |
| fork | `game_shared/bot/tf_bot_grenade.{h,cpp}` | 4.2 |
| fork | `game_shared/bot/tf_bot_shield.{h,cpp}` | 4.3 |
| fork | `server/bot/tf_bot.h`, `tf_bot_brain.cpp`, `tf_bot_perception.cpp`, `tf_bot_shield_run.cpp`, `tf_bot_grenade_run.cpp` | 4.4 |
| fork | `server/bot/tf_bot_shield_test.cpp`, `server/bot/tf_bot_grenade_test.cpp` | new stages (7.2), test build only |
| fork | `client/tf_bot_selftest.cpp` | new self-tests (7.1) |
| fork | `TACTICAL_FORCE.md` | "Bots: the hurtable target first (P15bb.1)": D1-D5, the B1 cause |
| hl | `plans/2026-12-14_2026-12-18/p15bb1-.../` | implementation plan, evidence; gitlink bump |

## 6. Edge cases

- Only blocked holders in view: nobody is demoted, P15ba.8 as today (throws allowed: no gun target in view).
- Two gun targets and a blocked holder: the P15o score between the two gun targets.
- The holder lowers his shield (box on his back, front open): he becomes a gun target at the next 5 Hz view; the preference no longer skips him.
- A blocked holder who is the C4 carrier or a defuser: never skipped (edge case "keep their priority"); his tactic still follows D3 (no throw while a gun
  target is in view; CloseIn / FallBack demote him for 1.5 s unless he is defusing a planted bomb: a defuser is never demoted, the bot presses as for the VIP).
- as_ maps: Rebels see the VIP (shield, never demoted, x2) and an escort: the VIP unless the escort is much nearer (the P15ba.6 score); the VIP tactic is
  Press, so the Rebel keeps shooting at him.
- Bot blind (P15ba.9): sees nothing new; unchanged.
- A Group throw already in the pin pull when one enemy steps apart: still a Group throw (the plan decided it); it finishes or times out as today.

## 7. Tests

### 7.1 Self-tests (`client/tf_bot_selftest.cpp`, test build)

- `TestBotTargetShieldPreference`: a blocked holder at 300 u facing and shooting vs a plain enemy at 900 u -> the plain enemy; the same holder at 200 u
  (exception) -> the holder; the holder the only `shooting && facingMe` one, the other not shooting -> the holder; both blocked -> the P15o score (the
  nearer); the blocked holder is the VIP -> the VIP (x2) over an escort at the same distance; the VIP at 1900 u vs a shooter at 100 u -> the shooter (the
  bounded double kept); a blocked C4 carrier -> not skipped; `demoted` beats the exception but not `isVip`; an empty list -> -1; all flags false -> the old
  results (the four existing `TestBotVipTarget` cases repeated through the new path).
- `TestBotGrenadeOverGun`: every `Opportunity` x gun target in view (Group allowed both ways; Duel / Hunt / Route / Entry / Shield only without a gun
  target; None -> false).
- `TestBotShieldTacticGunElsewhere`: with `gunTargetElsewhere` the inputs that gave ThrowFrag / ThrowFlash / flank give AimExposed / ShootThrough when those hold,
  else (CloseIn is not reachable: `grenadeTooFar` counts as false) FallBack after the 2 ticks (non-VIP) or Press (VIP); without it every existing `TestBotShieldTactic` case is unchanged.
- Existing self-tests: unchanged and passing (`TestBotVipTarget`, `TestBotShieldTactic`, `TestBotGrenadeDecide`, `TestBotShieldNeverUsable`).

### 7.2 Server test stages (test build, `TFBOTSHIELDTEST` / `TFBOTGRENTEST ... ok|FAIL`)

- `tf_test_botshield <bot#> prefer <holder#> <other#>`: places the holder (shield in hand, facing the bot, 600 u) and an unshielded enemy (900 u); ok when
  the bot's target is `<other#>` within 1 s, it fires at him, and no `vsshield ... tactic=throw-*` line and no `throw-plan` appears for 5 s.
- `tf_test_botshield <bot#> close <holder#> <other#>`: the holder at 200 u: the holder is picked first; ok when, if the tactic becomes close-in or fallback,
  a `demote=` line follows and the bot fires at `<other#>` within 0.5 s.
- `tf_test_botshield <bot#> teammate <holder#>`: the holder is the bot's teammate with the shield in hand, an enemy 800 u away; ok when no `vsshield` line names
  the teammate and the bot fires at the enemy (sidestepping if the teammate is in the line).
- `tf_test_botgrenade <bot#> guntarget <enemy#>`: gives an M61, forces a Duel opportunity (`tf_dev_bot_throwwill 1`), and 0.3 s after the pin pull makes the
  enemy visible at 600 u; ok when `result=aborted why=gun-target` within 0.3 s of the sighting, the grenade count is unchanged, and the bot fires at him.
- `tf_test_botgrenade <bot#> grace`: the enemy hides for 0.2 s after a 4 s duel and reappears; ok when no `throw-roll why=duel` line is written.
- `tf_test_botgrenade <bot#> group`: two enemies 100 u apart in view: ok when a frag is planned and not aborted by `gun-target` (Group is allowed).

### 7.3 Existing tests that must change

None. Every new struct member is trailing with a default; `DecideGrenade` and `DecideVsShield` keep their branches when the new inputs are false.

### 7.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture)

1. Self-tests green (7.1 and every existing bot self-test).
2. **The human's scene (AC5)**, MP de_dust2_cz, `tf_mode tdm`, `+maxplayers 4`: the host on Special Force with the ballistic shield from a scratch profile
   (shield, Desert Eagle, knife, M61, flashbang), one hard Special Force bot beside him, one hard Rebel bot about 900 u ahead (the host stays more than 250 u
   from it). 3 trials of 20 s each. Pass: in each trial both bots fire at each other (`TFBOT fire` lines naming each other, `TFSHOT hit` lines), no
   `throw-plan` from either bot, no `vsshield ... tactic=throw-*` from the Rebel bot; screenshots of each bot firing (from the host's view and from the side).
3. **The friendly-bot cause**: the same scene, the host walks across the friendly bot's line every 2 s: `holdfire why=teammate-in-line` then `sidestep` lines; any
   `throw-plan why=duel` must be followed by `result=aborted why=gun-target` before a `result=thrown` (expected: none planned at all, thanks to the grace).
4. **Preference (AC1)**, MP de_dust2_cz `tf_mode classic`: `prefer`, `close`, `teammate` stages ok; the same on expert and easy bots.
5. **as_oilrig (AC6)**, the host is the VIP with the shield, an escort bot without a shield beside him, a Rebel bot at 800 u: the Rebel's target is the VIP
   (`TFBOT target ... vip=` line), tactic `press` or `aim-exposed`, it fires at him.
6. **Grenades still used (Q18)**: `tf_test_botgrenade guntarget`, `grace`, `group` ok; a 5-round de_dust2_cz match with 8 bots: `grenade-stats` show throws
   (`thrown` > 0) and every `result=thrown` with `why=duel|hunt|route|entry` happened while the bot had no gun target (no `fire` line from it in the 0.5 s before the
   release).
7. **Real-build smoke**: MP de_dust2_cz with 6 bots for 2 rounds and as_oilrig for 1 round, no `Host_Error`; SP fy_dust_c11 loads.

## 8. Risks

- Fewer throws overall (D4 removes throws at visible targets). P15ba.11 tuned the throw rate up because bots threw too rarely; the stats line of 7.4-6 shows the
  new rate. A follow-up retune is possible, not part of this task.
- The side-step (D5) near ledges: the floor trace refuses a step with no floor within 24 u below; a refused step keeps today's behaviour (hold fire).

## 9. Done when

7.1 self-tests pass; every 7.2 stage ok in the 7.4 runs, logs and screenshots in the evidence folder; x64 test and real builds succeed; the real-build smoke run is
clean; the fork PR is merged and tagged; the hl PR bumps the gitlink and adds the plan and evidence; TACTICAL_FORCE.md has the P15bb.1 section.
