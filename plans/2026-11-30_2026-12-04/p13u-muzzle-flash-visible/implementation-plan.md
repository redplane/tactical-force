# P13u implementation plan and results: the first-person muzzle flash is visible at real speed

Task given directly by the human ("I still can't see the muzzle flash", USP and AUG on fy_dust_c11, cl_lw 1, gl_renderer 1, 1600x900); no architect pass, no separate approval (coordinator, 2026-11-30). Follow-up of P13t.

## Plan
Find at real speed (timescale 1, default life) why P13t's flash was not seen, fix it, verify with real-speed captures, merge, tag `tf-base-70`, rebuild `dist\x64` if no xash3d.exe runs.

## Findings (real speed, fps_max 60, default life, USP; 12 consecutive screenshots around one shot)
- **Baseline (tf-base-69):** the first frame after the shot shows the dynamic light lighting the wall, no sprite in any of the 12 frames (`.tools\p13u\rt_usp_before.jpg`).
- **Cause:** the flash was one temp entity with `die = time + 0.015`. At 60 fps or less the frame time (16.7 ms or more) is above that, so the engine freed the entity at the next update before it was ever rendered. The P13t screenshots used `host_timescale 0.1` and a 0.3 s life, which hid it. Not culling, not the depth order, not size: the entity never reached the renderer; the cl_lw path is the same studio event.

## Fix (fork PR #71, tag `tf-base-70`)
- `kLifeSeconds` 0.045 s (about 3 frames at 60 fps).
- The first-person flash is no longer one temp entity: `HUD_MuzzleFlash` records it (`g_vmFlash`) and `HUD_CreateEntities` rebuilds a sprite every frame (`TF_VmFlash_Frame`) at the view model tip, which the renderer tracks every frame while a flash lives (`m_trackTip`), so it follows the recoil and the view. `EF_NODEPTHTEST` draws it over the view model. Other shooters keep the temp entity path with the same life.
- `tf_muzzle_debug 1` prints `TFMUZZLE vm flash drawn N frames in S s`.

## Results
- Frames drawn per flash (`evidence/p13u_fr.txt`): 144 fps 3 to 6 frames in 0.046 to 0.049 s; 30 fps 1 frame (a 33 ms frame; the flash is visible on it).
- Real-speed captures after the fix (`.tools\p13u\rt_after_weapons.jpg`, `review\<n>_<weapon>_frame0.jpg`): the first frame after the shot shows a bright flash at the barrel tip, over the gun, for the USP, AUG, M3, MP7, FAMAS and P90; sizes follow the class (pistol smallest). The screenshot rate (about one frame per 70 ms) shows the flash on one captured frame, as the log says 1 to 6 drawn frames. FAMAS: the flash sits at the front of the receiver, not behind it. P90: not smeared, a round glow above the front of the gun.
- Tests: tf_weapons_selftest 742, accuracy 300, scope 127, crosshair 197, minimap 48, hud 147, trigger 380, player_anim 126, occlusion 54, all 0 failed. Clean x64 dev and release builds.

## Addition from the human: no flash while zoomed (fork PR #72, tag `tf-base-71`)
"not to display the muzzle flash when weapon is zoomed." While the local player is zoomed (any scoped weapon, any zoom level: `TF_ScopeOverlayActive()`), the view model fires **no flash sprite, no muzzle light and no muzzle smoke** (events 5001, 5011, 5021, 5031 and the smoke events 5007, 5008). Chosen: the light and the smoke go too, because they are part of the same flash and would show as a glow and a puff in the scope view. A flash that is alive when the zoom starts ends at once. Other players still see the zoomed shooter's third-person flash (his own model events are untouched). Logged as `TFMUZZLE skipped zoomed (event N)` with `tf_muzzle_debug 1`.
- Check: `SuppressedZoomed` in `TestMuzzleFlash` (tf_weapons_selftest 743 passed, scope 127 passed).
- Real speed (fps_max 60), AUG: unzoomed shot shows the flash at the tip; zoomed shot shows no flash, light or smoke and nothing in the scope overlay (`.tools\p13u2\zoom_vs_unzoomed.jpg`, rows 1 and 2: AUG unzoomed then zoomed; rows 3 and 4: AR-10, whose captured unzoomed frames missed the flash by timing but the log shows it; `evidence/p13u2_z.txt`).
