# P15ba.2: VIP rounds: implementation plan

Follows `architecture-design.md` (READY, human approved 2026-12-13, plan gate delegated). Worktree `D:\big-projects\hl-p15ba1` (reused, branch `features/p15ba2-vip-rounds`),
fork branch `tf/p15ba2-vip-rounds` from `tf-base-212`; PR into the fork `master`, tag `tf-base-213`, then the `hl` PR bumping the gitlink.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_round_rules.{h,cpp}` | `Why::VipEscaped / VipAssassinated / VipNotEscaped` (appended), `enum class VipState`, `DecideVip`, `VipStateName`, three `WhyName` rows |
| `game_shared/tf_vip_rules.{h,cpp}` | `PickVip`, `GoneWhy`, `StateOf`, `GoneWhyName` (pure) |
| `server/gamerules/tf_team_round_mode.{h,cpp}` | hooks `OnRoundPrepare()` (called by `StartRound` after the clean-up, before the respawns) and `KeepsCarried( p )` (default true; `RespawnSurvivor` takes the plain respawn when false) |
| `server/gamerules/tf_mode.h` | `ITfGameMode::IsVip`, `VipIndex` |
| `server/gamerules/tf_vip_mode.{h,cpp}` | `CVipMode`: the pick (D1-D3), `VipNow` (D4), `DecideVip` (D5), escape (D6), model (D7), VIP start (D8), `KeepsCarried` (D9), logs; test build: `RunTestStage` |
| `server/tf_vip_server.{h,cpp}` (new), `server/CMakeLists.txt`, `server/client.cpp` | VIP model precache / installed flag / once-per-map missing log; `set_suicide_frame` knows `vip.mdl` |
| `client/render/gl_studio_init.cpp` | `vip.mdl` is exempt from the HL body hacks like `terror.mdl` / `sas.mdl` (the VIP model is drawn as is) |
| `server/tf_vip_test.cpp`, `client/tf_vip_selftest.cpp` | stages of `tf_test_vip` (status, pick, escape, walkin, kill, team, spot, model); `TestDecideVip`, `TestPickVip`, `TestVipStateOf` |
| `TACTICAL_FORCE.md` | "VIP assassination": the pick, the state, the decision table, the logs |

No database, API, network or cvar change. No new environment variable. No FGD change (no new weapon). No existing test changes.

## Tests

`tf_vip_selftest` (43 checks): every row of `DecideVip` (nobody on a team, Escaped with and without the clock, Dead with every Rebel dead, Alive with every Rebel dead, the VIP the last
Special Force alive, clock with the VIP alive, no VIP with clock / SF wiped / everybody dead, no Rebel on the server), the three `WhyName`s, `VipStateName`, `Decide` /
`DecideElimination` never return a VIP reason, `PickVip` (n <= 0, n = 1, n = 5, large seed), `StateOf` (every branch and `GoneWhy`), `GoneWhyName`.
`tf_test_vip` stages (`TFVIPTEST` lines) driven by the evidence runs below. Baseline comparison of the other self-tests (12 asset-dependent failures are the baseline).

## Evidence

Test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, 1600x900, no mouse capture: see `evidence/` (cfgs, logs, shots) and the PR.
Real-build smoke: SP and MP `as_oilrig`.

## Results (implemented 2026-12-13)

Fork PR redplane/PrimeXT#214 (merged, tag `tf-base-213`). Test build x64 and real build x64 both build clean.

- **Self-tests:** `tf_vip_selftest` 43 passed, 0 failed. The other 28 self-tests: identical to the tf-base-212 baseline (the 12 asset-dependent failures of task 1 are unchanged: `evidence/selftests-fails.txt`; `tf_trigger_selftest` not run, it crashes on the baseline).
- **Pick (evidence/extract-mp-pick.txt):** MP `as_oilrig +maxplayers 8`, 6 bots, host on Special Force, ten rounds with a VIP: exactly one `TFVIP pick` per round, among the Special Force players (4 candidates), humans and bots (players 1, 2, 4, 6 all picked, repeats allowed); round 1 starts with nobody on Special Force (`pick none`); the former VIP's next spawn line shows `model=sas former-vip=1`; the VIP spawns `spot=vip-start model=vip`.
- **Ends (evidence/extract-mp-ends.txt, extract-vip-kick.txt, extract-mp-images.txt):** escape (SF `vip-escaped`), a non-VIP in the zone (nothing), the VIP the last Special Force alive (round goes on), VIP killed (Rebel `vip-assassinated`, gone=killed), every Rebel dead with the VIP far from the zone (SF `rebels-eliminated`), `tf_dev_round_time 1` (Rebel `vip-not-escaped`), the VIP joins Rebel (Rebel, gone=team-change), the VIP bot kicked with the engine `tf_bot_kick sf` (Rebel, gone=disconnected). `TFVIPTEST` lines: ok for model, spot, walkin, escape, kill, team. Mission images (shots/mission-*.jpg): SUCCESS after the escape and the wipe, FAILED after the VIP death.
- **Empty Special Force (evidence/extract-mp-empty-sf.txt):** `pick none`, the clock ends the round as a draw `time-up`; the host joins Special Force and is picked at the next round start.
- **Model (shots/vip-model-beside-sf-*.jpg, `r_fullbright 1` because the map is dark):** the VIP in the black jacket and khaki trousers next to the blue-camo Special Force model.
- **SP (evidence/extract-sp.txt):** `as_oilrig` plays Classic, no `TFVIP pick`, the zone touch changes nothing, `tf_test_vip` stages say "not a VIP round".
- **Regression (extract-regress-*.txt):** `de_dust2_cz` (bomb defuse: rebels-eliminated, target-saved) and `fy_dust_c11` (elimination: rebels-eliminated, time-up draw) unchanged.
- **Real-build smoke (extract-real-sp.txt, extract-real-mp.txt):** SP and MP `as_oilrig`, no `Host_Error`; MP: round 1 `pick none`, the clock draw, round 2 `pick player=4 ... bot=1`, `spot=vip-start model=vip`.

Deviations: (1) the "spot" stage accepts 1 u horizontally and 8 u vertically (the start is 4 u above the floor, the VIP settles on it), the design said within 1 u; (2) the "never returns a VIP reason" check for `Decide` / `DecideElimination` is in `tf_vip_selftest`, not appended to `tf_bomb_selftest` (no existing test file touched); (3) a `former-vip=1` field on the spawn log of the previous VIP (to evidence D7); (4) the engine `kick` is queued behind an exec'd cfg, so the kick evidence ends the cfg with the kick and quits through a round step (`tf_dev_round_when`).
