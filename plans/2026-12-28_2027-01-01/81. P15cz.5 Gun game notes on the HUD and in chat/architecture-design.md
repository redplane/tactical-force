# 81. P15cz.5 Gun game notes on the HUD and in chat - architecture design

- **Task:** folder 81, P15cz.5, feature F62. Decision G19 (`gun-game-p15cz/goal.md`, approved 2027-01-01).
- **Depends on:** 77 (the roll, the knife-stage entry and the spawn equip in `tf_gungame_server`). **Needed by:** 82. Fork branch
  `tf/p15cz5-gungame-notes` from the `tf-base-N` that contains 77; hl branch `features/p15cz5-gungame-notes`. Own worktree and dist. May run in
  parallel with 78, 79, 80 (shared file `server/tf_gungame_server.cpp`, separate functions; merge in task order).
- **Status:** ready after 77. No existing test changes.
- **Author:** architect agent, 2027-01-01. Code read at `tf-base-481`: `server/tf_team_vote_server.cpp` (the centre text with
  `UTIL_HudMessage`, channel 2, and the chat note to one player), `server/tf_chat_server.h` (`Note`, `Audience`), `game_shared/tf_chat.h`,
  `game_shared/tf_teams.h` (`DisplayName`), the HUD channels in use (0 game_text, 2 the moved-player text, 3 / 4 test-build labels only).
- **Conventions followed:** server-side text through the existing paths (`UTIL_HudMessage` to one player, `tf_chat_server::Note`), no new user
  message and no HUD element; the text rules pure in `game_shared`.

## Goal

A Gun game player sees "New weapon: <name>" for about 2 s on each roll and "Knife only: one kill to win" when he (or his team) enters the
knife stage, and everyone reads one chat note "<name> is on the knife" / "<team> is on the knife" per entry.

## Decisions

| # | Decision |
|---|---|
| D5.1 | **Roll line (AC1):** after `Reequip( gun )` of a spawn or a roll, a human gets `UTIL_HudMessage` "New weapon: <catalogue display name>" (e.g. "New weapon: AUG A3", `tf_loadout_choice::FindByClassname( gun )->displayName`) on channel **1** (not used by any real-game text), x -1 (centred), y 0.62 (under the crosshair, clear of the centre print), colour 255 220 120, fade in 0.1 s, hold **2.0 s**, fade out 0.4 s. A multi-kill applies one `Reequip` with the last gun (task 77), so only the last gun is shown. The next roll replaces the line on the same channel. |
| D5.2 | **Knife line (AC2):** "Knife only: one kill to win" on the same channel 1, colour 255 90 60, hold 3.0 s, to every human concerned when the knife stage strips him (FFA: himself; TDM: every living member of the team) and at every knife-only spawn (D-GG5: the spawn shows this line instead of the roll line). |
| D5.3 | **Chat note (AC2):** once per entry, to everyone (`Audience::All()`), grey-green like the other server notes: FFA "<player name> is on the knife" (the name as the chat shows it, with the subject's chat id so a reader who muted him hides it), TDM "<team display name> is on the knife" (`tf_teams::DisplayName`: "Rebel", "Special Force"). The entry is detected by the knife-stage strip of task 77 (state, not event); a per-match flag (FFA per slot, TDM per team) cleared by `OnMatchStart` and the slot's disconnect keeps it to one note per entry, not per respawn. Both TDM teams entering: two notes. Log `TFGUNGAME note what=knife who=<player:%d|team:<name>>`. |
| D5.4 | **Who gets nothing (AC5):** bots (no HUD message, the chat note is for humans only as every note); spectators get no centre line of the player they watch (the line goes to the player's own client only). The chat note reaches spectators like every note. |
| D5.5 | **Default (AC4):** every call is inside `MatchOn()`; a Default match sends nothing. |
| D5.6 | **Other centre texts (edge):** the match messages use the engine centre print (`HUD_PRINTCENTER`) and the mission images, the moved-player text channel 2, the Random announcement (task 79) channel 3; channel 1 never hides them. |
| D5.7 | **Score frames and kill feed (AC3):** unchanged; no new HUD element and no client code. |

## Database changes

None.

## API changes

None (no new user message; `HudText` and `TFChat` notes as today).

## Environment variables

None. No cvar.

## Contract

```cpp
// game_shared/tf_gungame_rules.h (additions)
constexpr int kHudChannel = 1;
constexpr float kRollLineSeconds = 2.0f, kKnifeLineSeconds = 3.0f;
int RollText( const char *displayName, char *out, int size );	// "New weapon: <name>"; "" for nullptr / empty; returns the length
const char *KnifeText( void );					// "Knife only: one kill to win"
int KnifeNote( const char *subject, char *out, int size );	// "<subject> is on the knife"; "" for nullptr / empty

// server/tf_gungame_server.cpp (internal)
void ShowRoll( CBasePlayer *pl, const char *classname );	// D5.1, humans only
void ShowKnife( CBasePlayer *pl );				// D5.2
void NoteKnifeEntry( CBasePlayer *subject, tf_teams::Team team );	// D5.3 (once per entry)
```

## Files to create / change

Fork: `game_shared/tf_gungame_rules.{h,cpp}`, `server/tf_gungame_server.cpp`, `client/tf_gungame_selftest.cpp`, `TACTICAL_FORCE.md`
(the notes). hl: the gitlink.

## Tests to define

Client `tf_gungame_selftest` (new function `TestGunGameTexts`): `RollText( "AUG A3" )` = "New weapon: AUG A3"; nullptr and "" give ""; a
buffer too small is cut and terminated; `KnifeText`; `KnifeNote( "Rebel" )` = "Rebel is on the knife"; `kHudChannel` is 1 and differs from
`tf_team_vote::kMovedTextChannel`.

Server `tf_test_gungame notes` (new stage, test build): a roll of player 1 -> one `ShowRoll` with the display name of `LastGun( 1 )`; a
`tf_dev_gungame_roll 1 3` -> one line (the last gun); FFA knife entry -> one `TFGUNGAME note what=knife` line, a respawn of the same player
-> no second note but a knife line; TDM team entry -> one note for the team; bots -> no line sent (counted by the stage's hook); Default match
-> nothing.

Existing tests that must change: **none**.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`; short)

1. `tf_gungame_selftest` and `tf_test_gungame notes`: 0 failed.
2. Screenshots at 1600x900: "New weapon: <name>" after a kill; "Knife only: one kill to win" after the entry (FFA and TDM); the chat note;
   a spectator of that player showing no centre line.
3. Default match: no line (log has no `TFGUNGAME note`).
4. Real-build smoke.

## Done when

The tests pass; the screenshots show the lines; fork PR merged and tagged; hl PR merged.
