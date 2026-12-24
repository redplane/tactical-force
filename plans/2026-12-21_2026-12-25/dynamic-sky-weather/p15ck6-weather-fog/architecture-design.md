# P15ck.6: Weather fog, the map fog colour fix, fog anti-wallhack, bot sight in fog: architecture design

- **Task:** P15ck.6 (`dynamic-sky-weather/p15ck6-weather-fog/`), feature F15ck.6, proposal section 8 and Q4 (W6).
- **Depends on:** P15ck.2 (plan, map fog memory), P15ck.4 (time-of-day light: the fog colour follows the time).
- **Branches:** fork `tf/p15ck6-weather-fog` from the latest `tf-base-N` that contains P15ck.2 and P15ck.4; hl `features/p15ck6-weather-fog`.
- **Status: ready.** No existing self-test changes.
- **Author:** architect agent, 2026-12-25. No production code.

## Goal

The server sets light or dense weather fog (coloured by the time of day) through the engine's packed fog, every map's own fog shows its real colour, the
server stops sending players hidden by fog to human viewers, and bots do not see through fog.

## Findings (code)

- Packed fog: the server writes `(r<<24)|(g<<16)|(b<<8)|densityByte` (`world.cpp:910`) and calls `UPDATE_PACKED_FOG` (`world.cpp:870`) -> engine movevars
  `fog_settings` -> every client. `R_UpdateFogParameters` (`gl_rmisc.cpp:982-1026`) unpacks it with `fog_settings & 0xFF000000 >> 24` etc.: `>>` binds
  before `&`, so the three colour channels read the density byte (**bug, every map fog today**). Density = byte x `SKY_FOG_DENSITY_FACTOR` 0.00005.
- Fog shader: `fog.h` `fogFactor = saturate( exp2( -density x dist ))` (visible share); the sky uses half density (`gl_sky.cpp:309`, `skybox_fp.glsl:52`).
- P13q cull: `AddToFullPack` asks `TF_Occlusion_Decide` (`server/tf_occlusion.h`, `client.cpp:1477`) for players and world items; `Culled` = not sent.
  AddToFullPack runs for real clients only, so bots are exempt by construction. The kill cam records what was sent (`tf_killcam_server::NotePlayer`, `client.cpp:1493`).
- Bot sight: `tf_bot_perception::Sees( viewer, target )` (view cone + trace) is the single "can see" question (`server/bot/tf_bot_perception.h:28`);
  hearing is separate (`Heard`, CSoundEnt).

## Decisions

