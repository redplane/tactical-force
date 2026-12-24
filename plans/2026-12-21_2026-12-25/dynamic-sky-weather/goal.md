# P15ck: dynamic sky and weather (goal, product owner)

- **Status:** **13 of 13 questions resolved, plus 9 product-owner decisions (D1 to D9) made on the human's behalf. APPROVED** by the
  human 2026-12-25 (relayed by the coordinator). The human pre-approved this gate ("I approve, I only care about the final result"), so the
  feature list (`features.md` in this folder) and the task folders `p15ck1-*` to `p15ck10-*` follow directly.
- **Basis:** the architect's proposal `proposal.md` (this folder), agreed by the human with the answers below. Where this file and the proposal
  differ, this file wins (Q5, Q11 and Q12 changed the proposal).
- **Author:** product-owner agent, 2026-12-25. Next free number: P15ck (P15cj.1 is the last one used).

## Request (human, verbatim as quoted in the proposal)

> Ghost and Zombie are darker (dusk or early night), sometimes rain or fog. The fog and rain pass through the ghost body. The other modes pick at
> random: dawn, dusk, night or original, sometimes rain, snow or fog. Every mode can have a thunderstorm. Skies we use are copied into the game.

Added 2026-12-25 with the approval: Create Server has a weather option; the end-of-match vote gets a weather stage after the map stage (a
"Random" choice included; nobody votes -> the section 4 random rules); no client rain-density setting; single-player has no weather.

## Goal

Give every multiplayer map a time of day and a weather, so that matches look and feel different from one map to the next: Ghost and Zombie
play in the dark (dusk or night, sometimes rain, fog or a thunderstorm), the other game plays pick at random among the map's own look, dawn,
dusk and night, sometimes with rain, snow, fog or a thunderstorm. The weather must never become an unfair advantage: the HUD, crosshair,
scope and minimap stay readable, players are never pitch black, the ghost is never revealed by rain or fog stopping at his body, rain never
falls indoors, and a player cannot switch the weather off on his own machine. The host can choose or switch off the weather in Create Server,
and the players choose it together in the end-of-match vote. Single-player keeps each map exactly as its author made it.

## Scope and assumptions

**In scope**

- A weather plan picked once per map load by fixed rules (time of day, precipitation, fog, thunderstorm, sky), the same for every player of
  the server, late joiners included; logged in both builds.
- Night, dusk and dawn darkness and colour tint; sky swap to imported skies; rain and snow that stay outdoors; weather fog; thunderstorm
  flashes and thunder; rain, wind and thunder sounds.
- The ghost-translucency fix so rain, snow, particles and fog pass through the ghost body.
- Sky and sound assets imported to a dev install by `scripts\import-dev-assets.bat` from a committed names-and-hashes manifest (never
  committed images or sounds), with a safe fallback to the map's own sky when they are missing.
- A per-map exclusion data file (kinds banned per map or group of maps, including "no snow" for desert maps).
- Create Server weather settings and an end-of-match vote stage for the weather.
- Fog shortens bot sight (night does not).
- A CLAUDE.md convention bullet (and the matching "Project wiring" blocks in `.claude/agents/`) for the weather rules.
- Video recordings of the finished result for the human's phone.

**Out of scope**

- A real moving sun or new shadows on GoldSrc / CS maps (not possible without maps compiled for it, proposal section 1).
- Weather changing during a map (each round keeps the map's weather; a slow dusk-to-night change is a later request).
- Weather in single-player (Q12).
- A client setting to lower or turn off rain, snow, fog or darkness (Q11).
- Locking the player's `brightness` / `gamma` (Q10).
- Lightning lighting only the outdoors (Q13: a global flash is accepted).
- Changing the engine (stock Xash3D FWGS stays unmodified).

## Constraints (facts from the requirement, not technology choices)

- Windows x64, multiplayer listen and dedicated servers up to 32 players (P15ce.9), bots on the server.
- Third-party skies and sounds come from the human's local folders (the sky pack in `Downloads\counter_strike_sky`, the CS RED ambience
  folder already used for de_dust2_cz); a dev install gets them only through the import script; the real game without them must still run
  and look like today's maps.
- Performance: heavy rain costs at most 10 % FPS against clear weather on de_dust2 (proposal section 11).
- Anti-wallhack (P13q) stays: fog must not let a modified client see more than an honest one; bots stay exempt.

## Open questions (all resolved)

- [x] **Q1 Chances.** Answer: as in proposal section 4 (Dark: Dusk 50 / Night 50; rain 45; fog 60 / 30 / 10; storm 35 % of rainy maps.
  Open: Original 40 / Dawn 20 / Dusk 20 / Night 20; None 70 / Rain 18 / Snow 12; fog 80 / 15 / 5; storm 30 % of rainy maps), with its
  fairness limits (Night + Dense fog -> Light; Snow + Original -> Dawn; a storm always has rain and the storm sky). Pinned by a self-test.
- [x] **Q2 When it changes.** Answer: once per map load; every round of that map keeps it.
- [x] **Q3 Darkness.** Answer: Night 0.38 with a player-model light floor of 0.5 (Dawn 0.80, Dusk 0.60), final values tuned by screenshot.
- [x] **Q4 Bot sight.** Answer: fog shortens bot sight (to the fog distance), night does not. (Single-player NPCs are unaffected because
  single-player has no weather, Q12.)
- [x] **Q5 Settings.** Answer (human, 2026-12-25): YES, Create Server has a weather option. AND the end-of-match vote gets a further stage
  after the map is chosen, where players vote the weather (time of day / weather kind, with "Random"). If nobody votes, the weather is
  randomized by the section 4 rules. Details: decisions D1 to D5.
