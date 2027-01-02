# 100. P15dc.2 Choosing the weapon order - Create Server, the vote, the server list and the client version - architecture design

- **Task:** folder 100, P15dc.2, feature F81. Decisions O10-O14, readings R2-R7 (`gun-game-order-p15dc/goal.md`, approved by the human
  2027-01-01; features and readings approved 2027-01-02: "approve").
- **Depends on:** 99 (`tf_gungame_order`, `tf_gungame_server::MatchOrder` / `RequestedOrder`, the cvars `tf_gungame_order` and
  `tf_gungame_order_vote`). **Needed by:** 101. Fork branch `tf/p15dc2-gungame-order-choice` from the `tf-base-N` that contains 99; hl branch
  `features/p15dc2-gungame-order-choice`. Own worktree and dist.
- **Status:** ready after 99. The existing self-test checks that change (the Play stage 15 -> 19 options, its wire, and the version 1.0.0 ->
  1.1.0) follow from the approved R5 and R7 and are listed under "Tests".
- **Author:** architect agent, 2027-01-02. Code read at `tf-base-496`: `game_shared/tf_map_vote.{h,cpp}` (`MakePlayRows`, `PlayContext`,
  `ParsePlayRows`, `PlayVoterDone`, `TallyKindRow`, `PlayKindLabel`, `SplitPlayLabel`, `PackWeatherVote`, `Encode`, `ParseStateText`,
  `MaxOptionsFor`), `server/tf_map_vote_server.{h,cpp}` (`State`, `EnterPlay`, `Counts`, `CountHumans`, `SendTo` with its 192-byte buffer,
  `Close`, `TryVote`, `Outcome`), `menu/tf_vote_menu.cpp` (`Layout`, `Refresh`, `PlayPicks`, `kSlots`, `kKindY`), `game_shared/tf_create_server`
  (`GameForm`, `GamePlan`, `PlanGame`, `DeathmatchTypeRowShown`), `menu/tf_create_server_menu.cpp` (`LayoutRows`, `ApplyZombieRow`,
  `ApplyBotRows`, the automation), `game_shared/tf_handshake.{h,cpp}` (`ParseAnswer`, `DisplayLabel`), `server/tf_handshake_server.cpp`
  (`kPublished`, `Publish`), `server/gamerules/multiplay_gamerules.cpp` (`ChangeLevel`), `game_shared/tf_version.h`, the version and handshake
  self-tests, the engine `engine/common/common.h` (`MAX_USERMSG_LENGTH 2048`) and `engine/client/parse/cl_parse.c` (a variable user message's
  size is read as a 16-bit word outside the GoldSrc protocol).
