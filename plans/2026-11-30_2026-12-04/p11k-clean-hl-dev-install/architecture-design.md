# P11k — Remove unused Half-Life weapon, ammo and HEV assets from the dev install: architecture design

- **Task:** P11k (`plans/2026-11-30_2026-12-04/p11k-clean-hl-dev-install/`). **There is no `description.txt` yet.** The
  architect does not write it. The product-owner (or the human) creates it; the proposed content is in §12.
- **Feature ID:** proposed F11.11.
- **Depends on:** P11i (its import reads `w_357ammobox{,t}.mdl` and `640hud7.spr` from the HL install, so it must be
  merged first and the scanner must see it) and P11j (merge order only; the `give` autocomplete benefits). It is
  **`hl`-only**: no fork change and no new tag. Branch `features/p11k-clean-hl-dev-install`.
- **Status:** **ready** (design accepted by the human, 2026-11-28; OQ-K1..K4 resolved at their defaults, §11), with a
  **hard gate that still applies:** the developer builds and tests the script, but **nobody runs `--apply` on
  `D:\Games` until the human has explicitly confirmed the exact list printed by `--list` and set the confirmation token
  (`TF_CLEAN_CONFIRM`) at the time it runs** (§5). Accepting this design is not approval to move files. **Existing tests that must change: none.**
- **Requirement (the human, relayed by the coordinator, 2026-11-28):** "An earlier plan (p11a) removed Half-Life
  weapons from code; the Half-Life resources are still on the dev install. Remove the unnecessary HL models, sprites
  and sounds there (only what the mod no longer references; keep anything the engine/maps/menus still need)."
- **Author:** architect agent, 2026-11-28. Nothing was deleted, moved or changed. The list in §4 was computed
  read-only by a scanner prototype in the session scratch folder.

## 1. Goal

A repeatable script lists exactly which Half-Life weapon, ammo and HEV files in the dev install are no longer
referenced by anything. After the human confirms, it **moves** them to a quarantine folder that can be restored.
Nothing else in the install is touched.

## 2. Findings (read-only, 2026-11-28)

