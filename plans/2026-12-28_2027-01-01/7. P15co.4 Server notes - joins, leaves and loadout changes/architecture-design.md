# P15co.4: Server notes (joins, leaves, loadout changes): architecture design

- **Task:** `7. P15co.4 Server notes - joins, leaves and loadout changes`, feature F7 (P15co.4); goal Q10 and Q13.
- **Depends on:** `6. P15co.3 Mute a player` (notes hidden by subject), hence P15co.1 (`tf_chat_server::Note`, `TFChat` kind 1) and P15co.2.
  Related: P15cn.3 (task 3) moved-player line: whichever of the two lands second makes it a note (D4.8).
- **Branches:** fork `tf/p15co4-chat-notes` from the `tf-base-N` that contains P15co.3; hl `features/p15co4-chat-notes`.
- **Status: ready** (after P15co.3). No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

The chat shows grey-green server notes: who joined (and his team) and who left, to everyone; a human's loadout change to himself (applied,
refused or next spawn) and, when applied, to his teammates (name and primary / secondary); never to an enemy; hidden for a reader who muted
that player; and the P15cn.3 "you were moved" line to the moved human.

## Decisions

| # | Decision |
|---|---|
| D4.1 | **Notes carry a subject.** Every player-related note is sent with `Note( audience, text, subjectSlot )`; the `TFChat` chat id field holds the subject's chat id, so a reader who muted him does not see it (P15co.3 D3.4). Multiplayer only (every hook returns in single-player). |
| D4.2 | **Join.** `ClientPutInServer` -> `tf_chat_server::OnPutInServer( pl )` records a pending join `{ slot, chatId, name, at }` unless `tf_chat_notes::AnnounceJoin( facts )` says no: a human whose user id was in the game when the last level ended (carried through the level change: the server keeps the set of user ids put in the server on this level; `tf_chat_server::LevelStart` (from `ServerActivate`) moves it to the carried set; a put-in-server of a carried id takes it out without a note; a disconnect takes it out with the leave note); a bot added by the quota within `kRepopulateSeconds` 10 s of the level start (the re-population after a map change, Q-D). `Frame()` (from `CHalfLifeMultiplay::Think`) sends a pending join as soon as the player has a team (`m_tfTeam` Rebel / Special Force), at once in a mode without teams, or after `kJoinTeamWait` 3 s without a team (then "joined."): text `tf_chat_notes::JoinText( name, teamPhrase )` = "<name> joined <team phrase>." / "<name> joined." to everyone, the subject being him. Team phrase from his team name (`m_szTeamName`): Rebel -> "the Rebels", Special Force -> "Special Force", Zombie -> "the Zombies", Human -> "the Humans" (Ghost and every other mode use the same names). The stock `InitHUD` "X has joined the game" notify print is removed in multiplayer (this note replaces it). |
| D4.3 | **Leave.** `ClientDisconnect` -> `tf_chat_server::OnDisconnect( pl )` **before** its `g_fGameOver` return: first a still-pending join of that slot is flushed (so a join-and-leave within a second gives both notes, in order), then "<name> left the game." to every remaining human, subject him, when `tf_chat_notes::AnnounceLeave( facts )`: a human always; a bot only when the bot manager removed it (`tf_bot_manager::Kicking( edict )`: quota, `tf_bot_kick`, kick all), never for the engine's drop of every bot at a level change. The stock "- X has left the game" `SayText` is removed in multiplayer (this note replaces it). A human who does not come back after a map change is dropped by the engine on the new map: he gets the leave note then (his id is removed from the carried set). |
| D4.4 | **Loadout: the number.** The loadout screen's "Use now" sends `tf_loadout_apply <n>` (n = the selected loadout tab 1..3); the client's `Apply_f` forwards it as the second argument (`tf_loadout_apply "<wire>" <n>`); the server's `Apply( pl, wire, verdict, loadoutNumber = 0 )` takes it (0 or anything outside 1..3 = unknown, the texts then say "your loadout"). |
| D4.5 | **Loadout: who gets what** (pure `tf_chat_notes::LoadoutNotes( facts ) -> { selfText, mateText }`, called at the end of `tf_loadout_server::Apply`): Applied and not the same loadout -> self "You now use Loadout <n>: <full list>" and, when the mode has teams and he is on a team, teammates (`Audience::Team( his team, except him )`) "<name> changed loadout: <primary and secondary>"; Refused (any verdict, including dead or far from the spawn) -> self only "Loadout <n> will be used at your next spawn"; Ignored (inside the 0.5 s cooldown: the double confirm) and the same loadout again -> no note. Free For All and classic: the self note only. Bots never apply, so never a note. Enemies are never sent anything (the server picks the receivers). The existing centre prints ("Loadout changed", the verdict text) stay. |
| D4.6 | **Loadout: the lists.** From the loadout really given (`Equip` keeps the effective `Loadout eff` after the map, Ghost, Zombie and VIP rules in `PlayerState::given`): full list = primary, secondary, "<count> x <explosive>", "<count> x <flashbang>" (count 1 written without "1 x"), melee, by `Choice::displayName`, joined with ", " ("AK-47, Glock 18, 2 x M61, Knife"); armour is not listed. Mate list = primary and secondary only; when both are empty "melee only". Text cut to `kMaxNoteText` 150. |
| D4.7 | **Kills and round results** never become notes (nothing in this task sends them; the existing `HUD_PRINTCENTER` round texts stay centre prints). Name-change texts keep the stock `SayText` (P15co.1 turns it into a note); no new name-change note. |
| D4.8 | **P15cn.3 moved line.** Its `ClientPrint( HUD_PRINTTALK, MovedText )` becomes `tf_chat_server::Note( Audience::One( slot ), MovedText, 0 )` (grey-green, to him only). If P15cn.3 is not merged when this task lands, the P15cn.3 developer makes that one-line change (named in `TACTICAL_FORCE.md`). |
| D4.9 | **Logs** (both builds): `TFCHAT note kind=<join|leave|loadout-self|loadout-mates|moved|server> subject=<slot> to=<n> slots=<..> text="<text>"`; `TFCHAT join-skip slot=<n> why=<carried|repopulate>`; `TFCHAT leave-skip slot=<n> why=<level-change>`. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Client command to server | `tf_loadout_apply "<wire>" [<n>]` | changed | optional loadout number 1..3 (an older client sends none: "your loadout") |
| Client command | `tf_loadout_apply [<n>]` (client side, from the menu) | changed | forwards n |
| User message | `TFChat` kind 1 | new uses | joins, leaves, loadout, moved |
| Removed (multiplayer) | `InitHUD` "has joined the game" notify; `ClientDisconnect` "- X has left the game" `SayText` | changed | replaced by the notes |
| Logs | `TFCHAT note kind=...`, `join-skip`, `leave-skip` | new | |