- [x] **Q6 Snow.** Answer: no snow in Ghost or Zombie; no snow on desert maps, through the per-map list (Q7).
- [x] **Q7 Per-map exclusions.** Answer: yes, a per-map data file bans kinds per map (or a group of maps by name prefix).
- [x] **Q8 Skies.** Answer: the slots of proposal section 3.2 are approved, including `c2nite` (city night, urban maps only) and the three
  1024 px skies (7-Zip needed at import).
- [x] **Q9 Sounds.** Answer: use the CS RED ambience files (rain, thunder1, thunder2, thunder_clap, wind, coldwind); moderate volume so
  footsteps stay audible.
- [x] **Q10 Brightness lock.** Answer: no lock; the player's own `brightness` / `gamma` are left alone.
- [x] **Q11 Client density setting.** Answer (human): NO. Players cannot lower or turn off rain; clients follow the server. The proposal's
  `cl_tf_weather_density` is removed from the design.
- [x] **Q12 Single-player.** Answer (human): weather OFF in single-player; SP plays the map's original sky, light and fog. **This is a
  human-named exception to the SP/MP parity rule** (like "bots are multiplayer only"), recorded in CLAUDE.md by P15ck.2.
- [x] **Q13 Lightning indoors.** Answer: a global flash (indoor walls brighten a little too) is acceptable.

## Decisions made by the product owner on the human's behalf (gate pre-approved; the human may override any)

- **D1 Create Server rows.** Two rows, shown for every multiplayer game play:
  - "Weather": Random (default), Off, Clear, Rain, Snow, Fog, Thunderstorm.
  - "Time of day": Random (default), Original, Dawn, Dusk, Night. It is greyed out when Weather is Off.
  - In Ghost and Zombie the choices those game plays never use are not offered (Snow; Original, Dawn). A saved setting that does not fit the
    selected game play falls back to Random. The rows are saved and restored like the other Create Server rows.
  - The rows set the host's weather settings for every map the server plays **without** a vote (the first map, the vote switched off, a
    bot-only server, a console map change).
- **D2 Vote stage.** A third stage, "Weather", follows the map stage (10 s, closes 1 s after every human has voted, like the other stages).
  One screen holds two rows of tiles and each human picks one tile per row:
  - Time of day: Random, Original, Dawn, Dusk, Night.
  - Weather: Random, Clear, Rain, Snow, Fog, Thunderstorm.
  - Only the choices allowed for the winning game play and the winning map are offered (Ghost / Zombie: no Original, Dawn or Snow; a map whose
    data file bans a kind: that kind is not offered). "Random" is always offered and is the highlighted default.
  - The rows are tallied separately. A tie is broken at random among the tied choices. A row with no votes, or won by Random, is picked by the
    section 4 rules (respecting the game play family, the other row's result, the map exclusions and the fairness limits).
  - The result screen (3 s) shows the map and the weather together; the voted weather applies to that one next map only.
  - The stage is skipped when the host's weather is Off.
- **D3 Fairness limits beat votes.** A voted combination the fairness limits forbid is corrected the same way as a random one (Snow +
  Original -> Dawn; Night + Dense fog -> Light fog; Thunderstorm -> rain and the storm sky), and the log line says so.
- **D4 "Fog" choice.** Choosing Fog (vote or Create Server) gives fog with no rain or snow; Light or Dense is picked by the section 4 fog
  chances conditioned on fog being present (Night -> Light). "Clear" means no rain, no snow, no fog, no storm.
- **D5 Weather Off.** Off means every map plays its original sky, light and fog with no weather, exactly as today (the proposal's
  `tf_weather 0`).
- **D6 Single-player.** Every weather setting and the test-build weather commands are ignored in single-player; SP never sends weather and
  never swaps the sky. A saved game from before this feature loads unchanged.
- **D7 Desert maps.** The first "no snow" list holds every `de_dust*` map (de_dust, de_dust2, de_dust2_cz and any other installed one) plus
  any other installed map the developer judges a desert map from a screenshot; the PR names the list. The data file is editable later without
  a code change.
- **D8 City night sky.** `c2nite` (slot `tf_night3`) is used only on maps the per-map data file marks as urban; the PR names the first list
  (judged from screenshots).
- **D9 Evidence videos.** Besides screenshots, the final task records short videos (MP4, 1600x900 game window, about 10 to 30 s each) of the
  finished feature and sends them to the human's phone; videos are never committed (like large screenshots).

## Proposed stories (the feature list in `features.md` details them)

| ID | Story | Proposal part |
|---|---|---|
| P15ck.1 | Rain, snow, particles and fog pass through a ghost body (no rain-free silhouette) | W4 |
| P15ck.2 | One weather plan per map by the rules; SP off; host settings; message; log; per-map data file | W1 |
| P15ck.3 | Imported skies and the sky swap, with a safe fallback | W2 |
| P15ck.4 | Dawn, dusk and night darkness and tint, with fair visibility | W3 |
| P15ck.5 | Rain and snow that stay outdoors, with their sounds | W5 |
| P15ck.6 | Weather fog (and the map fog colour fix), fog anti-wallhack, fog shortens bot sight | W6 |
| P15ck.7 | Thunderstorm: lightning flashes and thunder | W7 |
| P15ck.8 | Create Server weather rows | Q5 |
| P15ck.9 | End-of-match vote: the weather stage | Q5 |
| P15ck.10 | End-to-end acceptance: every game play, the conventions, videos for the human | all |
