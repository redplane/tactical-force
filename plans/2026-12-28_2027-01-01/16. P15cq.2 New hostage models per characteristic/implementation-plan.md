# P15cq.2: New hostage models per characteristic: implementation record

Plan approved by the human 2026-12-28 (answers: the Jump / Fall name check changes under H80; `%USERPROFILE%` defaults; the four installed names are final).
Fork PR redplane/PrimeXT#420 (tag `tf-base-419`), branch `tf/p15cq2-hostage-models`; hl branch `features/p15cq2-hostage-models`.

## Changes

- `game_shared/tf_hostage_rules.h/.cpp`: 35 `Seq` roles by the models' own sequence names, `ModelVariants`, `ModelFor( trait, variant )`, `ModelPathCount/At`, `DeathRoleFor`, `FlinchRoleFor`; `kFallbackModel`, `kScientistModel`, `kSequenceGroupFiles` removed.
- `server/npc/npc_hostage.*`: four models precached, a variant drawn at every round start, mapper `model` / `skin` / `body` ignored, sequence groups required only when a sequence uses them, roles resolved with their variants, `ApplyPose` rewritten (idle variants re-picked, follow, scared, cower into / loop / exit, crouch idle / walk, scared walk / run, walk back, wave, yes, no, flinch by limb), crouch with the leader (H69), death by hit group through `GetDeathActivity` / `SetActivity`.
- `server/tf_hostage_server.*`, `server/dll_int.cpp`: the record and the scientist replacement no longer carry model, skin and body.
- Tests: `client/tf_hostage_selftest.cpp` (TestHostageSequences, TestHostageModelComplete, TestHostageTrait rewritten, TestDeathAndFlinchRoles new, Jump / Fall check moved), `server/tf_hostage_test.cpp` stages `models`, `pose <role>`, `leader-duck`, `death-floor <case> [hitgroup] [duck] [shot]`.
- `scripts/import-dev-assets.bat`: the nine CZ hostage rows removed, four rows (`coward_a`, `coward_c`, `calm_a`, `calm_b`, SHA-256 pinned) from `TF_HOSTAGE_EP1_DIR` and `TF_HOSTAGE_CSO_DIR`; `README.md` env table; `game/primext/TACTICAL_FORCE.md`.
- No weapon, FGD, database or wire change. The characteristic is never sent.

## EP1 `*01.mdl` stubs

Not needed: no sequence uses group 1, and the engine loaded both EP1 models without the stubs (no `Host_Error`, test and real build). Not imported.
