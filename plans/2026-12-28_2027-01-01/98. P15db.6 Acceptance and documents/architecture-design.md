# Architecture design - 98. P15db.6 Acceptance and documents

- **Task:** 98, P15db.6, feature **F79**. Every decision V1-V20, V-TEST and the readings R1-R8 of `weapon-variants-p15db/goal.md`.
- **Depends on:** 93, 94, 95, 96, 97 merged (PrimeXT tags in order; the hl gitlink at the last one).
- **Repos:** hl (`CLAUDE.md`, `.claude/agents/{product-owner,architect,developer}.md` wiring blocks, `plans/.../features.md`, the evidence
  folder) and PrimeXT (`TACTICAL_FORCE.md`; a final gitlink bump).

## Goal

Show weapon variants and the ACOG working end to end in single-player and multiplayer on the merged source, and write the rules down so later
work keeps them.

## Design overview

No new behaviour (out of scope beyond F74-F78). The task is a short acceptance run over the merged build plus documents. Every run: test build
(`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900 with no mouse capture, **`TF_LOADOUT_DIR` set to a
different scratch folder per game instance** (the human's `%APPDATA%\TacticalForce\loadouts.json` is never read or written), a worktree with
its own dist (never `dist\x64`), one short run per case, no repeat batches (a run where an instance cannot reach the server is recorded and
repeated once).

## Database changes

None.

## API changes

None.

## Environment variables

None new (`TF_LOADOUT_DIR`, `TF_EXPECT_KIND`, `TF_WINDOW_SIZE`, `TF_SKINS_DIR` exist).

## Contract: the acceptance matrix (evidence folder `plans/2026-12-28_2027-01-01/98. P15db.6 Acceptance and documents/evidence/`)

| AC | Case | How (hooks, stages, logs) | SP | MP |
|---|---|---|---|---|
| AC1 | the three pages, a refused name, Create greyed (AK-47), rows with the variant name and no attachment text | `tf_dev_loadoutmenu variants / variant-*` (task 95), screenshots | yes (pre-join screen) | the in-game read-only screen and the P15da Change preview |
| AC2 | the six guns: first person idle and reload, third person right side and behind-right, back (five Primaries), floor, a plain gun beside | `tf_test_give <n> <class> acog`, the task 96 camera placements, screenshots | first person | third person, back, floor through a second instance |
| AC3 | another player's ACOG in hand and on the back; the note "<name> changed loadout: M4A1 (Long range), TMP" to a teammate and nothing to an enemy; a dropped ACOG gun picked up by the other player; kill cam; first-person spectator | listen server + 2 instances (teammate, enemy), `tf_test_loadout <n> attach-note`, `attach-drop`, `tf_test_attach killcam / spectate` | - | yes |
| AC4 | the zoom overlay next to the AUG A3's, zoom out on reload; the maxspeed with the ACOG (log `TFSPEED` or `tf_test_attach weight`) | `tf_test_attach zoom`, `weight` | yes | yes |
| AC5 | an ACOG Primary and an ACOG TMP; dropping the Primary selects the TMP; save and load keep both | `tf_test_loadout <n> attach-equip`, `attach-drop`, `attach-save` | yes | - |
| AC6 | bot match with pool draws (log + screenshot of a bot's ACOG gun); a Gun game match with an ACOG roll and its centre line; the kept-gun respawn | `tf_test_attach pool / botdraw / gungame-draw / gungame-keep`; about 3 rounds | - | yes (`gungame-keep`: pass, or recorded "pending P15dc" when P15dc.1 is not merged) |
| AC7 | a loadout without attachments sent as before; a hand-made ACOG AK-47 refused; the old-server refusal; the old-client path | `attach-oldclient`, `attach-refuse`; one connect of the new client (ACOG loadout) to a server built from `tf-base-497` in a scratch dist (refused with the reason); the logged wire of a Default loadout compared with the `tf-base-497` client's | - | yes |
| AC8 | every self-test of 93-97 | `tf_loadout_selftest`, `tf_attach_selftest`, `tf_chat_selftest`, `scope_selftest`, the full existing set | yes | - |
| AC9 | one real-build smoke | `scripts\build-game.bat x64`, `scripts\smoke-map.bat` (logcheck `--quiet` clean) on the final merged source | yes | listen server |

The final report lists every changed existing self-test: the four version-6 checks of `client/tf_loadout_selftest.cpp` (task 93; lines
167-168, 835, 858, 1424 on `7e057c53`), and any other change a task reported (none is designed).

## Documents (AC10)

- **`CLAUDE.md` and the "Project wiring - hl" block of `.claude/agents/product-owner.md`, `architect.md`, `developer.md`** (the three blocks
  kept identical; `CLAUDE.md` Conventions in sync) get:
  - a **weapon-variants bullet**: variants per weapon shared by all profiles (`variants` in `loadouts.json`, format 1, names 1-24 printable
    ASCII without `"` or `\`, no leading / trailing space, unique per weapon in any case, "Default" reserved, at most 10 per weapon); the
    Variants page (every Primary / Secondary gun card; Default + Equip; Rename / Delete; Create) and the Create page (slot column Scope, the
    scope list None / ACOG, the name field); no attachment text on cards or rows; wire v6 only when an attachment is set (`<attach>` field, 2
    characters) and the names through `tf_loadout_names` keyed by the wire; a name-only difference is not a different P15da profile; the ACOG on
    the MP5, MP7, TMP, Galil, M4A1 and SG 552 drawn on v_ and p_ at run time on the `scope_mount` bone (hand, back, floor, kill cam,
    spectators); the AUG A3's zoom row (`tf_scope::ScopeFor`), 0.45 kg in hand, 0 points for now; the per-map pool (one ACOG variant per gun,
    Default or pool variant at equal chance) for bots and Gun game ("New weapon: M4A1 (ACOG)"); the teammates' note "M4A1 (Long range)"; a
    dropped gun keeps its ACOG, not the name; SP and MP alike (bots, Gun game and the note MP only by nature); logs `TFATTACH`, `TFVARIANT`.
  - a rule **"New gun -> its attachment row (P15db)"**: a new gun that should take an attachment adds its `tf_weapon_attach` support row, a
    `scope_mount` bone in its v_ and p_ models and a `mounts` fit row in its weapon data file (`TestAttachTable`, `TestAttachModelsInstalled`,
    `TestAttachMountRows` fail without them); a new attachment adds its item row (slot, wire code, token, cost named by the human, weight, models
    installed by `import-dev-assets.bat`, the zoom link in `tf_weapon_attach_ids` when it zooms) and joins the pool automatically.
