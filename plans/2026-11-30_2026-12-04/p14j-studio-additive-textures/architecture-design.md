# P14j — the PrimeXT studio renderer draws additive (and masked) embedded textures as GoldSrc does: architecture design

- **Task:** P14j (`plans/2026-11-30_2026-12-04/p14j-studio-additive-textures/`). Feature ID: none (suggested F14.10). `description.txt` is
  an architect DRAFT (approved as a process by the human on 2026-12-01).
- **Depends on:** P14c (the Black Ops model), P14e (test build). Fork branch `tf/p14j-studio-additive-textures` from `tf-base-81` (P14i),
  tag `tf-base-82`. hl branch `features/p14j-studio-additive-textures`.
- **Status:** **APPROVED by the human on 2026-12-01, READY for the developer** (Q1 and Q2 answered; Q2 at the default: masked textures too). No existing test changes.
- **Author:** architect agent, 2026-12-01. No production code. Sources: fork `tf-base-79`: `client/render/gl_studio_draw.cpp`
  (`AddMeshToDrawList` ~2288-2390, `ShaderSceneForward` ~3235-3380, the diffuse-factor uniform ~3937, `RenderTransMesh` ~4128-4165),
  `client/render/gl_studio_init.cpp` (`LoadStudioMaterials` ~510-590), `game_dir/glsl/forward/scene_studio_fp.glsl`; upstream
  `SNMetamorph/PrimeXT` master `client/render/gl_studio_draw.cpp` (fetched 2026-12-01: the same logic, so there is no fix to backport);
  `blackops.mdl` texture and body-part tables read with a header parser.

## 0. Questions

| # | Question | Answer / default |
|---|---|---|
| Q1 | Fix only the laser, or every model? | **[human 2026-12-01, default] Every model**, GoldSrc look (black adds nothing, bright adds light), judged on screenshots. It also makes the head 02 glass and the head 03 night-vision lens see-through. |
| Q2 | Embedded **masked** textures have the same gap (drawn opaque, no alpha test). Fix them in the same task? No installed TF model has one, so the evidence is the self-test plus a screenshot only if a model with one is found. | **Yes**, same task (it is the same two lines of the material setup). |

## 1. Goal

In the PrimeXT renderer, a studio mesh whose embedded texture is flagged additive is drawn in the translucent pass with additive
blending, and an embedded masked texture is alpha-tested, as the Half-Life renderer and model viewer do; the engine is not touched.

## 2. Findings

- `blackops.mdl` additive textures (flags): `Laser_beam`, `Laserfront` (fullbright + additive; body part `heads`, sub-model
  `massn_head01`); `Glass2` (fullbright + additive) and `GlassEfect_Chrome` (flat + chrome + additive) on `massn_head02.2`; `lens`, `dot2`,
  `nvg_beam` (fullbright + additive) on `massn_head03`; `Lente_Chrome` (flat + chrome + additive); `reflection` (chrome + additive) on the
  M40A1 sub-model, which TF never shows (bare hands). The NPC picks a random head (P14c), so about one NPC in three shows the laser.
- No other model on the dev install (`models/**/*.mdl`, 2026-12-01) has an additive or masked texture: the change affects only the NPC
  today, and any future model that uses the flags.
- PrimeXT (`gl_studio_draw.cpp`): `transparent = ( additive || masked ) && STUDIO_NF_HAS_ALPHA && !alphaToCoverage`; a non-transparent mesh
  of an opaque entity goes to `solid_meshes`. `ShaderSceneForward` adds the `ALPHA_BLENDING` directive only under the same condition.
  `RenderTransMesh` blends `GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA` (or `GL_ONE, GL_ONE` for a `kRenderGlow` entity) with depth writes on.
- `LoadStudioMaterials` (`gl_studio_init.cpp` ~560-575) sets `STUDIO_NF_HAS_ALPHA` only inside `if( IMAGE_EXISTS( diffuse ))`, i.e. only for
  an external HQ texture (`textures/<model>/<texture>`). An embedded 8-bit texture takes the `else` path and never gets it. So an embedded
  additive texture is drawn opaque, and an embedded masked texture is drawn without its alpha test.
- The diffuse-factor uniform already sets `a = 0.65` for additive materials (a "FIXME" from upstream), which is only seen in the alpha-blend
  path.
- `gl_renderer 0` uses the engine's own studio renderer, which already handles both flags; it is out of scope.

## 3. Database / API / environment

None. No new setting (a debug cvar is not needed: the self-test covers the rule and screenshots judge the look).

## 4. Design

1. **Pure draw-class rule** (`client/render/tf_studio_blend.h`, new, header-only, no GL): from the material flags and "the texture has an
   alpha channel", returns one of `Opaque`, `AlphaTest` (masked), `AlphaBlend` (additive or masked with a real alpha channel: the current
   external-texture path, unchanged), `Additive` (additive, no alpha channel). Chrome and fullbright are orthogonal (kept as today).
2. **Material setup** (`LoadStudioMaterials`): in the embedded-texture branch, a masked material gets `STUDIO_NF_HAS_ALPHA` when the engine's
   uploaded texture reports an alpha channel (FWGS uploads a masked studio texture with index 255 transparent); an additive material without
   alpha gets a new PrimeXT-local flag bit `STUDIO_NF_TF_ADDITIVE_BLEND` (a free bit of `mstudiomaterial_t::flags`, defined next to the
   other renderer-local material flags, never written to the model file).
