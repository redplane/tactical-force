# P15s - Team Deathmatch: implementation plan

Developer, 2026-12-04. The coordinator approved going straight through on the human's behalf; the architect's defaults stand (a protected player's damage still counts; per-player frags reset at each match restart; dropped weapons keep the 120 s lifetime). Design: `architecture-design.md` (READY).

## Branches / PRs

- Fork `redplane/PrimeXT`: branch `tf/p15s-team-deathmatch` from `tf-base-137`, PR into `master`, merge (merge commit), tag `tf-base-138` on the merge commit.
- `hl`: branch `features/p15s-team-deathmatch` from `main` (worktree `D:\big-projects\hl-p15s`): this folder (description, design, plan, evidence), the `game/primext` gitlink bump to `tf-base-138`. No engine change, no FGD / back-weapon / ground-row change (no weapon, no NPC).

## Changes (fork, `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_game_mode.{h,cpp}` | `Mode::TeamDeathmatch = 2`; words `tdm`, `teamdeathmatch`; `Name`; `HasTeams(Mode)`; `Resolution::requested`; SP downgrade of TDM. |
| `game_shared/tf_tdm_rules.{h,cpp}` (new) | Pure rules: clamps, `ScoreFor`, `MatchScore`/`AddKill`, `Decide`, `RespawnDue`/`RespawnCountdown`, `Protected`, `DamageBlock`, `GlowColour`/`HudColour`. |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | add `tf_tdm_rules.cpp`. |
| `server/gamerules/tf_team_mode.{h,cpp}` (new) | `CTeamModeBase`: the team machinery and round tools moved unchanged out of `CBombDefuseMode`. |
| `server/gamerules/tf_mode.{h,cpp}` | `CBombDefuseMode` derives from the base (bomb events, C4, rounds, CS win table stay); `IsSpawnProtected`; `Create` for TDM; dev commands via `CTeamModeBase::Active()`. |
| `server/gamerules/tf_tdm_mode.{h,cpp}` (new) | `CTeamDeathmatchMode`, cvars `mp_tdm_timelimit` / `mp_tdm_killlimit`, test-build dev commands and `tf_test_tdm`. |
| `server/gamerules/gamerules.cpp` | SP downgrade log names the requested mode. |
| `server/user_messages.cpp` | `TFRound` size 8 (+ kill limit). |
| `server/bot/tf_bot_perception.cpp` | a protected enemy is not picked as the fight target. |
| `client/hud.h`, `hud_round_clock.cpp`, `hud_panels.{h,cpp}`, `hud_panels_draw.cpp` | `m_tfKillLimit`; TDM clock + score frames + limit label (`LayoutTdm`, `HUD_DrawTdmScorePanel`). |
| `client/scoreboard.cpp` | `HasTeams` rows, team score in the kills column. |
| `client/render/gl_studio.h`, `gl_studio_draw.cpp`, `gl_studio_init.cpp`, `client/studio_material.h` | glow-shell pass. |
| `game_dir/glsl/forward/glow_studio_{vp,fp}.glsl` (new) | glow-shell shader. **Deviation from the design:** a small separate shader pair instead of a `GLOW_SHELL` directive in `scene_studio_*` (the uber shaders carry lighting, shadows and parallax a shell does not need; the depth-pass shader pattern is reused). |
| `client/tf_mode_selftest.cpp`, `client/hud_panels_selftest.cpp` | new checks only. |
| `TACTICAL_FORCE.md` | "Team deathmatch (P15s)"; "Game modes" table. |

## Test cases

Client self-tests (test build): `tf_mode_selftest` `TestModeTdmSetting`, `TestModeTdmResolve`, `TestTdmClamps`, `TestTdmScoreFor`, `TestTdmMatchScore`, `TestTdmDecide`, `TestTdmTiming`, `TestTdmDamageBlock`, `TestTdmColours`; `tf_hud_selftest` `TestTdmLayout` (640x480, 1600x900, 1920x1080, 3840x2160). Server `tf_test_tdm`. Regression in the same build: `tf_mode_selftest`, `tf_hud_selftest`, `tf_bomb_selftest`, `tf_bot_selftest`, `tf_test_round`. Cases per branch are those of the design (section 6).

Logged runs (test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, own dist): T1 kill limit and restart, T2 time win, T3 tie-break, T4 0-0 draw, T5 7 s respawn and USP loadout, T6 protection and both glow colours (screenshots), T7 `jointeam`, T8 SP fallback, T9 bomb-defuse regression, real-build smoke. Only one human client is available to the agent, so the "second human sees mission_failed" check of T1 is covered by the log (`TFMISSION ... success=1 failed=0` counts humans per team); the host is shown the winning side.

## Existing tests touched

None (checks only added; the `TFRound` size is asserted nowhere).

## Database / environment

No database, no new environment variable. New server cvars `mp_tdm_timelimit` (10), `mp_tdm_killlimit` (100); test-build only `tf_dev_tdm_protect_seconds`, `tf_dev_glowshell_units`.

## Conventions

No new standing convention (CLAUDE.md and the agent wiring blocks are not changed).

## Result (2026-12-04)

- Fork PR redplane/PrimeXT#139 merged, tag `tf-base-138` on the merge commit `c9f61b90`.
- Self-tests (test build): 4114 passed, 0 failed across the 18 suites (new: `tf_mode_selftest` 75 -> 115, `tf_hud_selftest` 163 -> 169, `tf_test_tdm` 10). Runs T1 to T5, T7, T8, T9 and the real-build smoke are in `evidence/`.
- Deviations from the design: (1) the glow shell uses its own small shader pair `glow_studio_{vp,fp}.glsl` instead of a `GLOW_SHELL` directive in the scene studio shaders; (2) the second-human check of T1 is covered by the `TFMISSION` counts (one human client); (3) T6's "shoot a protected enemy" is the real bot fire at the protected host (`TFTDM damage blocked ... victim-protected`) plus `tf_test_tdm`; (4) `TFBOT friendly-damage` lines occur in TDM (attempts on a dead teammate's body, no damage), see `evidence/README.md`.
