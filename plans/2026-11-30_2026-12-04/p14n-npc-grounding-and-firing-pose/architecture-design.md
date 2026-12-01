# P14n — NPC grounding (run rate, stairs and slopes, contact shadow) and straight legs while firing: architecture design

- **Task:** P14n (`plans/2026-11-30_2026-12-04/p14n-npc-grounding-and-firing-pose/`). Feature ID: none (suggested F14.14).
  `description.txt` is an architect DRAFT.
- **Depends on:** P14c, P14d, P14e, P14f (as built at `tf-base-79`). Fork branch `tf/p14n-npc-grounding-and-firing-pose` from the latest
  `tf-base-N` when it starts (planned `tf-base-85` after P14m, tag `tf-base-86`). hl branch `features/p14n-npc-grounding-and-firing-pose`.
- **Status:** **awaiting the human's answers (section 0) and approval.** No existing test changes expected.
- **Overlap with P14j** (developer active in `D:\big-projects\hl-p14j` on `client/render/gl_studio_draw.cpp` and `gl_studio_init.cpp`):
  this design **does not change** those files. It relies on code already in `gl_studio_draw.cpp` (the gait layer, lines ~1290-1310 at
  `tf-base-79`) unchanged; if P14j moves that code, the developer re-checks only that it still runs for any entity with a non-zero
  `gaitsequence`.
