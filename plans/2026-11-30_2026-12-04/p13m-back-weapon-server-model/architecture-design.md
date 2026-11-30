# P13m: the back weapon uses the server's precached model (architecture design)

- **Task:** P13m (`plans/2026-11-30_2026-12-04/p13m-back-weapon-server-model/`). Given directly by the human (relayed by the coordinator,
  2026-11-30). The human skipped the product-owner step. `description.txt` is a DRAFT written by the architect. Feature ID: none yet.
  P13k is skipped, and the `p13j-weapon-shot-push` folder awaits renumbering.
- **Depends on:** P13l (`tf-base-62`). Lands as `tf-base-63`: fork branch `tf/p13m-back-weapon-server-model` from `tf-base-62`, and hl branch
  `features/p13m-back-weapon-server-model`.
- **Status:** **ready.** No existing self-test changes (section 5.1). The interpretation is in section 2.1 and the defaults are in section 7.
- **Author:** architect agent, 2026-11-30. This design contains no production code.

## 1. Goal

Draw each player's back weapon with the model at the index the server sends, read from the engine's model table. That index is the
server's own precache entry for the weapon's p_ model. Today the client draws a model whose path it builds itself.

## 2. Findings and decisions

### 2.1 What happens today, and the interpretation

The client side is `client/tf_back_weapon_draw.cpp` `ModelFor( id )`, at lines 53-79 in tf-base-62:

1. It takes the weapon id from `entity_state_t::playerclass` (5 bits, P13e).
2. It looks up `tf_weapon_registry::FindById( id )->code`.
3. It builds the path `"models/weapons/%s/p_%s.mdl"` itself with `snprintf`.
4. It calls `gEngfuncs.CL_LoadModel( path, &idx )`.

The stock FWGS `CL_LoadModel` (`engine/client/dll_int/cl_game.c:2630`) does **not** load anything. It does a case-insensitive name
search of `cl.models[]`, the client's copy of the **server's** model precache list, and returns `NULL` when the name is not there. So:

- **No independent load exists today.** A model the server never precached is never drawn. A miss is logged once and cached until
  `VidInit`.
- **The divergence is the name, not the load.** The server precaches and deploys `TF_WEAPON_MODEL( <W>_CODE, "p" )` in its own code.
  Precache is in `server/weapons/weapon_<w>.cpp` and Deploy in `game_shared/weapons/<w>.cpp`. The client builds the same string again
  from the registry code at run time. Today the three copies agree for all ten registry weapons, but nothing ties them together:
  - a weapon whose p_ model is swapped (a variant, a different path) would be drawn in hand with the new model, because the
    in-hand model travels as `entity_state_t::weaponmodel`, a server model index;
  - on its back, the same weapon would be drawn with the old path's model, or not drawn at all;
  - a client DLL from another build (dedicated server, or a mismatched install) can build a different name.
- `TestBackPenetration` and the dev `start`/`fit` commands build the same path, by `snprintf` and by `ModelFor`.
- Listen and dedicated servers behave the same here: in both, `cl.models[]` mirrors the server's list.

**Interpretation (recommended, used by this design).** The human's words were "client to precache the exact model on the server".
The client cannot precache anything in GoldSrc/FWGS: only the server precaches, and the client receives the list. So this design
reads the request as: *the client must draw exactly the model the server precached for that weapon.* The server names the model
by its precache index, and the client resolves that index. The client builds no path and does no lookup by name. Back weapons
are drawn the same way the engine draws the in-hand p_ model (`weaponmodel`).

**Open question OQ-M1 (does not block):** the human may have meant something else. One option: the client should also
*preload* models (for example, every p_ model in the registry) whether or not the server precached them. That contradicts
"exact model on the server", and the stock engine has no client precache call, so this design does not do it.

### 2.2 Network contract

- `entity_state_t::playerclass`, 5 bits: **unchanged**. It still carries the weapon id. The id is still needed to choose the
  placement row (`data/weapons/<class>.json`, keyed by weapon id).
