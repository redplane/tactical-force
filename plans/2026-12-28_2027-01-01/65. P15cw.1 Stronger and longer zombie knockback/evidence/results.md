# P15cw.1 evidence (2027-01-01)

Own worktree and dist, test build, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `tf_mode zombie`, de_dust2_cz, bots, `tf_dev_zombie_pick 2` (a bot is the first zombie), `tf_dev_bot_hold_move -1`. Fork PR redplane/PrimeXT#479, tag `tf-base-478` (master `tf-base-477` merged in first).

- Self-tests, merged tree: 59 suites, 12605 passed, 0 failed (`selftests-merged.txt`); `tf_zombie_selftest` 298 passed on the branch (was 264 + the new TestZombieShoveByKind), `tf_nemesis_selftest` 91 passed.
- Live: `tf_test_zombie knock` 12 / 0 (`merged-knock.txt`: 265.7 u/s, 354.3 frag, 66.4 floor, 0.75 s interval, stagger over after 0.3125 s); `knock guns` 12 / 0 (`merged-guns.txt`: real M3 pull 90 damage -> 465.1 u/s, Glock bullet 27 -> 191.3, AWP bullet 114 -> 318.9); `knock climb` 6 / 0; `tf_test_nemesis shove bullet` 212.6 u/s and `blast` 283.5 u/s, 3 / 0 each (`merged-nem.txt`).
- Step back, `tf_test_zombie stepback 5 <kind>` (new: a still zombie bot 6 m from a godded human is hit once, then holds forward at the human; the farthest he gets from where he stood within 0.6 s; deterministic, 5 runs):

| gun | before (tf-base-474 constants) | after |
|---|---|---|
| rifle (30-damage bullet) | 0.33 m (12.8 u) | 0.66 m (25.8 u) |
| shotgun (real 6-pellet M3 pull) | 0.33 m (13.0 u) | 1.79 m (70.3 u) |
| pistol (new) | - | 0.48 m |
| sniper (new) | - | 0.92 m |

  The old shove knew no weapon: the shotgun equalled the rifle.
- `tf_test_zombie chase` (rifle in hand in every run, a bullet of 30 every 0.1 s, skill runs excluded): control 3.48 s (7.18 m/s closing); with shots before 6.32 s (3.96 m/s, 45 % of his closing speed lost, 3 valid runs), after 8.39 s (2.98 m/s, 58 % lost, 3 valid runs of 12: the skill ran in the others).
- Real build: `scripts\smoke-map.bat de_dust2_cz 40` logcheck OK; a Zombie match with 3 bots (about 6000 frames) on the real game, logcheck `--quiet` OK, no Host_Error.
- Note on the design's order test: the design said the shotgun is above every other kind's push "at the same damage from 30 up"; by its own table a 30-damage shotgun pull (232.5 u/s) is below a 30-damage rifle (265.7) or sniper bullet, so the self-test checks the order from 60 damage (the shotgun's full damage) and the maxima.
- Files changed in the fork: `game_shared/tf_knockback.{h,cpp}`, `game_shared/tf_zombie_class.{h,cpp}`, `game_shared/weapons/tf_speed.h` (comment), `server/tf_zombie_server.cpp`, `client/tf_zombie_selftest.cpp`, `client/tf_nemesis_selftest.cpp`, `server/tf_zombie_test.cpp`, `server/tf_nemesis_test.cpp`, `TACTICAL_FORCE.md`. No weapon added: no FGD, loadout, ballistics or back-weapon change.
