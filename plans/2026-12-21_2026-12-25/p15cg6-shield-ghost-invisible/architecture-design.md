# P15cg.6 - architecture design (bug fix, approved by the human 2026-12-24 via the main session)

## Root cause
The server side is correct for a shield ghost: `tf_ghost_server::Decide`, `UpdateStill` and `AddToFullPack` have nothing shield-specific, and the client builds the back-weapon entity
(`client/tf_back_weapon_draw.cpp`) with the player's `rendermode` (`kRenderTransTexture`), `renderamt` (13 / 26) and `EF_NOSHADOW` (log `TFBACK ent`, test build). A two-client run (host =
Rebel ghost with the shield on his back and the knife in hand, `j1` = Special Force) shows a still ghost not drawn at all (no entity, no shield) and, in the scene without a dynamic light, the
shield as faint as the body. **With a dynamic light on him** (a muzzle flash, an `env_dynlight`), the faded ghost and above all the shield (a large dark plate with a glass window) came back
almost opaque: `CStudioModelRenderer::DrawLightForMeshList` blends the per-light pass with `GL_ONE, GL_ONE` and `game_dir/glsl/forward/light_studio_fp.glsl` never read the entity's
renderamt (`u_RenderColor`), so the full lit albedo was added on top of the 5 % entity. (The main pass `scene_studio_fp.glsl` does multiply by `u_RenderColor.a`.)

## Change
`light_studio_fp.glsl`: `uniform vec4 u_RenderColor;` (bound by name, `UT_RENDERCOLOR`, a = renderamt / 255 for every mode but normal and TransAlpha, 1 otherwise) and
`diffuse.rgb *= u_RenderColor.a;` before `gl_FragColor`. An opaque entity has a = 1: unchanged. Client `tf_back_weapon_draw.cpp`: test-build log `TFBACK ent`.

## Not changed / found
- A shield bash: `CBasePlayerShield::Bash` is an empty hook today (a later task), so nothing calls `tf_ghost_server::OnStrike` yet; the call belongs in the bash when it is written.
- No engine edit, no `tf_version.h`, no FGD, loadout, weapon or data file change.
