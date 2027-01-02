# Architecture design - 111. P15df.3 The Dragunov (SVD) without a built-in scope, with the three optics

- **Task:** 111, P15df.3 (feature F92 when the product-owner adds it). Source: `ar10-16x-scope-p15df/requirement.md`, decision D6 (human
  2027-01-02, relayed by the coordinator) and D5 (the same video evidence). No `description.txt` yet (product-owner-owned; not written here).
- **Depends on:** 110 (the AR-10 pattern: `kZoomTierMounts`, the three optics on a semi-automatic marksman rifle, the evidence clips).
- **Inputs still missing (BLOCKED on the designer):** the Dragunov's new v_ and p_ models (scope and sleeves removed, the named 11-animation set
  completed), the `scope_mount` bone transform in both, the new p_ bounds, whether the v_ carries a `viewmodel` keyvalues block, and the list of
  the sounds its sequences play. The coordinator passes them on; the starting fit rows below are then computed from them.
- **Code read (PrimeXT `tf-base-516`):** `game_shared/weapons/dragunov.{h,cpp}` (`CDragunovWeaponContext : CScopedWeaponContext`, Semi only,
  `DRAGUNOV_ZOOM_FOV` 40, 4.7 kg "SVD 4.3 kg with PSO-1 + 10 rounds", `DRAGUNOV_UNSCOPED_ADD` 0.025, sustained 65 / 5 / 1.5), `tf_scope.cpp` (the
  Dragunov row: FOV 40, no resume, `zoomSelectsTier` true, reticle `scope_dragunov.spr`), `server/weapons/weapon_dragunov.cpp`, the rule tables that
  name `weapon_dragunov` (as_ ban, magazines, bot class, armour ratio G3SG1 1.65, NPC spec), `content/tactical-force/data/weapons/weapon_dragunov.json`,
  `scripts/import-dev-assets.bat` (`call :skin dragunov`, the Dragunov block with its zoom click and `scope_g3sg1.spr`).
- **Repos:** PrimeXT `tf/p15df3-dragunov-bare` from the latest `tf-base-N` after task 110; hl `features/p15df3-dragunov-bare`.

## Goal

The designer's new Dragunov models in the game; the Dragunov is bare by default and takes the ACOG, the 8x and the 16x: the eleventh scope gun,
and the last built-in scope of a real weapon is gone.

## Design (the AR-10 change of task 110, applied to the Dragunov)

1. **`tf_scope`:** the Dragunov row leaves `kScopes`; `WEAPON_DRAGUNOV` joins `kZoomTierMounts` (the zoom picks today's scoped / unscoped tier
   with any optic, Q3); it does **not** join `kBoltActionMounts` (semi-automatic, `kSemiOnly`: it keeps the zoom while firing, at either 16x
   level). **`kScopes` then holds only the test-build meter row:** in the real build it would be an empty array, which C++ forbids, so the table
   becomes `#ifdef TF_DEV_TESTS` only and `GetScope` / `Count` / `At` work on a (pointer, count) pair that is (nullptr, 0) in the real build;
   `GetScope` of every real weapon is then null and `ScopeFor` is the item row. The `ScopeDef` / `GetScope` API stays (the meter and any future gun
   with a fixed scope use it).
2. **`tf_weapon_attach`:** three `weapon_dragunov` rows: **33** support rows (11 guns x 3); the pool **33**; Default / ACOG / 8x / 16x a quarter
   each; "New weapon: Dragunov (16x)".
3. **`dragunov.{h,cpp}`:** stays `CScopedWeaponContext`; the shot mode through `AccuracyModeFor( WEAPON_DRAGUNOV, ScopeItem(), false, zoomed )`;
   `DRAGUNOV_ZOOM_FOV` removed; `DRAGUNOV_WEIGHT_KG` **4.1** (Q2 default: 4.7 - 0.6, the 16x being the long-range optic that replaces the PSO-1; the
   real PSO-1 weighs about 0.6 kg, so this also matches the rifle); the fallback lengths from the new model's frame counts; `weapon_dragunov.cpp`
   drops its own-row zoom sound precache and precaches whatever new sounds the designer's sequences play (the AR-10 pattern).
4. **Data file (hl) `weapon_dragunov.json`:** `mounts.scope.acog|8x|16x` (starting rows computed from the designer's `scope_mount` transform and
   the model's scale, the task 110 table method: the 16x at true size, scale = (model u/cm) / 0.394; the ACOG (model u/cm) / 0.342; the 8x view
   (model u/cm) / 0.751, player (model u/cm) / 0.406), the `ground` and `backWeapon` rows re-tuned for the new p_ bounds; all judged on screenshots.
