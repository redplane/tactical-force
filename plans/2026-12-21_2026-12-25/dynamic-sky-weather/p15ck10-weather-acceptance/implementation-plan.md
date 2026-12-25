# P15ck.10 implementation plan: weather end to end, conventions, videos

Approved by the human 2026-12-25 (the whole P15ck feature, every gate pre-approved). Branch `features/p15ck10-weather-acceptance` from `origin/main` (all of P15ck.1 to .9 merged; fork at `tf-base-375`). No production code: this task integrates, measures, documents and records. Fork branch `tf/p15ck10-weather-acceptance` carries the documentation (tag `tf-base-376`); no bug in the game was found, so no code changed.

## Changes
| Repo | File | Change |
|---|---|---|
| hl | `scripts\record-clip.ps1` | new: ffmpeg `gdigrab` recorder of the game window (design D10.2), `-WhatIf` dry run, exit codes 0/1/2/3/4, `TF_FFMPEG`, `TF_AUDIO_DEVICE` |
| hl | `scripts\make-clip.py` | new (a gap found while recording, see Result): builds a clip from the engine's per-frame screenshots of a run with `sys_timescale`; `TF_FFMPEG`; `--dry-run`, labels |
| hl | `CLAUDE.md`, `.claude/agents/{architect,developer,product-owner}.md` | complete the "Dynamic sky and weather (P15ck)" bullet (the thunderstorm, the acceptance numbers, the clip tools) and keep the three wiring blocks identical to it |
| hl | `README.md` | four rows in the Environment Variables table: `TF_SKY_PACK_DIR`, `TF_7ZIP` (P15ck.3, missing so far), `TF_FFMPEG`, `TF_AUDIO_DEVICE` |
| hl | `game/primext` gitlink | -> `tf-base-376` |
| hl | `plans/.../p15ck10-weather-acceptance/` | this plan, `evidence.md`, `evidence/` (small JPEG sheets, log excerpts, the console scripts); no clips |
| fork | `TACTICAL_FORCE.md` | the section "Weather acceptance, test-build commands and clips (P15ck.10)" (PR redplane/PrimeXT#376) |
`.gitignore`: nothing to add (`/.tools/` already ignores the ffmpeg build and the clips).

## Evidence runs (test build, `TF_EXPECT_KIND=test`, `scripts\run.bat`, 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, own worktree dist)
Every case of the description with bots (`evidence.md`), the self-test sweep, the FPS measurement (clear vs storm on de_dust2), the real-build smoke runs in single-player and multiplayer with and without the imported skies and sounds, and ten clips for the human's phone.

## Tests
No new self-test (every behaviour is pinned by P15ck.1 to .9). Re-run in the final build: `tf_test_weather`, `tf_weather_selftest`, `tf_weather_columns_test` (on `tf_weather`), `tf_studio_blend_selftest`, `tf_map_vote_selftest`, `tf_create_server_selftest`, `tf_test_mapvote timeline`, `python -I scripts\assets\tests\test_tf_skies.py`, the Python unit tests of `scripts/maps` and `scripts/assets`. `record-clip.ps1 -WhatIf` and its exit codes 1, 2 and 3; `make-clip.py` on real runs and its exit code 2. Existing tests touched: none.

## Database / environment
No schema change. New optional variables: `TF_FFMPEG`, `TF_AUDIO_DEVICE` (README table; `TF_SKY_PACK_DIR` and `TF_7ZIP` of P15ck.3 added to the same table).

## Result (what differed from the plan)
- The desktop of this machine cannot be captured (black), so `record-clip.ps1` cannot record here; `scripts\make-clip.py` was added and the clips were made from per-frame screenshots at `sys_timescale 0.15` (game time exact, no sound). `record-clip.ps1` stays for a machine with a live desktop.
- No existing test changed, no value was retuned (the human pre-approved the tuned values; they are listed in `evidence.md` for his judgment).
- A fork PR was needed after all, for the documentation gaps (`tf_dev_thunder_at`, `tf_dev_weather_fps` and the clip method were not in `TACTICAL_FORCE.md`).
