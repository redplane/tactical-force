# 101. P15dc.3 Acceptance and documents - implementation plan

Approved by the human (run to the end, no stop for approval). Design: `architecture-design.md`.

## Changes
- hl branch `features/p15dc3-gungame-order-acceptance` from `origin/main`: `CLAUDE.md` and `.claude/agents/{product-owner,architect,developer}.md` (Gun game
  bullet, Tactical Force version bullet, the vote's 19 options, the Zombie and team-vote phrases; the four files carry the same text), `plans/2026-12-28_2027-01-01/gun-game-order-p15dc/goal.md`,
  the P15dc sections of `features.md` (marked done) and `architecture.md` (appended to origin/main's versions; other sessions' edits are not committed),
  this folder (`evidence.md`, `evidence/`), the `game/primext` gitlink.
- Fork branch `tf/p15dc3-gungame-order-docs` from `tf-base-503`: `TACTICAL_FORCE.md` (acceptance section, two stale lines of "Gun game in one place") and
  `client/tf_nemesis_selftest.cpp` (one stale check found by the acceptance: the Play stage is 19 options since task 100). PR into `master`, tag `tf-base-504` (or the next free).
- No other code change, no new test, no database, no environment variable. FGD not touched (no new weapon).

## Test cases (evidence, test build, one short run per case)
Self-tests (0 failed): gungame, map_vote, create_server, handshake, server_list, version, bot, loadout, nemesis, `tf_test_handshake`, `tf_test_mapvote gg-order`.
Rows 1-9 of the architecture's evidence plan: TDM / FFA Random and Sequential with bots, Create Server, vote, server list, 1.0.0 refusal, Default and single-player, one real-build smoke.

## Existing tests touched
`tf_nemesis_selftest` "the vote offers one kind tile per type (4)": pinned 15 Play options, stale since task 100 (19); the expected value now includes the order tiles.
