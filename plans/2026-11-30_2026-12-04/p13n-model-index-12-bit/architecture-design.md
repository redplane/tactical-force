# P13n: every networked model index carries the full FWGS range (architecture design)

- **Task:** P13n (`plans/2026-11-30_2026-12-04/p13n-model-index-12-bit/`). Given directly by the human (relayed by the coordinator,
  2026-11-30): "I need it to be fixed", about the risk in P13m section 7. The human skipped the product-owner step. `description.txt`
  is a DRAFT written by the architect. Feature ID: none yet. P13k is skipped, and the `p13j-weapon-shot-push` folder awaits renumbering.
- **Depends on:** P13m (`tf-base-63`, in progress on fork branch `tf/p13m-back-weapon-server-model`). P13n is **stacked on P13m**:
  fork branch `tf/p13n-model-index-12-bit` from `tf-base-63`, lands as `tf-base-64`; hl branch `features/p13n-model-index-12-bit`.
  It touches files P13m also touches (`delta.lst`, `tf_weapons_selftest.cpp`, `server/client.cpp`, `server/player.h`), so it must not
  start before `tf-base-63` is tagged.
- **Status:** **ready** once P13m lands. No existing self-test changes (section 5.4). Defaults and open questions in section 7.
- **Author:** architect agent, 2026-11-30. This design contains no production code.

## 1. Goal

Make every model index that crosses the network (in-hand p_ model, first-person v_ model, entity model, back-weapon model) carry the
whole FWGS model range 0..4095, guard it with a self-test on the real `delta.lst`, and prove it with a smoke run whose weapon models sit
above index 3072.

## 2. Findings

### 2.1 Every model-index field in `game_dir/delta.lst` (tf-base-63 working tree)

| Struct (encoder) | Field | Width today | Carries | Verdict |
|---|---|---|---|---|
| `clientdata_t` (none) | `viewmodel` (line 35) | **10** | the local player's **v_ model** (first person) | **too narrow: widen to 12** |
| `entity_state_t` (`Entity_Encode`) | `modelindex` (line 82) | 18 | every non-player entity's model | ok |
| `entity_state_t` | `weaponmodel` (line 101) | **10** | the p_ model of a non-player entity (unused by TF today; set for every entity in `AddToFullPack`) | **too narrow: widen to 12** (free while 0) |
| `entity_state_player_t` (`Player_Encode`) | `modelindex` (line 166) | 18 | the player model | ok |
| `entity_state_player_t` | `weaponmodel` (line 175) | **10** | the **in-hand p_ model** every other player (and you in third person) sees | **too narrow: widen to 12** |
| `entity_state_player_t` | `weaponanim` (P13m, after `playerclass`) | 12 | the back weapon's p_ model index | ok (P13m) |
| `custom_entity_state_t` (`Custom_Encode`, beams) | `modelindex` (line 234) | 18 | the beam sprite | ok |
| `usercmd_t`, `weapon_data_t`, `event_t` | none | - | no model index (`m_iId` 5 bits is a weapon id; `entindex`, `aiment`, `owner` are entity indices) | n/a |

The `weaponmodel` problem therefore has a twin the request did not name: **`clientdata_t::viewmodel`** is also 10 bits, so the
first-person v_ model has the same limit. Both are fixed here.

### 2.2 Engine side (read only, `engine/xash3d-fwgs` at `bc1b4515`; not edited)

- **Limit:** `engine/common/protocol.h:109-110`: `MAX_MODEL_BITS 12`, `MAX_MODELS (1<<12)` = 4096, indices 0..4095. The low-memory
  values (512 / 1024, lines 193 and 211) only apply to `XASH_LOW_MEMORY` builds (`common/port.h:70` default 0); the Windows x64 build
  is 4096. `MAX_GOLDSRC_MODEL_BITS 10` (line 309) is only for the GoldSrc protocol path; TF uses the native protocol.
- **Precache order:** `sv_init.c:1034-1050`: index 1 is the world, 2..N+1 are the map's brush submodels (`*1`..`*N`), then every
  `PRECACHE_MODEL` of the game DLL in call order (`SV_ModelIndex`, `sv_init.c:111-129`; `Host_Error` past 4096). So a map with about
  1000 brush entities, or a mod with many models, pushes every weapon model past 1023.
