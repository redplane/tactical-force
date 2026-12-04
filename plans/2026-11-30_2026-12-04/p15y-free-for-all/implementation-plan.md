# P15y: Free-for-all mode: implementation plan

Status: PLANNED (phase 1, plan only). Contract: `architecture-design.md` (all questions Q-Y0..Q-Y12 answered 2026-12-04) and `description.txt`
(AC1..AC29). No code is written before approval. Section 8 lists the mismatches found between the two documents (none blocks the work).

## 1. Branches, worktree, PRs

- Worktree: `D:\big-projects\hl-p15y` from `origin/main` (own `dist\x64`; test build and dev assets via `scripts\import-dev-assets.bat`). Never build or
  run in `d:\big-projects\hl\dist\x64`; never touch the user's running game. Agent runs: `TF_NO_MOUSE=1`, no focus steal, `run.bat` 1600x900,
  `TF_EXPECT_KIND=test` for evidence, `real` for the smoke run.
- Fork `redplane/PrimeXT`: `tf/p15y-free-for-all` from tag `tf-base-144`; PR into `master`, merge, tag `tf-base-145`. No `Backport-of` trailer (new feature).
  Commits in slices (each builds): (1) shared rules + mode enum, (2) base split + tracker (TDM regression gate), (3) FFA mode, (4) bots, (5) HUD top
  centre + FFA HUD, (6) config file wiring, (7) docs.
- hl: `features/p15y-free-for-all` from `origin/main`; PR into `main`: gitlink bump to `tf-base-145`, `content/tactical-force/tf_modes.cfg`, this folder
  (plan, evidence). No engine change. The uncommitted `plans/.../architecture.md` edit and this folder in the main checkout are carried into the worktree
  unchanged.
- No FGD, back-weapon, ground-row, `import-dev-assets.bat`, NPC or weapon change (no weapon, model or NPC is added). No database, API or
  environment-variable change; the new server cvars are listed in 2.3.

## 2. Changes

### 2.1 Fork `game/primext` (exact files, as in design section 6)

