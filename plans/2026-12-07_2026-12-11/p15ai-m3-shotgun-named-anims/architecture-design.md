# P15ai: M3 shotgun on the human's new model, the named 14-animation shotgun set (empty-aware reload), asset files and folders renamed to `m-3`: architecture design

- **Task:** `p15ai-m3-shotgun-named-anims` (feature P15ai, single task). Goal approved by the human 2026-12-07 (`goal.md`), criteria in
  `description.txt` (not edited here).
- **Depends on:** nothing open. Builds on merged P15u / P15p (named 11-animation set), P15r (`target_view` tilt), P12d (M3), P14l
  (shared shell-by-shell reload, also the XM1014's), P13p (p_ is the world model), P15ac (the M61 precedent: files `m-61`, class `weapon_m61`).
- **Base:** fork `redplane/PrimeXT` tag **`tf-base-161`** (hl `main` a896c6a). Fork branch `tf/p15ai-m3-shotgun-named-anims`, hl branch
  `features/p15ai-m3-shotgun-named-anims`.
- **Status:** **READY for the developer** (2026-12-07). The human answered Q-S1 to Q-S3, approved the 13 existing-test edits of
  section 7.2 and approved the new "Shotgun animation set" wiring rule (applied to `CLAUDE.md` and the three agent wiring blocks).
- **Description change to route to the product owner** (the developer raises it; the architect does not edit `description.txt`): the
  edge case "Reload interrupted by the trigger before the first insert finishes: no shell was loaded" contradicts the human's Q-S3 answer.
  It should read: "Reload interrupted by the trigger during start_reload / start_reload_empty: the start animation finishes, no shell is
  loaded, the end animation (latched) plays; if the tube is still empty the next press dry-fires. A pull during an insert lets that insert
  finish and its shell counts." The design implements the Q-S3 answer.

## 0. Questions for the human (all answered 2026-12-07)

| # | Topic | Question | Answer (human, 2026-12-07) |
|---|---|---|---|
| **Q-S1** | **Trigger during `start_reload`** (AC 12 vs the P12d rule OQ-M8) | Today a trigger pull during `start_reload` jumps **straight to the pump** (no shell): the start animation is cut. AC 12 says "the next stage does not start before the current stage's time is over". For the M3 the design lets the start animation **finish** (1.25 s from empty), remembers the pull, then plays the end animation with no shell. Is that right? The XM1014 keeps today's cut (it is out of scope). | **Agreed.** The M3's start_reload / start_reload_empty runs to its end, the pull is remembered, then the end animation plays with no shell. The XM1014 keeps today's cut. |
| **Q-S2** | **"…plays end_reload_empty, then the shot"** (AC 10) | Today (P12d OQ-M10) a pull that ends a reload is **not** turned into a shot: after the end animation the player presses again to fire (a held trigger must be released first). The design keeps that: "then the shot" is read as "the next press fires". Do you want a queued automatic shot instead? | **Keep today's rule (OQ-M10).** The pull that ends a reload never becomes a shot; the next press fires. |
| **Q-S3** | **Pull during the first insert** (PO edge case) | The edge case says "interrupted before the first insert finishes: no shell was loaded". Today a pull **during** an insert lets that insert finish and the shell **counts** (OQ-M10). So only a pull during `start_reload` loads no shell; a pull during the first insert loads one. Keep it? | **Keep today's rule.** An insert in progress finishes and its shell counts (see the description change above). |

Informational (no answer needed unless you disagree):

- **I-1 `call :skin m-3 m3`.** Your skins folder is `build_m3\v_m3.mdl`, so the import line is `call :skin m-3 m3` (the `glock-17 glock17`
  form: install name `m-3`, skins-folder name `m3`). If you rename the folder to `build_m-3\v_m-3.mdl`, the line becomes `call :skin m-3`.
- **I-2 The p_ model has no `idle_empty`.** The old `p_m3.mdl` (now `p_m-3.mdl`) has one sequence, `idle`. Another player's empty M3
  therefore shows `idle` (the render rule falls back to sequence 0). This is accepted by "no new p_ model" (goal); CLAUDE.md asks for
  `idle_empty` in a p_ model, so a later p_ model fixes it.
- **I-3 The new `shoot` has no pump sound event** (only the muzzle event 5001); the pump is heard only in `draw_initial`,
  `start_reload_empty` and `end_reload_empty`. Model content, not code: say if you want a pump in `shoot`.
- **I-4 Lengths.** The engine's length is `(frames - 1) / fps` (as every named weapon): start 0.4706 s, start-from-empty 1.2500 s, insert
  0.4462 s, end 0.7222 s, end-from-empty 0.9722 s, draw 0.6944 s, draw_initial 0.9722 s, shoot 0.5556 s, holster 0.5000 s. These are the
  "~0.5 / ~1.28 / ~0.46 / 0.75 / 1.0" of AC 12, read with the engine's formula.
- **I-5 `give m3` becomes `give m-3`.** The weapon code becomes `m-3` (M61 precedent), so the code-based console/dev commands take `m-3`
  (`give m-3`, `tf_dev_backweapon_fit m-3`, `tf_dev_groundweapon_start m-3`); `give weapon_m3` still works (the class is unchanged).
- **I-6 The wiring rule** (approved by the human 2026-12-07, "do it"; applied as the "Shotgun animation set" bullet in `CLAUDE.md` and
  in the wiring block of `.claude/agents/{product-owner,architect,developer}.md`). Proposed wording was: "A shell-by-shell
  (tube-fed) shotgun on a new model uses the named 14-animation shotgun set: the 11-animation set with `reload`/`reload_empty` replaced by
  `start_reload`, `start_reload_empty`, `insert`, `end_reload`, `end_reload_empty`; the end animation is chosen by the shell count at reload
  start; registry `<W>_SHOTGUN_ANIMS true` (never with NAMED or GRENADE); `TestShotgunModelsComplete`." The XM1014 would follow only when
  you give it a model on that set.

## 1. Goal

The M3 runs on the human's right-handed v_ model with 14 named sequences (the gun set's idle/draw/shoot/holster rules plus an empty-aware
three-stage reload whose end animation is latched at reload start), timed by the model, identical in SP and MP, with its installed asset
files and folders renamed to `m-3` while the class stays `weapon_m3`.

