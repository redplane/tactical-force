# P15cm.8: Hostage rescue acceptance: architecture design

- **Task:** `p15cm8-hostage-acceptance`, feature F15cm.8. **Depends on:** P15cm.1 to P15cm.7 and P15cm.3b.
- **Status:** ready once P15cm.1 to P15cm.7 are merged.

## Goal

Show every part of hostage rescue working together, record it, and write the convention into `CLAUDE.md` and the agent wiring blocks.

## Database changes / API changes / Environment variables

None. No production code unless a defect is found; a defect is fixed in its own small fork PR (`tf/p15cm8-<slug>`) and listed in the evidence.

## Runs (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, a worktree dist, never the human's `dist\x64`)

| Run | Map | Setup | What it must show |
|---|---|---|---|
| A | `cs_office` | Default, listen server, host + 9 bots (5 v 5), 6 rounds | hostages seen / aimed at / called / refused / fleeing / rescued / killed; at least one SF win by rescue; the counts HUD; the memory lines between rounds |
| B | `cs_italy` | Default, 5 v 5 bots, 6 rounds | the flank / distract plan, bot rescues, Rebel guards, no bot shot through a hostage |
| C | `cs_office` | Ghost game play, 5 v 5 bots, 4 rounds | hostage rescue with ghost Rebels; ghosts never "seen" by hostages |
| D | `cs_office` | `tf_test_hostage` stages | every win row (rescued, not rescued, last killed by a Rebel, by Special Force, by the world, eliminations), the penalty spawn |
| E | `cs_office` | Team Deathmatch | no hostage, no zone |
| F | `cs_office` | single-player | classic, downgraded, no hostage, no error |
| G | `de_dust2` | Default, 5 v 5 bots, bomb planted rounds | the SF retake flank plan (P15cm.7) |
| I | `cs_militia` without its `.pwf` (moved aside in the worktree dist) | Default, 5 v 5 bots, 4 rounds | the navigation mesh used (`TFNAV source=` line), hostages following over crouch / drop / jump links, a bot-led rescue (H41 to H44); the `.pwf` put back: waypoints win |
| H | `cs_office` | **real build** | quiet `engine.log`, no `Host_Error` (`scripts\smoke-map.bat`) |

Every self-test passes in the same build: `tf_hostage_selftest`, `tf_bomb_selftest`, `tf_mode_selftest`, `tf_bot_selftest`,
`tf_occlusion_selftest`, `tf_npc_selftest`, `tf_nav_selftest` (with `TestNavSourcePriority`).

## Clips for the human's phone

`scripts\record-clip.ps1` (or `scripts\make-clip.py` from per-frame screenshots at `sys_timescale` 0.15 when the desktop cannot be captured):
a hostage called and led to the zone; a coward fleeing a gunfight and re-called at 2 m; a last-hostage kill and the killer's next spawn with
only the secondary and the knife. Clips live in `.tools` (never committed); `evidence.md` lists them.

## Documentation

- `game/primext/TACTICAL_FORCE.md`: the section "Hostage rescue on cs_ maps (P15cm)" complete (rules, constants, logs, commands).
- hl `CLAUDE.md` Conventions **and** the identical "Project wiring — hl" block in each of the three agent files under `.claude/agents/`: one
  bullet "Hostage rescue (P15cm)": the mode (cs_ / `tf_mode hostage`, Default and Ghost, multiplayer only), the hostage NPC rule (derives from
  `CNpcBase`, inherits the body on the floor; `models/npc/hostage/hostage.mdl` and `sound/hostage/` imported only), the win order, the call
  rules and numbers, the memory, and the bots' flank plan (also for the bomb retake). Written after the human approves the evidence.

## Done when

All runs and self-tests pass, the clips and `evidence.md` are delivered, the documentation PRs are merged.
