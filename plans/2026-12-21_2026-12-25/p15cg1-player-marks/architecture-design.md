# P15cg.1: Player marks under the top-centre score display, and a DEAD tag in the Tab scoreboard: architecture design

- **Task:** P15cg.1 (`plans/2026-12-21_2026-12-25/p15cg1-player-marks/`). Derived from the human's request of 2026-12-23 (verbatim in
  `description.txt`). First task of a new group P15cg (unrelated to the Ghost group P15cf). Multiplayer only, as the score display it sits under.
- **Depends on:** none (builds on the merged P15y / P15az.2 top-centre score display and the P15ba.5 scoreboard VIP tag).
- **Branches:** fork `tf/p15cg1-player-marks` from the latest `tf-base-N` (tf-base-338 at writing); hl `features/p15cg1-player-marks`.
- **Status: awaiting human confirmation** of this revision (the human answered Q1-Q10 on 2026-12-23; the design below applies the answers). Nothing is
  BLOCKED: no existing test changes. Two new open questions (Q11, Q12) have designed defaults and do not block.
- **Author:** architect agent, 2026-12-23. Code read at fork `519c3c0d` (tf-base-338). No production code.
- **Note for the product-owner:** answers 2, 6, 7 and 10 change the acceptance criteria of `description.txt` (squares instead of person silhouettes,
  a fixed place per player instead of "living first", no own-mark highlight, a DEAD tag in the Tab scoreboard). The description is not edited by the
  architect; the product-owner applies the change.

## Decided by the human 2026-12-23 (answers to Q1-Q10)

| # | Question | Decision |
|---|---|---|
| Q1 | Mark art | **Drawn in code** (no image files). |
| Q2 | Shape, and which teams | **"Only square icon": plain filled squares**, not person silhouettes. Alive = a square in the team colour; dead = a distinct dead square (grey with a red X, drawn in code). **Both teams shown** (the human did not ask to restrict it to his own team). *This reading of "Only square icon" (squares, both teams) is to be confirmed by the human on the evidence screenshots.* |
| Q3 | Marks per row | **8.** |
| Q4 | Free For All | **No marks.** |
| Q5 | Ghost | **Yes**: the Special Force see which ghosts are alive and which are dead, and the Rebels see the same of the Special Force. |
| Q6 | Order | **A fixed place per player**: each player keeps his place in his team's row; his square flips to the dead square in place. The stable ordering rule is D5 below. |
| Q7 | Own-mark highlight | **No.** No white bar; the own square looks like any other. |
| Q8 | The VIP | **Gold square** while alive; the dead square when dead. |
| Q9 | Player setting to hide or move the marks | **None.** |
| Q10 | DEAD tag in the Tab scoreboard | **Included in this task** (D11-D13 below). |

## New open questions (do not block; the defaults are designed)

| # | Question | Recommended default |
|---|---|---|
| Q11 | The Tab scoreboard DEAD tag in **Free For All** (no marks there, Q4): show it there too? | **No**: the DEAD tag shows exactly where the marks' alive data exists (the team game plays). In FFA everyone respawns within seconds, so it would flicker. Saying yes means the server also sends the list in FFA (team 0 entries) for the scoreboard only. |
| Q12 | A long player name and the DEAD (and VIP) tag share the end of the name column (as the VIP tag already does, P15ba.5): the tag is drawn over the tail of a long name. Acceptable, or should the name be cut short before the tags? | **Acceptable as today's VIP tag** (judged on the screenshot); a cut would change the existing VIP row too. |

## Goal

Under the top-centre team score frames, draw one square per player of each team, in a fixed place per player, alive (team colour, gold for the VIP)
or dead (grey with a red X), and tag each dead player's Tab scoreboard row with DEAD, both from one small server message that carries only each
player's team and alive flag in a stable order.

## Findings (code)

- **The score display.** `CHudRoundClock::Draw` (`client/hud_round_clock.cpp`) draws the top-centre display chosen by the pure rule
  `tf_score_panel::PanelFor( mode, phase, multiplayer, intermission )` (`game_shared/tf_score_panel.cpp`): `Panel::Teams` (SF n | limit | REB n) for
  bomb defuse, team rounds (Elimination: fy_ / aim_ / cs_), VIP rounds (as_) in Freeze / Live / Ended and Team Deathmatch in Live / Ended;
  `Panel::FreeForAll` (YOU | limit | TOP); `Panel::None` for classic, single-player and an idle round. It is drawn by `HUD_DrawTdmScorePanel`
  (`client/hud_panels_draw.cpp:513`) with the pure layout `hud_panels::ScoreAnchor` + `LayoutTdm` (`client/hud_panels.cpp:345-392`): SF frame left,
  middle limit frame centred at y = `Margin( H )`, REB frame right, mirrored. It stays on while the player is dead and while Tab is open.
