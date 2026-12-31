# P15cv.2 Rebels lose control of the hostages - implementation plan

Task 60, feature F41. Design: `architecture-design.md` (final, approved 2026-12-31; the existing self-test changes it lists are approved). Base: PrimeXT `tf-base-467`.
Branches: PrimeXT `tf/p15cv2-rebels-no-control` (PR into `master`, tag `tf-base-N+1`), `hl` `features/p15cv2-rebels-no-control` (gitlink bump, plan, evidence).

## Changes (PrimeXT, `game/primext`)

- Delete `game_shared/tf_hostage_memory.{h,cpp}` (and from the three CMake lists).
- `game_shared/tf_hostage_control.{h,cpp}`: states Held, LedBySf, Lost, EscapingAlone, Rescued, Dead; events without the Rebel ones; `RadarTeam`, `RadarTeamFor`, `CountsAsHeld`, `kHomeRadius` removed.
- `game_shared/tf_hostage_lost.{h,cpp}`: `GoHomeWhy`, `GoesHome`, `RebelNear` and the Rebel-near constants removed (a Lost hostage waits).
- `game_shared/tf_hostage_rules.{h,cpp}`: `ObeyChance( Trait )` (0 / 50 / 80, no drop); `CallResult` { Follow, StopFollow, OutOfReach, Yield, Locked, RollFailed, GunfightRefused, Ignored, Taken }; a Rebel caller is always `Ignored`; no `refusesCaller`, no `controlLedBySf`.
- `game_shared/tf_hostage_ban.{h,cpp}`: Rebel loadout has no grenade, Rebel pick-up refuses the frag, Special Force carries everything; new `BotGrenadeBans`.
- `game_shared/tf_hostage_hp.cpp`: the Rebel-led case goes (only LedBySf + following gives a bar, to Special Force and team-less spectators).
- `game_shared/bot/tf_bot_hostage.cpp`, `tf_bot_escort.cpp`, `tf_bot_hostage.h`: states removed from `RebelProtects` / `NeedsRescue`; Rebel stray constants removed.
- `server/npc/npc_hostage.{h,cpp}`: no Rebel lead, no go-home / hold-spot return, no back-away refusal, a Rebel's Use logs `TFHOSTAGE use team=rebel ... result=ignored` and does nothing.
- `server/tf_hostage_server.{h,cpp}`: memory, penalty, told-text and refusal rolls removed; `OnKilled` keeps the last-killer name and the kill-feed row; `RadarList` sends only a Special Force-led hostage to Special Force until task 62.
- `server/tf_loadout_server.{h,cpp}`: `ApplyHostagePenalty` removed.
- `server/bot/tf_bot_hostage_run.cpp`, `tf_bot_mission_run.cpp`, `tf_bot.h`: the Rebel stray trip (H79) removed.
- `server/bot/tf_bot_grenade_run.cpp`, `tf_bot.h`: the hostage-in-blast guard is `CTfBot::HostageInFragBlast` (radius + `kFragSafetyMargin`), called by `ThrowSafe` (log `TFBOTH holdfrag`).
- `server/gamerules/tf_hostage_mode.cpp`: comments; the verdicts come from `tf_hostage_ban`.

## Tests

- `client/tf_hostage_selftest.cpp`: `TestHostageControl` (new table), `TestDecideCall`, `TestDecideCallTaken`, `TestObeyChance`, `TestHostageBan`, `TestHostageHpLed`, `TestLostPlan`, `TestMayRun` (changed); `TestRebelUseIgnored`, `TestBotGrenadeBans` (new); removed `TestHostageMemory`, `TestHostageKeys`, `TestObeyDrop`, `TestRolls`, `TestPunishmentsFor`, `TestPenaltyLoadout`, `TestGoesHome`, `TestBackAwaySpread` (they pin removed rules).
- `client/tf_bot_selftest.cpp`: `TestBotGrenadeCountsHostage` (changed), `TestGrenadeHostageBlast` (new), `TestHostageStrike`, `TestHostageLineOfFire`, `TestRescueFirst` (state lists changed).
- `server/tf_hostage_test.cpp` (`tf_test_hostage`): `control` (rewritten, covers the Rebel Use at 1.5 m and 10 m, Special Force-led, Lost, take-over and rescue), `rebel-use` (3 m and 10 m, `ignored`), `lost-*` (a Rebel near never sends it home), `weapons` / new alias `fragban` (verdict table by team), new `sffrag` (the Special Force bot's guard), `radar` and `hpbar` rows without Rebel states; removed `gunfight-neutral` (it pinned a Rebel leader), `mem-*`, the memory / penalty commands. `server/bot/tf_bot_hostage_test.cpp`: the stray stages removed. `server/tf_loadout_test.cpp`: `mags-penalty` and `packs-penalty` removed.

## Existing tests touched

All listed above, each by the approved decision (H125 control, H126 memory, C2 no punishments, H130 HP bar, H131 / H133 weapon rules).

## Not in this task

Round result and frags (61), the minimap (62), Rebel bot hostage hunting (63), documents (64: `CLAUDE.md`, agent blocks, `TACTICAL_FORCE.md`). No new counter `frag-no=hostage` in `TFBOT grenade-stats` (the `TFBOTH holdfrag` line is the evidence).

## Database / environment

None.
