# Architecture design - 96. P15db.4 The ACOG drawn on the gun

- **Task:** 96, P15db.4, feature **F77**. Decisions V5, V13, V16 (shown on the floor), V20 of `weapon-variants-p15db/goal.md`; draft
  `weapon-variants-p15db/proposal.md` section 5.7 (option A, the runtime mount, approved as V5).
- **Depends on:** 93 (P15db.1: `tf_weapon_attach`, `CBasePlayerGun::m_attach`, `tf_test_give ... acog`). Task 97 depends on this one (the
  weapon-data carrier below is what its zoom prediction reads). Independent of 94 and 95 (different files): evidence uses `tf_test_give`.
- **Code read (PrimeXT `origin/master` `7e057c53`):** `client/render/gl_studio_draw.cpp` (the follow branch of `AddStudioModelToDrawList`
  with the back-weapon case and `StudioMergeBones`, the in-hand weapon merge into `m_pwpnbones`, `DrawViewModel`, the ground placement
  `TF_GroundWeapon_GetPlacement`), `client/tf_back_weapon_draw.{h,cpp}` (the persistent per-slot entities, `kRenderTag` in `curstate.iuser4`,
  `TF_BackWeapon_CreateEntities`), `client/tf_ground_weapon_draw.{h,cpp}`, `game_shared/weapons/tf_ground_weapon.h` (`MakeTag`, `kTagBit`
  0x2000, id bits 0-5, 16-bit `iuser2`), `server/client.cpp` (`AddToFullPack`: `state->iuser4 = ent->v.iuser4` for every entity, the player
  block with `playerclass` / `weaponanim`, the ghost camera-only case; `UpdateClientData`; the weapon-data fill at lines 2140-2170),
  `server/tf_spectate.cpp` (`FillClientData`), `client/entity.cpp` (`HUD_TxferLocalOverrides` copies `client->iuser4` into the local
  player's `state->iuser4`; `HUD_ProcessPlayerState`; `HUD_TxferPredictionData`), `client/weapon_predicting_context.cpp`,
  `game_dir/delta.lst` (`entity_state_player_t` has no `iuser4`; `weapon_data_t.m_fAimedDamage` DT_FLOAT 6 bits x0.1, unused by any code;
  `m_iWeaponState` 7 bits is pinned by `tf_weapon_anim_selftest`, so it is **not** widened), `game_shared/tf_killcam.h` (`Sample::weaponId`
  one byte, ids <= 63), `client/tf_killcam_client.cpp` (the puppets set `curstate.weaponmodel` from the sample), `client/tf_weapon_data.{h,cpp}`
  and `game_shared/tf_weapon_data_parse.cpp` (unknown keys ignored and preserved on save), `scripts/import-dev-assets.bat` (`:skin`,
  `:skinfile`: copies `build_<name>\{v,p}_<name>.mdl` when present, "SKIP" otherwise; the MP7's p_ is the download's `p_mp5.mdl` because
  `build_mp7` has no `p_mp7.mdl`), the skins folders `build_acog` (`acog.mdl`, `p_acog.mdl`, one bone `scope_mount`), `build_mp7` (v_ only),
  `build_galil` (v_ and p_ sources).
- **Repos:** PrimeXT (`tf/p15db4-acog-draw`), hl (`scripts/import-dev-assets.bat`, the six `content/tactical-force/data/weapons/*.json`),
  the human's skins folder (model sources, never committed; see "Model work").

## Goal

The ACOG model is drawn on the gun's `scope_mount` bone wherever an ACOG gun is drawn: the first-person view model, a player's hand, his back,
the floor, the kill cams and the spectator views, lit and faded as the gun, fitted per gun by screenshot.

## Design overview

- **One client module, `client/tf_attach_draw`, owns a pool of client-only "attachment entities"** (the back weapon's pattern: persistent
  `cl_entity_t`s added every frame, marked by a render tag in `curstate.iuser4`, never networked). Each has a **kind** and a **parent**:

  | Kind | Parent | Bones it mounts on | Pass |
  |---|---|---|---|
  | View | the view model entity (local player, in-eye spectator, kill cam killer view) | the v_ model's `scope_mount` | the view-model pass, with the view model's projection (the P15bu.1 fov / znear of the Galil and M4A1 apply, AC3 and its edge case) |
  | Hand | a player entity (live, or a kill cam puppet) | the in-hand p_ model's `scope_mount` in the parent instance's **weapon bones** (`m_pwpnbones`) | normal, shadow, mirror passes as the player's weapon |
  | Back | that player slot's back-weapon entity | the back p_ model's `scope_mount` (its own bones) | as the back weapon (the local player's back only in third person) |
  | Floor | a floor item entity (weaponbox, dropped weapon) whose `iuser2` tag carries a scope item | the floor p_ model's `scope_mount` (after the ground row) | normal |

- **Placement:** the ACOG's single bone is also named `scope_mount`: its root matrix = the parent's `scope_mount` bone matrix x the
  weapon's **fit row** (origin, angles in the bone's frame; view row for View, player row for the rest; zero = exactly on the bone), then
  `StudioSetupBones` of the ACOG (sequence 0). The bone index is found **by name** once per parent model and cached (`-1` = the model has no
  mount: no ACOG, `TFATTACH nobone model=<path>` logged once per model, AC8). The parent's bones must be of this frame
  (`cached_frame == tr.realframecount`, as the back weapon checks); otherwise the ACOG is skipped for that frame (never drawn at a stale place).
- **Look (AC7):** every frame the entity copies the parent's `rendermode`, `renderamt`, `renderfx` (except the TF camera-only / shadow-only
  codes, which hide it) and `EF_NOSHADOW`; its light is taken at the parent's light origin (the renderer's per-entity light origin, as the back
  weapon uses), so it is lit as the gun; the P15ck weather lift of a player applies to it as to its holder's weapon; the P15ck.1 faded-model
  depth rule applies automatically (it is a studio model drawn faded).
