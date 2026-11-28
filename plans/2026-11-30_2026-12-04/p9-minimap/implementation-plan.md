# P9 — Circular HUD minimap: implementation plan

- **Phase:** PLAN ONLY. No code, no branches, no changes to `game/primext` or the fork until the human approves.
- **Inputs:** `description.txt`, `architecture-design.md` (approved 2026-11-28; Q1-Q10 take the architect's
  defaults, see section 9). Scope is the minimap only.
- **Primary map:** `de_crossfire` (local Half-Life install via `run.bat`'s `-rodir`). Secondary: `tf_lighttest`.
- **Existing tests touched:** none (the repo has no test suite). **Database impact:** none, no DBML.
  **New environment variables:** none (config is cvars; no README Environment Variables table change, a
  "Minimap" cvar/command section is added instead).

## 1. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (fork, `game/primext`) | `tf/p9-minimap` | tag `tf-base-2` | One PR into fork `master`, four commits (M1-M4, one per milestone), merge commit, tag `tf-base-3`. |
| `redplane/tactical-force` (`hl`) | `features/p9-minimap` | `main` | One PR: gitlink bump to `tf-base-3`, README "Minimap" section, this plan, `evidence/` (text and logs only). Ready for review, not draft. |

Order: fork PR first (merged and tagged only after M1-M4 evidence passes), then the `hl` PR. Per the standing
merge authorization I may merge my own PRs after tests pass; no branch or repo deletions.
Fork commits carry no `Backport-of` trailer (new work). Commit messages end with the Co-Authored-By line.
No Valve/CS content or screenshots are committed; dumps and screenshots live in `.tools\p9\` (git-ignored).
Engine submodule is not touched.

**Step 0 (first thing after approval):** re-verify every file:line reference in the design against
`tf-base-2` (they were taken from it, but I will confirm), confirm how `TF_DEV_TESTS` is defined in the fork
(the design cites it as the `tf_test_usermsg` precedent) and add it to the dev configure if it is not already
wired. Anything that does not match is reported before coding, not worked around.

## 2. Milestone M1: spike and bake

Goal: prove the ortho bake and prove R5 (TriAPI samples a `CREATE_TEXTURE` texture).

| File (fork, under `game/primext/`) | Change |
|---|---|
| `client/render/gl_minimap.h`, `gl_minimap.cpp` | NEW. `CMinimapBaker g_Minimap`, `CMinimapTarget` (RGBA8 colour via `CREATE_TEXTURE` + `TF_RT_DEPTH` depth texture in one FBO), `MinimapFrame` world rectangle R (+64 margin, texel clamp 256..4096, section 5.1 of the design), full pass (zTop = maxs.z+16, zBottom = mins.z-16), `Init` (cvars, commands), `OnWorldLoaded`, `OnWorldFreed`, `RunPendingBakes`, `GetOrthoParms`, `IsMinimapPass`, `GetOrthoRect`, `IsAvailable`, `HasWorld`. Commands `tf_minimap_rebake`, `tf_minimap_dump` (TGA via `pglReadPixels` + `SAVE_FILE`, into `minimap_dump/`). Bake log lines with timings. |
| `client/render/gl_local.h` | `RP_MINIMAPVIEW = BIT(16)`, added to `RP_NONVIEWERREF`. |
| `client/render/gl_rmain.cpp` | `R_SetupViewCache` ortho source switch; clear colour (0,0,0,0) for the minimap pass; skip lists (studio, particles, beams, decals, dlights, translucent and water); static opaque brush entities only. |
| `client/render/gl_cull.cpp` | `R_CullNodeTopView` uses `GetOrthoRect` when `RP_MINIMAPVIEW`. |
| `client/render/gl_backend.cpp` | `g_Minimap.RunPendingBakes(params)` right after `GL_LoadAndRebuildCubemaps(params)`; same push/pop ref-state and FBO restore sequence as the cubemaps. At most one job per frame. |
| `client/render/gl_world_new.cpp`, `gl_sky.cpp` | skip `SURF_DRAWSKY`, `SURF_DRAWTURB` and the skybox in `RP_MINIMAPVIEW`; call `OnWorldLoaded` / `OnWorldFreed` hooks (world load, `Mod_FreeWorld`). |
| `client/hud_minimap.cpp`, `client/hud.h`, `client/hud.cpp`, `client/CMakeLists.txt` | minimal `CHudMinimap` skeleton only: a plain square TriAPI quad textured with the full-pass texture (spike, replaced in M2). `tf_minimap`, `tf_minimap_texel`, `tf_minimap_debug` cvars. |

Decision point: if TriAPI cannot sample the texture, I stop, report, and (with the human's go-ahead as the
design requires "report") switch to the `GL_BackendEndFrame` draw with GL state backup/restore (design 6).
`gl_renderer 0` path: `IsAvailable()` false, one `Minimap: disabled (gl_renderer 0)` line.

M1 exit: E1 (build), E3 (dump shows layout, no sky layer, correct north), E10, plus the square draw visible.

## 3. Milestone M2: slicing and HUD disc

| File | Change |
|---|---|
| `client/render/gl_minimap.cpp/.h` | Band pass and compose pass, `MinimapSlice` LRU (`tf_minimap_cache`), hysteresis (16 u), pre-warm of b+-1, `AcquireSlice(feetZ)` returning the last good slice on a miss, cvar-change rebake / clear rules, mipmap generation, HUD-safe free on `vid_restart`, `gl_hdr` change, map change. |
| `game_dir/glsl/common/minimap_compose_vp.glsl`, `minimap_compose_fp.glsl` | NEW compose shader (desaturate and tint, brightness falloff, upper-level fade, void, outline, transparent border, depth-range uniform). |
| `client/minimap_markers.h/.cpp` | NEW file, `MinimapMath` namespace only in this milestone (pure functions listed in design section 10), plus `CMinimapZones` sector fallback (3x3 compass). |
| `client/hud_minimap.cpp` | Real `CHudMinimap::Draw`: 64-segment TriAPI fan disc with UV-math rotation/translation, ring rim with ticks, N/E/S/W letters, player arrow, FOV view cone, rotate / north-up, size auto (0.24 x height, 128..480), hide rules (`HIDEHUD_ALL`, intermission, no slice), label `"<zone> . <cardinal> <bearing>"` via `gHUD.DrawHudString`. cvars `tf_minimap_size/zoom/rotate/alpha/slice_*/cache`. |
| `client/CMakeLists.txt` | add `minimap_markers.cpp`. |
| `client/` selftest | `tf_minimap_selftest` command (under `TF_DEV_TESTS`) with the `MinimapMath` cases. |

M2 exit: E4, E5, E6 (bake and HUD timings), selftest math cases pass.

## 4. Milestone M3: markers

| File | Change |
|---|---|
| `server/tf_radar.h/.cpp` | NEW `CTFRadar` (`Think`, `Reset`, `IsSpottedBy`, `SendTo`), side logic (team or per-player), view cone plus `UTIL_TraceLine` spotting with early exit, 64-entry cap nearest first, SP/coop hostile monsters, rate by `tf_radar_hz`. Added to explicit list in `server/CMakeLists.txt`. |
| `server/user_messages.cpp` (+ header) | `gmsgTFRadar`, `REG_USER_MSG("TFRadar", -1)`. |
| `server/client.cpp` | `g_TFRadar.Think()` in `StartFrame` after `g_pGameRules->Think()`; `Reset()` on map change. |
| `server/game.cpp` | cvars `tf_radar`, `tf_radar_hz`, `tf_radar_fov`; `tf_test_radar <client#> <case>` under `TF_DEV_TESTS` (`teammate_far`, `enemy`, `oversize`, `truncated`, `clear`). |
| `server/entities/tf_map_markers.cpp` | NEW inert classes `func_bomb_target`, `info_bomb_target`, `info_tf_objective` (and `func_tf_zone` declared here too so M4 only adds client use). `SOLID_NOT`, `EF_NODRAW`, no game logic. |
| `client/minimap_markers.h/.cpp` | `CMinimapMarkers`: `ParseWorldEntities` (objectives, A/B/C lettering or `label`, malformed-lump safe), `MsgFunc_TFRadar` (whole-entry reads, complete-list rule, unknown flags ignored, one warning on bad count), `Collect` (PVS merge with radar state), `Reset`. |
| `client/hud_minimap.cpp`, `client/hud.cpp` | Draw teammates (blue dot, rim pin), spotted enemies (orange diamond, in range only), objective badges (letter, rim pin), height chevrons (|dz| > 96), 1x1 white texture at `VidInit`, hook `TFRadar` message. |
| `server/CMakeLists.txt` / selftest | `tf_minimap_selftest` adds `MsgFunc_TFRadar` parse and `ParseWorldEntities` cases. |

M3 exit: E7, E8, E11, selftest all PASS. Uses design defaults for Q1-Q3 and Q5.

## 5. Milestone M4: zones, polish, docs

| File | Change |
|---|---|
| `client/minimap_markers.cpp` | `CMinimapZones::ParseWorldEntities` for `func_tf_zone` (key `zonename`, smallest volume wins), `Resolve` at 4 Hz, objective proximity (384 u, `Bombsite <letter>`), sector fallback. |
| `game_dir/primext.fgd` | `info_tf_objective` (`label`, `targetname`), `func_tf_zone` (`zonename`). |
| `TACTICAL_FORCE.md` (fork) | "Minimap (P9)" section: cvars, commands, `TFRadar` message, files. |
| `hl` `README.md` | "Minimap" section (cvars, commands, how to test on de_crossfire). |
| `plans/.../p9-minimap/evidence/` | logs and text results of E1-E11; screenshot file names listed in this plan's evidence section but not committed. |

M4 exit: E9 plus full E1-E11 re-run, selftest all PASS, then fork PR, merge, tag `tf-base-3`, `hl` PR.

## 6. Test cases

No automated suite exists; tests are the design's `tf_minimap_selftest` (client console command, `TF_DEV_TESTS`
only, prints `PASS` / `FAIL <case>` and a summary line) plus the logged smoke runs. All branches below are
covered; none is untestable. Coverage percentage tooling does not exist for this stack, so branch coverage is
shown by the case list per function.

