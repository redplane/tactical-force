# Architecture design - 109. P15df.1 The 16x scope with two zoom levels on the nine scope guns

- **Task:** 109, P15df.1 (feature F90 when the product-owner adds it). Source: `ar10-16x-scope-p15df/requirement.md` (decisions D1, D2, D4 of
  the human, 2027-01-02). No `description.txt` yet (product-owner-owned; not written here).
- **Depends on:** none (P15de.1 and P15de.2 merged: PrimeXT `tf-base-516`, hl `main` 62adcd8).
- **Followed by:** 110 (the AR-10, the tenth scope gun) and 111 (the Dragunov, the eleventh).
- **Code read (PrimeXT `tf-base-516`, eb7cd5f9):** `game_shared/weapons/tf_weapon_attach.{h,cpp}` (2 items, 18 support rows, `kMaxItemCode` 3),
  `tf_attach_net.{h,cpp}` (2 bits per place: `iuser4` 4 bits for hand + back, the ground tag bits 6-7, the kill cam byte bits 6-7,
  `m_fAimedDamage` 6 bits), `tf_scope.{h,cpp}` (`kScopes`, `kItemScopes`, `kBoltActionMounts`, `ToggleFov`, `TierFollowsZoom`,
  `ResumesAfterShot`), `tf_scoped_weapon.{h,cpp}` (`tf_scope_zoom::Toggle`, the resume in `iuser3`), `tf_gun_weapon.{h,cpp}` (the mount path
  `MountedScopeSecondary`), `tf_variant_pool.cpp` (one variant per support row, `Draw` = roll x (n + 1)), `menu/tf_variants_menu.{h,cpp}`
  (`kMaxItems` 4 = None + 3), `client/tf_attach_draw.cpp` (`kItemSlots` = `kMaxItemCode` + 1), `game_shared/tf_weapon_data_parse.cpp`
  (`mounts.scope.<token>` by `FindItemByToken`), `client/events/scope_zoom_event.cpp`, `client/hud_sniper_scope.cpp`, `client/hud_msg.cpp`
  (mouse sensitivity scaled by the FOV), `game_shared/tf_killcam.cpp` (`fov` byte), `game_shared/bot/tf_bot_combat.cpp` `DecideFire`,
  `server/bot/tf_bot_brain.cpp`, `server/tf_attach_server.cpp`, `server/tf_attach_test.cpp`, the data files
  `content/tactical-force/data/weapons/weapon_*.json`, `scripts/import-dev-assets.bat`.