| File | Change |
|---|---|
| `game_shared/tf_game_mode.h/.cpp` | `Mode::FreeForAll = 3`; `ffa` leaves classic, `freeforall` added; `Name` "free-for-all"; `HasTeams` / `KeepsBombSites` false; SP downgrade (`spDowngraded`, `requested`). |
| `game_shared/tf_round_rules.h/.cpp` | `Winner::Player = 4`, `WinnerName` "player". |
| `game_shared/tf_ffa_rules.h/.cpp` (new) | `ClampTimeLimit`, `ClampFragLimit`, `FragDelta`, `PlayerScore`, `Decide`, `Leader`, `WhyName`, `SpawnCand`, `PickSpawn`, `PickModel`, `kGlowWhite`, constants. Pure, no engine calls. |
| `game_shared/tf_mission_result.h/.cpp` | `ResultForFfa( isWinner, draw )`. |
| `game_shared/bot/tf_bot_knowledge.h/.cpp` | `kServerKnowMax = 8`, `EvictionRank`, rank-based `Memory::Note` eviction, `NearestK`. |
| `server/CMakeLists.txt`, `client/CMakeLists.txt` | add `tf_ffa_rules.cpp` (both); server also `tf_match_mode.cpp`, `tf_respawn_protect.cpp`, `tf_ffa_mode.cpp`. |
| `server/gamerules/tf_match_mode.h/.cpp` (new) | `CMatchModeBase` (phase fields, `Think`, `InitHUD`, `SendRound`, `SendMission`, `CleanUpMapCommon`, `RespawnDead`, static `Active()`, dev pump). |
| `server/gamerules/tf_team_mode.h/.cpp` | derive `CTeamModeBase` from `CMatchModeBase`; moved members removed; `RoundBytes`; bomb defuse and TDM output byte-identical. |
| `server/gamerules/tf_respawn_protect.h/.cpp` (new) | `Tracker` + `Style` (glow colour, log prefix, optional team field). |
| `server/gamerules/tf_tdm_mode.cpp` (+ `.h`) | use the tracker; every `TFTDM respawn / protect / damage blocked` line unchanged. |
| `server/gamerules/tf_ffa_mode.h/.cpp` (new) | `CFreeForAllMode`, `tf_ffa_mode::Create`, `RegisterCvars`; test build: `tf_dev_ffa_score`, `tf_dev_ffa_kill`, `tf_dev_ffa_protect_seconds`, `tf_test_ffa`. |
| `server/gamerules/tf_mode.h/.cpp` | `FragDelta` hook; `Create` returns FFA; `RegisterCvars` calls FFA's; dev round commands via `CMatchModeBase::Active()`. |
| `server/gamerules/multiplay_gamerules.cpp` | `PlayerKilled`: the three frag branches ask `Mode()->FragDelta`. |
| `server/gamerules/gamerules.cpp` | SP downgrade log names `free-for-all` (`TFMODE singleplayer: free-for-all is multiplayer only, using classic ...`). |
| `server/bot/tf_bot_perception.h/.cpp` | expose `IsHostile`; Server knowledge limited to the 8 nearest hostiles via `NearestK`; `TFBOT memory full` log (once per bot per 5 s). |
| `server/game.cpp` | `GameDLLInit`: queue `exec tf_modes.cfg` once per process, `TFCONFIG exec` / `TFCONFIG missing` line (both builds). |
| `client/hud.h`, `client/hud_msg.cpp`, `client/hud_round_clock.cpp` | `m_tfTopScore`, `m_tfTopSlot` (mode 3), FFA branch; TDM and FFA call the top anchor, bomb defuse the bottom. |
| `client/hud_panels.h/.cpp` | `ClockAnchor`, `LayoutClock( m, anchor )`, limit-label side in `LayoutTdm`, `TopRightReserve`, `DeathNoticeTop`. |
| `client/hud_panels_draw.cpp` | `HUD_DrawClockPanel` anchor; TDM panel on the top clock; `HUD_DrawFfaScorePanel` (`YOU` / `TOP` / `FIRST TO n`, gold own number while leading). |
| `client/death.cpp` | death-notice top from `DeathNoticeTop` while `m_tfMode` is 2 or 3 (32 otherwise). |
| `client/scoreboard.cpp` | FFA header text "Free for all". |
| `client/tf_mode_selftest.cpp`, `client/tf_bot_selftest.cpp`, `client/hud_panels_selftest.cpp` | tests in section 3. |
| `TACTICAL_FORCE.md` | new "Free for all (P15y)"; "Game modes (P15b)" `ffa` row; "Team deathmatch (P15s)" HUD position; bot memory rank under "Bots, phase B"; `tf_modes.cfg`; the `game_score` / reach note. |

### 2.2 hl repository

- `content/tactical-force/tf_modes.cfg` (new, CRLF, one comment per line): `mp_ffa_timelimit 10`, `mp_ffa_fraglimit 30`, `mp_tdm_timelimit 10`,
  `mp_tdm_killlimit 100`. Copied to `dist\x64\tactical-force\` by the existing `scripts\build-game.bat` content copy (confirm in the first build; no script
  change expected). Check CRLF with `file`.
- `plans/.../p15y-free-for-all/` (this plan, `evidence/`), gitlink bump `game/primext` -> `tf-base-145`.

### 2.3 Server cvars and logs (both builds)

`mp_ffa_timelimit` (10, clamped 10..30 min), `mp_ffa_fraglimit` (30, clamped 10..100); TDM's two keep their meaning. Log lines `TFFFA ...`, `TFCONFIG ...`,
`TFBOT memory full ...`, `TFMISSION ... winner=player` as in design 3.12 and 3.14. Test build only: `tf_dev_ffa_score`, `tf_dev_ffa_kill`,
`tf_dev_ffa_protect_seconds`, `tf_test_ffa`, plus all self-tests.

## 3. Test cases (test build, `#ifdef TF_DEV_TESTS`; every branch of the new pure code)