- **Things under it.** The Tab scoreboard's first row is `HUD_ScoreboardTop()` = `ScoreboardTop( m, shown )` (bottom of `ScoreHudBounds` +
  `Margin( H )`); the death notices start at `HUD_DeathNoticeTop()` = `DeathNoticeTop( m, ScoreHudBounds( m ))`. The marks must push both down.
- **Alive / dead is NOT known on the client today.** `extra_player_info_t` (`client/hud.h:247`) has frags, deaths, team number only; there is no
  `ScoreAttrib`-like message; `gHUD.m_fPlayerDead` is the local player only. The overhead names (`TFTags`, P15ca.20) send only living teammates. So a
  new message is needed.
- **Team on the client.** `g_PlayerExtraInfo[i].teamnumber` is `GetTeamIndex( teamname ) + 1` (a team-name list index, not `tf_teams::Team`), so the
  new message carries the `tf_teams::Team` value itself (1 Rebel, 2 Special Force).
- **The Tab scoreboard row** (`client/scoreboard.cpp`, `CHudScoreboard::DrawPlayers`, from line 353): name from `NAME_RANGE_MIN` (20) clipped at
  `NAME_RANGE_MAX` (145), then the P15ba.5 VIP tag (line 418: `tf_vip_rules::ShowsVipMarker`, "VIP" right-aligned at `KILLS_RANGE_MIN - 8`, amber
  255 160 0), frags right-aligned at `KILLS_RANGE_MAX` (170), "/", deaths, ping. The row highlights (own row blue, recent killer red) are
  `FillRGBA` backgrounds. The DEAD tag goes in the same tag slot as VIP.
- **Pattern to copy.** P15ca.20 overhead names: a pure rule in `game_shared/tf_name_tags.{h,cpp}` (Encode / Decode / Compare / SendDue), a server
  sender `server/tf_name_tags_server.cpp` (`Frame()` from `StartFrame` in `server/client.cpp:1002`, `OnPutInServer` 260, `OnDisconnect` 153,
  `Reset` 847, a per-receiver "last sent" with a full send on join, bots skipped as receivers), a client store, a client self-test command and a
  server `tf_test_*` command, both `#ifdef TF_DEV_TESTS`.
- **Game plays.** `tf_game_mode::HasTeams( mode )` is true for BombDefuse, TeamDeathmatch, Elimination, VipAssassination; Ghost is a Default mission
  with `Resolution::ghost` (Rebels are the ghosts), so it is covered by the same modes.
- **Dev helpers that exist:** `tf_dev_kill <index>`, `tf_dev_round_restart`, `tf_dev_bot_pause`, `tf_dev_team_change` (lets a human change team
  again with `jointeam`).

## Decisions

