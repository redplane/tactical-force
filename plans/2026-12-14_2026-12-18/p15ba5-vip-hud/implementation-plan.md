# P15ba.5: VIP feedback on HUD and scoreboard: implementation plan

Branches: fork `tf/p15ba5-vip-hud` from `tf-base-214` (PR into `master`, tag `tf-base-215`); hl `features/p15ba5-vip-hud` from `main` (gitlink bump). Design: `architecture-design.md` (approved 2026-12-13, OQ-5.1 and OQ-3.4 defaults).
Database: no change. Environment variables: none. Cvars: none. FGD: not touched (no new weapon).

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_vip_rules.{h,cpp}` | `RoundStartText( forTheVip )`, `RoundEndText( why )`, `ShowsVipMarker( tfMode, vipIndex, playerIndex )` |
| `server/user_messages.{h,cpp}` | `gmsgTFVip`, `REG_USER_MSG( "TFVip", 1 )` |
| `server/gamerules/tf_team_round_mode.{h,cpp}` | new empty virtual `OnRoundLive()`, called at the end of `GoLive` |
| `server/gamerules/tf_vip_mode.cpp` | `SendVip`, `AnnounceVip`; `OnRoundBegun` (TFVip + the centre print), `OnRoundLive` (print again when the freeze lasted more than 3 s), `OnRoundReset` (TFVip 0), `OnRoundEnded` (D2 text), `SendModeState` (late joiner); test stage `hud` |
| `client/hud.{h,cpp}`, `client/hud_msg.cpp` | `m_tfVipIndex`, `MsgFunc_TFVip` (hooked), cleared by `TFMode` and `VidInit` |
| `client/scoreboard.cpp` | "VIP" in amber, right-aligned left of the kills column, on the VIP's row (mode 5 only) |
| `client/tf_vip_selftest.cpp` | `TestVipTexts`, `TestVipMarker` |
| `TACTICAL_FORCE.md` | section "VIP feedback on the HUD and the scoreboard (P15ba.5)" |

## Tests

`tf_vip_selftest` (7 new checks: exact strings, one `%s`, end texts, nullptr for every other `Why`, marker true / false cases, wire value 5); `tf_test_vip hud` stage. Existing tests touched: none.
Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=.tools\loadout\p15ba5`, `TF_NO_MOUSE=1`, 1600x900): `evidence/*.cfg` and extracts; screenshots under `.tools/shots/p15ba5` (not committed).

## Results (implemented 2026-12-13)

- Self-tests: `tf_vip_selftest` 58 passed, 0 failed, 0 skipped (7 new). Test and real x64 builds clean.
- MP as_oilrig, host + bots (`p15ba5_shots.cfg`, `extract-shots.txt`): "<name> is the VIP" on the non-VIP's screen (bot VIP), "You are the VIP. Reach the escape zone!" on the VIP's (host VIP); the tab scoreboard shows amber "VIP" on the right row in both; `tf_test_vip escape`: "The VIP has escaped" + MISSION SUCCESS; `kill`: "The VIP has been assassinated" + MISSION FAILED, the marker stays on the dead VIP; `tf_dev_round_time 1` (VIP alive): only MISSION FAILED, no text (OQ-5.1); with `mp_freezetime 8` the print comes at the round start and again at the Freeze -> Live change (`TFVIP announce` twice, shots).
- Late joiner (second game started with `run.bat` and `connect 127.0.0.1` into the running round, `p15ba5_late_*.cfg`): the client console shows `TFVIP client vip=2` and its scoreboard shows the marker on the VIP's row, no round-start print.
- Regression de_dust2_cz (`extract-dust.txt`): no TFVIP line, no VIP text or marker, mission images as before.
- Real-build smoke (`extract-real-mp.txt`, `extract-real-sp.txt`): MP as_oilrig: `TFVIP announce`, `TFVip` received, marker visible on the scoreboard; SP as_oilrig plays classic (no TFVIP line); no `Host_Error` in any run.
- Deviations: the "scoreboard on both clients" shots use the host and one late client (the VIP was a bot or the host in the same run) instead of two clients at the round start; the marker keeps the design position (just left of the kills column), so a name longer than about 12 characters runs under it (cosmetic, not tuned).