- **Which item to draw (network):**

  | Where | Carrier | Bits |
  |---|---|---|
  | another player's hand and back (and the local player's own body in third person, mirrors, shadows) | **new `entity_state_player_t.iuser4`** (delta.lst: `DEFINE_DELTA( iuser4, DT_INTEGER, 4, 1.0 )`), filled in `AddToFullPack` for players: bits 0-1 the in-hand gun's Scope item, bits 2-3 the back gun's | 4 |
  | the local player's own entity | the same field: `HUD_TxferLocalOverrides` **stops copying `client->iuser4`** into the local player's `state->iuser4` (clientdata has no `iuser4` in delta.lst, so that copy always wrote 0: nothing reads it) | - |
  | the view model of an in-eye spectator | clientdata **`vuser2.z`** (already in the clientdata delta, 16 bits, unused): `UpdateClientData` writes the player's own hand code, `tf_spectate::FillClientData` the watched player's in the in-eye view and 0 otherwise (the `vuser2.x` opacity precedent, P15cg.3); read in `HUD_TxferLocalOverrides` | 2 used |
  | the owner's own view model and prediction | **`weapon_data_t.m_fAimedDamage`** (unused since Half-Life): the instance's Scope item; its delta line changes from multiplier 0.1 to **1.0** (6 bits: item codes 0..63 exact); written in `server/client.cpp`'s weapon-data fill, read / written by `client/weapon_predicting_context.cpp` into `CBasePlayerGun::m_attach` | 6 (2 used) |
  | a floor item | `tf_ground_weapon::MakeTag( id, scopeItem )`: bits 6-7 of `iuser2` (`kTagBit` and the id bits 0-5 unchanged); an armoury item and a map weapon send 0 (AC5) | 2 |
  | the kill cam (personal and final) | `tf_killcam::Sample` gains `unsigned char attach` (the killer's and every recorded player's in-hand Scope item), **packed into bits 6-7 of the sample's weapon-id byte** on the wire (ids are <= 63; the sample stays 46 bytes); the puppet's `curstate.iuser4` gets it as the hand code; the killer's replayed view model uses it | 2 |

  A camera-only ghost (P15cg.2) sends `iuser4` 0 with the rest of his hidden weapon state. The back weapon in the kill cam is not drawn today
  (puppets have no back entity), so a puppet's back code stays 0.
