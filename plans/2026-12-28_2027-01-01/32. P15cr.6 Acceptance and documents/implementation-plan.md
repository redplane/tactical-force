# P15cr.6 implementation plan (developer, 2026-12-29)

Approved under the human's standing authorisation of 2026-12-29 ("Go ahead and I only care about the final result"); written for the record, not a stop.

Worktree `D:\big-projects\hl-p15cr6-acceptance` (branch `features/p15cr6-acceptance` from `origin/main` fffd808), own `game/primext` clone (fork branch `tf/p15cr6-acceptance` from `tf-base-438`), own dist and `.tools`.

## Changes
- hl: `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md` (the three drafted edits of `architecture-design.md`: heal-cap clause, "Zombie types and the free sprint", "New weapon -> its magazine kind"); `plans/2026-12-28_2027-01-01/architecture.md` (P15cr status table: all done); this folder: `implementation-plan.md`, `evidence.md`, `evidence/` (small JPGs and filtered log lines); the `game/primext` gitlink bump.
- Fork (`game/primext`): `TACTICAL_FORCE.md` only (one closing section that gathers the P15cr rules; the five task sections already exist). No game code change.
- No FGD change (no weapon), no loadout, no new cvar, no environment variable, no database.

## Tests / acceptance run (no new test; every test of tasks 27-31 run together)
Test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `de_dust2_cz`: all self-tests, `tf_test_zombie` / `tf_test_survivor` / `tf_test_loadout mags-*` / `tf_test_mapvote` stages, Classic / Survivor / Mix (13 rounds) with bots, heal cap, free sprint and its effect (own view and first-person spectator), Create Server row, the vote kind row and handoff, the server list label, the magazine rule in single-player and multiplayer, then a real-build smoke (single-player and a multiplayer Zombie match with bots). Gaps of tasks 27-31 closed: real multiplayer smoke, a 10+ round Mix run, a survivor's grenade count, a low-health zombie bot sprinting, and the VIP `kit` stage with a bot VIP (reported, not fixed).

## Existing tests touched
None.

## Branch / PR plan
Fork PR `tf/p15cr6-acceptance` -> `master`, merge commit, tag `tf-base-439`; then the hl PR `features/p15cr6-acceptance` -> `main` (gitlink bump + the files above), merge commit.
