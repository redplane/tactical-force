# Implementation plan - 98. P15db.6 Acceptance and documents (F79)

Approved on the human's behalf by the caller (the human asked to run P15db to the end; no contradiction with `weapon-variants-p15db/goal.md`, no new human-named value needed).

## Changes

**PrimeXT** (`tf/p15db6-acceptance` from `tf-base-506`, PR into `master`, tag `tf-base-507`):

- `menu/tf_menu_action.h` (new): `CTFReadableAction`, a `CMenuAction` that keeps `QMF_GRAYED` (not focusable, not clickable) but draws its label in its own `colorBase` while greyed
  (the stock draw uses `uiColorDkGrey`, 64 / 64 / 64 / 128, almost invisible on our button fills).
- `menu/tf_variants_menu.{h,cpp}`: `m_btnCreate` and `m_cpOk` are `CTFReadableAction`; `Draw()` on the Create page compares the name field with `m_lastNameText` and, when it changed,
  clears `m_nameMsgText` (and a warning status line): the stale `"Default" is reserved` goes away when the name is corrected. `OnCreateOk` records the text the error belongs to.
- `menu/tf_loadout_menu.{h,cpp}`: `m_btnUse` and `m_btnChange` are `CTFReadableAction` with the dim colour while greyed (same readability rule).
- `server/tf_loadout_test.cpp` (test build): new stage `tf_test_loadout <n> attach-ban` (M4A1 + TMP, both with the ACOG, equipped under the game play's weapon rules: a slot a rule
  cleared carries no attachment, a slot the rule left keeps it). `server/tf_attach_test.cpp`: the `spectate` stage also logs the watched player's view model, hand item and active weapon.
- `TACTICAL_FORCE.md`: section "Weapon variants and the ACOG (P15db)".
- No game rule changes. No change to `tf_version.h`.

**hl** (`features/p15db6-acceptance`, PR into `main`): `CLAUDE.md` and the "Project wiring - hl" block of `.claude/agents/{product-owner,architect,developer}.md` (the same two bullets in
all four: weapon variants, and "New gun -> its attachment row"); `plans/2026-12-28_2027-01-01/features.md` (the P15db section F74-F79, marked done, R1-R8 accepted); the planning
documents `weapon-variants-p15db/{goal,proposal}.md`, the task 93 and 98 `description.txt` / `architecture-design.md`; this plan; `evidence.md` and `evidence/` (small JPEG copies);
the `game/primext` gitlink bump.

## Test cases

- Existing self-tests, run on the merged build (AC8): `tf_attach_selftest`, `tf_loadout_selftest`, `tf_chat_selftest`, `tf_scope_selftest`, the whole P15dc / P15cz Gun game set.
- New stage `attach-ban`: one check per gun slot (gun present -> ACOG present and reported; gun cleared -> no ACOG reported), run in a hostage round as Rebel and Special Force, in a Ghost
  match as Rebel and Special Force, on an as_ map (VIP round) for both teams.
- Menu: the name-error clearing and the readable greyed button are shown by the `tf_dev_loadoutmenu` hooks and screenshots (`TFMENUSTATE variants ... nameMsg=`); no new self-test (the
  menu DLL has no harness for a drawn state; the hooks print the state).
- AC7 old server: a server DLL built from `tf-base-497` refuses a new client's v6 wire at connect (connect run).

## Existing tests touched

None. (The four version-6 checks of `client/tf_loadout_selftest.cpp` changed in task 93 with the human's V-TEST approval and are listed in the report.)

## Database impact

None. No DB diagram.

## New environment variables

None (`TF_LOADOUT_DIR`, `TF_EXPECT_KIND`, `TF_WINDOW_SIZE`, `TF_REBUILT_DIR` exist).

## Evidence run plan

Private dist `.tools\p15db6` (test build), `.tools\p15db6old` (server from `tf-base-497`), `.tools\p15db6real` (real build smoke); `TF_LOADOUT_DIR` a different scratch folder per instance;
`TF_NO_MOUSE=1`; 1600x900; one short run per case. The video for the human's phone (`.tools\p15db-video\p15db-acog.mp4`, never committed) is recorded by ffmpeg `gdigrab` of the game
window rectangle.