## Environment variables

None.

## Tests to define

All in the test build.

- `client/tf_chat_selftest.cpp`, new functions:
  - `TestJoinLeaveText()`: "Hawk joined the Rebels.", "Hawk joined Special Force.", "Hawk joined the Zombies.", "Hawk joined the Humans.",
    no team "Hawk joined.", "Hawk left the game."; team phrase of an unknown name -> no team.
  - `TestAnnounceJoin()`: new human yes; carried human no; bot within 10 s of the level start no; bot at 11 s yes; bot on the first map
    within 10 s no.
  - `TestAnnounceLeave()`: human always; bot kicked by the manager yes; bot dropped at a level change no.
  - `TestJoinTiming()` (pure `JoinDue( hasTeam, modeHasTeams, secondsWaiting )`): team now -> due; no teams mode -> due; waiting 2.9 s no,
    3.0 s yes (then without a team).
  - `TestLoadoutNotes()`: Applied with teams -> both texts ("You now use Loadout 2: AK-47, Glock 18, 2 x M61, Knife" / "Hawk changed
    loadout: AK-47, Glock 18"); Applied in Free For All -> self only; Applied same -> none; Ignored -> none; Refused -> self "Loadout 2 will
    be used at your next spawn" only; number 0 -> "your loadout"; empty primary and secondary -> "melee only"; one grenade without "1 x";
    an over-long list cut at 150.
- Server `tf_test_chat`: `notes` sub-command walks `OnPutInServer` / `Frame` / `OnDisconnect` with a fake slot (test build: no real client)
  and prints the notes it would send, with the audience (`ok join`, `ok leave`, `ok order join-before-leave`); `loadout <slot> <applied|refused|same|ignored> <n>`
  calls the note path with a given verdict and prints the self and mate receivers (enemies must be absent: `FAIL` otherwise).

### Existing tests that must change

None. The loadout self-tests call `Apply( pl, wire, verdict )`, which keeps its signature (the number is a new defaulted parameter).

## Files to create / change (fork `redplane/PrimeXT`)

| File | Change |
|---|---|
| `game_shared/tf_chat_notes.{h,cpp}` | new: `JoinText`, `LeaveText`, `TeamPhrase`, `AnnounceJoin`, `AnnounceLeave`, `JoinDue`, `LoadoutFacts`, `LoadoutNotes`, `LoadoutList` |
| `server/tf_chat_server.{h,cpp}` | `OnPutInServer`, `OnDisconnect`, `LevelStart`, pending joins in `Frame`, the carried set, `tf_test_chat notes|loadout` |
| `server/client.cpp` | hooks in `ClientPutInServer` and `ClientDisconnect` (before the game-over return); the stock leave `SayText` removed in multiplayer; `ServerActivate` -> `LevelStart` |
| `server/gamerules/multiplay_gamerules.cpp` | the `InitHUD` join notify removed in multiplayer; `Think` already calls `tf_chat_server::Frame` (P15co.1) |
| `server/tf_loadout_server.{h,cpp}` | `Apply` takes the number; `PlayerState::given`; the note calls |
| `server/bot/tf_bot_manager.{h,cpp}` | `Kicking( edict_t * )` (the controller is being removed by the manager) |
| `client/tf_loadout_client.cpp`, `menu/tf_loadout_menu.cpp` | `tf_loadout_apply <n>` |
| `server/tf_team_vote_server.cpp` (if P15cn.3 is in) | the moved line as a note (D4.8) |
| `client/tf_chat_selftest.cpp` | new cases |
| `TACTICAL_FORCE.md` | server notes: joins, leaves, loadout (who sees what), the moved line |

## Contract

```cpp
namespace tf_chat_notes {
constexpr float kJoinTeamWait = 3.0f, kRepopulateSeconds = 10.0f;
const char *TeamPhrase( const char *teamName );            // "" when no team
std::string JoinText( const char *name, const char *teamPhrase );
std::string LeaveText( const char *name );
struct JoinFacts { bool bot; bool carried; float sinceLevelStart; };
bool AnnounceJoin( const JoinFacts &f );
struct LeaveFacts { bool bot; bool removedByManager; };
bool AnnounceLeave( const LeaveFacts &f );
bool JoinDue( bool hasTeam, bool modeHasTeams, float secondsWaiting );
enum class ApplyOutcome : unsigned char { Applied, Same, Ignored, Refused };
struct LoadoutFacts { ApplyOutcome outcome; int number; bool modeHasTeams, onTeam; const char *name; const tf_loadout_choice::Loadout *given; };
struct LoadoutNoteTexts { std::string self, mates; };       // empty = not sent
LoadoutNoteTexts LoadoutNotes( const LoadoutFacts &f );
std::string LoadoutList( const tf_loadout_choice::Loadout &l, bool primaryAndSecondaryOnly );
}
namespace tf_chat_server {   // added
void OnPutInServer( CBasePlayer *pl ); void OnDisconnect( CBasePlayer *pl ); void LevelStart( void ); void Frame( void );
}
namespace tf_loadout_server { ApplyResult Apply( CBasePlayer *pl, const char *wire, tf_loadout_choice::Verdict *verdict = nullptr, int loadoutNumber = 0 ); }
namespace tf_bot_manager { bool Kicking( edict_t *e ); }
```

## Evidence plan

Test build, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch with a profile of three loadouts, listen host, bots, a second client.

1. `tf_chat_selftest`: 0 failed.
2. Team Deathmatch: the second client joins -> "<name> joined Special Force." on the host (screenshot); it leaves -> "<name> left the game."
   `tf_bot_add` -> a join note; `tf_bot_kick` -> a leave note.
3. `changelevel` with both clients and 4 bots: no join / leave notes on the new map (`join-skip why=carried|repopulate` lines); a second
   client that quits during the change -> one leave note on the new map.
4. Loadout "Use now" at the spawn: the host sees the full list; his teammate (second client on the same team) sees name + primary and
   secondary; then the second client on the other team: nothing (`TFCHAT note ... slots=` never lists him). Far from the spawn -> "Loadout 2
   will be used at your next spawn" to him only. Same loadout and a double click -> no note. Free For All -> self only.
5. The host mutes the second client -> his join / leave / loadout notes hidden for the host only.
6. With P15cn.3 in: the moved line in the moved human's chat as a note.
7. Kills and round ends: no note in the chat. Single-player: Enter does nothing, the loadout notices unchanged. Real-build smoke run.

## Done when

The self-tests pass, the evidence matches and the human approved the note texts on screenshots, both builds succeed, `TACTICAL_FORCE.md`
updated; fork PR merged and tagged, hl gitlink PR merged.