| Function | Cases |
|---|---|
| `MinimapMath::BearingFromYaw` | 0 -> 90, 90 -> 0, 180 -> 270, 270 -> 180, -90 -> 180, 450 -> 0 |
| `Cardinal8` | 0, 22.4 (N), 22.5 (NE), 45, 337.5 (N), 359.9, one per 45 degree sector |
| `BandIndex` | below world min (clamp 0), exactly on a boundary, mid-band, above top |
| `KeepBand` | inside hysteresis (keep), just outside up (switch), outside down (switch), exactly on 16 u |
| `WorldToUV` | corners (0,0)/(1,1), centre (0.5,0.5), outside (<0, >1, unclamped) |
| `WorldToDisc` | theta 0 and 90 (rotation sign), zoom scaling, zero offset |
| `PinToRim` | inside (unpinned), exactly R-m, outside (pinned, direction kept), zero vector |
| `CMinimapMarkers::MsgFunc_TFRadar` | 0 entries; 64 entries; count > payload (whole entries, one warning); unknown flag bits ignored; complete-list rule removes stale entries; negative/odd size |
| `CMinimapMarkers::ParseWorldEntities` | `func_bomb_target` with `*N`, `info_bomb_target`, `info_tf_objective` with `label`, automatic A/B order, malformed lump (no crash), empty string |
| `CMinimapZones::Resolve` | inside a zone, nested zones (smallest wins), near objective, each of the 9 sectors, no world |
| `CTFRadar` spotting | exercised by `tf_test_radar` cases and E7/E11 (needs a running server, not unit-callable) |

