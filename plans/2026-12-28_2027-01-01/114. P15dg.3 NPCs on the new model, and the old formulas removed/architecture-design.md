# Architecture design - 114. P15dg.3 NPCs on the new model, and the old formulas removed

- **Task:** 114, P15dg.3. Source: `../weapon-accuracy-p15dg/requirement.md` (item 1 "Part A goes away", item 9 parity; **Q2 answered 2027-01-02:
  NPCs use the new table, the P15dd.3 NPC AWP profile is dropped**; Q4 approved).
- **Depends on:** 113 (no player gun reads Part A any more); so it also waits for P15df to merge (it deletes the Part A rows of the
  AR-10 and Dragunov that P15df edits).
- **Followed by:** 115.
- **Code read:** `server/npc/npc_human.{h,cpp}` (save table ~34-45, `Spawn` weapon pick ~190-210, the per-frame restore ~420-435, the reload
  ~706-712, `TF_FireAt` ~810-880, `LoadAccuracy` / `StoreAccuracy` / `TF_Movement` ~602-628), `game_shared/npc/tf_npc_weapon.{h,cpp}` (NPC
  guns: MP7, P90, AWP, AR-10, Dragunov; no shotgun; `Spec::cycleTime`; sniper style fires crouched), `client/tf_npc_selftest.cpp`
  (`TestNpcSustained`), `game_shared/weapons/tf_accuracy.{h,cpp}` (Part A), the weapon headers' Part A constants.
- **Repos:** PrimeXT `tf/p15dg3-npc-accuracy`, tag `tf-base-N+1`; hl `features/p15dg3-npc-accuracy`.

## Goal

A single-player NPC's gun follows the same accuracy model and table as the player's gun (Q2, human 2027-01-02), and the Part A code (the profiles, the
sustained term, `NpcProfile`) is deleted, leaving one accuracy model in the game.

## Design

### 1. NPCs (`CNpcHuman`)

- **State:** new members `float m_flTfDeficit = 0` and `float m_flTfCrouchIdle = 0` (saved, new field names), `m_iTfShots` and `m_flTfAge`
  kept; `m_flTfAccuracy` and `m_flTfSustained` removed (an old save loads the new fields at their defaults: a rested gun).
  `LoadAccuracy` / `StoreAccuracy` move to `tf_accuracy::AccuracyState`.
- **Numbers:** `tf_accuracy::AccuracyFor( m_iTfWeaponId )` (the player's row: MP7 93/76/3, P90 91/70/2, AWP 98/55/10, AR-10 and Dragunov
  88/65/5); optic `kNoOptic`, zoomed false (an NPC has no attachment; its sniper pose is not a zoom).
