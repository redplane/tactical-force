# P15cp.1 evidence (test build in worktree D:\big-projects\hl-p15cp1, own dist, TF_LOADOUT_DIR scratch, TF_NO_MOUSE=1)

Fork PR redplane/PrimeXT#418 (merge 7c0f40bf), tag tf-base-417.

## Self-tests (de_dust2_cz, test build)
tf_bot_selftest 1960 passed, 0 failed (includes the new TestFragExpectedDamage and TestZombieFragLethal); tf_zombie_selftest 263/0; tf_navmesh_selftest 233/0 (keeps TestNavSourcePriority); tf_nav_selftest 350/0.

## Stages (`stages-after.txt`, run stage3; `stage2-hit-react-skip.txt`, run stage2), de_dust2_cz, tf_mode zombie, 9 bots
- fragstay: full-health zombie (2500 HP) 2 m from a live M61: `expected=123..137 health=2500 action=stay-not-lethal`, no dodge: ok.
- lethal: zombie of 120 HP, frag 2 m: `expected=131 health=120 action=step-out`; it steps out until the damage is no longer lethal (`stay-not-lethal` at 3.3 m, expected 108), comes back toward its target and steps out again (`expected=125 >= 120`): dodges=3, alive and unhurt after the burst (fragsurvive ok).
  Deviation from the plan: the old `fragcheck` (ends outside the radius) fails by design now, because the zombie stops stepping out once the frag is no longer lethal (the 1 m margin keeps it alive). The new stage `fragsurvive` replaces it for this scene; `fragcheck` is unchanged.
- blind: a real flashbang 2 m ahead of a full-health zombie bot: `TFBOTZ blind bot=<n> action=press-on`, blindstay ok (retreating=0, state=rush) twice.
- hit-react-skip: `TFBOTZ hit-react-skip bot=2 kind=blast attacker=6` (stage2 run, a zombie hit by a human bot's real frag; the stage's own frag has an unknown thrower, which was never a hit reaction).

## Natural Zombie match, de_dust2_cz, 10 bots (quota), mp_roundtime 5, 330 s, before = tf-base-416 build, after = this change
| | before (tf-base-416) | after |
|---|---|---|
| zombie bot step-outs from a frag (any health) | 12 (`action=step-out`, old log format) | 0 (1 row: `expected=14 health=7500 action=stay-not-lethal`) |
| zombie bots running a blind Retreat | 9 | 0 (2 `press-on` lines) |
| human bots running a blind Retreat | 5 | 2 (unchanged rule) |
| zombie bot hit-cover after a blast | not separable | 0 from blasts (3 zombie hit-cover lines are bullet hits: P15cp.2 widens the gate to every kind) |
| hit-react-skip | 0 | 0 in this run (1 in the stage2 run) |
| Host_Error / Sys_Error / crash | 0 | 0 |
Files: `natural-before.txt`, `natural-after.txt` (zombie slots are tracked from the `TFZOMBIE select` and `infect` lines).

## Real build
`scripts\build-game.bat x64` GAME OK (kind game); Zombie match with 8 bots, 150 s on cs_italy_cz: quiet engine.log has no Host_Error / Sys_Error / crash; `scripts\smoke-map.bat de_dust2_cz 40`: logcheck engine log OK (0 warnings).

## Environment note
`vcpkg install` hung on the registry fetch (network) while another worktree held the vcpkg lock; the worktree build was configured by hand with `-DVCPKG_MANIFEST_INSTALL=OFF -DVCPKG_INSTALLED_DIR=<main checkout's vcpkg_installed>` (same pinned packages). No repository change.
