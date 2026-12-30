# P15cu.4 Special Force weapons in a Ghost match - implementation plan

Approved by the human 2026-12-30 ("I only care about the final result. Do it"). Design: `architecture-design.md` (D4.1-D4.6). Depends on task 50 (merged, PrimeXT PR #458, tag `tf-base-455`).

## Branches
- PrimeXT: `tf/p15cu4-ghost-sf-weapons` from `tf-base-455`, PR into the fork's `master`, tag the next free `tf-base-N` (rebase and take the next one if another task merges first).
- hl: `features/p15cu4-ghost-sf-weapons` (own worktree `D:\big-projects\hl-p15cu4`, own `dist\x64`), PR bumping the `game/primext` gitlink, plan, evidence.

## Changes (PrimeXT, `game/primext`)
- `game_shared/tf_ghost_rules.{h,cpp}`: `SpecialForceMayCarry` false for `SniperRifle` and `MarksmanRifle` only (shield yes); `FilterSpecialForceLoadout` and `VipKitRowKept` follow; `kSniperBanNote`.
- `game_shared/tf_zombie_rules.cpp`: **necessary decoupling (not in the design):** `FilterHumanLoadout` (the Zombie survivor's "no shield" rule, P15cr) called `FilterSpecialForceLoadout`; it gets its own body (clears a shield Primary only) so a Zombie match is unchanged.
- `server/tf_ghost_server.{h,cpp}`: Special Force branch of `ApplyLoadout` (clears the sniper Primary, one chat note per human per map, log `TFGHOST equip ... note=<0|1>`), `WeaponBanned` bans a sniper / marksman for a Special Force player before the test-build `DevGrantScope` bypass, `BeginMap` clears the note flags, `OnDisconnect(index)` (called from `ClientDisconnect` in `server/client.cpp`), test-build `SniperNoteShown`.
- `server/bot/tf_bot_loadout_run.cpp`: pool log renamed `TFBOT loadout pool banned removed=<n> why=<vip|ghost|hostage>`.
- Tests: `client/tf_ghost_selftest.cpp`, `server/tf_ghost_test.cpp` (stages `pickup`, `vipkit` changed, `sfsniper`, `sfbots` new).
- `TACTICAL_FORCE.md`: "Special Force weapons in Ghost (P15cu.4)", P15cg.4 marked replaced.
- `hl`: `plans/.../51.../evidence.md` and `evidence/`, the gitlink. `CLAUDE.md` and the agent blocks unchanged (no new project rule).
- No FGD change (no new weapon), no database, no environment variable. Not touched: engine, version, SP behaviour (Ghost is multiplayer only).

## Test cases
- `tf_ghost_selftest`: `TestSpecialForceMayCarry` (5 banned rows by name, shield yes, others yes), `TestFilterSpecialForceLoadout` (AWP, Scout, AR-10, Dragunov, AUG A3 cleared; 12 guns and the shield kept; empty cases), `TestShieldPickupPerTeam`, `TestVipKitInGhost` (all rows kept), `TestSniperBanNote`, `TestShieldBotsInGhost` unchanged.
- `tf_test_ghost`: `equip` (no sniper on any Special Force player, no shield on a bot), `pickup` (shield kept by a human on de_/cs_, refused on as_ and for a bot; every sniper row refused on the floor, from a weaponbox, by give; AWP armoury), `vipkit` (VIP keeps the shield), `sfsniper` (cleared, one note), `sfbots`.
- Existing tests changed (direct consequences of Q7 / Q13, listed in the PR): `TestSpecialForceMayCarry`, `TestFilterSpecialForceLoadout`, `TestShieldPickupPerTeam`, `TestVipKitInGhost`, `tf_test_ghost pickup`, `vipkit`. Any other failing expectation: stop and report.
- Zombie: `tf_zombie_selftest` `FilterHumanLoadout` unchanged and passing (the decoupling).

## Evidence (test build, `TF_LOADOUT_DIR` scratch, run.bat 1600x900, no mouse capture)
Ghost on de_, cs_ (hostages: H55 frag rule) and as_; Special Force human with an AWP profile (note, screenshot), with the shield on de_; a Default match with AWP and shield unchanged; the task 54 `packs-cleared-ban` stage in Ghost as Special Force; real-build smoke run.
