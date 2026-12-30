# P15cu.1 Hostage HP bar while a hostage is led - implementation plan

Approved by the human ("I only care about the final result. Do it"); implemented straight away. Design: `architecture-design.md` (D1.1 to D1.7).

## Changes
- **Branches / PRs:** PrimeXT `tf/p15cu1-hostage-hp-bar` from `tf-base-458` (-> `master`, tag next free `tf-base-N`); `hl` `features/p15cu1-hostage-hp-bar` (gitlink bump, this folder, evidence).
- **Create (PrimeXT):** `game_shared/tf_hostage_hp.{h,cpp}` (pure rules: `LedTeamOf`, `Shows`, `Compare`, `Encode`/`Decode`, heights, `PlaceBar`), `server/tf_hostage_hp_server.{h,cpp}` (`Frame`, `BuildFor`, `BuildForTeam`, `TFHostHP` sends and `TFHOSTHP` logs), `client/tf_hostage_hp_client.{h,cpp}` (message, store, draw), `client/tf_overhead_draw.h` (`HeadClear`, `DrawBar` shared with the name tags).
- **Change (PrimeXT):** `client/tf_name_tags_client.cpp` (uses the shared painters, no behaviour change), `server/user_messages.{h,cpp}` (`gmsgTFHostHP`), `server/client.cpp` (Reset / PutInServer / Disconnect / Frame), `client/hud_msg.cpp`, `client/hud_redraw.cpp`, `client/hud.cpp` (Reset), `client/CMakeLists.txt`, `server/CMakeLists.txt`, `client/tf_hostage_selftest.cpp`, `server/tf_hostage_test.cpp`, `TACTICAL_FORCE.md`.
- **Decision on "led":** control `LedByRebel` / `LedBySf` **and** the hostage follows and does not cower (a hostage its rescuer stopped, H59, keeps `LedBySf` but shows no bar: H118).
- **Wire:** user message `TFHostHP`, `MSG_ONE`, variable: byte n, n x (u16 entity index, byte health %). Health only: no trait, leader or position; bots get nothing.
- **Receivers:** `tf_name_tags::ViewerOf` (a human on a team gets his team's led hostages, a human on no team in a team mode gets all, nobody in single-player or a mode without teams).
- **Test deviation from the design:** the design's stage uses a second human client; the one human host is switched through Rebel / Special Force / no team instead (the pattern of the P15cq.7 radar stage), and the rule lists of all three teams are also read in the frame of each event. Same checks, no second game instance.
- **FGD / weapons / loadouts:** none. **Database:** none. **Environment variables:** none.

## Test cases
- `client/tf_hostage_selftest.cpp` (`tf_hostage_selftest`): `TestHostageHpLed` (every control x following), `TestHostageHpShows` (viewer x team x led), `TestHostageHpWire` (round trips of 0, 1, 32 entries; short / long / n 33 / health 0 and 101 / entity 0; `Compare` None / Values / Set; the 32 and the minimap colour), `TestHostageHpHeights` (anchor, head, `PlaceBar` edges, NaN), `TestHostageHpClientStore` (two entries, replace, empty, bad message, Reset).
- `server/tf_hostage_test.cpp`: stage `tf_test_hostage hpbar` (15 rows x 3 receivers: rebel-lead, health 40, health below 1 %, SF take-over, SF stop, SF recall, Lost, Going home, Held, Rebel lead, Rebel stop, Escaping alone, zone run ended, Rebel lead, killed; the same-frame rule lists; bots get 0 messages) and `hpbar-state <row>` for screenshots.
- Existing tests touched: none.