| # | Decision |
|---|---|
| D1 | The marks are drawn **exactly when the score display shows `Panel::Teams`** (one rule: `tf_player_marks::Shown( panel )`); so Default team rounds (de_, cs_, as_, fy_, aim_), Team Deathmatch and Ghost show them; Free For All, classic, single-player and an idle round do not (Q4). |
| D2 | A new server message **`TFMarks`** (size -1): `byte n`, then `n x ( byte player index, byte flags )`, flags bit 0-1 = `tf_teams::Team` (1 Rebel, 2 SF), bit 2 = alive. **The entries are in the place order of D5** (each team's entries in place order; the two teams may be interleaved, the client keeps the order per team). It carries no position, no health, no name: alive/dead and team are already public (kill feed, team scores), so the anti-wallhack rule (P13q) is kept. |
| D3 | **Subjects:** every connected player (humans and bots) on team 1 or 2. **Alive** = `IsAlive()` and not an observer (`tf_spectate::IsSpectating` false and `pev->iuser1 == 0`). A team player who is dead, waiting to respawn (TDM) or joined mid-round and not spawned yet is **dead**. A pure spectator (team 0) and a disconnected player are not listed. A ghost is listed like anyone (Q5). |
| D4 | **Receivers:** every human client (bots skipped), in every mode. The content is the same for every receiver; the server keeps one "last sent" list per receiver (as `TFTags`) and sends at once on any change (a death, a spawn, a team change, a join, a leave, a round restart: at most one send per frame); a receiver gets one full send when he is put in the server or the map starts. When `tf_player_marks::Applies( mode, multiplayer )` is false (FFA, classic, single-player) the list is empty (`n = 0`, sent once), so the client holds nothing. Change detection is **order-sensitive** (`Same` compares entry by entry), so a place change is sent too. |
| D5 | **Stable place rule (Q6), kept on the server** (`tf_player_marks::Places`, pure): each player slot holds `team` and a `seq` (a join number). When a connected player's team becomes 1 or 2 from any other value (first team choice, a team change, an auto-balance move, coming back from spectator), he gets `seq = next++`: he takes the **outermost** place of that team's row. Nothing else changes a place: dying, spawning, a round restart, a frag never move anyone. When a player **leaves** (disconnect, or moves to team 0) his slot is cleared; every player of that team outward of him moves **one place inward** (the order of the others never changes, the gap closes). A player who reconnects (even in the same slot) is a new join: outermost place. **Map start** (`Reset`): every slot cleared and `next = 0`; players get places in the order they are put on a team on the new map. Each client draws a team's entries in the order received, so every client shows the same places. |
| D6 | **Layout** (pure, `hud_panels::LayoutMarks`): square side = round( 0.50 x the score frame height ), gap = max( 2, round( 0.18 x side )), row pitch = side + gap; the first row's top = the score frames' bottom + `RowPad( H )`. Place 0 of SF: right edge = the SF frame's right (inner) edge, places 1..7 to the left; place 0 of REB: left edge = the REB frame's left (inner) edge, places 1..7 to the right; places 8..15 in the second row with the same inner anchor, and so on (8 per row, Q3). Values tuned by screenshot (test-build cvars, D9); the tuned values become the constants. |
| D7 | **Art** (Q1, Q2, Q7, Q8): baked in code by a pure coverage function `hud_panels::MarkCoverage( px, py, side, MarkShape )` (`Square`: a filled square with a 1-px anti-aliased edge; `Cross`: an X of thickness 0.16 x side inset 0.2 x side) into two TriAPI textures (as the digits / vest, `HUD_PanelEnsureBaked` pattern). Alive: `Square` in the team colour (`tf_tdm_rules::HudColour`: SF 110 165 255, REB 255 110 90), alpha 230. VIP alive: `Square` in gold 255 200 60. Dead (anyone, the VIP included): `Square` in grey 110 110 110 alpha 200 with `Cross` in 230 40 40 over it. No own-mark highlight (Q7). |
| D8 | **Neighbours move down:** new `hud_panels::MatchHudBounds( m, marks )` = `ScoreHudBounds` united with the marks' rect; `HUD_ScoreboardTop` and `HUD_DeathNoticeTop` use it. The existing `ScoreboardTop( m, bool )`, `ScoreHudBounds` and `DeathNoticeTop` keep their signatures and results, so no existing self-test changes. |
| D9 | **Real game vs test build:** the message, the server sender, the place rule, the client store, the drawing, the DEAD tag and the `TFMARKS` log lines are in both builds (server `ALERT( at_aiconsole, "TFMARKS send client=%d n=%d sf=%d/%d reb=%d/%d\n" )` = alive/total; client `Con_DPrintf( "TFMARKS client n=%d sf=%d/%d reb=%d/%d order=<i,i,..|i,i,..>\n" )`). Only in the test build (`#ifdef TF_DEV_TESTS`): the client self-test `tf_playermarks_selftest`, the server command `tf_test_playermarks`, and the client cvars `tf_dev_playermarks_fake "<sfAlive> <sfDead> <rebAlive> <rebDead>"` (empty = off; replaces the received list for the marks only, to show the 16-per-team layout without 32 bots; dead places are spread, every third place) and `tf_dev_playermarks_size "<sideOfFrame> <gapOfSide>"` (empty = the constants) for the screenshot tuning. |
| D10 | **SP / MP:** a team game play exists only in multiplayer (single-player is classic, `tf_game_mode::Resolve`), and the score display is multiplayer only, so single-player shows no marks and no DEAD tag (there is no other player): the same documented exception as the score display. The evidence checks single-player shows neither. |
| D11 | **Tab scoreboard DEAD tag (Q10): what.** A player's scoreboard row shows `DEAD` when the client store (the last `TFMarks` list) holds his index with the alive flag clear. One pure rule `tf_player_marks::ShowsDeadTag( const List &l, int index )`. Not in the list (a pure spectator, FFA / classic / single-player where the list is empty, Q11) = no tag. It is shown whenever the Tab scoreboard is open, in any round phase, to everyone (dead and spectating viewers too); it does not depend on the score display being shown (an idle round still has the list). |
| D12 | **DEAD tag: where.** In the existing tag slot of the row (P15ba.5), right-aligned at `KILLS_RANGE_MIN + xpos_rel - 8`, with `DrawHudStringReverse`, colour 200 60 60 (dim red; the name and numbers keep their colours). When the row is also the VIP's (a dead VIP), `DEAD` takes the slot nearest the frags and `VIP` is drawn left of it (its right edge = the DEAD tag's left edge - 4). The order of tags is one pure helper `tf_player_marks::RowTags( bool vip, bool dead, Tag out[2] )` returning `{ Dead, Vip }` / `{ Dead }` / `{ Vip }` / `{}` nearest-first. The team header rows (`team_info`) get no tag. |
| D13 | **DEAD tag: SP / no-team modes.** Single-player: no scoreboard rows of other players and an empty list: no tag. FFA and classic: an empty list: no tag (Q11 default). Team game plays incl. Ghost: shown for both teams. |

