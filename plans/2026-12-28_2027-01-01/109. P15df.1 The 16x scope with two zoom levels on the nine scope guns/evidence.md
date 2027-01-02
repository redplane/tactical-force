# Evidence - 109. P15df.1 The 16x scope with two zoom levels

Test build, own worktree and dist (`D:\big-projects\p15df-hl`), `TF_LOADOUT_DIR` a scratch folder, 1600x900 via `scripts\run.bat`, `de_dust2_cz`.

- **Cycle (SP, M4A1 + 16x):** `TFSCOPE zoom=1 fov=40`, `zoom=2 fov=20`, `zoom=0`, `zoom=1` on client and server, a shot at 20 kept FOV 20, a reload from 20 gave 0.
- **AWP + 16x at level 2 (`.tools/ev-z2.log`):** `zoom=1`, `zoom=2`, `TFSCOPE zoom=0 (shot)`, `TFSCOPE resume fov=20` on both sides, holster -> 0; weight stage: maxspeed 120.903 (6.5 + 0.6 kg).
- **MP (listen server, Team Deathmatch, Gun game, 3 bots; `.tools/ev-m1.log`):** `TFVARIANT pool n=27`, `TFATTACHTEST stage=pool n=27 want=27 pass=1`, a bot drew `gun=weapon_scout variant=16x`, forced Gun game roll `TFVARIANT draw ... gun=weapon_m4a1 variant=16x`.
- **Fits:** the nine `mounts.scope.16x` rows are the design's starting rows (the 16x seated like the ACOG, 0.868 x the ACOG scale, the Scout its own); judged on first-person and third-person screenshots of each gun: the clamps sit on the rail of all nine guns, no float, no sink. **For the human:** at true size the 16x overhangs the TMP and the MP7 (it is a long scope); kept at true size, not shrunk (P15db.7 D3).
- **Self-tests (`.tools/ev-st109.log`):** scope 197/0, attach 141/1 (the known MP7 p_ seat check), weapons 1312/0, accuracy 416/0, crosshair 222/0, killcam 343/0, loadout 659/0, gungame 84/0, meter 61/0. Trigger, player_anim, weapon_anim and viewmodel_style fail only on the designer's new AR-10 / Dragunov models that the skins folder already holds (tasks 110 and 111 fix those pins).