5. **Import:** `call :skin dragunov` already installs the models; new sound rows only if the designer's sequences play new files (a pinned block
   like task 110's). The PSO-1 reticle (`scope_dragunov.spr`) and its click stay installed (no row uses them; a PSO-style optic would need a fourth
   item code, which the 2-bit field does not have: noted in `TACTICAL_FORCE.md`).
6. **`TestInstalledViewModelProfiles`:** pins the Dragunov only if the designer's v_ carries a `viewmodel` block (he says which).
7. **Unchanged:** sniper / marksman rules (Q1 default), the sustained row 65 / 5 / 1.5, old profiles load bare (Q5 default), NPC spec row (NPCs carry
   no attachment; the NPC Dragunov is drawn bare).
8. **Documents:** `TACTICAL_FORCE.md` (the Dragunov section, the speed tables), `CLAUDE.md` and the agent wiring blocks (11 guns; "the AR-10 and
   the Dragunov keep theirs" fully gone; every real scope is an attachment), as a patch applied after the human's go-ahead.

## Database changes

None.

## API changes

None.

## Environment variables

None new, unless the designer's sounds come from a new download (then one `TF_DRAGUNOV_SOUND_DIR`, documented as `TF_AR10T_SOUND_DIR` in task 110).

## Tests to define

As task 110 with the Dragunov: `scope_selftest.cpp` (`GetScope( DRAGUNOV )` null, `IsZoomTierMount` true, `ResumesAfterShot` false, the
harness: bare right button nothing; + 16x 40 / 20 / off, a shot keeps the zoom; `GetScope` null for every real weapon id in the real build
table), `tf_weapon_attach_selftest.cpp` (33 rows, `ItemsFor`, the pool 33, weights 4.1 / 4.7 / 4.55 / 4.4 and the zoomed speeds, installed
`scope_mount`, mount rows), `tf_accuracy_selftest.cpp` (the Dragunov's mode per item), `TestMigratedModelsComplete`, the view-model profile pin
if any.

### Existing tests that must change (BLOCKED - awaiting human confirmation)

Every self-test that reads `GetScope( WEAPON_DRAGUNOV )`, `DRAGUNOV_ZOOM_FOV` or `DRAGUNOV_WEIGHT_KG` 4.7 (the developer lists the exact lines
with the same grep as task 110: `scope_selftest.cpp`, `crosshair_selftest.cpp` scoped list, `tf_weapons_selftest.cpp`, `tf_weapon_attach_selftest.cpp`,
`tf_player_anim_selftest.cpp`, `tf_trigger_selftest.cpp`), and the counts 30 -> 33 of task 110's tests.

## Files to create/change

PrimeXT: `game_shared/weapons/dragunov.{h,cpp}`, `tf_scope.{h,cpp}`, `tf_weapon_attach.cpp`, `server/weapons/weapon_dragunov.cpp`, the tests,
`TACTICAL_FORCE.md`. hl: `content/tactical-force/data/weapons/weapon_dragunov.json`, `scripts/import-dev-assets.bat` (if new sounds),
`CLAUDE.md` / agent files (patch), the plans, the gitlink.

## Contract

```cpp
// tf_scope.h (real build: no real weapon has a scope row)
const ScopeDef *GetScope( int weaponId );	// the test-build meter only; nullptr for every real weapon
// dragunov.h
#define DRAGUNOV_WEIGHT_KG	4.1f	// P15df.3: no built-in scope
```

## Evidence

The task 110 list with the Dragunov, including the same video clips in `.tools\clips\p15df3\`: first person (`draw_initial`, shoot, `reload`,
`reload_empty`, with sound), bare not zooming, each optic (the 16x 40 / 20 / off), the p_ on the back and on the floor.

## Open questions (recommended defaults; the human has NOT confirmed them)

- **Q1 Does the bare Dragunov stay a sniper / marksman rifle for every rule?** Default: **yes** (magazine kind, as_ ban, Ghost ban, bot class,
  sustained row, armour ratio). Reason: the Scout and AR-10 precedent.
- **Q2 Its weight without the scope.** Default: **4.1 kg** (4.7 - 0.6), so with the 16x it weighs today's 4.7 kg. Reason: the precedent; the real
  PSO-1 is about 0.6 kg.
- **Q3 Accuracy through an optic.** Default: **the zoom picks today's scoped / unscoped tier with any optic, at either 16x level**; bare = today's
  unzoomed Dragunov. Reason: today's numbers kept, the AR-10 rule.
- **Q4 (new) The PSO-1 look.** Default: **none now**; the Dragunov uses the three optics. A PSO-1 optic would be a fourth item and needs a wider
  network field (the 2-bit item code is full after the 16x). Reason: the human asked for the three optics only.
- Old profiles with the Dragunov load bare (Q5 of task 110).

## Done when

The designer's models and transform received; self-tests pass; x64 real and test builds clean; fits, ground and back judged on screenshots; the
clips recorded; SP and MP runs; a real-build smoke clean; the documents patch ready.
