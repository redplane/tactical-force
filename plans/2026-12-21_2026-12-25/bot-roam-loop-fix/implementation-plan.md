# Bot roam-loop fix: no search for the node under the bot (developer, 2026-12-24)

Report (from the stuck-bot fix, hl #412): in a Zombie match on de_dust2_cz about 12 000 `TFBOT task slot=N task=roam goal=191 from=191 nodes=1` lines in 240 s.
No approval gate (the human only wants the result). Fork branch `tf/bot-roam-loop-fix` from tf-base-358, hl branch `features/bot-roam-loop-fix`.

## Root cause
The line comes from `CTfBot::PlanToResult`, which logs every path search as `task=roam`; it is not the roam goal picker (`PickRoamNode` already excludes the current node, and its pick
shows as a separate `TFBOT roam slot= goal= ...` line, which is absent around the loop). The loop is `CTfBot::WalkTo( point, direct = false )` (`server/bot/tf_bot_brain.cpp`):
it plans a path to the node nearest to the point whenever the follower is not active. When the target (a melee chase target in `FightEnemy`, a hunted enemy in `HuntEnemy`,
a holder's place) is in the same node cell as the bot, the goal node is the node under the bot: the path has one node, the follower arrives at once, `WalkTo` returns "arrived" with no
step taken, and the next frame plans the same one-node path again. Measured on the baseline (tf-base-358, test build, 10 bots, 240 s): 1 381 self plans, 1 227 of them by one bot in
`FightEnemy` (task 7) and the rest in `HuntEnemy`. The bot stood still in front of its target at 60 searches a second (a wasted path budget; the Zombie crowd at 191 / 255 is where
zombies and humans meet, so most of it is there). Not the cause: the Zombie holder code (`ZombieHumanMove` has its own arrived state and never loops), the roam goal pick, the after-countdown roll.

## Changes (fork)
- `game_shared/bot/tf_bot_replan.{h,cpp}` (new, pure): `PlanForWalk( from, goal, lastGoal, lastAt, now )` -> `Search` or `Straight` (goal is the node under the bot, or the same goal was searched less than `kMinReplanS` 0.5 s ago); `RoamGoalOk( goal, from )`.
- `server/bot/tf_bot_brain.cpp` `WalkTo`: `Straight` walks straight at the point (the `direct` branch) instead of searching; `Search` records goal and time (`m_lastWalkGoal`, `m_lastWalkAt` in `tf_bot.h`).
- `server/bot/tf_bot.cpp` `PickGoal`: `RoamGoalOk` guard (a roam goal is never the node under the bot).
- Shared code: classic, TDM, FFA, Ghost and Zombie all use `WalkTo`; no game-play-specific branch. Holders: `ZombieHumanMove` is unchanged (a holder at its place holds).
- `client/tf_bot_selftest.cpp`: `TestReplanRule` (new tests only). No existing test touched. No FGD, import script, env var, database, `tf_version.h` change.

## Tests
- `tf_bot_selftest`: 1437 -> 1449 passed, 0 failed (`TestReplanRule`: own-node goal is straight, same goal within 0.5 s is straight, after 0.5 s searched, other goal searched, clock reset, -1 nodes left to the search, 10 s at 60 Hz searches at most 21 times, roam goal never the current node, `PickRoamNode` with one or two crowded nodes).
- Evidence (test build, `TF_LOADOUT_DIR` scratch, own dist, no mouse): `evidence/roam-counts.txt`.
