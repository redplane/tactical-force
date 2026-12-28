# P15cp.4: Stronger knockback on zombies: implementation plan

Phase: PLAN ONLY, awaiting human approval. Design: `architecture-design.md` (option A approved 2026-12-28, with the test rewrites).

## Branch / PR plan

1. Fork `redplane/PrimeXT`: branch `tf/p15cp4-zombie-knockback` from tag `tf-base-416`; PR into `master`, merge, tag `tf-base-417` (or the next free N at merge time; P15cp.1 is planned in parallel and may take 417 first, then I rebase and tag the next).
2. hl: branch `features/p15cp4-zombie-knockback` from `main`; PR with the CLAUDE.md / agent wiring wording and the `game/primext` gitlink bump. Not stacked (P15cp.3 stacks on this later).

## Changes

Fork (`game/primext/`):
- `game_shared/tf_knockback.h`: constants to `kZombieHitMaxMps 4.5`, `kZombieHitFullDamage 30`, `kZombieBlastMaxMps 6.0` (full damage 100, min share 0.25 unchanged), `kZombieShoveInterval 0.75`, `kZombieStaggerSeconds 0.25` (factor 0.2 unchanged); update the header and per-line comments. `tf_knockback.cpp` has no numeric literals (reads the constants), so no code change expected; I will confirm when editing. `tf_speed::kZombieStaggerRunFactor` untouched (stays equal to 0.2).
- `client/tf_zombie_selftest.cpp`: rewrite `TestZombieShove` (approved).
- `server/tf_zombie_test.cpp`: update `knock` / `knock check` (approved) and the usage comment line 15 (0.75 s).
- `TACTICAL_FORCE.md`: P15ci.8 section (line ~2825-2827) new numbers plus a short P15cp.4 note with the before/after table.
- No new files, entities, messages, cvars, env vars, data files. FGD, loadout, ballistics, version: untouched. Database diagram: not applicable.

hl:
- `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md`: replace the text from `**Zombie exception (P15ci.8, ...` up to `physics key `tfzk`);` inside "Hit knockback in real units" with the wording drafted in the design (identical in all four; the "a zombie below 20 % ... blinks red ... heals" remainder stays). Line endings checked with `file`, edits via Edit tool (not `sed -i`).
- `game/primext` gitlink bump.
- `plans/.../13.../implementation-plan.md` (this file) plus evidence notes.

## Test cases

`client/tf_zombie_selftest.cpp` `TestZombieShove` (all in the existing self-test run, test build):
- `ZombieShoveSpeed`: bullet 30 -> 177.2, 15 -> 88.6, 5 -> 44.3 (floor), melee 200 -> 177.2 (cap); explosion 100 -> 236.2, 30 -> 70.9, 10 -> 59.1 (floor); concussion -> 0.
- `ZombieShove`: standing zombie gets 177.2 along the away direction, push 177.2, `staggerUntil = now + 0.25`; zombie running 250 at the attacker ends 177.2 away; sideways speed kept, 250 away capped to 177.2; interval: 0.74 s after the last shove nothing, 0.75 s shoved; zero direction, concussion, NaN time not shoved; (3,4) direction normalised with blast 236.2.
- New guards: `kZombieHitFullDamage < 40`, `kZombieShoveInterval < 1.0` (cannot be reverted silently).
- `TestStaggerKey` unchanged (must still pass).

`server/tf_zombie_test.cpp` (`tf_test_zombie knock`, `knock check`; server, test build): same scenes with cap 177.2 +- 0.5 u/s (constants read from `tf_knockback`, messages reworded), frag 236.2 u/s never upward, 0.75 s interval (hit at 0.7 s refused, at 0.75 s accepted), stagger key clear only after 0.25 s ("0.25 s or more after knock"), flashbang and fall damage no shove.

Branches covered: every branch of `ZombieShoveSpeed` (bullet, melee, blast, concussion/other) and `ZombieShove` (interval, NaN, zero direction, running toward / away / sideways) is already exercised by the rewritten cases; no branch is added.

## Existing tests touched (approved 2026-12-28)

`TestZombieShove` (client self-test), `knock` and `knock check` (server test): pinned numbers only. Nothing else.

## Evidence (own dist, test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `tf_mode zombie`)

1. Self-tests: 0 failed (all suites, not only zombie).
2. `tf_test_zombie knock` on de_dust2_cz: `TFZOMBIETEST` lines with 177.2 / 236.2 / 0.75 s / 0.25 s.
3. Measured effect: zombie bot vs godded human bot from 25 m, one rifle shooter, 10 runs before (tf-base-416 build) and after: ground lost per second and arrival time.
4. Short clip via `scripts\record-clip.ps1` or `make-clip.py`, kept in `.tools`.
5. Real-build smoke: `scripts\smoke-map.bat de_dust2_cz 40`, plus a 120 s Zombie match, no `Host_Error`.
SP/MP: Zombie is multiplayer only; the P15cd.3 rule is unchanged in single-player (existing tests keep it covered).

## Environment variables

None.

## Open points for the human

None blocking. Two notes: (a) fork tag number depends on merge order with P15cp.1; (b) the evidence-3 "before" runs use a second dist built from `tf-base-416`.

## Implementation status (2026-12-28)

Implemented as planned, plus: the test-build command `tf_test_zombie chase [runs]` and its hook `TF_Zombie_ChaseDrive` in `CTfBot::Send` (needed to measure evidence 3; a bot placed by hand did not hunt reliably). Fork PR #419 merged, tag tf-base-418 (after P15cp.1's tf-base-417, master merged into the branch first, self-tests re-run). Evidence: `evidence/results.md`.
