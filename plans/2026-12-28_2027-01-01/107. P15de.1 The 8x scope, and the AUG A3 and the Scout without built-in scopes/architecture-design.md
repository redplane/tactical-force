# Architecture design - 107. P15de.1 The 8x scope, and the AUG A3 and the Scout without built-in scopes

- **Task:** 107, P15de.1, feature **F88**. Decisions D1-D3, answers Q1-Q4, readings R1-R8 of `scope-attachments-p15de/goal.md` (approved
  2027-01-02).
- **Depends on:** none (P15dd merged: PrimeXT `tf-base-514`, hl `main` 3ad46d8).
- **Code read (PrimeXT `tf-base-514`, 35af5b87):** `game_shared/weapons/tf_weapon_attach.{h,cpp}` (one item, the ACOG; 7 support rows),
  `tf_weapon_attach_ids.{h,cpp}` (`ScopeLikeWeaponId`: the ACOG -> `WEAPON_AUGA3`), `tf_scope.{h,cpp}` (`kScopes`: AUG A3, AR-10, Dragunov,
  Scout, dev meter; `ScopeFor` = own row, else the row of `ScopeLikeWeaponId`; `TierFollowsZoom` with `kMountedTierFollowsZoom = { AWP }`),
  `tf_scoped_weapon.{h,cpp}` (`CScopedWeaponContext`: `Scope()` = `GetScope( m_iId )`, toggle with item code 0, `ScopedShot` drops and arms the
  resume when `row.resumeAfterShot`, the resume in `ItemPostFrameBegin`, `iuser3`), `tf_gun_weapon.{h,cpp}` (the mount path: `MountedScope`,
  `CanZoomNow`, `MountedScopeSecondary`, `DropMountZoom`, `AttachmentWeightKg`, `SlowsAsZoomed`), `aug_a3.*` and `scout.*` (both
  `CScopedWeaponContext`), `awp.*` (`CBasePlayerGun` mount path since P15dd.3, no resume), `tf_accuracy.cpp` (AUG: Rifle profile by trigger; Scout:
  Settle profile `kSniperScopeBest` + `SCOUT_UNSCOPED_ADD`), `client/tf_attach_draw.cpp` (one ACOG model pair, hard-coded `ItemId::Acog`;
  fit by weapon id), `game_shared/weapons/tf_attach_fit.h` (one row per weapon), `game_shared/tf_weapon_data_parse.{h,cpp}` `ParseMounts`
  (`mounts.scope.view|player`, origin / angles), `client/tf_weapon_data.cpp` (`LoadAllMounts`, `SaveMountRow`),
  `client/render/gl_studio_draw.cpp` `StudioAttachRoot` (bone x fit, scale 1), `client/hud_sniper_scope.cpp` and `client/events/scope_zoom_event.cpp`
  (both through `ScopeFor( id, item )`), `game_shared/tf_killcam.cpp` `ReplayScoped`, `server/tf_attach_server.cpp` (`PrecacheModels`: every item's
  models, the zoom sound through `ScopeLikeWeaponId`), `server/weapons/weapon_aug.cpp`, `weapon_scout.cpp` (precache the own row's sound),
  `game_shared/tf_variant_pool.{h,cpp}` (one variant per gun, a random item per slot), `server/tf_variant_pool_server.cpp` (Default or a pool
  variant, equal chance), the bot zoom sites (`server/bot/tf_bot_brain.cpp`, `tf_bot_ghost_run.cpp`, `tf_bot_attack_run.cpp`: all already on
  `CanZoomNow()` since P15dd.3), `menu/tf_variants_menu.cpp` (the scope list from `ItemsFor`, `kMaxItems` 4: None + 3), `tf_loadout_profile.cpp`
  (items by token), the wire (`FindItemByCode`), `tf_attach_net` (2 bits per place), `server/tf_attach_test.cpp`, `scripts/import-dev-assets.bat`.
- **Models (read-only, skins folder):** `build_aug-a3\{v,p}_aug-a3.mdl` (no scope, `scope_mount` attachment 3), `build_scout\{v,p}_scout.mdl`
  (no scope, `scope_mount` attachment 6), `build_8x_scope\8x_scope.mdl` (view, v_scout size) and `p_8x_scope.mdl` (x0.5406), origin = the
  ring-base bottom on the bore line. Measured here: the ACOG (v and p) is 5.03 u long (a 147 mm TA31: 0.342 u/cm, the common scale of the seven
  ACOG guns); the 8x view mesh 19.88 u (on the v_scout, 0.751 u/cm: a 265 mm scope), the p_ mesh 10.74 u.
- **Repos:** PrimeXT `tf/p15de1-8x-scope` from `tf-base-514`, tag `tf-base-515`; hl `features/p15de1-8x-scope` (data files, import script,
  plans, gitlink). No mainui change.

## Goal

Every scope is an attachment except the AR-10's and the Dragunov's. Two optics, the ACOG (today's AUG A3 zoom) and the 8x (today's Scout zoom),
each on nine guns; the AUG A3 and the Scout are plain by default; the Scout and the AWP keep the bolt-action rules (drop and resume with the 8x,
accuracy tier by zoom).

## Design

### 1. The attachment table: the 8x item and 18 support rows (`tf_weapon_attach`)

- `ItemId { None = 0, Acog = 1, Scope8x = 2 }` (the value is the network code, 2 bits: fits `kMaxItemCode` 3).
- `kItems` gains `{ ItemId::Scope8x, SlotKind::Scope, 'b', "8x", "8x", 0, 0.30f, "models/weapons/8x_scope/v_8x_scope.mdl",
  "models/weapons/8x_scope/p_8x_scope.mdl", "scope_mount" }` (R7, Q4). The folder keeps the human's underscore: no rule forbids it (the asset
  rule names weapons `models/weapons/<code>/`; an attachment's model folder is named by its item, the ACOG precedent `acog/`; paths are lower
  case, no space).
