# P15cn.3: Moved-player message: architecture design

- **Task:** `3. P15cn.3 Moved-player message`, feature F3 (P15cn.3); goal Q10.
- **Depends on:** `2. P15cn.2 Team placement and auto-balance` (the active plan, `Entry::why == Moved`, `PlannedTeam`, `Frame`).
- **Related:** P15co.4 (task 7) later shows this chat line as a grey-green server note to the moved human only; whichever of the two lands
  second wires it (features.md). This task uses today's chat path.
- **Branches:** fork `tf/p15cn3-moved-message` from the `tf-base-N` that contains P15cn.2; hl `features/p15cn3-moved-message`.
- **Status: ready** (after P15cn.2). No existing test changes.
- **Author:** architect agent, 2026-12-27. No production code.

## Goal

A human whose vote was overridden by the balance step is told once, when he is first alive on the new map: a centre-screen text for about 5 s,
"Teams were uneven: you were moved to <team>", and the same line in his chat.

## Findings (code)

- Centre text with a chosen hold time: `UTIL_HudMessage( CBaseEntity *, const hudtextparms_t &, const char * )` (`server/util.cpp`); the
  stock `HUD_PRINTCENTER` path uses the engine's short centre-print time and is shared with "Game commencing" / round texts, so it is not used.
  HUD text channels 3 and 4 are used only by test commands (`server/game.cpp`); channel 0 by `CheckCompatibility`.
- Chat today: `ClientPrint( pev, HUD_PRINTTALK, text )` -> `CHudSayText` (lines fade after `hud_saytext_time`). The P15co chat is not in yet.
- A player's first spawn on a map runs `CTeamModeBase::AssignTeam` (where P15cn.2 applies the plan), but the client HUD may not be running yet
  (`m_fGameHUDInitialized`), and a late joiner in a round mode may wait dead until the next round: a message sent at `AssignTeam` time could be
  lost or come before the player is in the game.

## Decisions

| # | Decision |
|---|---|
| D3.1 | **Trigger (pure):** `tf_team_vote::ShouldNotify( const NotifyState &s, float now )` is true when the entry was `Moved`, not yet notified, the player is a human, his HUD is ready (`m_fGameHUDInitialized`), he is alive, and he has been alive for at least `kNotifyDelay` = 0.5 s (`aliveSince`), so the spawn's HUD reset never swallows the text. Hence "first spawn" = the first time he is alive in the game on the voted map: a late joiner waiting for the next round sees it when he first spawns into a round, not before (F3 edge case). |
| D3.2 | **Where:** `tf_team_vote_server::Frame()` (already called from `CHalfLifeMultiplay::Think`, P15cn.2) walks the active plan's applied `Moved` entries whose slot still holds the same user id, tracks `aliveSince` per entry (set the first frame he is alive, reset to "none" while he is dead before notification), and sends when `ShouldNotify`. Then `notified = true`: never again on later rounds, respawns or deaths of that map; the plan is cleared at the next map load, so never on a later map either. |
| D3.3 | **Text (pure):** `tf_team_vote::MovedText( tf_teams::Team to, bool ghost )` = `"Teams were uneven: you were moved to " + TeamLabel( to, ghost )`, e.g. "... moved to Special Force", Ghost "... moved to Ghosts (Rebel)". English only; final wording only after the human approves the screenshot (one constant to change). |
| D3.4 | **Centre text:** `UTIL_HudMessage( pl, params, MovedText(...) )` with `x = -1` (centred), `y = 0.30`, effect 0, colour the HUD amber (255 180 60) for both colours, fade in 0.2 s, **hold 5.0 s** (`kNotifySeconds`), fade out 0.5 s, channel `kMovedTextChannel` = 2 (not used by any real-game text). Position and colour are tuned on screenshots and approved by the human. |
| D3.5 | **Chat line:** `ClientPrint( pl->pev, HUD_PRINTTALK, MovedText(...) + "\n" )` to that player only, so it can be read again in the chat. When P15co.4 lands it turns this call into its grey-green server note (one call site, named in TACTICAL_FORCE.md). |
| D3.6 | **Who never gets it:** a human who got his vote (`Voted`), a non-voter (`Random`), a late joiner or new player (no entry), a bot (no entry; `ShouldNotify` also requires a human), a moved voter who does not come back (his entry is gone / never applied), single-player (no active plan). Log `TFTEAMVOTE notify player=<slot> userid=<u> team=<rebel|sf> text="<text>"` once per message. |

## Database changes

None.

## API changes

