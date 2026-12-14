# P15bb.1 implementation plan: bots shoot the enemy they can hurt; no needless grenade

Status: PLAN ONLY, waiting for the human's approval. No code written. Contract: `architecture-design.md` (D1-D8, sections 4-7); the human approved
it on 2026-12-14, including the decision to keep the 1.5 s ignore of a covered close shield holder (OQ-1.1 default: when his tactic would be
close-in or fall-back and another enemy can be shot, he is demoted for `kShieldDemoteTime` 1.5 s). Product spec: `description.txt`.

## 1. Branches, worktree, PR flow

- Worktree of `hl`: `D:\big-projects\hl-wt\p15bb1` (branch `features/p15bb1-bot-target-hurtable-enemy` from `main`). It has its own `dist`
  (built by `scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`); never the user's `dist\x64`, never kill the user's game.
- Fork `redplane/PrimeXT` (submodule `game/primext` in the worktree): branch `tf/p15bb1-bot-target-hurtable-enemy` from the tag `tf-base-222`
  (latest). PR into the fork `master`, merge, tag `tf-base-223`. Then the `hl` PR: gitlink bump to `tf-base-223`, this plan, evidence, a
  `features.md` row. Commit trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; PR bodies end with the Claude Code line.
- No engine edit, no mainui edit. No `description.txt` edit.
- Evidence and smoke runs: `TF_LOADOUT_DIR=<worktree>\.tools\loadout` (scratch profile), `scripts\run.bat` (1600x900), `TF_EXPECT_KIND=test`
  for test-build runs, no mouse capture and no focus steal (the opt-in `run.bat` switch left off).

## 2. Changes (exact paths, under `game/primext/` in the fork)

Pure (game_shared, unit-testable):
1. `game_shared/bot/tf_bot_combat.h/.cpp`: constants `kShieldPreferCloseDist` 250, `kShieldFrontalDeg` 60, `kShieldDemoteTime` 1.5; `TargetInfo` gains trailing
   `shieldBlocked`, `shieldException`, `demoted` (defaults false); new `TargetDemoted( t )`; `PickTarget` skips demoted candidates when at least one candidate
   is not demoted (all demoted -> all stay), scoring unchanged.
2. `game_shared/bot/tf_bot_grenade.h/.cpp`: `kGrenadeLostGrace` 0.6, `kGunTargetRange` 2500, `GunVsGrenadeIn`, `GrenadeOverGun( in )`. `DecideGrenade` untouched.
3. `game_shared/bot/tf_bot_shield.h/.cpp`: `ShieldFightIn::gunTargetElsewhere` (trailing, default false); `DecideVsShield` skips rules 3, 4 and the flank window with it.

Server:
4. `server/bot/tf_bot.h`: `SeenInfo::shieldCarry`, `SeenInfo::frontal`; `CTfBot` members `m_demoteEnt`, `m_demoteUntil`, `m_lineHeldSince`, `m_lineHeldEnt`,
   `m_sidestepUntil`, `m_sidestepYaw`; `GunTargetInView( pl, now, exceptEnt )`; `ShieldBlocked( pl, sv, dist )` declaration.
5. `server/bot/tf_bot_perception.cpp` (D7): the 5 Hz shield loop takes the two nearest Seen players that have a box; fill `shieldCarry` and `frontal`.
6. `server/bot/tf_bot_shield_run.cpp` (D1, D3): one helper `ShieldBlocked` (exposedMask 0, no through-shield gun, no knife reach) shared with the brain;
   `VsShieldStep` sets `gunTargetElsewhere`, applies the 1.5 s demotion for CloseIn / FallBack (never VIP, C4 carrier or defuser), logs.
7. `server/bot/tf_bot_brain.cpp` (D2, D5): `BrainDecide` fills the new `TargetInfo` flags and logs `target ... why=prefer-hurtable` (max 1/s per bot);
   `FightStep` side-step when `holdfire why=teammate-in-line` lasted 0.8 s (up to 64 u, hull and floor trace, never off a ledge, every difficulty).
