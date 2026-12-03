# P15n implementation plan

Approved by the main session for the human (2026-12-03).

- Fork `tf/p15n-remove-tf-npc-spawn-alias`: in `server/npc/tf_npc_spawner.cpp` remove the `tf_npc_spawn` registration in `RegisterCvars`, `SpawnAlias_f` and its `Spawn_f` forward declaration (nothing else uses them). `TACTICAL_FORCE.md`: the old name is noted as removed.
- hl `features/p15n-remove-tf-npc-spawn-alias`: `README.md` text updated, `game/primext` gitlink bumped to the next `tf-base-N`. Grep of scripts, cfgs and self-tests: no other user of `tf_npc_spawn`. Historical plan text unchanged.
- Tests: real and test build clean; test build: `tf_dev_npc_spawn` spawns a Black Ops NPC, `tf_npc_spawn` is `Unknown command`, `tf_npc_selftest` passes; real build SP `de_dust2_cz` smoke, no `Host_Error`.
- No database, environment variable, FGD or weapon changes.
