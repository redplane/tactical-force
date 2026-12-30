# P15cu.8 Ammo packs in the Equipment tab - implementation plan

Design: `architecture-design.md` (approved; the human said "I only care about the final result. Do it").
Branches: PrimeXT `tf/p15cu8-ammo-pack-cards` from `tf-base-452`; `hl` `features/p15cu8-ammo-pack-cards` from `main` (PR #517 merged). Worktree `D:\big-projects\hl-p15cu8` with its own dist.

## Changes (PrimeXT, `game/primext`)
- `menu/tf_loadout_menu.h` / `.cpp`:
  - Equipment filter: after the armour cards, 12 pack cards (`m_filtered` negative entries) in `tf_ammo_packs::DisplayOrder( primary, secondary )`.
  - Card: title = display name, line 2 "<n> rounds - 1 point", amber "Packs: N", dim-red "(No gun compatible)" line (`m_cardWarn`) when `!Compatible`.
  - "-" / "+" (`m_packMinus` / `m_packPlus`, one pair per card window slot, shown only on a pack card; the card in a slot may change with the scroll) -> `OnPackStep( type, delta )` -> `StepPacks` + `Save` + `Refresh`; refusals on the status line (over budget, at 0, at 10).
  - Primary / Secondary rows: `tf_ammo_packs::GunRowText` ("M4A1 - 2 spare magazines + 60 rounds").
  - Test-build driver: `tf_dev_loadoutmenu packs <type token> <+n|-n|=n>` (replaces `mags`); the state line gains `packs= order= warn= packButtons=`.
  - A pack card click shows the help text (D8.6). In a game the tab shows the read-only note (no cards), as today.
- `client/tf_loadout_selftest.cpp`: new `TestPackCardRules`.
- `TACTICAL_FORCE.md`: "Ammo packs in the Equipment tab (P15cu.8)".

## Test cases
`TestPackCardRules`: M4A1 + USP order and 10 warnings; AK-47 swap moves the warning, 5.56 packs kept (via `PlaceWeapon`); knife / shield / null loadouts warn 12; MP5 + Glock one 9 mm card, no warning; permutation; converted old profile shows its packs; both `GunRowText` forms.
Evidence (test build, SP main menu and pre-join listen server, `TF_LOADOUT_DIR` scratch): driver `filter equipment`, `packs 556nato +3`, `+2` (refused), `packs 9mm -1` at 0, `place weapon_ak47` + `state`, restart + `state`; screenshots at 1600x900 and 1024x768; the in-game B screen.

## Existing tests touched
Evidence driver action `mags` -> `packs` (approved). No self-test changes.

## Other
Database / env vars: none. FGD: no new weapon. hl PR: evidence, plan, gitlink bump.
