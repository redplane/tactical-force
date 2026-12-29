# P15cr.5: Classic, Survivor or Mix in Create Server and the vote: architecture design

- **Task:** `31. P15cr.5 Classic, Survivor or Mix in Create Server and the vote`, feature F14 (P15cr.5).
- **Depends on:** 30 (P15cr.4: `game_shared/tf_zombie_type.*`, the cvars `tf_zombie_type` / `tf_zombie_type_vote`, the Mix roll and the
  "Classic round / Survivor round" text). Fork branch `tf/p15cr5-zombie-type-menus` **from `tf/p15cr4-survivor`** (task 30's branch head; it
  may start as soon as 30's branch has the `tf_zombie_type` files), rebased onto the `tf-base-N` that contains 30; hl branch
  `features/p15cr5-zombie-type-menus`. Own worktree and own dist. **Merges after 30.**
- **Status: ready after 30** (its pure parts and menus can be built in parallel on 30's branch). Approved under the human's standing
  authorisation of 2026-12-29 (goal Q9-Q11).
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-433` (`d911bbe9`). No production code.

## Goal

The host chooses Classic, Survivor or Mix in Create Server (and a dedicated server in its config), the players vote it under the Zombie tile of
the end-of-match vote, and the server list shows "Zombie (Classic / Survivor / Mix)".

## What task 30 provides (do not redefine)

- `tf_zombie_type::ZombieType` Classic / Survivor / Mix, `Word` ("classic", "survivor", "mix"), `Label`, `FromWord`, `FromSaved`,
  `DisplayLabel` ("Zombie (Survivor)"), `RoundKindFor`, `RoundAnnounce`.
- Server cvar **`tf_zombie_type`** (default `classic`, `FCVAR_SERVER`), read at every map load by `tf_zombie_type_server::BeginMap` (before
  `tf_handshake_server::Publish`); internal one-shot **`tf_zombie_type_vote`** (`""`), read and cleared by the same `BeginMap` (a valid value
  wins for that map only). `tf_zombie_type_server::MatchType()` = the type of the running map.
- The Mix roll per round and the announcement on the HUD (A8). This task shows them in its evidence.

## What exists

- Create Server: `tf_create_server::GameForm` / `GamePlan` (`weather` and `botChat` settings kept apart from `settings` and executed after it),
  `menu/tf_create_server_menu.cpp` (rows, `ui_tf_cs_*` archived cvars, rows hidden or greyed per game play).
- Vote: `tf_map_vote` (Play stage options = the play names, context = the current play name, `Tally`, `PackWeatherVote` two-row packing,
  `MaxOptionsFor`), `server/tf_map_vote_server.cpp` (`EnterPlay`, `Close`, `EnterMap`, `TryVote`, `CountHumans` for the early close,
  `Outcome`), `CHalfLifeMultiplay::ChangeLevel( map, tfMode, weatherVote )`, `menu/tf_vote_menu.cpp` (Play tiles, the Weather two-row layout).
- Server list: `tf_handshake` (`sv_tf_zombie` "1", `DisplayName` "Zombie"), `tf_server_list.cpp:143` filters by `DisplayName`,
  `tf_join_server_menu.cpp` shows `DisplayName` in the Mode column.

## Decisions

| # | Decision |
|---|---|
| D5.1 | **Create Server:** a row **"Zombie type"** with Classic / Survivor / Mix (`CMenuSpinControl` like Bot chat), shown only when the game play is Zombie, default Classic, saved in **`ui_tf_cs_zombie_type`** (archived; the setting word; an older menu saved none: Classic). `GameForm::zombieType`; `PlanGame` fills `GamePlan::zombieType = { "tf_zombie_type", Word( type ) }` for **every** game play (Classic for a non-Zombie form), executed with the weather settings, so every map reached without a vote uses it. Dedicated server: `tf_zombie_type <word>` in its config. |
| D5.2 | **Vote, Play stage:** when Zombie is offered, the options list is the plays followed by the three kinds **Classic, Survivor, Mix**; the context becomes `PlayContext( currentPlayName, playCount )` = `"<name>|<playCount>"` (no '|' = an old context: no kind row). Same stage, same 10 s. `MaxOptionsFor( Play )` = `kMaxPlayStageOptions` 8 (5 plays + 3 kinds; the message's 192 bytes hold it). |
| D5.3 | **Picks:** `tf_vote <n>` with n <= playCount is the play pick (`g.votes`); n > playCount is a kind pick (`g.kindVotes`, index n - playCount - 1), accepted only when the voter's play pick is Zombie (else refused, `TFVOTE refuse ... why=no-zombie`); a play pick that leaves Zombie clears the kind pick. `myVote` of the Play stage packs both picks like the Weather stage (`PackWeatherVote( playPick, kindPick )`, 1-based, 0 none). A voter counts as voted for the early close when `PlayVoterDone( playPick, kindPick, zombieOption )`: a play pick, and a kind pick when the play pick is Zombie. Bots never vote (unchanged). |
| D5.4 | **Tally:** the play is tallied exactly as today (Zombie wins on its total votes). When Zombie wins, `TallyZombieKind` counts the kind picks of the Zombie voters, a Zombie voter with no kind counting for Mix; the most votes wins, a tie at random among the tied kinds; no Zombie voter (Zombie kept as the current play with nobody voting) -> no type handed over (A9: the host's setting). Logs `TFVOTE zombie-type type=<word|none> counts=<c,s,m> why=<votes|tie-random|none>`. |
| D5.5 | **Handoff:** `tf_map_vote_server::Outcome::zombieTypeVote` (the word, "" none); `ChangeLevel( map, tfMode, weatherVote, zombieTypeVote )` sets `tf_zombie_type_vote` only for a voted map (like `tf_weather_vote`; log `TFVOTE zombie tf_zombie_type_vote="<word>"`); task 30's `BeginMap` uses it for that map and clears it, so the map after it uses the host's `tf_zombie_type`. |
| D5.6 | **Labels:** the Map stage and the Show stage context of a Zombie result read `PlayLabel( Zombie, type )` = "Zombie (Survivor)" (`tf_zombie_type::DisplayLabel`; "Zombie" when no type was voted). The Team stage never runs for Zombie (unchanged). |
| D5.7 | **Vote screen:** in the Play stage the menu parses `PlayContext`; the play tiles are laid out as today; the kind tiles (3 tiles of 150 x 64 units, gap 10) form a second row centred under the Zombie tile (y = `kPlayY + kPlayH + 12`), **visible only after this voter picked Zombie**; the picked kind is outlined (amber), each tile shows its vote count; the hint line says "Pick Classic, Survivor or Mix" until a kind is picked. |
| D5.8 | **Server list:** a new optional published key **`sv_tf_zombie_type`** (`classic|survivor|mix`, set in `tf_handshake_server::Publish` from `tf_zombie_type_server::MatchType()` in a Zombie match, "" otherwise; added to `kPublished` and to `Reassert`); `tf_handshake::Answer::zombieType` (-1 none); new `DisplayLabel( a )` = "Zombie (Survivor)" when the key is valid, else `DisplayName( a )`. The Mode column and its sort use `DisplayLabel`; the Mode filter keeps `DisplayName` ("Zombie" matches every type). An older client ignores the key (shows "Zombie"); `kFormat` and `tf_version.h` unchanged. |
| D5.9 | Single-player: no Create Server row, no vote; unchanged. |

## Database / API / Environment variables

None. **New cvars:** `ui_tf_cs_zombie_type` (menu, archived, default `classic`); published `sv_tf_zombie_type` (server, `FCVAR_SERVER |
FCVAR_UNLOGGED`, locked like the other handshake keys). Uses task 30's `tf_zombie_type` and `tf_zombie_type_vote`. `tf_version.h` untouched.

## Contract

```cpp
// game_shared/tf_create_server.h (additions)
struct GameForm { ...; tf_zombie_type::ZombieType zombieType = tf_zombie_type::kDefaultType; };
struct GamePlan { ...; Setting zombieType; };		// { "tf_zombie_type", <word> }, always filled by PlanGame
bool ZombieTypeRowShown( GamePlay g );			// Zombie only

// game_shared/tf_map_vote.h (additions)
constexpr int kZombieKinds = 3;				// Classic, Survivor, Mix (tf_zombie_type order)
constexpr int kMaxPlayStageOptions = kMaxPlayOptions + kZombieKinds;	// MaxOptionsFor( Stage::Play )
std::string PlayContext( const std::string &currentPlayName, int playCount );
bool ParsePlayContext( const std::string &ctx, std::string &currentPlayName, int &playCount );	// no '|': name = ctx, playCount = -1 (all options are plays)
bool PlayVoterDone( int playPick, int kindPick, int zombieOption );	// 0-based picks, -1 none
enum class ZombieKindWhy : unsigned char { Votes = 0, TieRandom, None };
struct ZombieKindTally { bool voted; tf_zombie_type::ZombieType type; ZombieKindWhy why; int counts[kZombieKinds]; };
ZombieKindTally TallyZombieKind( const int *playVotes, const int *kindVotes, int voters, int zombieOption, float roll );
const char *ZombieKindWhyName( ZombieKindWhy w );	// "votes", "tie-random", "none"
std::string PlayLabel( tf_create_server::GamePlay g, bool typeVoted, tf_zombie_type::ZombieType t );	// "Zombie (Survivor)"; any other play its name

// server/tf_map_vote_server.h
struct Outcome { ...; std::string zombieTypeVote; };	// "" = none

// server/gamerules/multiplay_gamerules.cpp
void CHalfLifeMultiplay::ChangeLevel( const char *chosenMap, const char *tfMode, const char *weatherVote, const char *zombieTypeVote );

// game_shared/tf_handshake.h (additions)
constexpr const char *kZombieTypeKey = "sv_tf_zombie_type";
struct Answer { ...; int zombieType = -1; };		// tf_zombie_type::ZombieType value, -1 = no valid key
const char *DisplayLabel( const Answer &a );		// "Zombie (Survivor)" etc., else DisplayName( a )
```

## Files to create / change

Fork: `game_shared/tf_create_server.{h,cpp}`, `menu/tf_create_server_menu.{h,cpp}`, `game_shared/tf_map_vote.{h,cpp}`,
`server/tf_map_vote_server.{h,cpp}`, `server/gamerules/multiplay_gamerules.cpp` and its header (`ChangeLevel`), `menu/tf_vote_menu.cpp`,
`game_shared/tf_handshake.{h,cpp}`, `server/tf_handshake_server.cpp`, `menu/tf_join_server_menu.cpp`, `client/tf_create_server_selftest.cpp`,
`client/tf_map_vote_selftest.cpp`, `client/tf_handshake_selftest.cpp`, `client/tf_server_list_selftest.cpp`, `server/tf_map_vote_server.cpp`
test stages (`tf_test_mapvote`), `server/tf_handshake_test.cpp`, the client `CMakeLists.txt` only if `tf_zombie_type.cpp` is not yet in the
client list (30 adds it), `TACTICAL_FORCE.md` (Create Server, the vote and the server list paragraphs). hl: the gitlink only.

**Shared with task 30:** `tf_zombie_type.*` (read only here), `multiplay_gamerules.cpp` (30: `DeathNotice`; 31: `ChangeLevel`). Merge after
30. No file shared with 27, 28 or 29.

## Tests to define

Client self-tests (test build):
- `tf_create_server_selftest` `TestZombieTypeRow` (new): `ZombieTypeRowShown` only for Zombie; `PlanGame` of a Zombie form with Survivor sends
  `tf_zombie_type survivor`, a Default form sends `classic`; `settings` (8 names) unchanged; `FromSaved` of nothing is Classic.
- `tf_map_vote_selftest` `TestPlayContext`, `TestPlayVoterDone`, `TestTallyZombieKind` (new): context round trip and the old format; done
  rules (Zombie without kind not done, another play done, no pick not done); tally: 2 Survivor / 1 Mix -> Survivor; a Zombie voter with no
  kind counts Mix; a 1 / 1 tie broken by the roll; non-Zombie voters ignored; no Zombie voter -> `voted` false; `PlayLabel`.
- `tf_map_vote_selftest` `TestPlayStageEncode` (new): a Play stage with 5 plays + 3 kinds encodes and decodes within 192 bytes;
  `MaxOptionsFor( Play ) == 8`; a packed `myVote` decodes to (Zombie, Survivor).
- `tf_handshake_selftest` `TestZombieTypeKey` (new): `ParseAnswer` with `sv_tf_zombie_type\survivor` -> `DisplayLabel` "Zombie (Survivor)";
  without the key or with "x" -> "Zombie"; a non-Zombie answer ignores the key.
- `tf_server_list_selftest` (new lines): the Mode filter "Zombie" matches a "Zombie (Mix)" server.

Server `tf_test_mapvote` (test build), new stages: `zombie-kind` (the host and two scripted voters: one Zombie + Survivor, one Zombie without
kind -> tie Survivor / Mix broken at random; the outcome's `zombieTypeVote`; a kind pick without the Zombie play refused), `zombie-early`
(a Zombie voter without a kind keeps the stage open; with a kind it closes 1 s later), `zombie-handoff` (`ChangeLevel` sets
`tf_zombie_type_vote`; after the load `TFZOMBIE type=survivor why=voted` and the cvar is empty; the next map `why=host`).
`tf_handshake_test`: `sv_tf_zombie_type` follows `MatchType()` and is put back when changed by hand.

**Existing tests that change:** `TestVote` / Play-stage tests that assert `MaxOptionsFor( Play ) == kMaxOptions` or the exact Play context text
(the context gains `|<count>` only when Zombie is offered); `tf_handshake_test`'s published-cvar count (8 -> 9). Each is listed in the PR
(approved under the standing authorisation).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, a listen server with bots and a second client)

1. Self-tests 0 failed; the new `tf_test_mapvote` stages and `tf_test_survivor type` ok.
2. Create Server screenshots: the Zombie type row visible for Zombie (Classic default), hidden for Default; Survivor saved and shown again
   after reopening; the started server's `tf_zombie_type survivor` and `TFZOMBIE type=survivor why=host`.
3. A Mix match of at least 10 rounds: both kinds occur (`TFZOMBIE round-kind` lines), "Classic round" / "Survivor round" under the countdown
   (screenshots of each).
4. The vote: screenshots of the Play stage before and after clicking Zombie (the kind row), the Show stage "Zombie (Survivor)"; the next map
   plays Survivor (`why=voted`), the map after it the host's type (`why=host`).
5. The server list (Join Server) shows "Zombie (Survivor)" for a Zombie server and "Zombie (Mix)" after a change of type; the filter Zombie
   lists it.
6. Single-player unchanged. Real-build smoke.

## Done when

The tests pass; the host's row, the vote's kind row, the one-shot handoff and the server list label work together with bots; fork PR merged and
tagged after 30; hl PR merged.
