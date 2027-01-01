# 73. P15cx.5 Acceptance and documents - architecture design

- **Task:** folder 73, P15cx.5, feature F54. Decision H148, and the documents of H135-H158.
- **Depends on:** 69, 70, 71, 72 (all merged). **Needed by:** none.
- **Status:** ready once 69-72 are merged.
- **Conventions followed:** `CLAUDE.md` (the three agent wiring blocks and the Conventions section kept identical in substance; acceptance
  tasks P15cv.6 / P15ct.6 as the model: one combined evidence run, one real-build smoke, documents, a decisions table).

## Goal

Show F50-F53 working together in Default and Ghost on cs_office, cs_italy and cs_italy_cz, measure the one target (H148), run one real-build
smoke, and write the new rules into every document.

## Database changes

None.

## API changes

None.

## Environment variables

None.

## Design

### 1. Combined evidence (test build, own worktree and dist)

- `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, 9 bots + the host (5 v 5), the
  default round time (5:00), about 3 rounds per map and game play, no repeat batches:
  - Default: cs_office, cs_italy, cs_italy_cz; Ghost (the Ghost game play): the same three maps.
  - The host plays Special Force for the first half of each run and Rebel for the second (`jointeam`), so the human-facing lines are shown to
    the right team only: `route-clear` / `route-hot` lines received on Special Force and not on the Rebels, `zone-alarm` lines received on the
    Rebels and not on Special Force (`TFBOTCHAT` and `TFCHAT` receive lines).
- One cfg per map / game play in `73. .../evidence/` (`p15cx5_<map>_<play>.cfg`), log extracts per run.
- **Per round** (from the logs added by tasks 69-72; a small reader script `evidence/p15cx5_tally.py` run with `python -I`, reading the
  extracts only): roles (`TFBOTH roles`), candidates and active routes (`TFBOTFLANK route-cand`; the record starts empty per map with
  `tf_dev_route_learn_reset` and carries over the run's rounds), routes found and states (`TFBOTFLANK escort-routes`, `route ... state=`), long halls and the
  long-rifle attackers (Default only; none in Ghost), `TFBOTFLANK at30` (the H148 check), Rebel ambush spots and sightlines
  (`TFBOTH ambush`), ghost spots, `TFGHOST at30` (no ghost at a hostage start area in the first 30 s), `TFGHOST hostage-stats`
  (near-events / went / swings / killed, H157), alarms and answers (`TFBOTH alarm`), zone runs started and rescued alone, following hostages
  included (`TFHOSTAGE zone-run ... start (from led-sf)`, `rescue ... run-ahead=1`, round summary `ahead=`), hostages rescued / killed and the
  result by condition (`TFHOSTAGE end why=`).
- **AC2 (H148 target):** `TFBOTFLANK at30 ... near-non-rescuer=0` in every Default and Ghost round on cs_italy_cz and cs_italy; reported pass
  or fail with the numbers.
- **H157 check (stated in the report):** every ghost near-event has a go (`went`) unless a throw was in progress.
- All counts other than these two are observations (H52); no target rate, no re-runs to chase a number.
- Screenshots (looked at before they are reported, small JPEGs): an attacker at a long hall with a long rifle (Default, cs_italy), a Rebel at
  a short-sight spot with the route drawn (`tf_dev_bot_flank_draw 1`), a ghost at its route spot, a hostage running into a zone ahead of its
  leader.

### 2. Real-build smoke (AC3)

`scripts\build-game.bat x64` in the worktree, `scripts\smoke-map.bat` on cs_italy (Default) with bots, `logcheck --quiet` clean on the quiet
`engine.log`.

### 3. Documents (AC4)

- **`CLAUDE.md`** Conventions: the "Hostage rescue (...)" bullet becomes "(P15cm, P15cq, P15ct, P15cv and P15cx ...)" with: the zone run by
  sight (H144-H147, replacing H105, H106, H107's zone check, H109; the run-ahead of a following hostage narrowing H96-H104), the Special Force
  rescuers and attackers, the route board and hint, the 4x hostage-round route search with up to 5 candidates and the route experience file `maps/<map>.tfroutes` (H151, H158), the long halls and
  long-rifle attackers (H135-H140, H149-H154, replacing H110, H112, H89 and the P15cq.10 / H68 limit for hostage rounds), the Default Rebel
  ambush and its fire gate (an exception to "bots fire at once", H90), the zone alarm (H141, H143, H155, H156, replacing H87, H88 and the
  holders / hunters of H127); the "Ghost equipment, knife and bots" bullet: the ghost route ambush, never the hostage start area, and **a near
  hostage first** (H142, H157, replacing the ghost part of H127 and the P15cu.6b cs_ mission). Each with its decision ids and what it replaces.
- **`.claude/agents/architect.md`, `developer.md`, `product-owner.md`**: the same two bullets in each "Project wiring - hl" block, the three
  blocks identical.
- **`game/primext/TACTICAL_FORCE.md`**: a new section "Hostage rescue after P15cx (P15cx.5)" at the end of the hostage chapter (like "Hostage
  rescue after P15cv"), the replaced paragraphs above it marked "REPLACED by P15cx (Hxxx)"; the Ghost chapter's bot section points to it. Logs
  and test-build cvars listed (`tf_dev_sf_old`, `tf_dev_rebel_old`, the new stages).
- **Decisions table:** `hostage-rescue-p15cx/proposal.md` section 5b already holds H135-H158; this task adds the "final" column (task,
  merged commit / tag) as the P15cv goal did.
- **`features.md`** section P15cx: marked DONE with the PrimeXT tag of the last merge.
- The final report lists every changed existing test and stage with the decision that changed it (69: `TestRunReach`, `TestSafe`,
  `TestMayRun`, `saferun-*`, `zonerun-*`; 70: the escort stages pinned to `tf_dev_sf_old 1`, the route-search test's detour argument; 71:
  `TestZoneHolderCount`, `TestDealZones`, `TestRebelHunterGoal`, the holder / hunter stages pinned to `tf_dev_rebel_old 1`; 72: the ghost
  hostage stages of `tf_test_ghostrebel`) and the evidence folder of each task.

## Tests to define

No new self-test. The full self-test runs (`tf_hostage_selftest`, `tf_bot_selftest`, `tf_mode_selftest`, `tf_nav_selftest`,
`tf_navmesh_selftest` with `TestNavSourcePriority`) on the merged tree, 0 failed, reported with their counts; the stages of tasks 69-72 run
once each on cs_office and cs_italy on the merged tree (a regression pass, results in a table).

**Existing tests that must change:** none in this task.

## Files to create / change

- hl repo: `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, `.claude/agents/product-owner.md`,
  `plans/2026-12-28_2027-01-01/features.md`, `plans/2026-12-28_2027-01-01/hostage-rescue-p15cx/proposal.md` (final column),
  `plans/2026-12-28_2027-01-01/73. P15cx.5 Acceptance and documents/evidence.md` and `evidence/` (cfgs, extracts, tally script, small
  screenshots), the gitlink bump if `TACTICAL_FORCE.md` changes.
- fork `redplane/PrimeXT`, branch `tf/p15cx5-acceptance`: `TACTICAL_FORCE.md` (and only fixes found by the acceptance, each reported).

## Done when

The combined evidence is reported (AC1), the H148 target is reported with numbers (AC2), the real-build smoke is clean (AC3), the documents
are updated and the three wiring blocks match (AC4), the changed-tests list is in the report (AC5), the PrimeXT PR (if any) is merged and
tagged, the hl PR is merged.
