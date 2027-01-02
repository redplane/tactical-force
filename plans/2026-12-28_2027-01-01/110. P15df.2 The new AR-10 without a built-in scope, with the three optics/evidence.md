# Evidence - 110. P15df.2 The new AR-10 without a built-in scope, with the three optics

Build: PrimeXT `tf-base-517` + `tf/p15df2-ar10-bare` (tag `tf-base-518`). Test build, own worktree and dist (`D:\big-projects\p15df-hl`), `TF_LOADOUT_DIR` a scratch folder, 1600x900 via `scripts\run.bat`, `de_dust2_cz`.

- **Bare AR-10 (`.tools/ev-z3.log`):** the right button pressed three times gives no `TFSCOPE` line, `fov=0`, `TFATTACHTEST stage=weight` maxspeed 132.890, weightKg 3.90; it fires normally.
- **Optics (`.tools/ev-z3.log`):** ACOG `TFSCOPE zoom=1 fov=55`, 8x `zoom=1 fov=40`, 16x `zoom=1 fov=40` then `zoom=2 fov=20`; a shot at level 2 keeps FOV 20 (no drop, semi-automatic); the 16x zoomed speed 111.046 u/s = today's AR-10; a dropped AR-10 + 16x keeps the item in its ground tag (`tag=0x20d4`, item bits 3).
- **MP, Team Deathmatch Gun game, 3 bots (`.tools/ev-m2.log`):** `TFVARIANT pool n=30`, `TFATTACHTEST stage=pool n=30 want=30 pass=1`, forced rolls `TFVARIANT draw ... gun=weapon_ar10 variant=16x` and `variant=ACOG`.
- **Fits:** first person and third person of the bare AR-10 and with each optic judged on screenshots: the designer's `scope_mount` seats the 16x at identity; the ACOG (1.15) and the 8x (0.525 view, 0.97 player) sit on the rail. The old `ground` and `backWeapon` rows still seat the new p_ (back: right side, behind-right; floor: standing and side view) and `TestBackPenetration` passes for the AR-10.
- **Self-tests (`.tools/ev-st110.log`):** scope 198/0, attach 141/1 (the known MP7 p_ seat check), weapons 1312/0, accuracy 416/0, crosshair 222/0, killcam 341/0, loadout 659/0, gungame 84/0, meter 61/0; trigger 994/2, player_anim 193/2, weapon_anim 198/1, viewmodel_style 91/1: the remaining failures are all the designer's new Dragunov model (task 111), none is the AR-10.
- **Import:** the six sounds are installed by the new `TF_AR10T_SOUND_DIR` block. The requirement's output hashes for `cloth` and `cliptap` are the designer's plain-average conversion; the importer's own converter (which keeps the loudness, used for every converted sound) gives other bytes, so the block pins the importer's output hashes (927d62a9..., 28348a57...), the sources pins are the requirement's.

## Video (`D:\big-projects\p15df-hl\.tools\clips\p15df2\`, git-ignored)

Made from per-frame engine screenshots at `sys_timescale` 0.15 (`scripts\make-clip.py` method: the desktop cannot be captured without showing the human's screen), 1280x720 H.264. **The sound is mixed from the game's own wav files** (the six AR-10 sounds and the fire sound) at the times of the model's sequence events read from the engine log (`TFVMANIM` times plus the QC event frames), and the zoom clicks at the press; it is not a live capture of the game's audio output.

1. `ar10-firstperson.mp4`: `draw_initial`, three shots, `reload` (rounds left), 30 rounds fired unseen, the last round (`shoot_empty`, the bolt locks back), `reload_empty`.
2. `ar10-bare-nozoom.mp4`: the bare AR-10, the right button three times (nothing), a hip shot, the hip crosshair.
3. `ar10-optics.mp4`: ACOG 55, 8x 40, 16x 40 / 20, a shot at level 2 keeping the zoom, off.
4. `16x-other-guns.mp4`: the 16x on the M4A1 (40 / 20 / off), the AWP (a shot at 20, the zoom drops and returns to 20 after the bolt) and the MP7.
5. `ar10-thirdperson.mp4`: the p_ model in hand (bare, with the 16x), on the back and on the floor.
