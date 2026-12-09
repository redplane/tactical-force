# P15ar: Dragunov on the human's new v_ model and the named 11-animation set: architecture design

- **Task:** P15ar (`plans/2026-12-07_2026-12-11/p15ar-dragunov-named-anims/`). Feature ID: none yet (the product-owner adds a P15ar entry to
  `features.md`, as for P15an).
- **Depends on:** P13d (the Dragunov, tf-base-54), P15u / P15p (named 11-animation set, `TestMigratedModelsComplete`), P15ab (the AR-10 on the named
  set: the template, the same weapon shape: `CScopedWeaponContext`, Semi only, one zoom level, a shot keeps the zoom), P15am / P15an (the latest
  single-weapon migrations: shell offset constants, test edits, import line), P15r (`target_view` tilt), P15v (chamber default), P12q (scope framework).
  All merged. Fork branch **`tf/p15ar-dragunov-named-anims`** from **`tf-base-178`** (the latest tag, 2026-12-09), tag **`tf-base-179`**. hl branch
  **`features/p15ar-dragunov-named-anims`** (bumps `game/primext` to `tf-base-179`, the import line, README, the plan and evidence).
- **Status:** **CONFIRMED (not blocked), human 2026-12-09.** The human accepted the design and every default: the six existing self-test changes
  of section 6.2 are approved, Q1 accept the model's reload lengths (1.92 s / 2.68 s empty), Q2 accept the model's draw lengths (draw_initial 1.4 s,
  draw 1.067 s), Q3 keep the baked flat `weapons/g3sg1_*.wav` paths, Q4 start the shell offsets at -8 / 4 / 6 and tune by eye on first-person
  screenshots, with before / after frames in the PR.
- **Author:** architect agent, 2026-12-09. No production code here.

## 1. Goal

The Dragunov plays the human's new right-handed v_ model with every animation found by name (the named 11-animation set), and a dev install gets that
model from `scripts\import-dev-assets.bat`; nothing else about the weapon changes.

## 2. What exists today (read at tf-base-178)

- `game_shared/weapons/dragunov.h`: `enum dragunov_e { IDLE 0, SHOOT1, SHOOT2, RELOAD, DRAW }` (the CS G3SG1 order), `DRAGUNOV_SHOOT_ANIM_TIME`
  (32 frames at 30 fps), `DRAGUNOV_DEPLOY_DELAY` 0.75, `DRAGUNOV_IDLE_AFTER_SHOT` 1.8, `DRAGUNOV_IDLE_TIME` 60, `DRAGUNOV_RELOAD_TIME` 3.5,
  `DRAGUNOV_LAST_SHOT_ANIM -1`, `DRAGUNOV_CHAMBER true`. No `DRAGUNOV_NAMED_ANIMS`.
- `dragunov.cpp`: `Deploy` passes `DRAGUNOV_DRAW` and sets next attack +0.75 s / idle +1.5 s by hand; `PrimaryAttack` picks shoot1 or shoot2 at random
  through `tf_shoot_anim::ChooseShootAnim` and `SendShootAnim`; `Reload` passes `DRAGUNOV_RELOAD` and 3.5 s; `WeaponIdle` uses `HoldsLastShotPose` and
  `DRAGUNOV_IDLE`; it overrides `FallbackShootAnimLength`.
- `tf_weapon_registry.cpp`: the Dragunov row has no named-anims field (defaults to false).
- `client/events/dragunov_fire_event.cpp`: inline shell offsets (up -8, forward 4, right 6), `iparam1` = the sequence the server sent.
- `scripts/import-dev-assets.bat`: the P13d block (lines 686-727) installs the download's `Model-1\v_g3sg1.mdl` as `models\weapons\dragunov\v_dragunov.mdl`
  and `p_g3sg1.mdl` as `p_dragunov.mdl` (pinned hashes, all or nothing), plus the CS `g3sg1_clipout.wav`, `g3sg1_clipin.wav` and `g3sg1_slide.wav`
  (installed as `g3sg1_boltpull.wav`) at the flat paths `sound\weapons\g3sg1_*.wav` the old model's events used (OQ-D6). No `call :skin dragunov` line.
