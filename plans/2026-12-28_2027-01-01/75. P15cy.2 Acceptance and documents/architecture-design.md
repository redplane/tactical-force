# 75. P15cy.2 Acceptance and documents - architecture design

- **Task:** folder 75, P15cy.2, feature F56. Decision H172 (evidence and documents), and the documents of H159-H171.
- **Depends on:** 74 (merged). **Needed by:** none.
- **Status:** ready once 74 is merged.
- **Conventions followed:** `CLAUDE.md`. The three agent wiring blocks and the Conventions section are kept identical in substance. P15cx.5 /
  P15cv.6 are the model: one combined evidence run, one real-build smoke, the documents, and a decisions table. The human asked for speed:
  about 3 rounds per map, no repeat batches.
- **Branches:** PrimeXT `tf/p15cy2-acceptance` (`TACTICAL_FORCE.md`, plus only the fixes the acceptance finds, each reported); hl
  `features/p15cy2-acceptance`.

## Goal

Show the random hostage starts working with the rest of the hostage round (P15cv and P15cx bots), in Default and Ghost on three cs_ maps.
Re-measure H148 and write H159-H172 into every document.

## Database / API / environment

None.

## Design

### 1. Combined evidence (test build, own worktree and dist)

- **Setup:** `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, 9 bots and the host
  (5 v 5), the default round time.
- **Runs:** cs_office, cs_italy and cs_italy_cz, each in Default and in Ghost, about 3 rounds each. One cfg per run in
  `75. .../evidence/` (`p15cy2_<map>_<play>.cfg`), with log extracts per run.
- **Route record:** it is not reset, so the per-area record of H171 is seen carrying over rounds and the two game plays of one map. The
  `route-learn load ... records=` line is reported per run.
- **The tally:** a small reader script, `evidence/p15cy2_tally.py`, run with `python -I` on the extracts only. It reports per round:
  - **Hostage places:** `TFHOSTAGE place` / `place-summary`: the step used, the route to Special Force and to the zone, keep-skips, and the
    seed. Two consecutive rounds must differ in at least one hostage position.
  - **Special Force spawn class:** from the `spawns swap=1 why=` line and `TFHOSTAGE spawn ... team=sf source=`.
  - **Rebel starts:** from `spawn-band`, with the distance to this round's nearest hostage (at least 20 m) and LOS held or dropped.
  - **P15cx bot roles on the new positions:**
    - The rescuers fetch (`TFBOTH roles`, `escort`).
    - Ambushers keep at least 15 m from this round's starts (`TFBOTH ambush`).
    - No ghost at the round's hostage area in the first 30 s (`TFGHOST at30 dist-hostage-start` at least 15 m).
    - Near hostages are still targeted by ghosts (`TFGHOST hostage-stats`: every near-event has `went` unless a throw was in progress, H157).
  - **Outcome:** hostages rescued and killed, and the result by condition (`TFHOSTAGE end why=`).
- **AC2 (H148):** `TFBOTFLANK at30 ... near-non-rescuer=0` in every Default and Ghost round on cs_italy_cz and cs_italy. The measure is now
  from this round's group centres, which are the live snapshot. Pass or fail is reported with the numbers. Everything else is an observation
  (H52): no re-runs to chase a number.
- **Screenshots:** small JPEGs, checked before they are reported: one per map of the hostages seen from a Special Force start, with the
  `tf_dev_hostage_place_draw 1` overlay once.

### 2. Real-build smoke (AC3)

`scripts\build-game.bat x64` on the final merged source, then `scripts\smoke-map.bat` on cs_italy (Default) with bots. `logcheck --quiet`
must be clean on the quiet `engine.log`.

### 3. Documents (AC4)

- **`CLAUDE.md`** Conventions, the "Hostage rescue (...)" bullet. The heading adds P15cy and "H159-H172 in
  `plans/2026-12-28_2027-01-01/hostage-rescue-p15cy/goal.md`". The **Spawns** part is rewritten:
  - Special Force always start at `info_player_deathmatch` (H161, REPLACES H121's 60 m rule; `info_player_start` when the map has none,
    H170).
  - Each hostage starts at its own random point drawn every round, 10-25 m of route from the nearest Special Force spawn, at least 5 m from
    each other, with a hostage route of at least 40 m and a straight line of at least 25 m to the nearest zone, never in a zone, at least 1.5 m
    from every spawn point, on hostage-walkable ground with a route to a zone, random facing (H159, H160, H163-H165).
  - The relax steps 0-4, ending at the mapper's spots (H167), and the mapper's spots when there is no navigation (H169).
  - The round order and the Rebel filter: at least 20 m from this round's hostages, no line of sight, dropped first; the draw keeps 8 Rebel
    points (H166; H122's band otherwise kept).
  - The spawn file v3 with its hostage section and stale reasons (H168, REPLACES v2).
  - The logs `TFHOSTAGE place`, `place-summary` and `spawns swap=1 why=`, and the `tf_dev_hostage_place_*` tools (H172).
  - The bot part (H171): "hostage start positions" means this round's drawn positions, and the route record is per hostage area
    (`maps/<map>.tfroutes` v2). These replace the fixed start positions read by H141, H142, H148, H157 and H158, and H141's approach routes
    no longer occur.
- **`.claude/agents/architect.md`, `developer.md`, `product-owner.md`:** the same bullet in each "Project wiring - hl" block, so the three
  blocks are identical.
- **`game/primext/TACTICAL_FORCE.md`:**
  - A new section "Hostage rescue after P15cy (P15cy.2)" at the end of the hostage chapter, with the rules, logs, tools and file format.
  - The P15cv.1 spawn paragraphs are marked "REPLACED by P15cy (H159-H171)".
  - The spawn-file format paragraph shows v3.
- **Decisions table:** `hostage-rescue-p15cy/goal.md` already lists H159-H172. This task adds a "final" column (task, merged tag) as the
  P15cv and P15cx goals did. It does not edit the P15cx folders.
- **`features.md`** section P15cy: F55 and F56 marked DONE with the PrimeXT tag.
- **Memory:** not touched by this task. The coordinator keeps `MEMORY.md`.

### 4. The report (AC5)

- Every changed existing test and stage, with the decision that changed it (from task 74):
  - `TestHostageSpawnBand` (`SwapSf` removed): H161.
  - `TestSpawnClassFor` (`sfFar`): H161, H170.
  - `TestHostageSpawnGenerate` (v3, `stale-sf`): H168.
  - `tf_test_hostage spawns` and `spawngen`: H161, H166, H168.
  - `tf_bot_hostage_test` starts read from `StartOrigins`: H171.
  - The P15cx route-learn version test (if it pins version 1): H171.
- The evidence folder of tasks 74 and 75.

## Tests to define

No new self-test. The full self-test runs (`tf_mode_selftest`, `tf_hostage_selftest`, `tf_bot_selftest`, `tf_nav_selftest`,
`tf_navmesh_selftest` with `TestNavSourcePriority`) run on the merged tree with 0 failed, reported with their counts. The stages
`tf_test_hostage spawns`, `places` and `spawngen` run once on cs_office and cs_italy_cz as a regression pass.

**Existing tests that must change:** none in this task.

## Files to create / change

- **hl repo:**
  - `CLAUDE.md`.
  - `.claude/agents/architect.md`, `.claude/agents/developer.md`, `.claude/agents/product-owner.md`.
  - `plans/2026-12-28_2027-01-01/features.md`.
  - `plans/2026-12-28_2027-01-01/hostage-rescue-p15cy/goal.md` (the final column).
  - `75. .../evidence.md` and `evidence/` (cfgs, extracts, the tally script, small screenshots).
  - The gitlink bump.
- **Fork `redplane/PrimeXT`**, branch `tf/p15cy2-acceptance`: `TACTICAL_FORCE.md` only, plus the fixes the acceptance finds, each reported.

## Done when

- AC1 is reported per map and game play, and AC2 with its numbers.
- The real-build smoke is clean (AC3).
- The documents are updated and the three wiring blocks match (AC4).
- The changed-tests list is in the report (AC5).
- The PrimeXT PR is merged and tagged, and the hl PR is merged.