## Database changes / API changes / Environment variables

None (no database, no HTTP API, no environment variable). One new engine user message `TFMarks` (contract below).

## Module map and contract

### `game_shared/tf_player_marks.{h,cpp}` (new, pure, client and server DLL)

```cpp
namespace tf_player_marks
{
constexpr int kMaxSubjects = 32;
constexpr int kPerRow = 8;                       // Q3
constexpr unsigned char kTeamMask = 0x03, kAliveBit = 0x04;
struct Entry { unsigned char index; unsigned char team; bool alive; };   // team = tf_teams::Team as 1 / 2
struct List { int n; Entry e[kMaxSubjects]; };                           // in place order (D5)
bool Applies( tf_game_mode::Mode mode, bool multiplayer );               // multiplayer && HasTeams( mode ) (FFA, classic, SP: false)
bool SubjectOf( int team, bool connected );                              // connected && ( team == 1 || team == 2 )
bool AliveOf( bool isAlive, bool spectating, int iuser1 );               // isAlive && !spectating && iuser1 == 0
bool Same( const List &a, const List &b );                               // entry by entry, order-sensitive (D4)
int Encode( const List &l, unsigned char *out, int outSize );           // byte n, n x ( index, flags ); 0 when outSize < 1; n clamped to what fits
bool Decode( const unsigned char *in, int size, List &out );            // false and out.n = 0 on short / bad (n > 32, team not 1 / 2, index 0 or > 32, an index twice)

// D5: the stable places, kept by the server
struct Places
{
    unsigned char team[kMaxSubjects + 1];    // 0 = not on a team / not connected
    unsigned int seq[kMaxSubjects + 1];
    unsigned int next;
};
void ResetPlaces( Places &p );                                           // map start: all cleared, next = 0
void UpdatePlace( Places &p, int index, int team, bool connected );      // a team 1 / 2 different from the stored one -> seq = next++; !connected or team 0 -> cleared; same team -> unchanged
int PlaceOrder( const Places &p, int team, unsigned char *outIndexes, int max );   // that team's indexes by seq ascending (place 0 first); returns the count

struct Side { int n, alive; Entry e[kMaxSubjects]; };                    // one team, in received (place) order
void Split( const List &l, Side &sf, Side &rebel );                     // keeps the list order per team
int Rows( int count );                                                   // ceil( count / kPerRow ), 0 for 0
bool Shown( int scorePanel );                                            // tf_score_panel::Panel::Teams only (D1)

// D11-D12: the Tab scoreboard tags
enum class Tag : unsigned char { Dead = 0, Vip };
bool ShowsDeadTag( const List &l, int index );                           // listed with alive false
int RowTags( bool vip, bool dead, Tag out[2] );                          // nearest the frags first; returns the count
}
```

### `client/hud_panels.{h,cpp}` (pure layout, additions only)