- **Conventions followed:** the P15cz.3 pattern exactly (host cvar + one-shot vote cvar, a row under the tile in the vote, a Create Server row
  shown only where it applies, an optional published key for the server list, the server's labels are the truth).

## Goal

The host chooses Sequential or Random in Create Server (or the config), the voters choose it under the Team Deathmatch / Free For All tile,
the server list names the order of a Gun game match, the Random sub game play announcement names it, and a client built before P15dc is
refused at connect (version 1.1.0).

## Decisions

| # | Decision |
|---|---|
| D2.1 | **Create Server (O10, R6).** `GameForm::gungameOrder` (`tf_gungame_order::Order`, default Random). `GunGameOrderRowShown( GamePlay g, DeathmatchType t )` = `DeathmatchTypeRowShown( g )` and t is GunGame or Random. `PlanGame` always fills `GamePlan::gungameOrder = { "tf_gungame_order", word }`: the form's order while the row is shown, `random` otherwise; executed beside `deathmatchType` (kept apart from `settings`, whose 8 names stay). Menu: a row "Weapon order" (`CMenuSwitch`, segments "Sequential" and "Random" in enum order) directly under the Sub game play row; saved in `ui_tf_cs_gungame_order` (archived, the word; missing or unknown -> Random), kept while hidden. Shown / hidden when the game play or the Sub game play changes. |
| D2.2 | **Create Server layout.** The number of rows under Game play becomes 0, 1 or 2 (`m_subRows`; the Zombie type row, or Sub game play plus Weapon order); every later row moves down by that count (`LayoutRows`, `ApplyBotRows`). With 2 rows the worst case is 17 rows (Fill with bots and its auto-kick box on): the pitch drops to `kRowHOrder` 34 and the controls to 32 high (the Players control is already 32), so the last row (Password, index 16) starts at y 168 + 16 x 34 = 712, inside mainui's 40-unit bottom margin for a text field at 1024 x 768. Judged by screenshots at 1600 x 900 and 1024 x 768. Test-build automation: `gungameorder <word>` (refused while hidden, `bad-gungameorder`) and `click gungameorder:<0 Sequential | 1 Random>`; `TFCREATESTATE` gains `order=<word> orderrow=<n|-1>`, `TFCREATE start` gains `gungameorder=<word>`. |
| D2.3 | **Vote options (O13, R4, R5).** The Play stage options are the plays, then the kind rows (Zombie 4, Team Deathmatch 3, Free For All 3), then one **order row** of 2 tiles (Sequential, Random) per offered Team Deathmatch and Free For All play, in that order: at most 5 + 4 + 3 + 3 + 2 + 2 = **19** (`kGunGameOrders` 2, `kMaxOrderRows` 2, `kMaxPlayStageOptions` 19, `kMaxStageOptions` 19). `PlayRows` gains `orderN` and `order[kMaxOrderRows]` (`PlayRow{ playOption, kindCount = 2, firstKind }`, `firstKind` counted after every kind tile, so the option index is `playCount + firstKind + k` for kind and order tiles alike); `MakePlayRows` builds both. |
| D2.4 | **Context.** A Play stage with order rows sends a four-part context `"<current play>|<playCount>|<kind rows>|<order rows>"`, order rows `<play option>:2` comma separated (e.g. `Default|5|4:4,1:3,2:3|1:2,2:2`). `ParsePlayRows` also accepts the three-part, the two-part and the no-'|' contexts (no order row). `PlayContext( name, rows )` prints the fourth part only when `orderN > 0`. |
| D2.5 | **The voter's picks and the wire (R5, O14).** Server state `orderVotes[idx]` (0 Sequential, 1 Random, -1 none). `tf_vote <n>`: n in the order range is an order pick, accepted only when it lies in the order row of the voter's play pick **and** his kind pick in that play's kind row is Gun game or Random (else refused `TFVOTE refuse ... why=no-order-row`); a play pick that moves to another play clears the kind and the order pick; a kind pick of Default clears the order pick; a kind change between Gun game and Random keeps it. The Play stage's `myVote` byte becomes `PackPlayVote( playPick, kindInRow, orderPick )`: bits 0-2 the play (0 none, 1..5), bits 3-5 the kind **within the play's row** (0 none, 1..4), bits 6-7 the order (0 none, 1 Sequential, 2 Random); `UnpackPlayVote` is its inverse (a value out of range packs as none). The Weather stage keeps `PackWeatherVote`. This changes the meaning of the Play stage byte for an older client, which O14 / R7 refuse at connect. |
| D2.6 | **Message size (R5).** The worst Play stage message is 5 header bytes + 19 counts + the context "Team Deathmatch|5|4:4,1:3,2:3|1:2,2:2" (38 with its zero) + the option strings (plays 50 + Zombie kinds 29 + 2 x deathmatch kinds 48 + 2 x orders 36) = **225 bytes**, above the 192 bytes the server buffer holds today. New `tf_map_vote::kMaxMessageBytes = 256`, used by `SendTo`'s buffer and the self-tests (31 bytes to spare). Basis: the mod runs on stock Xash3D FWGS only, whose server writes a variable user message's size as a 16-bit word and accepts up to 2047 bytes (`MAX_USERMSG_LENGTH 2048`, `sv_game.c`), and whose client reads a word outside the GoldSrc protocol (`cl_parse.c`); every client is a P15dc FWGS client (D2.12). The labels are never shortened. The Map stage with the longest voted label (D2.9) and 6 names of 23 characters also fits 256. |
| D2.7 | **Early close (R4).** New overload `PlayVoterDone( playPick, kindPos, orderPick, rows )`: a play pick; a kind pick in its row when the play has a kind row; and an order pick in its order row when the play has an order row and the kind pick is Gun game or Random. The three-argument P15cz overload stays unchanged (kind rows only; its `dm-early` test keeps its meaning); the server and the menu use the new one. |
| D2.8 | **Tally (O13, R4, R6).** After the play and the kind (P15cz D3.8, unchanged): when the winner is Team Deathmatch or Free For All, its kind was voted (`dmTypeVoted`) and the voted kind is Gun game or Random, `TallyOrderRow( rows, orderRow, playVotes, kindPos, orderPicks, voters, roll )` counts the voters of that play whose kind pick is Gun game, Random or none (none counts Random, so he counts); an order pick that is none or outside the row counts Random; most votes wins, a tie at random between the two; no such voter: `voted` false (the host's setting). A voted kind of Default hands no order. Log `TFVOTE gungame-order play=<tdm|ffa> order=<word|none> counts=<seq>,<rnd> why=<votes|tie-random|none|kind-default>`. |
| D2.9 | **Handoff and labels (O13, AC5).** `Outcome::gungameOrderVote` (word, "" none). `ChangeLevel( map, tfMode, weatherVote, zombieTypeVote, deathmatchTypeVote, gungameOrderVote )` sets `tf_gungame_order_vote` only for a voted map (log `TFVOTE gungame-order tf_gungame_order_vote="<word>"`); task 99's `BeginMap` uses it only when that map plays Gun game and clears it at every map load (a voted Random kind that draws Default leaves it unused: no order shown). Result label `PlayKindOrderLabel( g, kind, order )`: Gun game -> "Team Deathmatch (Gun game, Sequential)" (the server list wording); Random -> "Free For All (Random, Sequential order)" (clearer than "(Random, Random)"; the order applies only if Random draws Gun game); no voted order -> `PlayKindLabel` as today. Used by the Map stage context, the Show context (`WithPlayLabel`) and `SplitPlayLabel`, which recognises the new labels too. |
| D2.10 | **Vote screen (AC6).** The order row is 2 tiles of 150 x 52 (gap 10) at y = `kKindY + kKindH + 8` (670..722), centred under the Team Deathmatch or Free For All tile and clamped inside the 1024-unit screen like the kind row; visible only when the voter's play pick is that play and his kind pick is Gun game or Random. A voter has one play pick, so at most one kind row and one order row are visible at once, whatever is offered; the hint line stays at y 732. Hint while the order is missing: "Weapon order: pick Sequential or Random (no pick counts for Random)." The picked tile is outlined, each tile shows its count (`Counts` counts an order pick only inside the voter's play's order row and while his kind is Gun game or Random). |
| D2.11 | **Server list (O11, R2).** New optional published key `sv_tf_gungame_order` = `Word( MatchOrder())` when `MatchType()` is GunGame, "" otherwise (in `kPublished`, set by `Publish`, put back by `Reassert`). `Answer::gungameOrder` (-1 none or invalid; read only with a valid `sv_tf_deathmatch_type` of gungame). `DisplayLabel`: "Team Deathmatch (Gun game, Sequential)" / "Team Deathmatch (Gun game, Random)" / "Free for all (Gun game, ...)" with the key; "(Gun game)" with no key (an older server); a Default match unchanged. The label buffers grow from 40 to 48 characters. The Mode filter keeps `DisplayName`. |
| D2.12 | **Version (O14, R7).** `tf_version::kVersion` and `kMinClient` both become **1.1.0** (the human named the number through R7's approval). A client built before P15dc sends `_tfver` 1.0.0 and is refused at connect with the existing text "Your Tactical Force 1.0.0 is too old for this server (it accepts 1.1.0 to below 2.0.0)."; its server list greys a P15dc server. `TACTICAL_FORCE.md` "Version (P15ax.1)" and the handshake lines that say "today 1.0.0" are updated. No other file holds a version. |
| D2.13 | **Announcement (O12, R3).** `tf_gungame_server`'s Random announcement text becomes "Sub game play: Gun game (Sequential)" / "Sub game play: Gun game (Random)" when Random drew Gun game, "Sub game play: Default" otherwise (centre text and chat note, unchanged paths). The roll line stays "New weapon: <name>" (no step counter). |
| D2.14 | Bots never vote (unchanged `TryVote` refusal). Single-player: no Create Server row, no vote, no Gun game (unchanged). |

## Database changes

None.

## API changes

None (no HTTP API). Network, changed: the `TFVote` Play stage carries up to 19 options, the four-part context (D2.4) and the new `myVote`
packing (D2.5); the server buffer grows to 256 bytes (D2.6); `Encode` / `Decode` keep their layout. Server info: optional key
`sv_tf_gungame_order` (new). Connect: minimum client version 1.1.0.

## Environment variables

None. Cvars:
- `tf_gungame_order_vote` (task 99) is now written by `ChangeLevel`.
- `sv_tf_gungame_order` (new, server, `FCVAR_SERVER | FCVAR_UNLOGGED`, locked like the other handshake keys).
- `ui_tf_cs_gungame_order` (new, menu, `FCVAR_ARCHIVE`, default `random`).

## Contract

```cpp
// game_shared/tf_create_server.h (additions)
struct GameForm { ...; tf_gungame_order::Order gungameOrder = tf_gungame_order::kDefaultOrder; };
struct GamePlan { ...; Setting gungameOrder; };	// { "tf_gungame_order", <word> }, always filled (D2.1)
bool GunGameOrderRowShown( GamePlay g, tf_deathmatch_type::DeathmatchType t );

// game_shared/tf_map_vote.h (additions / changes)
constexpr int kGunGameOrders = (int)tf_gungame_order::Order::Count;	// 2
constexpr int kMaxOrderRows = 2;
constexpr int kMaxPlayStageOptions = kMaxPlayOptions + kZombieKinds + 2 * kDeathmatchKinds + kMaxOrderRows * kGunGameOrders;	// 19 (was 15)
constexpr int kMaxMessageBytes = 256;					// the TFVote send buffer (was the literal 192)
struct PlayRows { ...; int orderN = 0; PlayRow order[kMaxOrderRows]; };	// firstKind counted after every kind tile
int TotalKinds( const PlayRows &rows );				// the kind tiles of every row
int OrderRowOfPlay( const PlayRows &rows, int playPick );		// -1 none
int OrderRowOfPos( const PlayRows &rows, int pos );		// the order row a global position lies in, -1 none
bool OrderRowShown( tf_create_server::GamePlay g, int kindInRow );	// TDM / FFA and the kind is Gun game or Random
unsigned char PackPlayVote( int playPick, int kindInRow, int orderPick );	// D2.5 (1-based picks, 0 none)
void UnpackPlayVote( unsigned char v, int &playPick, int &kindInRow, int &orderPick );
bool PlayVoterDone( int playPick, int kindPos, int orderPick, const PlayRows &rows );	// D2.7 (0-based picks, -1 none; orderPick 0 Sequential, 1 Random)
struct OrderTally { bool voted; tf_gungame_order::Order order; KindWhy why; int counts[kGunGameOrders]; };
OrderTally TallyOrderRow( const PlayRows &rows, int orderRow, const int *playVotes, const int *kindPos, const int *orderPicks, int voters, float roll );
std::string PlayKindOrderLabel( tf_create_server::GamePlay g, int kind, int order );	// D2.9; order -1 = PlayKindLabel
// MakePlayRows, PlayContext( name, rows ), ParsePlayRows, SplitPlayLabel: extended as D2.3, D2.4, D2.9; the P15cz overloads stay

// server/tf_map_vote_server.h
struct Outcome { ...; std::string gungameOrderVote; };	// "" = none

// server/gamerules/gamerules.h, multiplay_gamerules.cpp
virtual void ChangeLevel( const char *chosenMap = nullptr, const char *tfMode = nullptr, const char *weatherVote = nullptr, const char *zombieTypeVote = nullptr,
	const char *deathmatchTypeVote = nullptr, const char *gungameOrderVote = nullptr );

// game_shared/tf_handshake.h (additions)
constexpr const char *kGunGameOrderKey = "sv_tf_gungame_order";
struct Answer { ...; int gungameOrder = -1; };	// tf_gungame_order::Order value, -1 none or invalid

// game_shared/tf_version.h
constexpr Version kVersion = { 1, 1, 0 };
constexpr Version kMinClient = { 1, 1, 0 };
```

## Files to create / change

Fork: `game_shared/tf_create_server.{h,cpp}`, `menu/tf_create_server_menu.cpp` (the row, the layout, the automation), `game_shared/tf_map_vote.{h,cpp}`,
`server/tf_map_vote_server.{h,cpp}` (state, `EnterPlay`, `Counts`, `CountHumans`, `SendTo`, `Close`, `TryVote`, `Outcome`, the test stages),
`menu/tf_vote_menu.cpp` (the order row, `PlayPicks` with `UnpackPlayVote`, the hint), `server/gamerules/gamerules.h`,
`server/gamerules/multiplay_gamerules.cpp` (`ChangeLevel` and its call), `game_shared/tf_handshake.{h,cpp}`, `server/tf_handshake_server.cpp`,
`server/tf_handshake_test.cpp`, `server/tf_gungame_server.cpp` (D2.13), `game_shared/tf_version.h`, `client/tf_map_vote_selftest.cpp`,
`client/tf_create_server_selftest.cpp`, `client/tf_handshake_selftest.cpp`, `client/tf_server_list_selftest.cpp`,
`client/tf_version_selftest.cpp`, `TACTICAL_FORCE.md` (Create Server, the vote, the server list, the version lines). hl: the gitlink.

## Tests to define

Client self-tests (test build):
- `tf_create_server_selftest` `TestGunGameOrderRow` (new): shown for TDM / FFA with Gun game or Random, hidden with Default and for Default,
  Ghost, Zombie; a TDM Gun game form with Sequential sends `tf_gungame_order sequential`; an FFA Random form with Random sends `random`; a
  TDM Default form with Sequential saved sends `random` (row hidden); Ghost sends `random`; `FromSaved( "" )` Random; the 8 `settings` names
  unchanged.
- `tf_map_vote_selftest` (new functions): `TestOrderRows` (`MakePlayRows` for 5 plays -> order rows TDM 1:2 firstKind 10, FFA 2:2 firstKind 12;
  without TDM -> one row; four-part context round trip; a three-part context -> no order row); `TestPackPlayVote` (round trip of every
  value, out-of-range picks pack as none, 5 / 4 / 2 fit); `TestPlayVoterDoneOrder` (TDM + Gun game without an order: not done; with one: done;
  TDM + Default: done without an order; an order pick of the FFA row for a TDM voter: not done); `TestTallyOrderRow` (2 Sequential vs 1
  Random -> Sequential; a Gun game voter with no order counts Random; a TDM voter with no kind counts too; a Default voter ignored; a tie
  broken by the roll; no voter -> `voted` false); `TestKindOrderLabel` ("Team Deathmatch (Gun game, Sequential)", "Free For All (Random,
  Sequential order)", `SplitPlayLabel` recognises both); `TestPlayStageWorstCase19` (19 options with the longest labels and context encode
  within `kMaxMessageBytes`, length 225, decode back equal; 20 refused; the state text parses 19 counts and refuses 20); `TestMapStageLongLabel`
  (6 names of 23 characters with the context "Team Deathmatch (Random, Sequential order)" fit `kMaxMessageBytes`).
- `tf_handshake_selftest` `TestGunGameOrderKey` (new): TDM gungame + `sv_tf_gungame_order\sequential` -> "Team Deathmatch (Gun game,
  Sequential)"; random -> "(Gun game, Random)"; no order key -> "Team Deathmatch (Gun game)"; a Default answer ignores the key; FFA
  "Free for all (Gun game, Random)". `tf_server_list_selftest`: the Mode filter "Team Deathmatch" matches a "(Gun game, Sequential)" row.
- `tf_version_selftest`, `tf_handshake_selftest`, `tf_server_list_selftest`: a new check "a 1.0.0 client is too old" (the P15dc refusal).

Server (test build):
- `tf_test_mapvote` new stages: `gg-order` (scripted voters: TDM + Gun game + Sequential, TDM + Random + no order, TDM + Default ->
  Sequential 1 / Random 1, a tie broken at random; `Outcome::gungameOrderVote` set; an order pick with a Default kind refused
  `no-order-row`), `gg-order-early` (a TDM Gun game voter without an order keeps the stage open; with one it closes 1 s later), `gg-order-handoff`
  (`ChangeLevel` sets `tf_gungame_order_vote`; after the load `TFGUNGAME order=sequential ... why=voted` and the cvar is empty; the next map
  `why=host`), `gg-order-default` (a voted Default kind hands no order: `why=kind-default`).
- `tf_handshake_test` 2d (new): `sv_tf_gungame_order` follows `MatchOrder()` in a Gun game match, empty otherwise, put back after a hand change;
  3: "1.0.0 is too old" (refusal text names 1.0.0 and 1.1.0).
- `tf_test_gungame random` gains the check that the announcement text names the order when it drew Gun game.

**Existing tests that must change** (implied by the approved R5 and R7; listed here for the record):
- `client/tf_map_vote_selftest.cpp` line 234 "too many options ... (the Play stage holds fifteen)": 16 -> 20 options; line 250 the state
  text: 15 / 16 counts -> 19 / 20; line 295 `MaxOptionsFor( Stage::Play ) == 15` -> 19; line 550 `kMaxPlayStageOptions == 15 &&
  MaxOptionsFor( Stage::Play ) == 15` -> 19; line 639 "sixteen options are refused" -> twenty; line 673 `PlayContext( "Default", r ) ==
  "Default|5|4:4,1:3,2:3"` -> `"Default|5|4:4,1:3,2:3|1:2,2:2"` (`MakePlayRows` now builds the order rows); lines 631-637 (`TestPlayStageEncode`:
  the Play stage `myVote` via `PackWeatherVote( 5, 2 )` decodes to (Zombie, Survivor)) -> `PackPlayVote( 5, 2, 0 )` / `UnpackPlayVote`
  (D2.5 changes the packing); lines 745-767 (`TestPlayStageWorstCase`: 15 options within 192 bytes, worst case 177, `PackWeatherVote( 2, 6 )`
  "a kind position above the Zombie row", 16 refused, 15 counts, `kMaxStageOptions == 15`) -> replaced by `TestPlayStageWorstCase19`.
- `server/tf_map_vote_server.cpp` `tf_test_mapvote dm-kind` line 941: the context string gains `|1:2,2:2` and `ParsePlayRows` gets 19
  options. `dm-early` (line 938) unchanged (the P15cz overload stays).
- `client/tf_version_selftest.cpp` `TestConstants` (lines 38-43: 1.0.0 -> 1.1.0, range [1.1.0, 2.0.0), the client claim 1.1.0),
  `TestCheckToday` (lines 48-49: "1.0.0, 1.0.1, 1.5.0, 1.99.99 accepted" -> "1.1.0, 1.1.1, 1.5.0, 1.99.99 accepted", 1.0.0 too old),
  `TestTexts` (line 112 "Tactical Force 1.1.0", line 117 the `TFVERSION` line with 1.1.0).
- `client/tf_handshake_selftest.cpp` `TestCheckClient` (lines 169-177: "1.0.0 is accepted" -> 1.1.0; the texts "accepts 1.0.0 to below 2.0.0"
  -> "accepts 1.1.0 ..."); `client/tf_server_list_selftest.cpp` lines 206-207 (the `VersionReason` texts with `BuildRange`: 1.0.0 -> 1.1.0);
  `server/tf_handshake_test.cpp` lines 50, 63, 96, 97 (published 1.0.0 -> 1.1.0; "1.0.0 is accepted" -> 1.1.0).
Why: R5 (the Play stage grows to 19 options and the vote message changes) and R7 (both versions 1.1.0) were approved; these checks pin the old
capacity, packing and version. No behaviour of the Zombie kind row, the Weather stage or the Team stage changes.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, a listen server with bots and a second client; short)

1. Self-tests 0 failed; the new `tf_test_mapvote`, `tf_handshake_test` and `tf_test_gungame random` checks ok.
2. Create Server screenshots at 1600x900 and 1024x768: the Weapon order row for TDM Gun game and FFA Random, hidden for Default; every row
   readable with Fill with bots on (17 rows); Sequential saved and shown again; the started server logs `TFGUNGAME order=sequential why=host`.
3. The vote with the host and a second client: screenshots of the Play stage with the TDM tile picked, the Gun game kind and the order row,
   and of the Show stage "Team Deathmatch (Gun game, Sequential)"; the voted map `why=voted`, the map after it `why=host`.
4. The server list (second client): "Team Deathmatch (Gun game, Sequential)", then "Free for all (Gun game, Random)".
5. `tf_dev_client_version 1.0.0` on the second client: refused at connect with the version text (screenshot or log `TFHANDSHAKE refuse ...
   verdict=too-old`); cleared: joins.
6. Single-player unchanged. Real-build smoke.

## Done when

The tests pass (with the listed changes); the evidence shows each acceptance item; fork PR merged and tagged after 99; hl PR merged.