- **New:** `entity_state_t::weaponanim` carries the back weapon's **model index** in the server's precache list (0 = none). The
  delta width is **12 bits**, so it covers `MAX_MODEL_BITS` 12 / `MAX_MODELS` 4096 of FWGS (`engine/common/protocol.h:109`). Why
  this field:
  - `weaponanim` is an `entity_state_t` field the engine can delta by name (`net_encode.c:282`, `ENTS_DEF( weaponanim )`).
  - It is not in `entity_state_player_t` today. The engine never reads it for entities, and the game code neither sets
    `state->weaponanim` nor reads `curstate.weaponanim`.
  - `HUD_TxferLocalOverrides` (`client/entity.cpp`) copies only origin, velocity and iuser1..4, so the local player's own value
    arrives intact. That matters for the third-person view of the back weapon.
  - `team` was rejected: the server sets it and pmove reads it. `iuser*` was rejected: the local overrides clobber it (see
    `tf_back_weapon.h`).
- `game_dir/delta.lst`, in `entity_state_player_t` right after the `playerclass` line:
  `DEFINE_DELTA( weaponanim, DT_INTEGER, 12, 1.0 ),	// P13m: the back weapon's p_ model index in the server precache list (0 = none)`.
  The server sends the delta tables to the client, so both ends always agree. The file reaches dist through `build-game.bat:42`.
- The cost is 12 bits per player, and only when the back weapon changes.

### 2.3 Server: one source for the p_ model, resolved once per map

- **One constant per weapon:** each weapon header defines `#define <W>_P_MODEL TF_WEAPON_MODEL( <W>_CODE, "p" )`. The weapon's
  `Precache` (`PRECACHE_MODEL( <W>_P_MODEL )`) and its `Deploy` (the second `DefaultDeploy` argument) use it. So do the new
  context accessor `PlayerWeaponModel()` and the registry row's new `playerModel` field. Every path that names the p_ model
  expands that one macro.
- **The weapon owns it:** `virtual const char *CBaseWeaponContext::PlayerWeaponModel() const` returns `nullptr` by default. Every
  TF weapon overrides it. The dev primary returns `HKUSP_P_MODEL`, which matches its Precache. `CBasePlayerWeapon` forwards it.
  The server reads it **from the weapon instance** on the player's back, so a model swap on that weapon is followed.
