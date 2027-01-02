# Architecture design - 110. P15df.2 The new AR-10 without a built-in scope, with the three optics

- **Task:** 110, P15df.2 (feature F91 when the product-owner adds it). Source: `ar10-16x-scope-p15df/requirement.md` (decisions D2, D3, D4, D5
  of the human, 2027-01-02). No `description.txt` yet (product-owner-owned; not written here).
- **Depends on:** 109 (the 16x item and the two-level zoom; the AR-10 must not lose its scope before the 16x exists).
- **Followed by:** 111 (the Dragunov, the same change).
- **Code read (PrimeXT `tf-base-516`):** `game_shared/weapons/ar10.{h,cpp}` (`CAR10WeaponContext : CScopedWeaponContext`, Semi only, 4.5 kg,
  `AR10_ZOOM_FOV` 40, fallback lengths of the old model, `tf_scope::AccuracyMode( WEAPON_AR10, ... )`), `server/weapons/weapon_ar10.cpp` (precaches
  its own row's zoom sound), `tf_scope.cpp` (the AR-10 row: FOV 40, no resume, `zoomSelectsTier` true; the test-build meter row copies it),
  `tf_accuracy.cpp` (`kAR10`: primary = scoped settled, secondary = + `AR10_UNSCOPED_ADD`; sustained 70 / 5 / 1.5), `tf_dev_meter.{h,cpp}` (the
  dev meter uses the AR-10's v_ and p_ models and fallback lengths), `tf_magazines.cpp` (`Kind::Sniper`), `tf_vip_rules.cpp`
  (`kBannedPrimaries`), `tf_loadout_choice.cpp` (cost 6), `game_shared/bot/tf_bot_loadout.cpp` (`BotClass::Sniper`), `game_shared/npc/tf_npc_weapon.cpp`
  (an NPC spec row; no NPC type lists the AR-10 today), `client/tf_viewmodel_style_selftest.cpp` (`TestInstalledViewModelProfiles` pins),
  `content/tactical-force/data/weapons/weapon_ar10.json`, `scripts/import-dev-assets.bat` (the AR-10 Ultra Pack block, `call :skin ar-10`).
- **Models (read-only):** `skins\build_ar-10\{v,p}_ar-10.mdl` and their QC. `scope_mount` is a **bone** in both (the QC's `$attachment 3
  "scope_mount"` names the bone; `TF_Attach_MountBone` finds bones by name, as on every P15de gun). The v_ plays
  `weapons/ar-10/{cloth,clipout,cliptap,clipin,boltpull,boltrelease}_ar-10.wav` from its sequence events (checked in the QC). All sequences at 30
  fps.
- **Repos:** PrimeXT `tf/p15df2-ar10-bare` from `tf-base-517`, tag `tf-base-518`; hl `features/p15df2-ar10-bare`. No mainui change.

## Goal

The human's new AR-10 models and sounds in the game; the AR-10 is bare by default (no zoom) and takes the ACOG, the 8x and the 16x through
variants, like the AUG A3 and the Scout of P15de.1.

## Design

### 1. The AR-10 loses its scope row (`tf_scope`)

- `kScopes` loses the AR-10 row. The Dragunov row stays (task 111); the test-build meter row stays, with its own constant (below).
- **Tier by zoom, without a row:** the P15de list `kBoltActionMounts = { AWP, Scout }` is split in two, by what each list means:
  - `kZoomTierMounts = { WEAPON_AWP, WEAPON_SCOUT, WEAPON_AR10 }`: the guns with no scope row whose mounted optic selects the accuracy tier
    (zoomed -> Primary, else Secondary). `TierFollowsZoom( id, item )` = own row's flag, else membership here. The AR-10's tiers stay exactly
    today's (`kAR10`: zoomed the scoped tier, not zoomed the unscoped tier + 0.025), now with any optic (Q3 below).
  - `kBoltActionMounts = { WEAPON_AWP, WEAPON_SCOUT }` (unchanged): only these drop the zoom after a shot (`ResumesAfterShot`). **The AR-10 is not
    in it:** it is semi-automatic (`AR10_TRIGGER_MODES` = `kSemiOnly`, a gas-operated rifle, no bolt to work), so it keeps the zoom while firing
    at either level (D3; the old row's `resumeAfterShot` was false too).
  - `IsBoltActionMount` keeps its meaning; new `bool IsZoomTierMount( int weaponId )`.
  - Task 111 adds `WEAPON_DRAGUNOV` to `kZoomTierMounts` (one entry).
- `AccuracyMode( id, held, zoomed )` (the client crosshair's `LocalNextSpread`, `hud_spread_debug`) calls `TierFollowsZoom( id, None )`: the AR-10
  is in the list, so the client keeps the same tiers with no change.

### 2. The AR-10 context (`ar10.{h,cpp}`)

- Stays `CScopedWeaponContext` (the Scout pattern): `Scope()` = the mounted optic's row; bare -> nullptr, `SecondaryAttack` returns at once (the
  right button does nothing, D3), `IsZoomed()` false, the hip crosshair shows (P15dd.1).
- `PrimaryAttack`: the mode is `tf_scope::AccuracyModeFor( WEAPON_AR10, ScopeItem(), false, zoomed )` taken before `ScopedShot` (same result as
  today; `ScopedShot` is a no-op since the AR-10 does not resume).
- `AR10_ZOOM_FOV` goes from `ar10.h` (the AR-10 has no zoom of its own). The dev meter gets `METER_ZOOM_FOV 40` in `tf_dev_meter.h` and its row
  keeps the AR-10's sprite and click (unchanged behaviour: "zooms exactly like the old AR-10").
- `AR10_WEIGHT_KG` **3.9** (Q2 default: the scope's 0.6 kg moves to the 16x, the Scout precedent; with the 16x it weighs today's 4.5). The
  header comment says "no built-in scope (P15df.2)". `ar10::SpeedPenaltyFor` (a stale P14c helper that still adds the old zoom penalty) is removed
  if nothing calls it, else rewritten on `tf_speed::ZoomPenalty`.
- **Fallback lengths** (used only when the model cannot be read): the constants become the new model's frame counts at 30 fps (the developer
  reads each sequence's frame count from the compiled model or its SMD and writes `tf_shoot_anim::FrameLength( n, 30.0f )`); the dev meter reads
  the same constants. `AR10_RELOAD_TIME` 3.35 stays (the NPC / third-person reload).
- `server/weapons/weapon_ar10.cpp`: the own-row zoom sound precache goes (`GetScope( WEAPON_AR10 )` is now null); `zoom_ar-10.wav` is the 16x's
  click, precached by `tf_attach_server::PrecacheModels` through `ItemScope`. The dry-fire and fire sounds stay. The v_ model's six new sounds
  are played from its sequence events and, as for every weapon (`weapon_aug.cpp`, `weapon_ak47.cpp` ...), each is precached explicitly:
  `PRECACHE_SOUND( TF_WEAPON_SOUND( AR10_CODE, "cloth" | "clipout" | "cliptap" | "clipin" | "boltpull" | "boltrelease" ))`; the three
  `weapons/sbr_*.wav` precaches of the old model go (nothing plays them any more).

### 3. The attachment rows (`tf_weapon_attach`)

`kSupport` gains `weapon_ar10` for the ACOG, the 8x and the 16x: **30 rows** (10 guns x 3). The Create page of the AR-10 lists None, ACOG, 8x,
16x; Equip, Rename, Delete, wire v6, the server check, drop / pick-up, SP save / load and every drawing place follow from the table (P15db /
P15de). The per-map pool becomes **30** variants (3 per gun); `Draw` gives Default / ACOG / 8x / 16x a quarter each on the AR-10 too; the Gun game
line reads "New weapon: AR-10 (16x)". Bots: the AR-10 is a `BotClass::Sniper` gun; with an optic it zooms by the range rule (level 1 only, task
109 Q-C); bare it fires unzoomed and never waits for a zoom (`CanZoomNow()` false, P15dd.3).

### 4. Data file (hl): `content/tactical-force/data/weapons/weapon_ar10.json`

- `mounts.scope.acog|8x|16x`, `view` and `player`. The AR-10 models are CS:S true scale (0.394 u/cm, both v_ and p_); starting rows:

| Optic | view origin | view scale | player origin | player scale | Reason |
|---|---|---|---|---|---|
| 16x | (0, 0, 0) | 1.0 | (0, 0, 0) | 1.0 | `scope_mount` is the 16x's own origin (D3: identity) |
| ACOG | (0, 0, 0) | 1.15 | (0, 0, 0) | 1.15 | 0.394 / 0.342 (the ACOG's scale): true size |
| 8x | (0, -0.108, -0.207) | 0.525 | (0, -0.108, -0.207) | 0.97 | 0.394 / 0.751 (8x view mesh), 0.394 / 0.406 (8x p_ mesh); the 8x ring-base offset of the P15de rows scaled |

  Then judged on screenshots (first person, third person in hand, on the back, on the floor). The 16x identity row is the check that the
  designer's transform is right: if it is not seated at identity, the designer is asked, the row is not bent to hide it.
- `ground` and `backWeapon` slot 0 rows **re-tuned** for the new p_ (its bounds moved about 4 u back and 0.2 u up; the grip frame is the same):
  start from `tf_dev_groundweapon_start ar-10 save` and `tf_dev_backweapon_start ar-10`, tune with `_ofs` / `_ang` and `_print save`, judge on the
  standard screenshots (ground: standing view and close side; back: right side and behind-right, standing), bare and with the 16x (an optic on
  the back must not go through the body: `TestBackPenetration` runs on the p_ model as today).

### 5. Import script (hl): the new AR-10 sounds

- A new all-or-nothing block "AR-10 (T) sounds (P15df.2)" after the AR-10 block, source folder `TF_AR10T_SOUND_DIR` (new variable, default
  `%USERPROFILE%\Downloads\new_ar10_t_animations\New AR10(T) animations\sound\weapons\AR10`, read as data only): `:convert` rows for `cloth.wav`
  and `cliptap.wav` (source and output hashes of the requirement's table), `:row` rows for `clipout.wav`, `clipin1.wav`, `back.wav`,
  `forward.wav` (source hash), to the six `sound\weapons\ar-10\<role>_ar-10.wav` paths. All six are checked first; a missing or different file
  installs none of them and prints one SKIP line (the P228 / Galil precedent). The staged copies in the skins folder are not read (the import reads
  a build folder for its two `.mdl` files only; P228 is the one documented exception and this one does not need it).
- The Ultra Pack block stays (its v_ / p_ are overwritten by `call :skin ar-10` as today; its `sbr_*.wav` are no longer played and are left
  installed, harmless; its dry-fire, zoom click, select icons and reticle are still used). Counts +6 in the header and the final line.

### 6. Rules that do not change

- The AR-10 stays a sniper rifle for every rule (Q1 default): `tf_magazines` `Kind::Sniper` (2 spare magazines), the as_ ban
  (`kBannedPrimaries`), the Ghost Special Force ban, `BotClass::Sniper`, the sustained row (70 % / 5 % / 1.5 s), the armour ratio (SG550 1.45),
  the ballistics row, the loadout cost 6, the FGD item. No FGD change (not a new weapon).
- Old profiles with the AR-10 load bare; nothing is converted (Q5 default, the P15de R5 precedent).
- NPC spec row unchanged; an NPC never carries attachments, so an NPC AR-10 (none is placed today) would be drawn bare.
- Zoomed speed: 0.85 x at either 16x level (task 109 Q-A). AR-10 speeds: bare 3.9 kg -> 132.9 u/s; + 16x 4.5 kg -> 130.6, zoomed 111.0 (today's
  zoomed value); + ACOG 4.35 kg; + 8x 4.2 kg.

### 7. Documents

- `TACTICAL_FORCE.md`: the "AR-10 (P12s)" section (the scope, the 40 FOV, the weight), the speed table (line ~342), the zoomed speed line
  (~314), a "P15df.2" paragraph.
- `CLAUDE.md` and the three agent wiring blocks (identical, prepared as `convention-changes.patch` in this task folder, applied in the hl PR after
  the human's go-ahead, the P15de precedent): the P15de bullet ("the AR-10 and the Dragunov keep theirs" -> the AR-10 has no built-in scope and
  takes the three optics; the gun list of 9 -> 10; the 16x: token, wire `c`, 0.6 kg, FOV 40 / 20 / off, the AR-10 reticle and click, the pool 30,
  a quarter each), the "Zoomed speed" sentence (the AR-10 scope -> optics; the slowest zoomed run the 16x AWP, about 103 u/s), the "Converted view
  models" list (the AR-10 joins the pinned CS:S models).

## Database changes

None.

## API changes

None (the AR-10 uses the existing wire, network and data formats).

## Environment variables

| Name | Purpose | Required | Default | Example | Read by |
|---|---|---|---|---|---|
| `TF_AR10T_SOUND_DIR` | the "New AR10(T) animations" pack's `sound\weapons\AR10` folder (six sources of the new AR-10 sounds) | optional (missing: the block prints SKIP, no sound) | `%USERPROFILE%\Downloads\new_ar10_t_animations\New AR10(T) animations\sound\weapons\AR10` | as the default | `scripts\import-dev-assets.bat` (documented in its header beside the other `TF_*_DIR` lines) |

## Tests to define

- `client/tf_viewmodel_style_selftest.cpp` `TestInstalledViewModelProfiles`: `{ "ar-10", 74.0f, 1.0f }` pinned (D4), and the near-plane check
  over the AR-10's set passes (if a frame comes nearer than znear + 0.5 u, the designer is asked; the model is never hand-moved).
- `TestMigratedModelsComplete`: the new v_ holds the 11 sequences (unchanged test, must pass).
- `client/tf_weapon_attach_selftest.cpp`: 30 support rows (10 guns x 3); `ItemsFor( "weapon_ar10" )` = { ACOG, 8x, 16x }; installed models: the
  AR-10 v_ and p_ carry `scope_mount`; mount rows per (AR-10, optic); the pool 30; weights (AR-10 3.9, + 16x 4.5, + ACOG 4.35, + 8x 4.2) and the
  zoomed speed with the 16x 111.0.
- `client/scope_selftest.cpp`: `GetScope( WEAPON_AR10 )` null; `IsZoomTierMount( AR10 )` true, `IsBoltActionMount( AR10 )` false;
  `TierFollowsZoom( AR10, any )` true; `ResumesAfterShot( AR10, any )` false; harness: a bare AR-10's right button does nothing and it fires with
  the unscoped tier; AR-10 + 16x: 40, 20, off; a shot at 20 keeps 20 and uses the scoped tier; a reload from 20 gives 0; AR-10 + ACOG 55, + 8x 40.
- `client/tf_accuracy_selftest.cpp`: the AR-10's mode through `AccuracyModeFor` with each item (zoomed Primary, else Secondary).
- `client/tf_meter_selftest.cpp`: the meter row compared with `METER_ZOOM_FOV` and the AR-10 sprite / sound paths instead of the AR-10 row.
- Server test build: `server/game.cpp` meter stage uses `METER_ZOOM_FOV`; `tf_test_attach` over the AR-10 with each optic.

### Existing tests that must change (BLOCKED - awaiting human confirmation)

| File | What | Why |
|---|---|---|
| `client/scope_selftest.cpp` | `TestAR10Scope` (the own-row checks, ~409-430) -> the AR-10 with an optic; lines ~926-928 (`TierFollowsZoom` / `ResumesAfterShot` of the AR-10 "own row") | D3 |
| `client/crosshair_selftest.cpp` | the AR-10 row (~389) and the scoped list (~1166) -> with an optic | D3 |
| `client/tf_player_anim_selftest.cpp` | `CheckScoped<CAR10WeaponContext>` (~193): mount an optic first | D3 |
| `client/tf_trigger_selftest.cpp` | `probe.Scope() == GetScope( WEAPON_AR10 )` (~1424) -> bare gives nullptr | D3 |
| `client/tf_weapons_selftest.cpp` | `AR10_ZOOM_FOV == 40` (~1071), the AR-10 scope row (~1136), `AR10_WEIGHT_KG 4.5` (~1072, ~1926) -> 3.9 | D3, Q2 |
| `client/tf_weapon_attach_selftest.cpp` | `ScopeFor( AR10, Acog ) == GetScope( AR10 )` (~639); `CheckZoomSpeed<CAR10...>` (~755) with the 16x | D3 |
| `client/tf_meter_selftest.cpp` | ~230-240: compared with the AR-10 row | D3 |
| `server/game.cpp` | the meter stage's "zooms to the AR-10's FOV" (`AR10_ZOOM_FOV`, ~2847) -> `METER_ZOOM_FOV` | D3 |
| `client/tf_viewmodel_style_selftest.cpp` | the pinned list gains the AR-10 | D4 |

## Files to create/change

PrimeXT: `game_shared/weapons/ar10.{h,cpp}`, `tf_scope.{h,cpp}`, `tf_weapon_attach.cpp`, `tf_dev_meter.{h,cpp}`,
`server/weapons/weapon_ar10.cpp`, `server/game.cpp` (meter stage), the tests above, `TACTICAL_FORCE.md`.
hl: `content/tactical-force/data/weapons/weapon_ar10.json`, `scripts/import-dev-assets.bat`, `CLAUDE.md` and `.claude/agents/*.md` (the patch,
after approval), the plans, the `game/primext` gitlink.

## Contract

```cpp
// tf_scope.h
bool IsZoomTierMount( int weaponId );	// AWP, Scout, AR-10 (task 111: Dragunov): no scope row; the mounted optic's zoom selects the accuracy tier
bool IsBoltActionMount( int weaponId );	// unchanged: AWP, Scout: a zoomed shot drops the zoom and it resumes after the bolt
// ar10.h
#define AR10_WEIGHT_KG	3.9f	// P15df.2: no built-in scope (the 16x weighs 0.6 kg)
// tf_dev_meter.h
#define METER_ZOOM_FOV	40	// the old AR-10 zoom the meter keeps
```

## Evidence (short, test build, own dist, `TF_LOADOUT_DIR` set)

- Screenshots: the AR-10 bare and with each optic, first person and third person (hand, back, floor); the ground and back rows.
- SP run and MP run (listen server + bots): a bare AR-10's right button (no `TFSCOPE` line), the three optics (`TFSCOPE zoom=1|2|0`), drop and
  pick-up of an AR-10 + 16x, a bot with an AR-10 variant, a Gun game roll "AR-10 (16x)", SP save / load with an AR-10 + 16x.
- **Video clips (D5, the human: "When you finish the ar-10, I need video as evidence"):** recorded by `scripts\record-clip.ps1` (ffmpeg
  `gdigrab` of the game window, with sound; `TF_FFMPEG`, `TF_AUDIO_DEVICE`) or, where the desktop cannot be captured, by `scripts\make-clip.py`
  from per-frame screenshots at `sys_timescale` 0.15 (no sound: then say so and add a second clip with sound when a capture is possible). Kept in
  `.tools\clips\p15df2\` (git-ignored, never committed), each 10-30 s, listed with its path in `evidence.md`:
  1. `ar10-firstperson.mp4`: `draw_initial` (first draw), shoot a few rounds, `reload` (rounds left), shoot to empty, `reload_empty`; with sound
     (cloth, clip out / tap / in, bolt pull / release heard).
  2. `ar10-bare-nozoom.mp4`: the bare AR-10, right button pressed several times, nothing changes; the hip crosshair.
  3. `ar10-optics.mp4`: the AR-10 with the ACOG (55), the 8x (40), the 16x (40, 20, off), a shot at 20 keeping the zoom.
  4. `16x-other-guns.mp4`: the 16x on the M4A1, the AWP (a shot at 20: the zoom drops and returns to 20 after the bolt) and the MP7.
  5. `ar10-thirdperson.mp4`: the new p_ in a bot's or a second client's hand, on the back and on the floor (bare and with the 16x).
- Self-tests pass; x64 real and test builds clean; one real-build smoke.

## Open questions (recommended defaults; the human has NOT confirmed them)

- **Q1 Does a bare AR-10 stay a sniper rifle for every rule?** Default: **yes** (magazine kind, as_ ban, Ghost ban, bot class, sustained row,
  armour ratio, cost 6). Reason: the Scout precedent (P15de R8); the rules follow the rifle, not its optic; changing them changes balance the
  human did not ask about.
- **Q2 The bare AR-10's weight.** Default: **3.9 kg** (4.5 - 0.6), so the AR-10 with the 16x weighs today's 4.5 kg and runs today's speeds.
  Reason: the Scout precedent (P15de Q4: the scope weight moves to the attachment).
- **Q3 Accuracy tiers once the zoom comes from an optic.** Default: **the zoom picks the tier with any optic** (zoomed: today's scoped tier;
  not zoomed or bare: today's unscoped tier, + 0.025), the same at 16x level 1 and 2; the sustained-fire row unchanged. Reason: this is exactly
  today's AR-10 and the Scout / AWP rule of P15de R3; a bare AR-10 is then exactly today's unzoomed AR-10.
- **Q4 Zoomed speed with two levels.** Default: **0.85 x at either level** (task 109 Q-A).
- **Q5 Old profiles with the AR-10.** Default: **load bare, nothing converted** (P15de R5). A player who wants today's AR-10 builds an AR-10 +
  16x variant. Alternative: give every saved AR-10 the 16x on load (a one-time migration in the profile loader). Reason: the precedent, and a
  silent change to a player's file is worse than a missing optic he can add in a few clicks.

## Done when

Self-tests pass in the test build; x64 real and test builds clean; the AR-10's fit, ground and back rows judged on screenshots; the five clips
recorded and listed; SP and MP runs as above; a real-build smoke clean; the `CLAUDE.md` patch ready for the human's go-ahead.