`client/tf_mode_selftest.cpp`
- `TestModeFfaSetting`: `ffa`, `FFA`, ` ffa `, `freeforall` -> FreeForAll known; `ff`, `ffax`, `ffa x` unknown -> Classic; `classic`, `dm` -> Classic.
- `TestModeFfaResolve`: `ffa` on `de_x`, `fy_x`, `sm_x` MP -> FFA / setting (AC1); no setting on `sm_x` -> Classic / default, `de_x` -> bomb defuse
  (AC2); **SP `ffa` -> Classic, `spDowngraded`, requested FFA (AC27)**; SP no setting unchanged; `Name`, `HasTeams` false, `KeepsBombSites` false (AC3).
- `TestFfaClamps`: time NaN, -1, 5, 10, 12.5, 30, 45 -> 10, 10, 10, 10, 12.5, 30, 30; frags NaN, -5, 9, 10, 29.9, 100, 101 -> 30, 10, 10, 10, 29, 100, 100;
  text and huge values (AC16).
- `TestFfaFragDelta`: live + other -> +1; self 0; world 0; not live 0 (AC12).
- `TestFfaDecide`: below limit running -> none; one at limit; two over (higher wins; equal -> lower reach); clock out unique top; tie -> lower reach; all 0 ->
  draw; n == 0 + clock out -> draw; reach 0 never beats a scored reach; `Leader` (nobody scored -> 0; tie -> lower reach) (AC13, AC14).
- `TestFfaPickSpawn`: n 0 -> -1; one free; 9 free -> only the top third over rolls 0, 0.5, 0.999; all occupied -> farthest + telefrag; all `kNoEnemy` ->
  every free spot reachable (AC19).
- `TestFfaModel`: sas missing -> terror; terror 2 / sas 1 -> sas; equal -> terror (AC22).
- `TestFfaMission`: `ResultForFfa` winner / loser / draw (AC15). Existing checks for `Winner::Player` name and `TFRound` size stay.

`client/tf_bot_selftest.cpp`
- `TestBotKnowledge` additions: full of fresh Seen + Server note -> dropped, `CanAimAt` still true; full with one Server entry + Seen note -> Server entry
  evicted; stale Seen ranks as LastSeen (evicted before Hit); equal rank -> oldest; the two existing capacity checks unchanged (AC11).
- `TestBotNearestK`: n < k; n > k picks the k nearest; ties lower index; NaN last; k 0 -> none.

`client/hud_panels_selftest.cpp` (tf_hud_selftest)
- `TestMatchHudTop` (8 resolutions 640x480 .. 3840x2160): box at `y == Margin`, centred within 1 px, same size as bottom; frames on the box's row,
  mirrored, not overlapping, on screen; limit label below the box and on screen; HUD clear of the default radar square (gap >= `Margin`); HUD clear of
  `TopRightReserve` or `DeathNoticeTop` >= HUD bottom + `Margin` (AC24, AC25).
- `TestClockAnchorBottom`: `LayoutClock( m )` == `LayoutClock( m, Bottom )` everywhere (bomb defuse unchanged).
- `TestDeathNoticeTop`: clear -> 32; meeting -> HUD bottom + `Margin`; empty rect -> 32.

Server `tf_test_ffa` (FFA `Live`, player 1 and >= 2 living bots; prints `tf_test_ffa: N passed, 0 failed`): every player `Unassigned`, `HasTeams` false;
`PlayerRelationship` bot-bot and bot-host `GR_NOTTEAMMATE`; `IsHostile` true both ways (AC5, AC6); `FPlayerCanTakeDamage` true with `mp_friendlyfire 0`
after protection ends; `FPlayerCanRespawn` false; `WeaponStayTime` 15 (AC20); after `RespawnDead`: protected, white / 16 / glow shell, enemy cannot hurt him,
he hurts an unprotected enemy, protection moved back clears glow and allows damage (AC18); `DevKill( botA by host )` -> frags +1, reach up; self and
world kills and a kill in `Ended` -> unchanged (AC12); end screen blocks damage (AC15); 16 spawn picks on `de_dust2_cz` use both classes (AC19);
`jointeam` answered "no teams" and changes nothing (AC5); frag limit end, time-first-reach and draw decisions end the match with the expected winner and
images (AC13..AC15); restart zeroes frags and deaths (AC15); disconnect clears protection, countdown and leader (edge cases).

