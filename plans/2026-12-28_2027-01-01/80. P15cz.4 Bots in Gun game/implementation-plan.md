# 80. P15cz.4 Bots in Gun game - implementation plan

Pre-approved by the human 2027-01-01 ("Do it, i care about the final result"). Design: `architecture-design.md` (D4.1 - D4.9). Task 85's `tf_bot_melee` is merged
(tf-base-490), so the knife-stage rush ends in the every-game-play slash / stab rule.

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cz4-gungame-bots` from `tf-base-490` (latest tag checked before tagging; the next free tag is taken), PR into `master`, merge, tag.
- `hl`: `features/p15cz4-gungame-bots` from `main`, PR with the gitlink bump and this task folder. Own worktree `d:\big-projects\hl-p15cz1` and its dist.

## Changes (fork, `game/primext`)
- New `game_shared/bot/tf_bot_gungame.{h,cpp}`: `PickRushTarget`, `RushStrafe`, the constants (pure).
- New `server/bot/tf_bot_gungame_run.cpp`: `CTfBot::GunGameStep` (knife-stage rush, D4.4; log `TFBOTGG rush`).
- `server/bot/tf_bot.{h,cpp}`: `GunGameStep` call in the 10 Hz block after `BrainDecide`; `ResetWeaponState`, `m_ggRush` / `m_ggTarget`.
- `server/bot/tf_bot_brain.cpp`: `MeleeFightStep` `approachUnaimed = m_za.on || m_ggRush` and the strafe in the approach (D4.5); `HuntStep` `HuntFollows( src, roam && !m_ggRush )`;
  no SeekCover push for a rusher.
- `server/bot/tf_bot_perception.cpp` (`PickupEnabled` false in a Gun game match), `tf_bot_ammo.cpp` (no low-ammo pick-up roll), `tf_bot_manager.{h,cpp}` (`ShieldPickupOk` false,
  `OnGunGameReequip`, `TFBOTGG unlimited-ammo off why=gungame` once per map, a test-build hit hook), `tf_bot_loadout_run.cpp` (`ResetWeaponState`).
- `server/tf_gungame_server.{h,cpp}`: `Reequip` calls `OnGunGameReequip` for a bot; test build: cvar `tf_dev_gungame_hold`, stage `tf_test_gungame botguns [seconds]`
  (plus the short stages `bot-same-rules`, `bot-dry`, `bot-reroll`, `bot-rush`).
- `client/tf_bot_selftest.cpp`: `TestPickRushTarget`, `TestRushStrafe` (new functions; no existing test touched).
- `TACTICAL_FORCE.md`: "Bots in Gun game (P15cz.4)".
- CMake: the sources are globbed; no list change.

## Test cases
- `tf_bot_selftest` (client): PickRushTarget (nearest reachable by route beats a nearer unreachable, none reachable -> straight, tie -> lower ent, NaN route / distance, n == 0, null),
  RushStrafe (0 outside ( 60, 300 ], alternating sign, per-seed phase, NaN, negative seed).
- Server stages (test build): bot-same-rules, bot-dry, bot-reroll, bot-rush, botguns (every pool gun: a kill, else a hit and a shot; `passed=N/N`).
- Existing tests touched: none. FGD, weapons, catalogue, ammo rows: not involved (no weapon added). Database, environment variables: none.

## Result (implemented 2027-01-01)
- Fork PR redplane/PrimeXT#493 merged, tag `tf-base-492` (the fork master had moved to `tf-base-491` by the P15cx.10 merge; the branch was rebased on it before merging and re-checked).
- Deviations from the design: (1) `HuntStep` is unchanged apart from `HuntFollows( src, roam && !m_ggRush )`; the rush refreshes `m_huntPos` from the target's server position itself every 0.5 s (as `ZombieHunt` does), so no memory entry is needed. (2) `botguns` tries a failing gun up to 3 times (a bot that meets nobody in 30 s is not a gun failure; the time of a dead bot does not count). (3) `bot-rush [near]` places the rushers 350 u in front of the host (evidence helper). (4) The route length is measured for the 8 nearest enemies by straight line (`PathCostTo`), not for all.
- Evidence (test build, de_dust2, 7 bots, `TF_LOADOUT_DIR` scratch): `tf_bot_selftest` 2751 passed, 0 failed; `botguns passed=26/26 failed=none` (every pool gun with a kill, or hits and shots; AR-10 / AUG A3 / Dragunov / Scout / AWP zoomed); `bot-same-rules` 13 passed; `bot-dry` + check (knife in hand, no pickup task) 5 passed; `bot-reroll` + check 4 passed; `bot-rush` + checks pass (no cover / camp task); TDM team knife stage: every member of the team rushes (`TFBOTGG rush-step`, distances shrink, task hunt -> fight); a knife-stage bot's one-hit stab `TFBOT stab ... decision=stab why=kills` and a knife kill at limit - 1 ended the match; real-build smoke run (FFA Gun game, 7 bots, 40 s): clean `engine.log`, exit by command.
- Files: see Changes; no FGD, catalogue, ammo or weapon data row (no weapon added); database and environment variables: none.