3. **Draw list** (`AddMeshToDrawList`): a mesh whose class is `Additive` goes to `trans_list` (with the view distance computed as for other
   translucent meshes); in the shadow view it is skipped (it casts no shadow); in a light pass it is skipped (fullbright or not, additive
   light is not lit by dynamic lights, as GoldSrc).
4. **Shader** (`ShaderSceneForward`): an `Additive` material compiles with a new directive `ADDITIVE_BLENDING` (`scene_studio_fp.glsl`:
   output `rgb * diffuseFactor.rgb`, alpha 1, no fog darkening toward black beyond what fog does to additive sprites today). The `a = 0.65`
   factor is not used for this class.
5. **Blend** (`RenderTransMesh`): for an `Additive` material, `pglBlendFunc( GL_ONE, GL_ONE )` and `GL_DepthMask( GL_FALSE )`, restored
   after the mesh; the depth test stays on (the beam is hidden behind walls). The entity's `renderamt` scales the colour when the entity
   itself is translucent (P14h does not fade, so this is only for completeness).
6. **Cache:** the material's `forwardScene` shader handle is cached per render mode today; the new class is a function of static flags, so
   the cache key does not change.

### 4.1 Extensibility

New texture classes (for example a future "alpha-to-coverage for masked") are one more value of the pure rule and one more branch in the
three places above.

## 5. Contract (signatures only)

```cpp
// client/render/tf_studio_blend.h (new, pure)
namespace tf_studio_blend {
enum class DrawClass : unsigned char { Opaque, AlphaTest, AlphaBlend, Additive };
DrawClass Classify( int materialFlags, bool textureHasAlpha, bool alphaToCoverage );
// additive && textureHasAlpha && !a2c -> AlphaBlend; additive && !textureHasAlpha -> Additive;
// masked && textureHasAlpha && !a2c -> AlphaBlend (current path); masked && !textureHasAlpha -> AlphaTest; else Opaque
bool CastsShadow( DrawClass c );   // false for Additive
bool InTransList( DrawClass c );   // AlphaBlend, Additive
}

// client/render/gl_studio.h or the material flags header (changed): #define STUDIO_NF_TF_ADDITIVE_BLEND  <free renderer-local bit>
// game_dir/glsl/forward/scene_studio_fp.glsl (changed): #if defined( ADDITIVE_BLENDING ) branch
```

## 6. Files to create / change

Fork (`tf/p14j-studio-additive-textures` from `tf-base-81`):
- New `client/render/tf_studio_blend.h`.
- Change `client/render/gl_studio_init.cpp`, `client/render/gl_studio_draw.cpp`, the renderer-local material flag definition,
  `game_dir/glsl/forward/scene_studio_fp.glsl` (and `scene_studio_vp.glsl` only if a varying is needed), a new test-build self-test
  `client/tf_studio_blend_selftest.cpp` (registered with the other self-tests, `TF_DEV_TESTS` only) and its CMake entry, `TACTICAL_FORCE.md`
  (renderer note).
- Every change is in game code; `engine/xash3d-fwgs` is untouched.

hl: gitlink `tf-base-82`; plan, evidence (screenshots).

## 7. Tests

### 7.1 Self-test (test build, `tf_studio_blend_selftest`)

| File | Function | Covers |
|---|---|---|
| `client/tf_studio_blend_selftest.cpp` | `TestStudioBlendClassify` | every branch of `Classify`: none, additive with and without alpha, masked with and without alpha, masked + alpha-to-coverage, additive + fullbright, additive + chrome; `CastsShadow` and `InTransList` for each class. |
| same | `TestStudioBlendBlackops` | when `models/npc/blackops/blackops.mdl` is installed: the texture flags of `Laser_beam`, `Laserfront`, `Glass2`, `lens`, `dot2`, `nvg_beam` classify as `Additive` with no external texture; every other texture `Opaque` (SKIP when not installed). |

### 7.2 In-game checks (test build, own worktree dist, `gl_renderer 1`)

1. `tf_npc_spawn` an NPC with each head (head is random: spawn until each appears, or set it with the P14c debug command if one exists);
   screenshots: the laser against a bright wall and a dark wall, close and at 10 m; the head 02 glass; the head 03 lens. Before and after
   pairs for the human.
2. The beam is hidden behind a wall (depth test) and does not cast a shadow.
3. View models and the player model look unchanged (screenshot of two weapons and a second player).
4. Listen server with a second client; real-build smoke run; no `Host_Error`, no GL error lines.

## 8. Developer handoff

P14f section 8 rules apply. Compare against the HL model viewer only by eye (the human judges the look).

## 9. Risks

- The forward shader is shared by every studio mesh; the new directive must not change the shader of other materials (the self-test
  cannot see GLSL; the screenshot set of 7.2 item 3 covers it).
- An FWGS upload of an embedded masked texture might not report an alpha channel; then Q2 needs the palette-index-255 test done in the
  shader instead (developer notes it in the plan).

## 10. Done when

The self-tests pass; clean x64 builds of both kinds; the screenshots of 7.2 approved by the human; no `Host_Error`; fork PR merged and
tagged `tf-base-82`; the hl PR bumps the gitlink.
