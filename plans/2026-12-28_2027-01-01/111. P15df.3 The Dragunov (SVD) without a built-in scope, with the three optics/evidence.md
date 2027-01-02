# Evidence - 111. P15df.3 The Dragunov (SVD) without a built-in scope, with the three optics

Build: PrimeXT `tf-base-518` + `tf/p15df3-dragunov-bare` (merged as `tf-base-520`, after another task's `tf-base-519`). Test build, own worktree and dist (`D:\big-projects\p15df-hl`), `TF_LOADOUT_DIR` a scratch folder, 1600x900 via `scripts\run.bat`, `de_dust2_cz`.

- **Bare Dragunov (`.tools/ev-z4.log`):** the right button gives no `TFSCOPE` line; `TFATTACHTEST stage=weight` maxspeed 132.141, weightKg 4.10; it fires normally.
- **Optics (`.tools/ev-z4.log`):** ACOG `zoom=1 fov=55`, 8x `zoom=1 fov=40`, 16x `zoom=1 fov=40` then `zoom=2 fov=20`, a shot at level 2 keeps the zoom; the 16x zoomed speed 110.410 u/s = today's Dragunov (4.7 kg).
- **MP, Team Deathmatch Gun game, 3 bots (`.tools/ev-m3.log`):** `TFVARIANT pool n=33`, `TFATTACHTEST stage=pool n=33 want=33 pass=1`, forced rolls `TFVARIANT draw ... gun=weapon_dragunov variant=16x` / `ACOG` / `Default`.
- **Fits:** first and third person of the bare Dragunov and with each optic judged on screenshots (the AR-10's starting rows seat the optics on the rail adapter at this model's scale); the `backWeapon` row was refitted for the new p_ (`tf_dev_backweapon_fit dragunov`: nearest gap 0.50 u, flat side 3.1 degrees, 249 overlapping cells) and the `ground` row re-started (`tf_dev_groundweapon_start dragunov`), both judged on the right-side, behind-right and floor screenshots.
- **Self-tests (`.tools/ev-st111.log`):** scope 201/0, attach 141/1 (the known MP7 p_ seat check), weapons 1312/0, accuracy 416/0, crosshair 222/0, trigger 996/0, killcam 339/0, player_anim 195/0 (2 skipped), weapon_anim 199/0, viewmodel_style 92/0, loadout 659/0, gungame 84/0, meter 61/0. Real-build smoke on `de_dust2_cz`: `logcheck: engine log OK`.
- **Import:** the six SVD sounds come from the new `TF_SVD_SOUND_DIR` block (the folder name holds `(1)`: copied through a plain temporary folder). The importer's own converter is used; cloth and clipin are byte-identical to the designer's copies, the others differ in bytes (the converter keeps the loudness), so their output pins are the importer's; `forward.wav` is a plain row. The download's `p_g3sg1.mdl` row is removed: the designer's `p_dragunov.mdl` (`call :skin dragunov`) is the only p_.

## Video (`D:\big-projects\p15df-hl\.tools\clips\p15df3\`, git-ignored)

The same method and the same soundtrack rule as task 110 (per-frame screenshots at `sys_timescale` 0.15; the sound is mixed from the game's own wav files at the model's sequence-event times, the zoom clicks at the press).

1. `svd-firstperson.mp4`: `draw_initial`, three shots, `reload`, the last rounds (the bolt locks back), `reload_empty`.
2. `svd-bare-nozoom.mp4`: the bare Dragunov, the right button three times (nothing), a hip shot.
3. `svd-optics.mp4`: ACOG 55, 8x 40, 16x 40 / 20, a shot at level 2 keeping the zoom, off.
4. `svd-thirdperson.mp4`: the p_ model in hand (bare, with the 16x), on the back and on the floor.
5. `svd-holdopen-rightside.mp4`: third person from the right, loaded (bolt carrier forward) then empty (bolt carrier locked back, the ejection port open), then two more angles.
