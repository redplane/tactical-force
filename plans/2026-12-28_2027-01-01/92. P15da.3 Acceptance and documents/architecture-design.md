# Architecture design - 92. P15da.3 Acceptance and documents

- **Task:** 92, P15da.3, feature **F73**. All decisions L1-L17 of `loadout-profile-change-p15da/goal.md`.
- **Depends on:** **90** (P15da.1) and **91** (P15da.2), both merged; the acceptance runs on the final merged PrimeXT source (the `tf-base-N`
  tag of task 91's merge, or later).
- **Status:** ready once 90 and 91 are merged (91 is blocked on the `TestLoadoutBKey` confirmation).
- **Repos:** hl (documents, evidence, the `game/primext` gitlink bump) and PrimeXT (`TACTICAL_FORCE.md` only, `tf/p15da3-docs`).

## Goal

Show the profile change working end to end in multiplayer and single-player (and its refusals, the lock, the reconnect, the map change, Gun
game and the old-client path), and write the rule down where later work reads it.

## Database changes

None.

## API changes

None (no code change in this task; the contracts are those of tasks 90 and 91).

## Environment variables

None new. The runs use the existing ones: `TF_EXPECT_KIND=test` (test build), `TF_LOADOUT_DIR` (a **different scratch folder per instance**,
e.g. `<worktree>\.tools\loadout-host` and `<worktree>\.tools\loadout-b`), `TF_INSTANCE` / `TF_INSTANCE_PORT` (the second game instance),
`TF_NO_MOUSE=1` (no mouse capture, no focus steal), `TF_WINDOW_SIZE` left at the 1600x900 default.

## Evidence plan (short: one run per case, no repeat batches, "go faster")

Preparation: each scratch folder holds a `loadouts.json` with at least 3 profiles (for example "Rifles", "Snipers", "Close") of valid
loadouts, one profile with an over-budget loadout (for the greyed picker row), and the "Rifles" profile selected. Build the test game in the
worktree's own dist (never `dist\x64` of the human's checkout).

| Case | Run | What is recorded (AC of task 92) |
|---|---|---|
| A. MP main path | listen server on a de_ map (`+maxplayers 4`, bots filling both teams), instance B joins the **host's** team for the note check | host: registered free (`TFLOADOUT profile register`, top bar "Change (2 left)" screenshot); first Change to "Snipers" at the spawn (re-equipped, `TFLOADOUT profile change ... applied=now`, the "You now use" note in the host's chat, "<host> changed loadout: ..." in instance B's chat, and the `TFCHAT note audience=team` line lists no enemy slot); second Change while dead (`applied=next-spawn`, his note only, the respawn equips it); third refused ("Change (0 left)" greyed + hint screenshot, `why=no-changes-left`). Screenshots of the top bar at 2, 1 and 0 left. (AC1) |
| B. Confirm preview | same run, before the first Change | the picker (in use marked, the invalid profile greyed with its reason) and the confirm box with the 3 loadout lines (screenshots); `change-no` sends nothing (no server `TFLOADOUT profile` line). (AC2) |
| C. B anywhere | same run | B while dead and while more than 10 m from the spawn opens the screen (screenshots, `TFLOADOUT client B decision=open`); Use now greyed, a tab pick there prints today's "will be used at your next spawn". (AC3) |
| D. The lock | instance B console: `tf_dev_loadout_wire` with a wire of a profile that is not his registered one | `TFLOADOUT profile lock ... src=userinfo why=not-in-profile`, his loadout unchanged at the next spawn (`TFLOADOUT equip ... given=` unchanged), no `TFLOADOUT kick`. (AC4) |
| E. Reconnect, then map change | instance B makes 2 changes, selects another profile in the main menu file (or edits the file), `disconnect`, `connect` to the host | `TFLOADOUT profile attach ... restored=1`, `refuse why=no-changes-left`, his registered profile equipped, the screen shows "Previous profile (locked on this map)" or its name with "Change (0 left)" (screenshot); then the host runs `changelevel` to another map: `TFLOADOUT profile reset`, B registers free, "Change (2 left)". (AC5) |
| F. Single-player | `run.bat x64 +map <SP map>` (a map with a level transition) | two changes, the third refused (centre prints, no chat); walk through the transition (or `load` a save): `reset` line and "Change (2 left)". (AC6) |
| G. Gun game | listen server with `tf_deathmatch_type gungame` on a Team Deathmatch map | "Loadouts are not used in Gun game" greyed (screenshot); a forced `tf_loadout_profile_change` from the console is refused `why=mode`; no count. (AC7) |
| H. Old client and bots | task 90 stages `profile-legacy` and `profile-bot` on the final source | today's behaviour and the one `legacy` line; bots' equip lines unchanged. (AC8) |
| I. Self-tests | the client self-test run and the task 90 / 91 stage lists on the final source | all `ok`; the report lists the one changed existing self-test (`TestLoadoutBKey` replaced by `TestBOpensScreen`, confirmed by the human in task 91). (AC9) |
| J. Real build | `scripts\build-game.bat x64` then `scripts\smoke-map.bat` | `logcheck --quiet` clean. (AC10) |

