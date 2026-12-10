# P15av: the Colt Python on the human's new v_ and p_ models and the named 11-animation set: architecture design

- **Task:** P15av (`plans/2026-12-07_2026-12-11/p15av-colt-python-named-anims/`). Feature ID: none yet (the product-owner adds a P15av entry to
  `features.md`).
- **Depends on:** P11i (the Colt Python), P15p / P15u (named 11-animation set, `TestMigratedModelsComplete`), P15r (`target_view` tilt), P13p (p_ model as
  world model, ground rows), P15ar (the latest single-weapon migration: the template for the test edits), P15au.1 (`CBasePlayerGun`; the Colt already
  derives from it). All merged. Independent of P15au.3 (the gun-state move): whichever merges second rebases; the Colt's changes here touch only its own
  files, the registry row and the self-tests listed below.
- **Branches:** fork `redplane/PrimeXT` **`tf/p15av-colt-python-named-anims`** from the **latest `tf-base-N` tag when the work starts** (`tf-base-187`
  today), PR into `master`, tag `tf-base-N+1`. hl **`features/p15av-colt-python-named-anims`** (gitlink bump, import line, data file, README, plan,
  evidence). No engine change, no mainui change.
- **Status: READY.** The human approved the requirement and the design with the request ("I only care about the final result", 2026-12-10, relayed by the
  coordinator). The existing self-test changes of section 6.2 are consequences of the migration (the same kind the human approved for P15ar); the
  developer re-lists them in the implementation plan. Defaults D1-D5 below stand unless the human objects; none blocks.