- `content/tactical-force/data/weapons/weapon_dragunov.json`: back and ground rows for the download's p_ model (unchanged here: the p_ model does not change).

## 3. The new model (read from `D:\big-projects\tactical-force\skins\build_dragunov`, read-only)

Sequence order (QC order) and lengths (`tf_shoot_anim::FrameLength( frames, fps )` = ( frames - 1 ) / fps; frame counts from the SMDs, total 380 as in
`v_compile.log`):

| index | name | frames | fps | length (s) | events |
|---|---|---|---|---|---|
| 0 | idle | 1 | 30 | 0 (loop) | |
| 1 | idle_empty | 1 | 30 | 0 (loop) | |
| 2 | draw | 33 | 30 | 1.0667 | |
| 3 | draw_initial | 43 | 30 | 1.4000 | 5004 @11 `weapons/g3sg1_boltpull.wav` |
| 4 | draw_empty | 33 | 30 | 1.0667 | |
| 5 | shoot | 32 | 30 | 1.0333 | 5001 @0 option 22 (muzzle flash) |
| 6 | shoot_empty | 32 | 30 | 1.0333 | 5001 @0 option 22 |
| 7 | reload | 74 | 38 | 1.9211 | 5004 @16 `g3sg1_clipout`, @42 `g3sg1_clipin` |
| 8 | reload_empty | 103 | 38 | 2.6842 | as reload, plus @67 `g3sg1_boltpull` |
| 9 | holster | 14 | 30 | 0.4333 | |
| 10 | holster_empty | 14 | 30 | 0.4333 | |

- **target_view:** the `target_view` bone moves on every frame of draw, draw_initial, reload, reload_empty and holster, and is still in shoot: the P15r
  tilt applies automatically during draw, reload and holster (no code). (Unlike the P15u AK-47, whose bone did not move.)
- **Attachments:** 0 muzzle and 1 shell ejection on `Body` (as the CLAUDE.md rule), then `silencer_mount` and three `target_view` points. Nothing reads
  attachment 2 to 5 for the Dragunov.
- **Muzzle flash option 22** is unchanged from the old model, so `TestMuzzleFlash`'s row `{ WEAPON_DRAGUNOV, 22, 2 }` stays true.
- **Sounds:** the events use exactly the three flat paths the P13d block already installs (`sound\weapons\g3sg1_clipout.wav`, `g3sg1_clipin.wav`,
  `g3sg1_boltpull.wav`). They do not follow the weapon-asset layout (`sound/weapons/dragunov/<role>_dragunov.wav`), but they are baked into the model,
  and the precedent for a human-built model with baked CS names is to keep them (AK-47 P15u `weapons/ak47_*.wav`, AR-10 P15ab `weapons/sbr_*.wav`,
  MAC-10 P15an `weapons/mac10_*.wav`). **No sound row changes** (Q3 offers the alternative). The fire, dry-fire and zoom sounds are played by code from
  the conventional paths and are unchanged.
- The shot sequences' length equals today's fallback (31 / 30 = 1.0333 s), so the reload block after a shot does not change.

## 4. Behaviour changes the human will notice (all follow from "lengths come from the model", the rule of every migrated weapon)

| | today (index set) | after P15ar (named set, model lengths) |
|---|---|---|
| first draw | `draw`, fire after 0.75 s | `draw_initial` (bolt pull sound), fire after 1.4 s |
| later draw | `draw`, 0.75 s | `draw` 1.067 s; `draw_empty` 1.067 s when empty |
| shot | shoot1 / shoot2 at random | `shoot`; the round that empties the magazine plays `shoot_empty` |
| idle | `idle` 1.8 s after a shot, then every 60 s; the empty pose otherwise held | `idle` / `idle_empty` when the shot animation ends |
| reload, rounds left | 3.5 s (CS G3SG1) | `reload` 1.92 s |
| reload, empty | 3.5 s | `reload_empty` 2.68 s (with the bolt pull) |
| switch away | instant | `holster` / `holster_empty` 0.433 s first (P15p rule) |

The reload becoming 1.6 s / 0.8 s faster than the CS 3.5 s is the one gameplay-visible change (Q1). NPCs and the third-person reload keep
`DRAGUNOV_RELOAD_TIME` 3.5 (as the AR-10 kept its 3.35), so `tf_npc_weapon` and `TestNpcWeaponSpecs` do not change.

