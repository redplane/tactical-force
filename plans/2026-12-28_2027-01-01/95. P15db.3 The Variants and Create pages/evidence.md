# Evidence - 95. P15db.3 The Variants and Create pages

Test build (`scripts\build-game.bat x64 test`, kind `test`), private dist `.tools\p15db3\root\dist\x64` (never the human's `dist\x64`), `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`,
`TF_LOADOUT_DIR=.tools\p15db3\loadout` (scratch, wiped before each run), window 1600x900 (and 640x480 for the smallest window), driven by the test-build hooks
`tf_dev_loadoutmenu variants ...` / `variant-...` (the config files of the four runs are in this folder; the log lines are in `log-run-*.txt`).
Screenshots are JPEG copies of the engine's PNG screenshots.

## Self-tests

- Main menu (run a, `tf_loadout_selftest`): **657 passed, 2 failed**; every `P15db.3` check passes. The 2 failures (`P15cr.2 magazines: every row's magazine equals the weapon's MAX_CLIP`,
  `P15cu.7 packs: every magazine row's ammo equals the weapon's pszAmmo1`) read weapon info that the client has only inside a game.
- In a game (run d, listen server, `tf_loadout_selftest` after the map load): **659 passed, 0 failed**.

## Screens (acceptance criteria)

| AC | Screenshot | What it shows |
|---|---|---|
| AC1, AC2 | `01-loadout-screen-variants-buttons.jpg` | a Variants button on every Primary / Secondary gun card, none on the Ballistic Shield; the AK-47 and Glock 18 cards marked "Loadout 1" |
| AC3 | `02-m4a1-page-default-only.jpg`, `09-equip-long-range-highlighted.jpg` | "M4A1 variants", the Default card first (name, points, Equip), "n / 10 variants", + Create top right; no attachment text |
| AC7 | `03` to `05`, `08` | Create page: slot column ("Scope: None"), scope list (None, ACOG) after a click on Scope, 24-character name field, Create greyed until a name and an attachment, Cancel; a refused name shows its reason |
| AC8 | `07-created-back-on-list-new-card-focused.jpg` | back on the list, the new card focused ("New"), status "Variant created", not equipped |
| AC4 | `09`, `15-equip-over-budget-refused.jpg` | Equip puts the gun into the selected loadout; over budget: "Loadout over 10 points (13)"; `00-variants-page-no-profile.jpg`: "Create a profile first" |
| AC5 | `16-delete-confirm-box.jpg`, `17`, `18`, `19`, `20`, `21` | delete confirm, the in-use variant deleted -> card and row show Default; rename row with the current name, a refused name ("Default" is reserved) keeps the old one |
| AC6 | `03`, `11-ak47-page-create-greyed-no-slot.jpg`, `12-tmp-page-ten-variants-create-greyed.jpg`, `00` | Create greyed with "This weapon takes no attachments yet", "10 variants at most", "Create a profile first" |
| AC9 | `10-loadout-rows-with-variant-name.jpg`, `14`, `22-remove-clears-slot-and-variant.jpg` | rows "M4A1 (Long range) - 90 spare rounds", "TMP (TMP ACOG) - 120 spare rounds"; Remove clears the slot and its variant |
| AC10 | `c0-ingame-readonly-rows-with-variant-names.jpg`, `d2-change-confirm-preview-with-variant-name.jpg` | the in-game read-only screen (no cards, no Variants page) shows the variant names; the P15da Change confirm preview reads "Primary M4A1 (Rapid fire)" |
| AC11 | `b0` to `b4` (640x480) | the loadout screen, the page with 11 cards (the Default and 10 variants), the Create page with a 24-character name, the delete confirm: no overlap at the smallest window |
| AC12 | `log-run-a.txt` | every hook action logs `TFMENU <action> ok|refused <status>` and `TFMENUSTATE variants ...` |

The saved file after the runs (`loadouts-after-run-d.json`) holds the `variants` list and the `primaryVariant` / `secondaryVariant` of each loadout.

## Real build

`scripts\build-game.bat x64` (kind `game`): clean build (menu DLL included). `scripts\smoke-map.bat fy_dust_c11 45 --no-world-lights` in the private dist with a scratch
`TF_LOADOUT_DIR`: `logcheck: engine log OK (0 warnings)`, exit 0.

## Notes

- The hooks and self-tests exist only in the test build; the pages, the Variants buttons and the texts are in both builds.
- The Framework draws as a root window: while the page is open the loadout screen below is not drawn (a short fade between the two is the menu system's own transition).
- The mouse was not used (TF_NO_MOUSE): the buttons call the same handlers the hooks call; a card click, the Variants button, the name fields (keyboard focus is given to the field when Create / Rename opens) and the Esc / Enter keys are wired in `tf_variants_menu.cpp`.