- **The engine clamps, it does not truncate:** `net_encode.c:1001-1020` `Delta_ClampIntegerField` turns any unsigned value above
  `2^bits - 1` into `2^bits - 1`. It is used by both `Delta_WriteField_` (line 1298-1307) and `Delta_CompareField` (line 1150-1170). In a
  release build it is silent (the warning is `_DEBUG` only). With 10 bits:
  - index 1500 is sent as **1023**: the client draws **the model at index 1023**, not "nothing";
  - a change between two indices above 1023 (for example 1500 to 1600) compares equal after clamping, so **no update is sent at all**.
- **Consequence on the client renderer** (`client/render/gl_studio_draw.cpp`): `GetModelByIndex( curstate.weaponmodel )` (lines 2741,
  2803, 2818) returns `cl.models[1023]`. If that is a studio model, the wrong weapon (or a shell, a gib...) is merged on the hand
  bones. If it is a sprite or a brush model, `IEngineStudio.Mod_Extradata` (`Mod_StudioExtradata`, `mod_studio.c:239-244`) returns
  **NULL**, and lines 2745-2752 and 2823-2826 dereference `m_pStudioHeader`: a **likely client crash**. The v_ model has the same
  path: `HUD_TxferLocalOverrides` (`client/entity.cpp:98`) sets `gHUD.m_iViewModelIndex = client->viewmodel`, and `DrawViewModel`
  draws `MODEL_HANDLE( gHUD.m_iViewModelIndex )` (line 2981); the client weapon prediction also reads `from->client.viewmodel`
  (`weapon_predicting_context.cpp:122`) for sequence lengths. The engine's own view entity uses `cl.local.viewmodel`
  (`cl_view.c:103`, `cl_pmove.c:1082/1114`), the same clamped value.
- **The delta tables travel with the connection:** the server reads `delta.lst` (`net_encode.c:27`, `FS_LoadFile`, game dir first) and
  sends every field to each client in `svc_deltatable` (`Delta_WriteTableField`, line 588: bits as `bits - 1` in 5 bits, so 1..32);
  the client replaces its own table (`Delta_ParseTableField`). Widening a field is therefore **always consistent between server and
  client**, with no protocol version change. `build-game.bat:42` copies the fork's file to `dist\x64\tactical-force\delta.lst`, which wins
  over `D:\Games\valve\delta.lst` (10 bits, Valve's).
- **Bit count is free per field:** `Delta_AddField` / `Delta_ParseField` accept any 1..32; the number of fields is unchanged, so the
  per-update field bitmask is unchanged.

### 2.3 Game code: no packing or narrowing below 4096

- **Server:** `AddToFullPack` (`server/client.cpp:1384, 1412`) and `UpdateClientData` (line 1847) assign `MODEL_INDEX( ... )` (an `int`)
  to `int` fields. `server_weapon_layer_impl.cpp:317` keeps an `int`. The `short` globals (`g_sModelIndexLaser`, `...Fireball`, `...Smoke`,
  `...Bubbles`, `util.cpp:1830 modelIndex`) hold up to 32767. Every user or temp-entity message that carries a model index uses
  `WRITE_SHORT` (`util.cpp:1866` custom decal, `env_bubbles.cpp:103`, the TE messages), and the client reads it with `READ_SHORT`
  (`hud_msg.cpp:375, 399`). No `WRITE_BYTE` of a model index was found (the `WRITE_BYTE( index )` at `util.cpp:1924, 2080` is a decal index).
- **Client:** `entity_state_t` / `clientdata_t` fields are `int` (`common/entity_state.h`); `gHUD.m_iViewModelIndex` is `int`
  (`hud.h:581`); the prediction state's `viewmodel` is `int32_t` (`weapon_predicting_context.h:64`). Event model indices are resolved on
  the client (`EV_FindModelIndex`), never sent. P13m's `tf_back_weapon::kModelIndexBits` = 12 and its `OnceFlags<4096>` already cover the range.
- **Not a model-index problem, noted only:** PrimeXT's "viewhands" path copies the player's `iuser3` into the view entity's
  `weaponmodel` (`gl_studio_draw.cpp:2983-2988`); TF has no view hands, `iuser3` is not a player delta field, and `view->index` is 0. No change.

**Conclusion:** the only limits below 4096 are the three 10-bit lines in `delta.lst`. The fix is data-only on the network side, plus a
renderer guard, a self-test and a smoke tool.

## 3. Design

### 3.1 The fix: three `delta.lst` lines go to 12 bits

```
clientdata_t:           DEFINE_DELTA( viewmodel, DT_INTEGER, 12, 1.0 ),	// P13n: 12 bits = FWGS MAX_MODEL_BITS (was 10: indices above 1023 were clamped to 1023)
entity_state_t:         DEFINE_DELTA( weaponmodel, DT_INTEGER, 12, 1.0 ),	// P13n: same
entity_state_player_t:  DEFINE_DELTA( weaponmodel, DT_INTEGER, 12, 1.0 ),	// P13n: same
```

- **Why 12 and not more:** 12 bits = `MAX_MODEL_BITS`, the engine cannot produce a larger index (`Host_Error` first). The P13m
  `weaponanim` field uses the same 12, so every "model index" in TF has one width, named by one constant
  (`tf_net_models::kModelIndexBits`, section 6; equal to `tf_back_weapon::kModelIndexBits` by `static_assert`). The 18-bit `modelindex`
  lines are Valve/PrimeXT's and stay as they are (wider is harmless; see OQ-N3).
- Field order, flags, multiplier and the rest of the file are unchanged. The file keeps CRLF line endings.

### 3.2 Bandwidth

- A delta field is written only when its value differs from the previous frame's (or the baseline's). `weaponmodel` changes only on a
  weapon switch, a death or a spawn; `viewmodel` changes only on a weapon switch (to the owning client only).