## 5. Design

### 5.1 `game_shared/weapons/dragunov.h` (changed)

Remove: `enum dragunov_e` (all five values), `DRAGUNOV_DEPLOY_DELAY`, `DRAGUNOV_IDLE_AFTER_SHOT`, `DRAGUNOV_IDLE_TIME`, the `#include
"weapons/tf_shoot_anim.h"` only if nothing else in the header needs it (it does: `FrameLength`; keep it), the `FallbackShootAnimLength` override.

Keep unchanged: every gameplay constant (id 24, clip 10, give 10, carry 30, ammo `762nato`, weight, damage, cycle 0.25, zoom FOV 40,
`DRAGUNOV_RELOAD_TIME 3.5f` (now: the fallback and the NPC / third-person reload, comment updated), dry delay, distance, spread and settle constants,
kick, sustained 65 / 5 / 1.5, **`DRAGUNOV_CHAMBER true`**, `DRAGUNOV_EJECTS_SHELLS true`, Semi only, `DRAGUNOV_LAST_SHOT_ANIM -1`), the
`dragunov::SpeedPenaltyFor` helper.

Add (AR-10 P15ab pattern; values from section 3):

```cpp
// P15ar: used only when the model cannot be read (the named set reads every length from the v_ model); the human's model (build_dragunov)
#define DRAGUNOV_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 32, 30.0f )	// shoot (unchanged value, 1.0333 s)
#define DRAGUNOV_SHOOT_EMPTY_ANIM_TIME		tf_shoot_anim::FrameLength( 32, 30.0f )	// shoot_empty
#define DRAGUNOV_DRAW_ANIM_TIME			tf_shoot_anim::FrameLength( 33, 30.0f )	// draw, draw_empty (1.0667 s)
#define DRAGUNOV_DRAW_INITIAL_ANIM_TIME		tf_shoot_anim::FrameLength( 43, 30.0f )	// draw_initial (1.4 s)
#define DRAGUNOV_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 74, 38.0f )	// reload (1.9211 s)
#define DRAGUNOV_RELOAD_EMPTY_ANIM_TIME		tf_shoot_anim::FrameLength( 103, 38.0f )	// reload_empty (2.6842 s)
// P15ar: the Dragunov runs on the named 11-animation set (tf_weapon_anim.h), found by name in the human's right-handed v_ model (build_dragunov).
// The index enum of the old CS G3SG1 model is gone. The model plays weapons/g3sg1_{clipout,clipin,boltpull}.wav from baked paths.
#define DRAGUNOV_NAMED_ANIMS	true
// P11h / P15ar: the shell leaves the ejection port at this offset from the eye (up, forward, right), tuned by eye on the right-handed model
#define DRAGUNOV_SHELL_UP	-8.0f	// start values = today's inline offsets; the developer tunes them on a first-person screenshot (Q4)
#define DRAGUNOV_SHELL_FORWARD	4.0f
#define DRAGUNOV_SHELL_RIGHT	6.0f
```

Class `CDragunovWeaponContext`: replace `float FallbackShootAnimLength( int iAnim ) const override;` with
`float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// P15ar: used when the model cannot be read`. Every other member unchanged.

### 5.2 `game_shared/weapons/dragunov.cpp` (changed; copy `ar10.cpp` line for line where the shape matches)

- `Deploy()`: `DefaultDeploy( TF_WEAPON_MODEL( DRAGUNOV_CODE, "v" ), DRAGUNOV_P_MODEL, tf_weapon_anim::kFromSet, DRAGUNOV_HOLD_EXT )`, then
  `ScopedDeploy()`, return true. The hand-set next attack (+0.75) and idle (+1.5) lines go: the draw length sets both.
