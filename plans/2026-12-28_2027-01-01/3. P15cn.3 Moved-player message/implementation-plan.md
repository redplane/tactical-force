# P15cn.3: Moved-player message: implementation plan

- **Task:** `3. P15cn.3 Moved-player message` (F3). Design: `architecture-design.md`, followed with the deviation below.
- **Approval:** the human (2026-12-28, "I care about the final result") said not to stop for plan approval; implementation follows at once. The final text stays one constant (`tf_team_vote::MovedText`) the human can change on a screenshot.
- **Branches / PRs:** fork `redplane/PrimeXT` `tf/p15cn3-moved-message` from `tf-base-406` (the newest tag, = fork master) -> PR into `master`, merge, tag `tf-base-411` (the next free number after master moved to `tf-base-410`);
  `hl` `features/p15cn3-moved-message` from `main`: bumps `game/primext`, adds this task's plan and evidence, and the CLAUDE.md sentence (D3.7) with the three agent wiring blocks.
- **Deviation from the design (chat line):** the design sent the chat line with `ClientPrint( HUD_PRINTTALK )` and said P15co.4 would turn it into a server note. The P15co.1 chat is in the fork's master and already has the
  server-note path (`tf_chat_server::Note( Audience, text )`, kind 1, grey-green, to the readers an audience picks), so the line is sent as `tf_chat_server::Note( tf_chat::Audience::One( slot ), text )` (one call site,
  `NotifyMoved` in `tf_team_vote_server.cpp`). The legacy `HUD_PRINTTALK` would only be re-wrapped into the same note by the client. P15co.4 (joins, leaves, loadout notes) needs no change here.
- **Entry key:** unchanged from P15cn.2 (slot plus the engine auth id), so the design's "same user id" reads "same identity".

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_team_vote.{h,cpp}` | `kNotifyDelay` 0.5, `kNotifySeconds` 5.0, `kMovedTextChannel` 2, `NotifyState`, `ShouldNotify`, `MovedText` |
| `server/tf_team_vote_server.{h,cpp}` | `Entry::notified`, `sent`, `aliveSince`; `NotifyMoved()` called from `Frame()` (centre text through `UTIL_HudMessage`, x -1, y 0.30, amber, fade 0.2 / hold 5 / fade 0.5, channel 2; chat note through `tf_chat_server::Note`; log `TFTEAMVOTE notify`); test-build `tf_test_teamvote notified <slot> <0|1>` |
| `client/tf_team_vote_selftest.cpp` | `TestShouldNotify`, `TestMovedText` |
| `TACTICAL_FORCE.md` | the moved-player message (text, timing, once, who never gets it, the note path) |
| hl `CLAUDE.md`, `.claude/agents/*.md` | the one P15cn Conventions sentence (D3.7), the same in every wiring block |

Not a weapon task: no FGD, catalogue, back-weapon or ground-row change. No database, no environment variable, no `tf_version.h` change, no UI file.

## Test cases

- `tf_team_vote_selftest`: `ShouldNotify` true for moved + not notified + human + HUD ready + alive 0.5 s (and later), false for each single missing condition (0.4 s, 0.0 s, not moved, notified, bot, HUD not ready, dead, `aliveSince` none);
  `MovedText` for Rebel, Special Force, Ghost Rebel ("Ghosts (Rebel)"), Ghost Special Force, Unassigned (empty); the three constants.
- `tf_test_teamvote notified <slot> <0|1>` (server): ok when the flag equals the wanted value and the count is at most 1.
- Evidence runs (test build, listen server + second client + bots): see `evidence.md`.

## Existing tests touched

None.

## Database impact / environment variables

None.

## Result (implemented 2026-12-28)

- Fork PR [redplane/PrimeXT#412](https://github.com/redplane/PrimeXT/pull/412) (merged; master had gained P15co.2, P15co.3 and P15co.5 while the task was open, merged in without a conflict, test build, self-tests and run N1 repeated clean, real build and smoke repeated). Tag `tf-base-411`.
- Evidence: `evidence.md` and `evidence/`. The text, position and colour are one constant each; the human approves them on the screenshots (`evidence/N1_...`, `N2_...`, `N5_...`).
- No FGD, catalogue or asset change; no existing test changed.
