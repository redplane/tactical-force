# P15cq.4 implementation plan: Killing a hostage, punishments and the round result

Design: `architecture-design.md` (D4.1 to D4.7, decisions H57 to H62, H80). The human approved the whole P15cq series and asked to proceed without a plan gate.

## Changes (fork `redplane/PrimeXT`, branch `tf/p15cq4-hostage-punish` from `tf-base-422`; hl branch `features/p15cq4-hostage-kill-punish`)
- `game_shared/tf_hostage_memory.h/.cpp`: `Reason`, `ReasonName`, `DeathFacts`, `PunishmentsFor`, `Punish`, `IsPenalised`, `TakePenalised`; `MapMemory` gets `penalised[]`, `why[]`, `nPenalised` in place of `penalised` / `penaltyPending`; removed `NoteLastHostageKiller`, `RollPenalty`, `kPenaltyChance` (H34 gone).
- `game_shared/tf_round_rules.h/.cpp`: `HostageCounts::lastKilledLed`; `DecideHostage` row (a) (H60).
- `server/npc/npc_hostage.h/.cpp`: the control state and the leader are kept at the moment of death (`ControlAtDeath`, `LeaderAtDeath`), taken before `RaiseControl( Killed )`.
- `server/tf_hostage_server.h/.cpp`: `OnKilled` builds the facts, latches `lastKilledLed`, lists the punished; `OnRoundEnded` removed (nothing latched any more); `ApplyPenalty` takes the list, certain, humans and bots, tells a human (centre text 5 s, chat note to him only); the dev helpers follow.
- `server/gamerules/tf_hostage_mode.cpp`: the `OnRoundEnded` call removed.
- `server/tf_hostage_test.cpp`: stages `mem-punish-held|led|sf|last-led|last-lost` (the existing `mem-*` stages follow the new memory fields).
- `client/tf_hostage_selftest.cpp`: `TestPunishmentsFor` (new), `TestHostageMemory`, `TestRolls`, `TestDecideHostage` (changed / extended).
- `game/primext/TACTICAL_FORCE.md`: the H34 paragraph replaced. hl: `CLAUDE.md` and the `.claude/agents` wiring blocks (win order, H34 removed), the gitlink bump. No FGD change (no weapon), no `import-dev-assets` change.

## Test cases
See architecture-design.md "Tests to define": `TestPunishmentsFor` (every state for a Rebel and Special Force killer, leader and killer the same, the world, no player, unknown team, no leader index, names), `TestHostageMemory` (Punish, duplicates, full table, TakePenalised, cap, Clear), `TestRolls` (RollPenalty row removed), `TestDecideHostage` (the H60 rows, `neverDraw` over `lastKilledLed`), server stages for the five cases with the next-round kit (`mem-weapons-penalty`) and the `TFHOSTAGE end` winner.

## Existing tests touched (approved, H80)
`TestHostageMemory` (the NoteLastHostageKiller rows replaced), `TestRolls` (RollPenalty row removed), `TestDecideHostage` (rows added; the `neverDraw` loop extended). The stages `mem-status` and `mem-lastkill-*` follow the new fields.

## Database impact / environment variables
None.
