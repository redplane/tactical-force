# P15cm.1 Hostage rescue mode on cs_ maps: implementation plan

Status: IMPLEMENTED (plan approved by the human 2026-12-26; answers to the four questions applied, see "Implementation notes" at the end).
Design: `architecture-design.md` (same folder), decisions `../proposal.md` section 8 (H1 to H40, approved 2026-12-26).

## Branch / PR plan

- **Fork (`redplane/PrimeXT`):** branch `tf/p15cm1-hostage-mode` from the latest tag (`tf-base-392`; re-check for a newer tag before starting). PR into the fork `master`, merge, tag `tf-base-393`. Commit trailers: none needed (no upstream backport).
- **hl:** branch `features/p15cm1-hostage-mode`, created from `features/p15cm-hostage-rescue-proposal` (commits 0effa44, 6d8c41b), base for the PR: `main`. So the **plans branch reaches main in this task's PR**: the PR carries the whole `plans/2026-12-21_2026-12-25/hostage-rescue/` tree (proposal, features, all P15cm.1 to .8 folders) plus this task's gitlink bump, `evidence.md`, and the hl docs. (Alternative if the human prefers: merge the plans branch to main first in its own PR; then this PR is rebased on main and only holds the task. Default: rides in this PR.)
- hl PR also: `plans/.../p15cm1-hostage-mode/evidence.md`, and the proposal.md H14 note (already done in this branch, see below). The hl `CLAUDE.md` + three agent wiring blocks bullet is NOT in this task (design: after P15cm.8).
- Worktree rule: all work in this worktree; fork work in its submodule checkout inside the worktree; I will verify `game/primext` `core.worktree` in the main checkout stays intact and report if broken. Separate dist, no mouse capture, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`.

## Done already (plan-phase edit)

- `proposal.md` section 8, row H14: added the human's note (characteristic hidden for now; future model per characteristic). Design consequence: in P15cm.2 the trait is one small enum plus a single `ModelFor( trait )` function. In P15cm.1 the `Record.trait` string is stored but unused; I add the enum and the one mapping function (all traits -> the one hostage model) now, in `tf_hostage_rules`, so P15cm.2 only fills it in. Needs approval (small addition to the architect's contract).

## Changes (all paths under `game/primext/` unless noted)

New files:
- `game_shared/tf_hostage_rules.{h,cpp}`: pure zone / filter / killer rules (+ `enum class Trait`, `ModelFor( Trait )`, `TraitFromName`).
- `server/gamerules/tf_hostage_mode.{h,cpp}`: `CHostageMode : CTeamRoundModeBase`, `tf_hostage_mode::Create/RegisterCvars/RunTestStage` (the test stages and `tf_dev_hostage_follow` only under `TF_DEV_TESTS`).
- `server/tf_hostage_server.{h,cpp}`: records, zones, round reset, counts, kill latch, logs.
- `server/npc/npc_hostage.{h,cpp}`: `CNpcHostage` shell (`hostage_entity`).
- `server/entities/tf_hostage_zone.{h,cpp}`: `func_hostage_rescue`, `info_hostage_rescue`.
- `client/tf_hostage_selftest.cpp`: `tf_hostage_selftest` (test build).
- `plans/.../p15cm1-hostage-mode/evidence.md` (hl).

Changed files:
- `game_shared/tf_game_mode.{h,cpp}`: `Mode::HostageRescue = 7`; `FromSetting` "hostage"/"hr"/"rescue"; `FromMapName` `cs_` -> HostageRescue (Missing::None); `HasTeams`, `PlaysTeamRounds`; SP downgrade to Classic; Ghost on cs_ -> HostageRescue + ghost; `Name` "hostage-rescue"; `KeepsHostages`.
- `game_shared/tf_round_rules.{h,cpp}`: `Why` +4, `HostageKiller`, `HostageCounts`, `DecideHostage`, `WhyName`.
- `game_shared/tf_create_server.cpp` (`DefaultPlayFor`), `tf_handshake.cpp` (`GameplayFor`), `tf_spectate_rules.cpp` (`Applies`), `tf_score_panel.{h,cpp}` (`kHostageRescue = 7`).
- `server/gamerules/tf_mode.{h,cpp}` (3 hooks, `Create`, `RegisterCvars`), `server/gamerules/gamerules.cpp` (TFMODE "not implemented" line only for `es_`).
- `game_shared/npc/tf_npc_types.cpp`: `hostage` type row.
- `server/dll_int.cpp` (`DispatchSpawn`): the hostage map filter and scientist -> hostage replacement.
- `server/CMakeLists.txt`, `client/CMakeLists.txt`: new sources.
- `client/tf_mode_selftest.cpp`, `client/tf_bomb_selftest.cpp`: see tests.
- `TACTICAL_FORCE.md`: section "Hostage rescue on cs_ maps (P15cm)".
- hl: gitlink `game/primext` bump.
- FGD: **no change** (no weapon added; hostage entities only for map editors: I will check whether `tactical-force-cs.fgd` already lists `hostage_entity` / `func_hostage_rescue` / `info_hostage_rescue`, and add the missing ones with CRLF kept, listing it in the PR; asked below).

Not touched: wire protocol versioning (`tf_version.h`), engine, menu, Create Server UI, no weapon work (so no loadout, ballistics, back-weapon or ground rows apply). No database, no env vars (README table unchanged).

Wire: `TFMode` byte value 7 (see design).

## Test cases

Self-tests are the project's test mechanism (no automated suite); all run in the test build.

`tf_hostage_selftest` (new):
- TestHostageZones: BrushZone inside/outside/edge; PointZone 63.9 in / 64.1 out + height; SpawnZone 157.4 in / 157.6 out + height band; BuildZones (brush+point -> no fallback; none + 3 spawns -> 3 fallbacks; none + 0 -> 0; cap respected); InsideAny.
- TestHostageFilter: IsHostageClass (3 classes, case-insensitive, `hostage_entityx`, "", nullptr false); ShouldRemove (class x keeps true/false; scientist on cs_ x keeps; scientist on de_); ReplaceScientist only cs_ + keeps.
- TestHostageKiller: KillerOf Rebel, Special Force, Unassigned, Spectator, -1.
- TestHostageTrait (my addition): TraitFromName coward/neutral/brave/random/garbage; ModelFor returns the one model for every trait and never null.

`tf_bomb_selftest.cpp` new `TestDecideHostage` (every row of the decision, every branch): nobody on a team; one-team rule off; total 0 -> elimination answers (3 cases); (a) all dead x lastKiller Rebel / SF / None; (a) beats (c); (b) rescued+dead mix; (b) not when rescued 0; (c) / (d) / both dead with hostages alive; (e) clock out with 1 alive, also 3 of 4 rescued; clock out with 0 alive -> TimeUp draw; WhyName of the four new values and "" past the end.

`tf_mode_selftest.cpp` new checks: FromSetting "hostage", " HR ", "Rescue"; Resolve( "", "cs_x", MP ) -> HostageRescue / Prefix / Missing::None; Resolve( "hostage", "de_x", MP ) -> Setting; Name; HasTeams / PlaysTeamRounds / KeepsHostages; SP downgrade; Ghost on cs_.

Server stages `tf_test_hostage <stage>` (test build; one `TFHOSTAGETEST <stage> ok|FAIL` line each): zones, reset, rescue, lastkill-rebel, lastkill-sf, lastkill-world, timeout; each prints "mode not active" in SP.

## Existing tests touched (H40 confirmed by the human)

`client/tf_mode_selftest.cpp` lines 84, 105, 126, 312: `cs_` expectations change from Elimination / `Missing::Hostage` to HostageRescue / `Missing::None` (line 126 stays Classic, `Missing::None`), exactly as the design table. Messages updated. `tf_create_server_selftest.cpp` 57/64 and `tf_mode_selftest.cpp` 521-527 stay unchanged (verified when run). No other existing test edited; if a further one fails I stop and ask.

## Verification and evidence (as design)

Build x64 test and real (`scripts\build-game.bat x64 test`, then real); run all three self-tests plus the map-filter and zone checks; evidence runs on `cs_office` (listen server `+maxplayers 8`, bots 3v3; TDM no hostage; Ghost -> hostage-rescue + ghost; SP no hostage); real-build smoke run via `scripts\smoke-map.bat`. Screenshots only where useful (hostage standing, corpse on floor). Results in `evidence.md`.

## Questions for the human

1. Plans delivery: OK that the whole plans tree rides in this task's PR (default), or merge the plans branch to main first?
2. OK to add the small trait enum + single `ModelFor` mapping now (H14 note), rather than waiting for P15cm.2?
3. FGD: the weapon rule does not apply; OK to add the three hostage entities to the FGD if they are missing (no other FGD change)?
4. The shell hostage needs a model: the design falls back to the installed `models/hostage.mdl` (CS asset, dev install only). Confirm that file is present in the dev install, else I use a placeholder player model for evidence only.

## Implementation notes (2026-12-26, after the approval)

Human answers applied: (1) the plans tree rides in this PR; (2) the trait enum and the single `ModelFor` mapping are in `tf_hostage_rules`; (3) the FGD already lists `hostage_entity`, `func_hostage_rescue` and `info_hostage_rescue`, so it is unchanged; (4) the hostage models reach a dev install through nine plain rows in `scripts\import-dev-assets.bat` (`hostage.mdl`, `hostage01..08.mdl` from `%TF_CZ_ROOT%\cstrike\models`, SHA-256 pinned; 436 -> 445 files), no placeholder model. Time-out rule restated by the human: any living hostage not rescued at time 0 means the Rebels win; the planned "clock out with 0 alive -> TimeUp draw" test is replaced by a test that zero alive is always decided by (a) or (b), never a draw.

Deviations from the architect's design (all small, none change a decision):
- **No `hostage` row in `tf_npc_types`**: the table is the Black Ops soldier's (gun poses, weapons body group) and two existing tests pin `TypeCount() == 1` (`tf_npc_selftest.cpp:85`, `:932`); an extra row would break them. The hostage constants live in `tf_hostage_rules` (class name, model, 100 HP) instead.
- `TestDecideHostage` and the new mode checks are in the new `tf_hostage_selftest.cpp` (not appended to `tf_bomb_selftest.cpp` / `tf_mode_selftest.cpp`), so no existing test file gains cases; only the four H40 lines of `tf_mode_selftest.cpp` change.
- **Two more existing test lines change, forced by the same decision (cs_ is no longer Elimination, mode 7 exists)**, found by running the self-tests: `tf_ghost_selftest.cpp` "Ghost on cs_: elimination as Default" now expects `HostageRescue` (H2), and `tf_zombie_selftest.cpp` "Mode::Zombie is wire value 6" used `Name( (Mode)7 ) == ""` as its out-of-range probe (7 is now named), now `(Mode)9`. Reported to the human in the PR.
- `game_shared/tf_name_tags.cpp` `HudAllows` capped the team modes at `Mode::Zombie`; raised to `Mode::HostageRescue` (found by reading every `Mode::Zombie` use), with a check in `tf_hostage_selftest`.
- A test stage `killone` was added to `tf_test_hostage` (the world kills one hostage, the round goes on) for the corpse evidence; `CNpcHostage::Dying()` makes a hostage count as dead in the frame it is killed (`pev->deadflag` follows later), so the last kill ends the round in its own frame.
- The scientist replacement runs before the Half-Life filter in `DispatchSpawn` (the filter would otherwise remove `monster_scientist` first).
