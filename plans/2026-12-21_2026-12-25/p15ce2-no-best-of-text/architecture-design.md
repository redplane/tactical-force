# P15ce.2: No "Best of N" above the round clock: architecture design

- **Task:** P15ce.2 (`plans/2026-12-21_2026-12-25/p15ce2-no-best-of-text/`). No `description.txt`; the requirement is the human's words below.
- **Depends on:** none.
- **Branches:** fork `tf/p15ce2-no-best-of-text` from the latest `tf-base-N`; hl `features/p15ce2-no-best-of-text`.
- **Status: APPROVED** by the human 2026-12-22. No existing test changes. Build order: 1st.
- **Author:** architect agent, 2026-12-22. Code read at fork `e7d6e1b6` (tf-base-318).

## Requirement (the human's words)

> For default game play, I don't want the text: Best of xxx above the round timer.

## Goal

The round clock of the Default game play shows only the clock; the "BEST OF N" text is gone. The best-of-N match rule itself is unchanged.

## Findings (code)

- `HUD_RoundClock` draws the clock frame, then `HUD_DrawBestOf( gHUD.m_tfKillLimit )` when the limit byte is 5..13 (`client/hud_round_clock.cpp:177-178`).
- `HUD_DrawBestOf` (`client/hud_panels_draw.cpp:502-516`, declared `client/hud_panels.h:194`) writes "BEST OF %d" under the clock, or **above** it when
  there is no room below (`:513`); the clock sits at the bottom of the screen, so it is drawn above it: the text the human sees.
- The server still has to send N in the 8th byte of `TFRound` (`CTeamRoundModeBase::KillLimitByte`, `server/gamerules/tf_team_round_mode.cpp:277`): the
  same byte carries the TDM / FFA kill limit that their score frames draw (`hud_round_clock.cpp:95`, `:103`). Nothing else on the client reads it in
  the round modes.

## Decisions

| # | Decision |
|---|---|
| D2.1 | Remove the call at `hud_round_clock.cpp:177-178` and delete `HUD_DrawBestOf` (definition and declaration): it has no other caller. |
| D2.2 | The server is unchanged: `KillLimitByte` keeps sending N (wire format unchanged, an old client still works). The comments that say "the HUD shows Best of N" (`tf_team_round_mode.h:43`, `.cpp:276`) are corrected to "N rides in the byte; no HUD text since P15ce.2". |
| D2.3 | `TACTICAL_FORCE.md` "Best of N rounds" (line 1976): the HUD bullet says the clock shows no target text (P15ce.2). The Create server Rounds row and the match end rule are untouched. |
| D2.4 | SP: no round clock in single-player; nothing to mirror. |

## Contract

None (one call and one HUD function removed).

## Tests to define

- No pure logic changes. Evidence (test build, `TF_LOADOUT_DIR` scratch): listen server on `de_dust2` and on `cs_` / `as_` maps; screenshots of the
  clock in Freeze and Live (no text above or under it); TDM and FFA screenshots show their score frames unchanged (kill limit still drawn).
  Real-build smoke run.

## Existing tests that must change

None.

## Files to change (fork)

`client/hud_round_clock.cpp`, `client/hud_panels_draw.cpp`, `client/hud_panels.h`, `server/gamerules/tf_team_round_mode.h`, `.cpp` (comments),
`TACTICAL_FORCE.md`.

## Open questions

None.

## Done when

Clean builds; screenshots show the clock without the text in every Default map kind; TDM / FFA frames unchanged.
