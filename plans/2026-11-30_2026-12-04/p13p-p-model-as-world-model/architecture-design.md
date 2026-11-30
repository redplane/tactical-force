# P13p — The p_ model is the world model: architecture design

- **Task:** P13p (`plans/2026-11-30_2026-12-04/p13p-p-model-as-world-model/`). Given directly by the human (relayed by the coordinator,
  2026-11-30). No product-owner pass; `description.txt` is a DRAFT (P13i / P13o precedent).
- **Feature ID:** none yet (suggested F13.11).
- **Depends on:** P11d (`weaponbox`), P12e / P12m (`armoury_entity`), P13l (`data/weapons/<class>.json`), P13m (`<W>_P_MODEL`, one source;
  the client draws the server's model index). **Lands after P13o** (in progress, expected `tf-base-65`): fork branch
  `tf/p13p-p-model-as-world-model` from the latest `tf-base-N` (`tf-base-65` once P13o is merged), tag `tf-base-N+1`; hl branch
  `features/p13p-p-model-as-world-model`.
- **Status:** **BLOCKED — awaiting human confirmation.** Eight existing self-test checks must change (section 7.3), and the open questions
  below need an answer or an "approve the defaults".
- **Author:** architect agent, 2026-11-30. No production code. Sources: fork `game/primext` at `tf-base-64`, engine `engine/xash3d-fwgs`
  (read only), the P13o design, and the studio headers of every `p_` and `w_` model under `dist\x64\tactical-force\models\weapons` and of the
  Valve CS 1.6 `w_` models (read with a scratch script: bones, sequences, bodyparts, attachments, and the mesh posed in sequence 0 frame 0).

## 0. Open questions for the human (each has a default; the design uses the default)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | How does a gun lie on the floor? | **On its side, centred on the item's origin, its lowest point on the floor, the barrel along the item's Y axis with the muzzle toward +Y** (the Valve CS 1.6 `w_` layout: `w_ak47` and `w_awp` lie 35 to 38 u along Y and 2 u thick; the muzzle of `w_awp` is at +Y). A dropped gun then lies across the dropper's view; an armoury lies as the mapper turned the CS `w_` model. Option: barrel along +X (a dropped gun points where the player looked). |
| Q2 | Hand-tuned per-weapon rows, or automatic only? | **Hand-tuned rows** (`ground` key in `data/weapons/<class>.json`, judged on screenshots, like the back weapon), started from an automatic row computed from the p_ mesh. The automatic row is also the fallback when a row is missing (Q8). |
| Q3 | Are the ammo pick-up `w_` models (`models/ammo/<ammo>/w_<ammo>.mdl`, the `ammo_*` boxes) in scope? | **No.** They are not weapon models and have no p_ model (most are the Half-Life / CS clip and box models renamed). "Only v_ and p_" is read as the weapon models. They stay. |
| Q4 | Delete the `w_` files in this task? | **No, a follow-up task** ("later"). P13p stops using them (no `SET_MODEL`, no `PRECACHE_MODEL`); they stay on the dev install, unused, so a rollback is a revert. The follow-up removes the 10 `w_` rows (and hash checks) from `scripts\import-dev-assets.bat`, the `"w"` macro checks from the self-tests and the files from the dev installs (a deletion: needs your confirmation). |
| Q5 | Pistols (USP, Colt) have no data file today (they are never on the back). | **They get one** (`weapon_hkusp.json`, `weapon_coltpython.json`) holding only the `ground` row. `backWeapon` stays required for Primary-slot weapons only. |
| Q6 | Eight existing self-test checks assert the `w_` path of the armoury and the box (section 7.3). | **Change them** to assert the p_ model (`<W>_P_MODEL`). Needs your confirmation (the rule for every existing-test change). |
| Q7 | New convention text for `CLAUDE.md` and the agent wiring blocks (section 9). | Apply the proposed text in the hl PR, after you approve it. |
| Q8 | A weapon with no valid `ground` row (a new weapon, a client without the file). | **The automatic row** + one warning per weapon. Never the raw p_ pose (it floats 44 to 61 u up), never hidden. |
| Q9 | `gl_renderer 0` (the engine renderer) does not run PrimeXT's studio code. | **Accepted limit** (as the back weapon, P13e): there the floor gun is drawn in its raw hand pose. |
| Q10 | A single-player save made before P13p holds boxes and armouries with the `w_` model. | **Accepted:** they keep the `w_` model until picked up (the next drop uses the p_). Once the follow-up deletes the `w_` files such an old box is invisible but can still be picked up. |

## 1. Goal

Every weapon lying in the world (dropped box, armoury, map-placed weapon) uses the weapon's p_ model, drawn by the client with a
per-weapon "ground" placement so it lies flat on the floor, and no code uses a weapon `w_` model any more.

## 2. Findings

### 2.1 Where a weapon `w_` model is used today (fork `tf-base-64`)

| Place | What | File |
|---|---|---|
| Each weapon's `Spawn` | `SET_MODEL( edict(), TF_WEAPON_MODEL( <W>_CODE, "w" ))`, then `FallInit()` records it in `m_iszWorldModel` | `server/weapons/weapon_{hkusp,coltpython,awp,m3,famasg2,auga2,ar10,mp7,p90,dragunov}.cpp`, `weapon_tf_devprimary.cpp` (USP models) |
| Each weapon's `Precache` | `PRECACHE_MODEL( TF_WEAPON_MODEL( <W>_CODE, "w" ))` | same 11 files |
| `CBasePlayerItem::FallInit` | `m_iszWorldModel = pev->model` (P11d); saved (`FIELD_STRING`) | `server/weapons.cpp:476` |
| `CBasePlayerItem::GetWorldModel` | returns `m_iszWorldModel` | `server/weapons.h:113` |
| `CWeaponBox::SetModelOfContents` | `SET_MODEL` the first packed weapon's `GetWorldModel()`, then point size (P11l: no model = box removed) | `server/weapons.cpp:1277` |
| `armoury_entity` | `Precache` and `Spawn` use `tf_armoury::ItemMap::worldModel` | `server/entities/armoury_entity.cpp`; the table `game_shared/weapons/tf_armoury.cpp:31-40` (`TF_WEAPON_MODEL( <W>_CODE, "w" )` x 10) |
| Path macro | `TF_WEAPON_MODEL( code, prefix )` | `game_shared/weapons/tf_weapon_assets.h` (stays: `"v"` and `"p"` still use it) |
| Self-tests | `w_` path checks (section 7.3) | `client/tf_weapons_selftest.cpp` |
| Not affected | the client never loads a `w_` model; the FGD `armoury_entity` has only an icon sprite (no `studio()` preview); HL `w_*` of `item_*`, `ggrenade` and the old `w_weaponbox` are filtered or gone (P11a, P11l). | |

The give path (`TF_GiveNewItem`, `give <code>`) spawns the weapon entity (so `Spawn` sets the world model) and attaches it to the player in
the same frame (`AttachToPlayer`: `modelindex 0`, `EF_NODRAW`): it is never drawn. A map-placed `weapon_<class>` (SP maps) lies on the
floor with its `Spawn` model.

### 2.2 The p_ models are posed for the hand

Measured with a scratch reader of the studio headers, the mesh posed in sequence 0 frame 0 with an identity root (what an item draws today,
and what the back weapon uses):

| Weapon (code) | Slot | p_ mesh min .. max (u) | Extent x, y, z | Centre, distance from origin | Bodyparts | Today's `w_` extent, centre |
|---|---|---|---|---|---|---|
| HK USP (`hk-usp`) | Secondary | (20.7, −3.0, 44.0) .. (28.9, 0.9, 52.7) | 8.3, 4.0, 8.8 | (24.8, −1.1, 48.3), 54 | 1 | 9.0 × 6.5 × 1.5, (1.5, −1.2, 0.7) |
| Colt Python (`colt-python`) | Secondary | (−2.2, −40.9, 54.2) .. (2.0, −30.9, 56.1) | 4.2, 10.0, 1.9 | (−0.1, −35.9, 55.1), 66 | 1 | 11.6 × 14.8 × 1.9, (0.9, 0.8, 0.4) |
| AWP (`awp`) | Primary | (−2.0, −21.0, −0.9) .. (7.4, 22.0, 2.4) | 9.4, 42.9, 3.3 | (2.7, 0.5, 0.7), 3 | 1 | same mesh (the pack's `w_awp` is a copy of `p_awp`) |
| M3 (`m3`) | Primary | (−3.0, −55.0, 52.1) .. (6.3, −21.3, 59.6) | 9.3, 33.6, 7.5 | (1.6, −38.1, 55.9), 68 | 1 (no attachment) | 30.2 × 34.5 × 2.5, (2.5, −2.5, 1.2) |
| FAMAS G2 (`famas-g2`) | Primary | (−3.0, −51.0, 51.1) .. (8.6, −19.1, 58.4) | 11.5, 32.0, 7.3 | (2.8, −35.1, 54.7), 65 | 2 | 40.8 × 26.8 × 3.2, (−0.1, −0.8, 1.6) |
| AUG A2 (`aug-a2`) | Primary | (2.5, −8.8, 37.8) .. (36.9, −5.5, 50.8) | 34.4, 3.3, 13.0 | (19.7, −7.2, 44.3), 49 | 2 (ref, scope) | 42.8 × 16.4 × 3.2, (5.1, 1.6, 1.7) |
| AR-10 (`ar-10`) | Primary | (−2.8, −58.8, 52.3) .. (8.7, −21.7, 59.0) | 11.6, 37.1, 6.7 | (2.9, −40.3, 55.6), 69 | 3 | 29.4 × 41.6 × 4.0, (−3.7, 8.5, 1.2) |
| MP7 (`mp7`) | Primary | (21.5, −2.7, 45.5) .. (37.6, −0.7, 55.2) | 16.1, 1.9, 9.8 | (29.6, −1.7, 50.3), 58 | 3 | 20.1 × 12.1 × 2.4, (1.2, −3.6, 1.0) |
| P90 (`p90`) | Primary | (−2.2, −45.7, 52.8) .. (7.2, −22.9, 56.9) | 9.3, 22.8, 4.1 | (2.5, −34.3, 54.9), 65 | 2 | 17.0 × 20.3 × 2.8, (−0.2, −1.4, 0.7) |
| Dragunov (`dragunov`) | Primary | (−3.5, −67.5, 52.4) .. (7.5, −22.6, 61.2) | 11.0, 45.0, 8.8 | (2.0, −45.0, 56.8), 72 | 3 | 18.8 × 44.9 × 3.5, (4.1, 8.9, 1.2) |

- **Pose:** every p_ except the AWP draws the gun at hand height (44 to 61 u above the origin) and 30 to 68 u to the right or in front of it.
  Drawn as is, a dropped gun would float at chest height beside its pick-up point. The AWP's p_ already lies flat at the origin.
- **Orientation:** the long axis is along y for seven guns (the reference arm points to the right) and along x for the USP, the AUG and the MP7;
  some lie on their side, others stand upright (the AUG and the MP7: 13 and 9.8 u tall, 3.3 and 1.9 u wide). So one fixed rotation cannot
  lay all of them down: a per-weapon placement is needed.
- **Skeleton, sequences, bodygroups:** each p_ has 12 or 13 bones (`Bip01` ... `Bip01 R Hand`, `flash`, the gun bone), **exactly one
  sequence** (`idle`, 1 or 2 frames; the Dragunov's is labelled `www.csexe.ru`) and 1 to 3 bodyparts **of one model each** (body 0 draws them
  all). Items do not animate (frame 0 of sequence 0), so **no sequence or bodygroup work** is needed: the ground row is tuned against the same
  pose the back weapon uses. The studio header bounding boxes are zero; the engine derives the bounds from the sequence box (the hand pose).
- **Valve CS 1.6 reference** (`C:\Games\Counter-Strike Half-Life Edition\cstrike\models`, read only): `w_ak47` 15.4 × 35.4 × 2.4,
  `w_awp` 17 × 38 × 2.1, centred within 3 u of the origin, lowest point −0.5 u, long axis along y, `w_awp`'s muzzle at +y. Q1 copies this layout.

### 2.3 Where a ground placement can be applied

- **Server (rejected):** the item's origin is its physics point (the box is point-sized and rests its origin on the floor; the armoury is
  ±16 × 0..16 with mins z 0). A p_ mesh 44 to 72 u away from the origin cannot be brought to the origin by `pev->angles` alone, and moving the
  origin would break the landing, the pick-up touch and the P13o push. An extra "display" entity would double the entity count.
- **Asset (rejected):** recompiling or re-posing third-party models is not ours to ship and the human wants the p_ models as they are.
- **Client renderer (chosen):** the item keeps its origin and angles on the server; the client multiplies the studio root matrix by the weapon's
  ground row, exactly as the back weapon multiplies the `Bomb` bone matrix by its row (P13e/P13j). PrimeXT builds the root in
  `CStudioModelRenderer::StudioSetUpTransform` (`client/render/gl_studio_draw.cpp:368`, also called by the studio decal code) and the cull
  box in `StudioComputeBBox` (`:214`, the sequence box transformed by the angles only; it feeds `Mod_CheckBoxVisible` and `R_CullModel`).
  Both must apply the row, or a ground gun is culled by a box 50 u above it (the P13j P90 bug).
- **Lighting:** `StudioStaticLight` samples at `ent->origin` (`:1784`). The chosen hook leaves the origin on the floor, so the gun is lit
  by the floor point as the `w_` was. Moving `ent->origin` in `HUD_AddEntity` instead would sample light up to 70 u away (often inside a wall).

### 2.4 How the client knows the weapon

The row is per weapon, so the client needs the weapon id of a floor item. The P13e/P13m pattern: **the server sends the id, the model comes from
the server's model index**. A floor item's own `modelindex` is already the server's precache index of the p_ model (nothing changes there). The
id travels in **`entity_state_t::iuser2`** of the item entity:
- `iuser2` is 16 bits in `game_dir/delta.lst` (`entity_state_t`), copied by `AddToFullPack` (`server/client.cpp:1330`) and by the baseline
  (`:1486`); no TF or PrimeXT code uses it for non-player entities (`iuser1` = PrimeXT `CF_*` flags, `iuser3` = vertex light cache, `iuser4`
  = the client-only back-weapon tag, which must not be reused: `TF_BackWeapon_IsBackEntity` tests it).
- A tagged value (`0x2000 | id`) instead of the bare id keeps an untagged entity (0) apart from weapon id 0 and leaves room for flags.
- **No `delta.lst` change, no new message.** Cost: 16 bits once per item (in the baseline for an armoury).
- Rejected alternative: matching the entity's model name against the registry's `playerModel` on the client. It works without a network field,
  but it is a path comparison on the client (P13m wants the server to name things) and would also catch a mapper's prop using a p_ model.

### 2.5 Impact on P13o (shot push), checked against its design

- P13o tests a **fixed axis-aligned box around the item origin** (±12 u, −1..+8 u) and moves only the origin and the yaw. It never reads the
  model, so the physics, the slide and the pick-up are unaffected by the model swap.
- What P13o silently relies on: **the visible gun lies at the origin.** With the raw p_ pose the gun would be drawn 44 to 61 u up and up to 68 u
  aside, and a shot at it would miss the box. P13p's ground rows centre the mesh on the origin (closer than today's `w_` models, whose centres
  are up to 9.9 u off: Dragunov, AR-10), lying 2 to 7 u high (below the box top of 8 u). So P13p must never ship `SET_MODEL( p_ )` without the
  client rows; both land in the same fork PR.