- `kSupport`: the 9 guns x the 2 items (18 rows, the ACOG rows first in today's order, then `weapon_aug` and `weapon_scout` ACOG, then the nine
  8x rows). Everything keyed on the table follows: the Create page lists None, ACOG, 8x (`ItemsFor`, 2 of `kMaxItems - 1` = 3), `TakesAny` makes
  the AUG A3 and the Scout's Create page active, `SupportsById` checks the wire and the server mount, the pool, the precache, the client id cache.
- The profile token `8x` and the wire code `b` are read through the existing `FindItemByToken` / `FindItemByCode` (no parser change). An old
  build refuses a `b` code at connect as an unknown attachment (the P15db rule).

### 2. Scope rows per item (`tf_scope`), the AUG A3 and Scout rows removed

- `kScopes` loses the AUG A3 and the Scout rows (AR-10, Dragunov and the test meter stay).
- New item table `kItemScopes` (`struct ItemScopeDef { ItemId item; ScopeDef row; }`), values byte-identical to the removed rows (R1, R2):
  - ACOG: `{ 0, AUGA3_ZOOM_FOV 55, hide true, resume false, blur 1.5, tier false, sprites/weapons/aug-a3/scope_aug-a3.spr, weapons/aug-a3/zoom_aug-a3.wav }`;
  - 8x: `{ 0, SCOUT_ZOOM_FOV 40, hide true, resume true, blur 1.5, tier false, sprites/weapons/scout/scope_scout.spr, weapons/scout/zoom_scout.wav }`
    (`zoomSelectsTier` is false on both: an item never decides the tier; the gun does, below).
- `const ScopeDef *ItemScope( ItemId )` (nullptr for None / an item without a zoom); `ScopeFor( id, item )` = the weapon's own row, else
  `ItemScope( item )`. `tf_weapon_attach::ScopeLikeWeaponId` is removed (its two callers move to `ItemScope`).
