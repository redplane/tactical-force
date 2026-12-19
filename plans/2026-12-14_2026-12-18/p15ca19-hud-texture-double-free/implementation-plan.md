# P15ca.19 implementation plan: HUD texture double free

Status: PLAN, awaiting approval. Design: `architecture-design.md` (read, accepted). Spec: `description.txt`.

## Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15ca19-hud-texture-double-free` from tag `tf-base-293` (latest). PR into the fork's `master`, merge, tag `tf-base-294`.
- `hl`: branch `features/p15ca19-hud-texture-double-free` (already checked out in this worktree): commits the task folder (description, design, this plan) and the `game/primext` gitlink bump to `tf-base-294`. PR into `main`.
- No FGD, weapon data, loadout, config, DB or environment-variable change. SP and MP share this client code.

## Changes (all under `game/primext/client/` unless noted)

1. `enginecallback.h:153`: `FREE_TEXTURE( TextureHandle &texHandle )` frees, then nulls the caller's handle. Update the friend declaration in `render/texture_handle.h:33`. The build will list any caller that passes a temporary or const (about 40 call sites in `render/` and the HUD); each is fixed by freeing its real member. A caller whose handle is then nulled gets the intended behaviour (a nulled handle is no longer freed twice); no caller relied on the handle staying non-null (checked per call site while fixing; any that does is listed in the PR).
2. `hud_crosshair.cpp` `FreeAlphaTextures`: free through the fixed `FREE_TEXTURE` (handle nulled); also uses the owned wrapper (item 3).
3. New `tf_owned_texture.h/.cpp` (added to `client/CMakeLists.txt`):
   - `tf_tex::Owned { TextureHandle h; char name[48]; }`
   - `bool Valid( const Owned& )`: handle initialised and `GET_TEXTURE_NAME( h )` equals `name`.
   - `void Release( Owned& )`: frees only when `Valid`, always nulls.
   - `TextureHandle Create( Owned&, const char *elem, name, w, h, data, flags )`: releases, creates, records the name.
   - When `Valid` fails on a non-null handle it logs once per occurrence, in both builds: `TFTEX stale owner=<elem> slot=%d has=<name>`.
   - Callers test `Valid` instead of `Initialized()` so a taken slot is rebuilt and never freed. Applied to: `hud_panels_draw.cpp` (`BakedGlyph`, clock, health, ammo, score, fire-mode), `hud_sniper_scope.cpp` (masks, reticles; `texturesBuilt` check also tests `Valid`), `hud_crosshair.cpp`, `hud_bomb_notify.cpp`, `hud_minimap.cpp` (masks, `g_hWhite`), `render/gl_flash.cpp` (`*tfflashframe`), `render/gl_minimap.cpp` (targets, slices).
4. `TF_FlashEffect_Reset` (called from `CHud::VidInit`) also releases the flash frame texture.
5. Test build only: `TF_Crosshair_TestBake` and `TF_HudTextureAudit` hooks (audit walks every owner, every non-null handle names its own texture).

## Test cases (TF_DEV_TESTS, new `client/tf_hud_texture_selftest.cpp`, command `tf_hud_texture_selftest`, wired into the existing self-test run list and CMake)

- `TestFreeTextureNullsHandle`: create a texture, `FREE_TEXTURE( h )`, `!h.Initialized()`.
- `TestCrosshairVidInitNoDoubleFree` (fails on current code): force a crosshair bake, `CHudCrosshair::VidInit()`, create `*tftest_victim_N` textures until one lands in a freed crosshair slot, bake again; the victim still has its name and the crosshair handles name `*tfcross_a%d`.
- `TestOwnedDetectsStolenSlot`: `Create`, free the raw index, create another name in the slot; `Valid` false (and the stale log emitted once), `Release` leaves the other texture alive and nulls the handle. Also: `Valid` true for a fresh one; `Release` on a null handle is a no-op; `Create` over a live owned releases the old one (each branch of Valid/Release/Create).
- `TestHudOwnersAfterVidInit`: `gHUD.VidInit()` twice with forced bakes of panels, clock, scope, bomb notification, minimap masks, flash frame and crosshair in between; `TF_HudTextureAudit` reports 0 stale owners. Same body exercised for the SP-style and MP-style VidInit entry (both go through `CHud::VidInit`).

Existing tests touched: none.

## Evidence (agent worktree only, own dist, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`, no mouse capture)

1. Before the fix (confirms the cause on the real driver): on the unfixed code with the new self-test compiled in and a temporary log in `FreeAlphaTextures` (slot's name is not `*tfcross_a%d`; removed before the PR), run SP `+map de_dust2`, then `map cs_office`, `map de_dust2`; expect the log hit and the self-test `TestCrosshairVidInitNoDoubleFree` FAIL. Screenshots of the missing clock icon / scope if reproduced.
2. After the fix: `tf_hud_texture_selftest` all PASS; no `TFTEX stale` line.
3. SP: `run.bat x64 +map de_dust2`, then `map` three times in a row (small map to a map with many more textures, and back); MP: `+maxplayers 4` with `changelevel` three times. On each map: round clock screenshot (icon, colon, digits), health/ammo/score.
4. Scope sequence in SP and MP: pistol crosshair, AWP scope, map change, scope first, switch to pistol and back; screenshots of the scope mask and reticle.
5. Real-build smoke run (`scripts\build-game.bat x64`, `scripts\smoke-map.bat`, quiet `engine.log`, no `Host_Error`); `TFTEX` lines checked in the test build log.

## Open questions

- The cause is from code reading; step 1 confirms it before any fix is committed. If the driver does not reuse slots in practice, the self-test (which forces reuse) is still the proof; I will report that.
- Changing `FREE_TEXTURE` to a reference touches many call sites in `render/` (world, decals, studio, postprocess). Intended and mechanical; the risk is a call site that passes a const/temporary or one that relied on the handle staying set. Proceeding unless you object to the wider diff (alternative: a new `FREE_TEXTURE_REF` used only by the HUD and the macro left alone, which leaves the same latent bug in render code; I recommend the full fix).

## Outcome and deviations (implemented)

- API: free functions on a name instead of the planned `tf_tex::Owned` struct: `tf_tex::Valid( h, name, elem )`, `Release( h, name, elem )`, `StaleCount()`, `SlotName( h )` (`client/tf_owned_texture.h/.cpp`). Each element already knows the name it created its texture under (panels keep it in `BakedGlyph::name`, the others derive it), so no handle type had to change. A freed slot is silently invalid; a slot another texture owns is logged once (`TFTEX stale owner=<elem> slot=<n> has=<name>`, both builds) and the handle is nulled.
- `FREE_TEXTURE( TextureHandle & )` takes a reference everywhere (human approval): every caller compiled unchanged except `DrawNumber` and `gl_minimap` const handling.
- Panels also rebuild `*tfhud_alpharamp` (it was only made in VidInit); the minimap rebuilds its white texture and masks where it draws; the flash frame is released in `TF_FlashEffect_Reset` through `TF_FlashFrame_Release` (`render/gl_flash.cpp`).
- Self-test `tf_hud_texture_selftest`: 19 checks (planned four tests; `TestHudOwnersAfterVidInit` became `TestHudOwnersAfterMapChange`: the engine frees every panel / scope / minimap / crosshair texture, the "next map" takes the slots, the redraw path rebuilds, every texture of the next map keeps its name). The bomb notification has no test hook (same pattern, no image in the test install).
- Evidence limits and results: `evidence/README.md`.
