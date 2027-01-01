# 81. P15cz.5 implementation plan (pre-approved by the human 2027-01-01: "Do it, i care about the final result")

Branches: fork `tf/p15cz5-gungame-notes` from `tf-base-489`, hl `features/p15cz5-gungame-notes` from `main`.

## Changes
- `game_shared/tf_gungame_rules.{h,cpp}`: `RollText`, `KnifeText`, `KnifeNote` (pure texts, no `kHudChannel`, see deviation).
- `server/tf_gungame_server.cpp`: `CentreLine` (humans only, engine centre print), `ShowRoll`, `ShowKnife`, `NoteKnifeEntry` (once per entry: per slot in FFA, per team in TDM; flags cleared by `BeginMap`, `OnMatchStart`, the slot's `OnDisconnect`); called from `EquipSpawn` (knife-stage spawn: knife line + entry check; gun spawn: roll line) and `Frame` (knife-stage strip: knife line; roll: one line for the last gun of a multi-kill). Log `TFGUNGAME note what=knife who=player:<slot>|team:<name>`. Test build: counters and `tf_test_gungame notes` stage, one extra check in the `default` stage.
- `client/tf_gungame_selftest.cpp`: `TestGunGameTexts`.
- `game/primext/TACTICAL_FORCE.md`: the notes.
- hl: gitlink bump, this folder.
- FGD: no new weapon. Database / env vars / existing tests: none.

## Deviation from the design
D5.1 says `UTIL_HudMessage` on channel 1. The task brief (lesson of task 79) says it does not draw in this client; the centre line goes through `ClientPrint( HUD_PRINTCENTER )` (about 2 s engine default). Colours and hold times of the design therefore do not apply.

## Tests
Client `tf_gungame_selftest` `TestGunGameTexts` (RollText normal, nullptr, empty, small buffer, no buffer; KnifeText; KnifeNote normal, nullptr, empty, small buffer). Server `tf_test_gungame notes` (multi-kill = one line of the last gun, spawn roll line, bot no line, knife entry line + one note, respawn = line without a second note, TDM teammate no second note) and `default` (no line or note).
