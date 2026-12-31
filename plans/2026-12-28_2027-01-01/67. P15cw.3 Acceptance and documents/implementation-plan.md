# 67. P15cw.3 Acceptance and documents: implementation plan

Human approved the design 2027-01-01 ("approve, I care about the final result"): no stop for approval. No code of its own.

## Changes
- `CLAUDE.md` and `.claude/agents/{architect,developer,product-owner}.md` (identical wiring blocks): the knockback bullet already carries the P15cw.1 numbers (PR #542); added the recorded nuance (30-damage shotgun pull 232.5 u/s below a 30-damage rifle bullet; shotgun above every kind from 60 damage up); the magazine bullet gets the Zombie spare floors (P15cw.2: 90 for 5.56 / 7.62x39 / 7.62 NATO, 120 for 9x19, 56 for 12-gauge); a new bullet for the infection drop (P15cw.4, replaces Z15 for Classic rounds).
- `game/primext/TACTICAL_FORCE.md` (fork branch `tf/p15cw3-docs` from `tf-base-478`, tag `tf-base-479`): the shotgun nuance and the combined acceptance note. The P15cw.1/.2/.4 sections were written by their code PRs.
- `game/primext` gitlink bump to `tf-base-479`.
- `plans/.../67. .../evidence/` (logs, small).
- Not touched: `features.md` / `architecture.md` in the main checkout (uncommitted by the human's side).

## Test cases
None new. Acceptance: test build, Zombie Classic then Nemesis (Mix optional) on a de_ map with bots, scratch `TF_LOADOUT_DIR`, own worktree and dist: `TFZOMBIE shove` (gun kinds, nemesis 0.8), `TFZOMBIE stagger on/off` 0.3125 s, `TFMAG` spawn floors, `TFZOMBIE infect-drop` and a box pick-up; one real-build smoke (`scripts\smoke-map.bat`).

## Existing tests touched / DB / env
None.

## Result (implemented)
- Fork PR redplane/PrimeXT#480 merged, tag `tf-base-479` (docs only). `hl` gitlink bumped.
- CLAUDE.md and the three agent wiring blocks identical: knockback bullet (already from #542) + the recorded nuance, magazine bullet + Zombie floors, new infection-drop bullet.
- Acceptance: see `evidence/results.md` (Classic 4 rounds, Nemesis 2 rounds, stages knock / knock guns / ammo / infectdrop all pass), real-build smoke OK (`evidence/real-smoke.txt`).
- Not shown: Mix and a second human client (short run, host human + 6 bots).