8. `server/bot/tf_bot_grenade_run.cpp` (D4): `GrenadeStep` returns early when `!GrenadeOverGun`; Duel / Hunt need the target unseen 0.6 s; `ThrowStep`
   aborts in Draw / Aim / Pull with `why=gun-target` (not for a Group throw; pin goes back in). `throw-skip` log (max 1/s).
9. Test build only (`#ifdef TF_DEV_TESTS`): `server/bot/tf_bot_shield_test.cpp` (stages `prefer`, `close`, `teammate` of `tf_test_botshield`),
   `server/bot/tf_bot_grenade_test.cpp` (stages `guntarget`, `grace`, `group` of `tf_test_botgrenade`), `client/tf_bot_selftest.cpp` (7.1 tests, registered in the self-test run).
10. `TACTICAL_FORCE.md`: section "Bots: the hurtable target first (P15bb.1)": D1-D5, the B1 cause, the log lines.

No new file in a CMake list is expected (all files exist); to be checked at the first build. No FGD change (no weapon). No weapon, loadout, back-weapon,
ground, ballistics or as_ ban rows (no new weapon). No `tf_version.h` change. No DB, no env variable, no new cvar in the real game.

## 3. Test cases

### 3.1 Self-tests (`client/tf_bot_selftest.cpp`, test build)

`TestBotTargetShieldPreference` (pure `PickTarget`), each case a separate assert:
- blocked holder 300 u facing + shooting vs plain enemy 900 u -> plain enemy (skip);
- same holder at 200 u (exception) -> the holder;
- holder is the only `shooting && facingMe` -> the holder;
- both blocked -> P15o score (the nearer); one blocked, one plain, both beyond exception -> plain;
- blocked holder is VIP -> VIP (x2) over an escort at the same distance; VIP at 1900 u vs shooter at 100 u -> the shooter (bounded double kept);
- blocked C4 carrier and blocked defuser -> not skipped;
- `demoted` beats the exception but not `isVip` (and not C4 / defuser through `TargetDemoted`);
- all candidates demoted -> all candidates again (nearest by score);
- empty list -> -1; all new flags false -> old results (the four `TestBotVipTarget` cases through the new path);
- teammate case (AC3, pure level): a list holding only hostile candidates; a "teammate holder" is never a candidate (documents the filter).
`TestBotGrenadeOverGun`: every `Opportunity` x gunTargetInView {true,false}: Group true both ways; Duel/Hunt/Route/Entry/Shield true only with no gun target; None false.
`TestBotShieldTacticGunElsewhere`: with `gunTargetElsewhere` the inputs that gave ThrowFrag / ThrowFlash / flank give AimExposed / ShootThrough where those
hold, else FallBack after 2 ticks (non-VIP) or Press (VIP); without it every existing case is unchanged (repeat a sample of `TestBotShieldTactic` rows).
Existing tests (`TestBotVipTarget`, `TestBotShieldTactic`, `TestBotGrenadeDecide`, `TestBotShieldNeverUsable`, all bot self-tests): run, unchanged, must pass.

### 3.2 Server stages (test build; each prints `TFBOTSHIELDTEST` / `TFBOTGRENTEST ... ok|FAIL`)

- `tf_test_botshield <bot#> prefer <holder#> <other#>`: holder (shield in hand, facing the bot, 600 u) + plain enemy 900 u; ok when the target is `<other#>`
  within 1 s, the bot fires at him, and no `tactic=throw-*` and no `throw-plan` for 5 s.
- `... close <holder#> <other#>`: holder 200 u picked first; ok when, after close-in / fall-back, a `demote=` line follows and the bot fires at `<other#>` within 0.5 s.
- `... teammate <holder#>`: teammate holds the shield, enemy at 800 u; ok when no `vsshield` line names the teammate and the bot fires at the enemy (side-steps when in line).
- `tf_test_botgrenade <bot#> guntarget <enemy#>`: M61 given, Duel forced (`tf_dev_bot_throwwill 1`), enemy made visible 0.3 s after the pin pull at 600 u;
  ok when `aborted why=gun-target` within 0.3 s, grenade count unchanged, bot fires.
