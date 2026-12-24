# P15ck.7: Thunderstorm: lightning flashes and thunder: architecture design

- **Task:** P15ck.7 (`dynamic-sky-weather/p15ck7-thunderstorm/`), feature F15ck.7, proposal section 9 (W7).
- **Depends on:** P15ck.3 (storm sky, `u_SkyBrightness`), P15ck.4 (style-0 factor with the `flash` term), P15ck.5 (storm rain, the thunder sound files,
  `tf_weather_sound`).
- **Branches:** fork `tf/p15ck7-thunderstorm` from the latest `tf-base-N` that contains P15ck.3, .4 and .5; hl `features/p15ck7-thunderstorm`.
- **Status: ready.** No existing self-test changes.
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

In a thunderstorm plan the server schedules lightning strikes every 6 to 25 s and sends each one as one small message; every client plays the same
flash (sky strongly, map a little) and the same thunder after the same delay, derived from the strike's seed. No gameplay effect.

## Findings (code)

- The storm itself (sky `tf_storm1`, storm rain and wind) is already selected by P15ck.2 / .3 / .5 from `plan.storm`.
- P15ck.4 computes `tr.lightstyle[0] = base x factor x flash`; P15ck.3 passes `u_SkyBrightness`. Both are client-side and recomputed every frame.
- The server think: `tf_weather_server` has no frame hook yet; the game's `StartFrame` (`server/client.cpp`) already calls TF frame functions
  (`tf_map_vote_server::DevFrame` at `client.cpp:1016`).
- Sounds are installed by P15ck.5 under `sound/weather/thunder1.wav`, `thunder2.wav`, `thunder_clap.wav` (no cue loop: one-shot).

## Decisions

| # | Decision |
|---|---|
| D7.1 | **Pure strike rules** `game_shared/tf_weather_storm.{h,cpp}`: `NextGap( rng )` in [6, 25] s (uniform); `StrikeFrom( unsigned short seed )` -> `{ int pulses (1..3); float start[3], length[3] (0.08..0.25 s each, gaps 0.05..0.20 s); float worldBoost (0.30..0.50); float skyBoost (2.0..3.0); int thunder (0..2); float thunderDelay (0.3..3.0 s) }` from a xorshift32 seeded by `seed`. `FlashAt( const Strike &, float t )` -> 0..1 (a pulse: fast rise 20 ms, linear fall), 0 outside the pulses and after the last one. Deterministic: the same seed gives the same pattern on every machine. |
| D7.2 | **Server:** `tf_weather_server::Frame( now )` (called from `StartFrame`): when the plan is active and `storm`, at `nextStrike` it sends `TFThunder` `MSG_ALL` (reliable) with a fresh `RANDOM_LONG( 1, 0xFFFF )` seed and schedules the next one. `nextStrike` starts at map start + `NextGap`. Strikes continue in every phase (freeze time, intermission, vote): the client screens are unaffected. Log (test build only, to keep the real log quiet): `TFTHUNDER seed=<n> next=<s>`. No strike in single-player or Off (no plan). |
| D7.3 | **Message `TFThunder`** (`REG_USER_MSG( "TFThunder", 2 )`): short seed. Pure `EncodeStrike` / `DecodeStrike` in `tf_weather_storm`. Late joiners simply get the next strikes (past ones are not replayed). |
| D7.4 | **Client:** `client/tf_weather_storm_client.{h,cpp}` keeps the active strike and its start time (`GetClientTime()` on receipt). Each frame: `flash = FlashAt( strike, now - start )`; P15ck.4's term becomes `1 + flash x worldBoost` on style 0 (the player floor still applies on top, and the factor returns exactly to the time-of-day value when `flash` is 0); P15ck.3's sky term becomes `SkyBrightness x ( 1 + flash x ( skyBoost - 1 ))`. No 2D overlay, no white-out, the HUD and the flashbang overlay are untouched (a strike during a flashbang shows under the white-out). |
| D7.5 | **Thunder:** at `start + thunderDelay` the client plays `weather/thunder1.wav`, `thunder2.wav` or `thunder_clap.wav` (index `thunder`) with `EV_PlaySound( localPlayer, viewOrigin, CHAN_AUTO, ..., kThunderVolume 0.6, ATTN_NONE, 0, PITCH_NORM )`. Missing file -> the flash still plays, `TFWEATHERCL sound-missing=` once. |
| D7.6 | **Two clients, same strike:** both log (developer >= 1, both builds) `TFWEATHERCL thunder seed=<n> pulses=<p> thunder=<i> delay=<d>`; the evidence compares two instances. |
| D7.7 | **Test build:** `tf_dev_thunder` (server) sends a strike now (refused in single-player and without an active plan, logged); `tf_dev_thunder_seed <n>` sends that seed. |
| D7.8 | No gameplay effect: no damage, no sound entity (bots never hear it), no minimap or HUD message. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| User message | `TFThunder` | new | 2 bytes: short seed |
| Test commands | `tf_dev_thunder`, `tf_dev_thunder_seed` | new | D7.7 |

## Environment variables

None.

## Tests to define

- `client/tf_weather_selftest.cpp` (new cases): `EncodeStrike` / `DecodeStrike` round-trip and bad length; `StrikeFrom` ranges over 10000 seeds (pulses 1..3, lengths, gaps, boosts, thunder 0..2, delay 0.3..3.0); the same seed twice gives identical strikes; `FlashAt` is 0 before the first pulse and after the last one, peaks at 1, never exceeds 1; the light factor after a strike equals the time-of-day factor exactly (`1 + 0 x boost`); `NextGap` in [6, 25] over 10000 draws.
- Runtime (test build): `tf_dev_thunder_seed 1234` on a host with a second instance: both clients log the same `TFWEATHERCL thunder` line.
- **Existing tests that must change:** none.

## Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_weather_storm.{h,cpp}` | new (server and client builds) |
| `server/tf_weather_server.cpp`, `server/client.cpp` (StartFrame) | Frame, scheduling, send |
| `server/user_messages.{h,cpp}`, `client/hud_msg.cpp`, `client/hud.h` | `TFThunder` |
| `client/tf_weather_storm_client.{h,cpp}` | new: strike state, flash, thunder |
| `client/render/gl_dlight.cpp`, `client/render/gl_sky.cpp` | read the flash term |
| `server/tf_weather_test.cpp`, `client/tf_weather_selftest.cpp` | commands and tests |
| `TACTICAL_FORCE.md` | the storm rules |

## Contract

```cpp
namespace tf_weather_storm {
struct Strike { int pulses; float start[3], length[3]; float worldBoost, skyBoost; int thunder; float thunderDelay; };
Strike StrikeFrom( unsigned short seed );
float FlashAt( const Strike &s, float t );               // 0..1
float NextGap( unsigned &rngState );                     // 6..25 s
constexpr int kWireBytes = 2;
void EncodeStrike( unsigned short seed, unsigned char out[kWireBytes] );
bool DecodeStrike( const unsigned char *in, int len, unsigned short &seed );
}
namespace tf_weather_storm_client { void OnStrike( unsigned short seed ); float WorldFlashTerm( void ); float SkyFlashTerm( void ); void Frame( void ); void Reset( void ); }
```

## Evidence plan

Test build, 1600x900, `TF_LOADOUT_DIR` scratch, `tf_dev_weather dusk storm` and `night storm`: screenshots before / during / after a strike
(`tf_dev_thunder`, capture during the pulse), two instances logging the same strike, a short recording with the thunder (P15ck.10 makes the final video).
Real-build smoke run.

## Done when

The self-tests pass, the two clients log identical strikes, both builds succeed, the smoke runs are clean.
