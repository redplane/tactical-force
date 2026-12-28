# P15co.6 Bot team plan lines: implementation plan

Developer agent, 2026-12-28. Pre-approved like P15co.5: written, then implemented without a stop. The plan lines of `data/bots/chat.json` need the human's approval before they ship, so the PRs are opened and **not merged**.
Design: `architecture-design.md` (D6.1 to D6.8). Branches: fork `tf/p15co6-bot-plans` from `tf-base-409`; hl `features/p15co6-bot-plans` (own worktree `.claude/worktrees/p15co5`).

## Changes

Fork `redplane/PrimeXT` (game/primext):

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_chat.{h,cpp}` | `PlanFacts`, `PlanAllowed`, `PlanRefusal`, `TeamPlanWindow`, `Landmark`, `NearestLandmark`, `NeedsBackup`, `SpotEdge`, `HasDirectionWord`, the plan constants, the `{them}` placeholder ("just 1" / "3 of them") |
| `server/bot/tf_bot_chat_server.{h,cpp}` | `Plan( bot, event, PlanDetail )`, `PlaceFor`, the landmarks (bombsites, hostages, our / their spawn, the VIP), per-team windows, per-bot last plan time, the bomb-pickup edge in `Frame`, test build `tf_dev_bot_chat plan <slot> <event> [count place] [force]` and `landmarks` |
| `server/bot/tf_bot_shield_run.cpp`, `tf_bot_grenade_run.cpp` | `flank` at the flank node pick and at the flash flank window |
| `server/bot/tf_bot_retreat.cpp` | `retreat` / `retreat-blind` in `BeginRetreat` |
| `server/bot/tf_bot_brain.cpp`, `tf_bot.h` | `spotted` (`SpotEdge`) and `backup` (`NeedsBackup`, said on the false -> true change; `m_backupSaid`), `KnowsBombDropped` |
| `server/bot/tf_bot_ammo.cpp` | `reload` when the ammo action becomes Reload or Cover within 3 s of seeing a target |
| `server/bot/tf_bot_mission_run.cpp` | `planting`, `planted`, `defusing` at the existing `TFBOT plant start / done`, `defuse start` decisions; `follow-vip` when the role becomes Escort in a VIP round |
| `server/bot/tf_bot_zombie_run.cpp` | `high-ground` in `ZombieSetHold` when the group's spot is high |
| `client/tf_bot_chat_selftest.cpp` | `TestPlanAllowed`, `TestTeamPlanWindow`, `TestNearestLandmark`, `TestNeedsBackup`, `TestSpotEdge`, `TestDirectionWords`, `TestPlanLines` |
| `TACTICAL_FORCE.md` | "Bot team plan lines (P15co.6)" |

hl repository: `content/tactical-force/data/bots/chat.json` ("plans" groups), `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks (D6.8, identical), the gitlink bump, this folder. No weapon: no FGD / loadout / ballistics row.

Deviations from the design:
- `Plan` takes the `CBasePlayer *` of the bot (every hook has it; the chat server needs no `CTfBot`).
- The place text carries its own preposition ("at bombsite B", "at the hostages", "at our spawn", "at their spawn", "near the VIP", "near me") so a line reads "Enemy spotted {place}, {them}." and the count is `{them}`: "3 of them", "just 1" (one placeholder for the count in every spotted / backup line; `{count}` still works).
- `bomb-pickup` is found in `tf_bot_chat_server::Frame` (the bot holds the C4 after knowing it lay dropped within the last 10 s: `CTfBot::KnowsBombDropped`) instead of inside the mission code, which has no single pickup point.
- `follow-vip`, `planted` and `defusing` use the existing decision log lines as the hook points (`TFBOT plant done`, `TFBOT defuse start`, the role change).

## Test cases
`tf_bot_chat_selftest` (test build): every refusal of `PlanAllowed` alone plus the allowed case, `plans` and `on` allow, exactly 5.0 s and 20.0 s allowed, the first refusal reported; the team window (4 allowed, 5th refused, allowed at 60 s, two teams separate, reset, clock back, 40 in 10 minutes); `NearestLandmark` (nearest, 787 u in, 788 u out, none, spawns only, tie); `NeedsBackup`; `SpotEdge` (8.0 s / 7.9 s, staying at 3, nothing in view, first sighting, clock back); `HasDirectionWord`; `TestPlanLines` (the shipped file: no dropped line, every plans group has at least 3 lines, every spotted line gives the count, no direction word, every line fits 100 characters, `{them}` fills). Existing bot, navigation and navmesh self-tests (`TestNavSourcePriority`) keep passing.

## Existing tests touched
None.

## Database impact, environment variables
None.

## Result (2026-12-28)

- Fork PR `tf/p15co6-bot-plans` (from `tf-base-409`), hl PR `features/p15co6-bot-plans`. **Not merged**: the plan lines of `chat.json` need the human's approval. After approval: merge the fork PR, tag the next `tf-base-N`, point the gitlink at the tag, merge the hl PR.
- Tests (test build): `tf_bot_chat_selftest` 159 passed, `tf_bot_selftest` 1943, `tf_nav_selftest` 338, `tf_navmesh_selftest` 233 (with `TestNavSourcePriority`), `tf_create_server_selftest` 156, `tf_chat_selftest` 149: 0 failed. Real build compiles and the real-build smoke (bots, quiet engine.log) passes `logcheck --quiet`.
- Evidence (`evidence/`): `log-excerpts.txt`, `decision-vs-line-table.txt` (each natural plan line next to the bot's own decision line and its receivers), `plan-line-rates.txt`, screenshots 01 to 09. 113 natural plan lines in a 5-round 10-bot match, a VIP round and a Zombie match: no bot said two lines within 20 s, no team more than 4 in 60 s; the other team's bots show `to=0` (the host was not sent them); Free For All and the zombie side: `skip why=no-team` / `why=zombie`; `plans` allows, `off` silences, a switch to `on` applies at once.
- Not covered by a natural line in the runs: `planted`, `defusing`, `bomb-pickup`, `flank` (the bots rarely reach them in short runs); those groups are shown through `tf_dev_bot_chat plan ... force` (evidence 01 to 04) and each hook sits on the decision's own log line (`TFBOT plant done`, `TFBOT defuse start`, `TFBOT flank`) or, for the pickup, the C4 edge.
- Added to the decision code: two decision log lines, `TFBOT spotted slot= count= place=` and `TFBOT backup slot= enemies= health= place=`, so the plan line has its decision next to it.

## Human decision (2026-12-28)

The human approved the 52 plan lines of `chat.json` exactly as they are, no edits (human 2026-12-28). Fork PR merged and tagged, hl PR merged after the self-tests were re-run on the merged tree (master had moved to `tf-base-414`).