- **Author:** architect agent, 2026-12-10. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Animation lengths | Taken from the model (every migrated weapon's rule): draw 0.567 s (today the CS deploy 0.75 s), draw_initial 1.6 s, reload / reload_empty 2.853 s (today the 2.7 s constant), holster 0.433 s (today instant). The 0.75 s Half-Life cycle stays (shoot is 0.743 s, so the shot never waits for its animation). | architect (default) |
| D2 | Sounds | No change. The model's events play `weapons/bull_draw.wav` (frame 0 of the three draws) and `weapons/bull_reload.wav` (frame 4 of both reloads), the flat baked paths the P11i block already installs (the AK-47 / Dragunov precedent: a human-built model keeps its baked names). The fire sounds (`colt-python.wav`, `fire2_colt-python.wav`) and the dry click are played by code from the convention paths and are unchanged. | architect |
| D3 | Models | Both of the human's models (`build_colt-python\{v,p}_colt-python.mdl`) by **one line `call :skin colt-python`** (the skins folder name is the code, no second argument) after the pinned rows. The P11i block stays (sounds, icons, the 357mag HUD and pick-up files), its two model rows are overwritten by the skin line (the AWP / MAC-10 precedent). | architect |
| D4 | Ground row | The p_ model changed (gun bone `python`, a v_-derived gun at x0.6306): the `ground` row of `weapon_coltpython.json` is redone from `tf_dev_groundweapon_start colt-python save` and hand-tuned on screenshots (standing view and close side view). No back row (the Colt is a Secondary). | CLAUDE.md rule |
| D5 | The P14i last-shot index | The Colt is the last registry weapon with a last-shot index (3). After this task every row has -1, so `LastShotAnim()`, `PlaysLastShotAnim()`, `HoldsLastShotPose()`, the registry column `lastShotAnim` and `tf_shoot_anim::ChooseShootAnim` have **no user**. They stay (removing a registry column touches every row and the P15au.3 base move); the Colt-based behaviour test of the held pose is replaced by a check that no row declares an index (6.2). Proposed follow-up: remove the dormant P14i path (it fits P15au.3 or a small cleanup task). | architect |

## 1. Goal

The Colt Python plays the human's new right-handed v_ model with every animation found by name, lies on the ground and is held in third person with the
human's new p_ model, and a dev install gets both from `scripts\import-dev-assets.bat`; its handling does not change.

## 2. What exists today (read at `tf-base-187`)

- `game_shared/weapons/colt_python.h`: `enum coltpython_e { IDLE1 0, SHOOT1, SHOOT2, SHOOT_EMPTY, RELOAD, DRAW }` (the CS Deagle order),
  `COLTPYTHON_LAST_SHOT_ANIM = COLTPYTHON_SHOOT_EMPTY` (3), `COLTPYTHON_SHOOT_ANIM_TIME` (27 frames at 35 fps), `COLTPYTHON_SHOOT_EMPTY_ANIM_TIME` (27 at
  40), `COLTPYTHON_DEPLOY_DELAY 0.75f`, `COLTPYTHON_RELOAD_TIME 2.7f`, `COLTPYTHON_CHAMBER false`, `COLTPYTHON_EJECTS_SHELLS false`, Semi only; no
  `COLTPYTHON_NAMED_ANIMS`; the class overrides `FallbackShootAnimLength( int )`.
- `colt_python.cpp`: `Deploy` passes `COLTPYTHON_DRAW` and sets next attack +0.75 s / idle +1.5 s by hand; `PrimaryAttack` picks shoot1 / shoot2 at random
  or the P14i last-shot sequence through `LastShotAnim()` / `PlaysLastShotAnim()` and `SendShootAnim`, and sets idle +2.0 s; `Reload` passes
  `COLTPYTHON_RELOAD`; `WeaponIdle` returns on `HoldsLastShotPose()` and sends `COLTPYTHON_IDLE1` every 60 s.
- `tf_weapon_registry.cpp:45`: the Colt row ends at `COLTPYTHON_HOLD_EXT` (named-anims defaults to false).
- `client/events/coltpython_fire_event.cpp`: plays `iparam1` (the sequence the server sent) and one of the two fire sounds; no shell (the Colt ejects none).
- `scripts/import-dev-assets.bat:112-127`: the P11i block (download = `TF_COLT_ADDON_DIR`): `v_deagle.mdl` / `p_deagle.mdl` as `models\weapons\colt-python\
  {v,p}_colt-python.mdl`, `deagle-1/-2.wav`, `bull_draw.wav`, `bull_reload.wav` (flat), the CS dry click and the 640hud10/11 icons. No `call :skin colt-python`.
- `content/tactical-force/data/weapons/weapon_coltpython.json`: `ground` only (`origin [8.2, -42.8, 49.9]`, `angles [6.7, 3.2, -172.1]`), tuned on the
  Deagle p_ model.

## 3. The new models (read from `D:\big-projects\tactical-force\skins\build_colt-python`, read-only)

`v_colt-python.mdl` (59 bones, 11 sequences, read from the compiled file; length = ( frames - 1 ) / fps):

| index | name | frames | fps | length (s) | events |
|---|---|---|---|---|---|
| 0 | idle | 1 | 30 | 0 (loop) | |
| 1 | idle_empty | 1 | 30 | 0 (loop) | |
| 2 | draw | 18 | 30 | 0.5667 | 5004 @0 `weapons/bull_draw.wav` |
| 3 | draw_initial | 49 | 30 | 1.6000 | 5004 @0 `weapons/bull_draw.wav` |
| 4 | draw_empty | 18 | 30 | 0.5667 | 5004 @0 `weapons/bull_draw.wav` |
| 5 | shoot | 27 | 35 | 0.7429 | 5001 @0 option 33 |
| 6 | shoot_empty | 27 | 35 | 0.7429 | 5001 @0 option 33 |
| 7 | reload | 98 | 34 | 2.8529 | 5004 @4 `weapons/bull_reload.wav` |
| 8 | reload_empty | 98 | 34 | 2.8529 | 5004 @4 `weapons/bull_reload.wav` |
| 9 | holster | 14 | 30 | 0.4333 | |
| 10 | holster_empty | 14 | 30 | 0.4333 | |

- Attachments: 0 muzzle (`Body` 0 1.8 -13), 1 a dummy (100 -100 -100: the revolver ejects nothing), 2 `silencer_mount`, 3 `scope_mount`, 4-6 `target_view`.
  The P15r tilt applies automatically if the `target_view` bone moves in draw / reload / holster (the evidence shows it; no code either way).
- `_empty` sequences show six spent cases in the cylinder, hammer down (QC comment).
- Muzzle-flash option 33 is unchanged, so `TestMuzzleFlash`'s row `{ WEAPON_COLTPYTHON, 33, 0 }` stays true.
- `p_colt-python.mdl` (17 bones: the CS Bip01 chain to `Bip01 R Hand`, gun bone `python`, `flash`, `rounds`, mounts, `target_view`): `idle` (six live
  rounds) and `idle_empty` (six spent cases), 1 frame each; attachments 0 `flash`, 1 dummy, 2-6 as the v_ model.

## 4. Behaviour changes the human will notice

| | today (Deagle index set) | after P15av (named set, model lengths) |
|---|---|---|
| first draw | `draw`, fire after 0.75 s | `draw_initial`, fire after 1.6 s |
| later draw | `draw`, 0.75 s | `draw` 0.567 s; `draw_empty` 0.567 s when empty |
| shot | shoot1 / shoot2 at random | `shoot`; the round that empties the cylinder plays `shoot_empty` |
| after the last round | the last frame of shoot_empty is held (P14i) | `idle_empty` (six spent cases) |
| reload, rounds left / empty | 2.7 s, one animation | `reload` / `reload_empty` 2.853 s |
| switch away | instant | `holster` / `holster_empty` 0.433 s first (P15p rule) |

NPCs and the third-person reload keep `COLTPYTHON_RELOAD_TIME` 2.7 (as the Dragunov kept 3.5), so `tf_player_anim_selftest` does not change.

## 5. Design

### 5.1 `game_shared/weapons/colt_python.h` (changed)

Remove: `enum coltpython_e` (all six values), `COLTPYTHON_DEPLOY_DELAY`, the `FallbackShootAnimLength` override.
Change: `COLTPYTHON_LAST_SHOT_ANIM` -> `-1` (comment: "P14i: the named set owns the last shot (shoot_empty)"); `COLTPYTHON_SHOOT_EMPTY_ANIM_TIME` ->
`tf_shoot_anim::FrameLength( 27, 35.0f )` (the new model's shoot_empty is 35 fps); `COLTPYTHON_RELOAD_TIME 2.7f` stays, comment "the NPC / third-person
reload; the named set reads reload / reload_empty from the model"; the file header comment (P15av: the human's right-handed models, the named set).
Keep: every gameplay constant (id 26, clip 6, give 6, carry 30, ammo `357mag`, CS weight 7, weight 1.2 kg, cycle 0.75, cone, accuracy constants, punch
-10, **`COLTPYTHON_CHAMBER false`**, `COLTPYTHON_EJECTS_SHELLS false`, Semi only), `namespace coltpython` (`FireSoundForRoll`, `kFireSoundCount`).
Add (the MP5 / Dragunov pattern; values from section 3):

```cpp
// P15av: used only when the model cannot be read (the named set reads every length from the v_ model); the human's model (build_colt-python)
#define COLTPYTHON_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 27, 35.0f )	// shoot (unchanged value, 0.7429 s)
#define COLTPYTHON_SHOOT_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 27, 35.0f )	// shoot_empty (was 27 at 40 fps on the Deagle model)
#define COLTPYTHON_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 18, 30.0f )	// draw, draw_empty: 0.5667 s
#define COLTPYTHON_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 49, 30.0f )	// draw_initial: 1.6 s
#define COLTPYTHON_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 98, 34.0f )	// reload, reload_empty: 2.8529 s
#define COLTPYTHON_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 14, 30.0f )	// holster, holster_empty: 0.4333 s
// P15av: the Colt Python runs on the named 11-animation set (tf_weapon_anim.h), found by name in the human's right-handed v_ model (build_colt-python).
// The index enum of the old CS Deagle model is gone. The model plays weapons/bull_draw.wav and weapons/bull_reload.wav from baked paths.
#define COLTPYTHON_NAMED_ANIMS	true
```

Class `CColtPythonWeaponContext`: replace `float FallbackShootAnimLength( int iAnim ) const override;` with
`float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// P15av: used when the model cannot be read`. Every other member unchanged.

### 5.2 `game_shared/weapons/colt_python.cpp` (changed; copy `hk_usp.cpp` where the shape matches)

- `Deploy()`: `return DefaultDeploy( TF_WEAPON_MODEL( COLTPYTHON_CODE, "v" ), COLTPYTHON_P_MODEL, tf_weapon_anim::kFromSet, COLTPYTHON_HOLD_EXT );`
  The hand-set next attack (+0.75) and idle (+1.5) lines go: the draw length sets both.
- `PrimaryAttack()`: unchanged except the animation. After `m_iClip--`: `const int anim = SendNamedShootAnim( m_iClip == 0 );` replaces the
  `LastShotAnim()` / `PlaysLastShotAnim()` / random shoot1-2 / `SendShootAnim` lines; `params.iparam1 = anim;` stays (the event plays the named index); the
  `m_flTimeWeaponIdle = ... + 2.0f` line goes (the idle is due when the shot animation ends, the USP P15p rule). Spread, bullet, punch, volume, flash, the
  0.75 s cycle and the dry click stay exactly as they are.
- `FallbackAnimLength( Role r )`: Draw, DrawEmpty -> `COLTPYTHON_DRAW_ANIM_TIME`; DrawInitial -> `COLTPYTHON_DRAW_INITIAL_ANIM_TIME`; Shoot ->
  `COLTPYTHON_SHOOT_ANIM_TIME`; ShootEmpty -> `COLTPYTHON_SHOOT_EMPTY_ANIM_TIME`; Reload, ReloadEmpty -> `COLTPYTHON_RELOAD_ANIM_TIME`; Holster,
  HolsterEmpty -> `COLTPYTHON_HOLSTER_ANIM_TIME`; default (idle) -> 0 (the MP5 switch).
- `Reload()`: `DefaultReload( COLTPYTHON_MAX_CLIP, tf_weapon_anim::kFromSet, COLTPYTHON_RELOAD_TIME );` (the chamber rule is the base's: `false` -> 6,
  never 7; reload_empty is chosen from an empty cylinder by the shared rule).
- `WeaponIdle()`: `ResetEmptySound(); NamedWeaponIdle();` (no `HoldsLastShotPose`, no index).
- `#include "weapons/tf_semiauto.h"` stays (trigger latch); `tf_shoot_anim.h` stays (`FrameLength`).

### 5.3 `game_shared/weapons/tf_weapon_registry.cpp` (changed)

The Colt row gains the field: `..., COLTPYTHON_LAST_SHOT_ANIM, COLTPYTHON_HOLD_EXT, COLTPYTHON_NAMED_ANIMS },	// P15av: the named set`.

### 5.4 `client/events/coltpython_fire_event.cpp`

No code change (it plays `iparam1`, now the named index). The comment on `EV_WeaponAnimation` may say "the named-set index (P15av)".

### 5.5 `scripts/import-dev-assets.bat` (hl, changed)

- After `call :skin knife` (the last skin line), add:
  `rem 2026-12-10 (P15av): the Colt Python v_ and p_ models on the named 11-animation set (build_colt-python\{v,p}_colt-python.mdl, right-handed), over the P11i download's Deagle-reskin models above; the models play weapons\bull_draw.wav and bull_reload.wav (installed above)`
  `call :skin colt-python`
- The P11i block comment gains: "Its v_ and p_ models are replaced by the human's (the `call :skin colt-python` line at the end, P15av); the sounds,
  icons and the 357mag files are still used." The pinned file total (303 before P15aw) does not change (`:skin` lines are not counted).

### 5.6 `content/tactical-force/data/weapons/weapon_coltpython.json` (hl, changed)

`ground` row redone on the new p_ model: start `tf_dev_groundweapon_start colt-python save`, then `tf_dev_groundweapon_id` / `_ofs` / `_ang` and
`tf_dev_groundweapon_print save`, judged on a standing-view and a close side-view screenshot (old-vs-new side by side in the evidence). Schema unchanged
(`version 1`, `class weapon_coltpython`, `ground { origin, angles }`); no `backWeapon` (a Secondary).

### 5.7 Unchanged on purpose

The server entity `server/weapons/weapon_coltpython.cpp` (precaches the v_ / p_ paths: unchanged), the FGD (no new weapon), the loadout catalogue row,
`tf_accuracy` (Pistol profile), `tf_armoury` (item 29), `tf_carry`, `tf_ballistics`, bot loadout, `tf_occlusion` (pistol row), the event script, the HUD
sprite txt, the fire / dry sounds.

### 5.8 Documentation

- `game/primext/TACTICAL_FORCE.md`, Colt Python section: a P15av bullet (the human's v_ and p_ models, the named set, the model lengths of section 4, the
  baked bull_* sounds, NPC reload stays 2.7 s); the last-shot list ("the Colt keeps its P14i index") corrected: no weapon declares a P14i index any more.
- `README.md`, Colt Python section: "Since P15av its models are the human's (`build_colt-python`, `call :skin colt-python`) on the named 11-animation set".

## 6. Tests to define

No unit-test runner: the tests are the in-game self-test suites of the test build (`tf_*_selftest`) plus the evidence runs. No database, no endpoint.

### 6.1 New tests

- **`client/tf_weapon_anim_selftest.cpp` `TestColtPythonNamedSet()`** (copy `TestDragunovNamedSet`; called after it, `// P15av`):
  - probe `CColtPythonWeaponContext`: `UsesNamedAnims()`; `FallbackAnimLength` per role: Draw and DrawEmpty 17/30, DrawInitial 48/30, Shoot and
    ShootEmpty 26/35, Reload and ReloadEmpty 97/34, Holster and HolsterEmpty 13/30, Idle 0 (every branch of the switch).
  - installed model (SKIP line when `v_colt-python.mdl` is not installed): the ten lengths of section 3 within 1 ms, found by label.
- **`client/tf_weapons_selftest.cpp`** (the Colt constants block, line ~654): `COLTPYTHON_NAMED_ANIMS && COLTPYTHON_LAST_SHOT_ANIM == -1 &&
  FindByCode( COLTPYTHON_CODE )->namedAnims`, plus the unchanged `!COLTPYTHON_CHAMBER`, `!COLTPYTHON_EJECTS_SHELLS`, clip 6, id 26.
- **`client/tf_trigger_selftest.cpp` `TestColtPythonNamedContext()`** (a sim on the client layer with no readable model, so the fallbacks drive the timing;
  the `LastShotSim` / MAC-10 sim pattern):
  - the first `Deploy()` sets the player's next attack to `COLTPYTHON_DRAW_INITIAL_ANIM_TIME` (+-1 frame), a second deploy to `COLTPYTHON_DRAW_ANIM_TIME`;
  - after a shot, `m_flShootAnimEnd` equals `COLTPYTHON_SHOOT_ANIM_TIME` (+-1 frame) and the next shot comes at 0.75 s;
  - reload from 3 rounds completes in `COLTPYTHON_RELOAD_ANIM_TIME` to **6** (not 7); from 0 to 6; with 6 loaded or no reserve it is refused (the
    revolver branches of the chamber rule);
  - on the round that empties the cylinder `!PlaysLastShotAnim() && !HoldsLastShotPose()` (the P14i path is not used any more, D5).
- `TestMigratedModelsComplete` covers the installed model automatically once the registry row says `namedAnims` (no edit).
- `TestGroundDataFiles`, `TestGroundModelSingleSource` pass with the retuned ground row (no edit).

### 6.2 Existing tests that must change (consequences of the migration; approved with the design, re-listed by the developer in the plan)

| file : line (`tf-base-187`) | test | change | why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp:654-655` | Colt constants | drop `COLTPYTHON_DRAW == 5 && COLTPYTHON_RELOAD == 4` from the check and its message; add the named-set check of 6.1 | the index enum is removed (CLAUDE.md: no index enums) |
| `client/tf_trigger_selftest.cpp:603-605` | fallback constants | Colt `0.7429 / 0.6500` -> `0.7429 / 0.7429` (message too) | the new model's shoot_empty is 35 fps |
| `client/tf_trigger_selftest.cpp:612-613` | installed-model length rows | the two Colt rows become label rows `{ COLTPYTHON_CODE, 0, 0, COLTPYTHON_SHOOT_ANIM_TIME, "Colt shoot", "shoot" }` and the same with `"shoot_empty"` | indices 1-3 are no longer the shoot sequences (5-6 now) |
| `client/tf_trigger_selftest.cpp:2540` | `TestLastShotRegistry` rows | `{ WEAPON_COLTPYTHON, 3, ... }` -> `-1` | D5 |
| `client/tf_trigger_selftest.cpp:2552-2553` | `TestLastShotRegistry` | message "Colt 3 (shoot_empty)" -> "every row -1 (P15av: the Colt joins the named set)"; `COLTPYTHON_LAST_SHOT_ANIM == COLTPYTHON_SHOOT_EMPTY` -> `== -1` | D5 |
| `client/tf_trigger_selftest.cpp:3200-3204` | `TestLastShotContext` | the `LastShotPistolChecks<CColtPythonWeaponContext>( ..., COLTPYTHON_SHOOT_EMPTY, COLTPYTHON_IDLE1, ... )` call goes (the enum is gone and no weapon holds a P14i pose); it is replaced by "no registry row declares a last-shot index (every `lastShotAnim == -1`)". The `LastShotPistolChecks` template has no caller left and is removed with it | D5 |
| `client/tf_weapon_anim_selftest.cpp:568-575` | `TestNonMigratedUnchanged` | `WEAPON_COLTPYTHON` joins the migrated list ("P15av: the Colt Python" in the comment and message); the non-migrated probe moves from the Colt to `CC4WeaponContext` (no named set, `HolsterLength() == 0`, `StartHolster()` refuses). If the C4 does not meet one of the three, the developer stops and reports instead of editing further | the Colt joins the named set; the C4 is the one shipped weapon with no animation set |

Untouched: `TestMuzzleFlash` (option 33), the prediction switch test (`tf_weapon_anim_selftest.cpp:620-672`, the Colt is only a switch target id),
`tf_player_anim_selftest` (reload 2.7 unchanged), crosshair / accuracy / ground-reload tests (they use the id or the profile), `TestChamberRule` (still a
no-chamber exception), `TestLastShotInstalledModels` (skips named rows with a NOTE line).

## 7. Files to create / change

Fork (`game/primext`, branch `tf/p15av-colt-python-named-anims`):
- `game_shared/weapons/colt_python.h`, `game_shared/weapons/colt_python.cpp`, `game_shared/weapons/tf_weapon_registry.cpp`
- `client/events/coltpython_fire_event.cpp` (comment only, optional)
- `client/tf_weapons_selftest.cpp`, `client/tf_trigger_selftest.cpp`, `client/tf_weapon_anim_selftest.cpp`
- `TACTICAL_FORCE.md`

hl (branch `features/p15av-colt-python-named-anims`):
- `game/primext` gitlink -> the new tag
- `scripts/import-dev-assets.bat`, `content/tactical-force/data/weapons/weapon_coltpython.json`, `README.md`
- `plans/2026-12-07_2026-12-11/p15av-colt-python-named-anims/implementation-plan.md` and `evidence/`

Never committed: anything from `build_colt-python` (models, SMDs, BMPs, QCs, scripts).

## 8. Contract (signatures)

```cpp
// colt_python.h
class CColtPythonWeaponContext : public CBasePlayerGun
{
public:
	CColtPythonWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// unchanged: CBasePlayerGun( layer, COLTPYTHON_CHAMBER, COLTPYTHON_EJECTS_SHELLS, COLTPYTHON_TRIGGER_MODES )
	int iItemSlot() override { return 2; }				// unchanged
	int GetItemInfo( ItemInfo *p ) const override;			// unchanged (slot 1, position 1)
	bool Deploy() override;						// DefaultDeploy( v, COLTPYTHON_P_MODEL, tf_weapon_anim::kFromSet, COLTPYTHON_HOLD_EXT )
	const char *PlayerWeaponModel() const override;			// unchanged
	float WeightKg() const override;				// unchanged
	void PrimaryAttack() override;					// SendNamedShootAnim( m_iClip == 0 )
	void SecondaryAttack() override {}
	void Reload() override;						// DefaultReload( COLTPYTHON_MAX_CLIP, tf_weapon_anim::kFromSet, COLTPYTHON_RELOAD_TIME )
	void WeaponIdle() override;					// ResetEmptySound(); NamedWeaponIdle();
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// NEW (replaces FallbackShootAnimLength)
	const char *EmptySound() const override;			// unchanged
	uint16_t m_usFireColtPython;
};
// registry row
{ COLTPYTHON_CODE, "weapon_coltpython", WEAPON_COLTPYTHON, "COLT PYTHON", COLTPYTHON_TRIGGER_MODES, WeaponClass::Pistol, COLTPYTHON_P_MODEL,
  COLTPYTHON_WEIGHT_KG, COLTPYTHON_LAST_SHOT_ANIM /* -1 */, COLTPYTHON_HOLD_EXT, COLTPYTHON_NAMED_ANIMS },
```

- **Database changes:** none. **API changes:** none (no new network field; the named index travels in the existing `weaponanim` / event `iparam1`).
- **Environment variables:** none new (`TF_SKINS_DIR`, default `D:\big-projects\tactical-force\skins`, and `TF_COLT_ADDON_DIR` already exist; evidence
  runs set `TF_LOADOUT_DIR` to a scratch folder and `TF_EXPECT_KIND=test`).

## 9. Evidence plan (SP and MP the same; worktree install, never the human's `dist\x64`)

1. Test build (`scripts\build-game.bat x64 test`) into the worktree install, `import-dev-assets.bat` shows `skin colt-python: v_colt-python.mdl copied`
   and `p_colt-python.mdl copied`; every self-test suite passes (`evidence/log-selftests.txt`), `TestMigratedModelsComplete` and `TestColtPythonNamedSet`
   not skipped.
2. SP (`de_dust2_cz`, a scratch profile whose Secondary is the Colt and Primary the MP5, or `tf_test_give weapon_coltpython`) and MP (`+maxplayers 4`,
   listen server and a second client), `developer 2` `TFWANIM` lines: first draw = 3 draw_initial, later = 2 draw; a shot = 5 shoot; the 6th = 6 shoot_empty,
   then 1 idle_empty; reload with rounds left = 7 (to 6), from empty = 8 (to 6, never 7); switching to the carried primary plays 9 holster (10 when empty)
   then the primary's draw; draw back = 2 (4 when empty). `evidence/log-play-sp.txt`, `log-play-mp.txt` (the non-trivial switch case, another weapon
   carried, in both modes).
3. Screenshots (1600x900 via `run.bat`, no mouse capture): first-person idle, a reload frame (tilt if the bone moves), the empty pose after the 6th round;
   third person holding the Colt (second client's view in MP); ground: standing view and close side view, old row vs new row side by side.
4. Real build (`scripts\build-game.bat x64`) SP and MP smoke: draw, fire, both reloads, no `Host_Error` (`evidence/real-build-*-smoke.txt`).

## 10. Done when

The fork PR is merged and tagged; the hl PR bumps the gitlink with the import line, the ground row, README and evidence; the x64 test and real builds are
clean; every self-test suite passes; the SP and MP logs show every named sequence at the right moment and the revolver reload (6, never 7); conventions
met (no index enum, `kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`, `FallbackAnimLength`, `COLTPYTHON_NAMED_ANIMS true`, `COLTPYTHON_CHAMBER false`,
`call :skin colt-python`, no third-party file committed).

## 11. Points the human may revisit (defaults applied; none blocks)

- **Q1 lengths (D1):** draw 0.567 s, draw_initial 1.6 s, reload 2.853 s, holster 0.433 s from the model. Alternative: change the fps in the QC.
- **Q2 the dormant P14i path (D5):** remove it in a follow-up (proposed) or keep it.
