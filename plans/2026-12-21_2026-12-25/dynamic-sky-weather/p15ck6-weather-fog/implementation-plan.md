# P15ck.6 implementation plan: weather fog, the map fog colour fix, fog anti-wallhack, bot sight in fog

Approved by the human on 2026-12-25 (whole feature, every gate). Contract: `description.txt`, `architecture-design.md` (unchanged).

## Branches / PRs
- Fork `redplane/PrimeXT`: `tf/p15ck6-weather-fog` from `tf-base-371`; PR into `master`, merge, tag the next free `tf-base-N` (checked with `git ls-remote --tags` at merge time; ck5 and ck9 run in parallel: merge `master` into the branch and rebuild if it moved).
- hl: `features/p15ck6-weather-fog` from `origin/main`: plan, evidence, the `game/primext` gitlink bump, the P15ck sentence in `CLAUDE.md` and the three agent wiring blocks.

## Changes
Fork (`game/primext`)
- NEW `game_shared/tf_weather_fog.{h,cpp}` (server + client builds, `server/CMakeLists.txt`, `client/CMakeLists.txt`): `Pack` / `Unpack` (correct shifts), `Density`, `VisibleShare`, `DistanceAtVisibleShare`, `ColourFor( time )`, `DensityByteFor`, `WeatherFog( fog, time )`, `CullDistance` / `CullsAt` (98 % opaque), `BotSightDistance` / `BotSightBlocked` (90 % opaque).
- `client/render/gl_rmisc.cpp`: `R_UpdateFogParameters` unpacks with `tf_weather_fog::Unpack` (the colour bug, every map fog, single-player and multiplayer).
- `server/tf_weather_server.{h,cpp}`: `PackedFog( mapFog )`, `WeatherFogByte()`, `FogCulls()` / `FogCullsAt()` (the human-viewer cull decision; bots, the viewer, items, the portal pass and a packet without a PVS set are never culled), `DevApply` re-applies the fog at once.
- `server/world.cpp`: `UPDATE_PACKED_FOG( tf_weather_server::PackedFog( pev->impulse ))`.
- `server/client.cpp`: `AddToFullPack` applies `FogCulls` last (after the P13q and ghost decisions, never for the ghost camera-only send); the kill cam records it as culled.
- `server/tf_occlusion.{h,cpp}`: `TF_Occlusion_ViewOrigin` (the view origin recorded for the packet, the cull measures from it, so a spectator camera is respected).
- `server/bot/tf_bot_perception.cpp`: `Sees` returns false beyond `BotSightDistance`; log `TFBOTFOG` (test build). Hearing, the radar and the server position notes are unchanged.
- Test build only: cvar `tf_dev_fogcull` (`TFFOGCULL` lines), self-tests below.
- `TACTICAL_FORCE.md`: section "Weather fog (P15ck.6)".

hl: this plan, `evidence.md` and `evidence/`, `game/primext` gitlink bump, `CLAUDE.md` and the three agent wiring blocks (one sentence).

No weapon, loadout, FGD, back-weapon or ground change (not a weapon task). No database, no new environment variable, no real-game cvar or message. No `description.txt` change.

## Tests
- `server/tf_weather_test.cpp` (`tf_test_weather`, new `TestFogRules`, `TestFogServer`): Pack / Unpack round trips and the old-expression bug case, density, visible share, the two distances (within 1 %), byte 0 never culls, boundary just under / over, colours per time, `PackedFog` passthrough with no fog / single-player, the weather fog with Dense and Light, `FogCullsAt` for a human (cull), a bot (exempt), the viewer, an NPC, an item, the portal pass, no PVS set. The running plan is restored.
- `client/tf_weather_selftest.cpp` (`tf_weather_selftest`, new `TestWeatherFog`): the same round trip and bug case, distances, colours, and the renderer path (`R_UpdateFogParameters` with a packed fog in the movevars).
- Existing tests touched: none (additions only).

## Evidence (test build, 1600x900, own worktree dist, `TF_LOADOUT_DIR` scratch, no mouse capture)
Light and dense fog at dawn / dusk / night and in daylight from the same view; a map's own fog colour after the fix (single-player and multiplayer, and the wrong colour before); a ghost in dense fog; `TFFOGCULL` lines (a far player not sent to a human, a bot still told); `TFBOTFOG` and `tf_test_bot_vision` (a bot not seeing beyond the cap, seeing within it, still knowing him from the server note); real-build smoke runs.