```cpp
enum class MarkShape : unsigned char { Square = 0, Cross };
int MarkCoverage( int px, int py, int side, MarkShape s );       // 0..255 (D7); side <= 0 -> 0
struct MarkSize { float sideOfFrame = 0.50f, gapOfSide = 0.18f; };   // D6 defaults, D9 override
struct MarksLayout
{
    Rect sf[tf_player_marks::kMaxSubjects], rebel[tf_player_marks::kMaxSubjects];   // by place (place 0 innermost)
    int sfCount, rebelCount, side, gap;
    Rect bounds;                                                  // union of every mark; empty when both counts are 0
};
MarksLayout LayoutMarks( const Metrics &m, int sfCount, int rebelCount, const MarkSize &size = MarkSize() );
Rect MatchHudBounds( const Metrics &m, const MarksLayout &marks );   // ScoreHudBounds( m ) united with marks.bounds
int ScoreboardTopFor( const Metrics &m, const Rect &matchHud );     // kScoreboardTop when matchHud is empty, else its bottom + Margin( H ), never < 15
```

### Server: `server/tf_player_marks_server.{h,cpp}` (new)

```cpp
namespace tf_player_marks_server
{
void Reset( void );                 // map start (server/client.cpp, beside tf_name_tags_server::Reset): ResetPlaces, receivers invalid
void OnPutInServer( int index );    // a full send to him next frame
void OnDisconnect( int index );     // UpdatePlace( index, 0, false ); he leaves every list next frame
void Frame( void );                 // StartFrame: UpdatePlace for every slot (team from m_tfTeam), build the list in place order (D3, D5) once,
                                    // then per human receiver send TFMarks when !Same( sent, now ) or not yet valid
#ifdef TF_DEV_TESTS
void RegisterDevCommands( void );   // tf_test_playermarks
#endif
}
```

`server/user_messages.{h,cpp}`: `gmsgTFMarks = REG_USER_MSG( "TFMarks", -1 );	// P15cg.1: byte n, n x ( byte index, byte flags: team bits 0-1, alive bit 2 ), in place order`.
Hooks in `server/client.cpp` (Reset, put-in-server, disconnect, StartFrame) and `server/game.cpp` (dev command), beside the `tf_name_tags_server` calls.

### Client

- `client/hud_player_marks.cpp` + `CHudPlayerMarks` in `client/hud.h` (new element, member `m_PlayerMarks`): `Init` hooks `TFMarks`
  (`MsgFunc_TFMarks` -> `tf_player_marks::Decode` into `m_list`; `VidInit` clears it); a read accessor `const tf_player_marks::List &Marks() const`
  for the scoreboard. `Draw`: returns when `HIDEHUD_ALL`, or `!Shown( (int)tf_score_panel::PanelFor( ... ))` (the same arguments as
  `CHudRoundClock`); `Split`, `LayoutMarks`, then draws each place (D7) with `gHUD.m_tfVipIndex` for the gold square.
- `client/hud_panels_draw.cpp`: `HUD_DrawPlayerMark( const hud_style::Rect &r, bool alive, int r, int g, int b )`, the two baked textures (owned
  textures, rebaked on a size change), and `HUD_ScoreboardTop` / `HUD_DeathNoticeTop` use `MatchHudBounds` with the current counts (D8) when the
  marks are shown.
- `client/scoreboard.cpp` (`DrawPlayers`): replaces the single VIP tag draw with the `RowTags` loop (D12): `dead = ShowsDeadTag(
  gHUD.m_PlayerMarks.Marks(), best_player )`, `vip = tf_vip_rules::ShowsVipMarker( ... )` (unchanged rule); the VIP tag keeps its text and amber
  colour and its position when it is the only tag.
- `client/tf_player_marks_selftest.cpp` (test build): `tf_playermarks_selftest`.

## Files to create / change (fork `redplane/PrimeXT`)

- New: `game_shared/tf_player_marks.h`, `game_shared/tf_player_marks.cpp`, `server/tf_player_marks_server.h`, `server/tf_player_marks_server.cpp`,
  `client/hud_player_marks.cpp`, `client/tf_player_marks_selftest.cpp`.
- Change: `client/hud.h`, `client/hud.cpp` (Init / VidInit of the element), `client/hud_panels.h`, `client/hud_panels.cpp`,
  `client/hud_panels_draw.cpp`, `client/scoreboard.cpp`, `client/CMakeLists.txt`, `server/CMakeLists.txt`, `server/user_messages.h`,
  `server/user_messages.cpp`, `server/client.cpp`, `server/game.cpp`, `TACTICAL_FORCE.md` (new section "Player marks and the DEAD tag (P15cg.1)":
  the message, the place rule, the rule per game play, the layout, the scoreboard tag, the dev commands).