## 2. Findings (fork `tf-base-161`)

- **Model** (`D:\big-projects\tactical-force\skins\build_m3\v_m3.mdl`, read with the human's `check_mdl.py` and the QC): exactly the 14
  sequences in the requested order; `target_view` bone present (draw, all three reload stages and holster tilt: P15r, no code); sound
  events `weapons/m3_pump.wav` (draw_initial f13, start_reload_empty f6, end_reload_empty f12) and `weapons/m3_insertshell.wav` (insert f0);
  attachment 0 `front` (muzzle), attachment 1 is a `target_view` point (not a shell port). `idle`/`idle_empty` have fps 0 (static pose).
  There is **no p_ model** in that folder; the old `p_m3.mdl` has one sequence `idle`.
- **Shells:** `client/tf_delayed_shells.cpp` places the delayed M3 shell from the **camera** (view origin + fixed offsets), never from a
  model attachment, so AC 15 holds with no change.
- **M3 today** (`game_shared/weapons/m3.{h,cpp}`): index enum `m3_e` (CS order), `SendWeaponAnim( M3_* )`, reload through the pure
  `tf_shotgun_reload::Step` with the fixed `m3::kReloadTiming` {0.55, 0.45, 1.0, 1.5}; `m_fReloadInterrupt` networked in
  `WeaponNetExtra::iuser3` (delta `iuser3` 10 bits, signed); `m_fInSpecialReload` networked (2 bits) and saved. No holster animation
  (instant switch). Registry row without `namedAnims`.
- **Named set** (`tf_weapon_anim.{h,cpp}`, `CBaseWeaponContext`): `Role` has 11 values and a self-test pins `kRoleCount == 11` and the
  null-set `MissingMask == (1 << 11) - 1`, so the shotgun roles cannot be added to `Role` without changing those tests. The grenade set
  (P15ac) is the precedent for a **separate** role set with its own registry flag, cache, length function and model-complete test.
- **Holster:** `StartHolster` (gun path) cancels `m_fInReload` but knows nothing of `m_fInSpecialReload`; once the M3 has a holster
  animation, a mid-reload switch would leave the reload phase (and the third-person reload pose) running through the holster. A hook is needed.
- **Asset paths:** every M3 path is built from `M3_CODE` (`TF_WEAPON_MODEL`, `TF_WEAPON_FIRE_SOUND`, `TF_WEAPON_SOUND`), except the two
  model-event sounds (literals, unchanged), the event file `events/m3.sc` (`TF_WEAPON_EVENT( "m3" )`, an event name, not an asset path:
  unchanged) and the HUD sprite list `content/tactical-force/sprites/weapon_m3.txt` (named after the class: file unchanged, its paths
  change). Other references: `scripts/run.bat:33` (missing-asset warning path), `scripts/import-dev-assets.bat` M3 block.
- **FGD:** header comment lists "11 M3" (no file names) and the item label is `weapon_m3 [TF]`: **no FGD change** (AC 3).

## 3. Design decisions

| # | Decision |
|---|---|
| **D1 Naming** | `M3_CODE` becomes `"m-3"`; the class stays `weapon_m3` (`M3_CLASSNAME`), `WEAPON_M3` 21, armoury item 11, HUD name "M3", data file `weapon_m3.json`, sprite list `sprites/weapon_m3.txt`, event `events/m3.sc`, ammo `12gauge` all unchanged. New installed paths follow from the macros: `models/weapons/m-3/{v,p}_m-3.mdl`, `sound/weapons/m-3/m-3.wav`, `sound/weapons/m-3/dryfire_m-3.wav`, `sprites/weapons/m-3/{select,select-active}_m-3.spr`. Add `#define M3_V_MODEL TF_WEAPON_MODEL( M3_CODE, "v" )` (one source for Precache and Deploy, as `M61_V_MODEL`). The pump / insert-shell literals stay. |
| **D2 A separate shotgun role set** | New pure `tf_weapon_anim::ShotgunRole { StartReload, StartReloadEmpty, Insert, EndReload, EndReloadEmpty }` (labels `start_reload`, `start_reload_empty`, `insert`, `end_reload`, `end_reload_empty`), found by name (case-insensitive, no index), fallbacks `start_reload_empty -> start_reload`, `end_reload_empty -> end_reload` (the gun set's rule for `_empty`), a base role with no sequence = -1. The `Role` enum and every existing function are **unchanged** (no change to `kRoleCount`, `MissingMask`). The "14-animation shotgun set" = the 9 gun roles other than `reload`/`reload_empty` + the 5 shotgun roles. |
| **D3 Registry flag** | New column `bool shotgunAnims = false` in `WeaponEntry` (after `grenadeAnims`). M3 header: `M3_NAMED_ANIMS false`, `M3_SHOTGUN_ANIMS true` (never two of the three flags; a static check in the registry). `CBaseWeaponContext::UsesNamedAnims()` returns `namedAnims || shotgunAnims` (the shotgun set **is** the gun set for idle/draw/shoot/holster, so draw / draw_initial / draw_empty, shoot / shoot_empty, idle / idle_empty, holster / holster_empty and the drawn-before flag, prediction replay and pose bits all work through today's code); new `UsesShotgunAnims()` returns `shotgunAnims`. `TestMigratedModelsComplete` keys on the **row field** `namedAnims`, so it skips the M3 (it would otherwise demand `reload`); `TestShotgunModelsComplete` covers it. |
| **D4 Latched empty flag** | New `CM3WeaponContext::m_fReloadFromEmpty` (0/1), set in `Reload()` to `m_iClip == 0` **before** the start animation, cleared when the reload ends (After -> Idle), in `Deploy`, `Holster` and `OnHolsterStart`. It picks `start_reload[_empty]` and `end_reload[_empty]`, whatever ends the reload (full tube, reserve gone, trigger). Networked in `WeaponNetExtra::iuser3` as **bit 1** (bit 0 stays `m_fReloadInterrupt`): `iuser3 = interrupt | ( fromEmpty << 1 )`; no delta.lst change (10 bits). Not saved: a load re-deploys and resets the reload (today's behaviour for the interrupt flag). |
| **D5 Timing from the model** | The M3 drops `m3::kReloadTiming`. `CM3WeaponContext::ReloadTiming()` builds a `tf_shotgun_reload::Timing` each time it is needed from the latched flag: `start = ShotgunAnimLength( StartReloadRole( fromEmpty ))`, `insert = ShotgunAnimLength( Insert )`, `after = ShotgunAnimLength( EndReloadRole( fromEmpty ))`, `idleAfter = 0` (the idle / idle_empty pose follows the end animation at once, as a named magazine reload does since P15p). Both DLLs read the same v_ header, so server and prediction agree. `PlannedDuration` (third-person reload pose) uses the same timing. Fallback constants (D9) only when the model cannot be read. |
| **D6 Start runs to its end (Q-S1)** | `tf_shotgun_reload` gains `struct Rules { bool startRunsToEnd = false; }` and `Step( in, t, rules = Rules() )`. With `startRunsToEnd`, a pull during Start is remembered in `interrupt` and Start keeps playing; when Start is done and `interrupt || fireHeld`, the reload goes to After with no shell (latch the trigger if held). Without it (the XM1014, today's tests) the behaviour is byte-for-byte today's. Insert and After are unchanged for both: a pull during an insert lets it finish and count (Q-S3), After ignores pulls, and no shot is queued (Q-S2). |
| **D7 Holster hook** | New `virtual void CBaseWeaponContext::OnHolsterStart() {}`, called by `StartHolster()` on the gun path just before it sends the holster sequence. The M3 override ends a running reload: log `TFRELOAD m3 <phase>->idle ... reason=holster`, phase Idle, interrupt 0, latch 0, `EndReloadPose( "holster" )`. Shells already inserted stay; the holster role is chosen by the **current** shell count (`holster` / `holster_empty`, base code). Drawing it again never resumes (Deploy resets), a new reload latches afresh. Drop and death go through `Holster()` (already resets; now also the latch). |
| **D8 M3 animation calls** | `Deploy`: `DefaultDeploy( M3_V_MODEL, M3_P_MODEL, tf_weapon_anim::kFromSet, M3_HOLD_EXT )` and the reload reset; the old fixed 0.75 s / 1.5 s timers go (the draw length gates the first shot, as every named weapon). `PrimaryAttack`: `SendNamedShootAnim( m_iClip == 0 )` after the decrement (shoot_empty on the last shell), its return value in `iparam1`; the `m_flTimeWeaponIdle = 2.5 / cycle` line goes (the idle follows the shot animation). `m_flNextPrimaryAttack` stays `M3_CYCLE_TIME` (0.875 s; AC 14). `WeaponIdle`: `ResetEmptySound(); if reload running return; NamedWeaponIdle();`. `ApplyReload` sends `ShotgunAnim( role )` for Start / Insert / After using the latched flag; the `FallbackShootAnimLength` override and the `m3_e` enum are removed (`M3_LAST_SHOT_ANIM -1` kept for the registry row). |
| **D9 Fallbacks** | `FallbackAnimLength( Role )` (draw, draw_initial, draw_empty, shoot, shoot_empty, holster, holster_empty) and `FallbackShotgunAnimLength( ShotgunRole )` return `tf_shoot_anim::FrameLength` constants of the human's model (section 4). An unreadable model: the weapon draws, fires, reloads with these lengths and logs `src=fallback`; idle has none (no pose change); holster falls back to an instant switch only if the model has no holster sequence (base rule). |
| **D10 Logs** | `TFWANIM` lines as every named weapon (draw / shoot / idle / holster, `src=model|fallback`), plus `TFWANIM reload w=m3 role=<start_reload_empty|insert|end_reload|...> seq= len= src= fromEmpty=<0|1>` for each stage, and `TFRELOAD m3 a->b clip= reserve= interrupt= fromEmpty=` (the `fromEmpty=` field is added). `NamedAnims()`'s `TFWANIM set` line masks out `reload,reload_empty` for a shotgun row and a new `TFWANIM shotgunset w= missing=` line reports the 5 shotgun roles. All in both builds (log lines, not test code). |
| **D11 Import** | The pinned M3 block (all-or-nothing, 12 files, hashes unchanged) only changes **destinations**: `models\weapons\m-3\{v,p}_m-3.mdl`, `sound\weapons\m-3\m-3.wav`, `sound\weapons\m-3\dryfire_m-3.wav`, `sprites\weapons\m-3\select_m-3.spr`, `sprites\weapons\m-3\select-active_m-3.spr`; pump, insert-shell, 12gauge rows unchanged. The download's old v_ stays as the base row (the AWP / MP7 precedent: the skin replaces it; if the skins folder is missing, a SKIP line names it and the self-test reports the missing sequences). New line after the MP7 one: `call :skin m-3 m3` (I-1); its `p_m3.mdl` line prints SKIP and the download's p_ stays at `p_m-3.mdl` (= "the current p_m3 renamed"). File count stays 255. An older install keeps a stale `models\weapons\m3\` folder, unused (the Glock precedent); nothing loads it. |
| **D12 Data** | `weapon_m3.json` keeps its name and rows (the p_ model is the same file at a new path); re-tuned only if the screenshots (AC 4) show a need, with `tf_dev_backweapon_* m-3` / `tf_dev_groundweapon_* m-3`. |
| **D13 Test-build stages** | `tf_test_weaponanim <n> setup` gains `m3-usp` (M3 8 + 32 reserve and the USP), `m3-usp-empty` (M3 0 + 32), `m3-usp-5` (5 + 32), `m3-noreserve` (0 + 0), `m3-full` (8 + 32); `report` resolves the label from the shotgun set too and prints `fromEmpty=` and `phase=`; `press attack`/`press reload` already exist. Test build only (`#ifdef TF_DEV_TESTS`). |

## 4. Contract (signatures only)

`game_shared/weapons/tf_weapon_anim.h` (added; nothing existing changes):

```cpp
// P15ai: the shotgun reload roles (shell-by-shell reload), found by name; the 14-animation shotgun set = the 9 gun roles other than
// reload / reload_empty + these 5. start_reload_empty -> start_reload and end_reload_empty -> end_reload are the fallbacks.
enum class ShotgunRole : uint8_t { StartReload, StartReloadEmpty, Insert, EndReload, EndReloadEmpty, Count };
constexpr int kShotgunRoleCount = (int)ShotgunRole::Count;			// 5
constexpr uint32_t kGunReloadMask = ( 1u << (int)Role::Reload ) | ( 1u << (int)Role::ReloadEmpty );	// the gun roles a shotgun set does not have
constexpr int kShotgunSetSize = kRoleCount - 2 + kShotgunRoleCount;		// 14
struct ShotgunAnimSet { int16_t seq[kShotgunRoleCount]; };			// -1 = the model has no such animation
const char *ShotgunRoleLabel( ShotgunRole r );					// "start_reload" ... "end_reload_empty"; "" out of range
ShotgunRole ShotgunFallback( ShotgunRole r );					// a base role returns itself
ShotgunAnimSet ResolveShotgun( const studiohdr_t *hdr );			// by label, case-insensitive; null header: all -1
int PickShotgun( const ShotgunAnimSet &s, ShotgunRole r );			// the role, else its fallback, else -1
uint32_t ShotgunMissingMask( const ShotgunAnimSet &s );			// bit per role the model does not have itself (no fallback)
int ShotgunMissingLabels( uint32_t mask, char *out, int outSize );		// "insert,end_reload_empty" or "none"
ShotgunRole StartReloadRole( bool fromEmpty );					// fromEmpty -> StartReloadEmpty
ShotgunRole EndReloadRole( bool fromEmpty );					// fromEmpty -> EndReloadEmpty (latched at reload start)
```

`game_shared/weapons/tf_shotgun_reload.h` (added; `Timing`, `In`, `Out`, `Begin`, `CanStart`, `PlannedDuration` unchanged):

```cpp
struct Rules { bool startRunsToEnd = false; };	// P15ai: true = a pull during Start is remembered and Start finishes (the M3); false = today's cut (the XM1014)
inline Out Step( const In &in, const Timing &t, const Rules &rules = Rules() );	// rules default = today's behaviour exactly
```

`game_shared/weapons/tf_weapon_registry.h`: `bool shotgunAnims = false;	// P15ai: <W>_SHOTGUN_ANIMS, the 14-animation shotgun set; never with namedAnims or grenadeAnims`

`game_shared/weapon_context.h` (`CBaseWeaponContext`, added):

```cpp
bool UsesShotgunAnims() const;							// the registry row of m_iId has shotgunAnims
const tf_weapon_anim::ShotgunAnimSet &ShotgunAnims();				// resolved from the current view model, cached by its header
int ShotgunAnim( tf_weapon_anim::ShotgunRole r );				// PickShotgun on ShotgunAnims()
float ShotgunAnimLength( tf_weapon_anim::ShotgunRole r, int *seqOut = nullptr, bool *fromModel = nullptr );	// model length, else FallbackShotgunAnimLength
virtual float FallbackShotgunAnimLength( tf_weapon_anim::ShotgunRole r ) const { return 0.0f; }
virtual void OnHolsterStart() {}						// StartHolster (gun path) is about to send holster / holster_empty
// private: tf_weapon_anim::ShotgunAnimSet m_shotgunSet; const studiohdr_t *m_shotgunSetHdr; bool m_shotgunSetValid;
```

`UsesNamedAnims()` body: `row && ( row->namedAnims || row->shotgunAnims )` (comment: the shotgun set shares the 9 gun roles).

`game_shared/weapons/m3.h`:

```cpp
#define M3_CODE				"m-3"	// P15ai: asset files and folders (the M61 precedent); the class stays weapon_m3
#define M3_V_MODEL			TF_WEAPON_MODEL( M3_CODE, "v" )
#define M3_P_MODEL			TF_WEAPON_MODEL( M3_CODE, "p" )
#define M3_NAMED_ANIMS			false
#define M3_SHOTGUN_ANIMS		true
// fallbacks = the human's build_m3 model (frames, fps), used only when the model cannot be read
#define M3_DRAW_ANIM_TIME		tf_shoot_anim::FrameLength( 26, 36.0f )	// 0.6944, also draw_empty
#define M3_DRAW_INITIAL_ANIM_TIME	tf_shoot_anim::FrameLength( 36, 36.0f )	// 0.9722
#define M3_SHOOT_ANIM_TIME		tf_shoot_anim::FrameLength( 21, 36.0f )	// 0.5556, also shoot_empty (was 39 frames, the old model)
#define M3_HOLSTER_ANIM_TIME		tf_shoot_anim::FrameLength( 16, 30.0f )	// 0.5000, also holster_empty
#define M3_START_RELOAD_ANIM_TIME	tf_shoot_anim::FrameLength( 17, 34.0f )	// 0.4706
#define M3_START_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 46, 36.0f )	// 1.2500
#define M3_INSERT_ANIM_TIME		tf_shoot_anim::FrameLength( 30, 65.0f )	// 0.4462
#define M3_END_RELOAD_ANIM_TIME		tf_shoot_anim::FrameLength( 27, 36.0f )	// 0.7222
#define M3_END_RELOAD_EMPTY_ANIM_TIME	tf_shoot_anim::FrameLength( 36, 36.0f )	// 0.9722
// removed: enum m3_e, M3_START_RELOAD_TIME, M3_INSERT_TIME, M3_AFTER_RELOAD_TIME, M3_IDLE_AFTER_RELOAD, M3_DEPLOY_DELAY, m3::kReloadTiming

class CM3WeaponContext : public CBaseWeaponContext	// added / changed members only
{
	float FallbackAnimLength( tf_weapon_anim::Role r ) const override;
	float FallbackShotgunAnimLength( tf_weapon_anim::ShotgunRole r ) const override;
	void OnHolsterStart() override;
	void WriteNetExtra( WeaponNetExtra &out ) const override;	// iuser3 = m_fReloadInterrupt | ( m_fReloadFromEmpty << 1 )
	void ReadNetExtra( const WeaponNetExtra &in ) override;
	tf_shotgun_reload::Timing ReloadTiming();			// from the model and m_fReloadFromEmpty (D5)
	int m_fReloadFromEmpty;						// 1 = the tube was empty when this reload started (networked, iuser3 bit 1)
private:
	void EndReload( const char *reason );				// phase Idle, flags 0, log (Holster, OnHolsterStart)
};
namespace m3 { constexpr tf_shotgun_reload::Rules kReloadRules = { true }; }
// pure helpers for the self-test (m3.h, inline): constexpr int PackNetExtra( int interrupt, int fromEmpty ); InterruptOf( int ); FromEmptyOf( int );
```

Registry row: `{ M3_CODE, "weapon_m3", WEAPON_M3, "M3", M3_TRIGGER_MODES, WeaponClass::Shotgun, M3_P_MODEL, M3_WEIGHT_KG, M3_LAST_SHOT_ANIM, M3_HOLD_EXT, M3_NAMED_ANIMS, false, M3_SHOTGUN_ANIMS }`.

## 5. Reload walk-through (both DLLs, same code)

| Case | Stages (animation, length from the model) | Shells |
|---|---|---|
| Empty, 32 spare, R | `start_reload_empty` 1.25 -> `insert` x8 (0.4462 each) -> `end_reload_empty` 0.9722 -> idle | 0 -> 8, reserve 32 -> 24 |
| 5 in tube, R | `start_reload` 0.4706 -> `insert` x3 -> `end_reload` 0.7222 -> idle | 5 -> 8 |
| Empty, R, pull during insert 2 | `start_reload_empty` -> insert 1 -> insert 2 (finishes, counts) -> `end_reload_empty` -> idle; the next press fires (Q-S2) | 0 -> 2 |
| Empty, R, pull during start | `start_reload_empty` runs to its end (Q-S1) -> `end_reload_empty` -> idle; the next press dry-fires | 0 -> 0 |
| Empty, 2 spare, R | `start_reload_empty` -> insert x2 -> `end_reload_empty` (reserve gone) | 0 -> 2 |
| Full tube, or no spare shells | nothing starts (`CanStart` false), no animation | unchanged |
| Switch away mid-reload | `OnHolsterStart` ends the reload; `holster` / `holster_empty` by the current count; drawn again: `draw` / `draw_empty`, no resume | inserted shells stay |
| Drop / death mid-reload | `Holster()` ends the reload; picked up again: no resume | kept with the weapon / nothing carried over |

The tube never exceeds `M3_MAX_CLIP` 8 (`M3_CHAMBER false`, unchanged); `start_reload[_empty]` adds no shell; each insert adds one and
takes one 12gauge shell (unchanged `Step` arithmetic).

## 6. Database / API / environment variables

- **Database changes:** none (no database).
- **API changes:** none (no HTTP API). Console: `tf_test_weaponanim` gains setup values (test build only, D13).
- **Environment variables:** none new. `TF_M3_ADDON_DIR` (download folder) and `TF_SKINS_DIR` (skins folder) are read as today.

## 7. Tests to define

### 7.1 New tests (test build, `#ifdef TF_DEV_TESTS`)

`client/tf_weapon_anim_selftest.cpp` (registered in `WeaponAnimSelfTest_f`):

- `TestShotgunRoles`: the 5 labels exact and in order, `kShotgunRoleCount == 5`, `kShotgunSetSize == 14`, out of range `""`; fallbacks
  (both `_empty` roles fall back, the 3 base roles return themselves); `StartReloadRole` / `EndReloadRole` for true / false.
- `TestShotgunResolve` (FakeModel): the 14 human names in the model's order -> every gun role but reload/reload_empty and every shotgun
  role resolve to their index; shuffled order and mixed case resolve by name; a model without `start_reload_empty` / `end_reload_empty`
  -> `PickShotgun` returns the base role, `ShotgunMissingMask` has those 2 bits; a model without `insert` -> -1; null header -> all -1 and
  mask `(1 << 5) - 1`; `ShotgunMissingLabels` "none" and a 2-item list.
- `TestShotgunModelsComplete`: for every registry row with `shotgunAnims`, load `models/weapons/<code>/v_<code>.mdl`; SKIP when not
  installed; fail naming every missing one of the 14 labels; with the human's model, the M3 passes (AC 5). Also: no row sets two of
  `namedAnims`, `grenadeAnims`, `shotgunAnims`; exactly the M3 row has `shotgunAnims`.
- `TestM3NamedSim` (an `M3Sim` built like `UspSim`, with a FakeModel of the 14 names and set lengths, and with the installed model when
  present), each a separate `Check`:
  - draw: fresh -> `draw_initial`; again -> `draw`; empty -> `draw_empty`; the first shot is gated by the draw length.
  - shoot: 2 shells -> `shoot` then `shoot_empty` on the last; the idle afterwards is `idle` / `idle_empty`; cycle 0.875 s kept.
  - reload from empty (0 + 32): stage sequence `start_reload_empty, insert x8, end_reload_empty`; each stage starts at the previous
    stage's length (tolerance one frame); clip 8, reserve 24; no fire possible before the end (AC 12).
  - top-up (5 + 32): `start_reload, insert x3, end_reload`.
  - latched end: from empty, a pull during insert 2 -> 2 shells, `end_reload_empty`, no shot fired; then a fresh press fires `shoot`.
  - pull during start (from empty): start runs to its full length, then `end_reload_empty`, clip 0, a press dry-fires.
  - reserve runs out (0 + 2): `end_reload_empty`, clip 2.
  - full tube / no reserve: `Reload()` sends nothing, phase stays Idle.
  - holster mid-reload: `StartHolster` -> phase Idle, both flags 0, the holster role follows the current count (2 shells -> `holster`,
    0 -> `holster_empty`); Deploy -> no reload running.
  - net round trip: `WriteNetExtra` / `ReadNetExtra` for the 4 flag combinations; `PackNetExtra` < 1 << 9 (fits the signed 10-bit field).
  - unreadable model (`state.viewmodel = 0`): every length equals its `M3_*_ANIM_TIME` constant; a reload still completes from empty.
- `TestShotgunStepRules` (in `client/tf_weapons_selftest.cpp`, next to `TestShotgunReload`): with `Rules{ true }`: Start + pull, not done
  -> stays Start, `interrupt` true, no anim; Start done + interrupt -> After, no shell, latch = fireHeld; Start done, no pull -> Insert.
  With the default `Rules`, the same inputs give today's outputs (Start + pull -> After at once): pins the XM1014 behaviour.

`client/tf_weapons_selftest.cpp` `TestM3Data` additions: `M3_CODE` is `"m-3"`; `M3_V_MODEL` / `M3_P_MODEL` / fire / dryfire expand to
the `m-3` paths and are shorter than 64; `FindByCode( "m-3" )` and `Resolve( "weapon_m3" )` give the same row (id 21) and
`FindByCode( "m3" )` is null; the fallback constants equal the values in section 4.

Evidence (test build, `TF_EXPECT_KIND=test`, `run.bat` with `TF_NO_MOUSE=1`, SP `+map de_dust2_cz` and MP listen server `+maxplayers 4` +
second client + a SyPB bot), driven by `tf_test_weaponanim` (D13) and by hand: reload from empty, top-up, interrupted from empty after one
insert, pull during start, switch to the USP mid-reload and back, drop mid-reload and pick up, death mid-reload; `TFWANIM` / `TFRELOAD`
lines identical in role order between `side=server` and `side=client` (AC 17), in SP and MP (AC 16). Screenshots: back (right side,
behind-right, standing) and ground (standing, close side), first-person shell ejection, the view tilt during start/insert/end. Real build:
SP and listen server smoke (draw, fire, reload from empty and top-up), `tf_test_weaponanim` and `tf_weapon_anim_selftest` unknown, no
`Host_Error`.

### 7.2 Existing tests that must change (approved by the human 2026-12-07)

| File:line (tf-base-161) | Today | Change | Why |
|---|---|---|---|
| `client/tf_weapons_selftest.cpp:1829` | `M3_IDLE == 0 && ... M3_DRAW == 6` "m3_e matches the model's sequence order" | delete | the index enum is removed (named set, CLAUDE.md) |
| `client/tf_weapons_selftest.cpp:1819-1821` | `FindByCode( "m3" )` / `"M3"` / `Resolve( "weapon_m3" )` -> the M3 row | use `"m-3"` / `"M-3"`; `Resolve( "weapon_m3" )` unchanged | the code is `m-3` |
| `client/tf_weapons_selftest.cpp:1822-1827` | literal `"m3"` path checks (still pass, but stale) | check `M3_V_MODEL`, `TF_WEAPON_FIRE_SOUND( M3_CODE )`, dryfire against the `m-3` strings | AC 1-2 |
| `client/tf_weapons_selftest.cpp:1371-1378` `TestShotgunPlan` | uses `M3_START_RELOAD_TIME / M3_INSERT_TIME / M3_AFTER_RELOAD_TIME` (0.55 / 0.45 / 1.0) | use a local literal `Timing{ 0.55f, 0.45f, 1.0f, 1.5f }` (same assertions) | the constants are removed; the arithmetic under test is unchanged |
| `client/tf_weapons_selftest.cpp:2250-2251` `TestShotgunReload` | `m3::kReloadTiming` and "M3 reload timing 0.55 / 0.45 / 1.0 / 1.5" | use a local literal `Timing{ 0.55f, 0.45f, 1.0f, 1.5f }` (every later assertion in the function keeps its numbers) and drop the "M3 reload timing" check (moved to `TestM3NamedSim`) | M3 timing now comes from the model |
| `client/tf_weapons_selftest.cpp:2418` | `R::FindByCode( "m3" )->weaponClass == Shotgun` | `"m-3"` | the code |
| `client/tf_trigger_selftest.cpp:226` | `FindById( WEAPON_M3 ) == FindByCode( "m3" )` | `"m-3"` | the code |
| `client/tf_trigger_selftest.cpp:599` | `Near( M3_SHOOT_ANIM_TIME, 1.0556 )` | `0.5556` | the fallback is the new model's shoot (21 frames at 36 fps) |
| `client/tf_trigger_selftest.cpp:611` | table row `{ M3_CODE, M3_SHOOT1, M3_SHOOT2, ..., "M3 shoot1-2" }` (index shoot anims) | delete the row | the M3 has no index shoot animations |
| `client/tf_player_anim_selftest.cpp:317` | `M3_START_RELOAD_TIME + M3_INSERT_TIME + M3_AFTER_RELOAD_TIME` (one shell) | `M3_START_RELOAD_ANIM_TIME + M3_INSERT_ANIM_TIME + M3_END_RELOAD_ANIM_TIME` (1.6390 s) | constants renamed; one-shell top-up from the model |
| `client/tf_player_anim_selftest.cpp:578` | `kPrimaryCodes` has `"m3"` | `"m-3"` | the code |
| `client/tf_npc_selftest.cpp:951` | `{ "m3", "shotgun" }` | `{ "m-3", "shotgun" }` | the code (the test matches rows by code) |
| `client/tf_npc_selftest.cpp:118`, `:153` | `"m3"` in the "not a sniper/SMG" lists | `"m-3"` | still passes today trivially; kept meaningful |

Nothing else changes; `TestMigratedModelsComplete` and `TestNonMigratedUnchanged` stay as they are (D3).

## 8. Files to create / change

Fork `game/primext` (branch `tf/p15ai-m3-shotgun-named-anims` from `tf-base-161`):

| File | Change |
|---|---|
| `game_shared/weapons/tf_weapon_anim.{h,cpp}` | `ShotgunRole` set (D2, section 4) |
| `game_shared/weapons/tf_shotgun_reload.h` | `Rules`, `Step( in, t, rules )` (D6) |
| `game_shared/weapons/tf_weapon_registry.{h,cpp}` | `shotgunAnims` column; M3 row; static "at most one set" check |
| `game_shared/weapon_context.{h,cpp}` | `UsesNamedAnims` (D3), `UsesShotgunAnims`, shotgun cache / pick / length, `FallbackShotgunAnimLength`, `OnHolsterStart` call in `StartHolster`, `TFWANIM set` mask + `shotgunset` log (D10) |
| `game_shared/weapons/m3.{h,cpp}` | D1, D4-D10 |
| `server/weapons/weapon_m3.cpp` | Precache `M3_V_MODEL` (paths follow `M3_CODE`) |
| `server/game.cpp` | `tf_test_weaponanim` setups and report (D13, test build only) |
| `client/tf_weapon_anim_selftest.cpp`, `client/tf_weapons_selftest.cpp`, `client/tf_trigger_selftest.cpp`, `client/tf_player_anim_selftest.cpp`, `client/tf_npc_selftest.cpp` | 7.1 and 7.2 |
| `TACTICAL_FORCE.md` | the shotgun set, the latched end animation, the `m-3` names |

hl (branch `features/p15ai-m3-shotgun-named-anims`):

| File | Change |
|---|---|
| `game/primext` | gitlink bump to `tf-base-162` |
| `content/tactical-force/sprites/weapon_m3.txt` | the 4 weapon sprite paths -> `weapons/m-3/select_m-3`, `weapons/m-3/select-active_m-3` (rectangles unchanged) |
| `scripts/import-dev-assets.bat` | M3 block destinations, `call :skin m-3 m3`, header text (D11) |
| `scripts/run.bat` | line 33 checks `models\weapons\m-3\v_m-3.mdl` |
| `content/tactical-force/data/weapons/weapon_m3.json` | listed; changed only if the screenshots need it (D12) |
| `content/tactical-force/tactical-force-cs.fgd` | **no change** (labels stay `weapon_m3`; the header lists no M3 files) |
| `plans/2026-12-07_2026-12-11/p15ai-m3-shotgun-named-anims/{implementation-plan.md, evidence/}` | plan and evidence |

## 9. Done when

The test build passes every self-test (the new ones included, 0 failed), with
`TestShotgunModelsComplete` passing on the human's model; the SP and MP evidence shows every row of section 5 with matching server and client
logs; back / ground / shell / tilt screenshots accepted; the real build smoke passes in SP and on a listen server with no `Host_Error` and no
test-only code; the XM1014 behaves exactly as before (its `Step` default rules unchanged, its self-tests unchanged); fork PR merged and
tagged `tf-base-162`, hl PR bumps the gitlink.
