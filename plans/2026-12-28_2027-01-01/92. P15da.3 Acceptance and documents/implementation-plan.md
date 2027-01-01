# Implementation plan - 92. P15da.3 Acceptance and documents

Status: **pre-approved** by the human ("I care about the final result, go ahead"), relayed by the coordinator; implemented without a stop. Worktree `hl-p15da1`
(own dist, reused). Base: `tf-base-497` (task 91's merge; checked: no newer tag was taken while this ran). Result tag: **`tf-base-498`**.

## Changes
- PrimeXT (`tf/p15da3-docs`, PR #499): `TACTICAL_FORCE.md` (new section "Loadouts: changing the profile in a game (P15da)"; the P15aq.3 "What it is" paragraph rewritten for the
  new B rule, the 2026-12-09 rule stated as replaced; test list `TestLoadoutBKey` -> `TestBOpensScreen` noted in the new section, the old section never listed it).
- PrimeXT small defects found by the coordinator's screenshot review and confirmed by eye (same PR): while the in-game loadout screen is open the HUD scoreboard (covered the top bar
  of a dead player), the round clock / score strip (lay over the profile name) and the floating chat lines (lay over Use now) are not drawn. The menu sets the new cvar
  `tf_loadout_screen_open` (with `ui_renderworld`, in `Show()`, cleared in `RestoreRenderWorld()`); `client/scoreboard.cpp`, `client/hud_chat.cpp`, `client/hud_round_clock.cpp`
  read it; `client/tf_loadout_client.cpp` registers it (0, not archived). No test changed.
- hl (`features/p15da3-acceptance`): gitlink `game/primext` -> `tf-base-498`; `CLAUDE.md` and the wiring blocks of `.claude/agents/product-owner.md`, `architect.md`, `developer.md`:
  one new bullet "Loadout profile change in a game (P15da ...)" after the loadout catalogue bullet (the four texts identical; a grep for "B does nothing" finds none in them);
  this plan and `evidence.md`.
- `plans/2026-12-28_2027-01-01/features.md` (product owner's file, uncommitted in the main checkout): section P15da header marked done (edited in the main checkout, not in the PR).

## Tests / evidence
No new self-test. The acceptance runs are in `evidence.md`: two instances on one LAN listen server, console lock, teammate note, screenshots, single-player, Gun game,
task 90 / 91 stages and the client self-test on the final source, one real-build smoke. Existing tests touched: none.

## Database / env
None. FGD untouched (no weapon added).
