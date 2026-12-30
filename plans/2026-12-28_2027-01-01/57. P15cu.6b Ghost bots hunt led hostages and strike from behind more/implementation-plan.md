# P15cu.6b Ghost bots hunt led hostages and strike from behind more - implementation plan

Follow-up of task 53. No approval gate (human: "I only care about the final result"). Branches: PrimeXT `tf/p15cu6b-ghost-hostage-hunt` from `tf-base-460`; `hl` `features/p15cu6b-ghost-hostage-hunt`. Multiplayer only (bots, Ghost match).

## Analysis of the task 53 logs (the baseline, `tf_dev_ghost_sneak 1`, 4 maps, 214 engagements)

First knife hit of an engagement, by the reason the attack started (`TFBOT ghost-attack why=`), and how many landed from behind:

| why | first hits | from behind |
|---|---|---|
| group-flash (charge at the players a mate's flashbang blinded) | 54 | 12 (22 %) |
| low-health-push (P15cl.6, a wounded ghost with mates pushes) | 46 | 5 (11 %) |
| fight-back (the ghost was hit first, within 10 m) | 37 | 0 |
| side (the back was watched, or the target turned during the dash) | 27 | 6 (22 %) |
| busy (target reloading, planting, defusing) | 19 | 0 |
| flash-guess (own flashbang) | 17 | 7 (41 %) |
| behind | 10 | 5 (50 %) |
| vip | 3 | 0 |

So a third of the first hits are charges at blinded players, and a fifth are charges at busy ones: the bot ran straight at them and swung from wherever it arrived. The
fight-back (the ghost was shot first) and the low-health push are fights the design keeps (P15cf.10, P15cl.6).

## Design

| # | Decision |
|---|---|
| D7.1 | **Hostage hunt (cs_, Ghost):** `GhostHostagePick` (10 Hz, in `GhostRebelStep`): among the hostages `ControlOf == LedBySf` the bot has seen (a clear line within 25 m; kept 4 s after) it takes the nearest and asks the Rebel hunters' own rule: `tf_bot::GhostHuntsHostage( leaderReachable, true, lastHostage, zoneDist )` = `HunterPick == Hostage`. `leaderReachable` = the mission pick of the step is the hostage's leader and `MayStartApproach( watchers )`. Once on it the hunt goes on while the reason lasts (last hostage with none rescued, or within 5 m of a zone); it gives up after 25 s and rests 10 s. Not while the bot is hit, guessing blind, pushing, fleeing, or a known player is within 2.5 m (the normal fight takes over). Log `TFBOT ghost-target slot target=<hostage> why=hostage-hunt hostage=1 leader last zone dist`. |
| D7.2 | **Strike safety:** the knife is pressed only while `tf_bot::MayStrikeHostage( ControlOf( hostage ))` (= Led by Special Force) holds at that frame; the hunt is dropped otherwise (the leader died: the hostage is Lost and protected, `RebelProtects`). A protected hostage in the line of the swing holds it (`HostageInLineOfFire`). The win order is the existing one (`tf_round_rules::DecideHostage`: the last hostage killed while Special Force leads it = Rebels win). |
| D7.3 | **Wait and pace:** `HostageHuntMayGo( watchers, zoneDist )`: two or more Special Force players who see the way in -> wait (hold, crouched, log `ghost-wait ... hostage=1`, switch after 4 s), except within 5 m of a zone. The bot walks to the point 64 u behind the hostage (`SidePoint( Back )` of the hostage's yaw), walks (silent, 68.75 u/s) within 10 m (crouches when a watcher sees the way), runs the last 96 u, or all the way when the last hostage is within 10 m of a zone. Then it closes in with the knife through `DecideMeleeFire` (the same reach rule as the knife fight) and logs `ghost-hostage action=swing rear= behind=`. |
| D7.4 | **Back arc of a blind or busy target (AC3):** `WantsBackArc( blindLeftS, planting )` = planting, or blinded for at least 1 s more. A guessed-blind player (flashbang, own or a mate's) with 1 s or more left is not charged from where the bot stands: it runs round to his back (`g.arcRun`, the side point at the run) and swings when `InSideArc( Back )` holds, or at once when less than 1 s is left. A player busy planting or defusing is struck from his back by the normal approach (`arcGate`). Log `TFBOT ghost-arc slot target left dist off side`. |
| D7.5 | **Ambush kills (AC4):** an ambusher in place does not chase a passer (a walker is as fast as the run): it runs to the point where he will be when it arrives (3 iterations of `P = T + v * dist / 147.5`, at most 2 s ahead) and swings when he is outside his view cone (side or back). The ambush board builds one route Special Force spawn -> Rebel spawn and, on a map with bomb sites, one route to each of the first two sites; the bots take the least watched route (`TFBOT ghost-ambush ... route=<k>`). |
| D7.7 | **Strike arc (AC3):** a swing at his back starts only within 30 degrees of straight behind (`InStrikeArc`, `kStrikeBackHalfDeg`); the 45 degree rear arc of the damage rule let the dash start at its edge, and 7 of 24 stealth swings of the task 53 logs hit 45-60 degrees off his rear. One watcher no longer sends the bot to his side (`preferredWatched`: two or more); a target reloading more than 2.5 m away is struck from his back like a planting one. |
| D7.8 | **Circle to his back in a fight (AC3):** in the shared knife fight (`MeleeFightStep`) a ghost cutting at a Special Force player strafes at the run round him toward his back while it swings, until it is within 30 degrees of straight behind. This is the lever that moved the share of all knife hits (fights the bot was pulled into: fight-back, low-health push, a blind player that turns). |
| D7.9 | **Hostage safety, wider:** the knife fight holds a swing when any hostage is within reach (`HostageInMeleeLine`: a ghost hits a Special Force-led hostage only under D7.1); a Rebel bot throws no flashbang where the burst would hurt a hostage it must protect (`tf_flashbang::Damage` over the walls, 3.5 m slack for the roll; `TFBOTH holdflash`): a held hostage 3.3 m from the target lost 11.7 of 100 to a ghost's flashbang in the first stage run. The hostage's place is known to the ghost while it sees its leader (within 6 m of him), and kept 6 s. |
| D7.6 | **Baseline switch:** test-build cvar `tf_dev_ghost_b` (default 1); 0 restores the tf-base-460 behaviour of D7.1, D7.4, D7.5 (the evidence's before column). The real game has no switch. |

## Changes (PrimeXT)

- `game_shared/bot/tf_bot_ghost_sneak.{h,cpp}`: `kBlindArcMinS`, `kHostageHunt*`, `GhostHuntsHostage`, `MayStrikeHostage`, `HostageHuntMayGo`, `WantsBackArc`.
- `server/bot/tf_bot.h`: `GhostRebel` fields (`hostEnt`, `hostPos`, `hostBackPt`, `arcRun`, ...), `GhostHostagePick`, `GhostHostageMove`.
- `server/bot/tf_bot_ghost_run.cpp`: the pick and the move (D7.1-D7.3), the arc (D7.4), the intercept (D7.5), the strike arc (D7.7), `tf_dev_ghost_b`.
- `server/bot/tf_bot_brain.cpp` (`MeleeFightStep`: the hostage hold, the circle, D7.8, D7.9), `server/bot/tf_bot_perception.{h,cpp}` (`HostageInMeleeLine`), `server/bot/tf_bot_grenade_run.cpp` (the flash hold, D7.9).
- `server/bot/tf_bot_ghost_ambush.cpp`: routes to the bomb sites, the route spread (D7.5).
- `server/bot/tf_bot_ghost_rebel_test.cpp`: the `hostage <last|held|escort>` and `check hostage hit|safe` stages, `tf_dev_ghost_b`.
- `client/tf_bot_selftest.cpp`: `TestGhostHostageHunt`.
- `TACTICAL_FORCE.md`: the ghost bots section.
- `hl`: this folder (`evidence.md`), the gitlink.

## Tests

- `TestGhostHostageHunt` (new, `tf_bot_selftest`, 20 checks incl. `InStrikeArc`): `GhostHuntsHostage` (last wins over a reachable leader; a reachable leader first even next to the zone; leader out of reach + zone 5 m inclusive / 5.1 m; unreachable hostage; NaN zone), `MayStrikeHostage` (led by Special Force only, the other 7 states refused), `HostageHuntMayGo` (0 / 1 / 2 watchers, 5 m of a zone, NaN), `WantsBackArc` (1 s inclusive, 0.99 s, planting, NaN).
- `tf_test_ghostrebel hostage last` + `check hostage hit` (the last led hostage is hunted from behind and killed: the Rebels win `last-hostage-killed`); `hostage held` + `check hostage safe` (a held hostage next to the target loses no health); `hostage escort` + `check hostage nohunt` (another hostage lives: the leader is the target, the hostage is never hunted); `ambushmove 10` (a walking passer is intercepted: `ghost-ambush-hit`, before / after with `tf_dev_ghost_b`).
- Existing stages `side`, `group`, `sneak`, `flank`, `freeze`, `ambush`, `cf10_a/d/e` re-run; no existing test is changed.
- Bot rounds, before (`tf_dev_ghost_b 0`) / after (`1`): the task 53 method (`evidence.md`).

## Existing tests touched

None.

## Database / environment

None.
