# P15ck.10: Weather end to end, the conventions, and videos for the human: architecture design

- **Task:** P15ck.10 (`dynamic-sky-weather/p15ck10-weather-acceptance/`), feature F15ck.10 (goal.md all answers, D1 to D9).
- **Depends on:** P15ck.1 to P15ck.9, all merged (the last `tf-base-N` that contains them, and the hl gitlink bumped to it).
- **Branches:** fork `tf/p15ck10-weather-acceptance` only if a retune changes code or values; hl `features/p15ck10-weather-acceptance` (docs, the clip
  script, evidence).
- **Status: ready** (after 1 to 9 merge). No existing self-test changes.
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

Show every weather part working together in every game play (and single-player unchanged), retune the by-eye values on the human's feedback, complete
the documentation and conventions, and deliver nine short MP4 clips to the human's phone.

## Findings

- No video tool is installed on this machine today (`ffmpeg` is not on PATH; no recording script in `scripts\`). FWGS has no built-in movie recorder.
- Agent runs must not grab the mouse or take focus (`run.bat` switch, `scripts\start-unfocused.ps1`) and must use the worktree's own dist.
- The values tuned by eye live in pure tables: `tf_weather_light` (factors, floor, tint), `tf_weather_precip` (amounts), `tf_weather_fog` (bytes,
  colours), `tf_weather_sound` (volumes), `tf_weather_storm` (boosts), `tf_weather_skies::SkyBrightness`. A retune changes only those tables and the
  self-test values that pin them.

## Decisions

| # | Decision |
|---|---|
| D10.1 | **Integration session** (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, bots): the case list of the description, driven by the test-build commands of the earlier tasks (`tf_dev_weather`, `tf_dev_thunder`, `tf_dev_createserver`, `tf_test_mapvote`) and by plain map loads for the random cases. A config file per case under `<worktree>\.tools\p15ck10\` (not committed) keeps the runs repeatable. |
| D10.2 | **Clip recorder:** new committed script `scripts\record-clip.ps1 -Out <file.mp4> -Seconds <n> [-Title <window title>] [-NoAudio]`. It uses ffmpeg from `TF_FFMPEG` (default `<worktree>\.tools\ffmpeg\bin\ffmpeg.exe`; the developer downloads a portable build into `.tools`, never committed). Video: `-f gdigrab -framerate 30 -i title=<title>` (the game window, no focus needed), H.264 `libx264 -preset veryfast -crf 28 -pix_fmt yuv420p -profile:v main`, `-movflags +faststart`, scaled to 1280x720 for the phone. Audio: when `TF_AUDIO_DEVICE` names a DirectShow loopback device ("Stereo Mix" or a virtual audio capturer), `-f dshow -i audio=<device>` and AAC 96 kb/s; otherwise the clip has no sound and its caption says so. Target size under 16 MB per clip. If gdigrab gives a black image for the GL window, the fallback is `-f gdigrab -i desktop` with `-offset_x/-offset_y/-video_size` taken from the window rectangle (the script finds it with `GetWindowRect`), with the game window kept uncovered. |
| D10.3 | **Clips** (names `p15ck10-<n>-<slug>.mp4` in `<worktree>\.tools\p15ck10\clips\`, never committed): 1 dawn-dusk-night, 2 rain-indoors, 3 snow, 4 fog-bot, 5 storm-night, 6 ghost-rain-fog, 7 zombie-night, 8 vote-weather, 9 create-server. Each is checked by eye from extracted frames (`ffmpeg -ss <t> -frames:v 1`) before it is sent (memory: verify visual evidence first). A clip that shows a defect is not sent as done. |
| D10.4 | **Delivery:** through the coordinator's existing phone-notification channel (the one used for "decision needed / work done"), one message per clip with a one-line caption. The PR lists the clip names and captions; the files stay out of git. |
| D10.5 | **Retune loop:** the screenshots of every tuned value go to the human with the clips; a rejected value is changed in its table, its self-test pin updated in the same commit, and the affected clip re-recorded. Changing a pinned value is part of this approved task (the human's feedback is the approval). |
| D10.6 | **Measurements:** FPS clear vs `night storm` on the same de_dust2 view (test build FPS counter / `r_speeds`, 30 s average each), at most 10 % drop; HUD, crosshair, scope and minimap side by side day / night; a walk through `tf_weather` showing no indoor rain. |
| D10.7 | **Documentation:** `game/primext/TACTICAL_FORCE.md` "Dynamic sky and weather (P15ck)" is completed (settings, data file schema, families and chances, fairness limits, sky slots and fallback, darkness, rain / snow, fog cull and bots, storm, Create Server rows, the vote stage, every test-build command, the log lines). hl `CLAUDE.md` gets the final bullet with every point of the description, and the three `.claude/agents/*.md` "Project wiring" blocks are made identical to it. `README.md` gets one line on the sky / sound import (`TF_SKY_PACK_DIR`, `TF_7ZIP`). |
| D10.8 | **Smoke runs:** real build with and without the imported skies and sounds (a second scratch dist without them): quiet `engine.log`, no `Host_Error`, no `missed or incomplete skybox` line. Single-player `+map de_dust2`: same look as before, `TFWEATHER ... family=sp`. |

## Database changes

None.

## API changes

None (integration only). New committed tool script `scripts\record-clip.ps1`.

## Environment variables

| Name | Purpose | Required | Default | Example | Read by |
|---|---|---|---|---|---|
| `TF_FFMPEG` | ffmpeg executable for the clips | optional | `<worktree>\.tools\ffmpeg\bin\ffmpeg.exe` | `C:\tools\ffmpeg\bin\ffmpeg.exe` | `scripts\record-clip.ps1` (missing -> clear error, exit 2) |
| `TF_AUDIO_DEVICE` | DirectShow loopback audio device for the clips | optional | none (no sound) | `Stereo Mix (Realtek(R) Audio)` | `scripts\record-clip.ps1` |

## Tests to define

- No new self-test (every behaviour is pinned by P15ck.1 to .9). Every weather self-test is run once more in the final build: `tf_test_weather`,
  `tf_weather_selftest`, `tf_weather_columns_test` (on `tf_weather`), `tf_studio_blend_selftest`, `tf_map_vote_selftest`, `tf_create_server_selftest`,
  `tf_test_mapvote`, plus the Python `scripts\assets\tests\test_tf_skies.py`; their outputs go into the evidence.
- `scripts\record-clip.ps1`: a dry run (`-WhatIf` prints the ffmpeg command line) checked in the PR.
- **Existing tests that must change:** only the pinned tuning values the human asks to retune (D10.5).

## Files to create / change

| Repo | File | Change |
|---|---|---|
| hl | `scripts\record-clip.ps1` | new |
| hl | `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md` | final weather bullet, identical wiring blocks |
| hl | `README.md` | the import line |
| hl | `plans/.../p15ck10-weather-acceptance/evidence/` | small screenshots and logs only (no clips, no large images) |
| fork (if retuned) | the tuning tables and their self-test pins; `TACTICAL_FORCE.md` | D10.5, D10.7 |

## Contract

```powershell
scripts\record-clip.ps1 -Out <path.mp4> -Seconds <1..60> [-Title "<window title>"] [-NoAudio] [-WhatIf]
# exit 0 ok, 1 usage, 2 ffmpeg missing, 3 window not found, 4 ffmpeg failed
```

## Evidence plan

As listed in the description: screenshots of every case, the TFWEATHER / TFVOTE lines, the FPS numbers, the nine clips (sent, listed in the PR), the
real-build smoke runs with and without assets, and the single-player run.

## Done when

Every case is shown, the human confirms the tuned values (or they are retuned), the clips are delivered, the documentation and the conventions are
complete and in sync, both builds and all smoke runs are clean.