- `PrimaryAttack()`: unchanged except the animation: `const int anim = SendNamedShootAnim( m_iClip == 0 );` (after `m_iClip--`) replaces
  `ChooseShootAnim` / `SendShootAnim`; `params.bparam1 = ( m_iClip == 0 ) ? 1 : 0;` (the AR-10's; the Dragunov event ignores it, see 5.4);
  the `m_flTimeWeaponIdle = ... + DRAGUNOV_IDLE_AFTER_SHOT` line goes (the idle is due when the shot animation ends). Spread, `ScopedShot`, the bullet,
  the event, the cycle 0.25 and the CS kick stay exactly as they are.
- `FallbackAnimLength( Role r )`: Draw, DrawEmpty -> `DRAGUNOV_DRAW_ANIM_TIME`; DrawInitial -> `DRAGUNOV_DRAW_INITIAL_ANIM_TIME`; Shoot ->
  `DRAGUNOV_SHOOT_ANIM_TIME`; ShootEmpty -> `DRAGUNOV_SHOOT_EMPTY_ANIM_TIME`; Reload -> `DRAGUNOV_RELOAD_ANIM_TIME`; ReloadEmpty ->
  `DRAGUNOV_RELOAD_EMPTY_ANIM_TIME`; default (idle, holster) -> 0.
- `Reload()`: the `CanReload` guard and `ScopedReload()` stay; `DefaultReload( DRAGUNOV_MAX_CLIP, tf_weapon_anim::kFromSet, DRAGUNOV_RELOAD_TIME )`.
  The chamber rule is the base's (`DRAGUNOV_CHAMBER` passed to the constructor): 10 + 1 with a round left, 10 from empty.
- `WeaponIdle()`: `ResetEmptySound(); NamedWeaponIdle();` (no `HoldsLastShotPose`, no index).
- The includes of `tf_shoot_anim.h` for `ChooseShootAnim` may go if unused; `tf_semiauto.h`, `tf_scope.h`, `tf_accuracy.h`, `tf_reload.h` stay.

### 5.3 `game_shared/weapons/tf_weapon_registry.cpp` (changed)

The Dragunov row gains the named-anims field: `..., DRAGUNOV_LAST_SHOT_ANIM, DRAGUNOV_HOLD_EXT, DRAGUNOV_NAMED_ANIMS },	// P15ar: the named set`.
This makes `UsesNamedAnims()` true (the holster-before-switch rule, `TestMigratedModelsComplete`, `TestLastShotInstalledModels` NOTE line).

### 5.4 `client/events/dragunov_fire_event.cpp` (changed)

`shellOrigin = GetOrigin() + up * DRAGUNOV_SHELL_UP + forward * DRAGUNOV_SHELL_FORWARD + right * DRAGUNOV_SHELL_RIGHT;	// P15ar: the offsets are in dragunov.h (the right-handed model)`
and the stale "the view model is always mirrored (P11g)" comment goes. The shell is ejected on every round including the last (semi-automatic: the
action cycles on the last round, unlike the Scout's P15ap bolt). The event still sends `iparam1` to `EV_WeaponAnimation`; that is now the named index.

### 5.5 `scripts/import-dev-assets.bat` (hl, changed)

- After the `call :skin famas-g2` / `mac-10` lines, add:
  `rem 2026-12-09 (P15ar): the Dragunov v_ model on the named 11-animation set (build_dragunov\v_dragunov.mdl), over the download's Model-1 v_ model above; the skins folder has no p_dragunov.mdl, so that line prints SKIP and the download's p_ stays`
  `call :skin dragunov`
  (skins folder name = code, so no second argument).
- The P13d block stays as is (it still installs the download's v_ model first, then `:skin` overwrites it; its p_ model, the g3sg1 sounds, icons,
  reticle, shell and pick-up pair are still needed). Update its comment: "Its v_ model is replaced by the human's (the `call :skin dragunov` line at the
  end, P15ar); the human's model plays the same three baked `weapons\g3sg1_*.wav` paths". The file count (282) does not change (`:skin` lines are not
  counted).

### 5.6 Unchanged on purpose

p_ model, `weapon_dragunov.json` (back and ground rows), the FGD (no new weapon), the loadout catalogue row, `tf_npc_weapon`, `tf_accuracy`, `tf_scope`,
`tf_carry`, `tf_armoury`, bot loadout, server entity `server/weapons/weapon_dragunov.cpp` (precaches the v_ model by path: unchanged), the event script.

### 5.7 Documentation