- Long guns: the Dragunov p_ is 45 u long (the `w_` too); its ends stay outside the 24 u box (P13o risk R3, unchanged).
- The P13o yaw spin turns the entity; the row is applied in the entity frame, so the gun spins about its own centre.
- The server's PVS box (`CBasePlayerItem::SetObjectCollisionBox` ±24 × 0..16, the weaponbox's ±16 × 0..16) still contains the centred gun.
- Merge: both tasks add a test and a `TACTICAL_FORCE.md` section and touch `weapons.h` / `armoury_entity` (different members). P13p rebases on
  P13o; expect only append conflicts.

### 2.6 Precache, assets, dev install

- Precache: **10 fewer model indices per map** (the 10 `w_` files; the devprimary shares the USP's). The p_ models are already precached
  (in hand and on the back). This also widens the P13n headroom.
- `scripts\import-dev-assets.bat` keeps installing the `w_` files in P13p (unused). The follow-up (Q4) removes the 10 `w_` rows and their hash
  checks; the ammo `w_` rows stay (Q3).
- No asset is committed. The new and changed data files are TF content (`content/tactical-force/data/weapons/`), committed as today.

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none (no user message, no `delta.lst` change; `iuser2` of item entities now carries the ground tag).
- **Environment variables:** none. New **client** cvar `tf_groundweapon_debug` (0 default, not archived; 1 logs `TFGROUND draw` changes).
  `TF_DEV_TESTS` only: `tf_dev_groundweapon_id`, `tf_dev_groundweapon_ofs`, `tf_dev_groundweapon_ang` (section 5.4).

## 4. Data: the `ground` row in `data/weapons/<class>.json`

Schema version stays 1 (P13l: unknown keys are ignored, so an older client ignores the new key; this is an additive key). New top-level key:

```json
{
  "version": 1,
  "class": "weapon_mp7",
  "backWeapon": { "slots": [ { "slot": 0, "origin": [50.1, 11.6, -34.2], "angles": [-77.8, -76.4, 81.0] } ] },
  "ground": { "origin": [x, y, z], "angles": [p, y, r] }
}
```

- `ground.origin` / `ground.angles`: the placement of the p_ model's root in the **item's frame** (the entity origin and angles), PrimeXT
  `matrix3x4( origin, angles )`, the same convention as the back rows. Ranges as P13l: origin within ±200, angles within ±360, finite.
- **Required for every registry weapon** (10) and the dev primary (`weapon_tf_devprimary.json`, the USP's row) — pistols get new files with only
  `version`, `class` and `ground` (Q5). `backWeapon` stays required for Primary-slot weapons only (the P13l parser and its tests are unchanged:
  the ground row has its own parse function, 5.2).
- **Target** (Q1, judged on screenshots, no measured criteria): the gun on its side, barrel along the item's +Y with the muzzle at +Y, the mesh
  centred on the origin in x and y, its lowest point on the floor (z ≈ 0, never visibly sinking or floating). Rows are tuned per weapon in game.
  Expectation from 2.2: the AWP's row is near identity (its p_ already lies flat along y); the other nine move the mesh 49 to 72 u.

## 5. Module design

### 5.1 Pure module: `game_shared/weapons/tf_ground_weapon.{h,cpp}` (new; both DLLs through the glob)

```cpp
namespace tf_ground_weapon
{
constexpr int kTagBit = 0x2000;			// in entity_state_t::iuser2 of a floor item (16 bits in delta.lst)
constexpr int kMaxId = 31;			// = tf_back_weapon::kMaxId (static_assert)
constexpr int kMinIuser2Bits = 14;		// the delta.lst width the tag needs (tested)
constexpr float kAutoFloorGap = 0.0f;		// automatic row: lowest point height above the floor

int MakeTag( int weaponId );			// 1..kMaxId -> kTagBit | id; anything else -> 0 (no tag)
bool IsTag( int iuser2 );			// ( iuser2 & kTagBit ) && id in 1..kMaxId
int TagWeaponId( int iuser2 );			// the id, 0 when not a tag

struct Row { int weaponId; float origin[3]; float angles[3]; };

// The loaded rows (filled by the client data loader; the server never loads them).
void SetLoadedRows( const Row *rows, int count );	// replaces the table; ids outside 1..kMaxId are ignored
bool HasOwnRow( int weaponId );
const Row *RowFor( int weaponId );		// nullptr when none

enum class Source { None, File, Auto, Dev };	// what the renderer uses
const char *SourceName( Source s );		// "none", "file", "auto", "dev"; "" out of range
// The draw rule: no tag, or a model that is not a loaded studio model -> None (drawn as the server sent it, untouched);
// a dev override for this id -> Dev; an own row -> File; otherwise -> Auto (the caller computes and caches the automatic row).
Source Decide( int iuser2, bool isStudioModel, bool hasOwnRow, bool devOverride );

// Once-per-key warning flags (missing row, bad model), reset on VidInit (the P13m OnceFlags pattern).
}
```

### 5.2 Client data: `client/tf_weapon_data.{h,cpp}` (changed)

```cpp
namespace tf_weapon_data
{
struct GroundData { int version; char className[64]; bool hasGround; float origin[3]; float angles[3]; };
// Pure: reads version, class and the optional "ground" object. ok = valid JSON object, class matches, version >= 1; a "ground" that is present
// but malformed (not an object, origin / angles not 3 finite numbers in range) -> ok false with the reason. hasGround false when absent.
ParseResult ParseGround( const char *json, size_t length, const char *expectedClass, GroundData &out );
// Loads data/weapons/<class>.json for every registry weapon (+ the dev primary in dev builds), fills tf_ground_weapon's table.
// A missing file or row prints "Warning: TFDATA data/weapons/<class>.json: <reason>; <class> lies on the ground with the automatic row"
// (keepPrevious: a bad reload keeps the previous row). Prints "TFDATA ground: N rows, M problems". Returns M.
int LoadAllGround( bool keepPrevious, char *summary, int summarySize );
// Dev tooling: writes the ground row to the game-dir file, preserving every other key (the SaveBackRow pattern).
bool SaveGroundRow( const char *className, const tf_ground_weapon::Row &row, char *pathOut, int pathSize );
}
```

- `Init` (HUD_Init) and `tf_weapondata_reload` call `LoadAll` (unchanged) and then `LoadAllGround`. `Parse`, `LoadOne`, `LoadAll` and
  `SaveBackRow` are unchanged, so the P13l tests stay as they are.
- Ground targets: every row of `tf_weapon_registry` (pistols included) and, in dev builds, `weapon_tf_devprimary`.

### 5.3 Client draw: `client/tf_ground_weapon_draw.{h,cpp}` (new) and two hooks in `client/render/gl_studio_draw.cpp`

```cpp
// true when `e` is a tagged floor item with a studio model; fills the row to apply in the entity frame (file, dev override or automatic)
bool TF_GroundWeapon_GetPlacement( cl_entity_t *e, float ofs[3], float ang[3] );
void TF_GroundWeapon_Prepare( cl_entity_t *e );	// from HUD_AddEntity: computes and caches the automatic row of a tagged entity (outside the draw)
void TF_GroundWeapon_VidInit( void );		// clears the automatic-row cache and the once flags
void TF_GroundWeapon_Init( void );		// cvars and dev commands
```

- **Hook 1, `StudioSetUpTransform`:** after `m_protationmatrix = matrix3x4( origin, angles, scale )` (and the P11g mirror, which never applies
  to an item): if `TF_GroundWeapon_GetPlacement( e, ofs, ang )`, `m_protationmatrix = m_protationmatrix.ConcatTransforms( matrix3x4( ofs, ang, 1 ))`.
  Covers the normal draw, shadows (they reuse the cached matrices) and studio decals (they call `StudioSetUpTransform`).
- **Hook 2, `StudioComputeBBox`:** for the same entities, `transform = transform.ConcatTransforms( placement )` before `TransformAABB`, so
  `absmin/absmax`, `Mod_CheckBoxVisible` and `R_CullModel` see the gun where it is drawn (no P13j-style cull exemption needed).
- **Not touched:** the player's in-hand p_ (`weaponmodel`, bone merge), the back entity (its own branch; `iuser2` is 0 on it), the view model,
  lighting (origin unchanged), `gl_renderer 0` (Q9).
- **Automatic row** (`TF_GroundWeapon_Prepare`, cached per `( weapon id, model_t * )`): `StudioPoseSequence0` (sequence 0 frame 0, identity
  root), `tf_back_fit::SkinFrame`, `tf_back_fit::ComputeWeaponAxes` (the P13j helpers, compiled in release), then the pure
  `tf_ground_fit::RowFromAxes` below. Computed in `HUD_AddEntity`, never inside the studio draw (it swaps renderer state). Logged once:
  `TFGROUND auto id=<id> model=<name> row=(o) (a)`.

```cpp
namespace tf_ground_fit	// client/tf_ground_fit.{h,cpp} (new, pure: Vector math only; tested by the client self-test)
{
// The row that lays a mesh with principal axes `ax` (from ComputeWeaponAxes, in the model's posed frame) on its side: the thin axis to +z, the long
// axis to +y with the muzzle end (the end nearer `muzzle`, the attachment 0 / "flash" bone position; ignored when hasMuzzle is false) at +y,
// the axis-aligned centre at x = y = 0 and the lowest point at z = gap. Angles in the matrix3x4( origin, angles ) convention.
tf_ground_weapon::Row RowFromAxes( int weaponId, const tf_back_fit::WeaponAxes &ax, const Vector &muzzle, bool hasMuzzle, float gap );
// The posed vertices transformed by a row: min and max (for the self-test and the dev print).
void PlacedBounds( const float *own3, int n, const tf_ground_weapon::Row &row, Vector &mins, Vector &maxs );
}
```

### 5.4 Dev aids (`TF_DEV_TESTS` only), the back-weapon pattern

- `tf_dev_groundweapon_id <id>`, `tf_dev_groundweapon_ofs "x y z"`, `tf_dev_groundweapon_ang "p y r"`: override one weapon's row live (Source `Dev`).
- `tf_dev_groundweapon_start <code> [save]`: prints the automatic row (a starting point) and with `save` writes it as the `ground` row.
- `tf_dev_groundweapon_print [save]`: prints the effective row of the current id and with `save` writes it (then `tf_weapondata_reload`); copy the
  file to `content/tactical-force/data/weapons/` to commit.
- Items to look at: `tf_dev_armoury <item> [count] [distance]` (P12e; items 0, 2, 7, 9, 10, 11, 20, 21, 25, 29) and `drop` (G).

### 5.5 Server: `server/weapons.h`, `server/weapons.cpp`, the weapon files, the armoury

- **The 11 weapon files** (`server/weapons/weapon_*.cpp`): `Spawn`: `SET_MODEL( edict(), <W>_P_MODEL )` (the dev primary: `HKUSP_P_MODEL`);
  `Precache`: delete the `PRECACHE_MODEL( TF_WEAPON_MODEL( <W>_CODE, "w" ))` line (the `<W>_P_MODEL` line is already there).
- **`CBasePlayerItem::GetWorldModel()`** (`weapons.h:113`): returns `PlayerWeaponModel()` when non-null, else `m_iszWorldModel` (the dev primary,
  whose context has no `PlayerWeaponModel`, and any non-TF item). This makes `<W>_P_MODEL` the single source for the box even for an item restored
  from an old save. `m_iszWorldModel` and its save field stay (old saves load).
- **Tagging** (one helper, `void CBasePlayerItem::TF_SetGroundTag( bool on )`: `pev->iuser2 = on ? tf_ground_weapon::MakeTag( iWeaponID()) : 0`):
  on in `FallInit` (a map-placed or respawned weapon), off in `AttachToPlayer` and in `CWeaponBox::PackWeapon` (the packed weapon is hidden).
- **`CWeaponBox::SetModelOfContents`:** after `SET_MODEL( first weapon's GetWorldModel())`, `pev->iuser2 = MakeTag( that weapon's iWeaponID())`.
  Called on every drop and after a partial take, so the tag always follows the shown weapon. Log (`developer 2`):
  `TFGROUND box=<ent> weapon=<id> model=<index> <path> tag=<hex>`.
- **`armoury_entity`:** `tf_armoury::ItemMap` loses `worldModel`; new pure `const char *tf_armoury::ModelFor( const ItemMap &m )` returns the
  registry row's `playerModel` (`FindByClassname( m.classname )`), so the armoury has no path of its own. `Precache` and `Spawn` use it;
  `Spawn` sets `pev->iuser2 = MakeTag( entry->weaponId )`. Log `TFGROUND armoury=<ent> item=<n> weapon=<id> model=<index> <path>`.
- Sizes are unchanged: `UTIL_SetSize` after each `SET_MODEL` overrides the engine's size from the p_ sequence box (box: point; armoury:
  ±16 × 0..16), so landing, touch and the P13o push see exactly what they see today.

## 6. Files to create / change

Fork `game/primext` (branch `tf/p13p-p-model-as-world-model`):

- new `game_shared/weapons/tf_ground_weapon.{h,cpp}` (5.1)
- new `client/tf_ground_weapon_draw.{h,cpp}`, `client/tf_ground_fit.{h,cpp}` (5.3, 5.4); add both `.cpp` to the explicit list in
  `client/CMakeLists.txt` beside `"tf_back_weapon_draw.cpp"` (line 37; `game_shared/weapons/*.cpp` is globbed)
- `client/render/gl_studio_draw.cpp` (the two hooks), `client/entity.cpp` (`TF_GroundWeapon_Prepare` in `HUD_AddEntity`),
  `client/cdll_int.cpp` (`TF_GroundWeapon_VidInit` beside `TF_BackWeapon_VidInit`, line 178; `TF_GroundWeapon_Init` beside `TF_BackWeapon_Init`, line 196)
- `client/tf_weapon_data.{h,cpp}` (5.2)
- `server/weapons.h`, `server/weapons.cpp` (5.5), `server/weapons/weapon_{hkusp,coltpython,awp,m3,famasg2,auga2,ar10,mp7,p90,dragunov,tf_devprimary}.cpp`
- `game_shared/weapons/tf_armoury.{h,cpp}`, `server/entities/armoury_entity.cpp`
- `client/tf_weapons_selftest.cpp` (7)
- `TACTICAL_FORCE.md`: a "p_ model on the ground (P13p)" section; the P11c asset line, the P11d "Boxes", the P12e "shows the weapon's `w_` model"
  and the P13j "the `w_` stays the floor and armoury model" sentences updated.

hl (branch `features/p13p-p-model-as-world-model`):

- new `content/tactical-force/data/weapons/weapon_hkusp.json`, `weapon_coltpython.json` (ground row only)
- the 9 existing files `weapon_{awp,m3,famasg2,auga2,ar10,mp7,p90,dragunov,tf_devprimary}.json`: add the `ground` row (backWeapon rows unchanged,
  bit for bit: `TestWeaponDataFiles`)
- `CLAUDE.md` and the three agent wiring blocks (section 9, after approval), the `game/primext` gitlink, `implementation-plan.md`, `evidence/`
- not changed: `scripts\import-dev-assets.bat` (Q4), the FGD (no new weapon; it has no model preview), `delta.lst`

## 7. Tests

### 7.1 Self-tests (`client/tf_weapons_selftest.cpp`; new functions called after the P13o test)

| Test | Cases |
|---|---|
| `TestGroundTag` | `MakeTag` for 0, 1, 31, 32, −1 (0 and out of range give 0); `IsTag` / `TagWeaponId` round trip for 1..31; 0 and `kTagBit` alone are not tags; the largest tag fits `kMinIuser2Bits`; `delta.lst` `entity_state_t` `iuser2` is unsigned and at least `kMinIuser2Bits` wide (the P13n `tf_net_models` reader; SKIP when not readable). |
| `TestGroundDecide` | every branch of `Decide`: no tag, tag + non-studio, tag + dev, tag + own row, tag + no row (Auto); `SourceName` for each value and out of range. |
| `TestGroundRows` | `SetLoadedRows` / `HasOwnRow` / `RowFor`: replaces the table, ignores ids 0 and 32, `nullptr` for a missing id. |
| `TestGroundParse` | `ParseGround`: valid with ground; valid without ground (`hasGround` false); a file with only `version`, `class`, `ground` (pistol); class mismatch; not JSON; ground not an object; origin with 2 numbers, a string, NaN or 201; angles 361; newer version (ok, flagged). |
| `TestGroundFit` | `RowFromAxes` on synthetic boxes: a 40 × 2 × 8 box at (0, −40, 55) along y comes out centred (|x|, |y| of the placed centre < 0.01), lowest z = gap, long extent along y, thin extent along z; the same box along x; muzzle at +y for a muzzle at either end; `hasMuzzle` false is deterministic. |
| `TestGroundModelSingleSource` | every armoury item's `ModelFor` equals its registry row's `playerModel` (= `models/weapons/<code>/p_<code>.mdl`); no `ModelFor` contains `/w_`; every registry row has a `playerModel`. |
| `TestGroundDataFiles` | `LoadAllGround` on the installed files: 0 problems; every registry weapon (10) and, in dev builds, the dev primary has its own row; a missing file warns ("lies on the ground with the automatic row") and leaves no row; a bad reload keeps the previous row. |
| `TestGroundPrecache` (in a map) | the client's model list (`IEngineStudio.GetModelByIndex` 1..4095 until empty) contains every registry `playerModel` and **no** `models/weapons/*/w_*.mdl`; SKIP outside a map. |
| `TestGroundPlacedMeshes` (in a map, the P13j pattern) | for each registry weapon: its p_ posed in sequence 0, placed by its file row: centre within 4 u of the origin in x and y, lowest point between −1.0 and +1.0 u, highest point at most 12 u. A loose sanity net only (rows are judged on screenshots); SKIP outside a map. |

### 7.2 In-game checks (evidence under `evidence/`)

1. SP `fy_dust_c11`, `developer 2`, `tf_groundweapon_debug 1`: the 8 kept armouries (MP7, P90, AWP, M3) and `tf_dev_armoury` 7, 9, 20, 21, 25, 29:
   one screenshot per weapon from standing height and one close side view: on its side, on the floor, not floating, not sunk. `TFGROUND` server
   and client lines show the same model index and weapon id.
2. Drop each of the 10 (G) and with `give` swaps: same look; the box lands and is picked up as before; MP death drop of a primary and a secondary.
3. P13o (merged): shoot a dropped p_ weapon and an armoury: pushed, sparks at the visible gun.
4. Listen server with a second client (`+maxplayers 4`): the second client sees the same guns on the floor (screenshot pair).
5. A client without one `ground` row (rename a file): one warning, the gun lies down with the automatic row.
6. `gl_renderer 0`: note the raw pose (accepted, Q9).
7. No `Host_Error`; `tf_weapons_selftest` all passed; clean x64 build.

### 7.3 Existing tests that must change (BLOCKED: needs the human's confirmation)

| Test (`client/tf_weapons_selftest.cpp`) | Check today | Change |
|---|---|---|
| `TestBoxFate` (line ~747) | "every registry weapon has a world model path" via `TF_WEAPON_MODEL( <W>_CODE, "w" )` per weapon | every registry row has a non-empty `playerModel` (what `GetWorldModel` now returns) |
| `TestFamasG2` (line 843) | armoury `Find( 20 )->worldModel == TF_WEAPON_MODEL( FAMASG2_CODE, "w" )` | `ModelFor( *Find( 20 )) == FAMASG2_P_MODEL` |
| `TestAugA2` (907) | `Find( 7 )->worldModel` = AUG `w_` | `ModelFor` = `AUGA2_P_MODEL` |
| `TestAR10` (983) | `Find( 21 )->worldModel` = AR-10 `w_` | `ModelFor` = `AR10_P_MODEL` |
| `TestMP7` (1070) | `Find( 0 )->worldModel` = MP7 `w_` | `ModelFor` = `MP7_P_MODEL` |
| `TestP90` (1150) | `Find( 2 )->worldModel` = P90 `w_` | `ModelFor` = `P90_P_MODEL` |
| `TestDragunov` (1236) | `Find( 9 )->worldModel` = Dragunov `w_` | `ModelFor` = `DRAGUNOV_P_MODEL` |
| `TestArmoury` (1937-1938) | AWP, M3, USP, Colt `worldModel` = their `w_` | `ModelFor` = their `<W>_P_MODEL` |

Unchanged on purpose: the path-macro checks that expand `TF_WEAPON_MODEL( code, "w" )` (lines 232-236, 526-530, 568-575, 785, 867, 937,
1012, 1093, 1177) only test the string macro and still pass; the follow-up (Q4) removes them with the files. The P13l (`TestWeaponDataParse`,
`TestWeaponDataFiles`), P13m and P13o tests are unchanged.

## 8. Risks

- **R1 Rows by eye.** Ten rows must be tuned on screenshots (the back-weapon effort, but simpler: a flat floor, no animation). The automatic row
  should already be close; the human judges.
- **R2 Thin-axis sign.** Principal axes do not tell the gun's left side from its right: the automatic row may show the left side up. Fixed in the row
  (roll 180) when the screenshot shows it.
- **R3 Cull box.** If hook 2 is missed, a floor gun vanishes when its hand-pose box (50 u above) leaves the view. `TestGroundPlacedMeshes` and the
  screenshot looking down at a gun at the edge of the view catch it.
- **R4 iuser2 on items.** A future PrimeXT or TF change that writes `pev->iuser2` on an item would clash; `MakeTag` / `IsTag` are the only writers
  and readers, and `TestGroundTag` pins the delta width.
- **R5 Old saves** keep `w_` boxes (Q10).
- **R6 Third-party servers / clients.** A client without P13p sees a server's p_ item in the raw hand pose; both DLLs ship together (as P13m).
- **R7 Order with P13o.** P13p rebases on P13o; the only shared files are append points (tests, `TACTICAL_FORCE.md`) and different members of
  `weapons.h` / `armoury_entity`.

## 9. Convention change (proposed text; applied in the hl PR after the human approves, Q7)

`CLAUDE.md`, the asset line: `models in models/weapons/<code>/{v,p}_<code>.mdl` (P13p: **a weapon has no `w_` model**; its p_ model is also its
world model). New bullet (and the same in the three agent wiring blocks):

> **New weapon -> no `w_` model, add a ground row:** a weapon ships a v_ and a p_ model only. Its p_ model (`<W>_P_MODEL`) is also what it shows
> lying in the world (its `Spawn`, the weaponbox and the armoury use it; no `PRECACHE_MODEL` of a `w_`). Every new weapon (pistols too) adds a
> `ground` row (origin and angles in the item's frame) to `content/tactical-force/data/weapons/<weapon class>.json`, started with
> `tf_dev_groundweapon_start <code> save` and hand-tuned on screenshots (standing view and close side view) with `tf_dev_groundweapon_id` / `_ofs` /
> `_ang` and `tf_dev_groundweapon_print save`; `TestGroundDataFiles` and `TestGroundModelSingleSource` fail without it.

## 10. Contract summary

Signatures in 5.1 to 5.5. Log tags: `TFGROUND box`, `TFGROUND armoury` (server, `developer 2`), `TFGROUND draw` (client, `tf_groundweapon_debug 1`),
`TFGROUND auto` (once per weapon and model), `TFDATA ground:` (load summary).

## 11. Done when

The self-tests pass (the new ones and the eight changed checks, once confirmed); clean x64 build; the in-game checks of 7.2 are logged with
screenshots of all 10 weapons on the floor (approved by the human); no `Host_Error`; fork PR merged and tagged; the hl PR bumps the gitlink and adds
the data files and the convention text. Follow-up (Q4, separate task): remove the `w_` rows from `scripts\import-dev-assets.bat`, the `"w"` macro
self-test lines and, after confirmation, the `w_` files from the dev installs.
