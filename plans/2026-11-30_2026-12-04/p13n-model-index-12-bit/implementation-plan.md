# P13n implementation plan: every networked model index carries the full FWGS range

Approval: the human said "keep working, I only care about the final result" (gate pre-approved). Architect's open questions answered with
the recommended defaults: OQ-N1 widen to 12 bits; OQ-N2 keep the renderer guard; OQ-N3 leave `modelindex` at 18 bits; OQ-N4 do not rewrite
P13m's `TestBackModelDelta`; OQ-N5 add `scripts\dev-model-pad.bat`.

## Branch / PR plan
- Fork `redplane/PrimeXT`: branch `tf/p13n-model-index-12-bit` from `tf-base-63`, PR into `master`, merge, tag `tf-base-64`.
- `hl`: branch `features/p13n-model-index-12-bit` from `main` (4c77c00): gitlink bump to `tf-base-64`, this folder (plan, evidence),
  `scripts\dev-model-pad.bat`, README line. Merge once the checks below pass.

## Changes (fork `game/primext`)
- `game_dir/delta.lst` (CRLF kept): `viewmodel` (clientdata_t), `weaponmodel` (entity_state_t, entity_state_player_t): 10 to 12 bits.
- NEW `game_shared/weapons/tf_net_models.h/.cpp`: constants, pure delta.lst reader (`FindField`, `ForEachField`), `kModelIndexFields`,
  `IsModelIndexField`, `MaxUnsigned`, `ClampPad`, `PadModelName`, `FieldStatusName` (compiled into both DLLs by the existing glob).
- NEW `client/tf_model_guard.h`: `TF_IsStudioModel`; `client/render/gl_studio_draw.cpp`: guard at the three `weaponmodel` resolution sites.
- `client/tf_back_weapon_draw.{h,cpp}`: `tf_netmodel_debug` cvar, `TF_NetModel_LogPlayer`, `TF_NetModel_LogView` (reset in VidInit);
  `client/entity.cpp`: calls them from `HUD_AddEntity` and `HUD_TxferLocalOverrides`.
- `server/client.cpp` (`UpdateClientData`): `TFNET server` line on change (`developer 2`); `server/player.h`: `m_iTfNetWeaponModelLogged`,
  `m_iTfNetViewModelLogged` (not saved; zero-initialised like P13m's `TFBACK` members, so no `Spawn` change).
- `server/game.cpp/.h`: `tf_dev_model_pad` (`TF_DEV_TESTS` only); `server/weapons.cpp` `W_Precache`: the padding loop and `TFPAD` line (`TF_DEV_TESTS`).
- `client/tf_weapons_selftest.cpp`: four new tests after `TestBackModelDelta`.
- `TACTICAL_FORCE.md`: "Model indices on the network (P13n)".

## Changes (hl)
- `game/primext` gitlink to `tf-base-64`; NEW `scripts\dev-model-pad.bat <N> [source.mdl]` (exit 0 ok, 1 usage, 5 missing); README script line;
  this folder (`implementation-plan.md`, `evidence/`).
- No weapon added: FGD, `data/weapons/*.json` and CLAUDE.md conventions unchanged.

## Test cases (`tf_weapons_selftest`, `TF_DEV_TESTS`)
- `TestDeltaLstReader` (24 checks): Ok/12/unsigned/multiplier; same field in two structs; struct-name token trap
  (`custom_entity_state_t` before `entity_state_t`); NoStruct (missing struct, null text, zero length, null names); NoField; NotInteger
  (DT_FLOAT, DT_SHORT, DT_TIMEWINDOW_8, DT_BYTE); signed in both flag orders; BadBits (0, 33, non-number, trailing garbage); 1 and 32 Ok;
  Duplicate; comment lines and trailing comments; CRLF, tabs, missing trailing comma, `DEFINE_DELTA_POST`, no spaces, fractional multiplier;
  truncated text and `len` cut; malformed definitions skipped; `ForEachField` order, count, null visitor, null text;
  `IsModelIndexField` true and false cases; `MaxUnsigned`; `FieldStatusName`.
- `TestModelIndexDeltaWidths` (3 checks, real file via `fs::LoadFileToBuffer`): every `kModelIndexFields` row Ok, unsigned, 1.0, at least
  12 bits, pinned width; weaponmodel x2 and viewmodel are 12; completeness (every model-index field in the file is listed).
  `SKIP P13n delta` when unreadable.
- `TestModelPadHelpers` (4 checks): `ClampPad` (-5, 0, 3100, 99999, 12.7, NaN); `PadModelName` (0, 3299, -1, 3300, short buffer, null, size 0).
- `TestWeaponModelGuard` (3 checks): null; sprite, brush, alias, bad; studio.
- Count: tf_weapons_selftest 601 before, 635 after (+34 passes), 0 failed.

## Existing tests touched
None. `TestBackModelDelta` is left as it is.

## Smoke (evidence in `evidence/`)
Dev build self-tests; baseline single-player; padded 3100 single-player (first and third person); padded listen server with the second client
(`.tools\p11o\client2`); negative control (10-bit delta.lst: client shows 1023, two self-test failures); release build into dist; padding removed.

## Database impact
None. **Environment variables:** none (cvars `tf_dev_model_pad` server dev-only, `tf_netmodel_debug` client).
