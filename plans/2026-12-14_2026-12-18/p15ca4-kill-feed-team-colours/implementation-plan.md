# P15ca.4 implementation plan (developer, 2026-12-17; the human pre-approved the batch, implemented without a stop)

Design: `architecture-design.md` (all defaults accepted, including D2: the scoreboard Rebel row becomes the score display red).

## Changes (fork `redplane/PrimeXT`, branch `tf/p15ca4-kill-feed-team-colours` from `tf-base-270`)
- `game_shared/tf_tdm_rules.{h,cpp}`: `HudColourForTeamName( name, Rgb & )` = `HudColour( tf_teams::FromDisplayName( name ) )`.
- `client/death.cpp`: `GetClientColor` keys on `g_PlayerExtraInfo[i].teamname` (static Rebel / Special Force triples from `HudColour`), else `TF_NoTeamColor()`; the unused `g_ColorBlue/Red/Green/Yellow/Grey` go; `Draw` calls `DrawSetTextColor` before the killer and the victim name.
- `client/scoreboard.cpp`: team rows and wins column use `HudColourForTeamName`.
- `client/statusbar.cpp`: drop the unused `extern g_ColorYellow`.
- `client/tf_mode_selftest.cpp`: new checks in `TestTdmColours` (helper, and `GetClientColor` by name with the inverted team number, restoring the scratch entry).
- `TACTICAL_FORCE.md`: section "Kill feed and scoreboard team colours (P15ca.4)".
## hl PR
Gitlink bump, this folder, `evidence/`. No FGD, weapon, env var or DB change. No existing test changed.
## Tests
`tf_mode_selftest` (new checks listed above); both builds; evidence in `evidence/` (MP team mode with bots, FFA/classic, SP, real-build smoke).
