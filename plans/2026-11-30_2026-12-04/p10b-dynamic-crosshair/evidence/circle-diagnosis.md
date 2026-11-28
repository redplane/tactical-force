# Circle crosshair is jagged ("incisor"): diagnosis (no code changed)

Date 2026-11-28. Build tested: tf-base-8 (release DLLs in dist\x64). Map de_crossfire, windowed 1920x1080 and 1280x720.

## Root cause in plain words

The crosshair is drawn through the engine TriAPI in `kRenderTransTexture` mode. In that mode the engine
`Color4f(r, g, b, a)` does **not** pass alpha to OpenGL: it multiplies the colour by `a` and sends alpha = 1.0
(`engine/xash3d-fwgs/ref/gl/gl_triapi.c` `TriColor4f`; `engine/client/dll_int/cl_game.c` `TriColor4fRendermode`
does the same; `kRenderTransAlpha` also ends with alpha 1.0 through `TriColor4ub`). So the alpha we pass is never
used for blending. Two consequences:

1. **Alpha only darkens the colour, it is not transparency.** Alpha 255 gives bright green (`crop-1920-5.png`),
   alpha 60 gives near-black green with no background showing through (`crop-1280-6.png`). The default 130 is a dark
   opaque green. This is also why the human's earlier "make it transparent, the thick colour is so cheap" request
   never really worked: lines, dot and ring are solid dark green.
2. **The soft edge is drawn as black specks.** The ring and the dot fade vertex alpha from `a` to 0 over a 1 px
   feather. A vertex alpha of 0 turns the colour black while alpha stays 1, so black opaque pixels are drawn along
   the ring and dot boundary instead of fading out. They look like teeth around a stair-stepped green ring
   (`crop-1920-0.png` at rest, `crop-1920-1.png` at about 34 px).

`gl_msaa` is 1 with samples 0 in `opengl.cfg`, so there is no effective hardware anti-aliasing to hide the
stair-stepping either.

## The checks that were asked for

| Check | Result |
|---|---|
| Ring segment count at small radii | Not the cause. 32 segments at r = 11 px give a chord error of about 0.05 px; a 34 px ring uses about 71 segments, about 0.03 px error. |
| Centre snapped to pixel centre or corner | The centre is (W/2, H/2), a pixel corner, the same as the lines. The ring is symmetric around it. Not the cause, but at 11-15 px radius it adds to the stair-step. |
| Per-vertex alpha feather actually blending | **No.** Alpha is forced to 1.0 by TriAPI (see above), so there is no blend, only black-fringed opaque pixels. |
| Alpha test, render mode, MSAA | `kRenderTransTexture` only sets blend `SRC_ALPHA, ONE_MINUS_SRC_ALPHA`; no alpha test is the problem. The blend is fed alpha 1.0. No effective MSAA (`gl_msaa_samples 0`). |
| Texture filtering of the white texture, gamma, alpha 130 | The 1x1 white texture is irrelevant. Alpha 130 makes the black specks more visible because the darkened green has less contrast with black. |
| Shrink animation | The radius changes by sub-pixel amounts each frame; with no real edge blending the edge pixels flip on and off, which reads as shimmer. Secondary; it would be smooth once the edge blends. |

## Reproduction and evidence

- Reproduced windowed at 1920x1080 and 1280x720: ring at rest, at about 34 px (spray), at alpha 255 and alpha 60.
- The same black-speck pattern appears at both sizes; at 720p the ring is only about 15 px across, so it looks worse.
- Zoomed crops (nearest-neighbour, 8-16x), kept in `D:\big-projects\hl\.tools\p10b\shots\diag\`, not committed:
  `crop-1920-0.png` (rest), `crop-1920-1.png` (spray, about 34 px), `crop-1920-5.png` (alpha 255),
  `crop-1280-6.png` (alpha 60), plus `crop-1280-0/1/5.png` and `crop-1920-6.png`. Full screenshots are in
  `shots\diag\1920` and `shots\diag\1280`. Run scripts: `gen\diag.sh`, `cropall.ps1`.

## Recommended fix (small follow-up, new fork branch, tag tf-base-9)

Put the alpha in a **texture** instead of the vertices, so OpenGL gets a real alpha channel:

- Draw every shape (lines, dot, ring, outline) from small RGBA textures whose alpha channel holds both the soft edge
  and the global alpha (`tf_crosshair_alpha`). Vertex colour stays plain `r, g, b` (no darkening); the texture
  alpha gives true blending (GL_MODULATE with vertex alpha 1.0).
- Ring: keep a triangle strip across a soft edge-profile texture (the P9 `Tri_SoftRing` / line-profile approach), so
  the radius can still change continuously. Dot: a small soft circle mask. Lines: a 1x1 texture with alpha = the
  setting.
- Rebuild the textures only when `tf_crosshair_alpha` changes. Scale the segment count with circumference (at
  least 48) as cheap extra insurance.
- Result: a truly see-through crosshair, an anti-aliased ring and dot, no black fringe, no shimmer; alpha 130 then
  really means 51 % transparent.

**Cost:** about 150 lines in `hud_crosshair.cpp`, reusing the P9 mask-building code; two or three tiny textures
rebuilt only on a cvar change; no per-frame cost increase (still under about 0.05 ms); no engine change. One more
fork PR and tag, one selftest case for the alpha-bake helper, and a rerun of E3/E4/E11 style 2 with new crops.

**Alternatives, not recommended:**
- Additive render mode (`kRenderTransAdd`): a few lines and no black fringe, but it brightens, loses contrast on
  bright backgrounds, and is not true transparency.
- Raw OpenGL drawing with our own alpha: possible, but needs GL state save/restore and is riskier.

## Decisions for the human

1. Do the texture-alpha fix? (Recommended: yes. It also delivers the transparency asked for earlier.)
2. Keep the default `tf_crosshair_alpha` 130 once it is real transparency? It may look lighter than the current
   dark green; it can be raised (for example 160) after seeing it.

The merged state is unchanged: tf-base-8, hl PR #11 merged. No code was changed for this diagnosis, and no game
processes are running.