- **Resolution:** `tf_back_weapon::ModelIndexCache` is pure, in `game_shared`, and is also compiled into the client for its
  self-test.
  - It maps (weapon id, path) to the index. It calls the resolver (`MODEL_INDEX`, which is the engine's `pfnModelIndex`) at most
    once per id and path until `Reset`.
  - Why cache: `pfnModelIndex` scans the whole precache list linearly, and it prints `S_ERROR "Cannot get index ... not precached"`
    **on every call** that misses. Calling it per player, per client, per frame would spam the console.
  - A miss is cached as 0, and the server prints one `ALERT( at_console, "TFBACK server: %s (weapon id %d) is not precached: not
    drawn on the back\n" )`.
  - The cache instance is server-global (in `server/weapons.cpp`). `W_Precache` resets it on every map.
- **AddToFullPack** (`server/client.cpp`, the P13e block):
  - `state->playerclass = id`, as today.
  - `state->weaponanim = id ? pPlayer->TF_BackWeaponModelIndex( id ) : 0`.
  - A model index of 0 forces the id to 0 too. The server never sends an id without a model.
  - The existing `TFBACK player=%d id=%d->%d` aiconsole line gains `model=%d %s`.

### 2.4 Client: draw only the server's model

- `ModelFor( id )` is replaced by `ServerModel( int modelIndex )` = `IEngineStudio.GetModelByIndex( modelIndex )`. In the engine
  that is `CL_ModelHandle`, which returns `cl.models[i]`, the server list. The renderer already uses the same call for `weaponmodel`.
- The pure rule `tf_back_weapon::DecideDraw` decides. It checks these in order:
  1. a weapon id outside 1..31 gives `NoWeapon`;
  2. a model index outside 1..4095 gives `NoModelIndex`;
  3. a weapon without its own placement gives `NoPlacement` (P13l already warned at load);
  4. a NULL model from the table gives `ModelNotLoaded` (the server precached it, but this client has no file or could not load it);
  5. `model->type != mod_studio` gives `NotStudio`;
  6. otherwise the result is `None`, and the model is drawn.
- **Warn once:** `tf_back_weapon::OnceFlags`.
  - `NoModelIndex` warns once per weapon id:
    `TFBACK the server sent no precached p_ model for weapon id %d: not drawn`.
  - `ModelNotLoaded` and `NotStudio` warn once per model index. The message names the path from the client's
    `cl.models[i]->name`, or the index alone when the model is NULL:
    `TFBACK model index %d (%s) is not a loaded studio model: not drawn`.
  - The flags reset in `TF_BackWeapon_VidInit`, so a new map has a new precache list.
- `g_backEnts[i][slot][id]` keeps one entity per (player, slot, id), as in P13g. The P13g rule "a model change gives a new renderer
  instance" now compares `e->model` against the **server** model, so a swapped model gets a fresh `modelhandle`.
- `tf_backweapon_debug 1` adds the index and `mod->name` to the `TFBACK draw` line. This is the smoke-run evidence that the client
  draws the server's index.
- **Dev tools** (`TF_DEV_TESTS`: `tf_dev_backweapon_start` and `_fit`) work on a weapon code, not on a networked player. They use
  `registry->playerModel` with `CL_LoadModel`, which is still a lookup in the server's list, and print a clear message when it
  misses. The client builds no `snprintf` path any more.

### 2.5 Should the path live in `data/weapons/<class>.json`?

**No.** The JSON stays placement-only. The client loads it, and only the client (P13l). A model path there would be a second source,
which the server could not see and which could drift from the server's precache. That is the opposite of this requirement. The
single source is the weapon header constant (section 2.3), and the client receives only the index.

## 3. Database, API, environment variables

- **Database changes:** none.
- **API changes:** none (no HTTP). The only contract change is the network field in section 2.2.
- **Environment variables:** none. No new cvars; the existing `tf_backweapon` and `tf_backweapon_debug` are reused.

## 4. Files to create or change

Fork `game/primext/`, branch `tf/p13m-back-weapon-server-model`:

| File | Change |
|---|---|
| `game_dir/delta.lst` | the `weaponanim` 12-bit line in `entity_state_player_t` (section 2.2); keep the file's line endings |
| `game_shared/weapons/{ar10,aug_a2,awp,colt_python,dragunov,famas_g2,hk_usp,m3,mp7,p90}.h` | `#define <W>_P_MODEL`, plus the `PlayerWeaponModel()` override declaration |
| `game_shared/weapons/{same ten}.cpp` | `Deploy` passes `<W>_P_MODEL`; `PlayerWeaponModel()` returns it |
| `game_shared/weapons/tf_dev_primary.{h,cpp}` | `PlayerWeaponModel()` returns `HKUSP_P_MODEL` |
| `game_shared/weapon_context.h` | `virtual const char *PlayerWeaponModel() const { return nullptr; }` |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | `const char *playerModel` as the **last** `WeaponEntry` field; each row sets `<W>_P_MODEL` |
| `game_shared/weapons/tf_back_weapon.{h,cpp}` | `DrawSkip`, `DrawInput`, `DecideDraw`, `DrawSkipName`, `OnceFlags`, `ModelIndexCache`, `kModelIndexBits` / `kMaxModelIndex` (section 6) |
| `server/weapons/weapon_{ten}.cpp`, `server/weapons/weapon_tf_devprimary.cpp` | `PRECACHE_MODEL( <W>_P_MODEL )` |
| `server/weapons.h` | `CBasePlayerWeapon::PlayerWeaponModel()` forwards to the context |
| `server/weapons.cpp` | the global `ModelIndexCache g_tfBackModelIndex`; `W_Precache` resets it |
| `server/player.h`, `server/player.cpp` | `int TF_BackWeaponModelIndex( int backId )` |
| `server/client.cpp` | `state->weaponanim`; the 0-index rule; the log line |
| `client/tf_back_weapon_draw.cpp` | `ServerModel`, `DecideDraw`, warn-once, debug line, dev tools on `playerModel`; `ModelFor` removed |
| `client/tf_weapons_selftest.cpp` | the new tests (section 5) |
| `TACTICAL_FORCE.md` | network contract (`playerclass` = id, `weaponanim` = model index); the one-source rule for `<W>_P_MODEL` |

hl repo, branch `features/p13m-back-weapon-server-model`:

- the `game/primext` gitlink moves to `tf-base-63`;
- this folder gets `implementation-plan.md` (developer) and `evidence/`;
- `CLAUDE.md`: one sentence added to the "New Primary-slot weapon" convention: *"its p_ model is the weapon header's `<W>_P_MODEL`,
  used by Precache, Deploy, `PlayerWeaponModel()` and the registry row; the client draws the server's model index, never a path."*
  The three agent wiring blocks get the same sentence, so they stay identical.

`content/tactical-force/data/weapons/*.json` and the FGD do not change, since no weapon is added.

## 5. Tests

These are in-game self-tests: `tf_weapons_selftest` in `client/tf_weapons_selftest.cpp`, `TF_DEV_TESTS` builds, called from
`WeaponsSelfTest_f` after `TestWeaponDataFiles`.

1. **`TestBackDrawDecision`** covers every `DecideDraw` branch:
   - id 0, -1 and 32 give `NoWeapon`, even with a valid index;
   - index 0, -1 and 4096 give `NoModelIndex`;
   - index 4095 with everything else valid gives `None` (the boundary);
   - `hasPlacement=false` gives `NoPlacement`;
   - `modelLoaded=false` gives `ModelNotLoaded`;
   - loaded but not studio gives `NotStudio`;
   - all valid gives `None`;
   - check order: an input that fails two checks returns the first one in the section 2.4 order (for example id 0 with index 0
     gives `NoWeapon`);
   - `DrawSkipName` returns a non-empty name for every value, and `""` out of range.
2. **`TestBackOnceFlags`**:
   - `First(k)` is true once and then false;
   - different keys are independent;
   - `Reset` makes `First` true again;
   - out-of-range keys (-1, N) return false and never write.
3. **`TestBackModelIndexCache`** uses a counting fake resolver:
   - the first `Resolve` calls it once and returns its value;
   - a repeat does not call it again;
   - a miss (the fake returns 0) is cached: it returns 0, the second call does not resolve again, and `newlyMissing` is true only
     the first time;
   - a different path for the same id resolves again (the swap case);
   - `Reset` resolves again;
   - id 0 or 32, a null path, an empty path, or a path of 64 characters or more returns 0 without calling the resolver;
   - a resolver result outside 1..4095 is stored as 0.
4. **`TestBackModelSingleSource`**:
   - for every registry row, `playerModel` is non-null and equals the runtime string `"models/weapons/<code>/p_<code>.mdl"`;
   - for each of the ten contexts, constructed explicitly as in `TestNetExtraRoundTrip`, `PlayerWeaponModel()` is exactly the same
     string (`strcmp == 0`) as its registry row's `playerModel`;
   - a guard: the number of constructed contexts equals `tf_weapon_registry::Count()`, so a new weapon without an override fails;
   - a base `CBaseWeaponContext` returns `nullptr` (checked through a minimal test subclass).
5. **`TestBackModelDelta`**:
   - loads `delta.lst` through the engine filesystem (`gEngfuncs.COM_LoadFile`);
   - inside the `entity_state_player_t` block, `weaponanim` exists with `DT_INTEGER` and a bit count ≥ `kModelIndexBits` (12);
   - `playerclass` is still 5 bits;
   - when the file is unreadable, it prints `SKIP` and does not fail.

**Smoke run** (evidence in `evidence/`):

1. Clean `scripts\build-game.bat` x64.
2. Single-player `scripts\run.bat x64 +map fy_dust_c11 +developer 2 +tf_backweapon_debug 1`. `give` each of the eight primaries
   and switch to the pistol. The server line `TFBACK player=1 id=… model=<idx> <path>` and the client line `TFBACK draw … model=<idx>
   <name>` show the **same index and path**.
3. A listen server with `+maxplayers 4` and a second client. The second client's draw lines show the same indices as the server's.
   Screenshots of both sides (right side and behind-right, standing) show the back weapons unchanged from tf-base-62.
4. `tf_weapons_selftest` reports 0 failed. No `Host_Error`, and no repeated `TFBACK` warning in the log.

### 5.1 Existing tests that must change

**None.** `TestBackWeapon`, `TestBackPenetration` (it still builds the same path with `snprintf`), `TestWeaponDataFiles` and the
other tests are left untouched. `playerModel` is added as the **last** `WeaponEntry` field, so every existing aggregate still compiles
unchanged.

## 6. Contract (signatures only)

```cpp
// game_shared/weapons/<w>.h  (one per weapon)
#define MP7_P_MODEL	TF_WEAPON_MODEL( MP7_CODE, "p" )	// P13m: the one source of the p_ model (Precache, Deploy, PlayerWeaponModel, registry)

// game_shared/weapon_context.h, CBaseWeaponContext
virtual const char *PlayerWeaponModel() const { return nullptr; }	// P13m: the p_ model Deploy sets and Precache registers; nullptr = none

// game_shared/weapons/tf_weapon_registry.h, WeaponEntry (last field)
const char *playerModel;	// P13m: <W>_P_MODEL

// game_shared/weapons/tf_back_weapon.h
constexpr int kModelIndexBits = 12;				// delta.lst weaponanim; FWGS MAX_MODEL_BITS
constexpr int kMaxModelIndex = ( 1 << kModelIndexBits ) - 1;
enum class DrawSkip : unsigned char { None = 0, NoWeapon, NoPlacement, NoModelIndex, ModelNotLoaded, NotStudio };
struct DrawInput { int weaponId; int modelIndex; bool hasPlacement; bool modelLoaded; bool modelIsStudio; };
DrawSkip DecideDraw( const DrawInput &in );			// order: NoWeapon, NoModelIndex, NoPlacement, ModelNotLoaded, NotStudio
const char *DrawSkipName( DrawSkip s );				// "" out of range

template<int N> struct OnceFlags					// warn-once flags; keys 0..N-1
{
	bool First( int key );					// true the first time per key; false for a repeat or an out-of-range key
	void Reset();
};

typedef int ( *ModelIndexFn )( const char *path );		// the server passes MODEL_INDEX's engine call
class ModelIndexCache
{
public:
	void Reset();						// W_Precache, every map
	int Resolve( int weaponId, const char *path, ModelIndexFn fn, bool *newlyMissing = nullptr );	// 0: bad id/path, or not precached (cached)
	// private: per id 1..kMaxId: char path[64]; int index; bool resolved;
};

// server/weapons.h, CBasePlayerWeapon
const char *PlayerWeaponModel() const;			// m_pWeaponContext ? m_pWeaponContext->PlayerWeaponModel() : nullptr

// server/player.h, CBasePlayer
int TF_BackWeaponModelIndex( int backId );			// the carried Primary-slot weapon with iWeaponID() == backId, via GetWeaponPtr(); 0 if none or not precached
```

Client, file-local in `tf_back_weapon_draw.cpp`: `model_t *ServerModel( int modelIndex )`, plus
`OnceFlags<kMaxId + 1> g_warnedId` and `OnceFlags<kMaxModelIndex + 1> g_warnedModel`, both reset in `TF_BackWeapon_VidInit`.

## 7. Defaults chosen (the human may override)

- Field `weaponanim`, 12 bits (section 2.2).
- When the server cannot resolve an index, it sends id 0 too, so nothing is drawn rather than a wrong model.
- The JSON holds no model path (section 2.5).
- No client-side preloading (OQ-M1).
- The existing `weaponmodel` delta is 10 bits, which caps the in-hand p_ model at index 1023, while FWGS allows 4096. This is
  noted as a risk and left out of scope.

## 8. Risks

- `delta.lst` lines 176-177 (`team`, `playerclass`) have no trailing comma. The parser accepts this today. The new line goes after
  `playerclass` with its comma, and the old lines are not touched.
- A server that has not been updated, together with an updated client: `weaponanim` stays 0, so no back weapon is drawn. The client
  warns once per id. This is acceptable for a home mod, where both DLLs ship together.

## 9. Done when

- The five new self-tests pass, and `tf_weapons_selftest` reports 0 failed.
- The x64 build is clean.
- The smoke run in section 5 is logged: the server and client indices and paths match, the screenshots are unchanged, and there is
  no `Host_Error`.
- TACTICAL_FORCE.md and the CLAUDE.md convention are updated.
- `tf-base-63` is tagged, and the hl PR bumps the gitlink.