Regression in the same build (must still pass, AC28): `tf_mode_selftest`, `tf_bot_selftest`, `tf_hud_selftest`, `tf_test_tdm`, `tf_test_round`,
`tf_bomb_selftest`, plus the other client suites (counts unchanged).

SP fallback (AC27): `tf_mode_selftest` resolve case above, plus the Y9 run (section 4). Real build: `tf_dev_ffa_score` and `tf_test_ffa` are unknown commands.

## 4. Verification and evidence (saved under `evidence/`)

1. Clean x64 test build and real build (`scripts\build-game.bat x64 test`, `scripts\build-game.bat x64`); all self-tests above, 0 failed.
2. Logged runs Y1..Y12 of design 7.3, test build: Y1 bots kill bots (3 min, >= 10 bot-bot kills, >= 5 pairs, no holdfire `teammate-in-line`, no `TFTEAM`);
   Y2 former TDM teammate bots fight (side-view screenshot, kill within 10 s); Y3 host kills a former teammate (HUD `YOU 1`, Tab scoreboard 1 kill);
   Y4 frag limit with a second client (`mission_success` on the host, `mission_failed` on the client, restart 5 s later); Y5 time-out
   (first-reach tie, then draw with "Round draw"); Y6 respawn 7 s, `Respawning in N`, white glow side view, `damage blocked`, `protect end after=3.0x`;
   Y7 spawns of both classes (developer 2); Y8 crowded server (`maxplayers 20`, 18 bots, every bot fires, `memory full` only drops server/heard);
   Y9 SP fallback (`fy_dust_c11`, `mode=classic`, `TFMODE singleplayer` line, no `TFFFA`, HL death flow); Y10 regressions (TDM lines byte-identical, one
   bomb defuse round, classic MP button respawn); Y11 config file (file shipped, `TFCONFIG exec`, defaults 10 / 30, command-line override, clamps logged,
   file renamed away -> `TFCONFIG missing`, TDM likewise); Y12 top-centre HUD screenshots in FFA and TDM at 1600x900, 1920x1080, 1024x768 with radar, 4 death
   notices and test-build tag in view, red last 10 s, `FIRST TO n`, mission image, "Round draw", respawn countdown, plus a bomb defuse screenshot with its
   bottom clock. Each screenshot is compared to a reference (P15s screenshots) before it is relayed; AC25 and the final look are judged by the human on
   them (tuned by eye, not by measured positions).
3. Real-build smoke run (`TF_EXPECT_KIND=real`): listen server `+tf_mode ffa +maxplayers 8`, bots, 3 min: kills, respawns, protection lines, test commands
   absent, no `Host_Error`; plus an SP real-build start with `tf_mode ffa` (classic).
4. A second client joins for Y4 and for the real smoke (listen server with a second client, as the project test rule requires).

## 5. Existing tests touched

- **One, already approved by the human (2026-12-04, design 7.4):** `client/tf_mode_selftest.cpp` lines 57-58, `Setting( "ffa", Mode::Classic, true )` becomes
  `Setting( "ffa", Mode::FreeForAll, true )`, message `"FromSetting: classic, dm -> Classic; ffa -> FreeForAll"`.
- No other existing check should change (design 7.4). Risk to watch: the `CTeamModeBase` / `CTeamDeathmatchMode` refactor may require `tf_test_tdm` /
  `tf_test_round` to reach moved members. If one needs an edit that is not purely a rename of an accessor, I stop and ask before touching it.

## 6. Database / environment

