# P15cm.8: Hostage rescue acceptance: implementation plan

- **Task:** `p15cm8-hostage-acceptance` (F15cm.8), after P15cm.7d (fork `tf-base-413`). **Authority:** the human, 2026-12-28 ("Do it, I only care about the final result"): no approval gate for this plan. Two human decisions of the same day are recorded as **H52** and **H53** in `../proposal.md` section 8 (this task adds the rows).
- **Branches:** hl `features/p15cm8-hostage-acceptance` (origin/main merged first; carries this folder, `evidence/` and `proposal.md`); a fork branch `tf/p15cm8-hostage-acceptance` and a new tag only if the acceptance finds a bug (the design says: no production code unless a defect is found); hl `features/p15cm8-claude-md-hostage` (separate PR, **not merged**, the human approves it after seeing the clips) carries the hostage rescue entry for `CLAUDE.md` and the "Project wiring - hl" block of the three agent files under `.claude/agents/`.
- **Environment:** own worktree, fork (`game/primext` at `tf-base-413`, `bd62ac6a`) and engine (`bc1b451`) cloned standalone inside it, own `dist\x64` (copied from a finished agent worktree, then the test build installed over it), `.tools\SDL2_VC` and `.tools\vcpkg-cache` copied from the main checkout, a portable ffmpeg (the `imageio_ffmpeg` binary of the machine's Python) in `.tools\ffmpeg\bin`, a scratch `TF_LOADOUT_DIR` per instance, `TF_NO_MOUSE=1`, no focus steal. The human's `dist\x64` and `.git\modules\game\primext\config` are not touched (checked at the end).

## Changes

| File | Change |
|---|---|
| `plans/.../hostage-rescue/proposal.md` | rows **H52** (bot rescue wins stay rare, no more bot-rescue tuning) and **H53** (the stranding review stays) |
| `plans/.../p15cm8-hostage-acceptance/implementation-plan.md`, `evidence.md`, `evidence/` | this plan, the acceptance report, the scripts (`hdr.cfg`, `st_*.cfg`, `run_*.sh`), the extracted logs and the screenshots that were looked at |
| `CLAUDE.md`, `.claude/agents/{product-owner,architect,developer}.md` (separate branch and PR, not merged) | one bullet "Hostage rescue (P15cm)" after the human approves the evidence |
| fork `game/primext` | none unless a defect is found (then `tf/p15cm8-hostage-acceptance`, a new tag, a gitlink bump) |

No production code, no test change, no database, no new environment variable.

## Runs (all in this worktree, test build unless said; every run is one listen server instance with its own `TF_INSTANCE`, port and loadout folder)

1. **Self-tests:** every `tf_*_selftest` of the repo in one script (`evidence/st_selftests.cfg`, `extracts/log-selftests.txt`), including tf_bot, tf_bomb, tf_hostage, tf_nav, tf_navmesh (`TestNavSourcePriority`), tf_mode, tf_npc, tf_ghost, tf_zombie, tf_killmark, tf_create_server.
2. **Acceptance sessions** (`st_session.cfg`; Default on `cs_office` and `cs_italy`, Ghost on `cs_office`; eight bots and the host): HUD counts and the 5:00 clock, a call and a follow (brave refuses a failed roll, the lock, then follows; coward yields at 10 m, follows at 1.7 m), the scared pose at a gun, yield and voice, a coward fleeing to cover, the round-end texts and the kill feed (rescued, last killed by a Rebel, by Special Force, by the world, time out), the last-hostage killer's next spawn, hostage memory (a refusing hostage backs away), H48 (a Rebel with a rifle, a grenade and a flashbang).
3. **Natural rounds** (10 bots, 5 v 5, the product clock, the host a Rebel killed every 12 s as in P15cm.7d), at least 6 rounds each: Default and Ghost on `cs_office` and `cs_italy`; counted by `TFROUND end` why (H52: the rarity of bot rescue wins is accepted, they are reported not tuned).
4. **Create Server:** `tf_dev_createserver` on a `cs_` map (Round time 5:00) and a `de_` map (2:30 kept), then a started server shows the clock.
5. **Navigation mesh:** `cs_militia` with its `.pwf` moved aside in this worktree's dist (hostages follow on the mesh, `TFNAV source=mesh`), then put back (`TFNAV source=waypoints`); `tf_dev_navmesh_ignore_pwf 1` on `cs_office`.
6. **Single-player** `cs_office` / `cs_italy` (mode downgrades to classic, hostages removed, no error); **other modes** on a `cs_` map: Team Deathmatch, Free For All and Zombie remove the hostages.
7. **Real build:** `scripts\smoke-map.bat` on `cs_office` and `cs_italy`, an 8-bot real listen server, `logcheck`.
8. **Clips** for the human's phone (`scripts\make-clip.py` from per-frame screenshots at `sys_timescale` 0.15 when the desktop cannot be captured, else `scripts\record-clip.ps1`): a call and follow then a rescue, a coward fleeing to cover, the scared pose and voice, the round end with the HUD, the Rebel weapon limit message. Clips live in `.tools\clips`, never committed.

## Test cases

None new (an acceptance task). Existing tests touched: none.

## Documentation

`evidence.md` lists, for every acceptance item, the run, the log line and the screenshot or clip, and says what each picture shows (every picture was looked at first). The CLAUDE.md and agent-wiring bullet is the second PR.

## As run

Every run above was made; no fork change was needed (see `evidence.md`). Differences from the plan: the natural `cs_militia` runs with its `.pwf` stalled (listen-server stall, section 9 of the evidence) and the mesh comparison was made on `cs_office` with `tf_dev_navmesh_ignore_pwf 1`; clip 2's flight is short on `cs_office` (the stage's own geometry).