- `game/primext/TACTICAL_FORCE.md` Dragunov section: a P15ar bullet (named set, lengths from the model: draw 1.067 / draw_initial 1.4 / reload 1.92 /
  reload_empty 2.68 / holster 0.433, NPC reload stays 3.5; the human's v_ model, target_view tilt; the baked g3sg1 sounds); the "Reload 3.5 s (the model's
  is 2.684 s)" line and the last-shot list (line 937, "AR-10, AUG A1, AWP, Dragunov ... have no such sequence") corrected; the Tests line gains
  `TestDragunovNamedSet`.
- `README.md` Dragunov section: "Since P15ar its v_ model is the human's right-handed model (`build_dragunov`, installed by `call :skin dragunov`) on the
  named 11-animation set". Also correct the stale "move speed 210 (150 zoomed)" to the real-unit 129.9 u/s (90.6 zoomed) (2026-12-05 speeds).

## 6. Tests to define

There is no unit-test runner; the tests are the in-game self-test suites of the test build (`tf_*_selftest` console commands), plus the evidence
runs. No database, no endpoints, so no host smoke test beyond the game runs.

### 6.1 New tests

- **`client/tf_weapon_anim_selftest.cpp` `TestDragunovNamedSet()`** (copy `TestScoutNamedSet` / `TestM4A1NamedSet`; call it in `WeaponAnimSelfTest_f`
  after `TestScoutNamedSet`, `// P15ar`):
  - probe `CDragunovWeaponContext`: `UsesNamedAnims()`; `FallbackAnimLength` per role: Draw and DrawEmpty 32/30, DrawInitial 42/30, Shoot and
    ShootEmpty 31/30, Reload 73/38, ReloadEmpty 102/38, Idle and Holster 0 (every branch of the switch).
  - installed model (SKIP line when `v_dragunov.mdl` is not installed): draw 1.067, draw_initial 1.4, draw_empty 1.067, shoot 1.033, shoot_empty 1.033,
    reload 1.921, reload_empty 2.684, holster 0.433, holster_empty 0.433 (within 1 ms), found by label.
- **`client/tf_weapons_selftest.cpp` `TestDragunov`**: `DRAGUNOV_NAMED_ANIMS && DRAGUNOV_LAST_SHOT_ANIM == -1 && FindByCode( DRAGUNOV_CODE )->namedAnims`
  (the AR-10 line 978 pattern); `DRAGUNOV_SHOOT_EMPTY_ANIM_TIME` 31/30; `DRAGUNOV_SHELL_*` are finite and the right offset is positive (the port is on the
  right).
- **`client/tf_trigger_selftest.cpp` `TestDragunovContext`** (DragunovSim, no readable model, so the fallbacks drive the timing), new checks:
  - after a shot, `m_flShootAnimEnd` equals `DRAGUNOV_SHOOT_ANIM_TIME` (+-1 frame), so a reload pressed during it waits for it (the P12i block). Which
    role a shot picks (shoot / shoot_empty) is the shared `ShootRole` rule, already covered by `TestAnimRoles`; the sims cannot read the sent sequence,
    so the per-weapon proof of shoot_empty on the last round is the SP / MP play log (section 9).
  - deploy: the first `Deploy()` sets the player's next attack to `DRAGUNOV_DRAW_INITIAL_ANIM_TIME` (+-1 frame), a second deploy to
    `DRAGUNOV_DRAW_ANIM_TIME`.
  - tactical reload completes in `DRAGUNOV_RELOAD_ANIM_TIME` (+-1 frame) to 11; empty reload in `DRAGUNOV_RELOAD_EMPTY_ANIM_TIME` to 10 (the chamber
    rule, both branches).
- `TestMigratedModelsComplete` covers the installed model automatically once the registry row says `namedAnims` (no edit).

### 6.2 Existing tests that must change (this is why the task is BLOCKED until the human confirms)

