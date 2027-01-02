# Architecture design - 113. P15dg.2 Player guns on the new accuracy model

- **Task:** 113, P15dg.2. Source: `../weapon-accuracy-p15dg/requirement.md` (items 1-9, readings R1-R10; Q1-Q4 answered by the human 2027-01-02: version 1.2.0,
  self-test changes approved; the final table with per-weapon restore times, human 2027-01-03).
- **Depends on:** 112 (the model, the table, `OpticFor`, `PatternFor`, `AimSeed`). **Waits for P15df to merge** (through 112, and directly:
  it removes P15df.2 / P15df.3's `kZoomTierMounts` / `IsZoomTierMount` and edits the AR-10 and Dragunov contexts P15df rewrites).
- **Followed by:** 114 (NPCs; Part A deleted), 115 (acceptance, documents).
- **Code read:** `game_shared/weapons/tf_gun_weapon.{h,cpp}` (the P10a glue: `ConsumeShotSpread`, `BurstRoundSpread`, `ResetAccuracy`,
  `NoteShotResult`, `GetSustained*`, `SetSustainedAccuracy`), `game_shared/weapon_context.{h,cpp}` (`SendAccuracyMessage`,
  `NotifyNonGunDeployed`), every gun `.cpp` (27 call sites of `ConsumeShotSpread`, the `FireMode` choices through `ModeForTrigger` /
  `tf_scope::AccuracyModeFor`, the Counter-Strike kick reading `m_accuracy.shots`, the AWP / Scout kick reading `m_accuracy.age`),
  `tf_scope.{h,cpp}`, `server/player.cpp` `UpdateWeaponTimers` (~2494), `server/client.cpp` `GetWeaponData` (~2159), `server/weapons.cpp`
  `AddToPlayer` (~853), `client/weapon_predicting_context.{h,cpp}` (timers ~255-283, net read / write ~336-398, the sample and `TFAccuracy`
  ~655-800), `client/hud_crosshair.cpp` (~400-470), `client/crosshair_math.{h,cpp}`, `client/hud_spread_debug.cpp`,
  `server/bot/tf_bot_brain.cpp` (~940, ~1018), `server/bot/tf_bot_ghost_run.cpp` (~263), `game_shared/bot/tf_bot_combat.cpp` `DecideFire`,
  `client/client_weapon_layer_impl.cpp` / `server/server_weapon_layer_impl.cpp` `FireBullets`, `game_dir/delta.lst` (`weapon_data_t`).
- **Repos:** PrimeXT `tf/p15dg2-player-guns`, tag `tf-base-N+1`; hl `features/p15dg2-player-guns` (gitlink, plans). No mainui, engine or
  content change (no FGD, no data file, no import row).

## Goal

Every player gun, of a human or a bot, in single-player and multiplayer, fires with the one-percentage model of task 112; the prediction, the
network, the crosshair, the readout and the bots' fire control follow it. NPCs are untouched here (task 114).

## Design

### 1. The gun (`CBasePlayerGun`)

- **Properties:** `m_flMinAccuracy`, `m_flAccuracyDrop`, `m_flAccuracyBurstDrop`, `m_flAccuracyStableTime`, `SetSustainedAccuracy`,
  `GetSustained`, `GetSustainedActive` are removed. New `tf_accuracy::WeaponAccuracy m_weaponAccuracy` (default: the table row of `m_iId` when the
  constructor has not set it; a gun with no row fires with spread 0 and has no state) and `SetAccuracy( max, min, drop, restoreTime,
  burstDrop = -1 )` (`MakeWeaponAccuracy` clamps). **Every gun constructor calls `SetAccuracy( <W>_MAX_ACCURACY, <W>_MIN_ACCURACY,
  <W>_ACCURACY_DROP, <W>_ACCURACY_RESTORE_TIME )`** (the FAMAS adds `FAMASG2_ACCURACY_BURST_DROP`), so the context and `AccuracyFor` agree
  (a self-test pins it).
- **State:** `tf_accuracy::AccuracyState m_accuracy` (replaces `tf_accuracy::State`). `shots` and `age` keep their recoil meaning (R8): the
  Counter-Strike kick (`tf_recoil::CsKickBack( ..., m_accuracy.shots, ... )`) and the AWP / Scout kick (`m_accuracy.age`) are unchanged.
- **Zoom and optic:** `bool ZoomedForAccuracy() const` = the gun has a scope (own `tf_scope` row or `MountedScope()`) and the player's FOV is
  zoomed (`tf_scope::IsZoomedFov`); the same test on both sides. `tf_accuracy::Optic ActiveOptic() const` = `tf_scope::OpticFor( m_iId,
  ScopeItem())`.
- **The shot:** `float ConsumeShotSpread()` (no `FireMode` argument any more) = `ConsumeAccuracyShot( m_weaponAccuracy, ActiveOptic(),
  ZoomedForAccuracy(), GetTriggerMode() == tf_trigger::kBurst, m_accuracy, GetAccuracyMovement())`; keeps the shot log, the crosshair shot
  counter and `m_flLastShotSpread`, and sends the cl_lw 0 message. `BurstRoundSpread()` is the same call (each round fired with the accuracy left
  by the previous one, 4 points per FAMAS Burst round: the P12w / P12x rule with the new numbers); `m_flBurstSpread` and `m_flPendingBurstSpread` are
  removed (`weapon_data_t.m_fNextAimBonus` is written 0 and no longer read).
- **Restore:** `void AdvanceAccuracy( float dt )` = `AdvanceAccuracy( m_weaponAccuracy, ActiveOptic(), ZoomedForAccuracy(), m_accuracy, dt,
  GetAccuracyMovement(), ReadySeconds( m_flNextPrimaryAttack, dt, BurstRunning()))`, called on both sides **after** this step's countdown of
  `m_flNextPrimaryAttack` (R4). Server `CBasePlayer::UpdateWeaponTimers`: the call moves below the `m_flNextPrimaryAttack` countdown (today the
  sustained advance is above it); client `weapon_predicting_context.cpp` (~282): the two `AdvanceSustained` / `AdvanceAge` lines become
  `gun->AdvanceAccuracy( cmd->msec / 1000.0f )` (already after the countdown). Every carried gun restores, the holstered ones too (R6).
- **Reset rules (R6):** `ResetAccuracy` is renamed `RefreshAccuracy( const char *reason, bool notify )`: on deploy, holster and reload it
  changes no state (the deficit survives), it logs `TFSPREAD ... event=<reason>` and refreshes the cl_lw 0 message. `CBasePlayerWeapon::AddToPlayer`
  calls `tf_accuracy::MarkRested( gun->m_accuracy )` (unchanged place: spawn, loadout, give, pick-up start rested).
- **For others:** `float CurrentAccuracyPercent()` (the readout), `float AccuracyRecoveredPercent()` (`RecoveredPercent` with the live zoom and
  movement: the bots).
- **Log:** `NoteShotResult` writes one line per shot on each side (test build cvars `tf_spread_log` server, `tf_spread_debug` client):
  `TFSPREAD <side> p=<n> w=<name> acc=<shot %> cur=<%> cap=<%> pen=<points> move=<still|walk|run|air> zoom=<0|1> optic=<token|none>
  burst=<0|1> def=<before>-><after> idle=<s> spread=<> dx=<> dy=<> speed=<>`; a shotgun adds `cone=<> aim=<>`. The Settle branch is removed.

### 2. The guns

- All 27 `ConsumeShotSpread( ... )` call sites drop the mode argument; `tf_accuracy::ModeForTrigger`, `tf_scope::AccuracyModeFor` and the
  AWP / Scout / AR-10 / Dragunov "zoomed -> Primary tier" code go (the zoom reaches the model through `ZoomedForAccuracy()`).
- **Shotguns (M3, XM1014, Serbu; R7):** `const float aim = ConsumeShotSpread();` then `aimMatrix = AimWithError( aimMatrix, aim, seed );` and
  `FireBullets( <W>_PELLETS, vecSrc, aimMatrix, <W>_DISTANCE, tf_accuracy::PatternFor( m_iId )->cone, ... )`; the fire event's `angles` are the
  turned matrix's, so the client's decals and tracers follow the same pattern. `matrix3x3 CBasePlayerGun::AimWithError( const matrix3x3 &aim,
  float spread, uint32_t seed )`: x = `GetRandomFloat( AimSeed( seed, 1 ), -0.5, 0.5 ) + GetRandomFloat( AimSeed( seed, 2 ), -0.5, 0.5 )`,
  y likewise with parts 3 and 4 (the single-bullet distribution); forward' = normalize( forward + x * spread * right + y * spread * up ); returns
  the matrix of forward' with no roll. Spread 0 returns `aim` unchanged.
- **Headers:** the Part A constants stay (NPCs still use them until 114); the player constructors no longer read the `_SUSTAINED_` ones.

### 3. `tf_scope`

Removed: `AccuracyModeFor`, `AccuracyMode`, `TierFollowsZoom`, the P15df.2 `kZoomTierMounts` / `IsZoomTierMount`, and the `zoomSelectsTier`
field of `ScopeDef` (its initializers follow). Kept: `IsBoltActionMount`, `ResumesAfterShot` (the bolt-action zoom drop), `ScopeFor`,
`ItemScope`, `IsSteady` (the scope blur), `OpticFor` (112).

### 4. Network (no `delta.lst` change)

| `weapon_data_t` field | Before | After |
|---|---|---|
| `m_fReloadTime` (16 bits, x100) | sustained % | `deficit` (points, +0.004 bias on the server; 0 = never sent = rested) |
| `fuser1` (signed 22 bits, x1000) | Part A accuracy | `crouchIdle` (s, +0.0004 bias) |
| `iuser1`, `fuser4` | shots, age | unchanged (recoil) |
| `m_fNextAimBonus` | burst spread | written 0, not read |

Gate: `tf_accuracy::AccuracyFor( id )` replaces `GetProfile( id )` in `GetWeaponData` and `Read/WriteWeaponSpecificData`; the client
re-quantises with `QuantizePercent`.

**cl_lw 0 message `TFAccuracy`** (new layout; `CBasePlayerGun::SendAccuracyMessage( float lastSpread )`, `NotifyNonGunDeployed` sends zeros):
BYTE weapon id, SHORT deficit x100, BYTE shots, SHORT last spread x10000, SHORT age x1000, SHORT crouchIdle x1000, BYTE optic item code,
BYTE flags (bit 0 zoomed for accuracy). **Version (Q1, approved 2027-01-02):** `game_shared/tf_version.h` build and minimum client **1.2.0** in
this task (the meaning of the fields and the message changed; a client older than P15dg.2 is refused at connect).

### 5. Client: sample, crosshair, readout

- `LocalAccuracySample`: `profile` and `state` are replaced by `const tf_accuracy::WeaponAccuracy *acc`, `tf_accuracy::Optic optic`,
  `bool accZoomed`, `tf_accuracy::AccuracyState accState` (predicted path: from the gun; cl_lw 0 path: from the message, the optic from its code,
  `acc` from `AccuracyFor`). `LocalNextSpread` advances a copy by the sample's age with `readySeconds` = that age, then `NextShotSpread`.
- `hud_crosshair.cpp`: `spread` = `LocalNextSpread`; the rest reference (the line length and the Range anchor) = `SpreadForPercent( Cap( acc,
  optic, false ) - kStandingMargin )` (the best standing value); `fi.hasProfile` becomes `fi.hasAccuracy`; `fi.gapModel` =
  `PatternFor( id ) ? PatternFor( id )->crosshair : {}`.
- `crosshair_math`: `MovementFactor` is removed and `TargetGap( spreadPx480, userGap, dynamic )` loses the movement argument (the movement
  penalty is in the spread now; keeping the factor would count it twice). Range model (shotguns): `RangeGaps( g, 1.0f, ... )` (the pellet cone is
  constant) and `FrameIn` gains `float aimPx`: the target gap = the Range gap + the gap of the aim-error spread, so a shotgun's crosshair still
  opens on a shot and now also with movement and lost accuracy.
- `hud_spread_debug.cpp` (test build): one line `w=<name> acc=<shot %> cur=<%> cap=<%> reach=<%> pen=<n> move=<class> def=<points>
  idle=<s> ready=<0|1> optic=<token> zoom=<0|1> spread=<>`.
- Zoomed (scope overlay), spectators and the kill cam: unchanged (no crosshair).

### 6. Bots

`in.weaponAccuracy = gunCtx ? gunCtx->AccuracyRecoveredPercent() : 100.0f` (`tf_bot_brain.cpp` ~940, `tf_bot_ghost_run.cpp` ~263). The
difficulty rows keep their numbers (`burstResume` 95-99, `tapAccuracy` 72-85 now read as "percent of the stance's range recovered", so a
standing bot is not held waiting for the crouched-only top). Nothing else in the bots changes: aim error, zoom band, "bots fire at once".

### 7. Single-player / multiplayer

One code path (the gun context and the shared model) for the single-player player, the listen-server host, a remote client (cl_lw 1 and 0)
and the bots. NPCs keep Part A until 114.

## Database changes

None.

## API changes

No HTTP API. Network: the `weapon_data_t` field meanings and the `TFAccuracy` message layout above (changed); no new message.

## Environment variables

None.

## Tests to define

Test build only.
- `client/tf_trigger_selftest.cpp` `TestAccuracyContext` (the gun-context harness): every gun context's `m_weaponAccuracy` equals
  `AccuracyFor( id )`; a fresh AR-10 standing fires at 83 and its deficit goes 5 -> 10; 13 shots floor at 65; no restore while
  `m_flNextPrimaryAttack` > 0 (AWP 1.45 s after a shot), then 1.5 s ready restores 10 points; FAMAS Burst from crouched rested 85, 81, 77
  (4 per round), a burst cut short by an empty magazine costs only the rounds fired, Semi and Full-Auto 2 per round, rounds 2 and 3 spread wider;
  the restore rate follows each row's own restore time (a USP restores at 0.10 s per point, a Desert Eagle at 0.12); deploy, holster and reload keep the deficit; `AccuracyRecoveredPercent` = 100 rested standing; stepping one context per command (0.01 s) and
  one per frame (0.016 s) over 3 s of fire and rest ends within 0.02 points.
- `client/tf_trigger_selftest.cpp` `TestShotgunAimError`: with a fixed seed, the pellets of a pull at accuracy < 100 are the pellets of the same
  seed at 100 % turned by the aim offset; the spread passed to `FireBullets` is the cone; at 100 % the matrix is unchanged.
- `client/scope_selftest.cpp` `TestOpticAccuracyLive`: AWP + ACOG zoomed: cap 100, drop 8; unzoomed 98 / 10; a bare AWP cannot zoom and fires
  at 93 standing; AR-10 + 16x at FOV 40 and at FOV 20: cap 100, drop 3; the right button's bolt drop / resume unchanged.
- `client/crosshair_selftest.cpp` `TestCrosshairFollowsAccuracy`: the gap grows with the deficit and with the movement class (still < walk <
  run < air); running shows the gap of the running spread exactly (no movement factor); `TestShotgunCrosshairAim`: the Range rest gap is the
  same standing, crouched and running; the aim-error gap is added; a shot opens it.

### Existing tests that must change (approved by the human 2027-01-02, Q4)

| File | Tests | Why |
|---|---|---|
| `client/tf_accuracy_selftest.cpp` | `TestSustained`, `TestM4A1Sustained`, `TestScoutSustained`, `TestAK47Sustained`, `TestDragunovSustained` (deleted: the P12u sustained properties of player guns no longer exist; 112's table tests replace them); `TestC4Sustained` (becomes `AccuracyFor( C4 ) == nullptr`); `TestAWP`, `TestAWPSettle`, `TestAWPSpeedBlend`, `TestAWPHolster`, `TestAK47Mac10ModeCone` (deleted: player tiers, settle and mode cones); the lines of `TestAR10Profile`, `TestDragunovProfile`, `TestScoutProfile` that call `tf_scope::AccuracyMode*` (deleted) | item 1 |
| `client/tf_trigger_selftest.cpp` | `TestSustainedContext` (~1641-1730) and the MP5 sustained check (~1557): rewritten as `TestAccuracyContext` with the new numbers | items 3-5 |
| `client/scope_selftest.cpp` | `TestAccuracyModeRowDriven` (deleted); the tier lines of `TestScope`, `TestAugA3Scope`, `TestAR10Scope`, `TestDragunovScope`, `TestScoutScopeRow`, `TestAwpMountedScope` and the P15df.2 / P15df.3 `IsZoomTierMount` checks (deleted) | items 1, 6 |
| `client/crosshair_selftest.cpp` | `TestMovementFactor` (deleted); `TestFutureWeapon`, `TestColtPythonGap`, `TestGlock18Crosshair`, `TestMP7Crosshair`, `TestP90Crosshair`, `TestMac10Crosshair`, `TestAK47Crosshair`, `TestAugCrosshair`, `TestFamasCrosshair`, `TestAR10Crosshair`, `TestDragunovCrosshair`, `TestXM1014Crosshair`, `TestFiringM3Range`, `TestRangeGaps`, `TestStepFrameRange`, `TestSpreadModelUnchanged`, `TestOpticsLive`, `TestHostileValues` and the `TestProfile_f` harness (rewritten against the new sample: they pin Part A spreads) | items 1, 2 |
| `client/tf_weapons_selftest.cpp` | ~309, ~2343, ~2906 "has an accuracy profile" -> `AccuracyFor` | item 9 |

## Files to create/change

- `game_shared/weapons/tf_gun_weapon.h`, `tf_gun_weapon.cpp`; `game_shared/weapon_context.h`, `weapon_context.cpp`
- the 26 gun `.cpp` files (constructor `SetAccuracy`, the shot call), `m3.cpp`, `xm1014.cpp`, `serbu.cpp` (aim error), `awp.cpp`, `scout.cpp`,
  `ar10.cpp`, `dragunov.cpp`, `aug_a3.cpp`, `famas_g2.cpp`, `ak47.cpp`, `mac10.cpp` (mode code removed)
- `game_shared/weapons/tf_scope.h`, `tf_scope.cpp`; `game_shared/weapons/tf_scoped_weapon.cpp` (if it reads the removed functions)
- `server/player.cpp`, `server/client.cpp`, `server/weapons.cpp`
- `client/weapon_predicting_context.h`, `weapon_predicting_context.cpp`, `client/hud_crosshair.cpp`, `client/crosshair_math.h`,
  `crosshair_math.cpp`, `client/hud_spread_debug.cpp`
- `server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_ghost_run.cpp`
- the self-test files above; `game_shared/tf_version.h` (1.2.0 / 1.2.0, Q1 approved)

## Contract

```cpp
class CBasePlayerGun : public CBaseWeaponContext
{
public:
	tf_accuracy::WeaponAccuracy m_weaponAccuracy;
	tf_accuracy::AccuracyState m_accuracy;			// networked: m_fReloadTime (deficit), fuser1 (crouchIdle), iuser1 (shots), fuser4 (age)
	void SetAccuracy( float maxAccuracy, float minAccuracy, float drop, float restoreTime, float burstDrop = -1.0f );	// constructor only
	bool ZoomedForAccuracy() const;
	tf_accuracy::Optic ActiveOptic() const;
	float ConsumeShotSpread();				// the shot's spread; the drop; the log; the cl_lw 0 message
	float BurstRoundSpread();				// the same for a later round of a burst
	void AdvanceAccuracy( float dt );			// after this step's m_flNextPrimaryAttack countdown, both sides
	void RefreshAccuracy( const char *reason, bool notify = true );	// deploy / holster / reload: no state change (R6)
	float CurrentAccuracyPercent() const;
	float AccuracyRecoveredPercent();			// bots
	matrix3x3 AimWithError( const matrix3x3 &aim, float spread, uint32_t seed );	// shotguns (R7)
	void SendAccuracyMessage( float lastSpread );		// server, cl_lw 0
};

struct LocalAccuracySample	// client/weapon_predicting_context.h: profile / state replaced
{
	// ... unchanged fields ...
	const tf_accuracy::WeaponAccuracy *acc;
	tf_accuracy::Optic optic;
	bool accZoomed;
	tf_accuracy::AccuracyState accState;
};

namespace crosshair_math
{
float TargetGap( float spreadPx480, float userGap, bool dynamic );	// MovementFactor removed
// FrameIn: hasProfile -> hasAccuracy; + float aimPx (Range model only)
}
```

## Evidence (short; test build, the agent's own dist, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)

- **Single-player** (`scripts\run.bat x64 +map <a de_ map> +tf_spread_log 1 +tf_spread_debug 1`, `tf_test_give` for the guns):
  1. AWP standing, 5 shots: `TFSPREAD` server and client lines `acc=93, 83, 73, 63, 55`, equal on both sides; no restore during the bolt
     (`def` unchanged until the cycle ends); crouched still 2 s -> `cur=98`.
  2. M4A1 walk / run / jump shots: `pen=5 / 20 / 40`, the stored `def` unchanged by the penalty.
  3. M4A1 + ACOG zoomed standing: `cap=100 cur=95`, drop 1.6; AR-10 + 16x at FOV 20: `cap=100`, drop 3.
  4. FAMAS Burst: 3 rounds, 4 points each. 4b. USP: drop 1, restore 10 points per second standing. 5. M3: `cone=0.0675`, `aim` > 0 after a run, the pattern turned (decals).
  6. Three screenshots of the crosshair: rested standing, running, after a 10-round M4A1 spray.
- **Multiplayer** (listen server `+maxplayers 4` with 2 bots and a second client with `cl_lw 0`): the same AWP sequence on the host and on the
  `cl_lw 0` client (the readout from the message); one `TFBOT burst ... accuracy=` line showing the recovered percent of a bot.
- **Real build:** clean build and `scripts\smoke-map.bat` (quiet `engine.log`, no `Host_Error`).

## Done when

Every player gun fires with the new model on both sides (the evidence lines agree client / server), the crosshair and the readout follow it,
the bots read it; every new and changed self-test passes; both builds are clean; the PRs are merged, tagged and the gitlink bumped.