- hl: `plans/2026-12-21_2026-12-25/p15cg1-player-marks/` (this design, `implementation-plan.md`, `evidence/`), the `game/primext` gitlink bump.
  `features.md` / `goal.md` rows for P15cg and the description update (answers 2, 6, 7, 10) are the product-owner's (or the coordinator's).
- No asset, no FGD, no loadout, no weapon file.

## Tests to define

**Existing tests that must change: none.** `ScoreboardTop`, `ScoreHudBounds`, `DeathNoticeTop` and `tf_vip_rules::ShowsVipMarker` keep their
contracts (D8, D12); the new functions get new cases.

### `client/tf_player_marks_selftest.cpp`, command `tf_playermarks_selftest` (test build), PASS / FAIL per case and a summary line

- `Applies`: true for BombDefuse, TeamDeathmatch, Elimination, VipAssassination in MP; false for each in SP, for FreeForAll and Classic in MP.
- `Shown`: true only for `Panel::Teams`; false for None and FreeForAll. Through `PanelFor`: TDM Freeze -> not shown, TDM Live -> shown, bomb
  defuse Freeze -> shown, idle -> not shown, single-player -> not shown.
- `SubjectOf` / `AliveOf`: team 0 / 3 / not connected false; alive but spectating false; alive with `iuser1 != 0` false; dead false.
- `Encode` / `Decode`: round trip of 0, 1 and 32 entries keeps the order; `outSize` 0 -> 0 bytes; short buffer -> false and n 0; n 33 -> false;
  team 0 and team 3 -> false; index 0 and 33 -> false; an index twice -> false; the alive bit and both teams survive the trip.
- `Same`: identical -> true; the same entries in another order -> **false** (a place change is sent); one alive flag flipped -> false; one team
  changed -> false; one entry added / removed -> false.
- **Places (D5)**, each a separate case:
  - joins: players 3, 1, 7 join SF in that order -> SF order 3, 1, 7 (join order, not slot order).
  - death / spawn / round restart: `UpdatePlace` with the same team for every slot (as each frame does) -> order unchanged.
  - leave: 1 disconnects -> order 3, 7 (the gap closes, 3 and 7 keep their relative order).
  - team change: 3 moves to REB (REB was 5, 6) -> REB 5, 6, 3 (outermost); SF 7 only.
  - to spectator and back: 7 goes to team 0 then back to SF -> outermost again.
  - reconnect in the same slot: 5 disconnects and a new player takes slot 5 on REB -> outermost of REB.
  - `ResetPlaces` -> both teams empty, next 0.
  - 32 players over both teams -> every index exactly once, `PlaceOrder` counts sum to 32.
- `Split`: keeps the received order per team for an interleaved list; counts and alive counts; an empty list.
- `Rows`: 0 -> 0, 1 -> 1, 8 -> 1, 9 -> 2, 16 -> 2, 32 -> 4.
- `LayoutMarks` at 640x480, 1280x720, 1600x900, 1920x1080, 2560x1440 with (0,0), (1,1), (5,5), (8,9), (16,16), (32,0): squares (w == h); SF place 0's
  right edge == the SF frame's right edge and REB place 0's left edge == the REB frame's left edge; place k + 1 is outward of place k in the same
  row; no mark overlaps the middle frame or another mark; first row top == score bottom + RowPad; at most 8 per row; row pitch == side + gap; SF and
  REB mirror images about the screen centre (within 1 px); every mark inside the screen; `bounds` empty for (0,0).
- `MatchHudBounds` / `ScoreboardTopFor`: with no marks equal to `ScoreHudBounds` / `ScoreboardTop( m, true )`; with 2 rows the scoreboard top is
  below the second row + Margin; an empty rect gives 15.
- `MarkCoverage`: `Square` full (255) at the centre and at a point 2 px inside each corner, 0 outside, the edge pixel between; `Cross` ink on both
  diagonals, none at the mid-edges and the corners (the inset); every value 0..255; side <= 0 -> 0.
- **DEAD tag:** `ShowsDeadTag` true for a listed dead player, false for a listed living one, false for an index not listed, false for an empty
  list (FFA / classic / SP). `RowTags`: (vip, dead) = (1,1) -> Dead, Vip; (0,1) -> Dead; (1,0) -> Vip; (0,0) -> none.