| file : line (tf-base-178) | test | change | why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp:1215` | `TestDragunov` constants | drop `Near( DRAGUNOV_DEPLOY_DELAY, 0.75f )` from the check and its message | the constant is removed: the draw length comes from the model |
| `client/tf_weapons_selftest.cpp:1221` | `TestDragunov` "sequence enum" | replace with the named-set check of 6.1 | the index enum is removed (CLAUDE.md: no index enums) |
| `client/tf_weapons_selftest.cpp:1222` | fallback shoot 1.033 s | keep the value, add shoot_empty to the check and message | same length on the new model |
| `client/tf_trigger_selftest.cpp:2005-2007` | `TestDragunovContext` `FallbackShootAnimLength( DRAGUNOV_SHOOT1 ... DRAW )` | replace with `FallbackAnimLength( Role::... )` per role (FAMAS P15am pattern) | the override and the enum are gone |
| `client/tf_trigger_selftest.cpp:2087-2108` | `TestDragunovModelLength` | look up `shoot` and `shoot_empty` by label (`tf_shoot_anim::FindSequenceByLabel`, AR-10 `TestAR10ModelLength` pattern); keep the SKIP when not installed | indices 1-2 are no longer the shoot sequences (5-6 now) |
| `client/tf_weapon_anim_selftest.cpp:534-536` | `TestNonMigratedUnchanged` | add `WEAPON_DRAGUNOV` to the migrated list and "P15ar ... the Dragunov" to the message | the Dragunov joins the named set |

No other existing test is touched: `TestMuzzleFlash` (option 22 unchanged), `TestLastShotRegistry` (-1 unchanged), `TestNpcWeaponSpecs` and
`tf_player_anim_selftest` (reload 3.5 unchanged), the back / ground / penetration tests (p_ model unchanged), accuracy, scope and crosshair tests.

## 7. Files to create / change

Fork (`game/primext`, branch `tf/p15ar-dragunov-named-anims` from `tf-base-178`):
- `game_shared/weapons/dragunov.h`, `game_shared/weapons/dragunov.cpp`
- `game_shared/weapons/tf_weapon_registry.cpp`
- `client/events/dragunov_fire_event.cpp`
- `client/tf_weapons_selftest.cpp`, `client/tf_trigger_selftest.cpp`, `client/tf_weapon_anim_selftest.cpp`
- `TACTICAL_FORCE.md`

hl (branch `features/p15ar-dragunov-named-anims`):
- `game/primext` gitlink -> `tf-base-179`
- `scripts/import-dev-assets.bat`
- `README.md`
- `plans/2026-12-07_2026-12-11/p15ar-dragunov-named-anims/implementation-plan.md` and `evidence/`
- (product-owner) `plans/2026-12-07_2026-12-11/features.md` P15ar entry

Never committed: anything from `build_dragunov` (the v_ model, SMDs, BMPs, QC).

## 8. Contract (signatures)

```cpp
// dragunov.h
class CDragunovWeaponContext : public CScopedWeaponContext
{
public:
	CDragunovWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );	// unchanged: CScopedWeaponContext( layer, DRAGUNOV_CHAMBER, DRAGUNOV_EJECTS_SHELLS, DRAGUNOV_TRIGGER_MODES )
	int iItemSlot() override;					// unchanged (1)
	int GetItemInfo( ItemInfo *p ) const override;			// unchanged (slot 0, position 8)
	bool Deploy() override;						// DefaultDeploy( ..., tf_weapon_anim::kFromSet, DRAGUNOV_HOLD_EXT ) + ScopedDeploy()
	const char *PlayerWeaponModel() const override;			// unchanged
	void PrimaryAttack() override;					// SendNamedShootAnim( m_iClip == 0 )
	void Reload() override;						// DefaultReload( DRAGUNOV_MAX_CLIP, tf_weapon_anim::kFromSet, DRAGUNOV_RELOAD_TIME )
	void WeaponIdle() override;					// ResetEmptySound(); NamedWeaponIdle();
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;	// NEW (replaces FallbackShootAnimLength)
	const char *EmptySound() const override;			// unchanged
	float WeightKg() const override;				// unchanged
	float ExtraSpeedPenalty() const override;			// unchanged
	uint16_t m_usFireDragunov;
};
// registry row
{ DRAGUNOV_CODE, "weapon_dragunov", WEAPON_DRAGUNOV, "DRAGUNOV", DRAGUNOV_TRIGGER_MODES, WeaponClass::SniperRifle, DRAGUNOV_P_MODEL,
  DRAGUNOV_WEIGHT_KG, DRAGUNOV_LAST_SHOT_ANIM, DRAGUNOV_HOLD_EXT, DRAGUNOV_NAMED_ANIMS },
