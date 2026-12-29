# P15cs.6 implementation plan (developer, 2026-12-29)

Approved under the human's standing authorisation of 2026-12-29 ("Do it, I only care about the final result"); written for the record, not a stop.

Worktree `D:\big-projects\hl-p15cs6` (branch `features/p15cs6-acceptance` from `main` f4bb90b), own `game/primext` clone (fork branch `tf/p15cs6-acceptance` from `tf-base-445`), own dist and `.tools`.

## Changes
- hl: `CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md` (the three edits of `architecture-design.md`: Zombie types bullet with Nemesis and Mix thirds, the new "Nemesis round (P15cs)" bullet with the human's two quotes, the nemesis shove clause in the Hit knockback bullet, plus one clause in the Real-life movement speed bullet that the nemesis uses the Classic zombie speeds); the sprint `architecture.md` P15cs status table (all done); this folder: `implementation-plan.md`, `evidence.md`, `evidence/`; the `game/primext` gitlink bump.
- Fork: `TACTICAL_FORCE.md` only (types line says `nemesis`, Mix "thirds" no longer "here", the anti-wallhack section names the exception, a closing "P15cs in one place" section). No game code change unless the acceptance run finds a fault.
- No FGD change, no loadout, no cvar, no environment variable, no database.

## Tests / acceptance run
No new test: every test of tasks 33-37 run together in the test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `de_dust2_cz`, own `TF_INSTANCE` ports): self-tests, `tf_test_nemesis` stages, a 1-nemesis and a 2-nemesis match with bots and the host, wins both ways, the heal cap, the sprint gravity, both minimaps (`TFRADARNEMESIS`, no `leak`), Mix over many rounds, Create Server, the vote, the server list with a second client, Classic and Survivor unchanged; then a real-build smoke run; a short clip for the phone.

## Existing tests touched
None.

## Branch / PR plan
Fork PR `tf/p15cs6-acceptance` -> `master` (merge commit), tag `tf-base-446`; then the hl PR `features/p15cs6-acceptance` -> `main` (gitlink bump + the files above), merge commit.