- `... grace`: enemy hides 0.2 s after a 4 s duel; ok when no `throw-roll why=duel` line.
- `... group`: two enemies 100 u apart in view; ok when a frag is planned and not aborted by `gun-target`.
Branch coverage: every new branch of `PickTarget`/`TargetDemoted`, `GrenadeOverGun`, `DecideVsShield` (gunTargetElsewhere on/off, VIP/non-VIP, 2-tick rule),
the D1 blocked test (exposed part, through-gun, knife reach, no view with frontal fallback), D3 demotion (CloseIn, FallBack, VIP, defuser), D4 (a)(b) and
grace, D5 (clear side, no floor, teammate on the side, no side free) is covered by the self-tests (pure parts) plus the stages above; the ledge refusal of
D5 and the no-view frontal fallback are checked by a server stage line each inside `prefer` / `teammate` runs (assert the `sidestep` / no-step outcome), and
if one proves untestable it is reported, not hidden.

### 3.3 Existing tests touched
None (every new struct member is trailing with a default). If one must change, I stop and ask.

## 4. Evidence runs (test build, worktree dist; logs and screenshots in `plans/.../p15bb1-.../evidence/`, small images only)

1. Self-tests green (new + all existing bot self-tests).
2. **The human's scene (AC5)**: MP de_dust2_cz, `tf_mode tdm` (team rounds default; `tf_mode classic` only where respawns are needed), `+maxplayers 4`; host
   Special Force with the ballistic shield from a scratch profile (shield, Desert Eagle, knife, M61, flashbang), one hard friendly bot beside him, one hard
   Rebel bot ~900 u ahead (host > 250 u from it). 3 trials x 20 s. Pass: both bots fire at each other (`TFBOT fire`, `TFSHOT hit`), no `throw-plan` from
   either, no `vsshield ... tactic=throw-*` from the Rebel. Screenshots of each bot firing (host view and side).
3. **Friendly-bot cause**: same scene, host crosses the friendly bot's line every 2 s: `holdfire why=teammate-in-line` then `sidestep`; any `throw-plan why=duel`
   is followed by `aborted why=gun-target` before `thrown` (expected: none planned, thanks to the grace).
4. **Preference (AC1)**, `tf_mode classic`: `prefer`, `close`, `teammate` stages ok; repeated on expert and easy bots. Also a before/after contrast: the
   same scene on `tf-base-222` (control build) shows the bug (grenade or `canAim=false`), the new build does not. If the control build cannot be rebuilt
   cheaply I report that instead.
5. **as_oilrig (AC6)**: host is the VIP with the shield, an escort bot without one, a Rebel bot at 800 u: Rebel targets the VIP (`TFBOT target ... vip=`),
   tactic `press` / `aim-exposed`, fires at him.
6. **Grenades still used (Q18)**: stages `guntarget`, `grace`, `group` ok; 5-round de_dust2_cz match with 8 bots: `grenade-stats` show `thrown` > 0 and no
   duel/hunt/route/entry throw with a `fire` line from that bot in the 0.5 s before release.
7. **Real-build smoke** (`scripts\build-game.bat x64`): MP de_dust2_cz 6 bots 2 rounds, as_oilrig 1 round, no `Host_Error`; SP fy_dust_c11 loads. A test-build
   smoke of the same is run as well.

Both SP and MP: bots are MP-only (D8, the agreed exception); SP gets the load smoke only, NPC code untouched.

## 5. Order of work
1. Worktree, fork branch, builds of engine and test game (baseline passes).
2. Pure code (items 1-3) with self-tests first; run them.
3. Server code (items 4-8), then test stages (item 9); build test + real, fix warnings.
4. Evidence runs 2-7; review screenshots against the scene before claiming a pass.
5. TACTICAL_FORCE.md; fork PR, merge, tag `tf-base-223`; hl PR (gitlink, plan, evidence, features.md row), merge after tests pass (agents may merge own PRs).

## 6. Risks / open points
- Fewer throws overall (D4); the stats line in 4.6 shows the new rate; a retune is a follow-up, not in this task.
- D5 side-step near ledges: refused when no floor within 24 u below, then today's hold-fire stays.
- OQ-1.1 resolved by the human: keep the 1.5 s demotion (one branch in D3 if he reverses).
- Environment variables: none new. DB diagram: not applicable.

---

