# P13e — Primary weapon on the player's back (CS:S style): architecture design

- **Task:** P13e (`plans/2026-11-30_2026-12-04/p13e-back-weapon/`), item 4 of the human's 2026-11-30 request.
- **Feature ID:** none (no product-owner pass). Suggested F13.5. `description.txt` is a DRAFT.
- **Depends on:** P12z (`tf-base-51`, every player draws `terror.mdl`), P11d (slot rules), and **P13d** (`tf-base-54`) for the
  placement rows of the three new primaries. The code does not depend on P13b-P13d, so development can run in parallel and
  rebase last. Lands as `tf-base-55`.
- **Status:** **ready** — every open question in §10 (OQ-B1..B4, at the recommended defaults) and the CLAUDE.md convention of §3.5 were approved by the human on 2026-11-30 ("approves", relayed by the coordinator). See §13. No existing test changes.
- **Author:** architect agent, 2026-11-30. No production code. Engine submodule untouched: everything below is game code
  (`game/primext`) plus the mod's `game_dir/delta.lst`, which the build copies into the mod folder (`scripts\build-game.bat:42`).

## 1. Goal

While a player carries a Primary-slot weapon that is not the active weapon, draw that weapon's `w_` model on the player's back,
following the player animation. Every client sees it, in single-player and multiplayer, with no engine change.

## 2. Findings

- **The anchor bone exists.** `terror.mdl` (the P12z player model, 33 bones) has bone 32 **`Bomb`**, whose parent is bone 4
  `Bip01 Spine2`. CS hangs the C4 backpack there (`terror.mdl` body 1). It moves with the spine in every sequence (crouch, run,
  jump, aim blends). The fallbacks are `Bip01 Spine2`, then `Bip01 Spine` (which `models/player.mdl`, the P12z fallback model, has).
- **PrimeXT already renders attached studio entities.** `client/render/gl_studio_draw.cpp:2383-2418`: an entity with
  `curstate.movetype == MOVETYPE_FOLLOW` and `curstate.aiment = parent` takes its bones from the **parent's cached bone array**
  (`m_ModelInstances[parent->modelhandle].m_pbones`) through `StudioMergeBones`. A `w_` model's single bone never matches a
  player bone name, so a plain merge would leave it at the player's feet. A small, contained hook in that branch is needed (D4).
- **Client-created entities get their own renderer instance.** `StudioSetupInstance` (`gl_studio_init.cpp:267-283`) allocates a
  `ModelInstance_t` on first draw and keeps it in `cl_entity_t::modelhandle`, so a **persistent** `cl_entity_t` per player slot
  keeps its instance, lighting cache and bones. `HUD_CreateEntities` (`client/entity.cpp:267`) is the existing place to add
  entities per frame. It already adds the delayed shells and the local player.
- **First-person rule.** The body of the local player is not drawn in the normal pass in first person
  (`gl_studio_init.cpp:186`, `RP_NORMALPASS() && RP_LOCALCLIENT && !RP_THIRDPERSON`), but is drawn in other passes (shadows,
  mirrors). The back weapon must follow exactly the same rule so it never floats in the first-person view yet casts its shadow.
- **Network room.** The player delta (`game_dir/delta.lst` `entity_state_player_t`, lines 154-221) does not send `iuser4`.
  `AddToFullPack` copies `ent->v.iuser4` into the state (`server/client.cpp:1321`), and no server or client code uses
  `iuser4` on players (grep 2026-11-30). Weapon ids are below 32 (`m_iId` is 5 bits).
- **The `p_` weaponmodel path** (`gl_studio_draw.cpp:2437-2530`, `m_pwpnbones` and `m_glweaponbones`) is wired into the mesh and
  GLSL bone selection by comparing the model with `curstate.weaponmodel`. Adding a second "back" slot there would touch every one
  of those places, so that option was rejected (§3 alternatives).

## 3. Design

### 3.1 Alternatives considered

