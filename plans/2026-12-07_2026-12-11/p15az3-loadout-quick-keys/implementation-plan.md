# P15az.3 implementation plan: the see-through in-game loadout screen and the 1 / 2 / 3 keys

Design: `architecture-design.md` (READY, no existing test changes). Approved to proceed by the human ("Start development for ready tasks").

## Changes (fork `redplane/PrimeXT`, branch `tf/p15az3-loadout-keys` from the newest `tf-base-N`)
- `game_shared/tf_loadout_choice.h`, `.cpp`: `TabForKey`, `KeyAction`, `ActionForTabKey` (pure).
- `menu/tf_menu_style.h`: `tf_menu_style::ingame` colour set (alphas of D3, tuned on screenshots).
- `menu/tf_loadout_menu.h`, `.cpp`: `Hide()` override (restore `ui_renderworld`), `OnTabKey`, `TranslucentNow`, `ApplyLook`, `KeyDown` digit path,
  `PollState` close-on-Applied / 1 s guard, `_VidInit` restore, `TFMENUSTATE translucent= renderworld=`, `tf_dev_loadoutmenu key` (existing action; now drives the key path).
- `client/tf_loadout_selftest.cpp`: `TestLoadoutTabKeys`.
- `TACTICAL_FORCE.md`: "Loadouts: the B change" paragraph.
- hl repo: gitlink bump, this plan folder with evidence notes.

No mainui fork change, no engine change, no FGD / weapon change (no new weapon), no DB, no env vars, no new cvars (engine `ui_renderworld` set temporarily).

## Test cases
`TestLoadoutTabKeys` (test build): `TabForKey` '1','2','3' -> 0..2; '0','4','b',-1 -> -1; keypad End/Down/PgDn -> 0..2.
`ActionForTabKey`: pre-join -> SelectOnly; in game no profile -> Nothing; in game tab == in use -> Close; tab != in use -> Apply; in-use unknown (-1) -> Apply.
Evidence per design 6.3 (SP and MP, screenshots, logs, real-build smoke).

## Existing tests touched
None.

## Results (worktree dist, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, 1600x900, `TF_EXPECT_KIND=test` / `game`)
- Fork: `tf/p15az3-loadout-keys` from `tf-base-199`, PR #201 merged, tag `tf-base-200`. hl: `features/p15az3-loadout-keys`, gitlink bump + plan + evidence.
- Builds: `build-game.bat x64 test` and `build-game.bat x64` clean.
- `tf_loadout_selftest: 211 passed, 0 failed` (`evidence/log-selftest.txt`), including the new `TestLoadoutTabKeys` (8 checks). Existing tests touched: none.
- Deviation from the design text: `Soften()` (two alpha factors, 0.52 for panels and bars, 0.62 for cells, buttons and tabs) replaces the nine named `ingame::` functions: the same fills with the alpha scaled, applied to every filled widget by `ApplyLook` (the opaque colours are recorded), so the opaque set stays the single source. Factors tuned on screenshots (the game is clearly visible, text readable).
- MP `de_dust2_cz` (`log-mp2.txt`, `mp-*.jpg`): screen open over the game (`ui_renderworld` 1 while open, 0 after each close); key 2 -> `TFLOADOUT change ... applied=1`, screen closed, AWP in hand; key 3 -> M4A1; key 1 -> AK-47; key 1 on the loadout in use -> `action=close`, no `TFLOADOUT change`; after a shot key 2 -> refused, the screen stays open (`ui_renderworld` 1) with the red lines (`mp-5-refused-key2-red-line.jpg`), closed by `close` -> 0.
- SP `fy_dust_c11`, `tf_dev_melee_only 0` (`log-sp.txt`, `sp-*.jpg`): the frozen world is visible behind the screen; keys 2, 3, 1, 2 each apply and close; the in-use key 1 closes with no change. (The SP shot step did not register as a weapon use in this run, so the refusal evidence is the MP one; the refusal path is the same code.)
- Main menu Loadouts (`log-menu.txt`, `menu-*.jpg`): opaque look unchanged; keys 3 and 2 select the tab only (`action=select`), nothing applied.
- Real build smoke (`log-real-sp.txt`, `log-real-mp.txt`, `real-*.jpg`): SP and MP load, the screen opens over the game (`ui_renderworld` 1, see-through), no `Host_Error` / `Sys_Error`. The real build has no dev commands, so the keys themselves are covered by the test-build runs.
- Known limits: the physical keyboard and mouse cannot be pressed in an agent run; `tf_dev_loadoutmenu key N` calls the same `KeyDown` the engine calls. A crash with the screen open leaves `ui_renderworld 1` in the player's config (design D2). The human should press B then 1, 2, 3 once.