- The bolt actions: `kBoltActionMounts = { WEAPON_AWP, WEAPON_SCOUT }` (replaces `kMountedTierFollowsZoom`):
  - `TierFollowsZoom( id, item )`: own row -> its flag; a bolt action -> true; else false (R3: the Scout with either optic and the AWP with either
    optic pick the zoomed / unzoomed tier by the zoom; every other gun by its firing mode, whatever the optic);
  - new `bool ResumesAfterShot( int weaponId, ItemId item )`: own row -> `resumeAfterShot`; a bolt action -> `ItemScope( item )->resumeAfterShot`
    (8x yes, ACOG no); else false (R2, Q3: the AUG A3 and every other gun keep the zoom while firing).
- `AccuracyMode( id, held, zoomed )` keeps using `TierFollowsZoom( id, None )` (the Scout is in the bolt table, so the client crosshair's
  `LocalNextSpread` and `hud_spread_debug` need no change).

### 3. The zoom mechanism: one class for the bolt actions, the mount path for the rest

- `CScopedWeaponContext` becomes "a gun that zooms through its own row **or its mounted optic**, with the bolt-action drop and resume":
  - `Scope()` = `tf_scope::ScopeFor( m_iId, ScopeItem())`; the "no scope row" log only when an item is mounted and has no row (a bare gun is
    normal, not logged);
  - `SecondaryAttack` passes `(int)ScopeItem()` to `tf_scope_zoom::Toggle` (the client's click sound is found by `ScopeFor( id, item )`; today's
    0 would find no row for the AUG A3 and the Scout);
  - `ScopedShot` drops and arms the resume when `tf_scope::ResumesAfterShot( m_iId, ScopeItem())`.
- **Scout:** stays `CScopedWeaponContext`; the shot mode becomes `AccuracyModeFor( WEAPON_SCOUT, ScopeItem(), false, zoomed )` (same result);
  `SCOUT_WEIGHT_KG` 3.3 (Q4); the header comment (no built-in scope). Bare: `Scope()` nullptr, the right button does nothing (AC2).
- **AUG A3:** stays `CScopedWeaponContext` (its `iuser3` resume flag is always 0: `ResumesAfterShot( AUG, * )` is false); with either optic
  the AUG's own firing (trigger mode, accuracy, the zoomed CS cycle without RPM) as today (Q3). `AUGA3_WEIGHT_KG` stays 4.0.
- **AWP:** back to `CScopedWeaponContext` (the Scout pattern: `ScopedDeploy`, `ScopedShot` after the spread, `ScopedReload`, the base
  `Holster` / `ItemPostFrameBegin`, `WriteNetExtra` = base `iuser3` + the kick `fuser2` / `fuser3`; `SecondaryAttack` inherited). With the 8x it
  drops and resumes like the Scout (R2); with the ACOG it stays zoomed (ResumesAfterShot false: P15dd.3 R2 unchanged). Mode
  `AccuracyModeFor( WEAPON_AWP, ScopeItem(), false, zoomed )` taken before `ScopedShot`.
- The seven other guns keep the mount path (`MountedScopeSecondary`): they never drop the zoom after a shot (no change).
- `CBasePlayerGun::MountedScope()` is unchanged (item row for a gun with no own row). `CanZoomNow()` unchanged.
- `server/weapons/weapon_aug.cpp`, `weapon_scout.cpp`: the own-row zoom sound precache goes; `tf_attach_server::PrecacheModels` precaches every
  item's zoom sound through `ItemScope` (the AUG and the Scout clicks stay installed as today's assets, R1, R2).

### 4. Drawing and fit per optic (`tf_attach_draw`, `tf_attach_fit`, `ParseMounts`, the renderer)