- Cost: **+2 bits per change** per receiving client. Example: 16 players, one switch = 2 bits x 15 receivers = 30 bits on the whole
  server, against a frame of several hundred bytes. Steady state: **0 bits**. The field count is unchanged, so the per-entity field
  bitmask does not grow. The `svc_deltatable` at connect sends the same number of fields (the bit count is a fixed 5-bit value).
- Baselines (`svc_spawnbaseline`, instanced baselines) also use the delta: +2 bits only for entities whose baseline `weaponmodel` is
  not 0 (none in TF).

### 3.3 Hardening: the renderer never reads a NULL studio header for a weapon model

Even with 12 bits, a weapon model index can name a model that is not a loaded studio model (a server bug, a missing file on a client,
a future field mix-up). Today that is a NULL dereference. New inline `TF_IsStudioModel( const model_t *m )` (`m && m->type == mod_studio`)
in `client/tf_model_guard.h`; in `gl_studio_draw.cpp` the three sites that resolve `curstate.weaponmodel` (lines 2741, 2803, 2818)
treat a model that fails it as "no weapon model". The comparison-only sites (1422, 2250, 3541) need no change. Valid models draw
exactly as before. (OQ-N2: the human may drop this; recommended to keep.)

### 3.4 Evidence logs

- **Server, always on at `at_aiconsole` (`developer 2`), once per change per player:**
  `TFNET server player=<n> weaponmodel=<idx> <path> viewmodel=<idx> <path>`. Written from `UpdateClientData` (it has both values for the
  owning player), keyed on `CBasePlayer::m_iTfNetWeaponModelLogged` / `m_iTfNetViewModelLogged` (not saved), like P13m's `TFBACK` line.
  The path is `STRING( pev->weaponmodel )` / `STRING( pev->viewmodel )`, so no extra `MODEL_INDEX` call.
- **Client, new cvar `tf_netmodel_debug` (default 0, all builds), once per change:** in `HUD_AddEntity` for player entities
  `TFNET client ent=<n> weaponmodel=<idx> <cl.models name or "-">`, and in `HUD_TxferLocalOverrides`
  `TFNET client viewmodel=<idx> <name or "-">`. The name comes from `IEngineStudio.GetModelByIndex( idx )->name`. Last-logged values
  are file-local arrays (`MAX_CLIENTS + 1`), reset in `VidInit`.