1. **What "the dev install at `D:\Games`" is.**
   - `D:\Games` contains only `valve\`, the Half-Life base game.
   - `scripts\run.bat` starts the engine with `-rodir "%HL_ROOT%"` (default `D:\Games`) and `-game tactical-force`,
     from `dist\x64\`. The mod's own folder `dist\x64\tactical-force\` holds only TF files and imported dev assets.
     **No HL weapon file was copied into it.**
   - So the HL weapon resources live in `D:\Games\valve\{models,sound,sprites}`, which the mod inherits as its base.
2. **`D:\Games\valve` is also the HL game itself.** It has `steam.inf` and `steam_appid.txt`, so it looks like a copy
   of a Steam install. After removal, stock Half-Life started from this folder would miss its weapons (OQ-K1). The
   mod is unaffected.
3. **It is also an import source.** `scripts\import-dev-assets.bat` reads from `%HL_ROOT%\valve`:
   - `models\w_9mmclip{,t}.mdl` (P11c, the `.45` pick-up);
   - `models\w_357ammobox{,t}.mdl` and `sprites\640hud7.spr` (P11i).
   These must stay.
4. **Maps present:** only `valve\maps\de_crossfire.bsp` and the mod's `tf_lighttest.bsp`. The HL campaign maps are
   not installed.
5. **Other places that reference assets** (all scanned):
   - fork code string literals (657 distinct paths);
   - engine hard-coded paths (`player/pl_shell%d.wav`, `weapons/ric%d.wav`, `weapons/explode%d.wav`,
     `weapons/sshell%d.wav`, `sprites/{muzzleflash1-3,richo1,shellchrome,dot,laserbeam,animglow01}.spr`,
     `models/player.mdl`);
   - every BSP entity lump;
   - `sprites/hud.txt` and the TF `sprites/weapon_*.txt`;
   - `sound/sentences.txt`;
   - the event-5004 sounds baked into every model that stays (kept NPC models still play `weapons/electro4.wav`,
     `bullet_hit1/2.wav`, ...);
   - each kept model's `T.mdl` companion.
6. **Scope chosen (from "only what the mod no longer references"):** only the asset families of the removed
   features. These are the 14 HL player weapons and their ammo (P11a) and the HEV suit and battery (P11b):
   - `models/{v_,p_}*.mdl`;
   - the HL weapon, ammo and HEV `w_*.mdl` (+ their `T` files), and `crossbow_bolt.mdl`;
   - the weapon and pick-up sounds in `sound/weapons/` and `sound/items/`;
   - the HL `sprites/weapon_*.txt` HUD lists.

   **Not** in scope:
   - NPC, world, effect and menu assets, even when unreferenced today (they belong to entities that still exist in
     the code and to HL maps);
   - the shared HUD sheets (`640hud*.spr`, `320hud*.spr`: `hud.txt` uses them);
   - generic effect sprites (`hotglow`, `streak`, `xbeam1`, ...: maps use them through `env_sprite`);
   - `sound/fvox` (OQ-K2);
   - `valve/events/*.sc` (not models, sprites or sounds; a few hundred bytes).

## 3. Design

### 3.1 Scanner: `scripts/assets/hl_unused_assets.py` (new, `hl`)

Python 3, standard library only. It is run as `"%PYTHON%" -I`, as `build-maps.bat` runs Python. It is pure and
read-only, except in `--apply` / `--restore` mode.

```
hl_unused_assets.py --hl-root <dir> --tf-dir <dist\x64\tactical-force> --fork <game\primext>
                    --import-script <scripts\import-dev-assets.bat> --rules <scripts\assets\hl-asset-scope.txt>
                    (--list | --apply --manifest <file> --quarantine <dir> | --restore <manifest>)
```

Functions (each unit-tested, §7):

| Function | Does |
|---|---|
| `load_scope( rules_path ) -> Scope` | reads the committed scope file: candidate patterns (globs relative to `valve\`) and explicit **always-keep** names |
| `candidates( hl_root, scope ) -> set[str]` | files under `valve\` that match the scope; lower-case `/` paths |
| `code_refs( fork_dir ) -> Refs` | string literals ending `.mdl` / `.wav` / `.spr` in `server`, `client`, `game_shared`. `%d` / `%i` become `[0-9]+` patterns. **Bare `%s` wildcards** (`sprites/%s.spr`, `%s/%s%i%i.mdl`) are **ignored**: they are resolved through `.txt` files and sequence groups, which are scanned separately. Without this rule every model would match, which is the false positive the prototype hit |
| `engine_refs() -> Refs` | the fixed list of §2.5 (FWGS hard-codes; not scanned, because the engine is a submodule we never change) |
| `bsp_refs( paths ) -> Refs` | entity-lump values ending `.mdl` / `.spr` / `.wav` (a leading `*` / `!` is removed; `sound/` is prefixed to waves) |
| `sprite_list_refs( txt_paths ) -> Refs` | third column of `hud.txt` and the TF `weapon_*.txt` → `sprites/<name>.spr` |
| `sentence_refs( sentences_txt ) -> Refs` | `folder/word` → `sound/<folder>/<word>.wav` |
| `model_event_refs( mdl_paths ) -> Refs` | event-5004 sound options and `.mdl` / `.spr` options of **kept** models; iterated until stable, because a model kept by a reference keeps its own events |
| `import_sources( import_script ) -> Refs` | every `%HL_ROOT%\valve\...` and `%AMMO%\...` source in the `:row` calls |
| `t_companions( keep ) -> Refs` | `<x>t.mdl` stays when `<x>.mdl` stays |
| `classify( cand, refs ) -> (remove, keep_with_reason)` | the result, sorted |
| `apply( remove, hl_root, quarantine, manifest )` | **moves** each file to `<quarantine>\valve\<same relative path>` and writes the manifest (relative path, size, SHA-256 before the move) |
| `restore( manifest )` | moves every listed file back, after checking its SHA-256; refuses to overwrite a different existing file |

### 3.2 Wrapper: `scripts\clean-hl-dev-install.bat [--list | --apply | --restore <manifest>]` (new)

- The default is **`--list`**. It prints the remove list with sizes, then the kept candidates with the reason for each,
  and finally a summary line: `N files, B bytes would be moved`. It changes nothing.
- `--apply`:
  - it refuses unless the env var `TF_CLEAN_CONFIRM` equals the **SHA-256 of the `--list` output** printed at the end
    of that output (`confirm token: <hash>`). The human sets it only after reading the list. Any change in the install
    or in the code changes the token, so a stale confirmation cannot run;
  - it then moves the files and writes `<quarantine>\manifest-<yyyymmdd-hhmmss>.txt`.
- `--restore <manifest>`: puts everything back.
- It reads the existing `HL_ROOT` (default `D:\Games`) and `PYTHON` (as `build-maps.bat`), plus the new
  `TF_HL_QUARANTINE_DIR` (§6).
- Exit codes: 0 OK; 1 usage; 5 Python or `HL_ROOT` missing; 8 `--apply` without a valid confirm token; 9 a move or
  restore failed (the files already moved stay listed in the manifest, so `--restore` still works).
- It **never deletes**. Emptying the quarantine is a manual step for the human.

### 3.3 Scope file: `scripts/assets/hl-asset-scope.txt` (new, committed: names only, no content)

```
# candidates (globs under valve\)
models/v_*.mdl
models/p_*.mdl
models/w_{357,357ammo,357ammobox,9mmar,9mmarclip,9mmclip,9mmhandgun,argrenade,chainammo,crossbow,crossbow_clip,crowbar,
         egon,gauss,gaussammo,grenade,hgun,rpg,rpgammo,satchel,shotbox,shotgun,shotshell,sqknest,squeak,suit,battery}{,t}.mdl
models/crossbow_bolt.mdl
sound/weapons/*.wav
sound/items/{9mmclip*,ammopickup*,clipinsert1,cliprelease1,guncock1,gunpickup*}.wav
sprites/weapon_*.txt
# always keep (even if unreferenced)
keep sprites/weapon_question.txt      # cycler_weapon / weapon_question HUD list (kept dev entity, P11a)
keep models/w_weaponbox.mdl           # P11d fallback box model
```

The developer expands the brace lists into one line each, because the scanner supports only `*` globs.

### 3.4 Where it is wired

- It is **not** called from `build-game.bat` or `run.bat`. It is a one-off maintenance tool that the human starts.
- README: a "Dev install clean-up" section with the three commands and the gate.

## 4. The exact list (computed read-only on 2026-11-28 against `D:\Games\valve`, the fork at `tf-base-16` and the P11i import rows)

**133 files, 3 283 114 bytes (about 3.1 MiB).** All paths are under `D:\Games\valve\`. The developer's `--list` output
must match this list, apart from changes made since (if it differs, they report the difference).

- **`models\` (77):**
  - `crossbow_bolt.mdl`;
  - `p_357`, `p_9mmar`, `p_9mmhandgun`, `p_crossbow`, `p_crowbar`, `p_egon`, `p_gauss`, `p_glock`, `p_grenade`,
    `p_hgun`, `p_rpg`, `p_satchel`, `p_satchel_radio`, `p_shotgun`, `p_squeak`, `p_tripmine`;
  - `v_357`, `v_9mmar`, `v_9mmhandgun`, `v_chub`, `v_crossbow`, `v_crowbar`, `v_egon`, `v_gauss`, `v_grenade`,
    `v_hgun`, `v_rpg`, `v_satchel`, `v_satchel_radio`, `v_shotgun`, `v_squeak`;
  - `w_357`, `w_357t`, `w_357ammo`, `w_357ammot`;
  - `w_9mmar`, `w_9mmart`, `w_9mmarclip`, `w_9mmarclipt`, `w_9mmhandgun`, `w_9mmhandgunt`;
  - `w_argrenade`, `w_argrenadet`, `w_battery`, `w_batteryt`, `w_chainammo`, `w_chainammot`;
  - `w_crossbow`, `w_crossbowt`, `w_crossbow_clip`, `w_crowbar`, `w_crowbart`;
  - `w_egon`, `w_egont`, `w_gauss`, `w_gausst`, `w_gaussammo`, `w_gaussammot`, `w_hgun`, `w_hgunt`;
  - `w_rpg`, `w_rpgt`, `w_rpgammo`, `w_rpgammot`, `w_satchel`, `w_satchelt`;
  - `w_shotbox`, `w_shotboxt`, `w_shotgun`, `w_shotgunt`, `w_shotshell`, `w_shotshellt`;
  - `w_sqknest`, `w_sqknestt`, `w_suit`, `w_suitt`

  (all `.mdl`).
- **`sound\items\` (9):** `9mmclip2`, `ammopickup1`, `ammopickup2`, `clipinsert1`, `cliprelease1`, `guncock1`,
  `gunpickup1`, `gunpickup3`, `gunpickup4` (all `.wav`).
- **`sound\weapons\` (33):**
  - `357_reload1`, `cbar_hit1`, `cbar_hit2`, `cbar_hitbod1`, `cbar_hitbod2`, `cbar_hitbod3`, `dbarrel1`, `dryfire1`;
  - `egon_off1`, `egon_run3`, `egon_windup2`, `electro5`, `electro6`;
  - `g_bounce1`, `g_bounce2`, `g_bounce4`, `g_bounce5`, `gauss2`, `glauncher2`, `gren_cock1`, `pl_gun3`;
  - `reload1`, `reload2`, `reload3`, `rocketfire1`, `scock1`;
  - `xbow_fire1`, `xbow_fly1`, `xbow_hit1`, `xbow_hit2`, `xbow_hitbod1`, `xbow_hitbod2`, `xbow_reload1`

  (all `.wav`).
- **`sprites\` (14):** `weapon_357`, `weapon_9mmar`, `weapon_9mmhandgun`, `weapon_crossbow`, `weapon_crowbar`,
  `weapon_egon`, `weapon_gauss`, `weapon_handgrenade`, `weapon_hornetgun`, `weapon_rpg`, `weapon_satchel`,
  `weapon_shotgun`, `weapon_snark`, `weapon_tripmine` (all `.txt`).

**Candidates that stay, with the reason** (the scanner prints these):

| Files | Reason |
|---|---|
| `v_tripmine.mdl` | `monster_tripmine` (code) |
| `w_squeak{,t}.mdl` | `monster_snark` (code) |
| `w_grenade{,t}.mdl` | `CGrenade` (code) |
| `w_weaponbox.mdl` | always keep (P11d) |
| `w_9mmclip{,t}.mdl` | import source for P11c |
| `w_357ammobox{,t}.mdl` | import source for P11i |
| `sound\items\9mmclip1`, `gunpickup2` | code (ammo pick-up and weapon pick-up) |
| `sound\weapons\357_cock1` | code (the base `EmptySound()` default) |
| `357_shot1/2`, `pl_gun1/2`, `hks1-3`, `sbarrel1`, `glauncher`, `electro4`, `mine_*`, `rocket1`, `mortar*`, `debris*`, `grenade_hit*`, `g_bounce3`, `cbar_miss1`, `bullet_hit*`, `ric*` | code (NPCs, tanks, tripmine, rocket, impacts) and kept NPC models' events |
| `explode3-5`, `sshell1-3` | engine hard-coded |
| `sprites\weapon_question.txt` | always keep (dev entity) |

The `give <Tab>` autocomplete then lists only `weapon_hkusp`, `weapon_coltpython` and `weapon_question` (P11j §2.3).

## 5. The human gate (mandatory)

1. The developer merges the script. Its tests run against **fixture folders in a temp directory**, never against
   `D:\Games`.
2. The developer runs `scripts\clean-hl-dev-install.bat --list` and attaches the output to the PR (`evidence/`).
3. **The human reads the list and explicitly confirms** in the conversation, for example "apply the P11k list". An
   agent message is not consent.
4. Only then does anyone set `TF_CLEAN_CONFIRM=<token from the list>` and run `--apply`. The files are moved, not
   deleted.
5. Then the smoke runs (§7.2). If anything is wrong: `--restore <manifest>`.
6. Emptying the quarantine folder is the human's own decision, made by hand. No agent deletes it.

## 6. Database / API / environment changes

- **Database changes:** none. **API changes:** none. **Cvars:** none.

| Env var | Purpose | Required | Default | Example | Bound / validated |
|---|---|---|---|---|---|
| `HL_ROOT` (existing) | the HL install to clean | optional | `D:\Games` | `D:\Games` | `valve\liblist.gam` must exist, else exit 5 |
| `PYTHON` (existing, as in `build-maps.bat`) | the interpreter | optional | `%LOCALAPPDATA%\Programs\Python\Python314\python.exe` | — | must exist, else exit 5 |
| `TF_HL_QUARANTINE_DIR` (new) | where moved files go | optional | `%ROOT%\.tools\hl-quarantine` (git-ignored; same drive as `D:\Games`, so a move is a rename) | `D:\backup\hl-quarantine` | it is created; it must not be inside `HL_ROOT` (the engine would see a game folder), else exit 1 |
| `TF_CLEAN_CONFIRM` (new) | the human's confirmation token for `--apply` | required for `--apply` only | none | the 64-hex token printed by `--list` | must equal the fresh `--list` hash, else exit 8 |

None is a secret. The token is a hash of a public file list.

## 7. Tests to define

**Existing tests that must change: none.**

### 7.1 `scripts/assets/tests/test_hl_unused_assets.py` (new; `unittest`, the same layout as `scripts/maps/tests`, with `_path.py`)

All tests build a disposable fake install under `tempfile.TemporaryDirectory()`: small `IDST` model headers with
chosen events, a BSP with a chosen entity lump (as `test_bspcheck.build_bsp`), `hud.txt`, `sentences.txt`, a fake fork
tree and a fake import script.

| Test | Cases |
|---|---|
| `load_scope` | globs and `keep` lines parsed; comments and blank lines ignored; an unknown directive → `ValueError` |
| `candidates` | matching files only; case-insensitive; files outside the scope never listed |
| `code_refs` | a plain literal; `%d` pattern matches `ric3.wav` but not `ricX.wav`; `sprites/%s.spr` and `%s/%s%i%i.mdl` ignored (regression of the prototype's false positive) |
| `bsp_refs` | `model`, `noise` and `message` values; `*` / `!` prefixes; `sound/` added to waves; a truncated lump → `ValueError` |
| `sprite_list_refs` | `hud.txt` third column; comment lines skipped; the count line skipped |
| `sentence_refs` | a default `vox/` folder; an explicit `hgrunt/` folder; `(p110)`-style modifiers removed |
| `model_event_refs` | 5004 options collected; other events ignored; a non-`IDST` file ignored; a kept model's events keep a candidate wave; a removed model's events do not |
| `import_sources` | `%HL_ROOT%\valve\...` and `%AMMO%\...` rows found; CS rows ignored |
| `t_companions` | `w_xt.mdl` kept with `w_x.mdl`; removed with it otherwise |
| `classify` | removal vs keep with reasons; `keep` lines win |
| `apply` / `restore` | files moved with the same relative paths; manifest hashes; restore puts back byte-identical files; restore refuses when a different file exists at the target (`FileExistsError`); `apply` refuses a quarantine inside `hl_root` (`ValueError`) |
| confirm token | the same input gives the same token; one file more changes it |

### 7.2 Evidence (in `evidence/`)

| ID | Run | Pass condition |
|---|---|---|
| E1 | `"%PYTHON%" -I -m unittest discover scripts\assets\tests` | all pass |
| E2 | `clean-hl-dev-install.bat --list` (read-only) | the list equals §4, or the differences are explained; a listing and hashes of `D:\Games\valve` taken before and after are identical |
| E3 | `--apply` without, and with a wrong, `TF_CLEAN_CONFIRM` | exit 8; nothing moved |
| — | **human gate (§5)** | an explicit confirmation from the human is recorded in the PR |
| E4 | `--apply` with the token | 133 files moved; manifest written; `--list` then prints 0 |
| E5 | `scripts\import-dev-assets.bat x64` | still 28 of 28 (its HL sources are intact) |
| E6 | SP de_crossfire and `tf_lighttest`; listen server + second client; `developer 2` | no `Host_Error`; no "can't load" / missing-file line for any moved file (grep of the engine log for every manifest path); USP and Colt work; `give <Tab>` lists 3 items |
| E7 | `--restore <manifest>`, then `--list` | 133 files back with their original hashes; the list is the same as before |
| E8 | `--apply` again (final state) | as E4 |

## 8. Risks

- **R1:** a map installed later (for example the HL campaign) uses one of these models or sounds. The engine logs a
  missing file and, for a model, the entity shows the error model; it is not fatal. The fix is `--restore`, or a
  fresh `--list` before playing those maps (the scanner reads every BSP present).
- **R2:** an asset is referenced in a way the scanner cannot see: a path built at run time other than the `%d` forms,
  or a CVAR value. Mitigation: the scope is limited to removed-weapon families; E6 greps the log for every moved
  path; the move can be reversed.
- **R3:** Steam "verify integrity" (if this is a Steam copy) puts the files back. That is harmless: the next `--list`
  shows them again.

## 9. Extensibility

When a future task removes more HL features, it adds lines to the scope file. The references are always recomputed,
so the scope file never needs a "keep because the code uses it" entry.

## 10. Done when

- The `hl` PR is merged with the script, the scope file, the tests and the README section.
- E1-E3 pass; **the human has confirmed the list**; E4-E8 pass with logs.
- Nothing was deleted by an agent. The engine is untouched and no Valve content is committed (the list holds names
  only).

## 11. Open questions (all resolved 2026-11-28: the human accepted every default; the `--apply` gate in §5 is unaffected)

- **OQ-K1 — Is `D:\Games\valve` also used to play stock Half-Life?** **Resolved (2026-11-28): default accepted.** Default: no, it is the mod's base only. If it is,
  the alternative is to make a separate copy for the mod (`HL_ROOT` pointing at it) and clean only the copy.
- **OQ-K2 — `sound\fvox` (HEV voice, 3.4 MiB):** **Resolved (2026-11-28): default accepted.** Default: kept. Sentences in `sentences.txt` refer to it, and map
  triggers can still play them. The alternative is to add it to the scope file.
- **OQ-K3 — Move or delete:** **Resolved (2026-11-28): default accepted.** Default: move to the quarantine, with a manifest and a restore. The human empties the
  quarantine by hand when satisfied. The alternative is a direct delete, which is not recommended.
- **OQ-K4 — Scope beyond weapons:** **Resolved (2026-11-28): default accepted.** Default: only weapon, ammo and HEV families (§2.6). The alternative is a wider
  "anything unreferenced" sweep. That is not recommended: NPC and map assets would go, and they are needed as soon as
  an HL map is installed.

## 12. Proposed `description.txt` (for the product-owner / human to create)

Title: P11k — Clean Half-Life weapon assets out of the dev install.
User story: as the developer of Tactical Force, I want the Half-Life weapon, ammo and HEV files that the mod no longer
uses removed from my install, so that only the mod's own weapons appear (for example in `give` autocompletion), and
so that I can undo it if needed.
Acceptance criteria:
1. A script lists, without changing anything, every Half-Life weapon, ammo and HEV model, sound and HUD list that
   nothing references any more (code, engine, maps, HUD, sentences, model sound events, the import script), with sizes,
   and the kept candidates with reasons.
2. Files are moved only after the human has confirmed that exact list. They go to a quarantine folder with a manifest,
   and a restore puts them back exactly.
3. Nothing outside the listed files is touched. No agent deletes anything.
4. After the clean-up, SP and a listen server run with no errors and no missing-file messages for moved files, and
   the dev-asset import still works.