- **Why not widen `playerclass` or `m_iWeaponState`:** both widths are pinned by existing self-tests (`tf_weapon_anim_selftest` "8 bits",
  "7 bits"); a new field avoids changing an existing test.
- **The view-model item (one function, `tf_attach_client::ViewItem()`):** kill cam replay -> the recorded killer's item; an in-eye
  observer -> clientdata `vuser2.z`; otherwise -> the predicted active weapon's `m_attach` (so a predicted weapon switch shows or hides the
  ACOG in the same frame as the new v_ model, edge case "switches from an ACOG Primary to a plain Secondary"). Task 97's scope overlay and
  crosshair read the same function.

## Database changes

None. Content data: the six weapon data files gain an additive `mounts` key (below).

## API changes (client-server protocol; no HTTP API)

| Item | Kind | Contract |
|---|---|---|
| `game_dir/delta.lst` `entity_state_player_t` | added field | `DEFINE_DELTA( iuser4, DT_INTEGER, 4, 1.0 )` (after `playerclass`): `tf_attach_net::PackPlayer( hand, back )` |
| `game_dir/delta.lst` `weapon_data_t` | changed line | `m_fAimedDamage`: `DT_FLOAT, 6, 1.0` (was `0.1`): the instance's Scope item code |
| clientdata `vuser2.z` | new use | the viewed player's hand Scope item (0 = none) |
| floor tag `iuser2` | extended | bits 6-7 = Scope item (`tf_ground_weapon::TagScopeItem`) |
| kill cam sample | extended | weapon-id byte bits 6-7 = hand Scope item (`tf_killcam::PackWeaponByte`, `UnpackWeaponByte`) |

An old client on a new server: delta descriptions come from the server's `delta.lst`, the extra bits are ignored by old client code (no
ACOG drawn, everything else unchanged). No `tf_version.h` change.

## Environment variables

None for the game. The import uses the existing `TF_SKINS_DIR`.

## Contract

### `game_shared/weapons/tf_attach_net.{h,cpp}` (new, pure; server and client)

```cpp
namespace tf_attach_net
{
constexpr int kPlayerBits = 4;			// entity_state_player_t.iuser4 (checked against delta.lst by the self-test)
int PackPlayer( tf_weapon_attach::ItemId hand, tf_weapon_attach::ItemId back );	// 0..15; a code above kMaxItemCode -> 0
tf_weapon_attach::ItemId HandOf( int packed );
tf_weapon_attach::ItemId BackOf( int packed );
int PackWeaponByte( int weaponId, tf_weapon_attach::ItemId hand );	// kill cam: id in bits 0-5, item in 6-7
void UnpackWeaponByte( int byte, int &weaponId, tf_weapon_attach::ItemId &hand );
float WeaponDataValue( tf_weapon_attach::ItemId scope );	// m_fAimedDamage
tf_weapon_attach::ItemId FromWeaponData( float v );	// rounded; out of range -> None
}
```

`game_shared/weapons/tf_ground_weapon.h`: `int MakeTag( int weaponId, tf_weapon_attach::ItemId scope = tf_weapon_attach::ItemId::None );`
(bits 6-7), `tf_weapon_attach::ItemId TagScopeItem( int iuser2 );` (`IsTag` / `TagWeaponId` unchanged, so every existing caller and test
keeps its value).

### Server changes

- `server/client.cpp` `AddToFullPack`, player block: `state->iuser4 = tf_attach_net::PackPlayer( hand item of the active gun, item of the
  gun shown on the back )` (`CBasePlayer::TF_BackWeaponItem()` new, beside `TF_BackWeaponId()`); 0 for a camera-only ghost. The generic
  `state->iuser4 = ent->v.iuser4` line stays for non-players.