| Option | Verdict |
|---|---|
| **A. Server entity per player** (`MOVETYPE_FOLLOW`, `aiment` = player, w_ model) | Rejected. It costs an edict and a full entity delta per player. The server copies only the player's origin and angles (not the spine bone), so the model would not follow crouch or lean without the same client hook anyway. |
| **B. A second weapon-model slot in the player's `ModelInstance_t`** | Rejected. It is invasive: a third case in every place that picks `m_pwpnbones` / `m_glweaponbones` (mesh lists, GLSL arrays, shadows, decals). |
| **C. Client entity + follow hook (chosen)** | The server sends one 5-bit id per player. The client keeps one persistent `cl_entity_t` per player slot, adds it as a follow entity, and the renderer's follow branch computes its root transform from the parent's `Bomb` bone and a per-weapon placement. It uses the renderer's normal paths for lighting, shadows and culling. |

### 3.2 Which weapon is shown (pure rule, both DLLs)

`tf_back_weapon::Decide( const Input &in )` returns the weapon id to show (0 = none):

- 0 if the player is dead, is observing or spectating, or `EF_NODRAW` is set.
- 0 if the player holds no weapon whose `ItemInfo::iSlot` is the Primary slot (`tf_loadout` slot 0, HUD key 1). P11d's slot
  rule allows at most one primary.
- 0 if that primary **is** the active item (`m_pActiveItem`). During a switch HL changes `m_pActiveItem` at once (holster, then
  deploy), so the back model appears the moment the pistol comes out, and goes the moment the primary is selected.
- Otherwise the primary's `m_iId`.

Counted as primary: every weapon with HUD slot 1 (AWP, M3, FAMAS G2, AUG A2, AR-10, MP7, P90, Dragunov, and the dev primary).
Pistols are never shown (OQ-B1).

### 3.3 Server

- `CBasePlayer::TF_BackWeaponId() const` fills the `Input` and calls `Decide`.
- `AddToFullPack` (`server/client.cpp`), for `player != 0`, sets `state->iuser4 = pPlayer->TF_BackWeaponId()` after the existing
  copy (so `pev->iuser4` is never written).
- `game_dir/delta.lst`, `entity_state_player_t`: append `DEFINE_DELTA( iuser4, DT_INTEGER, 5, 1.0 ),` (5 bits; only sent when it
  changes).
- `developer 2`: `TFBACK player=<n> id=<old>-><new>` once per change (kept in a per-player `m_iTfBackWeaponLogged`, not saved).
- Single-player: the same path (the FWGS listen/local server sends the player entity to its own client).

### 3.4 Client

- New `client/tf_back_weapon_draw.{h,cpp}`:
  - `static cl_entity_t g_backEnts[MAX_CLIENTS + 1]`, plus each slot's last model and weapon id.
  - `TF_BackWeapon_CreateEntities()`, called from `HUD_CreateEntities` before the local-player line. For each player index
    1..maxclients: the player entity is in this frame's packet (`curstate.messagenum` equals the local player's), it is
    `player`, `curstate.iuser4 != 0`, the cvar `tf_backweapon` is not 0, and the model resolves (below). Then fill the slot:
    `model`, `curstate.modelindex`, `movetype = MOVETYPE_FOLLOW`, `aiment = player index`, origin and angles = the player's
    (used only for culling and lighting), and render mode, amount, fx and colour copied from the player. Mark it as a back
    entity (`tf_back_weapon::kRenderTag` in `curstate.iuser4`, read only by the hook), then call
    `gEngfuncs.CL_CreateVisibleEntity( ET_NORMAL, &g_backEnts[i] )`.
  - Model resolve: `tf_weapon_registry::FindById( id )` gives the code. `TF_WEAPON_MODEL( code, "w" )` is loaded once with
    `gEngfuncs.CL_LoadModel` and cached per id. The server precached it (every weapon precaches its w_). A miss logs
    `TFBACK missing model <path>` once and draws nothing.
  - A map change or `VidInit` clears the cache and the slots (`modelhandle` reset to `INVALID_HANDLE`).
