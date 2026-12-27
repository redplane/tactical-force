# P15co.4 Server notes (joins, leaves, loadout changes): implementation plan

Developer agent, 2026-12-27. The human pre-approved the intermediate gates ("I care about final result"): this plan is written and then implemented without a stop.
Design: `architecture-design.md` (D4.1 to D4.9). Branches: fork `tf/p15co4-chat-notes` from the `tf-base-N` that contains P15co.3; hl `features/p15co4-chat-notes`.

## Changes

Fork `redplane/PrimeXT` (game/primext):

| File | Change |
|---|---|
| `game_shared/tf_chat_notes.{h,cpp}` | new: `TeamPhrase`, `JoinText`, `LeaveText`, `AnnounceJoin`, `AnnounceLeave`, `JoinDue`, `LoadoutNotes`, `LoadoutList` |
| `server/tf_chat_server.{h,cpp}` | `Note` carries the subject's chat id; pending joins, `Frame`, `LevelStart` / `LevelEnd` (carried set), the leave note first in `OnDisconnect`, `LoadoutNotes` (self, and teammates only when applied) |
| `server/client.cpp` | `ClientDisconnect`: the chat hook is the first line (before the bot's controller goes), the stock "- X has left the game" `SayText` stays in single-player only; `ServerActivate` / `ServerDeactivate` call `LevelStart` / `LevelEnd` |
| `server/gamerules/multiplay_gamerules.cpp` | the stock "has joined the game" notify print removed (the note replaces it); `Think` calls `tf_chat_server::Frame` |
| `server/tf_loadout_server.{h,cpp}` | `Apply` takes the loadout number (default 0); `PlayerState::given` keeps the loadout really given at `Equip`; the note calls |
| `server/bot/tf_bot_manager.{h,cpp}` | `Kicking( edict_t * )` |
| `client/tf_loadout_client.cpp`, `menu/tf_loadout_menu.cpp` | "Use now" sends `tf_loadout_apply <n>` (the loadout tab 1..3), forwarded as the second argument |
| `client/tf_chat_selftest.cpp` | `TestJoinLeaveText`, `TestAnnounceJoin`, `TestAnnounceLeave`, `TestJoinTiming`, `TestLoadoutNotes` |
| `CMakeLists.txt` (server, client) | `tf_chat_notes.cpp` |
| `TACTICAL_FORCE.md` | server notes: joins, leaves, loadout (who sees what) |

hl repository: the `game/primext` gitlink bump and this folder. No weapon (no FGD, loadout, back-weapon, ground or ballistics row), no new environment variable, no database.

Deviations from the architect's design:
- The carried set is keyed by `ChatIdOf` (the engine user id, and 1 for the listen host) instead of the raw user id, so the listen host (who gets a new user id at every map change) is carried like everybody else.
- `tf_test_chat notes` / `loadout` sub-commands are not added: the notes are proved with real joins, leaves and "Use now" applies of a second client and bots (server log `TFCHAT note ... slots=` lists every receiver), and the receiver rule is a pure function pinned by the self-test (`LoadoutNotes` gives the mates text only for an applied change in a team mode).
- P15cn.3 (the moved-player message): checked at the end, see the Result section.

## Test cases

`tf_chat_selftest`: join / leave text (Rebel, Special Force, Zombie, Human, no team, unknown, case), announce join (new human, carried human, bot inside and outside the 10 s re-population), announce leave (human, bot removed by the manager, bot dropped at a level change), join timing (team now, no-team mode, 2.9 s, 3.0 s), loadout notes (applied with teams, no teams, no team, same, ignored, refused, unknown number, melee only, one grenade without "1 x", list cut at the note length).
Evidence runs: see `evidence/`.

## Existing tests touched

None (the `Apply` signature gains a defaulted parameter).

## Result (2026-12-28)

- Fork PR: redplane/PrimeXT #413 (branch `tf/p15co4-chat-notes`; master moved three times meanwhile: P15co.5 bot chat, P15cm.7c, P15cn.3, merged in, one doc conflict in `TACTICAL_FORCE.md`, both sides kept), tag `tf-base-412`. hl PR: `features/p15co4-chat-notes`, gitlink = `tf-base-412`.
- Tests: `tf_chat_selftest` 182 passed, 0 failed (149 + 33 new), also after the merges. Real build smoke (after the last merge): `logcheck engine --quiet` OK.
- P15cn.3 landed in master (tf-base-411) while this task was open: its "you were moved" note already goes through `tf_chat_server::Note( Audience::One( slot ), text )` (grey-green, to him only, subject 0), so nothing had to be wired; it is not shown by an evidence run here (P15cn.3's own evidence covers the trigger).
- Evidence (`evidence/`): joins ("Player joined the Rebels.", a bot, "Player (1) joined Special Force."), a bot removed by `tf_bot_kick all` ("Papa left the game."), the second client leaving, the muted player's join note hidden (`muted=1`), loadout notes (applied self note, mates note, same loadout and double confirm silent, refused only him), an enemy host never listed in `slots=`, a teammate listed, changelevel with `join-skip carried|repopulate` and `leave-skip level-change` and no join / leave notes.
- Not shown: Free For All "self only" (pure rule pinned by `TestLoadoutNotes`); a join note "joined." after 3 s with no team (pinned by `TestJoinTiming`); the bot `tf_bot_add` within 10 s of a level start is not announced (rule of the design, seen as `join-skip why=repopulate` on the first map).