| # | Decision |
|---|---|
| D6.1 | **Pure fog rules** `game_shared/tf_weather_fog.{h,cpp}`: `Pack( r, g, b, densityByte )`, `Unpack( packed, r, g, b, densityByte )` (correct shifts, `(p >> 24) & 0xFF` ...), `Density( byte )` = byte x 0.00005, `VisibleShare( byte, dist )` = `exp2( -Density x dist )`, `DistanceAtVisibleShare( byte, share )` = `log2( 1 / share ) / Density`. Weather values: Light byte 16 (0.0008, half-visible at about 1250 u), Dense byte 36 (0.0018, the plugin's value, half-visible at about 385 u). Colours (sRGB): Original / day grey 128 128 132; Dawn 140 126 126; Dusk 132 112 98; Night 40 46 60. All tuned on screenshots. |
| D6.2 | **Applying the fog:** `CWorld::Precache` calls `UPDATE_PACKED_FOG( tf_weather_server::PackedFog( pev->impulse ))`: the weather fog when the plan has fog, else the map's own fog (`pev->impulse`, unchanged). The test-build `tf_dev_weather` calls `UPDATE_PACKED_FOG` again at once. Single-player and Off always pass the map's own fog through. |
| D6.3 | **Colour fix:** `R_UpdateFogParameters` uses `tf_weather_fog::Unpack`. It applies in single-player and multiplayer alike (a map's own fog now shows its real colour). The gamma step (`pow( c, 1 / 2.2 )`) stays as today. |
| D6.4 | **Fog cull (anti-wallhack):** in `AddToFullPack`, after the P13q decision, a player or NPC entity (the classes P13q culls that are players or monsters; items keep P13q only) farther from the host's view origin than `CullDistance = DistanceAtVisibleShare( byte, 0.02 )` (98 % opaque: Light about 7050 u, Dense about 3135 u) is `Culled`. Only when the current plan has weather fog (the map's own fog is not used for culling: an unknown map fog could be cosmetic). Zoom does not change it. The C4 / bomb visibility (`tf_bomb_vis`), the ghost's own decisions and the spectator camera-only state keep their order: the fog test is applied last and only turns Full / ShadowOnly into Culled. Sounds, the kill feed and the 25 m minimap shooter marker are separate paths and stay. Pure helper `tf_weather_fog::CullsAt( byte, dist )`. |
| D6.5 | **Bot sight cap:** `tf_bot_perception::Sees` returns false when the plan has weather fog and the target's distance from the bot's eyes exceeds `BotSightDistance = DistanceAtVisibleShare( byte, 0.10 )` (90 % opaque: Light about 4150 u, Dense about 1845 u). Hearing, the radar and damage direction are unchanged. Night without fog changes nothing (Q4). Log in the test build only: `TFBOTFOG bot=<n> target=<n> dist=<d> cap=<c> seen=0`. |
| D6.6 | **Kill cam:** it records what was sent, so the fog limit is in it automatically (no change). |
| D6.7 | **Test build:** `tf_dev_weather ... light|dense` re-applies the fog now; `tf_dev_fogcull 1` logs `TFFOGCULL host=<n> ent=<n> dist=<d> cull=<c>` for culled entities (rate-limited, one line per pair per second). |

## Database changes

None.

## API changes

No new message or real-game cvar; engine movevars `fog_settings` now carries the weather fog. Test-build `tf_dev_fogcull`.

## Environment variables

None.

## Tests to define

- `client/tf_weather_selftest.cpp` (new cases): `Pack` / `Unpack` round-trip for (255, 0, 0, 36), (0, 255, 0, 1), (0, 0, 255, 255), (128, 128, 132, 16); the old buggy expression is **not** used (a case shows that red 255, density 36 unpacks to red 255, not 36); `VisibleShare` and the two distances for Light and Dense (within 1 %); weather colours per time.
- `server/tf_weather_test.cpp` (new cases in `tf_test_weather`): `PackedFog` returns the map's fog with no weather fog, Off and Sp, and the weather fog otherwise; `CullsAt` at the boundary (just under / over the cull distance); `BotSightDistance` < `CullDistance`; no cull without weather fog.
- Runtime (test build, `tf_test_weather fogbots` on a listen server with dense fog): a bot placed at 1500 u from a visible enemy sees him (`Sees` true), at 2500 u does not; the log lines prove it.
- **Existing tests that must change:** none.

## Files to create / change

| File | Change |
|---|---|
| `game_shared/tf_weather_fog.{h,cpp}` | new (server and client builds) |
| `client/render/gl_rmisc.cpp` | `R_UpdateFogParameters` uses `Unpack` (D6.3) |
| `server/world.cpp` | `UPDATE_PACKED_FOG( tf_weather_server::PackedFog( pev->impulse ))` |
| `server/tf_weather_server.cpp` | `PackedFog`, re-apply on the dev command |
| `server/client.cpp` | the fog cull after the P13q decision (D6.4) |
| `server/bot/tf_bot_perception.cpp` | the sight cap (D6.5) |
| `server/tf_weather_test.cpp`, `client/tf_weather_selftest.cpp` | tests |
| `TACTICAL_FORCE.md` | fog values, cull and bot rule |

## Contract

```cpp
namespace tf_weather_fog {
unsigned Pack( int r, int g, int b, int densityByte );
void Unpack( unsigned packed, int &r, int &g, int &b, int &densityByte );
float Density( int densityByte );
float VisibleShare( int densityByte, float dist );
float DistanceAtVisibleShare( int densityByte, float share );       // +inf for byte 0
constexpr int kLightByte = 16, kDenseByte = 36;
constexpr float kCullShare = 0.02f, kBotSightShare = 0.10f;
unsigned WeatherFog( tf_weather_rules::Fog f, tf_weather_rules::TimeOfDay t );   // 0 = none
bool CullsAt( int densityByte, float dist );
float BotSightDistance( int densityByte );
}
namespace tf_weather_server { int PackedFog( int mapPackedFog ); int WeatherFogByte( void ); /* 0 = no weather fog */ }
```

## Evidence plan

Test build, 1600x900, `TF_LOADOUT_DIR` scratch: light and dense fog at day, dusk and night from the same de_dust2 view; a map's own fog colour before
and after the fix (an evidence map with a coloured `fog` key, single-player and multiplayer); the `TFBOTFOG` lines (a bot not engaging beyond the fog
distance and engaging within it); `TFFOGCULL` lines for a far player in dense fog; a ghost in fog (P15ck.1). Real-build smoke run.

## Done when

The self-tests pass, the evidence logs match, both builds succeed, the smoke runs are clean.
