# P15ak: XM1014 on the 14-animation shotgun set (record)

Asked by the human on 2026-12-08: "I want to bring the new xm1014 to xm-1014 in this game, build the weapon then start the game for me".
Done directly on the P15ai (M3) template, with no product-owner or architect gate, by the human's choice. The human played it in game and
approved it ("Looks good to me, merge code").

## Model

The human's `D:\big-projects\tactical-force\skins\build_xm-1014\v_xm-1014.mdl` (folder and files renamed from `xm1014` the same day;
the QC `$modelname` and the stored MDL name are `v_xm-1014.mdl`). It has 14 sequences: idle 14 frames at fps 0, idle_empty 14 at fps 0,
draw 46/30, draw_initial 51/30, draw_empty 46/30, shoot 14/30, shoot_empty 14/30, start_reload 21/30, start_reload_empty 21/30,
insert 17/35, end_reload 32/30, end_reload_empty 37/30, holster 14/30, holster_empty 14/30. The model plays its sounds from baked paths:
`weapons/de_deploy.wav`, `weapons/xm_cock.wav` and `weapons/xm1014_insertshell.wav`, already installed by the P14l rows. The skins folder has no p_ model, so the
download's p_ stays (installed as `p_xm-1014.mdl`).

## Changes

- **Fork (`redplane/PrimeXT#168`, `tf-base-167`):**
  - `XM1014_CODE "xm-1014"` and `XM1014_V_MODEL`.
  - `XM1014_SHOTGUN_ANIMS true` in the registry row.
  - `CXM1014WeaponContext` runs on the M3 code path:
    - draw, shoot, idle and holster by name;
    - reload stages timed from the model (`ReloadTiming()`);
    - the "started empty" flag `m_fReloadFromEmpty` is latched and sent in iuser3 bit 1;
    - `xm1014::kReloadRules { true }`: a pull during the start lets it finish;
    - `OnHolsterStart`: switching away mid-reload ends the reload.
  - The XM1014's own values stay: 7 shells, no chamber, 0.25 s semi cycle, shell ejected at once, its punch.
  - Removed: the `xm1014_e` index enum and the CS timings (deploy 0.75, start 0.55, insert 0.3, idle 0.75 s after a shot).
  - Tests:
    - new `TestXM1014NamedSim`;
    - `TestShotgunModelsComplete` now expects 2 rows;
    - updated `TestXM1014`, `TestXM1014Context`, `TestXM1014ModelLength` and the code lists in the npc and player_anim tests;
    - `tf_test_weaponanim` setups `xm-usp|xm-usp-empty|xm-usp-5|xm-noreserve|xm-full`.
  - Docs: `TACTICAL_FORCE.md`.
- **hl:**
  - `scripts/import-dev-assets.bat`: the XM1014 destinations under `xm-1014`, plus `call :skin xm-1014`.
  - `scripts/run.bat`: a warning when the XM1014 assets are missing.
  - `content/tactical-force/sprites/weapon_xm1014.txt`: new sprite paths.
  - The "Shotgun animation set" rule in `CLAUDE.md` and in the three agent files now names the XM1014.
  - `content/tactical-force/data/weapons/weapon_xm1014.json` is kept unchanged: the p_ model is the same file.
  - The gitlink is bumped to `tf-base-167`.

## Behaviour changes (from the new model and the shotgun-set rule)

- Draw takes 1.5 s (1.67 s the first time) instead of 0.75 s: the model's length.
- A pull during `start_reload` / `start_reload_empty` lets the start finish, then the end animation plays. Before, it cut straight to the end.
- The end animation follows the shell count when the reload started (`end_reload_empty` after a reload from empty).

## Results

- Test build, SP `de_dust2_cz`: all 21 `*_selftest` suites 0 failed. Counts: tf_accuracy 339, tf_bomb 288, tf_bot 391, tf_corpse 35,
  tf_crosshair 211, tf_eye 71, tf_grenade 179, tf_hud 192, tf_meter 61, tf_minimap 122, tf_mode 165, tf_nav 145, tf_npc 372,
  tf_occlusion 54, tf_player_anim 180, tf_scope 139, tf_studio_blend 19, tf_trigger 680, tf_view_tilt 23, tf_weapon_anim 139,
  tf_weapons 965.
- The 21 P15ak checks pass on the installed model, with no XM1014 test skipped. The back-weapon fit for `xm-1014` passes too.
- The real build (`TF_TEST_BUILD=OFF`) compiled cleanly (not installed and not run: the human's dist keeps the test build).
- The human played it in game and approved it.

## Not done

- No separate multiplayer evidence run and no screenshots. The weapon code is shared by single-player and multiplayer, and the human
  checked it live.
- The worktree build could not finish (vcpkg's registry fetch from GitHub stalled). The checked builds were made in the main checkout
  from the same diff.
