# P15cf.4: Bots fight by the weapon they hold: architecture design

- **Task:** P15cf.4 (`plans/2026-12-21_2026-12-25/p15cf4-bot-weapon-tactics/`), feature F15cf.4. Bots are multiplayer only.
- **Depends on:** none (after P15cf.3 in the build order: both touch the bot code). P15cf.5 and P15cf.9 use its bands, fire-mode switch and approach.
- **Branches:** fork `tf/p15cf4-bot-weapon-tactics` from the latest `tf-base-N`; hl `features/p15cf4-bot-weapon-tactics`.
- **Status: ready.** No existing self-test changes (the new rules enter `DecideFire` through a new field with a default). No open question.
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

A bot picks its distance, fire mode and zoom from the class of the weapon in its hand and the range band of its target: shotguns and SMGs close in
cover to cover, rifles fire burst / semi / short bursts at medium and long range and automatic up close, sniper and marksman rifles zoom before they
fire at 8 m or more; pistols are unchanged.

## Findings (code)

- The fight is `CTfBot::FightStep` (`server/bot/tf_bot_brain.cpp:470-700`): it fills `tf_bot::FireInput` and calls `tf_bot::DecideFire`
  (`game_shared/bot/tf_bot_combat.cpp:53-88`). Today `semi` is true for pistols, shotguns, marksman and sniper rifles, `burst` is always false, a
  scoped weapon zooms above `kZoomDist` 800 u (20 m) and unzooms below, a full-auto gun fires `burstRounds` (difficulty) then waits for its sustained
  accuracy (P15bb.3a), a non-scoped gun above `kTapDist` 1000 u taps. The bot stands still while it fires, walks to a target farther than 1500 u, and
  advances on a 6 s duel in 2 s turns.