- **Restore:** every think, `AdvanceAccuracy( w, kNoOptic, false, st, dt, TF_Movement(), ReadySeconds( m_flTfNextShot - now, dt, false ))`
  (ready = the NPC's own cycle, `m_flTfNextShot` set at each shot). A crouched, still sniper NPC reaches the max after 1 s idle: the AWP's rested
  shot is 98 %, the value P15dd.3 D8 kept (spread 0.005).
- **Shot:** `TF_FireAt` uses `ConsumeAccuracyShot( w, kNoOptic, false, false, st, TF_Movement())` for the spread (the movement penalty applies
  to an NPC that fires while moving, as to a player); the NPC aim error (`CurrentAccuracy`, `tf_npc_aim::Deviate`) is unchanged and applied
  first, as today.
- **Spawn / reload:** `MarkRested` at spawn (a new weapon); a reload keeps the state (R6).
- **Log:** the `TFNPC shot` line replaces `sustained=` with `wacc=<shot %> def=<points>`.
- Death, movement, animation and grounding are not touched (the NPC death-on-the-floor rule needs no new evidence; its self-test keeps passing).

### 2. Deleted (Part A and the sustained term)

- `tf_accuracy`: `ProfileKind`, `FireMode`, `Tier`, `SettleParams`, `RifleParams`, `Profile`, `State`, `Sustained` and its constants
  (`kDefaultMinAccuracy`, `kDefaultAccuracyDrop`, `kDefaultAccuracyStableTime`, `kRecoveryHold`, `kSustainedMaxSpread`, `kDefaultSustained`),
  every Profile (`kUSP` ... `kDragunov`, `kAWPNpc`), `kRegistry`, `kSustainedRegistry`, `GetProfile`, `NpcProfile`, `SustainedFor`,
  `MakeSustained`, `SustainedSpread`, `NoteSustainedShot`, `AdvanceSustained`, `QuantizeSustained`, `ResetState`, `NextAccuracy`,
  `SpeedBlend`, `TierBase`, `NextSpread`, `ConsumeShot`, `Quantize`, `TierName`, `TierNameFor`, `Settle`, `MoveBlend`, the old
  `MarkRested( State & )`, `ModeForTrigger`, `kRunRef`, `DevSetProfileOverride` (replaced by `DevSetAccuracyOverride( int weaponId, const
  WeaponAccuracy * )`, test build, for the crosshair's future-weapon check). Kept: `kAccuracyRefSpread`, `SpreadForAccuracy`,
  `AccuracyFromSpread`, `kStillSpeed`, `kCrouchRecoveryFactor`, `kAgeCap`, `Movement`, `IsStill`, `AdvanceAge` (recoil age), `CrosshairGap`,
  `CrosshairParams` (the shotgun patterns), and all of task 112.
- Weapon headers: the Part A constants and the `_SUSTAINED_` constants (`AWP_SETTLE_*`, `AWP_STILL_SPEED`, `AWP_MOVE_SPEED`,
  `AWP_UNSCOPED_ADD`, `AWP_ZOOM_*_ACC`, `SCOUT_UNSCOPED_ADD`, `SCOUT_STILL_SPEED`, `SCOUT_MOVE_SPEED`, `SCOUT_SETTLE_*`, `AR10_UNSCOPED_ADD`,
  `AR10_SETTLE_TIME`, `AR10_STILL_SPEED`, `AR10_MOVE_SPEED`, `DRAGUNOV_UNSCOPED_ADD`, `DRAGUNOV_ACC_WORST`, `DRAGUNOV_ACC_BEST`,
  `DRAGUNOV_SETTLE_TIME`, `DRAGUNOV_STILL_SPEED`, `DRAGUNOV_MOVE_SPEED`, `DEAGLE_ACC_*`, `FIVESEVEN_ACC_*`, `BERETTAM9_ACC_*`, `P228_ACC_*`,
  `COLTPYTHON_ACC_*`, `COLTPYTHON_RECOVERY_*`, the five `_SUSTAINED_*` sets). A constant another file still reads (grep before deleting: the
  scope blur, the dev meter, the bots) stays, with its comment saying what still uses it.
- `c4.h` comment (the "exempt by construction" note) rewritten: the C4 has no accuracy row.

## Database changes

None.

## API changes

None (no network change; NPCs are server-only).

## Environment variables

None.

## Tests to define

Test build only.
- `client/tf_npc_selftest.cpp` `TestNpcAccuracy` (replaces `TestNpcSustained`): an NPC's row is the player's row for each of the five NPC guns;
  10 standing MP7 shots from rested: 88, 85, ... (3 per shot, floor 76); crouched still AWP NPC: rested shot 98 %, the next 88 %; no restore
  until the NPC's next-shot time; moving NPC: no restore and a walking shot 5 points lower, the deficit unchanged by it; `MarkRested` at spawn.
- `client/tf_accuracy_selftest.cpp`: `TestNoPartA` - `AccuracyFor` is the only accuracy accessor (compile-time: the file no longer names
  `GetProfile`); every gun of the registry has a row (the 112 check, kept).

### Existing tests that must change (approved by the human 2027-01-02, Q2 and Q4)

| File | Tests | Why |
|---|---|---|
| `client/tf_npc_selftest.cpp` | `TestNpcSustained` (rewritten as `TestNpcAccuracy`); any check of the NPC AWP profile (D8) | Q2 |
| `client/tf_accuracy_selftest.cpp` | the Part A tests, deleted: `TestGetProfile`, `TestTierBase`, `TestNextAccuracyPistol`, `TestNextAccuracyShots`, `TestConsumeShot`, `TestProfileTable`, `TestSequences`, `TestFrameRate`, `TestUSP`, `TestColtPython`, `TestHelpers` (its Part A part), `TestXM1014Profile`, `TestSerbuProfile`, `TestGlock18Profile`, `TestDeagleProfile`, `TestFiveSevenProfile`, `TestP228Profile`, `TestBerettaM9Profile`, `TestGalilProfile`, `TestUMP45Profile`, `TestM3Profile`, `TestRifleKind`, `TestAugA3Profile`, `TestAR10Profile`, `TestMP7Profile`, `TestP90Profile`, `TestAK47Profile`, `TestMac10Profile`, `TestM4A1Profile`, `TestScoutProfile`, `TestDragunovProfile`; `TestCrosshairParams` moves to `PatternFor`; the recoil tests (`TestAWPKick`, `TestDragunovPunch`, `TestCsSniperPunch`, `TestCsKickBack`) adapt to `AccuracyState` with the same expectations | item 1 |
| `client/tf_weapons_selftest.cpp` | the Part A field checks of `TestMP5`, `TestTMP`, `TestDeagle`, `TestFiveSeven`, `TestBerettaM9`, `TestP228`, `TestGalil`, `TestUMP45`, `TestScout` -> the weapon's `AccuracyFor` row | item 1 |
| `client/tf_melee_selftest.cpp` | ~751 `GetProfile( knife ) == nullptr` -> `AccuracyFor` | item 1 |
| `client/crosshair_selftest.cpp` | the E14 dev override (`DevSetProfileOverride`) -> `DevSetAccuracyOverride` | item 1 |

## Files to create/change

- `server/npc/npc_human.h`, `npc_human.cpp`
- `game_shared/weapons/tf_accuracy.h`, `tf_accuracy.cpp`; the weapon headers listed above; `c4.h`
- the self-test files above

## Contract

```cpp
class CNpcHuman	// server/npc/npc_human.h (changed members only)
{
	tf_accuracy::AccuracyState LoadAccuracy( void ) const;
	void StoreAccuracy( const tf_accuracy::AccuracyState &s );
	float m_flTfDeficit = 0.0f;	// saved (new name)
	float m_flTfCrouchIdle = 0.0f;	// saved (new name)
	int m_iTfShots = 0;		// kept (recoil-free NPC: the count is informative)
	float m_flTfAge = tf_accuracy::kAgeCap;	// kept
};

namespace tf_accuracy
{
#ifdef TF_DEV_TESTS
void DevSetAccuracyOverride( int weaponId, const WeaponAccuracy *row );	// nullptr clears; AccuracyFor returns it first
#endif
}
```

## Evidence (short; test build, own dist, `TF_LOADOUT_DIR` scratch)

Single-player: an NPC test map with an MP7 NPC and an AWP sniper NPC (`tf_npc` spawn commands), `developer 1`: `TFNPC shot` lines show
`wacc` 92 -> lower under fire for the MP7 and 98 for the crouched, rested AWP; the NPC self-tests pass. Multiplayer: one listen-server smoke
on a de_ map with bots (no NPCs in MP; shows nothing regressed). Real build: `scripts\smoke-map.bat`.

## Done when

NPCs fire with the new model; no file references a removed symbol; every self-test passes; both builds are clean; PRs merged, tagged, gitlink
bumped.