- `UpdateClientData`: `cd->vuser2.z = (float)hand item`; `tf_spectate::FillClientData`: the watched player's in the in-eye view, else 0.
- The weapon-data fill: `data->m_fAimedDamage = gun ? tf_attach_net::WeaponDataValue( gun->ScopeItem()) : 0.0f`.
- `server/weapons.cpp` (the floor tag at the two `MakeTag` sites: a dropped `CBasePlayerWeapon` and the `weaponbox`'s shown weapon): pass
  the weapon's Scope item; `armoury_entity`, the planted C4 and the thrown grenade keep `MakeTag( id )`.
- `tf_attach_server::PrecacheModels()`: `PRECACHE_MODEL` of every item's `viewModel` and `playerModel`, called once per map from the world
  weapon precache (both rules classes, so single-player too).
- The kill cam recorder (`server/tf_killcam_server.cpp` or where `Sample::weaponId` is filled): fills `Sample::attach` from the active gun.

### Client: `client/tf_attach_draw.{h,cpp}` (new) and hooks

```cpp
void TF_Attach_Init( void );			// cvars (HUD_Init); test build: the tf_dev_attach_* commands
void TF_Attach_VidInit( void );			// the pool, the model and bone-index caches cleared (after R_VidInit, as the back weapon)
void TF_Attach_InvalidateModelHandles( void );	// Mod_PrepareModelInstances (the P15cg.8 back-weapon precedent)
void TF_Attach_CreateEntities( void );		// HUD_CreateEntities, AFTER TF_BackWeapon_CreateEntities (a Back parent must be listed before its ACOG): Hand, Back and Floor entities
void TF_Attach_AddViewModelEntity( cl_entity_t *view );	// from DrawViewModel, right after the view model is put in the view-model draw list; nothing when ViewItem() is None or the view model is not drawn (zoomed, task 97; opacity 0)
bool TF_Attach_IsAttachEntity( const cl_entity_t *e );	// the render tag (distinct from tf_back_weapon::kRenderTag)
// the follow branch of AddStudioModelToDrawList calls this for an attach entity: the root matrix, or false (no bone, stale parent: skip this frame)
bool TF_Attach_ResolveRoot( const cl_entity_t *e, matrix3x4 &root );
namespace tf_attach_client { tf_weapon_attach::ItemId ViewItem( void ); void NoteServer( int vuser2z ); }	// NoteServer: HUD_TxferLocalOverrides
```

- `client/render/gl_studio_draw.cpp`: in the `MOVETYPE_FOLLOW` branch, before the back-weapon case, `if( TF_Attach_IsAttachEntity( e ))`:
  resolve the root with `TF_Attach_ResolveRoot`, then `StudioSetupBones()` (the back-weapon case's shape); `DrawViewModel` calls
  `TF_Attach_AddViewModelEntity`. The local player's Hand and Back ACOG follow the same first-person rule as the back weapon (not drawn in
  the first-person normal pass, drawn in shadows and mirrors).
- `client/tf_killcam_client.cpp`: a puppet gets `curstate.iuser4 = PackPlayer( s.attach, None )`; `TF_Attach_CreateEntities` also walks the
  puppets (a kill cam accessor lists them) so their Hand ACOG is drawn; the replayed killer's view model uses `ViewItem()`'s replay branch.
- `client/entity.cpp`: `HUD_TxferLocalOverrides` drops `state->iuser4 = client->iuser4;` and calls `tf_attach_client::NoteServer(
  (int)client->vuser2.z )`; `HUD_ProcessPlayerState` copies `dst->iuser4 = src->iuser4`.
- `client/weapon_predicting_context.cpp`: reads `m_fAimedDamage` into the gun's `m_attach` (`FromWeaponData`) with the other per-weapon
  fields; writes it back in the same place it writes `m_iWeaponState`.

### The fit rows (`content/tactical-force/data/weapons/<class>.json`, V20, AC9)

```json
"mounts": { "scope": {
    "view":   { "origin": [0, 0, 0], "angles": [0, 0, 0] },
    "player": { "origin": [0, 0, 0], "angles": [0, 0, 0] } } }
```

In the `scope_mount` bone's frame, units and degrees. `client/tf_weapon_data.{h,cpp}` and `game_shared/tf_weapon_data_parse.cpp` parse it
(a missing row = zero; unknown keys still ignored and preserved); `SaveMountRow( class, which, origin, angles )` writes it keeping every other
key (the `SaveBackRow` pattern). Files: `weapon_mp5navy.json`, `weapon_mp7.json`, `weapon_tmp.json`, `weapon_galil.json`, `weapon_m4a1.json`,
`weapon_sg552.json` (the TMP has no back row: it is a Secondary). Test-build tuning (the `tf_dev_groundweapon_*` pattern):
`tf_dev_attach_id <weaponId>` (0 = off), `tf_dev_attach_row view|player`, `tf_dev_attach_ofs <x> <y> <z>`, `tf_dev_attach_ang <p> <y> <r>`,
`tf_dev_attach_print [save]`; judged on screenshots (visual-tuning rule): first person idle, during draw and reload; third person right side
and behind-right standing; on the back (the five Primaries); on the floor (standing view and close side view). The iron sights are kept (V20);
a sight that visibly pokes through the ACOG is **reported** in the evidence for a separate small task, not fixed here.

### Model work (AC1, AC2; the skins folder, never committed)

- **Import (`scripts/import-dev-assets.bat`, hl):** a new `:skinas <src> <dst>` helper (the `:skinfile` copy without the name convention:
  SKIP when missing, the hash printed, no pin) and two rows: `build_acog\acog.mdl` -> `models\weapons\acog\v_acog.mdl`,
  `build_acog\p_acog.mdl` -> `models\weapons\acog\p_acog.mdl`; then `if exist "%DST%\models\weapons\attachments" rd /s /q` of that one folder
  (the hand copy, V13). The file-count text in the header comment is updated.
- **The three missing mount bones** (V5 approved them): the p_ MP7 (the installed p_ is the download's `p_mp5.mdl`; `build_mp7` gets a
  `p_mp7.qc` and its sources made from that model, with a `scope_mount` bone, compiled to `build_mp7\p_mp7.mdl`, which the existing
  `call :skin mp-7 mp7` row then installs instead of the download's p_), the v_ and p_ Galil (`build_galil`: `REF.smd` / `p_galil_ref.smd`
  and their QC generators). The bone is appended **last**, parented to the gun's main bone at the rail top (its exact place is then tuned by
  the fit row, so a rough place is enough), and its `$attachment` (if the other four guns' QCs use one) is appended **after** the existing
  attachments, so the muzzle (0), the shell ejection (1) and every bone index of the existing animations are unchanged; the Galil keeps its
  P15bu.1 `$keyvalues` block; compiled with pxstudiomdl. **The human's skins folder is written** only at those three outputs and their
  sources; before writing, each replaced file is kept beside it as `<name>.pre-p15db.<ext>`; the PR lists every file touched there.

## Tests to define

### Existing tests that must change

None. `MakeTag( id )` keeps its value (the new argument defaults to None); `playerclass` and `m_iWeaponState` are untouched; the
`tf_weapons_selftest` delta check reads only `weaponanim` and `playerclass`; the kill cam sample length stays 46 bytes.

### Client self-tests (test build; added to `client/tf_weapon_attach_selftest.cpp`)

- `TestAttachNetCodes`: `PackPlayer` / `HandOf` / `BackOf` for every pair of item codes 0..3, a value above 3 -> 0; the floor tag for every id
  1..63 x every item: `IsTag`, `TagWeaponId` and `kTagBit` unchanged, `TagScopeItem` right, the value < 2^14; the kill cam byte for every id
  0..63 x item; `WeaponDataValue` / `FromWeaponData` round trip and NaN / negative / 99 -> None.
- `TestAttachDeltaFields`: the installed `delta.lst` has `entity_state_player_t.iuser4` as an unsigned DT_INTEGER of `kPlayerBits` bits,
  `weapon_data_t.m_fAimedDamage` as DT_FLOAT of at least 2 bits with multiplier 1.0, `iuser2` still >= `kMinIuser2Bits`; `playerclass` still
  8 bits (the existing checks repeated, not changed).
- `TestAttachModelsInstalled`: `models/weapons/acog/{v,p}_acog.mdl` exist and each has a bone named `scope_mount`; each of the six guns'
  installed v_ and p_ models has a bone `scope_mount`; `models/weapons/attachments/` does not exist. (Uses the existing .mdl reader of
  `TestMigratedModelsComplete`; a missing dev asset prints SKIP, as today.)
- `TestAttachMountRows`: the six data files have a `mounts.scope` row with `view` and `player`; no other weapon data file has a `mounts`
  row; parse of a file without it = zero; `SaveMountRow` keeps every other key (`backWeapon`, `ground`, unknown ones).
- `TestAttachViewItem` (pure part): the source order of `ViewItem` (replay, in-eye observer, own) on synthetic inputs.

### Test stages (test build; `tf_test_attach <client#> <stage>`, new command in `server/tf_attach_test.cpp`)

`hand` (the player holds `tf_test_give ... acog` M4A1: his own `iuser4` hand bits and `vuser2.z` and the weapon data are Acog; another
client's copy of him too), `back` (switch to a plain Secondary: hand 0, back Acog; and back), `floor` (drop: the weaponbox tag carries the
item; an armoury M4A1 does not), `killcam` (a kill with the ACOG gun: the recorded samples carry it), `spectate` (an in-eye spectator's
`vuser2.z` is the watched player's item), `ghost` (a living ghost holding an ACOG TMP: the ACOG entity takes his render mode and amount).

### Evidence (short; screenshots at 1600x900, judged by eye against the plain gun, `TF_LOADOUT_DIR` scratch, test build)

For each of the six guns: first person idle and during reload (and draw), third person right side and behind-right, on the back (five
Primaries), on the floor (standing and close side view), a plain gun beside for comparison; a listen server with a second instance for the
other-player, back and floor views; the personal kill cam and a first-person spectator; a ghost's faded ACOG TMP; the switch ACOG Primary <->
plain Secondary; a model without the bone (a test build cvar `tf_dev_attach_force <weaponId>` mounts it on an AK-47 for the log line only).
**AC11:** `r_speeds`-style frame time with 10 bots holding ACOG guns (`tf_test_give` to each) against 10 bots holding the same plain guns:
the difference is reported and must be at most the cost of one extra small studio model per player.

## Files to create / change

- New (PrimeXT): `game_shared/weapons/tf_attach_net.{h,cpp}`, `client/tf_attach_draw.{h,cpp}`, `server/tf_attach_test.cpp`.
- Changed (PrimeXT): `game_dir/delta.lst`, `game_shared/weapons/tf_ground_weapon.{h,cpp}`, `game_shared/tf_killcam.{h,cpp}`,
  `server/client.cpp`, `server/tf_spectate.cpp`, `server/weapons.cpp`, `server/player.{h,cpp}` (`TF_BackWeaponItem`), the kill cam recorder,
  `server/tf_attach_server.cpp` (precache), `client/entity.cpp`, `client/weapon_predicting_context.cpp`, `client/render/gl_studio_draw.cpp`,
  `client/render/gl_world_new.cpp` (the handle invalidation call), `client/cdll_int.cpp` (Init / VidInit), `client/tf_killcam_client.cpp`,
  `client/tf_weapon_data.{h,cpp}`, `game_shared/tf_weapon_data_parse.{h,cpp}`, `client/tf_weapon_attach_selftest.cpp`, the CMake lists.
- Changed (hl): `scripts/import-dev-assets.bat`, `content/tactical-force/data/weapons/weapon_{mp5navy,mp7,tmp,galil,m4a1,sg552}.json`,
  `plans/.../96. .../evidence.md`.
- Skins folder (not committed): `build_mp7\p_mp7.{qc,mdl}` and its sources, `build_galil` v_ and p_ sources and `.mdl`s.

## Done when

The x64 real and test builds are clean; `tf_attach_selftest` and every existing self-test pass; the `tf_test_attach` stages pass; the
screenshots above show the ACOG fitted on all six guns in every view (approved by eye, iron-sight clashes reported); the AC11 measurement is in
the evidence; the import installs the ACOG and the three rebuilt models and removes the hand-copied folder; one real-build smoke run.
