# P15bq.1: the Five-seveN is shown as "Five Seven": architecture design

- **Task:** P15bq.1 (`plans/2026-12-14_2026-12-18/p15bq1-five-seven-display-name/`). Feature: F15bq.1 (not yet in `features.md`; the product-owner adds it).
- **Depends on:** none open. Builds on done work: P15bl.1 (the Five-seveN, `tf-base-249`).
- **Branches:** fork `tf/p15bq1-five-seven-display-name` from `tf-base-252` (or the latest `tf-base-N` when the work starts), PR into `master`, tag `tf-base-N+1`; hl `features/p15bq1-five-seven-display-name` (gitlink bump, FGD label, README, plan, evidence). No engine, mainui or asset change.
- **Status: CONFIRMED by the human 2026-12-16** (Q1 yes, Q2 yes, Q3 keep; the two self-test pins in 6.2 may change). Recorded in `implementation-plan.md`.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

Every place the game shows the FN pistol's name to a player reads "Five Seven" ("FIVE SEVEN" on the upper-case HUD), with no change to identifiers, files or saved profiles.

## 2. Where the name lives today (read at `tf-base-252`)

| # | Where | Text today | Shown to | Change |
|---|---|---|---|---|
| N1 | `game_shared/tf_loadout_choice.cpp:41` catalogue `displayName` | `"Five-seveN"` | loadout screen: catalogue cards (`menu/tf_loadout_menu.cpp:671`), profile rows (`:624`), the as_ ban text (`:658`) | **`"Five Seven"`** |
| N2 | `game_shared/weapons/tf_weapon_registry.cpp:77` `hudName` | `"FIVE-SEVEN"` | the HUD ammo panel name (P12f) | **`"FIVE SEVEN"`** (Q1; the field's own contract says "A-Z 0-9 space only", which the hyphen broke) |
| N3 | `content/tactical-force/tactical-force-cs.fgd:1485` (TF `game_player_equip` key) | `"Give Five-seveN [TF]"` | the level editor | **`"Give Five Seven [TF]"`** (Q2) |
| N4 | FGD header comment line 5 `27 Five-seveN (weapon_fiveseven, P15bl.1)` | comment | the level editor | **`27 Five Seven (weapon_fiveseven, P15bl.1)`** (Q2) |
| N5 | FGD armoury item 27 `"weapon_fiveseven (CS Five-SeveN) [TF]"`; FGD line 1503 `"Give Five-Seven (57mm Calibre)"` (the stock CS entity) | CS names | the level editor | unchanged: the FGD rule labels an armoury item with its **CS** name, and 1503 is the stock CS entry |
| N6 | `tf_accuracy.cpp:96` `csName "Five-seveN"`, `tf_ballistics.cpp:91` `"Five-seveN 5.7x28"`, `tf_armoury.cpp:71` `"Five-SeveN"` | log / test-build readout text (`TFSPREAD`, `TFARMOURY`, the spread debug HUD) | logs and the test-build debug readout only | unchanged (Q3): they are Counter-Strike reference names in log lines, and changing them changes log formats other evidence greps |
| N7 | `game/primext/TACTICAL_FORCE.md` section "Five-seveN (P15bl.1)" (`HUD name FIVE-SEVEN, display name "Five-seveN"`), `README.md:209` ("chosen in the loadout (Five-seveN)") | docs | readers | the display-name statements updated to "Five Seven" / "FIVE SEVEN", a line "P15bq.1 (human 2026-12-16): shown as Five Seven"; the prose may keep "FN Five-seveN" as the real weapon's name |

Nothing else shows it: no `titles.txt` entry, no kill-feed text (the death notice draws the weapon sprite), no menu string outside `tf_loadout_menu.cpp` (searched `menu/`, `client/`, `content/`).

## 3. Decisions

| # | Decision |
|---|---|
| D1 | Change only the two display strings N1 and N2 and the two editor labels N3, N4. Identifiers stay: class `weapon_fiveseven`, code `five-seven`, wire token `fiveseven` (what `loadouts.json` stores, so old profiles load unchanged), event `fiveseven`, item 27, every path. |
| D2 | One shared table each (catalogue, registry) is compiled into client, server and menu, so SP and MP and the menu DLL agree with no rule-class code. |
| D3 | `FitText( displayName, 20, ... )` on the cards: "Five Seven" is 10 characters, shorter than before, so no layout change. |

## 4. Contract

| File | Change |
|---|---|
| `game_shared/tf_loadout_choice.cpp` | row `{ "weapon_fiveseven", "fiveseven", Slot::Secondary, "Five Seven" },	// P15bl.1; P15bq.1 (human 2026-12-16): shown as "Five Seven"` |
| `game_shared/weapons/tf_weapon_registry.cpp` | the Five-seveN row's `hudName` `"FIVE SEVEN"` (comment `P15bq.1`) |
| `content/tactical-force/tactical-force-cs.fgd` | N3, N4 (keep the file's line endings) |
| `game/primext/TACTICAL_FORCE.md`, `README.md` | N7 |

## 5. Database / API / environment

None.

## 6. Tests

### 6.1 New / extended

`client/tf_loadout_selftest.cpp` gains one check: `FindByToken( "fiveseven" )` (the catalogue lookup the selftest already uses) has `displayName` "Five Seven" and no catalogue `displayName` contains "Five-seveN" (guards a regression); `client/hud_panels_selftest.cpp` `TestWeaponNames` already checks every `hudName` is covered by the HUD font and at most 12 characters ("FIVE SEVEN" is 10: it must pass).

### 6.2 Existing tests that must change (BLOCKED until the human confirms)

| Test | Line | Why |
|---|---|---|
| `client/tf_weapons_selftest.cpp` (Five-seveN registry check) | 2441: `!strcmp( e->hudName, "FIVE-SEVEN" )` | pins the old HUD name; becomes `"FIVE SEVEN"` |
| `client/tf_weapons_selftest.cpp` (Five-seveN catalogue check) | 2482: `!strcmp( ch->displayName, "Five-seveN" )` and its message "named Five-seveN" | pins the old display name; becomes `"Five Seven"` |

Not changed: `tf_accuracy_selftest.cpp:964` and `tf_weapons_selftest.cpp:2458` pin `csName "Five-seveN"` (N6, unchanged); `tf_player_anim_selftest.cpp:328` uses `"FIVE-SEVEN"` only as a row label of its own table (cosmetic, may be updated in the same edit, no assertion depends on it).

### 6.3 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)

1. `tf_loadout_selftest`, `tf_weapons_selftest`, `hud_panels_selftest` (and the full suites): 0 failures.
2. Screenshots: the loadout screen, filter Secondary (the "Five Seven" card) and a profile with it in the Secondary row; in game (SP) the HUD ammo panel with the pistol in hand ("FIVE SEVEN"). A scratch profile saved before the change (token `fiveseven`) loads with the pistol.
3. MP listen server: the same HUD name in hand (same table; one screenshot).
4. Real-build smoke: SP and MP map load, the loadout screen opens, no `Host_Error`.

## 7. Files to create / change

Fork: `game_shared/tf_loadout_choice.cpp`, `game_shared/weapons/tf_weapon_registry.cpp`, `client/tf_weapons_selftest.cpp` (6.2), `client/tf_loadout_selftest.cpp` (6.1), `TACTICAL_FORCE.md`. hl: gitlink, `content/tactical-force/tactical-force-cs.fgd`, `README.md`, this plan, `implementation-plan.md`, `evidence/`.

## 8. Done when

The loadout screen and the HUD show "Five Seven" / "FIVE SEVEN"; old profiles load; self-tests green; x64 test and real builds succeed; evidence in `evidence/`.

## 9. Open questions for the human (defaults applied in this design)

| # | Question | Default |
|---|---|---|
| Q1 | The HUD ammo panel shows the upper-case HUD name "FIVE-SEVEN" (your P15bl.1 Q3). Change it to "FIVE SEVEN" too? | **Yes** (consistent with the request; the HUD name rule allows only letters, digits and spaces) |
| Q2 | The level-editor (FGD) labels: change the TF one to "Give Five Seven [TF]" and the header comment, keep the armoury item's "(CS Five-SeveN)" (the CS name, by the FGD rule)? | **Yes** |
| Q3 | Log / debug readout names ("Five-seveN" in `TFSPREAD` lines and the test-build spread readout): keep (they are Counter-Strike reference names)? | **Keep** |