- The bots never change fire mode. A weapon's modes are `tf_trigger::ModeDef` (`game_shared/weapons/tf_trigger_mode.h`); the switch is the `IN_ALT1`
  button (`server/player.cpp:4215`, the human's T key), refused while the shoot / reload animation runs, cycling Semi -> Full-Auto -> Burst.
  Rifles today: AK-47, M4A1, Galil (Semi + Auto), FAMAS, SG 552 (Semi + Auto + Burst); no auto-only rifle exists now but the rule must hold for one.
- The registry classes (`game_shared/weapons/tf_weapon_registry.cpp`): AWP, Scout, AR-10, Dragunov = `SniperRifle`; AUG A3 = `MarksmanRifle` (scoped,
  Semi + Auto); MP5, MP7, P90, UMP-45, MAC-10 = `SubmachineGun`; M3, XM1014 = `Shotgun`; the TMP and the Serbu are `Pistol` (Secondary slot).
- `CTfBot::Send` (`server/bot/tf_bot.cpp:96`) is the one place the bot's buttons reach the engine (`m_extraButtons` adds one-command buttons).
  `CTfBot::WalkTo` walks the waypoint graph; `tf_nav_world::Graph().NearestCandidates` lists nodes near a point (used by the Retreat task).

## Decisions

| # | Decision |
|---|---|
| D4.1 | **Range bands** (decision 4): close < 8 m (315 u), medium 8-30 m, long > 30 m (1181 u). `tf_bot::BandFor( dist, previous )` with a hysteresis of `kBandHysteresisM` 0.5 m on each side of a boundary: the band moves out only at boundary + 0.5 m, in only below boundary - 0.5 m; no previous band -> plain boundaries. Reason: 0.5 m is more than a strafe step per tick and keeps the mode switch (an animation) from stuttering at 8 m. |
| D4.2 | **Weapon kind** from the registry class: `Shotgun`, `Smg` (SubmachineGun), `Rifle`, `Marksman` (MarksmanRifle), `Sniper` (SniperRifle), `Pistol` (Pistol: also the TMP and the Serbu), `Other` (melee, shield, grenade, C4, tools). Pistols and Other: today's behaviour, nothing below applies. |
| D4.3 | **Rifle fire mode** (decision 6): close -> Full-Auto; medium and long -> Burst when supported, else Semi when supported, else Full-Auto fired in short bursts of 2 or 3 rounds (rolled 50 / 50 at each burst start, then the existing pause for the sustained accuracy, `kBurstMaxPause`). A mode the weapon does not have is never asked (edge case "no mode switch": the bot uses what it has). The AUG A3 (`Marksman` with Full-Auto) follows this rule for its fire mode and D4.5 for its zoom. |
| D4.4 | **The switch** (`CTfBot::WantTriggerMode`): when the wanted mode differs from `GetTriggerMode()`, the bot holds fire and presses `IN_ALT1` for one command (through `m_extraButtons`), again every `kModeSwitchRetry` 0.6 s while it differs (Burst may be two presses away); after `kModeSwitchGiveUp` 1.5 s it fires in the current mode and tries again after `kModeSwitchCooldown` 3 s. The server's own rules apply (refused during an animation), so the client shows the bot's real mode. SMGs keep their current mode (auto with the P15bb.3a burst control). |
| D4.5 | **Zoom** (decision 4, 5): `Sniper` and `Marksman` kinds want the zoom in the medium and long bands and fire only zoomed there (DecideFire's existing "zoom first, then shoot"); in the close band they unzoom / stay unzoomed and fire from the hip (no time spent zooming). Passed to `DecideFire` by the new `FireInput::zoomWant` (-1 = today's `kZoomDist` rule, 0 no, 1 yes). The existing switch to the secondary (`DecideAmmo`, `kSwitchDist`) is unchanged. |
| D4.6 | **Close in** (decisions 4, 7): a `Shotgun` bot whose Seen target is farther than `kShotgunCloseM` 5 m, an `Smg` bot farther than `kSmgCloseM` 10 m, closes in; it stops at that distance and fights there; it closes in again only beyond target + `kApproachResumeM` 2 m (hysteresis). Within target + `kRushM` 4 m it rushes straight at the enemy. Farther, it hops cover to cover: the next node within `kCoverHopU` 512 u of the bot whose floor + 36 u is hidden from the enemy's eye (one trace), that is at least `kCoverHopGainU` 96 u nearer the enemy than the bot, the nearest such node first; at a hop node it pauses `kCoverHopPause` 0.4 s (fires if it can) then picks the next. No such node: it walks straight at the enemy (no freeze). No route (the enemy on a ledge: the path search fails, or `kApproachStuckSeconds` 3 s without getting 32 u nearer): it fights from where it is until the target changes. |
| D4.7 | **Fire while closing:** a shotgun fires only within `kShotgunUsefulM` 15 m, an SMG within `kSmgUsefulM` 30 m (the medium band); beyond, the bot closes in without spraying. Inside, `DecideFire` decides as today (Semi release for the shotgun, the burst control for the SMG). |
| D4.8 | **Not changed:** target choice, the shield tactics (P15ba.8 wins: a shield tactic in progress skips D4.6), the spacing slide, the follower slot, the last-seen fire, reloads (`DecideAmmo`), the knife (P15as.4). The VIP bot and a bot on a mission task that must not move (Defuse, Cover, Defend, Guard, DropGuard roles, planting) do not close in (D4.6 off), but D4.3 and D4.5 apply. |
| D4.9 | **Logs** (both builds, on change only, `at_console`): `TFBOT tactics slot=<n> weapon=<class> kind=<kind> band=<close|medium|long> mode=<semi|auto|burst> zoom=<0|1> move=<hold|cover|rush|stuck> dist=<m>`, and `TFBOT firemode slot= from= to= presses= result=ok|gave-up`. The test build adds `tf_dev_bot_tactics_log 1` for one line per second per fighting bot. |

## Database changes / API changes / Environment variables

None. Test build only: the cvar `tf_dev_bot_tactics_log` (0 / 1) and the command `tf_test_bottactics`.

## Contract

```cpp
// game_shared/bot/tf_bot_weapon_tactics.h (new, pure, both DLLs)
namespace tf_bot
{
constexpr float kCloseBandM = 8.0f, kLongBandM = 30.0f, kBandHysteresisM = 0.5f;
constexpr float kShotgunCloseM = 5.0f, kSmgCloseM = 10.0f, kApproachResumeM = 2.0f, kRushM = 4.0f;
constexpr float kShotgunUsefulM = 15.0f, kSmgUsefulM = 30.0f;
constexpr float kCoverHopU = 512.0f, kCoverHopGainU = 96.0f, kCoverHopPause = 0.4f, kApproachStuckSeconds = 3.0f;
constexpr float kModeSwitchRetry = 0.6f, kModeSwitchGiveUp = 1.5f, kModeSwitchCooldown = 3.0f;
constexpr int kShortBurstMin = 2, kShortBurstMax = 3;
enum class Band : unsigned char { None = 0, Close, Medium, Long };
enum class WeaponKind : unsigned char { Other = 0, Pistol, Shotgun, Smg, Rifle, Marksman, Sniper };
Band BandFor( float distU, Band previous );			// D4.1 (meters x 39.37); NaN or negative -> previous (None -> Close)
WeaponKind KindOf( int weaponClass );				// tf_weapon_registry::WeaponClass as int
const char *BandName( Band b );	const char *KindName( WeaponKind k );
struct ModeWant { int mode; int shortBurst; };			// mode: a tf_trigger::TriggerMode flag, 0 = leave as it is; shortBurst: rounds per short burst (0 = the P15bb.3a limit)
ModeWant WantedMode( WeaponKind k, Band b, int supportedMask, float roll );	// D4.3; roll in [0,1) picks 2 (< 0.5) or 3
int ZoomWant( WeaponKind k, Band b );				// D4.5: 1 / 0 for Sniper and Marksman, -1 for every other kind
float CloseInTargetU( WeaponKind k );				// D4.6: 5 m / 10 m in units, 0 = this kind does not close in
enum class Approach : unsigned char { None = 0, Hold, Cover, Rush };
Approach ApproachFor( WeaponKind k, float distU, bool closing );	// D4.6 with the 2 m resume hysteresis (closing = it was closing in last tick)
bool FireWhileClosing( WeaponKind k, float distU );		// D4.7
}

// game_shared/bot/tf_bot_combat.h
struct FireInput { ...; signed char zoomWant = -1; };		// appended: -1 today's kZoomDist rule, 0 unzoomed, 1 zoomed
// DecideFire: wantZoom = zoomWant < 0 ? ( scoped && dist > kZoomDist ) : ( scoped && zoomWant == 1 )

// server/bot/tf_bot.h (CTfBot, new members in server/bot/tf_bot_tactics_run.cpp)
tf_bot::Band m_band = tf_bot::Band::None;
bool WantTriggerMode( CBasePlayer *pl, int mode, float now );	// D4.4: true when the weapon is in that mode (fire allowed)
bool CloseInStep( CBasePlayer *pl, const tf_bot::Entry &te, float dist, float dt );	// D4.6: true when it moved this tick
```

## Files to create / change (fork)

- New: `game_shared/bot/tf_bot_weapon_tactics.{h,cpp}`, `server/bot/tf_bot_tactics_run.cpp` (both globbed).
- `game_shared/bot/tf_bot_combat.{h,cpp}`: `zoomWant`.
- `server/bot/tf_bot.h`, `server/bot/tf_bot_brain.cpp` (`FightStep`: band, kind, `WantedMode`, `WantTriggerMode`, `zoomWant`, `CloseInStep`, the
  short-burst limit), `server/bot/tf_bot_manager.cpp` (the dev cvar).
- New `server/bot/tf_bot_tactics_test.cpp`: `tf_test_bottactics` (test build).
- `client/tf_bot_selftest.cpp`: the tests below.
- `TACTICAL_FORCE.md`: "Bot weapon tactics (P15cf.4)"; hl: gitlink bump, plan, evidence.

## Tests to define

Client self-test `tf_bot_selftest` (pure):
- `TestRangeBands`: 7.9 m Close, 8.0 m Medium, 30.0 m Medium, 30.1 m Long with no previous band; from Close: 8.4 m Close, 8.5 m Medium; from Medium:
  7.6 m Medium, 7.4 m Close; from Medium: 30.4 m Medium, 30.5 m Long; from Long: 29.6 m Long, 29.4 m Medium; NaN keeps the previous; 0 m Close.
- `TestWeaponKinds`: every registry row maps to the kind of D4.2 (AWP, Scout, AR-10, Dragunov Sniper; AUG Marksman; the five SMGs Smg; M3, XM1014
  Shotgun; AK-47, M4A1, Galil, FAMAS, SG 552 Rifle; TMP, Serbu, every pistol Pistol; knife, shield, grenades, C4, tools Other).
- `TestWantedMode`: FAMAS (Semi | Auto | Burst) close Auto, medium Burst, long Burst; M4A1 (Semi | Auto) medium Semi, close Auto; an Auto-only mask
  medium -> Auto with shortBurst 2 (roll 0.2) / 3 (roll 0.7), close -> Auto with shortBurst 0; a Semi-only rifle mask close -> Semi (never an
  unsupported mode); Smg, Pistol, Shotgun -> mode 0 (leave); AUG (Marksman, Semi | Auto) medium Semi, close Auto.
- `TestZoomWant`: Sniper / Marksman Close 0, Medium 1, Long 1; Rifle -1; `DecideFire` with `zoomWant` 1 at 400 u unzoomed -> attack2, no attack;
  `zoomWant` 0 at 1500 u zoomed -> attack2 (unzoom) and may fire; `zoomWant` -1 keeps the existing 800 u rows (the existing tests stay as they are).
- `TestCloseIn`: Shotgun 197 u target, Smg 394 u, Rifle / Sniper / Pistol 0; `ApproachFor` Shotgun at 20 m Cover, 8.5 m Rush, 4.9 m Hold, 6.9 m
  while holding Hold, 7.1 m while holding Rush (resume past 7 m, within the 9 m rush distance); Smg 13 m Rush, 15 m Cover, 30 m Cover, 9 m Hold;
  Rifle None at any distance.
- `TestFireWhileClosing`: Shotgun 14.9 m yes, 15.1 m no; Smg 29.9 m yes, 30.1 m no; other kinds yes.

Server in-game test `tf_test_bottactics` (test build, bots and a dummy target placed at a distance; `TFBOTTACTICSTEST ok|FAIL`):
- a FAMAS bot at 15 m reaches Burst (the weapon's mode) and fires bursts; at 5 m Full-Auto; an M4A1 at 15 m Semi.
- an AWP bot at 15 m zooms before its first shot; at 5 m it fires unzoomed.
- an M3 bot at 20 m ends within 5 m of the target, logging at least one `move=cover` or `move=rush`; an MP5 bot ends within 10 m.
- a target on a ledge with no route: the shotgun bot logs `move=stuck` and still fires.

Existing tests that must change: none. `TestNavSourcePriority` keeps passing.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, bots given weapons with `tf_test_give` / `give`, a map with a `.pwf`)

Log lines and screenshots: a shotgun bot and an SMG bot closing in cover to cover then rushing; a rifle bot switching to burst / semi at medium and
auto at close (`TFBOT firemode`, and the client HUD of a spectated bot showing the mode); a sniper bot zooming before it fires at medium range and
firing unscoped under 8 m; the `tf_test_bottactics` and self-test PASS lines; real-build smoke (quiet `engine.log`, no Host_Error); single-player
smoke unchanged.

## Done when

The self-tests and `tf_test_bottactics` pass, the evidence shows the four behaviours, both builds are clean, the smoke runs are clean,
`TACTICAL_FORCE.md` documents the tactics.
