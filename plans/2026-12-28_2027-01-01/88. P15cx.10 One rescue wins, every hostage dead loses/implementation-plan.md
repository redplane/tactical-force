# P15cx.10 implementation plan (H184, H187-H189)

Branches: PrimeXT `tf/p15cx10-one-rescue-wins` from `tf-base-490`, hl `features/p15cx10-one-rescue-wins` from `origin/main`.

## Changes
- `game_shared/tf_round_rules.{h,cpp}`: `HostageTarget` (ceil(N/2)) replaced by `HostageRescueTarget` (1) and `HostageKillTarget` (N); `HostageCounts` gains `killTarget`. `DecideHostage` keeps its order (latch first), the latch now fires at the first rescue or the N-th death.
- `game_shared/tf_hostage_rules.{h,cpp}`: round-end texts (H188), `DeadTarget`.
- `server/tf_hostage_server.{h,cpp}`: `g_target` = rescue target 1, `g_killTarget` = N, `KillTargetOf()`, `LatchTarget` by kind; the `TFHostage` target byte is 1.
- `client/hud_panels_draw.cpp`: RESCUED x / 1, DEAD x / N (N = alive + rescued + dead).
- `server/gamerules/tf_hostage_mode.cpp` (test stages): `killhalf-*` kill every hostage (kill target), `sametick` is now "N-1 dead, the last rescued: Special Force at the first rescue".
- `game_shared/bot/tf_bot_route_ambush.{h,cpp}`: `KeeperCount`. `server/bot/tf_bot_team.cpp` (`AmbushSplit`): one Rebel bot per zone cluster (<= 2, <= half) takes the existing holder post (`holdZone`), the others ambush; logs `TFBOTH keeper`, `TFBOTH split ... keepers=`.
- Tests: `client/tf_hostage_selftest.cpp` (changed for H184: `TestHostageTarget`, the `TestDecideHostage` loop and N table, two `RoundEndText` checks), `client/tf_bot_selftest.cpp` (`TestKeeperCount`).

## Existing tests changed (H184, the rule the human replaced)
`TestHostageTarget` (ceil(N/2) -> 1 / N, `DeadTarget`), `TestDecideHostage` (N table 1..7 and 12: first rescue, all dead, n-1 dead no decision, clock), `RoundEndText` HostagesRescued / HostagesKilled strings. Stages `sametick` and `killhalf-*` rewritten.

## Deviations
The keeper uses the existing P15cv.5 holder post (within 15 m of the zone) instead of a new 12 m post with H155 sight limits; log has slot / zone / distance, no spot / sight fields.

No database, no environment variables, no FGD change.
