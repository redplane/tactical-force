# Architecture design - 97. P15db.5 The ACOG in play - zoom, weight, and variants for bots and Gun game

- **Task:** 97, P15db.5, feature **F78**. Decisions V9, V10, V17, V18 and readings R1-R6 of `weapon-variants-p15db/goal.md` (accepted with
  their defaults: R1 the ACOG adds only its 0.45 kg, the AUG A3 has no zoomed penalty; R2 the weight counts only in hand; R3 one pool variant
  per gun per map load, named "ACOG"; R4 Default or a pool variant at equal chance; R5 bots zoom as with the AUG A3; R6 Gun game draws per
  roll, centre line "New weapon: M4A1 (ACOG)", a kept gun keeps its variant).
- **Depends on:** 93 (the table, `CBasePlayerGun::m_attach`, `tf_attach_server::Mount`), 96 (the weapon-data carrier `m_fAimedDamage`
  that the client prediction reads, `tf_attach_client::ViewItem`, the ACOG hidden with the view model).
- **Code read (PrimeXT `origin/master` `7e057c53`; P15dc not merged):** `game_shared/weapons/tf_scope.{h,cpp}` (`ScopeDef`, `kScopes`: the
  AUG A3 row FOV 55, `hideHipCrosshair` false, `hideViewModelZoomed` true, `resumeAfterShot` false, blur 1.5, `zoomSelectsTier` false, its
  reticle and zoom sound; `GetScope`, `AccuracyMode`), `game_shared/weapons/tf_scoped_weapon.{h,cpp}` (`CScopedWeaponContext`: toggle,
  holster / holster-start / reload drops, resume, the `scopezoom` event, `TFSCOPE` log), `game_shared/weapons/aug_a3.{h,cpp}` (no
  `ExtraSpeedPenalty` override: no zoomed penalty; its shot cycle is `ShotInterval( rpm, CycleTime( zoomed ))`, so a picked RPM ignores the
  zoom), `game_shared/weapon_context.h` (`GetSpeedPenalty() = PenaltyFromWeight( WeightKg()) + ExtraSpeedPenalty()`), the six guns' headers
  (`SecondaryAttack() override {}`), `server/player.cpp` (maxspeed from the active item's penalty, the `TFSPEED` log), the client readers of
  the scope row (`client/hud_sniper_scope.cpp`, `client/hud_crosshair.cpp`, `client/events/scope_zoom_event.cpp`, `game_shared/tf_killcam.cpp`
  `ReplayScoped`, `client/weapon_predicting_context.cpp`, `client/hud_spread_debug.cpp`), the bot zoom (`server/bot/tf_bot_brain.cpp`:
  `in.scoped` = sniper or marksman class, `ZoomWant( kind, band )`; the AUG A3 is `WeaponClass::MarksmanRifle`), the bot gives
  (`server/bot/tf_bot_loadout_run.cpp` primary and secondary `GiveNamedItem`; the bot secondary pool is HK USP / TMP), Gun game
  (`server/tf_gungame_server.cpp` `EquipSpawn`, `g_last[slot]`; `game_shared/tf_gungame_rules.cpp` `RollText`).
- **Repos:** PrimeXT only (`tf/p15db5-acog-play`), then the hl gitlink bump.

## Goal

An ACOG gun's right button zooms exactly as the AUG A3's scope does (predicted, with its overlay, sound, accuracy and speed rule), the ACOG
adds 0.45 kg while the gun is in hand, and every map load builds a pool of variants from which bots and Gun game draw beside the Default.

## Design overview

- **"Exactly like the AUG A3" by construction (V9).** An attachment's zoom has no row of its own: `tf_weapon_attach_ids::ScopeLikeWeaponId(
  Acog ) = WEAPON_AUGA3`, and `tf_scope::ScopeFor( weaponId, item )` returns the weapon's own row when it has one, else the AUG A3's row for an
  ACOG. Every reader that today asks `GetScope( weaponId )` for the **weapon in hand** asks `ScopeFor( weaponId, item in hand )`, so the FOV,
  reticle, blur, hidden view model (and the ACOG with it, task 96), crosshair rule, zoom sound and accuracy rule are the AUG A3's and follow
  any future change of that row. The self-test pins the pointer equality.
- **One zoom mechanism, two users.** The zoom operations of `CScopedWeaponContext` (toggle one level, drop at holster start / holster /
  reload start, the `scopezoom` event, the `TFSCOPE` lines) move into free functions in `tf_scoped_weapon.cpp` (`tf_scope_zoom::`), called
  by `CScopedWeaponContext` exactly as today (no behaviour change: `scope_selftest` unchanged) and by `CBasePlayerGun` for a mounted scope.
  The AUG row has `resumeAfterShot` false, so the ACOG never uses the resume flag (`iuser3` stays the gun's kick direction).
- **Prediction (AC4):** the owner's client knows the instance's item from `weapon_data_t.m_fAimedDamage` (task 96), runs the same
  `SecondaryAttack` and sets the predicted FOV as the AUG A3 does; the server's FOV wins as today.
- **Spectators (AC4 "as the AUG A3's"):** the overlay and the zoomed view of a first-person spectator behave as they do for the AUG A3 today
  (the overlay's `observing` gate is unchanged; an in-eye spectator's item for the row comes from clientdata `vuser2.z`, task 96). No
  spectator behaviour is added for the ACOG that the AUG A3 does not have.
- **Weight (V10, R1, R2):** `GetSpeedPenalty() = PenaltyFromWeight( WeightKg() + AttachmentWeightKg()) + ExtraSpeedPenalty()`;
  `CBasePlayerGun::AttachmentWeightKg()` = `tf_weapon_attach::WeightKg( m_attach )` (0.45 kg with the ACOG, about 1.35 u/s slower); the player's
  maxspeed already reads only the weapon **in hand** (R2). While zoomed through a mounted scope, `ExtraSpeedPenalty()` returns
  `tf_attach_zoom::ZoomedExtraPenalty( item )` = the AUG A3's zoomed extra (0 today, R1); the self-test compares it with a real AUG A3 context's
  `ExtraSpeedPenalty()` while zoomed, so a future AUG penalty fails the test until the ACOG follows it. The shot cycle is not touched (R1).
- **The pool (V17, V18, R3, R4):** `tf_variant_pool` (pure) builds, from the attachment table, **one variant per gun that takes an
  attachment** (`kVariantsPerGun` 1; each slot a random item of that gun's list; today ACOG), named `tf_weapon_attach::NameFor` ("ACOG").
  The server builds it at every multiplayer map load (`ServerActivate`) and clears it at `ServerDeactivate` (map change); nothing is written
  to disk. **The draw:** `Draw( pool, classname, roll )` returns Default or one of that gun's pool variants, each with chance
  1 / ( 1 + n ) (today 50 / 50); a gun with no pool variant (the HK USP) always Default, with no roll consumed.
- **Who draws:** a bot whenever its loadout code gives it a gun (class primary, secondary HK USP / TMP, a round or spawn re-roll); a Gun game
  roll for a human or a bot (Random or, with P15dc, Sequential), after the gun is given. Humans' own variants are never used in Gun game (the
  loadout is not used). A picked-up gun keeps what its instance carries (task 93).
- **Bots zoom (R5):** a bot's fire input treats a gun with a mounted scope as scoped and takes the zoom band rule of the AUG A3's kind
  (`ZoomWant( WeaponKind::Marksman, band )`); every other choice (fire mode, close-in approach, long-hall roles) keeps the gun's own kind.

## Database changes

None. The pool lives in server memory for one map load.

## API changes (client-server protocol; no HTTP API)

| Item | Kind | Contract |
|---|---|---|
| `events/scopezoom.sc` | extended use | fired by an ACOG gun's toggle too; `iparam1` = weapon id (as today), **`iparam2` = the Scope item code** (0 for every scoped weapon, as today); the client event takes `ScopeFor( iparam1, iparam2 )` |
| Gun game centre line | text | "New weapon: M4A1 (ACOG)" for a pool variant, "New weapon: M4A1" for Default |

No new message, delta field or cvar in the real game.

## Environment variables

None.

## Contract

### `game_shared/weapons/tf_scope.{h,cpp}` (changed) and `tf_weapon_attach_ids` (changed)

```cpp
// tf_weapon_attach_ids
int ScopeLikeWeaponId( tf_weapon_attach::ItemId item );	// Acog -> WEAPON_AUGA3; None / an item without a zoom -> 0
// tf_scope
const ScopeDef *ScopeFor( int weaponId, tf_weapon_attach::ItemId item );	// GetScope( weaponId ) ?: GetScope( ScopeLikeWeaponId( item )) (nullptr when both are none)
tf_accuracy::FireMode AccuracyModeFor( int weaponId, tf_weapon_attach::ItemId item, bool secondaryHeld, bool zoomed );	// AccuracyMode on ScopeFor's row (AUG row: zoomSelectsTier false -> today's rule)
```

`GetScope`, `AccuracyMode` and the AWP / AUG / AR-10 / Dragunov / Scout rows are unchanged.

### `game_shared/weapons/tf_scoped_weapon.{h,cpp}` (refactor, no behaviour change for scoped weapons)

```cpp
namespace tf_scope_zoom
{
bool Toggle( CBaseWeaponContext &w, const tf_scope::ScopeDef &row, unsigned short zoomEvent, int itemCode );	// one level, next secondary + kToggleDelay, the event, TFSCOPE
void DropForHolster( CBaseWeaponContext &w, const char *why );	// FOV 0 ("holster start" / "holster"), logged when zoomed
void DropForReload( CBaseWeaponContext &w );			// FOV 0 ("reload"), logged when zoomed
bool IsZoomed( const CBaseWeaponContext &w );
}
```

`CScopedWeaponContext::SecondaryAttack / OnHolsterStart / Holster / ScopedReload` call them (with its `m_fResumeZoom` handling kept in the
class).

### `game_shared/weapons/tf_gun_weapon.{h,cpp}` (changed)

```cpp
const tf_scope::ScopeDef *MountedScope() const;	// ScopeFor( m_iId, ScopeItem()) only when GetScope( m_iId ) is null (a scoped weapon never takes an item); else nullptr
bool IsMountZoomed() const;			// MountedScope() && tf_scope_zoom::IsZoomed( *this )
bool MountedScopeSecondary();			// the six guns' SecondaryAttack: Toggle on MountedScope(); false (nothing, AC2) for a plain gun
float AttachmentWeightKg() const override;	// tf_weapon_attach::WeightKg( m_attach )
float ExtraSpeedPenalty() const override;	// IsMountZoomed() ? tf_attach_zoom::ZoomedExtraPenalty( ScopeItem()) : 0
bool IsAimingScoped() const override;		// base || IsMountZoomed() (the AUG A3's shouldered third-person pose, P12z)
void OnHolsterStart() override;			// mounted zoom dropped, then the base
void Holster() override;			// mounted zoom dropped, then the base
unsigned short m_usMountZoom = 0;		// events/scopezoom.sc, precached by the six guns' constructors (PrecacheMountZoom())
```

`DefaultReload` drops a mounted zoom once the reload is certain to start (the AUG's `ScopedReload` point). A drop and death end the zoom by
the same holster / FOV-reset path the AUG A3 takes today. `CBaseWeaponContext` gains `virtual float AttachmentWeightKg() const { return 0; }`
and `GetSpeedPenalty()` adds it (the comment "a weapon overrides WeightKg() and ExtraSpeedPenalty(), never GetSpeedPenalty()" stays true).
`CScopedWeaponContext` overrides `ExtraSpeedPenalty` where it does today (AWP, AR-10, Dragunov, Scout) and `Holster` / `OnHolsterStart` as
today: it never has a mount, so the gun-level overrides change nothing for it.

The six guns (`mp5`, `mp7`, `tmp`, `galil`, `m4a1`, `sg552` headers / .cpp): `SecondaryAttack() override { MountedScopeSecondary(); }` and
`PrecacheMountZoom()` in their constructors; the server weapons' `Precache` adds `tf_attach_server::PrecacheScopeFor( WEAPON_x )` (the AUG
A3 row's zoom sound; the reticle sprite is read by the client overlay from its path as today).

### `game_shared/weapons/tf_attach_zoom.{h,cpp}` (new, pure)

```cpp
namespace tf_attach_zoom
{
float ZoomedExtraPenalty( tf_weapon_attach::ItemId item );	// the ScopeLikeWeaponId weapon's zoomed extra penalty: 0 for the AUG A3 today (R1)
}
```

### Client readers (changed to the item in hand)

`client/hud_sniper_scope.cpp` (live: `ScopeFor( gHUD.m_iCurWeaponId, tf_attach_client::ViewItem())`; replay: `ScopeFor( rz.weaponId,
rz.attach )`, the kill cam `ReplayZoom` gains `attach` from the sample), `client/hud_crosshair.cpp`, `client/events/scope_zoom_event.cpp`
(`iparam2`), `game_shared/tf_killcam.cpp` (`ReplayScoped( weaponId, fov, item = None )`: the old two-argument calls keep their meaning),
`client/weapon_predicting_context.cpp` and `client/hud_spread_debug.cpp` (`AccuracyModeFor`), `server/player.cpp` (the `TFSPEED` log's zoomed
flag through the active gun's `MountedScope()`).

### `game_shared/tf_variant_pool.{h,cpp}` (new, pure) and `server/tf_variant_pool_server.{h,cpp}` (new)

```cpp
namespace tf_variant_pool
{
constexpr int kVariantsPerGun = 1;	// R3
struct Variant { const char *classname; tf_weapon_attach::Mounted attach; std::string name; };	// name = tf_weapon_attach::NameFor( attach )
struct Pool { std::vector<Variant> variants; };
using RollFn = float (*)( void *user );	// [0, 1)
// one variant per class of `rows` that takes an item (each slot: a random item of ItemsFor; a duplicate is not added twice); the table's rows by default
Pool Build( const tf_weapon_attach::Support *rows, int count, RollFn roll, void *user );
Pool BuildFromTable( RollFn roll, void *user );
int CountFor( const Pool &p, const char *classname );
int Draw( const Pool &p, const char *classname, float roll );	// -1 = Default; else the index in p.variants; n = CountFor: roll * ( n + 1 ) picks; n == 0 -> -1
std::string ListText( const Pool &p );	// "weapon_mp5navy:ACOG,weapon_mp7:ACOG,..." (the log)
}
namespace tf_variant_pool_server
{
void BeginMap( void );		// ServerActivate, multiplayer only: BuildFromTable with RANDOM_FLOAT; "TFVARIANT pool map=<m> n=<n> list=<...>"
void EndMap( void );		// ServerDeactivate: cleared; "TFVARIANT pool cleared"
// after a bot or a Gun game player was given the gun `item`: draw and mount (or mount `forced` when given: the P15dc kept gun)
int DrawAndMount( CBasePlayer *pl, CBasePlayerItem *item, const char *why, int forced = -2 );	// returns the pool index (-1 Default); why: bot | gungame
const char *NameOf( int index );	// "" for -1
}
```

Log (both builds): `TFVARIANT draw player=<i> bot=<0|1> gun=<class> variant=<Default|ACOG> why=<bot|gungame> roll=<r>`; the mount itself
logs task 93's `TFATTACH set ... why=bot|gungame`.

### Bots and Gun game hooks

- `server/bot/tf_bot_loadout_run.cpp`: after each `GiveNamedItem` of a primary (both paths) and of the secondary: find the given item (the
  existing lookup) and `DrawAndMount( pl, ni, "bot" )`. The HK USP draws nothing.
- `server/bot/tf_bot_brain.cpp`: `const bool mount = gunCtx && gunCtx->MountedScope() != nullptr;` `in.scoped = ... || mount;`
  `in.zoomWant = ZoomWant( mount ? WeaponKind::Marksman : kind, m_band );` (R5; logged once per contact in the existing `TFBOT` attack line as
  `mount=acog`).
- `server/tf_gungame_server.cpp` `EquipSpawn` (and the roll path): after `TF_GiveLoadoutItem( pl, e->classname )`, `DrawAndMount( pl, gun,
  "gungame" )`; `g_lastVariant[slot]` beside `g_last[slot]`; the centre line `tf_gungame_rules::RollTextWithVariant( displayName,
  NameOf( index ), out, size )` ("New weapon: M4A1 (ACOG)"; `RollText` unchanged for its callers and tests). **P15dc (task 99) is not merged
  on `7e057c53`:** whichever of P15db.5 and P15dc.1 merges second gives the kept gun back with `DrawAndMount( ..., forced =
  g_lastVariant[slot] )` (R6) and covers it in its stage; a map change starts from the new map's pool (edge case).

## Tests to define

### Existing tests that must change

None. `scope_selftest` runs unchanged against the refactored `CScopedWeaponContext`; `RollText`, `ReplayScoped( id, fov )`, `GetScope` and
`AccuracyMode` keep their signatures and values; the six guns' `iuser3` kick round trips are untouched (no resume flag is written).

### Self-tests (test build; `client/tf_weapon_attach_selftest.cpp` additions, pure or on predicting contexts as `scope_selftest` does)

- `TestAcogScopeRow`: `ScopeFor( WEAPON_M4A1, Acog ) == GetScope( WEAPON_AUGA3 )` (the same row) for each of the six; `ScopeFor( id, None )`
  null for the six; `ScopeFor( WEAPON_AWP, Acog )` is the AWP's own row; `AccuracyModeFor` of an ACOG gun zoomed or not = today's
  `AccuracyMode` for the gun (the tier is not changed by the zoom).
- `TestAcogZoomToggle` (an M4A1 predicting context with the ACOG): right button -> FOV 55, again -> 0, next secondary after `kToggleDelay`;
  a shot keeps the zoom; a reload start drops it; holster start drops it; a plain M4A1's right button changes nothing (AC2); the FOV after each
  step equals an AUG A3 context driven by the same steps.
- `TestAcogWeight`: an ACOG M4A1's `GetSpeedPenalty()` = `PenaltyFromWeight( 3.4 + 0.45 )` (about 1.35 u/s more than plain); plain unchanged;
  zoomed: `ZoomedExtraPenalty( Acog )` equals an AUG A3 context's `ExtraSpeedPenalty()` while zoomed (0 today).
- `TestPoolBuild`: `BuildFromTable` gives exactly six variants named "ACOG", one per supported class; `Build` with a 7-row support list (a
  test row for the AK-47) gives seven (a gun added to the table joins it); no duplicates.
- `TestPoolDraw`: n = 1: rolls 0.0 and 0.49 -> Default, 0.5 and 0.99 -> the variant; a class with no variant (HK USP) -> Default for every roll;
  a pool with one gun only still draws; 10 000 seeded rolls within 50 +/- 2 %; an empty pool -> Default.
- `TestGunGameLine`: `RollTextWithVariant( "M4A1", "ACOG" )` = "New weapon: M4A1 (ACOG)", `( "M4A1", "" )` = "New weapon: M4A1".

### Test stages (test build; `tf_test_attach <client#> <stage>`, added to task 96's command)