- The client store: a `TFMarks` body fed to the parse function sets the list; a bad body clears it; `VidInit` clears it.

### Server command `tf_test_playermarks` (test build), lines `TFMARKSTEST <case> PASS|FAIL <details>`

- `list <client#>`: builds the list as `Frame` does and compares with a direct count of the players (team 1 / 2, alive by D3): PASS when every
  connected team player is present exactly once with the right team and alive flag, no team-0 player, no disconnected slot, and each team's
  entries follow the stored place order.
- `modes`: PASS when the list is empty in FFA / classic and non-empty in a team mode with players.
- `sent <client#>`: the last list sent to that receiver equals the list built now (the change was sent within the frame).
- `order`: prints each team's place order (`SF 3,1,7 | REB 5,6`) for the evidence of D5 before and after a kill, a round restart and a team change.

## Evidence plan (test build; `scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `run.bat` 1600x900, no mouse capture, the agent's own dist, never the user's)

1. Self-tests: `tf_playermarks_selftest`, `tf_hud_selftest` (the existing score-display cases still pass), `tf_nametags_selftest` and the VIP
   self-test (untouched neighbours) all PASS in the log.
2. de_dust2 (Default bomb defuse), `+maxplayers 10`, 4 bots a side (`tf_dev_bot_pause 1` for steady shots): screenshot A, Freeze time, all alive
   (5 / 5 squares in team colours). `tf_test_playermarks order` logged. `tf_dev_kill` the 2nd SF place and one REB: screenshot B, those squares
   flip to dead **in place** (the others do not move; `order` unchanged); `TFMARKS send` / `TFMARKS client` lines show sf=3/5 reb=4/5. Kill the
   local player: screenshot C, the marks still shown while dead / spectating.
3. Tab open in the state of B: screenshot D, the DEAD tag on exactly the three dead rows, the scoreboard below the marks. `tf_dev_round_restart`:
   all squares alive again in the same places, no DEAD tag (screenshot E, `order` unchanged).
4. A team change (`tf_dev_team_change 1`, `jointeam`) and a bot kick: the mover takes the outermost place of the new team, the gap closes on the
   old team (`order` before / after, screenshot F).
5. Layout: `tf_dev_playermarks_fake "12 4 10 6"`: 2 rows, screenshot G at 1600x900 and one at `TF_WINDOW_SIZE=1280x720`; Tab open with 2 rows,
   the scoreboard starts below them.
6. as_ map: the VIP's square gold (screenshot H); `tf_dev_kill` the VIP: dead square, Tab shows `DEAD` and `VIP` side by side (screenshot I).
   Ghost (`tf_mode ghost` on a de_ map): both teams' squares, Tab DEAD tags for dead ghosts as seen from a Special Force client (screenshot J).
7. `tf_mode tdm`: squares in Live, a dead player's square and DEAD tag until he respawns (`TFMARKS` lines show the flip back). `tf_mode ffa`: no
   marks and no DEAD tag with Tab open after a death (screenshot K, `TFMARKS send ... n=0`). Classic (`tf_mode classic`): none.
8. Single-player (`run.bat x64 +map de_dust2` with maxplayers 1): no score display, no marks, no DEAD tag (screenshot L).
9. Listen server with a second client: the second client receives `TFMarks` (its `TFMARKS client` line shows the same `order=`) and sees the same
   squares in the same places; `tf_test_playermarks list 1` / `list 2` / `modes` / `sent 2` PASS.
10. Real-build smoke run (`scripts\build-game.bat x64`, `scripts\smoke-map.bat`): de_dust2 MP with bots and a single-player map load,
    `logcheck --quiet` clean (no Host_Error, no crash), one screenshot showing the squares and one with Tab open in the quiet real game.

Screenshots are judged by eye for the square size and spacing (visual tuning by screenshot); only the self-test geometry and order rules are
strict. The human confirms the "Only square icon" reading (Q2) on screenshots A, B and D.

## Done when

- Both builds compile clean (x64), the self-tests above PASS, the evidence 1-10 is in `evidence/` with the logs and screenshots (small, not
  committed if large), the human approves the look.
- The fork PR is merged and tagged `tf-base-N+1`; the hl PR bumps `game/primext` with this plan, the implementation plan and the evidence.
- `TACTICAL_FORCE.md` documents the rules; nothing in the engine is touched.
