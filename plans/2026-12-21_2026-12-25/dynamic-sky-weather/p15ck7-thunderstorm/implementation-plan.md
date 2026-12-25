# P15ck.7 Thunderstorm: implementation plan

Approved by the human on 2026-12-25 (whole feature, every gate pre-approved). Design: `architecture-design.md` (D7.1 to D7.8). `description.txt` is untouched.

## Branches and PRs
- Fork `redplane/PrimeXT`: `tf/p15ck7-thunderstorm` from `tf-base-373` (contains P15ck.2 to .5, .8, .9) -> PR into `master`, merge, tag the next free `tf-base-N` (P15ck.6 fog runs in parallel: `git ls-remote --tags` at merge time, merge master into the branch and rebuild if it moved).
- `hl`: `features/p15ck7-thunderstorm` from `origin/main` -> PR into `main` with the plan, the evidence and the `game/primext` gitlink bump.

## Changes (all under `game/primext/` unless noted)
| File | Change |
|---|---|
| `game_shared/tf_weather_storm.{h,cpp}` | new, pure: `StrikeFrom`, `FlashAt`, `NextGap`, `ThunderSample`, `EncodeStrike` / `DecodeStrike`; in the client and server CMake lists |
| `server/tf_weather_server.{h,cpp}` | `Frame( now )` (schedule every 6 to 25 s in a storm plan, MP only), `SendStrike`, test-build `DevThunder`; test-build log `TFTHUNDER seed= next=` |
| `server/client.cpp` | `StartFrame` calls `tf_weather_server::Frame( gpGlobals->time )` |
| `server/user_messages.{h,cpp}` | `gmsgTFThunder` = `REG_USER_MSG( "TFThunder", 2 )` |
| `client/tf_weather_storm_client.{h,cpp}` | new: strike state, `OnStrike`, `Update` / `Frame` (flash -> `tf_weather_client::SetLightFlash`, thunder with `EV_PlaySound`, missing-file rule), `SkyFlashTerm`, `Reset` |
| `client/hud_msg.cpp` | hook `TFThunder` |
| `client/tf_weather_client.cpp` | `Reset` also resets the strike |
| `client/render/r_weather.cpp` | per frame `tf_weather_storm_client::Frame( org )` |
| `client/render/gl_sky.cpp` | `GetSkyBrightness` x `SkyFlashTerm()` |
| `server/tf_weather_test.cpp` | `tf_dev_thunder [seed]`, `tf_dev_thunder_seed <n>` (test build) |
| `client/tf_weather_selftest.cpp` | `TestWeatherStorm` (new cases only) |
| `TACTICAL_FORCE.md` | the storm rules |
| `hl`: `plans/.../p15ck7-thunderstorm/{implementation-plan,evidence}.md` + `evidence/` | this plan and the evidence |

No FGD, no weapon, no data file, no new asset (the thunder files are installed by P15ck.5). No database, no environment variable. The light flash goes through P15ck.4's `SetLightFlash` and the sky through P15ck.3's `GetSkyBrightness`, no shader change.

## Test cases (`tf_weather_selftest`, test build; new cases only, no existing test touched)
- Wire: `EncodeStrike` / `DecodeStrike` round trip for every seed 0..65535; bad length (0, 1, 3) and null refused with the seed untouched.
- `StrikeFrom` over 10000 seeds: pulses 1..3, pulse length 0.08..0.25, pauses 0.05..0.20, map boost 0.30..0.50, sky boost 2..3, thunder 0..2, delay 0.3..3.0; every pulse count and thunder sound occurs; the same seed twice is identical; different seeds differ.
- `FlashAt`: 0 before the first pulse, between pulses and at / after the last end; within 0..1; peaks at exactly 1 at the end of the rise.
- `NextGap`: 6..25 over 10000 draws, spreads over the range, a zero state works.
- Thunder sample names; out of range empty.
- Client: no plan -> a strike is ignored; a rain (no storm) plan ignores it; a storm plan accepts it; at the peak the light factor = dusk factor x (1 + worldBoost) and the sky term = skyBoost; the thunder is due at its delay; after the strike the light factor equals the time-of-day factor exactly and the sky term is exactly 1; Reset drops a strike.
- Runtime: `tf_dev_thunder_seed 1234` with two instances logs the same `TFWEATHERCL thunder` line; single-player refuses; Ghost and Zombie storms.

## Evidence (test build, `TF_EXPECT_KIND=test`, 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, own dist)
Screenshots before / during / after a strike outdoors and indoors (dusk and night), a flashbang for comparison, two clients and a late joiner with the same seed, single-player with no storm, Ghost and Zombie storms; real-build smoke runs (SP and MP, `logcheck --quiet`).
