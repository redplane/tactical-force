# P15az.2 evidence

Test build (`TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` a scratch folder, worktree dist, 1600x900). Full-size screenshots stay in
`D:\big-projects\hl\.claude\worktrees\agent-a8d28249414fbb470\.tools\shots` (not committed). Run scripts in `cfg/`.

| Run | Screenshot | Shows |
|---|---|---|
| `tf_hud_selftest` | engine log | every `PASS score panel: ...` line (11), 0 FAIL in the whole suite |
| de_dust2_cz MP, round 1 | `bd-1-round1-sf0-9-reb0.png` | top centre `SF 0 / 9 / REB 0`; bottom clock 02:20 and "BEST OF 9" unchanged |
| after `tf_dev_round_restart rebel` | `bd-2-after-rebel-win-reb1.png` | `SF 0 / 9 / REB 1`, MISSION SUCCESS |
| after `tf_dev_round_restart sf` | `bd-3-after-sf-win-1-1.png` | `SF 1 / 9 / REB 1` |
| team deathmatch (`+tf_mode tdm`, fy_dust_c11) | `tdm-unchanged.png` | `SF 9 / 100 / REB 12`, clock 09:49 at the bottom: unchanged |
| plain classic MP (fy_dust_c11) | `classic-mp-fy-no-display.png` | no top-centre display (per the 2026-12-12 decision) |
| SP fy_dust_c11 | `sp-fy-no-display.png` | no display |
| real build (`TF_EXPECT_KIND=game`) | engine logs | SP and MP load and quit, no `Host_Error` |

Not captured: the Tab scoreboard under the display (`+showscores` from a cfg shows nothing in an unattended run); its offset follows the same
`PanelFor` result as the display and is pinned by the existing `TestScoreboardBelowScore`. fy_/aim_/cs_ show no display until the team-round task adds
its mode to `PanelFor`.