```

- **Database changes:** none. **API changes:** none. **Environment variables:** none new (`TF_SKINS_DIR` already exists, default
  `D:\big-projects\tactical-force\skins`; evidence runs set `TF_LOADOUT_DIR` to a scratch folder as usual).

## 9. Evidence plan (SP and MP the same; separate install, never the human's `dist\x64`)

1. Test build (`scripts\build-game.bat x64 test`) into the worktree's install, `import-dev-assets.bat` (shows `skin dragunov: v_dragunov.mdl copied`
   and the p_ SKIP line), every self-test suite: all pass (`evidence/log-selftests.txt`), `TestMigratedModelsComplete` and `TestDragunovNamedSet`
   not skipped.
2. SP (`+map fy_dust_c11`, `give dragunov` or `tf_test_give`) and MP (`+maxplayers 4`, listen server), with `developer 2` sequence logging: first draw
   = 3 draw_initial, shot = 5 shoot, the last round = 6 shoot_empty then 1 idle_empty, reload with rounds left = 7 (-> 11), reload_empty = 8 (-> 10),
   a switch to the carried secondary plays 9 holster (or 10 holster_empty) first, draw back = 2 (or 4 draw_empty); zoom on, R drops it
   (`evidence/log-play-sp.txt`, `log-play-mp.txt`). The non-trivial switch case is covered in both modes (another weapon carried).
3. First-person screenshots (1600x900 via `run.bat`, no mouse capture): two reload frames showing the view tilt; one shot frame showing the shell leaving
   the port on the right (the base for tuning `DRAGUNOV_SHELL_*`); compared side by side with the AR-10's shot frame.
4. Real build (`scripts\build-game.bat x64`) SP and MP smoke: fire, zoom, both reloads, no `Host_Error` (`evidence/real-build-*-smoke.txt`).

## 10. Done when

The fork PR is merged and tagged `tf-base-179`; the hl PR bumps the gitlink with the import line, README and evidence; the x64 test and real builds
are clean; every self-test suite passes; the SP and MP evidence shows every named sequence played at the right moment and the chamber rule (11 / 10);
conventions met (no index enum, `kFromSet`, `SendNamedShootAnim`, `NamedWeaponIdle`, `FallbackAnimLength`, `DRAGUNOV_NAMED_ANIMS true`,
`DRAGUNOV_CHAMBER true`, no third-party file committed).

## 11. Open questions for the human (architect default in bold)

**ANSWERED 2026-12-09: the human accepted the default of Q1, Q2, Q3 and Q4 (see Status).**

- **Q1 Reload time.** On the named set the reload takes the model's length: **1.92 s with rounds left, 2.68 s from empty** (today a flat 3.5 s, the CS
  G3SG1's). Default: **accept the model's lengths** (every migrated weapon does this). Alternative: slow the `reload` / `reload_empty` fps in the QC (the
  human's build) to get a longer reload.
- **Q2 Draw time.** Fire is possible after the draw: **1.4 s on the first draw (draw_initial), 1.067 s afterwards** (today 0.75 s). Default: **accept**.
- **Q3 Reload sound paths.** The model's events play `weapons/g3sg1_clipout.wav`, `g3sg1_clipin.wav`, `g3sg1_boltpull.wav` (flat CS names, not
  `weapons/dragunov/<role>_dragunov.wav`). They are already installed by the P13d block, so the sounds work with no change. Default: **keep the baked
  flat paths** (the AK-47, AR-10 and MAC-10 precedent). Alternative: the human changes the three event paths in `v_dragunov.qc` to
  `weapons/dragunov/clipout_dragunov.wav`, `clipin_dragunov.wav`, `boltpull_dragunov.wav`, recompiles, and the P13d block installs the same CS sources
  under those names (three row destinations change).
- **Q4 Shell ejection point.** The shell starts from an eye offset, not from attachment 1. Default: **start at today's offsets (-8, 4, 6), tune them by
  eye on a first-person shot screenshot** and show the before / after frames in the PR.
