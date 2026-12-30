# P15cu.5 evidence: the ghost knife from behind and the knife on a shield

Test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` a scratch folder, `run.bat` 1600x900, no mouse capture), own worktree and dist (`D:\big-projects\hl-p15cu5`), de_dust2, listen server (`+maxplayers 4`)
with `tf_bot_add` bots (paused with `tf_dev_bot_pause 1`, so the stage is the only thing that moves); the single-player run is `+map de_dust2` alone. Logs are in `evidence/`.

## Self-tests (client, `tf_ghost_selftest`, `tf_melee_selftest`, `tf_shield_selftest`, `tf_armour_selftest`) - `evidence/selftests.txt`

- `tf_ghost_selftest: 134 passed, 0 failed` after merging tf-base-455 (139 before task 50 removed its own checks; the new `TestGhostBackArc` 10, `TestGhostKnifeMultiplier` 6, `TestGhostKnifeDamageOrder` 7 replace the 9 checks of `TestMeleeOneHit`).
- `tf_melee_selftest: 168 passed, 0 failed`, `tf_shield_selftest: 79 passed, 0 failed`, `tf_armour_selftest: 60 passed, 0 failed` (unchanged).

## AC1 - AC3, a Ghost match (`tf_mode ghost`), `tf_test_ghost backstab` - `evidence/ghost-human-attacker.txt`, `evidence/ghost-bot-attacker-human-victim.txt`

The victim has Kevlar 100 (or none), health 1000 for the measure; `TFGHOST knife` is the new per-hit log line (both builds).

| Case (human ghost on a Special Force bot) | Result |
|---|---|
| slash from the front | lost 31 (35 x 0.9), `mult=1.0` |
| full stab from the front | lost 72, `mult=1.0`: no one-hit kill |
| slash from straight behind, Kevlar / none | lost 47 (52.5 x 0.9 = 47.25) / 52 (52.5), `mult=1.5` |
| full stab from straight behind, Kevlar / none | lost 108 / 120 (kills a 100 HP man), `mult=1.5` |
| slash at 30 and 44 degrees off behind, both sides, victim level and looking up | 47, `mult=1.5` |
| slash at 46 and 90 degrees off behind, both sides, level and looking up | 31, `mult=1.0` |

A bot ghost on a human Special Force player (x 1.2 bot bonus then x 1.5): front 37 / 86; behind slash 56 (63 x 0.9), full stab 129 (144 x 0.9); the arc is the same. 48 checks, 0 FAIL.

## AC4 - scope

No `TFGHOST knife` line and no multiplier for: a Special Force bot's knife on a ghost holding the shield (`evidence/ghost-human-attacker.txt` section F), any knife in a Default match
(`evidence/shield-knife-mp-default.txt`: `mult` only exists on the ghost line; the knife and `melee` stages there never print one); a Rebel victim (friendly fire off, `TFTEAM damage blocked`); the pure rule pins the rest
(`TestGhostKnifeMultiplier`: another game play, a knife that is not a living ghost's - Special Force, zombie hand, nemesis -, a Rebel victim, a hostage, not from behind: x 1.0). Kill feed, kill cam and score are the ordinary `TakeDamage` of a knife, untouched.

## AC5 - the knife on a shield is heard

Multiplayer, Default match, holder = human Special Force with the ballistic shield, attacker = a Rebel bot (`evidence/shield-knife-mp-default.txt`):

- slash at the shield in hand from the front and the side: `TFSHIELD fx spark=... sound=weapons/ballistic-shield/hit_ballistic-shield.wav` + `TFSHIELD hit ... kind=melee before=42 reduction=80 after=0`, `sound shield` (no flesh sound), the holder lost 0.
- shield on the back, slash from behind: the same, `sound shield`; a full stab from behind (`knifeback`): `before=96 reduction=80 after=16`, `sound shield+flesh`, the holder lost 14 (16 x 0.9, expected 14). With a plain human knife (80 - 80) the shield stops it all.
- a hit that misses the shield box plays the flesh sound only (`sound flesh`, holder lost the full damage): the `knife ... behind body` stage in the same file.
- the other melee path (NPC claws, the `melee` probe through `FilterDamage`) still plays the effects once: `melee front box stopped` lines.

Single-player (`evidence/shield-melee-sp.txt`): `tf_test_shield melee front box stopped` and `melee behind box stopped` (shield in hand and on the back) print the `TFSHIELD fx ... sound=` line and stop the hit; the body cases are not stopped.
A player's knife on a shield cannot happen in single-player (no NPC carries a shield), so the SP evidence uses the probe path that every non-player melee hit takes.

## Findings that are not caused by this task

- `tf_test_shield knife <n> ... body full` expects a bot's hit on a human to lose 49 (`35 x 1.4`); the bot bonus has been x 1.2 since P15cf.3 (42), so the `behind body full` case reports FAIL (`lost 42`) in a test that was already stale. The expectation was left as is (not in the approved list); only the sound assertion was added. The `knife ... front body` case is stopped by the shield in hand, because the line from the attacker's eye to the holder's origin crosses the box: the same as before this task.
- `p15as1_func.cfg` (the P15as.1 melee suite) needs the test map `tf_breaktest`; on de_dust2 its two crate stages FAIL (`no tf_crate_strong`) as before; the other 69 stages are ok.
- In a Ghost match a Special Force player cannot carry a shield today (P15cg.4, reversed by task 51), so the x 1.5 and a shield can only meet in the pure arithmetic (`TestGhostKnifeDamageOrder`); `tf_test_shield knifeback` is run in the Default match.

## Real build smoke run

See the end of this file.

Real build (`build-game.bat x64`, `BUILD_KIND.txt` = game): `smoke-map.bat de_dust2 60` -> `logcheck: engine log OK (0 warnings)`; a listen server in a Ghost match with three bots (`+maxplayers 4 +tf_mode ghost +map de_dust2`, `TF_EXPECT_KIND=game`) ran 60 s with no Host_Error, Sys_Error or crash line in the quiet `engine.log`.
