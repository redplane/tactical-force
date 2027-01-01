# 99. P15dc.1 - implementation plan

Human 2027-01-02: run the P15dc tasks to the end, no plan approval stop; Q-DC1 answered "still appear" (the "New weapon" centre line shows at every spawn, a kept respawn too).

## Changes (fork `redplane/PrimeXT`, branch `tf/p15dc1-gungame-order` from `tf-base-497`)
- New `game_shared/tf_gungame_order.{h,cpp}`: `Order { Sequential, Random }`, words, labels, `FromWord`, `FromSaved`; in the server, client and menu CMake lists.
- `game_shared/tf_gungame_rules.{h,cpp}`: `Sequence`, `AppendPass` (xorshift32 Fisher-Yates, first gun never the last of the list so far), `NeedsPass`, `IdAt`, `PassOf`, `kMaxSequence` 256.
- `server/tf_gungame_server.{h,cpp}`: cvars `tf_gungame_order`, `tf_gungame_order_vote`; the order read in `BeginMap` (+ pass 1); `EquipSpawn` (first gun / pending kills / kept gun); `OnDeath` keeps the queue; `OnMatchStart`, `OnDisconnect` clear the slot; `Frame` and `EquipSpawn` use one `Advance` (Random chain or Sequential steps); equip log gains `order= step=`; accessors `MatchOrder`, `RequestedOrder`, `Step`, `List`; new `tf_test_gungame` stages.
- `client/tf_gungame_selftest.cpp`: `TestGunGameOrderWords`, `TestGunGamePass`, `TestGunGameNewPass`, `TestGunGameSequenceSteps`.
- `TACTICAL_FORCE.md`: a "Gun game weapon order (P15dc.1)" paragraph.
- hl: the `game/primext` gitlink and this folder.

## Tests
Client self-test (above) and server stages `kept`, `posthumous`, `posthumous-knife`, `order`, `seq-steps`, `seq-pass`, `seq-late`, `seq-team`, `restart`, `order-vote`, `order-bad`, plus every existing gungame / map_vote / bot / loadout self-test and stage.
Existing tests touched: `multikill` is made order-aware (the Sequential branch checks steps); no check is weakened.

## Other
Database: none. Environment variables: none (two server cvars). FGD: no new weapon. `tf_version.h` unchanged (task 100).
