# P15cm.2 The hostage NPC: implementation plan

Status: approved in advance by the human (2026-12-26: "Do it, I only care about the final result"; the design H1 to H40 is approved). Implemented straight after this plan.
Design: `architecture-design.md` (same folder), decisions `../proposal.md` section 8.

## Branch / PR plan

- **Fork (`redplane/PrimeXT`):** `tf/p15cm2-hostage-npc` from `tf-base-393` (re-checked: the latest tag). PR into the fork `master`, merge, tag `tf-base-394`.
- **hl:** `features/p15cm2-hostage-npc` from `main` (`b524d23`), PR into `main`: the gitlink bump, `scripts\import-dev-assets.bat`, this plan, `evidence.md` and the evidence files.
- Own worktree; the fork and the engine are standalone clones inside it (the main checkout's `game/primext` `core.worktree` is never touched; checked at the end). Own `dist\x64`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`.

## Findings that shape the work (read from the installed CZ model)

- `hostage.mdl` is a 129-sequence model with **9 sequence groups**: `wave` is in group 4 and `cowering_in_corner` in group 3. The engine builds the group file name from the model path
  (`<model dir>/<model name>NN.mdl`) and calls `Host_Error` when it is missing. So `hostage01..08.mdl` (IDSQ files, not studio models: the architecture's "variants" are the
  sequence-group files of `hostage.mdl`, there are no model variants) must sit next to the model: they are installed as `models\npc\hostage\hostage0N.mdl`, and the hostage refuses to
  spawn (clear `TFHOSTAGE` line, no `Host_Error`) when one is missing. Every Seq role of the design exists in the model (idle1, idle3, idle4, wave, fear1, fear2, panic, eye_wipe, walk, walk_scared, run, run1, crouch_idle, crouch_idle2, cowering_in_corner, flinch, flinch1).
- The `.ztmp` files of the CS RED hostage sound folder are skipped; the exact names are in the voice table.

## Changes (fork, under `game/primext/`)

- `game_shared/tf_hostage_rules.{h,cpp}`: `TraitFromKey`, `DrawTrait`, `SeesFor` (+ `kSeeRange`, `kSeeRepeat`), `HeldKind`, `AimCounts`, `AimTimer`, `StepAim` (+ constants), `Voice`, `VoiceGroup`, `VoiceGroupCount`,
  `VoiceFileCount`, `VoiceFile`, `VoiceAllowed`, `Seq`, `SeqName`; `kFallbackModel` becomes `models/npc/hostage/hostage.mdl` (the constant keeps its name, so the P15cm.1 test that reads it is untouched), `kScientistModel`.
- `server/npc/npc_hostage.{h,cpp}`: the behaviour: states Idle / Yielding / Scared / Blinded, `SenseTick` (every living player: line of sight, distance, held kind from `tf_weapon_registry`, off-axis angle), the pose by sequence name
  (re-asserted after every think so the idle schedule cannot overwrite it), `Say` (voice gap, files checked before `PRECACHE_SOUND`), `TakeDamage` (every kind and attacker; pain voice; concussion -> Blinded for the
  flashbang row's `effectTime`; flinch), `Killed` (death voice, then the P15cm.1 path), `ObjectCaps` (`FCAP_IMPULSE_USE`, Use is P15cm.3), the model and the sequence-group file check, the scientist model and body, the trait from the key or the draw, never moves.
  Test-build accessors for the tests.
- `server/dll_int.cpp`: the scientist replacement gives the hostage `models/scientist.mdl` (used only when installed, else the hostage model) and keeps `body` (-1 = random 1..4).
- `server/gamerules/tf_hostage_mode.cpp`: test build: `tf_dev_hostage_info`, `tf_dev_hostage_trait`, stages `react`, `aim`, `damage`, `flash`, `death-floor` (+ `scared`/`blind` helpers for the screenshots).
- `client/tf_hostage_selftest.cpp`: new tests (below), registered in the same command.
- `TACTICAL_FORCE.md`: the hostage section.

Not changed: `game_shared/npc/tf_npc_types.cpp` (P15cm.1 already deviated: no `hostage` row, because two existing tests pin `TypeCount() == 1`; the constants live in `tf_hostage_rules`). FGD unchanged (no weapon).

## Changes (hl)

- `scripts/import-dev-assets.bat`: header line `TF_HOSTAGE_SOUND_DIR`; `hostage.mdl` and `hostage01..08.mdl` rows move to `models\npc\hostage\`; a voice block (every `<group>\*.wav` of the CS RED folder, no `.ztmp`, to `sound\hostage\<group>\`, SHA-256 pinned like the other rows); totals updated.
- `plans/.../p15cm2-hostage-npc/implementation-plan.md` (this file) and `evidence.md` with `evidence/`.

## Test cases (`tf_hostage_selftest`, test build)

- `TestHostageTraits`: `TraitName` (3 + out of range), `TraitFromKey` (names, any case, random / empty / nullptr -> random, "hero" -> false), `DrawTrait` at 0, 0.333, 0.334, 0.666, 0.667, 0.9999 and the thirds of 30 000 rolls.
- `TestHostageSees`: `SeesFor` each false branch (dead, ghost, no line of sight, 984.3 u, 9.9 s since the last line) and the true cases (984.2 u, 10.0 s).
- `TestHostageAim`: `AimCounts` per `HeldKind`, range 590.5 / 590.6, cone 10.0 / 10.1, no line of sight, dead; `StepAim`: 0.29 / 0.3 s, linger 0.99 / 1.01 s, a break resets `since`.
- `TestHostageVoice`: every `Voice` has a group, the files start with `hostage/` and end `.wav`, none `.ztmp`, counts > 0, `VoiceFile` out of range null, `VoiceAllowed` 2.9 / 3.0 s and the death exception.
- `TestHostageSequences`: every `Seq` has a name; every name unique per role; `TestHostageModelComplete`: the installed `models/npc/hostage/hostage.mdl` has every role (a name present), and the sequence-group files exist for the groups its sequences use; not installed -> skipped line.
- Server stages (`tf_test_hostage react|aim|damage|flash|death-floor`, one `TFHOSTAGETEST` line each, on cs_office): react (SF -> Yielding, Rebel -> Scared), aim (rifle -> Scared, knife -> not), damage (bullet, explosion, concussion, melee, other; health drops each time; SF and Rebel attackers with `mp_friendlyfire 0`), flash (Blinded for the effect time), death-floor (killed while walking / on a ledge / crouched: `BodyRestClearance`, `TFNPC corpse` lines).

## Existing tests touched

None edited. `tf_npc_selftest`, `tf_hostage_selftest` (P15cm.1 part), `tf_mode_selftest` must keep passing.

## Database / wire / env

No database, no wire change. New env var `TF_HOSTAGE_SOUND_DIR` (import script only, documented in its header).

## Deviations from the design (recorded now, repeated in the PR)

1. No `tf_hostage` test map: the human narrowed the evidence to `cs_office`; the death-on-the-floor evidence uses the stairs / ledges of `cs_office` and a scripted mid-air kill. (The map would need the map compiler tools and adds nothing the evidence needs.)
2. No `hostage` row in `tf_npc_types` (see above).
3. `hostage01..08` are sequence-group files, not variants (see Findings).