## Implementation result (2026-12-14 / 15)

Fork PR https://github.com/redplane/PrimeXT/pull/224 (merged, tag `tf-base-223`). Files as planned (section 2), plus the test-build helpers `rifle` and `scene` (`tf_test_botshield`) and the accessors `TestTargetEnt`, `TestDemotes`, `TestSidesteps`, `TestForceDuel` (test build only). No FGD, loadout, weapon-data, version, environment-variable or database change.

### Self-tests (test build, de_dust2_cz, final code)
`tf_bot_selftest` 651 passed, 0 failed (623 before: +28 checks in `TestBotTargetShieldPreference`, `TestBotGrenadeOverGun`, `TestBotShieldTacticGunElsewhere`); `tf_grenade_selftest` 181, `tf_weapons_selftest` 1147, `tf_loadout_selftest` 211, `tf_vip_selftest` 72, `tf_mode_selftest` 179, all 0 failed. No existing test changed. (`evidence/extract-p15bb1_selftests.txt`)

### Evidence (test build, own worktree dist, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=.tools\loadout`; extracts in `evidence/`, full logs in the worktree `.tools/evidence-logs`)
1. **The human's scene** (`p15bb1_scene`, `_apart`, `_scene_shots`; MP de_dust2_cz `tf_mode tdm`, host crouched behind the ballistic shield, friendly bot 3 beside him, enemy bot 2 at 500 u, hard bots with an AK-47, grenades kept). Bot 2 picks the friendly bot and skips the holder (`TFBOT target slot=2 pick=3 skipped-shield=1 why=prefer-hurtable`), both bots fire at each other and both lose health. With the friendly bot 200 u from the host: 3 of 3 trials, no throw-plan from the friendly bot; the enemy bot planned one Group frag in one trial (the friend had walked within 150 u of the host: a Group, Q18) and aborted it (`enemy-near`). With the friendly bot 55 to 97 u from the host (bunched, inside the 150 u group radius) the enemy bot threw a frag in 2 of 3 trials: once a **Hunt** throw at the friend (the friend was out of sight behind the host: "behind cover") and once a **Group** throw at the pair (`why=group`); in the third trial it only shot. Both are allowed by design D4 / Q18, see the open point below.
2. **The friendly-bot cause (Bug B1)**: found by reading the code (design section 1) and confirmed in the stages: `grace` (a 4 s duel lost 0.2 s ago, enemy back in plain view 0.3 s later): no Duel opportunity formed, nothing thrown; `GRACE-CONTROL` (enemy stays hidden): the same duel forms `throw-roll why=duel` after the 0.6 s grace and throws; `guntarget` (pin pulled at a hidden enemy, enemy steps into plain view at 600 u): `result=aborted why=gun-target`, the grenade count unchanged, then `TFBOT fire`.
3. **Preference (AC1)**: `prefer`, hard: target = the plain enemy, `skipped-shield=<holder>`, fired, other lost health, no throw; expert: the same; easy: target right, fired, no throw, no hit in 10 s (easy accuracy, P15bb.3). `close` (holder at 200 u): the holder is demoted (`vsshield ... demote=2 for=1.5`, 7 times in 10 s) and the bot shoots the other enemy.
4. **Teammate (AC3, D5)**: `p15bb1_teammate`: the holder is a teammate: no `vsshield` line names him; `holdfire why=teammate-in-line`, `sidestep ... dir=left dist=64`, then `TFBOT fire`.
5. **as_oilrig (AC6)**: Rebel bot 3 sees the VIP (bot 2, shield, 470 u) and an escort without a shield (394 u): `TFBOT target slot=3 vip=2 ...`, tactic `press`, it fires at the VIP.
6. **Grenades still used (Q18)**: `group` stage: two enemies 100 u apart, frag thrown `why=group`. An 8-bot de_dust2_cz bomb-defuse match (about 8 minutes, rounds 1 to 5): 3 M61 and 2 flashbangs thrown (why duel, entry, route), 1 throw aborted `why=gun-target`, 1 `team-flash`, 1 `enemy-near`; no Host_Error.
7. **Real build**: MP de_dust2_cz bomb-defuse, 6 bots, 2 rounds; MP as_oilrig 6 bots, 2 rounds; SP fy_dust_c11 loads: no Host_Error or Sys_Error (`evidence/extract-p15bb1_real_*.txt`).

