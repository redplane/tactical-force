# 79. P15cz.3 Choosing Gun game - Random, Create Server, the vote and the server list - architecture design

- **Task:** folder 79, P15cz.3, feature F60. Decisions G1 (Random, the Create Server row), G2, G3, G4, reading R4
  (`gun-game-p15cz/goal.md`, approved 2027-01-01).
- **Depends on:** 77 (`tf_deathmatch_type`, `tf_gungame_server::BeginMap` / `MatchType` / `OnMatchStart`). **Needed by:** 82. Fork branch
  `tf/p15cz3-gungame-choice` from the `tf-base-N` that contains 77; hl branch `features/p15cz3-gungame-choice`. Own worktree and dist. May run
  in parallel with 78, 80 and 81 (shared file: `server/tf_gungame_server.cpp`, separate functions; merge in task order).
- **Status: ready after 77.** Unblocked 2027-01-01: the human approved decision G22 / reading R5 (the four checks of
  `client/tf_map_vote_selftest.cpp` that pin the 9-option Play stage change to 15 options, listed under "Tests") and answered Q-GG2 with G21
  ("Update client": an older client loses the Play stage, no compatibility work; D3.13).
- **Author:** architect agent, 2027-01-01. Code read at `tf-base-481`: `game_shared/tf_map_vote.{h,cpp}` (`PlayKindCount`, `PlayContext`,
  `ParsePlayContext`, `PlayVoterDone`, `TallyZombieKind`, `PlayLabel`, `SplitPlayLabel`, `Encode`, `ParseStateText`, `MaxOptionsFor`),
  `server/tf_map_vote_server.cpp` (`EnterPlay`, `Counts`, `SendTo` with its 192-byte buffer, `Close`, `EnterMap`, `TryVote`, `Outcome`),
  `menu/tf_vote_menu.cpp` (`KindStart`, `Layout`, `Refresh`, `kSlots`), `game_shared/tf_create_server.{h,cpp}` (`GameForm`, `GamePlan`,
  `PlanGame`, `ZombieTypeRowShown`), `menu/tf_create_server_menu.{h,cpp}` (the Zombie type row and `LayoutRows`),
  `game_shared/tf_handshake.{h,cpp}`, `server/tf_handshake_server.cpp`, `multiplay_gamerules.cpp` (`ChangeLevel`), the P15cr.5 and P15cs.5
  designs (folders 31, 37).
- **Conventions followed:** the P15cr.5 / P15cs.5 Zombie type pattern exactly (host cvar + one-shot vote cvar read and cleared at map load,
  a kind row under a play tile, a Create Server row shown for its game plays only, an optional published key for the server list).

## Goal

The host picks Default, Gun game or Random for a Team Deathmatch or Free For All match (Create Server or config), the voters pick it under the
TDM / FFA tile, Random resolves 50 / 50 at each map load and is announced, and the server list shows "Team Deathmatch (Gun game)".

## Decisions