No database, DBML or API change. No environment variable. Server cvars `mp_ffa_timelimit`, `mp_ffa_fraglimit` and the shipped `tf_modes.cfg` are documented
in `TACTICAL_FORCE.md` (the repo README has no cvar table).

## 7. PR contents

Fork PR (into `master`): code, `TACTICAL_FORCE.md`, self-tests; description lists the AC mapping and the test results. hl PR (into `main`): title
`P15y: free-for-all mode (bump game/primext to tf-base-145)`, summary, test cases covered, `tf_modes.cfg`, evidence links, no DB or env change; ready for
review, merged by me only after the tests pass (standing merge authorisation); the human approves the HUD screenshots first.

## 8. Mismatches and notes: description.txt vs architecture-design.md

None of these changes behaviour; I proceed as stated unless told otherwise.

1. Design header still says "BLOCKED only on description.txt" (also in `architecture.md`, P15y section). Stale now that the description exists; the
   architect should mark it READY.
2. `description.txt` AC6 says "after the match ended, AC14"; the end-screen damage block is in AC15 (AC14 is the time-limit decision). Typo in the
   description (product owner to fix; I implement the design, which blocks damage in `Ended`).
3. Design 3.14 moves the TDM settings (`mp_tdm_timelimit`, `mp_tdm_killlimit`) into `tf_modes.cfg`. The description speaks only of FFA (AC16) and says TDM
   is unchanged apart from the HUD (AC28). Values equal the built-in defaults, so behaviour is the same; I keep the design.
4. Design details the description does not mention (all additive, none contradicts it): `DeathNoticeTop` push-down of the kill list, scoreboard header text
   "Free for all", `jointeam` message text, the cap of 8 on bot Server knowledge, `TFRound` `Winner::Player`, `FIRST TO n` placed below the clock. AC25
   (no overlap) is judged by the human on screenshots.
5. The description says the Tab scoreboard is not moved (human, last point); design 3.13 agrees. Both agree on the top-centre match HUD for TDM and FFA and
   on the bomb defuse clock staying at the bottom.
6. Everything else matches: limits 30 / 10 min with ranges 10..30 and 10..100, Q-Y1..Q-Y12 answers, SP fallback, edge cases, evidence list (the
   design adds Y10 to Y12 runs; the description's evidence list is covered by Y1..Y12).

## 9. Waiting for approval

Stopping here. On approval: create the worktree and branches, implement in the commit slices of section 1, run the tests and evidence of section 4, open the
fork PR and the hl PR.

## 10. Implemented (2026-12-04): deviations from the plan

- Fork commits on `tf/p15y-free-for-all` (slices 1 to 11, every slice builds); the plan's slices 4 to 7 became 4 (bots), 5 (HUD), 6 (config), 7 (docs), then three human HUD decisions of 2026-12-04 and one fix: 8 (round clock stays at the bottom), 9 / 10 (three top-centre frames, `FIRST TO` dropped, Tab scoreboard hides them), 11 (a non-number limit uses the default).
- HUD (human, 2026-12-04, replaces design 3.13 and the HUD criteria AC23 / AC24): the round clock is not moved; the score display is three frames at the top centre: `[SF n] [kill limit] [REB n]` (TDM) and `[YOU n] [frag limit] [TOP n]` (FFA); no `FIRST TO` text. Middle frame look: the limit as the plain ammo-row digits in the clock frame's box, without the clock icon. `TestMatchHudTop` / `TestClockAnchorBottom` (this PR's own first versions) became `TestScoreHudTop` / `TestClockStaysBottom`; `TestTdmLayout` and every other existing test are unchanged.
- `tf_bot_perception::IsHostile` was exposed in slice 3 (needed by `tf_test_ffa`), not in the bots slice.
- `server/CMakeLists.txt` needed no entry for the new `gamerules/*.cpp` files (globbed).
- `mp_ffa_*` set to text uses the default (slice 11), as AC16 says; the plan's clamp test list is otherwise as written.
- Files in the hl PR: `content/tactical-force/tf_modes.cfg`, this folder (plan, design, evidence), the `game/primext` gitlink bump.
