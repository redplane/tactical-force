# P15ba.10 - Bots carry and throw M61 grenades and flashbangs: implementation plan

Developer, 2026-12-13. Design: `architecture-design.md` (READY, no open questions). The human approved the description and the design and delegated the plan gate ("I only care about the final result"): the plan is approved and was implemented without a stop.

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ba10-bot-grenades` from tag `tf-base-219`, PR into `master`, merge, tag `tf-base-220`.
- `hl`: `features/p15ba10-bot-grenades` from `origin/main`: gitlink `game/primext` -> `tf-base-220`, this plan + evidence (cfgs and log extracts, no screenshots), the `features.md` row.

## Changes (fork)
- `game_shared/bot/tf_bot_grenade.{h,cpp}` (new, pure, both DLLs): `ThrowWill`, `Opportunity`, `GrenadeKind`, `DecideGrenade`, `FragSafe`, `PickFlashLanding`, `GrenadeViewPitch` (closed form, the low arc, from `tf_grenade::ThrowVelocity`'s own speed), `GrenadeArc`, `AimPointFor`, `SpotTaken`, `BotGrenadeCounts`, the constants of design 3.2.
- `game_shared/bot/tf_bot_types.h` (`TaskId::ThrowGrenade` appended before `Count`), `tf_bot_tasks.cpp` (`DefaultDesire( ThrowGrenade )` 88).
- `server/bot/tf_bot_grenade_run.cpp` (new): `GiveRoundGrenades`, `NoteKnown`, `GrenadeStep` (the four opportunities, the roll, the landings), `FragLandingFor`, `FlashLandingFor`, `SolveAim` (the traced flight), `ThrowSafe`, `PlanThrow`, `AbortThrow`, `StartPush`, `ThrowStep`.
- `server/bot/tf_bot.{h,cpp}`, `tf_bot_brain.cpp`: the members and state, `ThrowGrenade` dispatch, the weapon step leaves the grenade in hand during a throw and takes a gun after it, the abort when another task preempts, the state reset in `ClearKnowledge`, task name `throw`.
- `server/bot/tf_bot_manager.{h,cpp}`: the team spot table (`MarkSpot`, `SpotTaken`, cleared at the round start), `GiveBotKit` (grenades, then the rolled primary) at the three give moments; test cvars `tf_dev_bot_throwwill`, `tf_dev_bot_throwhold`.
- `server/bot/tf_bot_grenade_test.cpp` (new, test build): `tf_test_botgrenade`.
- `server/tf_player_grenade.cpp`: the `TFGREN explode` log line gains `at=(x y z)` (evidence).
- `client/tf_bot_selftest.cpp` (test build): `TestBotGrenadeDecide`, `TestBotFragSafe`, `TestBotFlashLanding`, `TestBotGrenadePitch`, `TestBotThrowWill`, `TestBotSpotTaken`, `TestBotGrenadeGive`.
- `TACTICAL_FORCE.md`: "Bot grenades (P15ba.10)".
- No CMake edit (globs). No FGD, loadout catalogue, data file, version, weapon. No database. No environment variable. No new cvar in the real game.

## Tests
- Self-tests: the seven new suites (all gates and branches of the pure rules), run by `tf_bot_selftest`.
- Live `tf_test_botgrenade` stages (`TFBOTGRENTEST`): give, frag, flash, unsafe, friend, spam, abort (see the header of `tf_bot_grenade_test.cpp`).
- Existing tests touched: none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=.tools/loadout/p15ba10`, `TF_NO_MOUSE=1`, 1600x900 via `run.bat`; cfgs and extracts in `evidence/`; screenshots under `.tools/shots/p15ba10`, not committed)
1. Self-tests (`p15ba10_selftests.cfg`, `selftests-summary.txt`, `extract-selftest-grenade.txt`): `tf_bot_selftest` 539 passed, 0 failed (was 485: 54 new checks); `tf_grenade_selftest` 181, `tf_weapons_selftest` 1147, `tf_loadout_selftest` 211, `tf_vip_selftest` 72, `tf_mode_selftest` 179, all 0 failed. `TestGrenadeRegistry` ("a bot rates a grenade 0") untouched and green.
2. MP de_dust2_cz, `tf_mode classic`, 4 bots (`p15ba10_frag.cfg`, `extract-frag.txt`), the controlled `tf_test_botgrenade` stages, every one ok: `give` 2 + 2; **frag** (400 u, target out of view, a team report): `throw-plan ... impact-err=4`, thrown, burst 48 u from the target (`TFGREN explode at=`), target damage 129, thrower undamaged and not flashed; **flash** (round a corner): thrown, target flash img 0.78, thrower img 0, then the push (`push after=flash`, the thrower 43 u nearer in 0.5 s); **unsafe** (target 200 u away): `frag-landing=0 (self-blast)`, nothing thrown; **abort** (target steps in at 220 u during the pin pull, `tf_dev_bot_throwhold 6`): `result=aborted why=enemy-near`, nothing thrown, the M61 count unchanged. Screenshots: the thrower's view of the target and the pushing bot walking into the room of the flashed one (`shot0068`, `shot0072`).
3. MP de_dust2_cz bomb rounds, 8 bots, 4 minutes (`p15ba10_dust.cfg`, `extract-dust.txt`): **friend** (a teammate beside the target): the valid frag landing is refused (`team-blast`); **spam** (two teammates side by side, one M61 target): exactly one throw (`bot 2 thrown=1 bot 4 thrown=0`, burst 25 u from the target); the opportunity kinds rolled in play: hunt 17, group 7, route 3 (`TFBOT test route-enemy` puts a team report on the bot's own path); duel was seen in an earlier run of the same cfg (5 rolls, one flashbang thrown); natural throws are rare because the frag window is 347 to 470 u and most hunts end beyond it (`throw-skip ... frag-landing=0`). No bot was hurt or flashed by its own or a teammate's grenade in the final run (no `TFBOT flashed` on a thrower, no friendly `TFBOT damaged`).
4. MP as_oilrig, 8 bots (`p15ba10_oilrig.cfg`, `extract-oilrig.txt`): every non-VIP bot `m61=0 flashbang=2 banned=1` (7 round + 8 spawn lines), the bot VIP `m61=1 flashbang=1`; a controlled flash at a foe round a corner: thrown, target flash img 0.76, thrower unflashed; a bot that planned a flash had it aborted by the release check (`why=blocked`, nothing thrown).
5. fy_dust_c11 MP (`p15ba10_fy.cfg`, `extract-fy.txt`): every bot `m61=0 flashbang=0`.
6. Real build smoke (`scriptsuild-game.bat x64`, kind `game`): MP de_dust2_cz with 8 bots, 3 minutes (`extract-real-mp.txt`) and MP as_oilrig (`extract-real-oilrig.txt`): the `TFBOT grenades` lines as above, opportunities rolled, no `Host_Error` / `Sys_Error`; SP fy_dust_c11 loads (`extract-real-sp.txt`).

## Deviations from the design (found by the evidence)
- `GrenadeViewPitch` is the closed form of the low arc (not a bisection), and `GrenadeViewPitch` / `GrenadeArc` take the eye height above the feet (the real release height depends on it).
- The abort distance for "an enemy appears in view" is 300 u (`kThrowAbortSeenDist`), not 400: the frag window starts at 347 u.
- Landing rules added by the evidence: the first landing must be on a flat floor (normal z >= 0.98; a slope rolled the grenade into a pit), the line from it to the landing must be clear (a window bounced a flash back onto its thrower), a frag lands no nearer than 0.75 x the blast radius, and the blast needs a clear line from the first landing to the enemy; the flight is traced against bodies for its first 0.3 s (a teammate beside the thrower bounced a frag) and traced again at the release along the current view (`why=blocked`).
- The team spot is reserved at the plan (7 s), then refreshed at the release (4 s): two teammates deciding in the same moment no longer both throw.
- The push after a flashbang lasts 0.7 x its effect time (3.5 s), at least 1.5 s; after an M61 6 s; a group frag has no push.
- A throw that a higher task ends after the release logs `TFBOT throw ... end why=` (developer 2), not `aborted`.
- `tf_test_botgrenade` stages beyond the design: `scan` (every waypoint node in turn), `friend`, `twin`, `routeknown`, `reset`, `quiet`; `known` uses `KnowSource::Team` (a real heard noise overwrote the single Heard slot); `TFGREN explode` and `bounce` log lines gain `at=(x y z)`.
- No existing test changed; the `RateWeapon` grenade row stays 0 (the comments say the ThrowGrenade task selects a grenade by name).