| # | Decision |
|---|---|
| D3.1 | **Random:** `tf_deathmatch_type::DeathmatchType` gains `Random` (Default 0, GunGame 1, Random 2, Count), word `random`, label "Random". `Resolve( Random, roll )`: roll < 0.5 -> Default, else GunGame (roll in [0, 1); NaN -> Default); Default and GunGame resolve to themselves. |
| D3.2 | **Map load (R4):** `tf_gungame_server::BeginMap` reads the one-shot `tf_deathmatch_type_vote` first (valid word -> `why=voted`, then cleared at once, like `tf_zombie_type_vote`), else the host's `tf_deathmatch_type` (`why=host`, a bad text `why=bad-host` = Default). A requested Random draws `RANDOM_FLOAT( 0, 1 )` once for this map load (`why=...` kept, `roll=%.2f`); every map load draws again (a voted Random too). Log `TFGUNGAME type=<resolved> requested=<word> why=<host|voted|bad-host> roll=<r|-> match=on|off mode=<name>`. `MatchType()` returns the resolved type (Default or GunGame), `RequestedType()` the word asked. |
| D3.3 | **Announcement (G2):** only when the requested type was Random: at the first `OnMatchStart()` of the map (TDM / FFA `StartMatch`) every human gets the centre text "Sub game play: Gun game" / "Sub game play: Default" (`UTIL_HudMessage`, channel 3, y 0.25, hold 5 s, white) and the chat note with the same text (`tf_chat_server::Note( Audience::All())`); a human who joins later in the map gets the chat note once at his first spawn. Log `TFGUNGAME announce type=<word> humans=%d`. Once per map load. Bots get nothing. |
| D3.4 | **Create Server (G1):** `GameForm::deathmatchType` (Default / GunGame / Random, default Default); `DeathmatchTypeRowShown( g )` = TeamDeathmatch or FreeForAll; `PlanGame` always fills `GamePlan::deathmatchType = { "tf_deathmatch_type", word }` (the form's choice for TDM / FFA, `default` for the other game plays), executed with the weather settings (kept apart from `settings`, whose 8 names stay). Menu: a row "Sub game play" (`CMenuSwitch` with 3 segments Default / Gun game / Random, in enum order) in the slot under Game play that the Zombie type row uses (the two rows are never shown together; `m_zombieRow` becomes `m_subRow` = either row shown, so `LayoutRows` moves the rows below by one as today); saved in `ui_tf_cs_deathmatch_type` (archived, the word; missing or unknown -> Default), kept while hidden. The test-build menu automation gets `deathmatchtype <word>` (refused while hidden), like `zombietype`. |
| D3.5 | **Vote, options and context:** the Play stage options are the plays, then one kind row per offered play that has kinds, in this order: Zombie (Classic, Survivor, Nemesis, Mix), Team Deathmatch (Default, Gun game, Random), Free For All (Default, Gun game, Random). The context becomes `"<current play name>|<playCount>|<rows>"`, `<rows>` = `<play option index>:<kind count>` per row in option order, comma separated (e.g. `Default|5|4:4,1:3,2:3`). `ParsePlayRows` also accepts the P15cr.5 two-part context (one row under the tile named "Zombie", kind count from the option count, as `PlayKindCount`) and a context with no '|' (no rows). |
| D3.6 | **Sizes (the byte cap):** `kDeathmatchKinds` 3; `kMaxPlayStageOptions` = 5 + 4 + 3 + 3 = **15**; new `kMaxStageOptions` = max( `kMaxWeatherOptions` 11, `kMaxPlayStageOptions` 15 ) = 15, used for every fixed array that holds a stage's counts: `tf_map_vote_server.cpp` (`Counts` bound, the `counts[]` of `SendTo`, `Close`, the weather close), `ParseStateText` (`5 + kMaxStageOptions`), `menu/tf_vote_menu.cpp` `kSlots` (the widgets). The worst Play stage message: 5 header bytes + 15 counts + the context "Team Deathmatch|5|1:3,2:3,4:4" (30 with its zero) + the option strings (50 + 29 + 24 + 24 = 127) = **177 bytes <= the 192-byte send buffer** (pinned by a self-test; 15 bytes to spare). The option labels are never shortened. |
| D3.7 | **Picks:** `tf_vote <n>`: n <= playCount is the play pick; a play pick that moves to another play clears the kind pick. n > playCount is a kind pick at global kind position `n - playCount - 1`, accepted only when it lies in the row of the voter's current play pick (else refused `TFVOTE refuse ... why=no-kind-row`; the Zombie case keeps its word `no-zombie`). `kindVotes[idx]` holds the global kind position (-1 none). `myVote` of the Play stage packs `PackWeatherVote( playPick + 1, kindPos + 1 )` (kind position <= 10, fits the nibble). Early close: `PlayVoterDone( playPick, kindPos, rows )` = a play pick, and a kind pick in its row when the play has a row (G3: a TDM / FFA voter counts as voted only after a kind). Bots never vote (unchanged). |
| D3.8 | **Tally:** the play is tallied as today on its total. If the winner has a row, `TallyKindRow( row, ... )` counts the kind picks of its voters; a voter of that play with no kind counts for the row's no-pick kind (Zombie: Mix, TDM / FFA: Random); the most votes wins, a tie at random among the tied kinds; no voter of the winning play (it won as the current play with nobody voting) -> no type handed over (the host's setting). `TallyZombieKind` stays (a wrapper) so its tests are unchanged. Logs: `TFVOTE zombie-type ...` (unchanged) or `TFVOTE deathmatch-type play=<tdm|ffa> type=<word|none> counts=<d>,<g>,<r> why=<votes|tie-random|none>`. |
| D3.9 | **Handoff:** `Outcome::deathmatchTypeVote` (the word, "" none); `CHalfLifeMultiplay::ChangeLevel( map, tfMode, weatherVote, zombieTypeVote, deathmatchTypeVote )` sets `tf_deathmatch_type_vote` only for a voted map (log `TFVOTE deathmatch tf_deathmatch_type_vote="<word>"`); D3.2 uses and clears it, so the map after it uses the host's `tf_deathmatch_type` (AC5). |
| D3.10 | **Labels:** `PlayKindLabel( g, kind )` = "Team Deathmatch (Gun game)", "Free For All (Random)" (the vote's play name + the kind label; a voted Random shows "(Random)", it resolves at the map load); the Map stage context, the Show context and the weather Show suffix (`WithPlayLabel`) use it; `SplitPlayLabel` recognises the TDM / FFA labels too. The Team stage still runs after a TDM win, whatever the kind; the Weather stage unchanged. |
| D3.11 | **Vote screen:** the play tiles as today; a kind row of 3 tiles (150 x 64, gap 10) centred under the TDM or FFA tile and clamped inside the 1024-unit screen, visible only after this voter picked that play (as the Zombie row); only one kind row is ever visible (the voter has one play pick), so three offered rows fit at every window size. Hint until a kind is picked: "Team Deathmatch: pick Default, Gun game or Random (no pick counts for Random)." (FFA alike). The picked kind is outlined, each tile shows its count. The menu draws the labels the server sent (the server's labels are the truth). |
| D3.12 | **Server list (G4):** new optional published key `sv_tf_deathmatch_type` = the resolved `MatchType()` word (`default` / `gungame`, never `random`) in a TDM or FFA match, "" otherwise (in `kPublished`, set by `Publish`, put back by `Reassert`). `tf_handshake::Answer::deathmatchType` (-1 none or invalid); `DisplayLabel( a )` = "Team Deathmatch (Gun game)" / "Free for all (Gun game)" (the list's own base names) for a Gun game TDM / FFA answer, else today's label (a Default match unchanged). The Mode column and its sort use `DisplayLabel`; the Mode filter keeps `DisplayName` ("Team Deathmatch" matches both). An older client ignores the key and shows "Team Deathmatch"; `kFormat` and `tf_version.h` unchanged. |
| D3.13 | **Older clients (Q-GG2 -> G21, human 2027-01-01: "Update client"):** a client built before P15cz decodes at most 9 Play options and drops the Play stage message (its screen stays on the result until the Map stage); it can still vote the map, the team and the weather. No capability flag is added (every player runs the same build). Accepted by the human. |
| D3.14 | Single-player: no Create Server row, no vote, no Gun game (unchanged). |

## Database changes

None.

## API changes

None (no HTTP API). Network (game messages, changed): the `TFVote` Play stage carries up to 15 options and the three-part context of D3.5
(`Encode` / `Decode` unchanged in layout; only the limit and the context text change). Server info: the optional key
`sv_tf_deathmatch_type` (new).

## Environment variables

None. Cvars:
- `tf_deathmatch_type` (task 77) now accepts `random`.
- `tf_deathmatch_type_vote` (new, server, `FCVAR_UNLOGGED`, default ""): internal one-shot written by `ChangeLevel`, read and cleared by
  `BeginMap`. Never set by hand.
- `sv_tf_deathmatch_type` (new, server, `FCVAR_SERVER | FCVAR_UNLOGGED`, locked like the other handshake keys).
- `ui_tf_cs_deathmatch_type` (new, menu, `FCVAR_ARCHIVE`, default `default`).

## Contract

```cpp
// game_shared/tf_deathmatch_type.h (changes)
enum class DeathmatchType : unsigned char { Default = 0, GunGame, Random, Count };
DeathmatchType Resolve( DeathmatchType t, float roll );		// D3.1
int DisplayLabel( const char *playName, DeathmatchType t, char *out, int size );	// "<playName> (<Label>)"; returns the length (0 and "" on a bad input)

// game_shared/tf_create_server.h (additions)
struct GameForm { ...; tf_deathmatch_type::DeathmatchType deathmatchType = tf_deathmatch_type::kDefaultType; };
struct GamePlan { ...; Setting deathmatchType; };		// { "tf_deathmatch_type", <word> }, always filled
bool DeathmatchTypeRowShown( GamePlay g );			// TeamDeathmatch, FreeForAll

// game_shared/tf_map_vote.h (additions / changes)
constexpr int kDeathmatchKinds = (int)tf_deathmatch_type::DeathmatchType::Count;	// 3
constexpr int kMaxPlayStageOptions = kMaxPlayOptions + kZombieKinds + 2 * kDeathmatchKinds;	// 15 (was 9)
constexpr int kMaxStageOptions = kMaxPlayStageOptions > kMaxWeatherOptions ? kMaxPlayStageOptions : kMaxWeatherOptions;	// 15
constexpr int kMaxKindRows = 3;
struct PlayRow { int playOption; int kindCount; int firstKind; };	// firstKind: the global kind position of its first tile (0-based after the plays)
struct PlayRows { int playCount = -1; int n = 0; PlayRow row[kMaxKindRows]; };
int KindCountFor( tf_create_server::GamePlay g );		// Zombie 4, TeamDeathmatch 3, FreeForAll 3, else 0
PlayRows MakePlayRows( const std::vector<tf_create_server::GamePlay> &plays );	// the row order of D3.5
std::string PlayContext( const std::string &currentPlayName, const PlayRows &rows );	// "<name>|<playCount>|<opt>:<count>,..."
bool ParsePlayRows( const std::string &ctx, int optionCount, const std::vector<std::string> &options, std::string &currentPlayName, PlayRows &rows );	// D3.5 (old two-part and no-'|' contexts accepted)
int RowOfPlay( const PlayRows &rows, int playPick );		// the row index of a play pick, -1 none
int RowOfKind( const PlayRows &rows, int kindPos );		// the row a global kind position lies in, -1 none
bool PlayVoterDone( int playPick, int kindPos, const PlayRows &rows );	// D3.7 (the P15cr.5 overload with zombieOption stays)
enum class KindWhy : unsigned char { Votes = 0, TieRandom, None };
struct KindTally { bool voted; int kind; KindWhy why; int counts[kZombieKinds]; };	// kind: the index within the row
KindTally TallyKindRow( const PlayRow &row, const int *playVotes, const int *kindPos, int voters, int noPickKind, float roll );	// D3.8
std::string PlayKindLabel( tf_create_server::GamePlay g, int kind );	// D3.10 (Zombie: tf_zombie_type labels, TDM / FFA: tf_deathmatch_type labels); "" when g has no row
// existing: PlayLabel, TallyZombieKind, PlayKindCount, PlayContext( name, playCount ), ParsePlayContext stay for their callers and tests

// server/tf_map_vote_server.h
struct Outcome { ...; std::string deathmatchTypeVote; };	// "" = none

// server/gamerules/gamerules.h, multiplay_gamerules.cpp
virtual void ChangeLevel( const char *chosenMap = nullptr, const char *tfMode = nullptr, const char *weatherVote = nullptr, const char *zombieTypeVote = nullptr, const char *deathmatchTypeVote = nullptr );

// server/tf_gungame_server.h (additions)
constexpr const char *kVoteCvar = "tf_deathmatch_type_vote";
tf_deathmatch_type::DeathmatchType RequestedType( void );	// the word asked for this map (Random stays Random)
void AnnounceToLateJoiner( CBasePlayer *pl );			// D3.3

// game_shared/tf_handshake.h (additions)
constexpr const char *kDeathmatchTypeKey = "sv_tf_deathmatch_type";
struct Answer { ...; int deathmatchType = -1; };		// tf_deathmatch_type value (Default or GunGame), -1 = none or invalid
// DisplayLabel( a ): D3.12
```

## Files to create / change

Fork: `game_shared/tf_deathmatch_type.{h,cpp}`, `game_shared/tf_map_vote.{h,cpp}`, `server/tf_map_vote_server.{h,cpp}`,
`menu/tf_vote_menu.cpp`, `game_shared/tf_create_server.{h,cpp}`, `menu/tf_create_server_menu.{h,cpp}`, `game_shared/tf_handshake.{h,cpp}`,
`server/tf_handshake_server.cpp`, `server/gamerules/gamerules.h`, `server/gamerules/multiplay_gamerules.cpp` (`ChangeLevel` and its call),
`server/tf_gungame_server.{h,cpp}` (D3.2, D3.3), `server/tf_handshake_test.cpp` (new check 2c), `client/tf_map_vote_selftest.cpp`,
`client/tf_create_server_selftest.cpp`, `client/tf_handshake_selftest.cpp`, `client/tf_server_list_selftest.cpp`,
`client/tf_gungame_selftest.cpp`, the client `CMakeLists.txt` / top `CMakeLists.txt` only if a list misses `tf_deathmatch_type.cpp` (77 adds
it), `TACTICAL_FORCE.md` (Create Server, the vote, the server list). hl: the gitlink.

## Tests to define

Client self-tests (test build):
- `tf_gungame_selftest` `TestDeathmatchTypeRandom`: `random` word and label; `Resolve` 0.0 / 0.49 Default, 0.5 / 0.99 Gun game, NaN Default,
  Default and GunGame fixed; 2000 rolls of a fixed sequence give 45-55 % each; `DisplayLabel` "Team Deathmatch (Gun game)".
- `tf_map_vote_selftest` (new functions): `TestPlayRows` (`MakePlayRows` for 5 plays -> rows Zombie 4:4, TDM 1:3, FFA 2:3 with firstKind 0, 4,
  7; plays without Zombie -> 2 rows; `PlayContext` / `ParsePlayRows` round trip; the old two-part context -> one Zombie row; no '|' -> no
  row; a bad row text -> false); `TestPlayVoterDoneRows` (TDM without a kind not done, with a kind in its row done, a kind in another row not
  done, Default play done); `TestTallyKindRow` (2 Gun game / 1 Random -> Gun game; a TDM voter with no kind counts Random; a tie broken by the
  roll; voters of other plays ignored; no voter -> `voted` false); `TestPlayKindLabel` (TDM / FFA / Zombie labels; `SplitPlayLabel`
  recognises "Free For All (Gun game)"); `TestPlayStageWorstCase` (5 plays + 10 kinds with the longest labels and context encode within 192
  bytes, decode back equal; 16 options refused; `ParseStateText` with 15 counts parses).
- `tf_create_server_selftest` `TestDeathmatchTypeRow` (new): shown for TDM and FFA only; a TDM form with Gun game sends `tf_deathmatch_type
  gungame`, an FFA form with Random `random`, a Default / Ghost / Zombie form `default`; the 8 `settings` names unchanged;
  `FromSaved( "" )` Default.
- `tf_handshake_selftest` `TestDeathmatchTypeKey` (new): a TDM answer with `sv_tf_deathmatch_type\gungame` -> "Team Deathmatch (Gun game)";
  `default` -> "Team Deathmatch"; a missing or bad key -> "Team Deathmatch"; an FFA answer -> "Free for all (Gun game)"; a Bomb defuse answer
  ignores the key. `tf_server_list_selftest`: the Mode filter "Team Deathmatch" matches a "Team Deathmatch (Gun game)" server.

Server (test build):
- `tf_test_mapvote` new stages: `dm-kind` (two scripted voters: TDM + Gun game and TDM without a kind -> a tie Gun game / Random broken at
  random, the Outcome's `deathmatchTypeVote`; a kind pick outside the voter's row refused `no-kind-row`), `dm-early` (a TDM voter without a
  kind keeps the stage open; with a kind it closes 1 s later), `dm-handoff` (`ChangeLevel` sets `tf_deathmatch_type_vote`; after the load
  `TFGUNGAME type=gungame ... why=voted` and the cvar is empty; the next map `why=host`), `dm-zombie-both` (a Zombie voter with Survivor and a
  TDM voter with Gun game in the same stage: each row tallies its own voters; the existing `zombie-kind` stages still pass).
- `tf_test_gungame random` (new stage): `tf_deathmatch_type random` and 40 calls of the resolve path give both kinds; the announcement line is
  sent once per map.
- `tf_handshake_test` 2c (new): `sv_tf_deathmatch_type` follows `MatchType()` in TDM / FFA, empty otherwise, put back after a hand change.

**Existing tests that must change (confirmed by the human 2027-01-01, G22 / R5):**
- `client/tf_map_vote_selftest.cpp` line 234: "too many options ... (P15cs.1: the Play stage holds nine)" encodes 10 options and expects a
  refusal -> encode 16.
- line 295: `MaxOptionsFor( Stage::Play ) == 9` -> 15.
- line 550: `kMaxPlayStageOptions == 9 && MaxOptionsFor( Stage::Play ) == 9` -> 15 (`kZombieKinds == 4` unchanged).
- line 639: "play stage: ten options are refused" -> sixteen.
Why: the Play stage must carry the TDM and FFA kind rows (G3); the limits these checks pin are the old capacity. No behaviour of the Zombie row
changes.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, a listen server with bots and a second client; short)

1. Self-tests 0 failed; the new `tf_test_mapvote` and `tf_test_gungame random` stages ok.
2. Create Server screenshots at 1600x900 and 1024x768: the "Sub game play" row for TDM and for FFA (hidden for Default, Ghost; the Zombie type
   row for Zombie in the same slot); Gun game saved and shown again after reopening; the started server's `TFGUNGAME type=gungame why=host`.
3. Random: two map loads with `tf_deathmatch_type random` showing the draw (`requested=random roll=`) and the announcement (screenshot of the
   centre text and the chat note).
4. The vote with the host and a second client: screenshots of the Play stage before and after clicking Team Deathmatch (the kind row), the
   Zombie row still working beside it, the Show stage "Team Deathmatch (Gun game)"; the voted map plays Gun game (`why=voted`), the map after
   it the host's setting (`why=host`).
5. The server list (the second client's Join Server screen): "Team Deathmatch (Gun game)", and "Free for all (Gun game)" after a change; a
   Random match shows its resolved kind.
6. Single-player unchanged. Real-build smoke.

## Done when

The tests pass (with the four confirmed changes of `tf_map_vote_selftest`); the evidence shows each acceptance item; fork PR merged and tagged after 77;
hl PR merged.