- **Author:** architect agent, 2026-12-01. No production code. Investigation in the throw-away worktree `D:\big-projects\hl-p14n-inv`
  (detached `main`, its own copy of the P14g test-build dist; the user's dist and game were not touched). Evidence in `evidence/`.

## 0. Questions for the human (defaults proposed)

| # | Question | Default |
|---|---|---|
| Q1 | Which "floating" do you see? The investigation found three causes (section 2.1); a screenshot or the place where it happens would confirm. | Fix all three: run rate (A), stairs / slopes (B), contact shadow (C). |
| Q2 | Run animation: the model's run (`Run_New`) is a sprint authored for 519 u/s; NPCs run at the player's speed (213 u/s with an SMG), so it plays at 0.41x and looks like a slow-motion jump. Accept some foot slide for a natural cadence? | **Yes**: a playback-rate floor, tuned by eye (start at 0.7x), as a type-row constant; a test-build setting to tune it. The walk keeps its rate (2.85x, it looks like a brisk walk). |
| Q3 | Contact shadow under each NPC (a soft dark blob drawn by the client on the floor under it)? | **Yes**, NPCs only (players are out of scope), test-build setting to compare on / off. |
| Q4 | Firing legs: which straight pose under the firing upper body? `idle1` (knees 150-160 deg, the straightest) or `combatidle` (144-152 deg, a slight combat stance, pelvis closer to the firing pose)? | **`idle1`**, chosen from before / after screenshots of both. |
| Q5 | Standing reload (`reload_mp5` / `reload_m40a1` drop to one knee for a moment): keep the straight legs during the reload too? | **Yes** (the upper body reloads, the legs stay). |
| Q6 | The sniper kneels to fire (`crouching_m40a1`, P14d `crouchToFire`). Keep it? | **Keep** (a deliberate P14d style; "legs not straight" is read as the SMG standing pose). |

## 1. Goal

Make the Black Ops NPC look planted (natural run cadence, no visual hang on stair edges and ramps, a contact shadow) and stand on straight
legs while it aims, fires and reloads standing, with no change to its server position, hitbox, aim or damage.

## 2. Findings

### 2.1 Floating (`de_dust2_cz`, test build, 10 patrolling NPCs, 1 790 server samples; `evidence/ground-gap-patrol-10npc.txt`)

- **Standing on flat ground the feet are on the floor**, server and client: origin minus the floor under the centre is 0.0 in 1 760 of 1 790
  samples; foot-level side-on screenshots show the soles on the floor line (`evidence/idle1-back.jpg` and the B session). This repeats P14f.
- **Stairs:** 16 samples with the origin **16 u above the floor under the centre** and the lowest foot **14-20 u** above it, all while
  moving on stairs (for example the stairs at -1172 1096 0 -> -1081 1212 -80). Cause: the NPC is a 32 u box (`MOVETYPE_STEP`); going down
  a step the box rests on the upper step until its back edge clears it, so the body hangs one step high over the lower step for up to 16 u
  of travel, then drops; going up it rises in one jump. Every step of every staircase does this.
- **Slopes:** 11 samples with a 2-6 u gap (ramps; the box corner holds the centre above the slope), including an NPC **standing still 3.8 u
  above a ramp**.
- **Run cadence:** `Run_New` is 18 frames at 55 fps with a 160.6 u stride: authored for **519 u/s**. The NPC runs at 213 u/s, so
  `CNpcHuman::SetActivity` / `MoveExecute` set `framerate = 213 / 519 = 0.41`: each stride takes 0.75 s, a foot rises to 16 u and at some
  frames both feet are off the floor (lowest toe up to 4.5 u). A slow-motion sprint reads as hovering (`evidence/run-0.41x-low-camera.jpg`).
  `Walk_Fixed` is authored for 42 u/s and plays at 2.85x.
- **No contact cue:** NPCs cast no shadow on lightmapped maps (P14f) and are drawn dark; nothing marks where the feet meet the floor.
- **Not a cause:** no client render-origin or interpolation offset on flat ground (the client soles match the server floor in the
  screenshots); the idle, combat-idle and firing sequences keep the feet at the root (lowest toe or foot 0.0-0.3 u above the origin,
  `evidence/blackops-leg-pose-table.txt`).
- Limitation: only `de_dust2_cz` was run during the investigation; the developer's evidence adds `fy_dust_c11`.

### 2.2 Legs while firing (`evidence/blackops-leg-pose-table.txt`, `evidence/firing-sequences-log-excerpt.txt`)

- An SMG NPC aims and fires with **`standing_mp5`** (seq 16; `TFNPC ground ... act=28 seq=16`), a sniper with **`crouching_m40a1`**
  (seq 21, it kneels: P14d `crouchToFire`), and reloads with `reload_mp5` (seq 17).
- `standing_mp5` / `standing_m40a1` (identical legs): left knee 145-153 deg, **right knee 129-135 deg**, pelvis 26.3-27.0 u, a wide bent
  stance; `idle1`: knees 150-160 deg, pelvis 30 u; `combatidle`: 144-152 deg, pelvis 27.3-28.0. `reload_mp5` drops to a kneel mid-way
  (knees down to 45 deg, pelvis 3.9 u). Screenshot: `evidence/standing_mp5-firing-pose-back.jpg` against `evidence/idle1-back.jpg`.
- The model has **no straight-legged firing sequence** (the only other shooting sequences are crouching or `repel_shoot`).
- NPCs **never fire while moving** (every `TFNPC shot` sample has speed 0), so there is no standing-shoot upper body over moving legs.
- `ACT_RANGE_ATTACK1` (28) belongs to the crouching sequences in the model, but TF picks the firing sequence by name from the type row
  (`tf_npc_types.cpp`, `PlayPose`), so the activity table does not choose the crouch.
- **The legs layer already exists in the client renderer:** `gl_studio_draw.cpp` (~1290-1310) plays `curstate.gaitsequence` on the pelvis
  and leg bones (`tf_gait::BuildGaitWeights`, P13h) for **any** entity whose `gaitsequence` is non-zero, with the gait frame from
  `curstate.fuser1`. NPCs never get it because `gaitsequence` is sent only in `entity_state_player_t` (`delta.lst`) and `AddToFullPack`
  copies it only for players (`server/client.cpp` ~1451).

## 3. Database / API / environment

None. Settings (cvars, not environment variables):
- Real-game constants in the type row (`tf_npc_types`): run rate floor, walk rate cap, firing legs sequence, contact shadow size.
- Test-build only (`TF_DEV_TESTS`): `tf_npc_run_rate_min` (float, default = the row value) and `tf_npc_fire_legs` (sequence name, default
  = the row value) to tune by eye; client `tf_npc_ground_snap` (0/1, default 1), `tf_npc_contact_shadow` (0/1, default 1) for before /
  after screenshots; `tf_npc_debug 2` logs `TFNPC pose idx= seq= gait= rate=` and the client logs `TFNPCDRAW idx= gap= offset=`.

## 4. Design

### 4.1 (A) Run cadence (server, `npc_human.cpp`)

`framerate = tf_npc::LocomotionRate( wantedSpeed, groundSpeed, row.runRateMin, row.walkRateMax )`, a pure clamp: the speed ratio, never
below the row's floor for the run (default to be tuned, start 0.7), never above the cap for the walk (default 3.0, today's 2.85 passes).
Used by both `SetActivity` and `MoveExecute` (today's two places). The NPC's speed does not change.

### 4.2 (B) Stairs and slopes (client, draw only)

A client module `tf_npc_ground_draw` adjusts the drawn origin of NPC entities in `HUD_AddEntity` (`client/entity.cpp`, not a renderer file):
- An NPC entity = a studio model under `models/npc/` (pure prefix test; no new network field).
- Trace a point down from `origin + 2` to `origin - 20` against the world (client event API trace). With a hit at `gap` below the origin,
  `0.5 < gap <= 18` (one step) and the entity not moving vertically fast (`|z velocity estimate| < 200 u/s`), the target offset is `-gap`;
  else 0.
- The applied offset moves toward the target at a limited rate (`kSnapRate` 160 u/s) so a stair descent becomes a smooth ramp, and it is
  kept per entity index (reset when the entity changes model or disappears).
- Only `ent->origin` for this frame's drawing changes; the server position, the hitbox, the anti-wallhack (P13q, which does not cull NPCs)
  and shooting are untouched. The weapon the NPC holds is drawn on its hand bone, so it follows.

### 4.3 (C) Contact shadow (client, draw only)

`tf_npc_contact_shadow` draws, from `HUD_DrawTransparentTriangles` (`client/render/tri.cpp`, not a P14j file), one dark translucent quad
(radius about 18 u, alpha about 0.45, soft edge from a small generated or existing round sprite) on the floor under each visible NPC on the
ground (the floor point from 4.2's trace, aligned to the floor normal, lifted 0.5 u). Not drawn for dead NPCs after their death animation
(P14h removes them) or NPCs in the air. Size and alpha by eye.

### 4.4 (D) Straight legs while firing and reloading (server + network + existing renderer)

- `delta.lst`: add `gaitsequence` (`DT_INTEGER`, 8 bits) to `entity_state_t` (the fork's `game_dir`, not the engine). Cost: one bit per
  entity per update when unchanged.
- `AddToFullPack`: copy `ent->v.gaitsequence` for non-players too (it is 0 for every non-NPC entity, so nothing else changes).
- `CNpcHuman`: while the pose is aim, fire or reload **standing** (not the sniper crouch, Q6), set `pev->gaitsequence` to the row's legs
  sequence (`idle1`, Q4) and `pev->fuser1 = 0` (the gait frame: the still first frame); clear both (0) for every other activity.
  `fuser1` is checked first: if anything else already uses it on NPCs, the developer reports it before choosing another field.
- The client renderer then plays the legs and pelvis from `idle1` and the spine, arms and head from `standing_mp5` (the existing P13h
  mask). The pelvis is about 3.5 u higher than in `standing_mp5`, so the drawn gun rises by about that much; the server muzzle (its own
  bone setup) does not. Accepted (tracer origin difference under 4 u), noted in the evidence.

### 4.5 Extensibility

The rate limits and the legs sequence are columns of the NPC type row, so a future NPC model sets its own values; the draw-only grounding
applies to every `models/npc/` model.

## 5. Contract (signatures only)

```cpp
// game_shared/npc/tf_npc_types.h (changed): new columns of the type row
struct NpcType { /* ... */ float runRateMin; float walkRateMax; const char *fireLegs; /* sequence name or nullptr = no legs layer */ };
// game_shared/npc/tf_npc_anim_rate.h (new, pure)
namespace tf_npc { float LocomotionRate( float wantedSpeed, float groundSpeed, bool run, float runRateMin, float walkRateMax ); }
// game_shared/npc/tf_npc_ground_draw.h (new, pure)
namespace tf_npc_ground {
constexpr float kMaxSnap = 18.0f, kSnapRate = 160.0f, kMinGap = 0.5f;
bool IsNpcModel( const char *modelName );                                    // "models/npc/" prefix, case-insensitive
float TargetOffset( float gap, float zSpeed );                               // -gap inside (kMinGap, kMaxSnap] and |zSpeed| < 200, else 0
float StepOffset( float current, float target, float dt );                   // moves at kSnapRate, never past target
}
// client/tf_npc_ground_draw.cpp (new): void TF_NpcGroundDraw_Apply( int type, cl_entity_t *ent, const char *modelname );  // from HUD_AddEntity
// client/tf_npc_contact_shadow.cpp (new): void TF_NpcContactShadow_Draw( void );                                         // from HUD_DrawTransparentTriangles
// server/npc/npc_human.{h,cpp} (changed): void ApplyFireLegs( bool on );   // gaitsequence + fuser1
```

## 6. Files to create / change

Fork:
- New `game_shared/npc/tf_npc_anim_rate.h`, `game_shared/npc/tf_npc_ground_draw.h`, `client/tf_npc_ground_draw.cpp`,
  `client/tf_npc_contact_shadow.cpp`.
- Change `game_shared/npc/tf_npc_types.{h,cpp}` (columns and the Black Ops values), `server/npc/npc_human.{h,cpp}` (rate, legs layer,
  debug line), `server/client.cpp` (`AddToFullPack` copy), `game_dir/delta.lst` (`entity_state_t.gaitsequence`), `client/entity.cpp`
  (one call), `client/render/tri.cpp` (one call), `server/npc/tf_npc_spawner.cpp` (test-build settings), `client/tf_npc_selftest.cpp`,
  CMake lists, `TACTICAL_FORCE.md` (NPC section).
- Not changed: `client/render/gl_studio_draw.cpp`, `gl_studio_init.cpp` (P14j), the engine.

hl: gitlink, plan, evidence (screenshots at most 1200 px wide).

## 7. Tests

### 7.1 Self-tests (test build, `tf_npc_selftest`)

| Function | Covers |
|---|---|
| `TestNpcLocomotionRate` | run below the floor -> the floor; run above it -> the ratio; walk above the cap -> the cap; ground speed 0 or negative -> 1; NaN inputs -> 1. |
| `TestNpcGroundDraw` | `IsNpcModel` (prefix, case, null, other folders); `TargetOffset` at gap 0, 0.4, 0.6, 16, 18, 18.1, with a fast z speed; `StepOffset` reaches the target, never overshoots, both directions. |
| `TestNpcTypeAnimColumns` | the Black Ops row: `fireLegs` names a sequence of the installed model (SKIP when not installed), `runRateMin` in (0, 1], `walkRateMax` >= 1. |
| `TestNpcFireLegsState` | the pure pose -> legs rule: aim / fire / reload standing -> the legs sequence; crouch fire -> none; walk, run, idle, death -> none. |

### 7.2 In-game checks (test build, own worktree dist; before / after pairs for the human)

On `de_dust2_cz` and `fy_dust_c11`, side-on at foot level and at eye level: standing, walking, running (several frames), going down and up
the stairs at -1172 1096 (`de_dust2_cz`) and standing on a ramp, an SMG NPC firing and reloading, a sniper firing (kneeling, Q6); with
`tf_npc_ground_snap` / `tf_npc_contact_shadow` 0 and 1. Logs: `TFNPC pose`, `TFNPCDRAW`. Listen server with a second client (the legs layer
and the grounding seen by both). Real-build smoke run. No `Host_Error`.

## 8. Developer handoff

P14f section 8 rules apply. Do not edit `gl_studio_draw.cpp` / `gl_studio_init.cpp` while P14j is open; if the legs layer needs a renderer
change after all, stop and report.

## 9. Risks

- The draw offset can put the rear foot into the upper step while descending (no foot IK); judged by eye, `kSnapRate` and `kMaxSnap` tuned.
- The contact shadow may show through thin floors or on steep slopes; it is aligned to the floor normal and skipped above 45 deg.
- The legs layer lifts the drawn gun by about 3.5 u relative to the server muzzle.

## 10. Done when

The human answered section 0 and approved the before / after screenshots; self-tests pass; clean x64 builds of both kinds; the runs of 7.2
logged; no `Host_Error`; fork PR merged and tagged; the hl PR bumps the gitlink.