| Kind | Name | New / changed | Contract |
|---|---|---|---|
| Engine HUD text | `TE_TEXTMESSAGE` via `UTIL_HudMessage` | new use | to the moved player only, channel 2, 5 s |
| Chat | `TextMsg` `HUD_PRINTTALK` | new use | to the moved player only |
| Server log | `TFTEAMVOTE notify` | new | D3.6 |

## Environment variables

None.

## Tests to define

All in the test build.

- `client/tf_team_vote_selftest.cpp`, new functions:
  - `TestShouldNotify()`: true only when moved, not notified, human, HUD ready, alive and `now - aliveSince >= 0.5`; false for each single
    condition missing (not moved, already notified, bot, HUD not ready, dead, `aliveSince` none, 0.4 s alive); exactly at 0.5 s true.
  - `TestMovedText()`: Rebel, Special Force, Ghost Rebel ("Ghosts (Rebel)"), Ghost Special Force; Unassigned gives an empty string.
  - `kNotifySeconds == 5.0f`, `kNotifyDelay == 0.5f`, `kMovedTextChannel == 2`.
- `server/tf_team_vote_server.cpp`, `tf_test_teamvote` new sub-command `notified <slot> <0|1>`: whether that player's message was sent
  (ok / FAIL), and how many times (must be at most 1).

### Existing tests that must change

None.

## Files to create / change (fork `redplane/PrimeXT`)

| File | Change |
|---|---|
| `game_shared/tf_team_vote.{h,cpp}` | `NotifyState`, `ShouldNotify`, `MovedText`, `kNotifyDelay`, `kNotifySeconds`, `kMovedTextChannel` |
| `server/tf_team_vote_server.{h,cpp}` | `Entry::notified`, `aliveSince`, the send in `Frame()`, `notified` dev sub-command |
| `client/tf_team_vote_selftest.cpp` | new cases |
| `TACTICAL_FORCE.md` | the moved-player message (text, timing, once, who never gets it, the P15co.4 hand-over) |
| hl `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks | one Conventions sentence for the whole phase (D3.7) |

D3.7 (proposed sentence, applied with the three wiring blocks kept identical): "**End-of-match team vote (P15cn):** after the Map stage, a
Team stage (10 s; Rebel, Special Force, Random; Ghost 'Ghosts (Rebel)') runs when the next map has teams (Default, Team Deathmatch, Ghost;
not Free For All, classic or Zombie); at its close `tf_team_vote::Decide` places every connected human (voters keep their pick, non-voters and
Random fill the smaller team, bots counted and placed first, `tf_bot_join_team` wins; while the teams differ by more than 1 the last voter of the
bigger team moves); the plan applies to the voted map only (slot + user id, first spawn; late joiners as before, no balance for the menu team
choice) and a moved human is told once at his first spawn (centre text 5 s and chat)."

## Contract

```cpp
namespace tf_team_vote {
constexpr float kNotifyDelay = 0.5f, kNotifySeconds = 5.0f;
constexpr int kMovedTextChannel = 2;
struct NotifyState { bool moved, notified, human, hudReady, alive; float aliveSince; };   // aliveSince < 0 = not alive yet
bool ShouldNotify( const NotifyState &s, float now );
std::string MovedText( tf_teams::Team to, bool ghost );   // "" for Unassigned
}
```

## Evidence plan

Test build, `run.bat` 1600x900, `TF_LOADOUT_DIR` scratch, agent dist / worktree, listen host + a second client instance.

1. **Team Deathmatch, a real move** (as P15cn.2 run 2): on the new map the host sees the centre text for about 5 s (screenshot at about 1 s
   and one after 6 s showing it gone) and the line in his chat; the other human (not moved) sees nothing; `TFTEAMVOTE notify` once.
2. **Ghost wording:** forced bots `tf_bot_join_team sf`, a human votes Special Force and is moved -> "... moved to Ghosts (Rebel)" (screenshot).
3. **Once only:** die / next round / respawn on the same map -> no second message (`tf_test_teamvote notified <slot> 1`, count 1).
4. **Late joiner in a running round (Default):** `tf_test_teamvote plan_fake <map> <slot>:sf:moved` for the second client, which joins while a
   round runs -> no text while he waits, the text at his first spawn.
5. **Never:** a voter who got his team, a Random human, a bot (no `notify` line for them); single-player run unchanged.
6. `tf_team_vote_selftest`: 0 failed. Real-build smoke run (`TFTEAMVOTE` lines are in both builds).
7. The text, position and colour screenshots go to the human for approval; the strings change only on his word.

## Done when

The self-tests pass, the evidence matches and the human approved the text on a screenshot, both builds succeed, `TACTICAL_FORCE.md`, `CLAUDE.md`
and the three wiring blocks carry D3.7; fork PR merged and tagged, hl gitlink PR merged.
