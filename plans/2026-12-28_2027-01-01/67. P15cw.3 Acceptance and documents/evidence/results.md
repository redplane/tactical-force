# P15cw.3 acceptance results (latest main, tf-base-478; test build, scratch TF_LOADOUT_DIR, own worktree and dist)

Map de_dust2_cz, listen server host (human) + 6 bots, `tf_mode zombie`, countdown 12 s, `mp_roundtime 1`. Logs in this folder.

- **65 knockback** (`natural-classic-3-rounds.txt`, `natural-nemesis-rounds.txt`, `stages-*.txt`): Classic bullet 30 dmg = 265.7 u/s (rifle), 18-19 dmg SMG/pistol 143-151 (linear), sniper 73 dmg = 318.9; `stages-knock-guns.txt`: close M3 pull 465.1, AWP 318.9, Glock <= 212.6; `tf_test_zombie knock` 12/0 (shove 265.7, explosion 354.3, quarter floor 66.4, stagger key `tfzk` on then off, run a fifth = 50 u/s; the 0.3125 s stagger end checked by `knock check`); Nemesis rounds: every shove `scale=0.80 stagger=0` (rifle 212.6, sniper 255.1).
- **66 spare floors** (`spare-floors-ammo-stage.txt`, `tf_test_zombie ammo`, all cases PASS): `TFMAG zombie-floor` 5.56 = 90, 7.62x39 = 90, 7.62 NATO = 90, 9x19 = 120, 12-gauge = 56; Glock + MP5 stay 190; M3 + Serbu 56; packs added on top (12-gauge 64, 5.56 150).
- **68 infection drop** (`natural-classic-3-rounds.txt`): `TFZOMBIE infect-drop why=first` and `why=infect` with 2 boxes each, in 4 Classic rounds; `natural-nemesis-rounds.txt`: no `infect-drop` line (Nemesis keeps the removal). `stages-infectdrop-knock.txt`: `tf_test_zombie infectdrop` 11/0; the boxes carry the 90 rounds of 5.56 and 60 of .45 ACP (the P15cw.2 floor and the drop together), a zombie takes nothing, a second human picks the M4A1 box up (`TFDROP box taken`, `box ammo: 556nato 90 of 90`).
- Classic rounds 1-4 and Nemesis rounds 1-2 ran with no Host_Error / FAIL.
- Known nuance (65, recorded): a 30-damage shotgun pull (232.5 u/s) is below a 30-damage rifle bullet (265.7); the shotgun is above every kind from 60 damage up.
- Not done: Mix, a second human client (host human + bots only), as the run was kept short.