- With these, the server and client indices can be compared line by line, as P13m does for the back weapon.

### 3.5 Smoke tool: pad the model list so the weapons sit above index 3072

There is no map with 1000+ brush entities to test with, so a dev cvar pushes every weapon model high:

- **Server cvar `tf_dev_model_pad`** (`TF_DEV_TESTS` builds only, `FCVAR_SERVER`, default `0`, read at map load like `tf_hl_allow`).
  At the start of `W_Precache` (after the P13m `g_tfBackModelIndex.Reset()`), when the value is above 0, the server precaches
  `!models/tfpad/0000.mdl` .. `!models/tfpad/<N-1>.mdl` (the `!` makes each optional: a missing file is not fatal, `sv_game.c:1280`).
  Every weapon p_/v_/w_ model is precached later, so it lands above `N`. It logs once: `TFPAD padded <N> models: indices <first>..<last>`.
  The value is clamped to 0..`kMaxModelPad` (3300) so the list stays below 4096 with room for the map and the mod.
  FWGS copies the precache name (`sv_init.c:129`), so a stack buffer is valid.
- **hl dev script `scripts\dev-model-pad.bat <N> [source.mdl]`:** copies one small studio model (default
  `dist\x64\tactical-force\models\ammo\12gauge\shell_12gauge.mdl`, a dev asset) to `dist\x64\tactical-force\models\tfpad\0000.mdl` ..
  `<N-1>.mdl`, so every padded slot is a real loaded studio model on the server and on every client of that install (no download, no
  missing-resource path). `N = 0` removes the `models\tfpad` folder it created. `dist\` is git-ignored; nothing is committed. Exit codes:
  0 ok, 1 usage, 5 source model or dist missing.
- **Why 3100 for the smoke:** the weapon models then sit at about 3150..3250, so bit 10 (1024) and bit 11 (2048) are both set: the
  whole 12-bit field is exercised. 3100 short names add about 90 KB to the resource list, well under FWGS's `MAX_INIT_MSG` 0x30000
  (`net_ws.h:41`). If a `Host_Error` or an overflow ever appears, 1100 still proves the fix (bit 10 only).
- **Negative control (optional, recommended):** with the pad active, edit only the dist copy of `delta.lst` back to 10 bits for
  `weaponmodel`/`viewmodel` and start a new map: `TFNET client` shows **1023** while the server shows the real index, and the hand shows
  a shotgun shell (slot 1023 is a pad copy, a studio model, so no crash). Restore by re-running `build-game.bat`. This proves the smoke
  would have caught the bug.

## 4. Database, API, environment variables

- **Database changes:** none.
- **API changes:** none (no HTTP). The network contract changes in section 3.1 (widths only; field set and meaning unchanged).
- **Environment variables:** none. New cvars (not environment variables):

| Cvar | Side | Builds | Default | Purpose | Validation |
|---|---|---|---|---|---|
| `tf_dev_model_pad` | server (`server/game.cpp`, `CVAR_REGISTER`) | `TF_DEV_TESTS` only | `0` | precache N placeholder models before the weapons (smoke only) | read at `W_Precache`; `tf_net_models::ClampPad` to 0..3300; NaN/negative = 0 |
| `tf_netmodel_debug` | client (`pfnRegisterVariable`, `FCVAR_CLIENTDLL`, next to `tf_backweapon_debug`) | all | `0` | the `TFNET client` lines | non-zero = on |

## 5. Tests

In-game self-tests in `client/tf_weapons_selftest.cpp` (`TF_DEV_TESTS`), called from `WeaponsSelfTest_f` **after** P13m's
`TestBackModelDelta`. The reader is pure (`game_shared/weapons/tf_net_models.cpp`, compiled into both DLLs by the existing glob), so
every branch is tested on in-memory text.

### 5.1 `TestDeltaLstReader` (pure, every branch of `FindField` / `ForEachField`)

1. A struct with `DEFINE_DELTA( weaponmodel, DT_INTEGER, 12, 1.0 ),` gives `Ok`, bits 12, unsigned, multiplier 1.0.
2. The same field name in two structs with different widths: each struct returns its own width.
3. **Name trap:** `custom_entity_state_t` placed **before** `entity_state_t` in the text: `FindField( "entity_state_t", "modelindex" )`
   returns `entity_state_t`'s value (exact token match, not substring).
4. Missing struct gives `NoStruct`; missing field gives `NoField`; null text or zero length gives `NoStruct`; null names give `NoStruct`.
5. `DT_SIGNED | DT_FLOAT` and `DT_SHORT` give `NotInteger`; `DT_TIMEWINDOW_8` gives `NotInteger`.
6. `DT_SIGNED | DT_INTEGER` and `DT_INTEGER | DT_SIGNED` give `Ok` with `isSigned = true` and the right bits.
7. Bits `0`, `33` and a non-number give `BadBits`.
8. A field defined twice in one struct gives `Duplicate`.
9. A commented line `// DEFINE_DELTA( weaponmodel, DT_INTEGER, 4, 1.0 )` is ignored (the real line wins); a trailing `// comment`
   after a field is ignored.