`zoom` (SP and MP: `tf_test_give ... acog`, the secondary attack zooms to 55 with the AUG's overlay flag, a reload and a weapon switch end it;
the server and the predicted FOV agree), `weight` (the logged maxspeed with an ACOG M4A1 in hand, on the back, plain), `pool` (the pool line at
map load; after `changelevel` a new pool and the `cleared` line), `botdraw` (N bot spawns: each draw logged, both outcomes seen, the HK USP
never mounted, an ACOG bot zooms at range by the Marksman band rule), `gungame-draw` (a Gun game match: rolls of the six guns draw and show the
line; `tf_dev_gungame_roll` to force one of them), `gungame-keep` (only when P15dc is merged: a respawn keeps gun and variant; otherwise the
stage prints `SKIP pending P15dc`).

### Evidence (short; test build, `TF_LOADOUT_DIR` scratch, about 3 rounds per map)

Screenshot of the ACOG zoom overlay next to the AUG A3's; the zoom in SP and on a listen server (the owner and a remote client); a bot match
with pool draws (log lines and a screenshot of a bot's ACOG gun); a Gun game match with an ACOG roll and its centre line.

## Files to create / change

- New: `game_shared/weapons/tf_attach_zoom.{h,cpp}`, `game_shared/tf_variant_pool.{h,cpp}`, `server/tf_variant_pool_server.{h,cpp}`.
- Changed: `game_shared/weapons/tf_scope.{h,cpp}`, `game_shared/weapons/tf_weapon_attach_ids.{h,cpp}`, `game_shared/weapons/tf_scoped_weapon.{h,cpp}`,
  `game_shared/weapons/tf_gun_weapon.{h,cpp}`, `game_shared/weapon_context.h`, the six guns' `game_shared/weapons/*.{h,cpp}` and
  `server/weapons/weapon_*.cpp`, `client/hud_sniper_scope.cpp`, `client/hud_crosshair.cpp`, `client/events/scope_zoom_event.cpp`,
  `client/hud_spread_debug.cpp`, `client/weapon_predicting_context.cpp`, `client/tf_killcam_client.cpp` (`ReplayZoom::attach`),
  `game_shared/tf_killcam.{h,cpp}`, `server/player.cpp`, `server/client.cpp` (`ServerActivate` / `ServerDeactivate`), `server/bot/tf_bot_loadout_run.cpp`,
  `server/bot/tf_bot_brain.cpp`, `server/tf_gungame_server.cpp`, `game_shared/tf_gungame_rules.{h,cpp}`, `server/tf_attach_test.cpp`,
  `client/tf_weapon_attach_selftest.cpp`, the CMake lists.
- hl: the gitlink bump; `plans/.../97. .../evidence.md`.

## Done when

The x64 real and test builds are clean; `tf_attach_selftest`, `scope_selftest` and every existing self-test pass; the stages above pass
(`gungame-keep` passes or is recorded pending P15dc); the zoom screenshots and the bot / Gun game logs are in the evidence; one real-build
smoke run.