- **Models (read-only):** `skins\build_16x_scope\16x_scope.mdl`, `p_16x_scope.mdl` (root bone `scope_mount`, sequence `idle`, true scale about
  1 u per inch = 0.394 u/cm; origin on the bore line at the rail top the clamps seat on, midway between the clamps: the ACOG's seating point,
  not the 8x's ring-base bottom).
- **Repos:** PrimeXT `tf/p15df1-16x-scope` from `tf-base-516`, tag `tf-base-517`; hl `features/p15df1-16x-scope` (data files, import rows,
  plans, gitlink). No mainui change.

## Goal

A third optic, the 16x (0.6 kg, 0 points, wire `c`), on the nine scope guns of P15de, with the first two-level zoom of the game: the right
button cycles FOV 40, FOV 20, off.

## Design

### 1. The item row (`tf_weapon_attach`)

- `ItemId { None = 0, Acog = 1, Scope8x = 2, Scope16x = 3 }`. **Wire code `c`** (the next free letter; the P15db wire field is one character per
  gun slot, `0` = none) and **network code 3**: it fits the 2-bit field of every place (`kMaxItemCode` is already 3). The 16x **fills the
  last code**: a fourth optic needs a wider network field (the `iuser4` width in `delta.lst`, the ground tag and the kill cam byte layout);
  recorded in the header comment, nothing to change now.
- `kItems` gains `{ ItemId::Scope16x, SlotKind::Scope, 'c', "16x", "16x", 0, 0.60f, "models/weapons/16x_scope/v_16x_scope.mdl",
  "models/weapons/16x_scope/p_16x_scope.mdl", "scope_mount" }` (D1; the folder follows the `8x_scope` precedent).
- `kSupport` gains nine `Scope16x` rows (the same nine classes, in the same order): 27 rows. Everything keyed on the table follows with no
  code: the Create page lists None, ACOG, 8x, 16x (`ItemsFor` cap `kMaxItems - 1` = 3: **the menu is now full**, a fourth optic also needs
  `kMaxItems` 5 and a layout check), the profile token `16x`, the wire `c` (`FindItemByCode`), the server check (`SupportsById`), the pool,
  the precache of the item models, the client model slots (`kItemSlots` 4).
- An older server refuses `c` at connect as an unknown attachment (the P15db rule); `tf_version.h` unchanged.

### 2. The zoom row with two levels (`tf_scope`)

- `ScopeDef` gains a field **appended at the end** (every existing initializer stays valid; a missing trailing member is 0):
  `int zoomFov2; // the second zoom level, degrees; 0 = one level`.
- `kItemScopes` gains the 16x: `{ Scope16x, { 0, 40, true, false, 1.5f, false, "sprites/weapons/ar-10/scope_ar-10.spr",
  "weapons/ar-10/zoom_ar-10.wav", 20 } }` (D1: the AR-10's reticle and click: the paths the AR-10 row uses today, written through
  `TF_WEAPON_SPRITE( AR10_CODE, "scope" )` / `TF_WEAPON_SOUND( AR10_CODE, "zoom" )`; constants `kScope16xFov` 40 and `kScope16xFov2` 20 in
  `tf_scope.h`). `resumeAfterShot` false and `zoomSelectsTier` false as the other optics: the gun decides both (P15de.1 R3, P15de.2).
- `IsValidRow`: also `zoomFov2 == 0 || ( zoomFov2 > 0 && zoomFov2 < zoomFov )`.
- New pure rules (in `tf_scope`, no engine calls):
  - `int LevelCount( const ScopeDef &s )`: 2 when `zoomFov2 > 0`, else 1.
  - `int LevelFov( const ScopeDef &s, int level )`: 1 -> `zoomFov`, 2 -> `zoomFov2` when the row has it, else `zoomFov`; anything else 0.
  - `int LevelOf( const ScopeDef &s, float fov )`: 0 when not a zoomed FOV (`IsZoomedFov`); with two levels 2 when `fov` is at or below the
    midpoint of the two FOVs (30 for the 16x), else 1; with one level 1. The midpoint makes it robust to a rounded or predicted FOV.
  - `float NextFov( const ScopeDef &s, float currentFov )`: level 0 -> `LevelFov( 1 )`; level 1 of a two-level row -> `LevelFov( 2 )`; else 0.
    **This is the right-button cycle:** 16x: off -> 40 -> 20 -> off; every one-level row: off -> FOV -> off, exactly today's `ToggleFov`
    (kept for its callers and tests; `NextFov` of a one-level row equals it, pinned by the self-test).

### 3. The zoom mechanism (`tf_scoped_weapon`, `tf_gun_weapon`)

- `tf_scope_zoom::Toggle` uses `NextFov` instead of `ToggleFov`; its log is `TFSCOPE zoom=<level>` (`zoom=1`, `zoom=2`, `zoom=0`: the text of
  a one-level row is unchanged); the `scopezoom` event is sent on every step (`bparam1` = zoomed), so the click plays at 40, at 20 and at off,
  as a real scope's turret would (the CS AWP plays its click on both of its levels); `kToggleDelay` 0.3 s between steps as today. Both paths call
  it: `CScopedWeaponContext::SecondaryAttack` (the AWP, the Scout, the AUG A3 ...) and `CBasePlayerGun::MountedScopeSecondary` (the six mount
  guns). No per-gun code.
- **The resume after a shot remembers the level** (the AWP and the Scout with the 16x): `m_fResumeZoom` (networked in `weapon_data_t.iuser3`,
  10 bits signed) holds the level to return to: `ScopedShot` stores `LevelOf( row, fov )` (1 or 2) instead of 1; the `Resume` branch sets
  `LevelFov( row, m_fResumeZoom )` and logs `resume` with that FOV. `IsAimingScoped`, `DecideZoomResume` and every other reader test `!= 0` and
  are unchanged. A one-level optic stores 1 as today.
- Reload, holster, holster start, deploy and death drop the zoom to off from either level (they already set FOV 0), and clear the resume.
- The dev meter's own row and the AR-10 / Dragunov rows have `zoomFov2` 0: one level, unchanged.

### 4. What reads the zoom (no change needed, checked)

- The overlay, the blur, the hidden view model and the hidden crosshair test `IsZoomedFov` and the row: both levels show the AR-10 reticle.
- The mouse sensitivity is scaled by the FOV (`hud_msg.cpp`): FOV 20 is half of FOV 40's, automatically.
- The kill cam records `pev->fov` in a byte and replays it (`ReplayFov`): 20 replays as 20; spectators in-eye take the target's FOV.
- The zoomed speed: `SlowsAsZoomed` is true at either level (0.85 x, one rule; open question Q-A below). The slowest zoomed run becomes the
  16x AWP: 6.5 + 0.6 = 7.1 kg -> 120.9 u/s unzoomed, 102.8 u/s zoomed, still above `kRunThreshold` 75 (the `tf_speed.h` static_assert and its
  comment "the ACOG AWP at about 103" are updated to name the 16x AWP).
- Accuracy: the level does not change the tier (the bolt actions: zoomed tier at 40 and at 20; every other gun: its firing mode). Q-B below.
- Bots (`DecideFire`): a bot presses the right button once to zoom (FOV 40, level 1) and never asks for level 2. To unzoom it presses while
  zoomed: with the 16x the first press goes to 20 (still zoomed) and, `kToggleDelay` later, the second to off: the bot passes 0.3 s at FOV 20.
  Accepted (no bot change); Q-C below offers a direct unzoom instead.

### 5. Fit rows (hl data files) and drawing

- Each of the nine data files gains `mounts.scope.16x.view` and `.player` (the parser already reads every item by its token; only its error text
  "acog, 8x expected" becomes "acog, 8x, 16x expected"). The renderer, the scale field and the `tf_dev_attach_item 16x` / `_scale` / `_print
  save` tools of P15de.1 are reused unchanged (`tf_dev_attach_force 3` forces the 16x).
- **Starting rows** (the 16x seats like the ACOG, at the rail top; its scale is true size, 0.394 u/cm, against the ACOG's 0.342 u/cm): origin
  = the gun's ACOG origin, angles 0, scale = 0.868 x the gun's ACOG scale:

| Gun | view origin | view scale | player origin | player scale |
|---|---|---|---|---|
| MP5, MP7, TMP, Galil, M4A1, SG 552, AWP, AUG A3 | (0, 0, 0) | 0.868 | (0, 0, 0) | 0.868 |
| Scout | (0, 0, 0.34) | 1.91 | (0, 0, 0.21) | 1.03 |

  Then each row is judged on screenshots (first person idle and zoomed-out, third person in hand, on the back for the Primaries, on the floor)
  and adjusted: the clamps on the rail, no float, no sink, the objective clear of the front sight. **Risk:** the 16x is a long scope (the
  AR-10's Leupold); on the TMP and the MP7 it will overhang the gun at true size. The rule "one true size on every gun" (P15db.7 D3) is kept;
  the developer shows the TMP and MP7 screenshots to the human in the evidence and does not shrink the scope without his word.
- The 16x models are drawn by the P15de.1 per-item model slots (index 3), nothing else.

### 6. Bots, Gun game, pool

- `tf_variant_pool::Build` makes one variant per support row: **27** (9 guns x 3 optics); `Draw` gives Default / ACOG / 8x / 16x **a quarter
  each** on every one of the nine guns (the existing roll x (n + 1) rule generalises; no code change). The pool name is the display name,
  so the Gun game line reads "New weapon: M4A1 (16x)".
- A bot with a 16x zooms to level 1 only (section 4).

### 7. Import script (hl)

Beside the ACOG and 8x rows: `call :skinas "%TF_SKINS_DIR%\build_16x_scope\16x_scope.mdl" "models\weapons\16x_scope\v_16x_scope.mdl"` and the
`p_16x_scope.mdl` row (no hash pin, as the other skins rows). The reticle and the click are already installed by the AR-10 block
(`scope_ar-10.spr`, `zoom_ar-10.wav`); `tf_attach_server::PrecacheModels` precaches every item's zoom sound through `ItemScope` (no change).
The file counts in the script header and the final line grow by 2 (the developer checks the exact totals).

### 8. Extensibility (the AR-10 and the Dragunov follow)

A new scope gun is data only: its `kSupport` rows, its `scope_mount` bone, its `mounts.scope.<token>` rows. Tasks 110 and 111 add the AR-10 and
the Dragunov that way, plus the removal of their own `kScopes` rows.

## Database changes

None.

## API changes

No new message. Wire v6 carries `c` in the `<attach>` field; the network fields carry item code 3 (already 2 bits). `weapon_data_t.iuser3`
carries 0, 1 or 2 (was 0 or 1). Data-file schema unchanged (a new item key `16x`).

## Environment variables

None new (`TF_SKINS_DIR`, `TF_LOADOUT_DIR` as today).

## Tests to define

- `client/tf_weapon_attach_selftest.cpp`: 3 items (the 16x: code `c`, token and display `16x`, 0.6 kg, cost 0, model paths, `ItemId` 3 <=
  `kMaxItemCode`); 27 support rows, exactly the 9 guns x 3; `FindItemByCode( 'c' )`, `FindItemByToken( "16x" )`; `ItemsFor` of each gun =
  { ACOG, 8x, 16x }; the pool: 27 variants, 3 per gun, the draw quarters (roll 0.1 / 0.3 / 0.6 / 0.9 -> Default / ACOG / 8x / 16x);
  `tf_attach_net` packs and unpacks code 3 in every place; installed models: the 16x v_ / p_ exist and carry `scope_mount`; a mount row per
  (gun, 16x); `ParseMounts` reads `16x`, the error text names it; weights (M4A1 + 16x, AWP + 16x 7.1 kg and its zoomed speed above
  `kRunThreshold`).
- `client/scope_selftest.cpp`: `ItemScope( Scope16x )` = FOV 40 / 20, the AR-10 sprite and sound, valid; `IsValidRow` refuses `zoomFov2 >=
  zoomFov`; `LevelCount`, `LevelFov`, `LevelOf` (0, 40 -> 1, 31 -> 1, 30 -> 2, 20 -> 2, NaN -> 0), `NextFov` (16x: 0 -> 40 -> 20 -> 0; a
  one-level row equals `ToggleFov` for 0, 40, 55); the client-layer harness: M4A1 + 16x: three presses give 40, 20, 0 with three click events,
  a shot at 20 keeps 20, a reload from 20 gives 0; Scout + 16x and AWP + 16x at level 2: a shot drops to 0 and the resume returns to 20 (at
  level 1 to 40); a holster at 20 gives 0 and clears the resume; AUG A3 + 16x full-auto at 20 keeps 20.
- `client/tf_killcam_selftest.cpp`: `ReplayScoped( M4A1, 20, Scope16x )` true, `ReplayFov( 20, 90 )` 20.
- `client/tf_weapons_selftest.cpp`: the zoomed speed of the slowest zoomed gun (the 16x AWP) above `kRunThreshold`.
- Server test build: `server/tf_attach_test.cpp` zoom stage: the want FOV is `LevelFov` of the level reached (the press count), not
  `zoomFov` only; the pool want = `SupportCount()` (27).

### Existing tests that must change (BLOCKED - awaiting human confirmation)

| File | What | Why |
|---|---|---|
| `client/tf_weapon_attach_selftest.cpp` | the item count 2 -> 3, the support count 18 -> 27, `ItemsFor` = 2 -> 3, the pool 18 -> 27 and the draw thirds -> quarters | D1, D2 |
| `server/tf_attach_test.cpp` | line 160: want = `row->zoomFov` -> the level's FOV | two levels |
| `game_shared/weapons/tf_speed.h` static_assert comment / its self-test line naming the ACOG AWP as the slowest zoomed run | the 16x AWP is now the slowest (still above 75) | D2 |

## Files to create/change

PrimeXT: `game_shared/weapons/tf_weapon_attach.{h,cpp}`, `tf_scope.{h,cpp}`, `tf_scoped_weapon.{h,cpp}`, `tf_speed.h` (comment),
`game_shared/tf_weapon_data_parse.cpp` (error text), `server/tf_attach_test.cpp`, `client/scope_selftest.cpp`,
`client/tf_weapon_attach_selftest.cpp`, `client/tf_killcam_selftest.cpp`, `client/tf_weapons_selftest.cpp`, `TACTICAL_FORCE.md` (a "P15df.1"
section: the 16x, the two-level cycle, the resume level, the full code space).
hl: `content/tactical-force/data/weapons/weapon_{mp5navy,mp7,tmp,galil,m4a1,sg552,awp,aug,scout}.json` (`mounts.scope.16x`),
`scripts/import-dev-assets.bat`, the plans, the `game/primext` gitlink. `CLAUDE.md` and the three agent wiring blocks: prepared as a patch
(`convention-changes.patch`, the P15de precedent) and applied after the human's go-ahead, in task 110's PR if both land together.

## Contract

```cpp
// tf_weapon_attach.h
enum class ItemId : unsigned char { None = 0, Acog = 1, Scope8x = 2, Scope16x = 3 };	// 3 = kMaxItemCode: the 2-bit code space is full
// tf_scope.h
struct ScopeDef { /* ... existing fields unchanged ... */ int zoomFov2; };	// appended: the second zoom level, 0 = one level
constexpr int kScope16xFov = 40, kScope16xFov2 = 20;
int LevelCount( const ScopeDef &s );
int LevelFov( const ScopeDef &s, int level );		// 1, 2; else 0
int LevelOf( const ScopeDef &s, float fov );		// 0 not zoomed, 1, 2
float NextFov( const ScopeDef &s, float currentFov );	// the right-button cycle
// tf_scoped_weapon.h
int m_fResumeZoom;	// 0 = none; else the zoom level to return to after the bolt (1 or 2), networked in weapon_data_t.iuser3
```

## Evidence (short, test build, own dist, `TF_LOADOUT_DIR` set)

- Screenshots: the 16x on each of the nine guns, first person and third person (hand, back for the Primaries, floor); the Create page with four
  rows; the zoom at 40 and at 20 (M4A1, AWP).
- One SP run and one MP run (listen server + bots): `TFSCOPE zoom=1`, `zoom=2`, `zoom=0`; the AWP + 16x at 20: `zoom=0 (shot)`, `resume
  fov=20`; a Gun game roll "(16x)"; `TFVARIANT pool` 27.
- Self-tests pass; x64 real and test builds clean; one real-build smoke.
- The video clips of requirement D5 are recorded in task 110 (they need the AR-10); this task's "16x on a few other scope guns" clip can be
  recorded here and reused.

## Open questions (recommended defaults; the developer uses them unless the human says otherwise)

- **Q-A Zoomed speed with two levels.** Default: **0.85 x at either level** (one rule, P15dd.2 "every zoomed weapon"). Alternative: slower at
  20. Reason: the human named one zoomed speed for every scope; a second penalty is a new rule he has not asked for.
- **Q-B Accuracy at level 2.** Default: **the same as level 1** (the bolt actions' zoomed tier; every other gun its firing mode). Reason: the
  optic never decides accuracy (P15de.1 R3); magnification makes aiming easier without a new number.
- **Q-C Bots and level 2.** Default: **bots use level 1 only and unzoom through level 2 (two presses, 0.3 s at FOV 20)**; no bot code change.
  Alternative: a direct unzoom for bots (a small change in the bot brain). Reason: it is invisible to players and keeps the bot code as is.
- **Q-D The click at every step.** Default: **the click plays at 40, at 20 and at off**. Reason: every step is a right-button press; silence on
  one step would read as a missed press.

## Done when

Self-tests pass in the test build; x64 real and test builds clean; the nine 16x fit rows judged on screenshots; SP and MP runs show the cycle, the
resume at level 2, the pool and a Gun game roll; a real-build smoke run clean; `build-game.bat` run for the human's `dist\x64` only by the
coordinator at hand-over (never by an evidence run).
