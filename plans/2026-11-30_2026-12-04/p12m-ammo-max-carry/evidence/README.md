# P12m evidence

Dev build (`-DTF_DEV_TESTS`) of fork branch `tf/p12m-ammo-max-carry` (merged as PrimeXT #36, tag `tf-base-36`), x64, `developer 2`,
`fy_dust_c11`, scripted from cfg files (git-ignored, `.tools/p12m/`). Log excerpts only (grep of `engine.log`).

| ID | Result | File |
|---|---|---|
| E1 | Release `scripts\build-game.bat` OK; dev build OK; all self-tests pass | `E1-selftests.txt`, `E1b-trigger-after-give.txt` (the trigger suite fails 6 model-length checks if run at map load before the models are loaded; after a `give` it passes 128/0, as before this task) |
| E2 | Spawn `TFCARRY new weapon_hkusp clip=12 reserve=0->100 carry=100 cap=100` | `E3-E6-E12-sp-give-caps-nonswitch.txt` |
| E3 | `give` swaps: Colt `6 / 30`, AWP `10 / 30`, M3 `8 / 32`; each swap drops the old weapon with `reserve-kept` | same file |
| E5 | Caps (extra ammo boxes given): reserve-kept 100 (.45), 60 (.357), 60 (.338), 64 (12-gauge) | same file |
| E4 | G drop keeps the reserve (`TFDROP weapon_m3 clip=8 reserve-kept=64`), picking a box up gives no `TFCARRY` line | same file |
| E7-E9 | Armoury: USP/M3 take, `left=0`, `count=N (ignored, quantity 1)`, duplicate `32->64` take-ammo, `refuse-at-cap`, `refuse-slot-full` | `E7-E9-armoury.txt` |
| E11 | Listen server + client B: death drops AWP and USP boxes with clip only (`reserve-kept`), respawn `TFCARRY new weapon_hkusp ... 0->100`; no Host_Error | `E11-mp-death-drop.txt` |
| E12 | Holding the USP: AWP/M3 armoury or box touched -> `TFPICKUP ... still holding weapon_hkusp (no auto-switch)` | the SP files |

Not automated (needs a human in the game): E6 (impulse 101 duplicate with the real HUD), E10 (SP save/reload with hidden armouries),
the visual HUD values `12 / 100` etc., and the empty-handed pick-up deploying the weapon (no log line exists for a deploy).