- **Data (hl):** `mounts.scope` becomes per item, with an optional scale (default 1, 0.05..4):
  `"mounts": { "scope": { "acog": { "view": { "origin": [..], "angles": [..], "scale": 1.0 }, "player": { .. } }, "8x": { "view": .., "player": .. } } }`.
  The P15db form (`"scope": { "view": .., "player": .. }`) is still read, as the ACOG's rows (a file saved by an older build); the 9 data files
  are written in the new form.
- `tf_weapon_data::MountRow` gains `scale`; `MountsData` holds one `MountItemRows { has, hasView, hasPlayer, view, player }` per item code
  (index `ItemId`); `ParseMounts` reads both forms, refuses a malformed row with its reason (`mounts.scope.8x.view bad scale ...`).
- `tf_attach_fit::Row { int weaponId; ItemId item; float viewOrigin[3], viewAngles[3], viewScale, playerOrigin[3], playerAngles[3],
  playerScale; }`; `RowFor( weaponId, item )`, `HasRow( weaponId, item )`. `LoadAllMounts` builds one row per support row (class x item);
  a missing row warns "draws the <item> exactly on the bone".
- `SaveMountRow( class, item token, which, origin, angles, scale )` writes `mounts.scope.<token>.<which>` (a P15db-form file is converted: its
  rows move under `acog`).
- `client/tf_attach_draw.cpp`: one model pair per item code (loaded from the item rows, retried every 2 s while missing); each slot remembers its
  item; hand, back, floor and view take the model of their own item; `TF_Attach_Fit( e, origin, angles, &scale )` returns the row of the slot's
  (weapon, item). The mount bone name comes from the item row (all `scope_mount`).
- `client/render/gl_studio_draw.cpp` `StudioAttachRoot`: the fit matrix takes the row's scale (`matrix3x4( origin, angles, Vector( s, s, s ))`).
  The attachment model's bounds are not used for culling (the attachment entity already skips culling).
