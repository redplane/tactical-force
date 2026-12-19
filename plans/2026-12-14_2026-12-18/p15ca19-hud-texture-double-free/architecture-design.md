# P15ca.19 architecture design: HUD texture double free

Source: architect investigation 2026-12-19 (code reading of PrimeXT bc93458a and FWGS bc1b4515; not yet confirmed in game).

## Root cause

- `FreeAlphaTextures` (`client/hud_crosshair.cpp:187-195`) frees the 12 crosshair alpha textures (`kAlphaLevels`, `crosshair_math.h:20`) but never nulls `g_hAlphaTex[i]`.
- `FREE_TEXTURE` (`client/enginecallback.h:153-157`) takes `TextureHandle` by value, so its `texHandle = 0;` only clears a local copy.
- `CHud::VidInit` (every server-data message, SP and MP) -> `m_Crosshair.VidInit()` (`hud.cpp:340`) frees the textures (`hud_crosshair.cpp:92`); the handles stay non-null.
- The engine reuses the freed slots for the new map's textures (`GL_AllocTexture`, `ref/gl/gl_image.c:1240-1252`).
- First crosshair draw on the new map: `BakeAlphaTextures` (`hud_crosshair.cpp:454-455`, `:199`) frees the same stale indices again; `GL_FreeTexture` (`gl_image.c:1734-1741`) frees by index with no owner check, deleting other textures.
- The victims keep non-zero handles, `Initialized()` stays true, they never rebuild. Later stale frees by those victims cascade the damage.
- Clock: rebuilt only on `!Initialized()` or size change (`hud_panels_draw.cpp:424-431`) and drawn before the crosshair (`hud.cpp:125` vs `:134`). Scope: rebuilt only on `!texturesBuilt` or blur change (`hud_sniper_scope.cpp:302`); snipers hide the hip crosshair, so the first pistol draw after scoping frees the scope's slots.
- Never on the first map (handles start at 0). Intermittent because slot reuse depends on the driver, the maps' texture counts and the draw order.

## Affected elements

TF panels (`hud_panels_draw.cpp`: health, ammo, clock, score, fire-mode, `*tfhud_alpharamp` by cascade), sniper scope masks and reticles (`hud_sniper_scope.cpp`), bomb notification (`hud_bomb_notify.cpp:114`), minimap masks and `g_hWhite` (`hud_minimap.cpp:335,558`), minimap targets and slices (`render/gl_minimap.cpp`), flash frame `*tfflashframe` (`render/gl_flash.cpp:52-56`, never reset on VidInit), engine HUD sprites first loaded after VidInit (`ammo.cpp:78-163`), world/model/decal textures. Kill mark and mission result self-heal at the next VidInit.

Ruled out: HSPRITE handles (reloaded in VidInit), sprite-index lookups, changelevel vs map.

## Changes (PrimeXT fork, branch `tf/p15ca19-hud-texture-double-free` from the latest `tf-base-N`)

1. `FreeAlphaTextures` nulls each handle after freeing.
2. `FREE_TEXTURE( TextureHandle &texHandle )` nulls the caller's handle; update the friend declaration in `render/texture_handle.h:33`. Fix any caller that passes a temporary.
3. New `client/tf_owned_texture.h/.cpp`:
   - `struct tf_tex::Owned { TextureHandle h; char name[48]; }`
   - `bool Valid( const Owned& )`: handle initialised and `GET_TEXTURE_NAME( h )` equals `name`.
   - `void Release( Owned& )`: frees only when `Valid`, always nulls.
   - `TextureHandle Create( Owned&, name, w, h, data, flags )`.
   - Callers test `Valid` instead of `Initialized()`, so a taken slot is rebuilt and never freed.
   - Apply to `hud_panels_draw.cpp` (`BakedGlyph`), `hud_sniper_scope.cpp`, `hud_crosshair.cpp`, `hud_bomb_notify.cpp`, `hud_minimap.cpp`, `render/gl_flash.cpp`, `render/gl_minimap.cpp`.
4. `TF_FlashEffect_Reset` (already called from `CHud::VidInit`) also releases the flash frame texture.
5. Log once per occurrence in both builds: `TFTEX stale owner=<elem> slot=%d has=<name>` when `Valid` fails on a non-null handle.

No configuration, FGD, weapon data or server change. SP and MP share this client code.

## Tests (TF_DEV_TESTS, `client/tf_hud_texture_selftest.cpp`, command `tf_hud_texture_selftest`)

- `TestFreeTextureNullsHandle`: `FREE_TEXTURE( h )` leaves `!h.Initialized()`.
- `TestCrosshairVidInitNoDoubleFree`: force a crosshair bake (`TF_Crosshair_TestBake`), `CHudCrosshair::VidInit()`, create `*tftest_victim` textures until one takes a freed crosshair slot, bake again, the victim is still named `*tftest_victim` (fails on today's code).
- `TestOwnedDetectsStolenSlot`: create via `Owned`, free the raw index, create another name in the slot; `Valid` is false and `Release` leaves the other texture alive.
- `TestHudOwnersAfterVidInit`: `gHUD.VidInit()` twice with forced bakes of panels, clock, scope, bomb notification and crosshair in between; every non-null TF HUD handle names its own texture (audit hook `TF_HudTextureAudit`).

## Evidence

Test build in the worktree, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`.
- Before the fix (temporary log in `FreeAlphaTextures` when the slot's name is not `*tfcross_a%d`) to confirm the cause on the real driver.
- SP `run.bat x64 +map de_dust2`, then `map de_dust2`, `map cs_office`; MP with `+maxplayers 4` and `changelevel`. Scope sequence and round clock screenshots on each map. No `TFTEX stale` lines, self-test passes. Then a real-build smoke run.