Host bootstrap smoke test (route test) does not apply: no endpoint is added; the network contract is the
`TFRadar` user message, covered by the parse cases and E7/E8.

## 7. Evidence (E1-E11, from the design) and where it goes

Logs and text results go to `plans/2026-11-30_2026-12-04/p9-minimap/evidence/`. Screenshots and TGA dumps stay in
`.tools\p9\` and are never committed (F11). Commands:

- E1: `scripts\build-game.bat` (clean x64) plus a `TF_DEV_TESTS` configure; no new warnings in new files.
- E2: `scripts\run.bat x64 +map de_crossfire`, `tf_minimap_selftest`; engine.log has no `Host_Error`, has `Minimap:` lines.
- E3-E6, E9-E11: single-player runs on de_crossfire / tf_lighttest as in the design table (timings from log lines).
- E7, E8: listen server `+maxplayers 4 +mp_teamplay 1 +map de_crossfire` with a second client (P1 `x64-ds-client` setup). B-badge via a dev test entity added to a `tf_lighttest` variant (map source only, no Valve content).

Limits I will state honestly in the PR: the second-client and visual checks are human-observed on this
machine; if a check cannot be run (for example no second client available), it is reported as not done.

## 8. Risks tracked during implementation

R1 (extra pass side effects) and R5 (TriAPI sampling) are the two that can stop a milestone; both have defined
fallbacks in the design. R2 and R3 are checked by the E3 visual. R4 is an accepted, documented edge case.

## 9. Decisions and clarifications for the human

1. Q1-Q10 are applied as the architect's defaults, as instructed (no SP teammates, no linger, SP enemies spotted,
   no spawn names, static objectives only, tinted textures, local reference comparison allowed, `run.bat` unchanged,
   PO may split P9, `gl_renderer 0` hides the minimap).
2. **R5 fallback needs a go-ahead only if it fires:** if the M1 spike fails, I stop and report before switching to
   the `GL_BackendEndFrame` draw (design change in where the HUD draws).
3. **Single fork PR with four commits** (as the design says) versus the product-owner's optional P9a/b/c split
   (Q9). Plan assumes one PR and one tag `tf-base-3`. If the split is wanted, tell me before M1 and I will make
   three PRs and tags `tf-base-3..5`.
4. `TF_DEV_TESTS` availability in the fork is unverified (Step 0). If it does not exist I add a small CMake option;
   this is a minor addition outside the design's file list.
5. Design file:line references are from `tf-base-2`; Step 0 re-checks them.
6. M3 and M4 add an unregistered-class cleanup on CS maps (inert entities). No game logic is added.

## 10. Outcome and changes after the human's review (2026-11-28)

Implemented as one fork branch `tf/p9-minimap` (commits M1 to M4, tag `tf-base-3`) and one `hl` PR.

Two visual changes requested by the human after seeing the screenshots:
1. **The zone / heading label under the minimap is removed entirely** (no cvar). Dropped with it: `CMinimapZones`
   (zone brush `func_tf_zone`, objective proximity names, compass sector names), `MinimapMath::Cardinal8`, their
   selftest cases, the inert `func_tf_zone` server class and its FGD entry. Kept: `func_bomb_target`,
   `info_bomb_target` and `info_tf_objective` (inert server classes, they feed the A/B badges), `BearingFromYaw`.
   M4 is therefore only documentation (the zone work no longer exists).
2. **View cone**: one soft warm yellow fill (additive, because the TriAPI premultiplies the colour by its alpha and
   alpha blending gave a dark opaque wedge). The map stays readable under it.

Deviations from the design, all small: the bake uses the Valve overview convention (zNear is the far end, yTop is the
lower bound, see `SetOrtho`); the compose shader is compiled with raw GL (no engine uniform table noise) from the
same `glsl/common/minimap_compose_{vp,fp}.glsl` files; the dev command `tf_test_radar` lives in `server/tf_radar.cpp`
(registered from `game.cpp`); the `tf_minimap_size/zoom/rotate/alpha` cvars are registered in `CHudMinimap::Init`.

Measured: full pass 10 to 37 ms (de_crossfire, 876x1644 texels); a band 5 to 10 ms when idle but 15 to 21 ms during a
fast climb (above the design's 10 ms target; GPU synchronised in the log); HUD draw 0.03 ms average, 0.08 to 0.13 ms
worst. Evidence and what was not run (E7): `evidence/README.md`.

## 11. Addendum: polish round (fork branch `tf/p9-minimap-polish`, tag `tf-base-4`)

Three fixes approved by the human after reviewing `tf-base-3`.

1. **Fainter view cone.** Strength is now `CONE_STRENGTH` 0.12, drawn additively with a soft wedge texture that fades
   towards the tip (warm yellow 1.0/0.88/0.45). Measured on de_crossfire (same view, build with and without cone): about
   +15 to +20 of 255 on dark, mid and bright floor alike, so contrast under the wedge is kept. Why additive and not
   alpha: the TriAPI alpha test drops texels with a low alpha (a wedge baked at 0.16 alpha did not draw at all in single
   player), and the colour is premultiplied by its alpha, so a low-alpha fill came out as a dark wedge.
2. **Band redraw during a fast climb.** Finding: the 15 to 21 ms were not bake cost. The bake is cheap (CPU about 1.3 ms,
   GPU 0.4 to 2 ms by timer query). With vsync on, the first draw of a bake waits for the previous frame to finish
   (about 14 ms); that wait was logged as bake time (the build before logged the same with vsync on; with `gl_vsync 0`
   the same climb showed 2 to 6 ms). Chosen approach: (a) the developer log drains the queued frame before it starts the
   clock and also prints the GPU time (timer query), so the log shows the bake alone, and (b) the pre-warm is
   direction-aware (the band the player is moving towards first, with a large cache also the one after it), so the next
   band is ready before the switch. Not chosen: cheaper pass, frame spreading, disk cache (nothing to save: the real cost
   is already small). Result: during the climb avg 3 ms and worst 8 ms (none above 10 ms); only the first bake after a map load is slower (8 to 22 ms in the runs, cold shaders and targets). Numbers
   before and after: `evidence/band-timing-before-after.txt`. The release build (log off) is unchanged except the
   pre-warm order; the frame-queue wait is not our cost and cannot be removed by the minimap.
3. **Smooth edges.** Every shape is now a quad textured with a small RGBA mask whose alpha falls off over about
   1.2 px (circle, diamond, notched arrow, triangle built at VidInit from signed distances); the rim and the ticks are
   strips with a soft cross-section profile texture; the cone is a wedge texture rebuilt when the FOV changes; the disc
   has 96 segments and its edge sits under the soft rim. N/E/S/W and badge letters are the engine font (already smooth).
   Checked at 1920x1080 and 1280x720 with sizes 128, default (0.24 of the height) and 480. Limit: the TriAPI alpha test
   cuts the faintest part of a feather, so edges are smooth but not a perfect gradient. Zoomed pairs in `.tools\p9`.

Not verified: a second real client (E7, still not run), any resolution other than the two above, and MSAA on/off
(the shapes do not depend on it).
