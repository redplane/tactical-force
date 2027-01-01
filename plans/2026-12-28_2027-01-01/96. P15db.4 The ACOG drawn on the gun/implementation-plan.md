# Implementation plan - 96. P15db.4 The ACOG drawn on the gun

- **Task:** 96, P15db.4, feature F77. Decisions V5, V13, V16 (shown on the floor), V20 of `weapon-variants-p15db/goal.md`; design `architecture-design.md` in this folder.
- **Approval:** the lead approved on the human's behalf within goal.md and the design (no plan-approval stop), with ONE change to the design: **nothing is written into the human's
  skins folder** (`D:\big-projects\tactical-force\skins` is read-only for us). The three models that need a `scope_mount` bone are rebuilt from copies under the git-ignored
  `.tools\p15db4-models` and installed from there by `scripts\import-dev-assets.bat`.
- **Repos and branches:** PrimeXT `tf/p15db4-acog-draw` from `tf-base-501` (PR into `master`, tag `tf-base-502`, or the next free tag if task 95 merges first); hl
  `features/p15db4-acog-draw` (import rows, the model-rebuild script, six data files, this folder, evidence, the `game/primext` gitlink bump).

## Changes

### PrimeXT (game code)

| File | Change |
|---|---|
| `game_shared/weapons/tf_attach_net.{h,cpp}` (new) | pure codes: `PackPlayer` / `HandOf` / `BackOf` (4 bits of the player's `iuser4`), `PackWeaponByte` / `UnpackWeaponByte` (kill cam), `WeaponDataValue` / `FromWeaponData` |
| `game_shared/weapons/tf_attach_fit.{h,cpp}` (new) | pure table of the fit rows (view row and player row per gun id), loaded by the client |
| `game_shared/weapons/tf_ground_weapon.{h,cpp}` | `MakeTag( id, scope = None )` (bits 6-7 of the floor tag), `TagScopeItem`; `MakeTag( id )` keeps its value |
| `game_shared/tf_weapon_data_parse.{h,cpp}` | `ParseMounts` (`mounts.scope.view` / `.player`, origin and angles, zero when absent) |
| `game_shared/tf_killcam.{h,cpp}` | `Sample::attach`, packed into bits 6-7 of the weapon-id byte (the sample stays 46 bytes) |
| `game_dir/delta.lst` | `entity_state_player_t` gets `iuser4` (4 bits); `weapon_data_t.m_fAimedDamage` multiplier 0.1 -> 1.0 (unused before) |
| `server/player.{h,cpp}`, `server/client.cpp`, `server/tf_spectate.cpp` | `TF_HandScopeItem`, `TF_AttachPacked`; `AddToFullPack` sets the player's `iuser4` (0 for a camera-only ghost); clientdata `vuser2.z` (own hand item; the in-eye spectator's is the watched player's); the weapon data value of every gun |
| `server/weapons.cpp`, `server/tf_attach_server.{h,cpp}` | the floor tag of a dropped gun and a weaponbox carries the gun's item (armoury and map weapons send none); `ScopeOf`; `PrecacheModels` (both ACOG models, every map, single-player too) |
| `server/tf_killcam_server.cpp` | fills `Sample::attach` |
| `server/tf_attach_test.cpp` (new), `server/game.cpp`, `server/CMakeLists.txt` | test build `tf_test_attach <client#> hand\|back\|floor\|spectate` (checks) and `place\|look\|use` (evidence helpers: freeze a player facing a yaw, put the host round an entity, take a weapon in hand) |
| `client/tf_attach_draw.{h,cpp}` (new) | the pool of client-only attachment entities (View, Hand, Back, Floor), their models, the mount-bone cache (`TFATTACH nobone model=` logged once), the fit rows, `ViewItem` (kill cam replay, in-eye observer, predicted weapon, server), test-build `tf_dev_attach_id/_row/_ofs/_ang/_print [save]/_force/_debug/_fps` |
| `client/render/gl_studio_draw.cpp`, `gl_studio.h` | `StudioAttachRoot` (parent's mount bone of this frame x fit row); the follow branch, the culling skip, `DrawViewModel` draws the view ACOG in the view-model pass with the gun's own projection |
| `client/entity.cpp`, `cdll_int.cpp`, `tf_back_weapon_draw.cpp`, `gl_world_new.cpp`, `tf_killcam_client.{h,cpp}`, `weapon_predicting_context.cpp` | hooks: `iuser4` kept by `HUD_ProcessPlayerState` and no longer overwritten by `HUD_TxferLocalOverrides`; floor and back notes; the puppets' hand item; the prediction reads and writes the instance's item and reports the weapon in hand |
| `client/tf_weapon_data.{h,cpp}` | `LoadAllMounts`, `SaveMountRow` |
| `client/tf_weapon_attach_selftest.cpp`, `client/CMakeLists.txt` | the self-tests below |

### hl

| File | Change |
|---|---|
| `scripts/import-dev-assets.bat` | `:skinas` helper; the ACOG models installed as `models\weapons\acog\{v,p}_acog.mdl`; the hand-copied `models\weapons\attachments\` folder removed; the three rebuilt models installed from `TF_REBUILT_DIR` (default `.tools\p15db4-models`) after the skin rows |
| `scripts/assets/p15db4_mount_bones.py` (new) | reads the skins folder, writes only `.tools\p15db4-models`: v_ and p_ Galil from copies of their SMD sources (node + skeleton line + `$attachment` after the existing ones, compiled with pxstudiomdl), p_ MP7 (`mp-7\p_mp-7.mdl`, the installed download: no source) by inserting one bone into the finished model, on its mesh bone `Line01`, turned so its +z is up |
| `content/tactical-force/data/weapons/weapon_{mp5navy,mp7,tmp,galil,m4a1,sg552}.json` | the `mounts.scope` fit rows (tuned by eye on screenshots) |
| `plans/.../96. .../` | description, design, this plan, `evidence.md` |
| `game/primext` | gitlink -> the new tag |

## Test cases

- `tf_attach_selftest` (test build), new cases in `client/tf_weapon_attach_selftest.cpp`: `TestAttachNetCodes` (every code pair, floor tag for ids 1..63 x items, kill cam byte for ids 0..63 x items, weapon-data round trip and NaN / negative / 99, a kill cam sample over the wire), `TestAttachDeltaFields` (`delta.lst`), `TestAttachModelsInstalled` (both ACOG models and the six guns' v_ and p_ have the `scope_mount` bone, the `attachments` folder is gone), `TestAttachMountRows` (six files have both rows, no other file has one, a missing row is zero, a malformed row is refused, the client loaded six rows), `TestAttachViewItem`.
- `tf_test_attach <n> hand|back|floor|spectate` (server stages, run with `tf_test_give <n> weapon_m4a1 acog`).
- Evidence (short, test build, 1600x900 screenshots): the six guns, first person idle / reload / draw, third person, back, floor; a second instance for the other-player views; the personal kill cam; an in-eye spectator; a ghost; the switch ACOG Primary <-> plain Secondary; `tf_dev_attach_force` on an AK-47 (the `nobone` log); AC11 frame-time comparison with 10 bots. One real-build smoke run.

## Existing tests touched

None changed. `MakeTag( id )` keeps its value, `playerclass` and `m_iWeaponState` are untouched, the kill cam sample keeps its length.

## Database impact, environment variables

None. The import script gains the optional `TF_REBUILT_DIR` (documented in its header). No `tf_version.h` change.