- **Renderer hook** (`gl_studio_draw.cpp`, the follow branch at line 2383):
  - If `tf_back_weapon::IsBackEntity( RI->currententity )`, then instead of `StudioMergeBones`:
    - Skip (return, no "missed parent" error) if the parent has no instance, or its instance was not set up this frame
      (`cached_frame != tr.realframecount`).
    - Skip if `RP_NORMALPASS() && RP_LOCALCLIENT( parent ) && !RP_THIRDPERSON` (§2 first-person rule).
    - Anchor = the parent's bone matrix for the first bone found among `Bomb`, `Bip01 Spine2`, `Bip01 Spine`. Its index is
      looked up by name once per parent model and cached. With no bone found, skip and log once.
    - Root = anchor × `Placement( id )` (translation, then angles in the bone's frame).
    - Run the model's own bone setup with `m_protationmatrix = root`, then the existing GLSL-array copy.
  - The hook is about 30 lines inside one `if`. Nothing else in the renderer changes.

### 3.5 Placement data (`game_shared/weapons/tf_back_weapon.{h,cpp}`, pure)

`struct Placement { int weaponId; float origin[3]; float angles[3]; };` holds one default row plus one row per primary. Values are
in the anchor bone's space. They are tuned in game by the developer on `terror.mdl`: diagonal across the back, muzzle up over the
left shoulder as in CS:S, and not intersecting the body when crouched or running. `PlacementFor( id )` returns the row, or the
default.

Convention for every future primary weapon (to add to CLAUDE.md once the human approves): **a new Primary-slot weapon adds a
`tf_back_weapon` placement row** (a self-test enforces it).

Dev tuning (`TF_DEV_TESTS` only): client cvars `tf_dev_backweapon_ofs "x y z"` and `tf_dev_backweapon_ang "p y r"` override the
row of the weapon currently on the local player's back. `tf_dev_backweapon_print` prints the row as C++ for pasting.

### 3.6 Cvars

| Cvar | Side | Default | Archived | Meaning |
|---|---|---|---|---|
| `tf_backweapon` | client | 1 | yes | 0 hides every back weapon on this client only (OQ-B3) |
| `tf_backweapon_debug` | client | 0 | no | 1 prints `TFBACK draw ent=<n> id=<id> bone=<name>` on changes |

Out-of-range values clamp to 0 or 1; a non-numeric value counts as the default.

## 4. Database changes

None.

## 5. API changes

None (no HTTP API). Network contract: `entity_state_t::iuser4` on **player** entities = the back weapon id (0..31, 5 bits,
`delta.lst`). It is not used for any other entity type, and no other player meaning is allowed.

## 6. Environment variables

None (no new import-script variables; the w_ models are already installed by each weapon's block).

## 7. Files to create / change

Fork (`tf/p13e-back-weapon` from `tf-base-54`):
- New `game_shared/weapons/tf_back_weapon.{h,cpp}` (rule and placement table).
- New `client/tf_back_weapon_draw.{h,cpp}` (entities, model cache, cvars).
- Change `client/entity.cpp` (`HUD_CreateEntities` call), `client/render/gl_studio_draw.cpp` (hook), `client/render/gl_studio.h`
  (if a bone-name cache member is needed), `server/client.cpp` (`AddToFullPack`), `server/player.{h,cpp}` (`TF_BackWeaponId`, log
  latch), `game_dir/delta.lst`, CMake lists, `TACTICAL_FORCE.md` ("Back weapon (P13e)").
- Self-tests: `client/tf_weapons_selftest.cpp` `TestBackWeapon`; `client/tf_player_anim_selftest.cpp` `TestBackAnchor` (needs the
  model).

hl (`features/p13e-back-weapon`): gitlink `tf-base-55`, plus the CLAUDE.md convention line (only after the human approves) and
evidence.

## 8. Tests to define

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestBackWeapon` | `Decide`: dead, observer, spectator, no-draw give 0; no primary gives 0; primary active gives 0; pistol active with a primary gives its id; no active item with a primary gives its id; an id ≥ 32 is refused (0). `PlacementFor` returns the row or the default; **every registry row whose class is not Pistol has its own placement row** (future-weapon guard); every value is finite; `kRenderTag` cannot collide with a weapon id |
| `client/tf_player_anim_selftest.cpp` | `TestBackAnchor` | `terror.mdl` has `Bomb` with parent `Bip01 Spine2`; the lookup returns 32; the fallback chain on a header without `Bomb` (SKIP when the model is missing) |

Smoke (screenshots plus logs under `evidence/`):
- SP, third person (`thirdperson`): holding the USP with an AWP shows it on the back; crouch, run and jump keep it on the
  spine; switch to the AWP and it goes; G-drop the AWP while holding the USP and it goes; pick it up and it comes back; one
  screenshot per primary weapon (placement review for the human).
- First person: nothing floats in view, and the shadow (if shadows are on) includes it.
- Listen server, second client: client B sees A's back weapon change within one update (`TFBACK` log on the server, B's
  `tf_backweapon_debug 1`); A dies and it goes; spectator B sees it; out of PVS and back in, it is correct.
- `tf_backweapon 0` hides it on that client only.
- Missing w_ file (rename one in the dev install): one `TFBACK missing model` line, no error.
- No `Host_Error`, no "FollowEntity ... missed parent" lines.

### 8.1 Existing tests that must change

None.

## 9. Risks

- **R-1** Some third-party w_ models are p_-type (the Dragunov's, P13d R-1) or have an offset origin. The placement row absorbs
  it, and the screenshots in §8 are the review.
- **R-2** Render order: if a parent player is drawn after its back entity in some pass, its bones are from the previous frame. The
  skip rule (`cached_frame`) avoids stale or missing bones at the cost of one hidden frame. Players come from the packet entities,
  which are added before `HUD_CreateEntities`, so this should not happen.
- **R-3** `gl_renderer 0` (the engine renderer, a debug fallback) does not run the PrimeXT hook, so nothing is drawn there (the same
  known limit as P11g).

## 10. Open questions (recommended default in bold)

- **OQ-B1 — Which weapons.** **The Primary slot (HUD slot 1) only.** CS:S also shows the pistol in a thigh holster; that would be a
  follow-up task (a second id and the `Bip01 R Thigh` anchor).
- **OQ-B2 — Model.** **The w_ model (as the human asked).**
- **OQ-B3 — Toggle.** **A client cvar `tf_backweapon` (default on)**; or always on with no setting.
- **OQ-B4 — Local player.** **Visible to yourself in third person and in shadows, never in the first-person view.**

## 11. Contract (signatures only)

```cpp
// game_shared/weapons/tf_back_weapon.h
namespace tf_back_weapon {
constexpr int kMaxId = 31;               // 5 bits in delta.lst
constexpr int kRenderTag = 0x40000000;   // client-only mark in curstate.iuser4 of the back entity (never networked)
struct Input { bool alive; bool observer; bool noDraw; int primaryId /*0 = none*/; int activeId /*0 = none*/; };
int Decide( const Input &in );           // 0 = nothing on the back
struct Placement { int weaponId; float origin[3]; float angles[3]; };
const Placement &PlacementFor( int weaponId );   // the row, or the default row (weaponId 0)
int PlacementCount();  const Placement &PlacementAt( int i );
extern const char *const kAnchorBones[3];        // "Bomb", "Bip01 Spine2", "Bip01 Spine"
}
// server/player.h
int CBasePlayer::TF_BackWeaponId() const;
// client/tf_back_weapon_draw.h
void TF_BackWeapon_Init();            // cvars
void TF_BackWeapon_VidInit();         // clear slots and cache
void TF_BackWeapon_CreateEntities();  // from HUD_CreateEntities
bool TF_BackWeapon_IsBackEntity( const cl_entity_t *e );
bool TF_BackWeapon_RootTransform( const cl_entity_t *e, const cl_entity_t *parent, const matrix3x4 parentBones[], const model_t *parentModel, matrix3x4 &out );  // false = skip
```

## 12. Done when

`TestBackWeapon` and `TestBackAnchor` pass and the clean x64 build passes. The SP and listen-server smoke runs are logged with one
screenshot per primary weapon, and the human approves the placement. There is no `Host_Error` and no engine change. The fork is
merged as `tf-base-55` and the hl PR is merged. `TACTICAL_FORCE.md` is updated, and the CLAUDE.md convention line is added if
approved.

## 13. Resolutions (human, 2026-11-30, "approves", relayed by the coordinator)

Every §10 question is **resolved at the recommended default**.

- OQ-B1: the Primary slot (HUD slot 1) only; no pistol holster.
- OQ-B2: the `w_` model.
- OQ-B3: client cvar `tf_backweapon`, archived, default 1.
- OQ-B4: your own back weapon is visible only in third person and in shadows, never in the first-person view.
- The convention of §3.5 is approved: "a new Primary-slot weapon adds a `tf_back_weapon` placement row", enforced by `TestBackWeapon`.
  **The developer adds it in the P13e hl PR** to `CLAUDE.md` (Conventions) and to the identical "Project wiring — hl" block of the
  three agent files under `.claude/agents/`; the architect does not edit them.
