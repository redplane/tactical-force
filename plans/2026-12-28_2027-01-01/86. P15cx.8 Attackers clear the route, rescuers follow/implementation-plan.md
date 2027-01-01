# 86. P15cx.8 Attackers clear the route, rescuers follow - implementation plan

Pre-approved by the human ("Attackers will attack to clean the route, the rescuer will follow. Rescuers should not go alone"); implemented as `architecture-design.md` says.

## Branches
PrimeXT `tf/p15cx8-clear-then-follow` from `tf-base-483` (rebase onto the latest `tf-base-N`, next free tag); hl `features/p15cx8-clear-follow` (this folder, evidence, gitlink; merge `main`, keep the newer tag).

## Changes (PrimeXT)
- `game_shared/bot/tf_bot_escort.{h,cpp}`: `FrontAlong`, `RescuerFollow`, `FollowTargetAlong`, `GoAloneWhyName`, `ClearerHolds`, `DealClearers`, `FrontStalled`, `RescuerAt30H182`, `At30State2Name` (C1-C6).
- `server/tf_hostage_server.{h,cpp}`: `Rescue83()` and test cvar `tf_dev_rescue_83` (registered in `tf_bot_hostage_test.cpp`).
- `server/bot/tf_bot_flank_run.{h,cpp}`: the cleared front per leading rescuer (`UpdateFronts`: marks of the living teammates within 8 m of his route, 20 s), the clearers (`clearFor`, `DealClearers`, `clearers` log, the guard clears when no attacker is left, the stall log), accessors `FollowOn`, `FrontOf`, `ClearForOf`, `NoteHeld`, `HeldBehind`, `SfCounts`, at30 `state=held`.
- `server/bot/tf_bot_attack_run.cpp`: a clearer holds beyond 30 m ahead of the rescuer (`clearer` log); the leader follows behind the front (`follow` log every 2 s: my, front, gap, move, why; hold / walk / alone with the reason); a guard that clears walks 15 m ahead.
- `server/bot/tf_bot_escort_run.cpp`: an approaching rescuer shoots while he keeps walking (C7, `FightWhileLeading`, the walk is `HostageMoveStep`).
- `server/bot/tf_bot_hostage_run.cpp`, `tf_bot_brain.cpp`, `tf_bot.h`: the rescuer task gate `RescuerTaskGate` (hunt, answer, cover longer than 2 s are removed for a rescuer in his mission role; `rescuer-gate` log) - the named cause of `rescuers-strayed`.
- Tests: `client/tf_bot_selftest.cpp` (5 new functions), stage `follow-kill` in `tf_bot_hostage_test.cpp`.

## Deviations (planned)
- No `borrow` of a free rescuer as clearer (C4's last step): with no attacker and no guard he holds, and the last-alive / humans-only exceptions apply.
- `follow-front`, `rescuer-gate` stages are shown by the natural rounds' `follow` / `rescuer-gate` lines and the tally; `follow-kill` is the one staged check.
- Request for more attackers after 10 s of stall is the guard joining the clearers (every attacker already clears for some leader).

## Existing tests changed
None planned.
