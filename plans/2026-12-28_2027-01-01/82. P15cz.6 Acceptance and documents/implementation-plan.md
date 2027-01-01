# 82. P15cz.6 Acceptance and documents - implementation plan

Pre-approved by the human 2027-01-01 ("Do it, i care about the final result"); no stop for approval. No game code change, no test change.

## Changes

hl (branch `features/p15cz6-gungame-acceptance` from `origin/main` f83054a, worktree `D:\big-projects\hl-p15cz1`, own dist):
- `CLAUDE.md` and the "Project wiring - hl" block of `.claude/agents/{product-owner,architect,developer}.md`, identical:
  - new bullet "Gun game (P15cz, human 2027-01-01)" (G1-G19, R1-R4, G20-G23 pointers);
  - the "Zombie match spare floors (P15cw.2)" text rewritten for every game play (task 84, G23);
  - the 2026-12-09 "a bot never stabs" rule replaced by the bot slash-and-stab rule (task 85, G20) wherever it is stated;
  - one clause each in: loadout catalogue row (a new gun joins the Gun game pool), magazine / ammo pack bullet (Gun game carry limit), "A human spawns with his chosen loadout" (except in Gun game), the vote bullets (kind row under TDM and FFA).
- `plans/2026-12-28_2027-01-01/82. P15cz.6 Acceptance and documents/` : this plan, `evidence.md`, `evidence/` (log extracts, small screenshots).
- gitlink `game/primext` bump to the tag that carries `TACTICAL_FORCE.md`.
- `features.md` section P15cz: the product-owner's file (untracked / modified in the main checkout); the mark-done is requested in the PR and the report, not edited here.

Fork `redplane/PrimeXT` (branch `tf/p15cz6-gungame-docs` from `tf-base-492`, next free tag after checking): `TACTICAL_FORCE.md` gets a "Gun game (P15cz)" section (rules, tables, logs, test tools, D-GG1..D-GG7, links to the P15cz.7 floors and P15cz.8 bot stab sections; the knife section of task 85 checked). Documentation only.

## Evidence (test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, 1600x900, own port, 3 rounds per map at most)

The rows of the architecture design (1-13): TDM and FFA Gun game with bots (rolls, no repeat, knife stage, knife kill ends, time-out), Random draws, Create Server / vote / server list screenshots (reusing the task 79 tools), no-extras stages, `tf_test_gungame botguns`, Default TDM/FFA and single-player unchanged, AC10 floors (`tf_test_gungame carry`, Default spawn), AC11 bot stab (`tf_test_botstab`, `tf_test_melee`), one real-build smoke (`scripts\smoke-map.bat`) on the final merged source. All self-tests of 77-81, 84, 85 on the merged source.

## Tests

None new; existing self-tests run, each must report 0 failed. Existing tests touched: none by this task (the list of those changed by 77-85 goes in the report).

## Database / environment

None.
