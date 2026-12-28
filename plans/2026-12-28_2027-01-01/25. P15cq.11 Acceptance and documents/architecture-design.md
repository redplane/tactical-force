# P15cq.11: Hostage rescue second pass: acceptance and documents: architecture design

- **Task:** `25. P15cq.11 Acceptance and documents`; decisions H54-H80.
- **Depends on:** P15cq.1 to P15cq.10. hl `features/p15cq11-hostage-acceptance`; a fork branch only if the acceptance finds a fix
  (`tf/p15cq11-acceptance-fixes`).

## Goal

Show every P15cq behaviour working together in Default and Ghost on cs_ maps with bots, and bring the project documents up to date.

## Database / API / environment changes

None / none / none (the two import variables of P15cq.2 are documented there).

## Acceptance runs (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, own dist)

| Run | Map / mode | What it must show |
|---|---|---|
| A1 | `cs_office`, Default, listen server + 9 bots, 10 rounds | Rebel bots guard within 15 m, the leash, hunters only during a rescue, strays taken home, Rebel bots with frags and no flashbang, Special Force with flashbangs and no frag, Special Force on 2+ routes, punishments applied next round (log), the minimap per team (screenshots), a kill cam with hostages (screenshot), every hostage model and pose seen |
| A2 | `cs_italy`, Default, same | the same; the H51 rescue route still works (one staged unopposed escort finishes) |
| A3 | `cs_office`, Ghost | ghost Rebel bots keep their behaviour; hostage rules, punishments and the minimap as in Default |
| A4 | `tf_test_hostage` stages of P15cq.1-P15cq.10 in one run | every stage passes (`TFHOSTAGE` / `TFBOTH` / `TFBOTFLANK` / `TFRADARHOSTAGE` / `TFKILLCAM` / `TFLOADOUT` lines) |
| A5 | the round result | the five DecideHostage cases of P15cq.4 seen in the log (staged where natural play does not produce them) |
| A6 | single-player `cs_office` | hostages and zones removed, no P15cq line, no error |
| A7 | real build smoke | `scripts\smoke-map.bat` on `cs_office` and `cs_italy`, `logcheck --quiet` clean |

Every self-test (`tf_hostage_selftest`, `tf_bot_selftest`, `tf_killcam_selftest`, `minimap_selftest`) passes; `TestNavSourcePriority` passes.
The report lists natural round results (rescue, elimination, clock, last-hostage) without tuning targets (H52 stands for the escort).

## Documents

- `CLAUDE.md` "Hostage rescue (P15cm ...)" bullet and the identical bullet in the three agent wiring blocks (`.claude/agents/*.md`): the
  weapon rules (H54-H56), the control states and the Rebel's Use (H57, H76, H77), the punishments and the last-hostage result (H58-H62, H34
  removed), the per-trait models (H66, H67), the Lost and zone-run behaviour (H69-H74), the minimap (H75), the kill cam, the Rebel defence and
  hunters (H63-H65, H78, H79), the route split (H68). Keep the three blocks identical.
- `game/primext/TACTICAL_FORCE.md` "Hostage rescue on cs_ maps": each task already updated its paragraph; this task checks the section reads as
  one whole and removes contradictions (H34, H48 grenade ban, H23 "stays", "no hostage on the minimap").
- The sprint `architecture.md`: merge `hostage-rescue-p15cq/architecture.md` in once the main checkout's P15cp edits are committed.
- Memory note for the coordinator: the H54-H80 decisions (a new `hostage-rescue-second-pass` memory, written by the main session).

## Tests to define

No new self-test; the runs above. **Existing tests that change:** none in this task.

## Files to create / change

- `CLAUDE.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`, `.claude/agents/product-owner.md` (the wiring bullet)
- `game/primext/TACTICAL_FORCE.md` (fork, small PR if needed), `plans/2026-12-28_2027-01-01/25. P15cq.11 .../evidence.md` and `evidence/`
  (screenshots small, not committed when large)

## Done when

Every run above passes with its evidence, the documents are updated and consistent, the human has the screenshots (minimap look, models,
kill cam) and the result summary.
