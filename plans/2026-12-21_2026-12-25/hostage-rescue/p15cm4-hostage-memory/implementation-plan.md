# P15cm.4 Hostage memory across rounds: implementation plan

Status: approved in advance by the human (2026-12-26: "Do it, I only care about the final result"; the design H1 to H40 is approved). Implemented straight after this plan.
Design: `architecture-design.md` (same folder), decisions `../proposal.md` section 8 (H28, H30 to H34).

## Branch / PR plan

- **Fork (`redplane/PrimeXT`):** `tf/p15cm4-hostage-memory` from `tf-base-395` (the latest tag, re-checked). PR into the fork `master`, merge, tag `tf-base-396`.
- **hl:** `features/p15cm4-hostage-memory` from `main`: the gitlink bump, this plan, `evidence.md` and the evidence files. PR into `main`.
- Own worktree; the fork and the engine are standalone clones inside it (the main checkout's `game/primext` `core.worktree` is never touched; checked at the end). Own `dist\x64`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`.

## Changes (fork, under `game/primext/`)

- `game_shared/tf_hostage_memory.{h,cpp}` (new, pure): `PlayerKey`, `IsRealAuthId`, `MakeKey`, `SameKey`, `MapMemory`, `Clear`, `NoteHostageDeath`, `NoteLastHostageKiller`, `IsSfKiller`, `IsPenalised`, `ObeyChance` (the braveness drop with floors), `RollRefuses`, `RollPenalty`, `PenaltyLoadout`.
  Added to the client, server and menu CMake lists (`CMakeLists.txt`, `client/CMakeLists.txt`, `server/CMakeLists.txt`): the menu DLL compiles `tf_hostage_rules.cpp`, which now forwards to it.
- `game_shared/tf_hostage_rules.{h,cpp}`: `ObeyChance` forwards to `tf_hostage_memory::ObeyChance` (the P15cm.3 test `TestObeyChance` is unchanged and still passes: 0 / 50 / 80 / out of range 0).
- `server/tf_hostage_server.{h,cpp}`: the `MapMemory` for the map, `KeyOf` (name + `GETPLAYERAUTHID`), `OnKilled` adds the key, the following death and the -1 frag (H28); `OnRoundEnded` (LastHostageKilled -> the penalised player); `OnRoundBegun` = `ApplyPenalty` then `RoundStartRolls`;
  test build: `SetForcedMemoryRoll`, `PrintMemory`, `ClearMemory`, `DevNoteLastKiller`.
- `server/tf_loadout_server.{h,cpp}`: `ApplyHostagePenalty( pl, kept, size )`: builds the carried catalogue loadout, `PenaltyLoadout`, removes what is not kept (and its ammo), gives the HK USP when no secondary, puts the best kept weapon in hand.
- `server/npc/npc_hostage.{h,cpp}`: `m_bWasFollowing` (set in `Killed`), the refused keys (`ClearRefused`, `AddRefused`, `Refuses`), `CallFacts.refusesCaller` and the braveness drop in `Call`, `ServiceBackAway` (3 m away along the navigation, at most once per 2 s, never while following), the call log line gains `refuses=` and `deaths=`.
- `server/gamerules/tf_hostage_mode.cpp`: `OnRoundBegun` (new override) and `OnRoundEnded` call the server; test stage `mem-end`.
- `server/tf_hostage_test.cpp`: the stages and commands listed below. `client/tf_hostage_selftest.cpp`: the new tests. `TACTICAL_FORCE.md`: the memory rules.

Not changed: the FGD (no weapon), `import-dev-assets.bat` (no asset), any existing test.

## Test cases

`tf_hostage_selftest` (test build, pure): `TestHostageKeys` (every non-real id, letter case, a real id, `MakeKey` blanks a LAN id, `SameKey` rows: both ids equal / different with the same name / one absent by name / both absent by name / empty name, a 40-char name cut to 31, a null name),
`TestHostageMemory` (`Clear`, an SF killer added once on two kills, a Rebel killer not added, the world and following, no key with `killerIsSf`, SF + following, `IsSfKiller` by id, the table limit, `NoteLastHostageKiller` with a key and with nullptr, `IsPenalised`),
`TestObeyDrop` (neutral 50 40 30 20 10 10 10, brave 80 70 60 50 40 30 30 for d 0..6 through both entry points, a coward 0, d < 0 as 0, an unknown trait, a huge count), `TestRolls` (0.49 / 0.50, 0.79 / 0.80), `TestPenaltyLoadout` (a full loadout, no secondary -> HK USP, no melee -> knife, valid inside the budget).
Server stages (`tf_test_hostage`, one `TFHOSTAGETEST` line each, cs_office, bots): `mem-status-empty`, `mem-sfkill` (twice), `mem-rebelkill`, `mem-followkill`, `mem-call` (forced roll 0: Refused exactly when the hostage refuses him, else follow), `mem-backaway`, `mem-obey` (rolls just under / over the chance for neutral, brave, coward),
`mem-lastkill-host|sfbot|rebelbot`, `mem-weapons-penalty|full`, `mem-end`, and the map change (`TFHOSTAGE memory clear`).
`tf_navmesh_selftest` (`TestNavSourcePriority`) and the other self-tests must keep passing.

## Existing tests touched

None edited.

## Database / wire / env

No database, no wire change, no environment variable. Test-build console: `tf_dev_hostage_memory`, `tf_dev_hostage_memory_clear`, `tf_dev_hostage_memroll <0..1|off>`.

## Deviations from the design (repeated in the PR)

1. **`ApplyPenalty` and `RoundStartRolls` run in `OnRoundBegun`, not `OnRoundSpawned`:** the bots get their kit in `tf_bot_manager::OnRoundStart`, which runs after `OnRoundSpawned` and would hand a penalised bot his rifle back. `OnRoundBegun` runs after the bots' kit.
2. **The auth-id placeholder list also holds the engine's own strings** (`ID_BOT`, `ID_LOOPBACK`, `ID_LAN`, `ID_`): `SV_GetClientIDString` in the pinned engine returns those, not the Steam names the design listed. The design's names are kept too.
3. **`PenaltyLoadout` is applied to a loadout built from what the player carries** (catalogue rows), then the difference is removed: one rule for a human and a bot, the C4 and items with no catalogue row untouched. The penalty does not give the HK USP on a melee-only map (fy_ / aim_).
4. The `CHostageMode` stage list and the test harness got `mem-*` stages instead of the design's `memory-refuse` ... `memory-clear` names (one action per stage, the round changes are the script's `mem-end`).