10. CRLF and LF, tabs, a missing trailing comma (as `team`/`playerclass` today), and `DEFINE_DELTA_POST( ..., 8, 1.0, 0.1 )` all parse.
11. Truncated text (no closing `}`, cut mid-field): no read past `len`, no crash; the cut field is `NoField`.
12. `ForEachField` visits every field in file order with its struct name and returns the count; a null visitor returns the count
    without calling anything.
13. `IsModelIndexField`: true for `modelindex`, `weaponmodel`, `viewmodel` in any struct and for (`entity_state_player_t`, `weaponanim`);
    false for (`clientdata_t`, `weaponanim`) (that one is a view animation), for `sequence`, and for null arguments.
14. `MaxUnsigned`: 10 gives 1023, 12 gives 4095, 32 gives 0xFFFFFFFF, 0 and 33 give 0.
15. `FieldStatusName` is non-empty for every value and `""` out of range.

### 5.2 `TestModelIndexDeltaWidths` (the real file)

- Loads `delta.lst` with `fs::LoadFileToBuffer` (the engine's search path, so the same file the engine loads). Unreadable: prints
  `SKIP P13n delta` and does not fail (as P13m).
- For every row of `tf_net_models::kModelIndexFields`: `Ok`, unsigned, multiplier 1.0, bits from `kModelIndexBits` to 32, and
  `MaxUnsigned( bits ) >= kMaxModelIndex` (4095).
- Pinned values (they catch an accidental revert): `weaponmodel` is 12 in `entity_state_t` and `entity_state_player_t`, `viewmodel` is
  12 in `clientdata_t`, `weaponanim` is 12 in `entity_state_player_t`, `modelindex` is 18 in the three structs.
- **Completeness:** `ForEachField` over the whole file; every field for which `IsModelIndexField` is true is in `kModelIndexFields`.
  A model field added to any struct later fails until it is listed (and so checked for width).
- `static_assert( tf_net_models::kModelIndexBits == tf_back_weapon::kModelIndexBits )` in the test file.

### 5.3 `TestModelPadHelpers` and `TestWeaponModelGuard` (pure)

- `ClampPad`: -5 gives 0, 0 gives 0, 3100 gives 3100, 99999 gives 3300, NaN gives 0, 12.7 gives 12.
- `PadModelName`: 0 gives `"models/tfpad/0000.mdl"`, 3299 gives `"models/tfpad/3299.mdl"`; -1 and 3300 return false and leave the
  buffer empty; a buffer shorter than the name returns false.
- `TF_IsStudioModel`: null gives false; a static `model_t` with `type = mod_sprite`, `mod_brush`, `mod_alias` gives false; `mod_studio` gives true.

**Smoke run** (evidence in `evidence/`; a `TF_DEV_TESTS` build):

1. Clean `scripts\build-game.bat` (x64). `tf_weapons_selftest`: 0 failed, and the three P13n tests appear.
2. **Baseline, no pad:** `scripts\run.bat x64 +developer 2 +tf_netmodel_debug 1 +tf_backweapon_debug 1 +map fy_dust_c11`; `give` the
   eight primaries and the two pistols one after another. `TFNET server` and `TFNET client` lines agree (indices below 1024); screenshots
   unchanged from tf-base-63.
3. **Padded:** `scripts\dev-model-pad.bat 3100`, then `scripts\run.bat x64 +developer 2 +tf_netmodel_debug 1 +tf_backweapon_debug 1
   +tf_dev_model_pad 3100 +map fy_dust_c11`. Expected: `TFPAD padded 3100 models`; for each weapon the server and client `weaponmodel`,
   `viewmodel` and P13m back-weapon (`TFBACK ... model=`) indices are **equal and above 3072**, and the client names are the weapon's
   `p_`/`v_` paths. Screenshots: first person (v_ model), `thirdperson` (in-hand p_ and back weapon), right side and behind-right.
4. **Listen server with a second client** (`+maxplayers 4`, padded): the second client's `TFNET client ent=1` lines show the host's
   indices; screenshots from the second client show the host's in-hand and back weapons correctly.
5. Optional negative control (section 3.5). Then `scripts\dev-model-pad.bat 0`.
6. No `Host_Error`, no crash, no repeated `TFNET`/`TFBACK` warning in `engine.log`.

### 5.4 Existing tests that must change

**None.** P13m's `TestBackModelDelta` (weaponanim at least 12, playerclass 5) stays as it is and still passes. The new reader does not
replace its lambda (OQ-N4). No other self-test reads the three widened lines.

## 6. Contract (signatures only)

```cpp
// game_shared/weapons/tf_net_models.h  (pure; no engine calls)
namespace tf_net_models
{
constexpr int kModelIndexBits = 12;					// FWGS MAX_MODEL_BITS (engine/common/protocol.h:109)
constexpr int kMaxModelIndex = ( 1 << kModelIndexBits ) - 1;		// 4095
constexpr int kMaxModelPad = 3300;					// tf_dev_model_pad ceiling (room for the map and the mod below 4096)

enum class FieldStatus : unsigned char { Ok = 0, NoStruct, NoField, Duplicate, NotInteger, BadBits };
struct FieldInfo { FieldStatus status; int bits; bool isSigned; float multiplier; };
FieldInfo FindField( const char *text, size_t len, const char *structName, const char *fieldName );	// exact struct token; '//' comments skipped
typedef void ( *FieldVisitor )( const char *structName, const char *fieldName, const FieldInfo &info, void *user );
int ForEachField( const char *text, size_t len, FieldVisitor fn, void *user );	// returns the number of fields seen
const char *FieldStatusName( FieldStatus s );					// "" out of range

struct FieldRef { const char *structName; const char *fieldName; int expectedBits; };
extern const FieldRef kModelIndexFields[];	// clientdata_t viewmodel 12; entity_state_t modelindex 18, weaponmodel 12;
extern const int kModelIndexFieldCount;		// entity_state_player_t modelindex 18, weaponmodel 12, weaponanim 12; custom_entity_state_t modelindex 18
bool IsModelIndexField( const char *structName, const char *fieldName );
unsigned MaxUnsigned( int bits );			// 1..32; 0 otherwise

int ClampPad( float requested );			// 0..kMaxModelPad; NaN/negative = 0
bool PadModelName( int i, char *out, size_t outSize );	// "models/tfpad/%04d.mdl"; false for i outside 0..kMaxModelPad-1 or a short buffer
}

// client/tf_model_guard.h
inline bool TF_IsStudioModel( const model_t *m );	// m && m->type == mod_studio

// server/player.h, CBasePlayer (not saved)
int m_iTfNetWeaponModelLogged;	// P13n: last weaponmodel index logged by TFNET
int m_iTfNetViewModelLogged;	// P13n: last viewmodel index logged by TFNET
```

## 7. Defaults chosen and open questions (recommended answers; none blocks)

- **OQ-N1, width:** 12 bits for `weaponmodel` and `viewmodel` (the engine maximum). *Recommended: 12.*
- **OQ-N2, renderer guard (section 3.3):** not strictly needed once the fields are 12 bits, but it removes the NULL-header crash for any
  bad index. *Recommended: keep it (three lines, no visual change).*
- **OQ-N3, `modelindex` at 18 bits:** wider than needed (6 spare bits) but sent only when an entity's model changes; narrowing it is a
  bandwidth micro-optimisation with risk. *Recommended: leave at 18.*
- **OQ-N4, P13m's `TestBackModelDelta`:** it could be rewritten on the new reader, but that is an existing-test change (needs the
  human's confirmation). *Recommended: leave it; the new test also checks `weaponanim`.*
- **OQ-N5, the smoke tool in the hl repo:** `scripts\dev-model-pad.bat` writes and deletes only `dist\x64\tactical-force\models\tfpad\`,
  a folder it creates in the git-ignored dist. *Recommended: add it; it is the only way to test indices above 1023 without a huge map.*

## 8. Risks

- **Stacking:** P13n edits the same files as P13m. Branch only from the `tf-base-63` tag; if P13m changes before it lands, rebase.
- **`delta.lst` style:** lines 176-177 (`team`, `playerclass`) have no trailing comma; the engine accepts it and P13n does not touch them.
- **A third-party server with Valve's 10-bit `delta.lst`:** its clients get 10-bit tables (the server's), exactly as today; the renderer
  guard then prevents the crash. TF always ships its own file.
- **Demos:** not verified. A demo records the tables of the server that made it, so old demos should replay with their own widths.
- **Padding load time:** 3100 extra models load on the server and on each client of that install (each a few KB): a few seconds at map
  load, dev smoke only.

## 9. Files to create or change

Fork `game/primext/`, branch `tf/p13n-model-index-12-bit` (from `tf-base-63`):

| File | Change |
|---|---|
| `game_dir/delta.lst` | `viewmodel` (clientdata_t), `weaponmodel` (entity_state_t, entity_state_player_t): 10 to 12, with the P13n comment; CRLF kept |
| `game_shared/weapons/tf_net_models.h`, `.cpp` | **new**: the pure reader, the field table, `MaxUnsigned`, `ClampPad`, `PadModelName` (section 6) |
| `client/tf_model_guard.h` | **new**: `TF_IsStudioModel` |
| `client/render/gl_studio_draw.cpp` | the guard at the three `weaponmodel` resolution sites (section 3.3) |
| `client/entity.cpp` | `TFNET client` lines in `HUD_AddEntity` and `HUD_TxferLocalOverrides`; reset on `VidInit` |
| `client/tf_back_weapon_draw.cpp` (or the file that registers `tf_backweapon_debug`) | register `tf_netmodel_debug` |
| `client/tf_weapons_selftest.cpp` | the four new tests (section 5), called after `TestBackModelDelta` |
| `server/game.cpp` | `tf_dev_model_pad` cvar (`TF_DEV_TESTS`) and its `CVAR_REGISTER` |
| `server/weapons.cpp` | `W_Precache`: the padding loop and the `TFPAD` line (`TF_DEV_TESTS`) |
| `server/client.cpp` | `UpdateClientData`: the `TFNET server` line |
| `server/player.h`, `server/player.cpp` | the two `m_iTfNet*Logged` members, initialised to -1 in `Spawn` (not saved) |
| `TACTICAL_FORCE.md` | a "Model indices on the network (P13n)" section: widths, clamp behaviour, the guard, the cvars, the padded smoke |

hl repo, branch `features/p13n-model-index-12-bit`:

- `game/primext` gitlink to `tf-base-64`;
- **new** `scripts\dev-model-pad.bat` (section 3.5; listed in `README.md`'s script list if there is one);
- this folder gets `implementation-plan.md` (developer) and `evidence/`.

No weapon is added: the FGD, `data/weapons/*.json` and `CLAUDE.md` conventions do not change.

## 10. Done when

- The four new self-tests pass and `tf_weapons_selftest` reports 0 failed; existing tests unchanged.
- Clean x64 build.
- The smoke in section 5 is logged: padded indices above 3072 match on server, host client and second client; screenshots correct;
  no `Host_Error` or crash.
- `TACTICAL_FORCE.md` updated; `tf-base-64` tagged; the hl PR bumps the gitlink.