- Test build tuning: `tf_dev_attach_item <token|code>` (which optic's row is tuned and printed, default `acog`), `tf_dev_attach_scale <s>`
  (override), `tf_dev_attach_force <code>` (1 = ACOG, 2 = 8x, 0 = off; today's "1" keeps its meaning), `tf_dev_attach_print [save]` prints and
  saves the item and the scale.
- **Fit rows (starting points, then judged on screenshots):** the ACOG rows of the seven P15db guns stay as they are (zero, scale 1). New rows:
  - AUG A3: ACOG zero, scale 1 (the AUG's 0.374 u/cm is within 10 % of the ACOG's 0.342: the P15db.7 D3 "one true size"); 8x view `(0, -0.10,
    -0.20)` scale 0.50, player `(0, -0.10, -0.20)` scale 0.925 (the designer's advice, the ring bases clamp round the rail, the tube centred);
  - Scout: 8x zero, scale 1 (where it was); ACOG: the v_scout is at 0.751 u/cm, twice the common scale, so a scale-1 ACOG would look half its size:
    **the ACOG on the Scout is drawn at its true size**: view scale 2.2, player 1.19 (p_scout = v_scout x 0.5406), raised to the rail top (the Scout
    `scope_mount` is 0.40 u below the rail top: view z +0.40, player +0.22). This is the P15db.7 D3 intent ("one true size on every gun") on a
    model of another scale; recorded as a developer decision;
  - the seven P15db guns with the 8x: true size on the common scale: view scale 0.456, player 0.843, origin `(0, -0.094, -0.18)` (the ring
    bases round the rail, the tube centred); each adjusted on its screenshots.

### 5. Variants for bots and Gun game: one pool variant per (gun, item) (`tf_variant_pool`)

- `Build`: one variant per support row (class x item), each with that one item; `kVariantsPerGun` goes (the count per gun is the number of its
  items). With today's one slot this is exactly R6: 2 variants per gun, 18 in all; `Draw` already picks Default or one of the n variants with
  equal chance (roll x (n + 1)): 1/3 each. The pool names are the item display names ("ACOG", "8x"), so the Gun game line reads "New weapon: AUG
  A3 (8x)" with no change (`RollTextWithVariant`). A variant of a multi-slot future stays a one-item variant (noted in the header).

### 6. Unchanged

The AR-10 and Dragunov rows; the bot zoom checks (`CanZoomNow`, already P15dd.3; the zoom band for a mounted optic is the marksman band, equal to
the sniper band in `ZoomWant`); the Scout's class `SniperRifle` and every rule keyed on it (R8); wire v6 and `tf_loadout_names`;
`tf_version.h`; NPC profiles (no NPC carries an AUG A3 or a Scout).

### 7. Import script (hl)

- `call :skinas "%TF_SKINS_DIR%\build_8x_scope\8x_scope.mdl" "models\weapons\8x_scope\v_8x_scope.mdl"` and the `p_` row, beside the ACOG rows.
- Side fix: the two addon rows `v_p228.mdl` / `p_p228.mdl` -> `models\weapons\hk-usp\{v,p}_hk-usp.mdl` go (the skins folder's `call :skin hk-usp`
  is the only source); the sounds and sprites stay; the totals 514 -> 512 in the header and the final line. `scripts\run.bat`'s warning still tests
  `v_hk-usp.mdl`, which the skin row installs: it now also warns when the skins folder is missing (right: the HK USP would be invisible). No test
  pins the addon rows (checked: no reference to the addon hashes or `v_p228.mdl` in the fork).

## Database changes

None.

## API changes

No new message. Wire v6 carries code `b` in the `<attach>` field; `weapon_data_t.m_fAimedDamage`, `entity_state_t.iuser4`, the ground tag and the
kill cam byte carry item code 2 (2 bits, already). The data-file schema change is in section 4 (backward compatible).

## Environment variables

None new (`TF_SKINS_DIR`, `TF_LOADOUT_DIR` as today).

## Tests to define

- `client/tf_weapon_attach_selftest.cpp`: 2 items (`8x`: code `b`, token, display, 0.3 kg, cost 0, models); 18 support rows, exactly the 9 guns
  x 2 items; `FindItemByCode( 'b' )`, `FindItemByToken( "8x" )`; `ItemsFor` of the AUG A3 = { ACOG, 8x }; `NameFor`; the pool: 18 variants, 2
  per gun, the draw thirds (roll 0.2 / 0.5 / 0.9 -> Default / ACOG / 8x); installed models: the 8x v_ / p_ exist and carry `scope_mount`, the 9
  guns' v_ and p_ carry `scope_mount`; mount rows per (gun, item) present; `ParseMounts` new form, scale, the P15db form read as the ACOG, a bad
  scale refused; weights (Scout 3.3 + 0.3 = 3.6, AUG 4.0 + 0.3, Scout + ACOG 3.75); `tf_test_give ... 8x` path through the token.
- `client/scope_selftest.cpp`: `GetScope( AUG A3 )` and `GetScope( Scout )` null; `ItemScope( Acog )` = the old AUG values, `ItemScope( Scope8x )` =
  the old Scout values; `ScopeFor`; `TierFollowsZoom` / `ResumesAfterShot` for each branch (own row, bolt + 8x, bolt + ACOG, other gun + 8x, None);
  the client-layer harness: a bare AUG A3 and a bare Scout do nothing on the right button; Scout + 8x: FOV 40, a shot drops and the resume
  returns after the bolt; Scout + ACOG: FOV 55, a shot keeps it; AWP + 8x drops and resumes, AWP + ACOG keeps; AUG + 8x FOV 40 keeps through
  full-auto shots; M4A1 + 8x FOV 40 keeps.
- `client/tf_accuracy_selftest.cpp`: the Scout's mode through `AccuracyModeFor` with each item; the AUG's with each item = by trigger.
- `client/tf_weapons_selftest.cpp`: `SCOUT_WEIGHT_KG` 3.3 and its speeds; the Scout / AUG rows no longer in `kScopes`.
- Server test build: `tf_test_attach` zoom stage compares to `ItemScope( item )`; pool want = `SupportCount()` (18).

### Existing tests that must change (approved with the goal: the human said "do the work"; listed for the record)

| File | What | Why |
|---|---|---|
| `client/scope_selftest.cpp` | the Scout / AUG A3 row checks (lines ~53, 96, 347-400, 486-530, 856-905): moved to the item rows or to a Scout / AUG with an optic | D1 |
| `client/tf_player_anim_selftest.cpp` | `CheckScoped` Scout / AUG: mount the optic first | D1 |
| `client/crosshair_selftest.cpp` | the AUG A3 row (355-367) and the scoped list (1166): the AUG / Scout with an optic | D1 |
| `client/tf_killcam_selftest.cpp` | `ReplayScoped( Scout, 40 )` now needs the 8x item | D1 |
| `client/tf_trigger_selftest.cpp` | `probe.Scope() == GetScope( AUG )` (1262): bare -> nullptr | D1 |
| `client/tf_weapons_selftest.cpp` | the AUG scope row (1059), the Scout 3.6 kg speed line (2975) | D1, Q4 |
| `client/tf_weapon_attach_selftest.cpp` | "seven" guns, one item, the pool of 7 | Q1, Q2, R6 |

## Files to create/change

PrimeXT: `game_shared/weapons/tf_weapon_attach.{h,cpp}`, `tf_weapon_attach_ids.{h,cpp}`, `tf_scope.{h,cpp}`, `tf_scoped_weapon.{h,cpp}`,
`awp.{h,cpp}`, `scout.{h,cpp}`, `aug_a3.{h,cpp}`, `tf_attach_fit.{h,cpp}`, `game_shared/tf_weapon_data_parse.{h,cpp}`,
`game_shared/tf_variant_pool.{h,cpp}`, `client/tf_attach_draw.{h,cpp}`, `client/tf_weapon_data.{h,cpp}`, `client/render/gl_studio_draw.cpp`,
`server/tf_attach_server.cpp`, `server/weapons/weapon_aug.cpp`, `weapon_scout.cpp`, `server/tf_attach_test.cpp`, the tests above,
`TACTICAL_FORCE.md`.
hl: `content/tactical-force/data/weapons/weapon_{mp5navy,mp7,tmp,galil,m4a1,sg552,awp,aug,scout}.json` (`mounts.scope.acog` / `.8x`),
`scripts/import-dev-assets.bat`, the plans, the `game/primext` gitlink.

## Contract

```cpp
// tf_weapon_attach.h
enum class ItemId : unsigned char { None = 0, Acog = 1, Scope8x = 2 };
// tf_scope.h
const ScopeDef *ItemScope( tf_weapon_attach::ItemId item );		// the optic's own zoom row; nullptr for None
bool ResumesAfterShot( int weaponId, tf_weapon_attach::ItemId item );	// own row's flag; a bolt action (AWP, Scout) with the 8x; else false
// tf_attach_fit.h
struct Row { int weaponId; tf_weapon_attach::ItemId item; float viewOrigin[3], viewAngles[3], viewScale, playerOrigin[3], playerAngles[3], playerScale; };
const Row *RowFor( int weaponId, tf_weapon_attach::ItemId item );
// tf_attach_draw.h
void TF_Attach_Fit( const struct cl_entity_s *e, float origin[3], float angles[3], float *scale );
// tf_weapon_data.h
bool SaveMountRow( const char *className, const char *itemToken, const char *which, const float origin[3], const float angles[3], float scale, char *pathOut, int pathSize );
```

## Done when

Self-tests pass in the test build; x64 real and test builds clean; the fit rows judged on screenshots (each optic on each gun, first and third
person); SP and MP runs show the bare guns, both optics on the AUG A3 and the Scout, the 8x on the M4A1 and the AWP, the Variants / Create page,
the pool and a Gun game roll; a real-build smoke run clean; `build-game.bat` run for the human's `dist\x64`.