Every log is scanned for a profile name (none may appear in any `TFLOADOUT`, `TFCHAT` or `TFMENU` line: the names of the scratch profiles are
unusual words chosen for the grep), `Host_Error` and `TFLOADOUTTEST ... FAIL`. A run where instance B cannot reach the server is recorded and
repeated once. Screenshots are checked by eye against the expected text before they are listed (no large screenshots committed: thumbnails
or the evidence folder outside the repository, as the sprint's other acceptance tasks did).

## Documents (AC11)

- **`CLAUDE.md`** and the **"Project wiring - hl" block of `.claude/agents/product-owner.md`, `architect.md`, `developer.md`** (the three
  blocks kept identical): one new bullet after the loadout bullets, "**Loadout profile change in a game (P15da, human 2027-01-01)**": 2
  profile changes per map load (`tf_loadout_lock::kChangesPerMap`, changed only by the human), the profile a player joins with (or re-sends
  at a map change) registered free; the server holds only the 3 loadout wires and the selected tab (never the name) keyed by auth id + IP
  (reconnect keeps the count, a map change, a single-player transition and a loaded save reset it); it refuses a change with 0 left, an
  invalid profile and any change in Gun game, and ignores every loadout that is not one of the registered profile's 3 (`_tfl`,
  `tf_loadout_apply`; no kick); **B always opens the loadout screen in a game** (replaces the 2026-12-09 "B does nothing when locked"; Use
  now and the tabs keep the 10 m / weapon-used gate); the Change button ("Change (N left)", greyed at 0, in Gun game, on a pre-P15da server)
  opens the profile list and a confirm box that previews the 3 loadouts; single-player and multiplayer alike; bots unaffected; old clients
  keep today's behaviour (`tf_version.h` unchanged); the evidence-run note that a raw `tf_dev_loadout_wire` needs
  `tf_dev_loadout_profile_lock 0` once the client registered. Also fix any place in these four files that states the B rule of 2026-12-09
  (today none states it word for word; the check is a grep for "B does nothing" / "only while a change is allowed").
- **`game/primext/TACTICAL_FORCE.md`**: a new section "Loadouts: changing the profile in a game (P15da)" after "Loadouts: the B change
  (P15aq.3)" (the rule, the protocol: `tf_loadout_profile`, `TFLoadProf`, `TFLoadSet`, `tf_loadout_profile_change`, the cvars, the identity
  and the reset, the lock, the test-build exemption and cvars, the screen and its states, the logs, the tests); the P15aq.3 section's
  "What it is" paragraph is rewritten for the new B rule (B always opens the screen in a game; the verdict now only enables Use now) with a
  "(replaced by P15da, human 2027-01-01)" note on the old sentence, and its Tests line drops `TestLoadoutBKey` for `TestBOpensScreen`.
- **`plans/2026-12-28_2027-01-01/features.md`**: section P15da header marked DONE with the evidence path and the PrimeXT tag (the product
  owner's file: the developer asks the product owner to apply it, as the earlier acceptance tasks did).
- **The memory file** of the human's decisions is the coordinator's job, not this task's.

## Tests to define

None new (this task runs the tests of 90 and 91 on the final source). **Existing tests that must change: none** in this task.

## Files to create / change

- Create: `plans/2026-12-28_2027-01-01/92. P15da.3 Acceptance and documents/evidence.md` (and `implementation-plan.md`, developer).
- Change: `CLAUDE.md`, `.claude/agents/product-owner.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`,
  `game/primext/TACTICAL_FORCE.md` (through a PrimeXT PR, then the gitlink bump), `plans/2026-12-28_2027-01-01/features.md` (via the product
  owner).

## Done when

Cases A-J are recorded in `evidence.md` with their log lines and checked screenshots; no profile name in any log; the self-tests and stages
pass; the smoke run is clean; the four wiring texts are identical and state the new rule; `TACTICAL_FORCE.md` has the P15da section and the
updated P15aq.3 B paragraph; the hl PR bumps `game/primext` to the final tag.