Screenshots (not committed, large): host view behind the shield with the enemy bot firing (muzzle flash, tracer); side view of bot 2 firing with the AK-47 (muzzle flash); side view of bot 3 (a pistol in hand at that instant, not a firing frame; its fire is in the log).

### Deviations from the plan / design
- **D3 demotion also on "nothing":** with `gunTargetElsewhere` close-in is unreachable and fall-back waits 2 ticks, so the holder is demoted at once when his tactic is fall-back, close-in or `nothing` (log `why=nothing`), not only after fall-back.
- **Defuser:** perception does not report a defuser (`TargetInfo.defusing` is false at every call), so "never demoted" covers the VIP, the C4 carrier and (in `TargetDemoted`) the `defusing` flag, but no bot sets it yet.
- **D4 (a)** is checked right after the opportunity forms (before the roll), not before forming: the same result, because a non-Group opportunity forms only with no enemy in view.
- **D5** also moves a `SetStand` test bot (the stage bots) so the stage can show the step.
- **Not done:** the control build on `tf-base-222` that shows the bug before the fix (a second full vcpkg build); the before/after is argued from the code (section 1 of the design) and the `GRACE-CONTROL` run. The hit-based checks use the distance 600 to 400 u (hard bots rarely hit at 900 u today: P15bb.3).
- Placement failures of the test stages (`prefer`, `scene`) depend on where the bots spawn and show as `FAIL` lines in some runs; the runs cited above are the ones that placed.

### Open point for the human (not changed)
Q18 lets a bot throw at **2 or more enemies bunched within 150 u**. In the human's scene the human and the friendly bot stand next to each other, so an enemy bot may throw a Group frag at the pair instead of shooting (1 of 3 trials at 55 u, a Hunt throw in another). If the human wants guns only in that scene, the Group rule needs a refinement (for example: no Group throw at a pair when one of them is a gun target the bot is already shooting); this is a one-line change in `GrenadeStep`, not made without his decision.

---

## P15bb.1a: no Group throw while the bot has a gun target (human 2026-12-15, Q18 refined)

The open point above is decided: a bot never plans or keeps a Group (bunched) grenade throw when it is already shooting a gun target. Fork PR https://github.com/redplane/PrimeXT/pull/225 (merged, tag `tf-base-224`).

- **Change:** `GunVsGrenadeIn.shootingGroupMember` (`tf_bot_grenade.h/.cpp`): a Group is refused while it is set; `CTfBot::ShootingGunTarget` (`tf_bot_grenade_run.cpp`): the bot's current target is a Seen gun target within 2500 u, not a shield holder it cannot hurt (the 0.22 s reaction before the first shot counts: a first version that required a shot already fired still let a throw be planned in the first trial); used in `GrenadeStep` (no plan) and in `ThrowStep` (a Group throw aborts with `why=gun-target`).
- **Test:** `TestBotGrenadeOverGun` +1 case; `tf_bot_selftest` 652 passed, 0 failed; the other self-tests unchanged (181 / 1147 / 211 / 72 / 179, all 0 failed).
- **The human's scene**, friendly bot 55 to 74 u from the host, 3 trials (`evidence/extract-p15bb1a_scene.txt`): no `throw-plan` from either bot, both bots fire at each other in every trial (`TFBOT fire slot=2 target=3`, `slot=3 target=2`), no grenade thrown. One trial's `scenecheck` printed FAIL only because the friendly bot lost no health in 15 s (no hit), not because of a throw.
- **The `group` stage** (two plain enemies 100 u apart in plain view): now no throw (`groupcheck ... thrown=0 FAIL` is the expected new result: the bot shoots them). A Group throw still happens only when the bot's target is not a gun target, for example every bunched enemy is a shield holder it cannot hurt; that case is covered by the pure self-test, not by a live stage.
- **Real build smoke:** MP de_dust2_cz, bomb-defuse, 6 bots, 2 rounds: no Host_Error (`evidence/extract-p15bb1a_real_mp.txt`).
