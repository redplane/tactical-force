# P15ba.7 implementation plan

Branches: fork `tf/p15ba7-hud-armour` from `tf-base-217` -> PR to PrimeXT master -> tag `tf-base-218`; hl `features/p15ba7-hud-armour` bumps the gitlink and commits this folder + features.md row.

## Changes (fork, game/primext)
- server/user_messages.{h,cpp}: register `Battery` (2 bytes), `gmsgBattery`.
- server/player.{h,cpp}: `m_iClientBattery`, reset to -1 in the `m_fInitHUD` block of UpdateClientData (join, respawn, map change, load); UpdateClientData sends the armour (0 when dead) when it changes. Shared by SP and MP.
- client/health.{h,cpp}: `m_iArmor`, `MsgFunc_Battery`, cleared in Init / Reset (ResetHUD) / VidInit; passed to the panel.
- client/hud_panels.h, hud_panels_draw.cpp: `kArmorPlaceholder` removed; `HUD_DrawHealthPanel` takes the armour, drawn through `DisplayValue` (0..1000 clamp). `tf_hud_test` still overrides ac.
- client/hud_panels_selftest.cpp: new `TestArmourReadout` (shown value, clamp 0/1000, reset on Reset and VidInit). No existing check pinned "AC always 0" in code; no existing test changed.
- TACTICAL_FORCE.md: P12f placeholder sentence updated.
- Spectator: only the local player's own message is used (anti-wallhack); a dead/spectating own player reads 0.

## Tests
tf_hud_selftest (new checks), tf_vip_selftest unchanged; test build + real build clean; evidence: MP as_oilrig (0, VIP 200, after tf_test_hurt), SP armour give; real-build smoke.
No DB, no env vars, no FGD change.

## Result
Fork PR redplane/PrimeXT #219, tag `tf-base-218`. Also added: test-build command `tf_test_armour <client#> <amount>` (game.cpp, TF_DEV_TESTS) for the SP armour give (the game has no item_battery).
Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=.tools/loadout/p15ba7`, `TF_NO_MOUSE=1`, 1600x900; cfgs and extracts in `evidence/`; screenshots under `.tools/shots/p15ba7`, not committed):
- MP as_oilrig (`p15ba7_mp.cfg`): Rebel, no armour AC 0 / HP 100 (`mp_23.png`); host as VIP at round start AC 200 (`mp_24.png`); after two `tf_test_hurt 1 30` AC 176 / HP 88 (`mp_25.png`); after `kill` and respawn AC 0 (`mp_26.png`).
- SP fy_dust_c11 (`p15ba7_sp.cfg`): `tf_test_armour 1 60` AC 60 (`sp_1.png`), `tf_test_hurt 1 20` AC 52 / HP 96 (`sp_2.png`).
- `tf_hud_selftest` 222 passed, 0 failed (new TestArmourReadout); `tf_vip_selftest` 72 passed, 0 failed.
- Real build smoke (`p15ba7_real.cfg`, `TF_EXPECT_KIND=game`): SP fy_dust_c11 and MP as_oilrig start, run and quit, no Host_Error / Sys_Error.
