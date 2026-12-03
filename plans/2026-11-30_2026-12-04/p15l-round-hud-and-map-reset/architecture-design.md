# P15l - round HUD and map reset: architecture design (only what changes)

- **Task:** P15l. Feature F15.10. Fork branch `tf/p15j-round-hud-and-map-reset` from `tf-base-121`; hl branch `features/p15j-round-hud-and-map-reset`.
- **Changes:** P15f R2 (round-end text), R8 (clock), Q-F5 (map reset); P15g N6 (placement), N4. Everything else of P15f/g/h stands.
- **References:** ReGameDLL_CS `1f16a7f2`: `multiplay_gamerules.cpp:611-690` (`CleanUpMap`: `UTIL_RestartOther` over breakables, doors, water, trains, buttons, armoury...; `UTIL_RemoveOther` grenades; `RemoveGuns`; the reset-decals event), `util.cpp:1493-1545` (`UTIL_RestartOther`, `UTIL_RemoveOther`), `func_break.cpp:132` (`CBreakable::Restart`), `doors.cpp:251`, `plats.cpp:821`.

## D1. Round-end text (human item 1)
P15e's `OnBombDefused` centre print is removed; no win type prints text. Kept: "Round draw" and "The bomb has been planted!" (mid-round, not a round-end text; flagged).
Nothing else printed the other CS strings ("Target bombed" never existed in TF).

## D2. The framed clock (item 2)
Pure layout `hud_panels::LayoutClock( Metrics )`: the box is one ammo-row high (`LayoutAmmo` rowH), width = 5 digit cells + 2 pads, centred at the
bottom with the same bottom margin as HP / AMMO; drawn by `HUD_DrawPanelBox` (same gradient, radius and alpha). Digits are the baked ammo digits (D = `CommonDigit`),
colon a baked glyph. Text `tf_round_rules::FormatClockPadded( seconds )` -> `mm:ss` always 5 chars (0:05 -> `00:05`, 150 -> `02:30`, 600 -> `10:00`; capped 99:59, NaN / negative -> `00:00`).
The old `FormatClock` stays (its tests untouched). Colours: normal HUD colour, red for the last 10 s (round and bomb), blue in the freeze.

## D3. Bomb time in the frame and the icon beside it (item 3)
**Human decision 2026-12-03** (replaces the coordinator's earlier "frozen round time" default, and P15f R8 / the P15e rule that the clock hides while planted): after the plant the frame shows the bomb's remaining seconds, for both teams. Display only.
| State | Frame shows |
|---|---|
| freeze / live, no bomb | round time |
| bomb planted (`TFBomb` state 1) | **bomb remaining** = `timer - (now - plantAt)`, clamped at 0, `plantAt = stamp - elapsed` (as P15g); red in the last 10 s; for everybody, both teams, dead or alive |
| defused / exploded / round end | the planted state ends: back to the round-time rules (state 0 at round end; explosion / defuse end the round, the clock hides in Ended as before) |
Pure rule `tf_round_rules::ClockSeconds( phaseLeft, bombPlanted, bombRemaining )` picks the number so the switch is testable. No position, no new message.
Icon: `tf_bomb_notify::PlaceBeside( frameRect, ... )` sizes the canvas so the glyph ink (94 x 84 of 256 x 128) is `kIconInkOfFrame` of the frame height, vertically centred on the frame, its right edge `gap` left of the frame. Real-pixel metrics like the panels. P15g timing / colours / fades untouched.

## D4. Map reset (item 4), multiplayer bomb defuse only
Entities that HL deletes when broken or fired (breakables, one-shot movers) cannot be "restarted" in place, so the map data is replayed:
`server/tf_map_reset.{h,cpp}`: while the map loads, `ED_ParseEdict` hands every entity of a restorable class (and every `parent` key) to `tf_map_reset::Record`;
`CleanUpMap` calls `tf_map_reset::RestoreAll`: for each record the live entity (if any) is hidden and removed, a new one is created from the recorded key/values and spawned like at map load.
Parented entities (parent or child) are skipped and counted. Pure rules (`game_shared/tf_map_reset_rules.h`): `IsRestorable( classname )` and `ShouldSkip( hasParent, isParent )`.
Restored classes: `func_breakable`, `func_pushable`, `func_door`, `func_door_rotating`, `func_plat`, `func_platrot`, `func_train`, `func_tracktrain`, `func_button`, `func_rot_button`, `func_wall_toggle`, `func_water`.
Cleared: `gib`, `grenade`, `weaponbox`, floor `weapon_c4`, planted C4, corpses (hidden), decals (new message `TFMapReset`: the client calls `R_DecalRemoveAll( 0 )` = every non-permanent decal, and kills every temporary entity), armouries (P15f).
Out of scope: triggers and logic (`trigger_*`, `multi_manager`, `trigger_auto`), lights, `env_*`, ambient sounds, cyclers, chargers, `func_rotating`, `func_conveyor`, entities with a parent, NPCs, map-placed pickups, `item_*`. `func_wall` / `func_illusionary` are static.
Logs (both builds): `TFMAPRESET records=<n> restored=<n> skipped=<n> breakables=<alive>/<total>`.
