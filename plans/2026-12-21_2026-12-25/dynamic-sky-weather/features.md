# Features - P15ck dynamic sky and weather (sprint 2026-12-21 to 2026-12-25)

Goal and decisions: `goal.md` (approved 2026-12-25). Design basis: `proposal.md`. The full acceptance criteria, edge cases and evidence of each
feature are in its task folder's `description.txt` (owned by the product owner; the architect and developer must not edit it).

Common to every feature: multiplayer only (single-player has no weather, a human-named exception to the SP/MP parity rule, Q12); no client
setting lowers or turns off any weather (Q11); evidence in the test build (`TF_EXPECT_KIND=test`, `scripts\run.bat` 1600x900, `TF_LOADOUT_DIR`
scratch) plus a real-build smoke run; third-party skies and sounds reach a dev install only through `scripts\import-dev-assets.bat` and are never
committed.

## Priority and build order

| Order | ID | Feature | MoSCoW | Depends on | Parallel with |
|---|---|---|---|---|---|
| 1 | F15ck.1 | Weather passes through the ghost body | Must | none | 2 |
| 2 | F15ck.2 | One weather plan per map by the rules (foundation) | Must | none | 1 |
| 3 | F15ck.3 | Imported skies and the sky swap | Must | 2 | 4, 8, 9 |
| 4 | F15ck.4 | Dawn, dusk, night darkness and tint | Must | 2 | 3, 8, 9 |
| 5 | F15ck.5 | Rain and snow outdoors, with sounds | Must | 1, 2 | 3, 4 |
| 6 | F15ck.6 | Weather fog, fog colour fix, fog cull, bot sight in fog | Must | 2, 4 | 5 |
| 7 | F15ck.7 | Thunderstorm | Should (the request says "every mode can have a thunderstorm") | 3, 4, 5 | 8, 9 |
| 8 | F15ck.8 | Create Server weather rows | Must | 2 | 3 to 7, 9 |
| 9 | F15ck.9 | End-of-match vote weather stage | Must | 2 | 3 to 8 |
| 10 | F15ck.10 | End to end, conventions, videos | Must | 1 to 9 | none |

## F15ck.1 - Rain, snow, particles and fog pass through a ghost body (Must)

As a Special Force player hunting a ghost, I want the weather behind the ghost to look like everywhere else, so that he is never given away by
a hole in the rain. Key criteria: no drop-, flake- or particle-free silhouette behind any faded model; fog never makes the ghost more opaque;
opaque models and walls still hide what is behind them. Folder `p15ck1-ghost-weather-through-body/`.

## F15ck.2 - One weather plan per map, chosen by fixed rules (Must, foundation)

As a player, I want each multiplayer map to get a fair random time of day and weather; as a host, to force or switch it off; as a single-player,
the map's own look. Key criteria: the Dark (Ghost, Zombie) and Open chance tables pinned by a self-test; fairness limits; once per map load, the
same for every player and late joiners; a per-map data file of banned kinds (no snow on desert maps) and urban maps; host settings with
refusals logged; single-player never gets weather; a TFWEATHER line per map load in both builds; the CLAUDE.md weather convention bullet. Folder
`p15ck2-weather-rules/`.

## F15ck.3 - Imported skies and the sky swap (Must)

As a player, I want the sky to match the time of day and weather; as the human, the skies I chose copied into the game. Key criteria: the
approved slots (including the city night sky and the three 1024 px skies) imported by checksum from a committed manifest; the plan's sky for
every player; storm / overcast skies darkened by time of day; a missing sky never shows the engine's "desert" fallback. Folder
`p15ck3-sky-assets-and-switch/`.

## F15ck.4 - Dawn, dusk and night darkness and colour (Must)

As a player, I want darker, coloured dawn, dusk and night while still seeing players and my HUD. Key criteria: Dawn 0.80, Dusk 0.60, Night
0.38 (tuned by screenshot); player-model light floor about 0.5; tints; lamps and dynamic lights unchanged; HUD, scope, minimap, menus
unchanged; the player's brightness / gamma untouched. Folder `p15ck4-darkness-and-tint/`.

## F15ck.5 - Rain and snow that stay outdoors, with sounds (Must)

As a player, I want rain or snow outdoors that stops at roofs, with rain and wind sounds. Key criteria: no rain indoors, stops at roof edges,
seen through windows; drops never stop on players or the ghost; rain sound loud outside and quiet inside at a moderate level; no client density
setting; at most 10 % FPS cost; CS RED sounds imported by checksum. Folder `p15ck5-rain-and-snow/`.

## F15ck.6 - Weather fog, the fog colour fix, fog anti-wallhack, bot sight (Must)

As a player, I want fog that hides distant enemies equally for everyone, bots included. Key criteria: light and dense fog coloured by time of
day; a map's own fog colour fixed (single-player too); players beyond the almost-opaque distance not sent to human viewers (bots exempt);
bots do not see beyond the fog (night does not limit them). Folder `p15ck6-weather-fog/`.

## F15ck.7 - Thunderstorm (Should)

As a player in a storm, I want lightning flashes and thunder that feel dramatic but never blind me. Key criteria: a strike every 6 to 25 s, the
same for every player; 1 to 3 pulses, no white-out; thunder 0.3 to 3 s later; no gameplay effect. Folder `p15ck7-thunderstorm/`.

## F15ck.8 - Create Server weather rows (Must)

As a host, I want to choose the weather and time of day, or random, or off. Key criteria: Weather (Random, Off, Clear, Rain, Snow, Fog,
Thunderstorm) and Time of day (Random, Original, Dawn, Dusk, Night) rows; Ghost / Zombie hide Snow, Original, Dawn; Off greys out Time of day;
saved and restored; applies to maps reached without a vote. Folder `p15ck8-create-server-weather/`.

## F15ck.9 - End-of-match vote: the weather stage (Must)

As a player, after we chose the next map, I want to vote its time of day and weather. Key criteria: a third stage after the map stage, two rows
of tiles with Random; offered choices filtered by game play and map bans; rows tallied separately, ties random, no votes -> the F15ck.2 rules;
fairness corrections logged; the next map plays the voted plan (that map only); skipped when the host's weather is Off. Folder
`p15ck9-vote-weather-stage/`.

## F15ck.10 - End to end, the conventions, and videos for the human (Must, final)

As the human, I want to see the finished weather in every game play, recorded as phone videos. Key criteria: every game play and the
single-player "no weather" case shown together; values tuned by eye confirmed by the human; the complete CLAUDE.md bullet and the agent wiring
blocks; TACTICAL_FORCE.md updated; nine short MP4 clips sent to the human's phone, never committed. Folder `p15ck10-weather-acceptance/`.

## Open questions

None. Every question of the proposal is answered (goal.md Q1 to Q13), and the remaining product details were decided as D1 to D9 on the
human's behalf under his pre-approval; he may override any of them.