- **`game/primext/TACTICAL_FORCE.md`** gets a section **"Weapon variants and the ACOG (P15db)"**: the table, wire v6 and its refusals, the
  names carrier and table, the file keys and the repair rules, the pages and hooks, the network carriers (`entity_state_player_t.iuser4`,
  clientdata `vuser2.z`, `weapon_data_t.m_fAimedDamage`, the floor tag bits 6-7, the kill cam weapon byte bits 6-7), the draw kinds and the
  fit rows with their `tf_dev_attach_*` tools, the zoom (the AUG A3 row by construction; spectators as the AUG A3), the weight, the pool and the
  draw, the logs, the self-tests and stages, and the iron-sight clashes reported by task 96 (if any) as an open item.
- **`plans/2026-12-28_2027-01-01/features.md`** section P15db marked done with the evidence folder; readings R1-R8 marked "accepted with
  their defaults (human 2027-01-02: run to the end)".
- `weapon-variants-p15db/proposal.md` keeps its status "superseded by goal.md and the task designs".

## Tests to define

### Existing tests that must change

None in this task (the V-TEST changes belong to task 93 and are only listed here).

No new tests: the task runs the self-tests and stages of tasks 93-97.

## Files to create / change

- hl: `CLAUDE.md`, `.claude/agents/product-owner.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md`,
  `plans/2026-12-28_2027-01-01/features.md`, `plans/.../98. P15db.6 Acceptance and documents/evidence.md` and `evidence/` (screenshots
  small; large ones stay out of git per the "never commit large screenshots" rule: linked from `.tools`), the gitlink bump.
- PrimeXT: `TACTICAL_FORCE.md`.

## Done when

Every row of the matrix has its evidence (or the recorded "pending P15dc" for the kept-gun respawn); every self-test passes; the real-build
smoke is clean; the documents are written and the three wiring blocks are identical; the PRs are merged and tagged.
