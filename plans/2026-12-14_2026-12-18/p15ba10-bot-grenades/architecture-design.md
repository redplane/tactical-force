# P15ba.10: bots carry and throw M61s and flashbangs to flank and push: architecture design

- **Task:** `p15ba10-bot-grenades/`. Feature **F15ba.10** (human, 2026-12-13, answer to OQ-8.3 of P15ba.8).
- **Depends on:** P15ba.9 (bots are blinded; `Retreat`, the facing override), P15ac / P15af / P15ag (grenade rules, throw state machine,
  flashbang), P15ba.3 / P15ba.4 (VIP kit, as_ ban), P15as.5 (melee-only maps), P15o phases A to D, P14b. **Build order:** after P15ba.9, before
  P15ba.8 (the shield tactics use `ThrowGrenade` and the aim helpers defined here).
- **Branches:** fork `tf/p15ba10-bot-grenades` from the latest `tf-base-N`; hl `features/p15ba10-bot-grenades`.
- **Status: READY.** No existing test changes (checked: `TestGrenadeRegistry`'s "a bot rates a grenade 0" stays true, the throw path selects a
  grenade by name, never through the gun rating). No open questions.
- **Author:** architect agent, 2026-12-13. No production code.

## 0. What the code does today

- Bots spawn with the USP, the knife and a rolled primary (`TF_GiveDefaultLoadout`, `CTfBot::GiveRolledPrimary` at `round` / `spawn` in
  `tf_bot_manager.cpp`); the bot VIP gets the fixed kit (M61 x1, flashbang x1, P15ba.3). A human who chooses both grenades in his loadout gets the
  max carry of each (2 + 2, `TopUpReserve`; `tf_loadout_test` checks it).
- Bots never rate, pick up or throw grenades (`RateWeapon` row 0, `WeaponStep` skips class 7, the pickup skips them).
- The throw: `tf_grenade::Step` on the attack button (press = pull pin, Armed while held, release = throw); the velocity is
  `tf_grenade::ThrowVelocity( def, { dir = LaunchPitch( view ), power, playerVel, runSpeed, releaseHeight } )`, capped so the landing is never
  beyond `throwRange` (12 m standing, 15 m at a full run); the grenade bounces (`kFloorRestitution` 0.3, `kFloorTangentKeep` 0.8) and rolls.
- M61: 150 damage linear to 0 at 8 m (315 u), fuse 4 s. Flashbang: 15 m (590 u) effect, fuse 1.5 s; any non-glass wall between the burst and an eye
  blocks the screen effect; facing away cuts it only 5 %. After P15ba.9 it blinds bots too.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | What a bot carries (AC1) | "Like a human who chose them": every bot that is not the VIP gets **the M61 and the flashbang, each topped up to its max carry (2 + 2)**, by the same give + `TopUpReserve` the human loadout uses, at the same moments it gets its rolled primary (`round`, `spawn`) through `CTfBot::GiveRoundGrenades( pl, why )`. A bomb-defuse survivor that keeps what it carries is topped up to the max carry, never above. The **as_ ban** applies (`ITfGameMode::WeaponBanned`: no M61 on as_ maps for anyone but the VIP); **fy_ / aim_** melee-only maps give none; the **bot VIP** keeps his fixed kit (1 + 1). Bots still never pick grenades up from the ground (the P15ac rule is kept; out of scope). | The human: "Bot is like human, they can carry grenades and flashbang". |
| D2 | When a bot throws (AC2) | Pure `tf_bot::DecideGrenade( in )` at the 2 Hz grenade tick, only in a Live round, never frozen, never while blind (P15ba.9), never while a `ThrowGrenade`, `Retreat`, `PlantBomb`, `DefuseBomb` or `EscapeFromBomb` task runs. An **opportunity** is one of: (a) **Hunt push**: the bot hunts an enemy whose last known position (sources Seen-gone-LastSeen, Hit, Heard, Team; never `Server`, which would be a wallhack grenade) is within throw reach and not in the bot's view; (b) **Route push**: a mission move (`MoveToPosition` of a Rush / Fetch / Escort / VipEscape / Hunt role) whose next 600 u of path pass within 400 u of such a known enemy; (c) **Stalled duel**: the existing "duel that does not end" (6 s on one target, P15o) when the target is not in view right now; (d) **Group**: 2 or more enemies Seen within 150 u of each other, within reach. Per opportunity the bot **rolls once** its willingness `kThrowWill[difficulty]` (Easy 0.3, Normal 0.6, Hard 0.85, Expert 1.0). Choice: **flashbang** first when a flash landing exists (D3) and the bot will push afterwards (a, b, c); **M61** when a frag landing exists (D4) (always for d); none -> no throw. After a flashbang the bot **pushes**: its hunt / route desire is raised to 89 for the blind window (`strength x 5 s`, at least 1.5 s) and it walks on to the enemy's position; after an M61 it waits for the burst (fuse 4 s) holding its position facing the spot, then pushes. | The human: "they should utilise them to flank a position". The four opportunities are the moments a human throws before pushing. |
| D3 | A flash that blinds them, not us (AC2, AC3) | Candidate landing points: the waypoint nodes within 300 u of the enemy's known position (and the position itself), each the floor point. A point is a **flash landing** when: the trace **bot eye -> burst point** (point + 16 u) is blocked by a non-glass wall (the bot will not see the flash, P15ag rule) **or** the burst is beyond 590 u from the bot's eye; the trace **enemy eye -> burst** is clear (`TF_FlashPath` semantics: glass counts as clear); **no teammate** (human or bot) within 590 u has a clear eye line to it; the predicted flight reaches it (D5). Best = the one nearest the enemy. | Blinding the enemy and not the thrower or his team is what makes the flash a push tool; it uses the exact walls rule of the flash. |
| D4 | A frag that hurts them, not us (AC3) | Landing = the enemy's known position (for a group, the group centroid). Valid when the bot's eye is at least `blastRadius + kFragSafetyMargin` (315 + 32 u) from it, **no teammate** within `blastRadius + 32` of it, and the flight reaches it. | AC3: never hurt itself or a teammate (friendly fire may be on). |
| D5 | Aiming the real throw (AC4) | Pure `tf_bot::GrenadeArc( grenadeWeaponId, eye, viewPitch, viewYaw, out points )` samples the flight from `tf_grenade::ThrowVelocity` (the bot stands still: `playerVel` 0) under real gravity (`kRealGravity`, as the grenade entity) at 0.05 s steps up to 2 s. The server traces the segments (`ignore_monsters`) to find the first impact. Pure `tf_bot::GrenadeViewPitch( id, horiz, dz, releaseHeight, &pitch )` gives the low-arc start pitch (bisection, the same velocity function); the server then refines by tracing up to 3 arcs (pitch +- 2 degrees) and keeps the one whose first impact is nearest to the landing point minus `kThrowShortFraction` 0.15 of the distance (the roll), within `kLandTolerance` 48 u, else not reachable. | The bot uses the grenade's own physics; no second model. Walls and ceilings on the arc are respected by the traces. |
| D6 | The throw itself | New task **`ThrowGrenade`** (appended to `TaskId`, desire 88): select the grenade by class name -> wait for the draw (`tf_grenade` state Idle) -> turn to the chosen yaw / pitch -> hold attack (pin pull) until `Armed` and the view is within 3 degrees -> **re-check the safety** (D3 / D4 with the current positions) -> release -> wait for `Throwing` to end -> complete; the weapon step then selects the best gun. Abort (switch to the gun: a pulled pin goes back in by `holster_pulledpin`, nothing is thrown, P15af) when the safety fails at the release, an enemy appears within 400 u in view, the bot is hit, or after 5 s. | AC4: the same states and physics as a human. |
| D7 | No spam (AC3) | Per bot: `kThrowCooldown` 8 s per grenade type. Per team: a throw marks its landing point for `kTeamSpotTime` 4 s; no teammate throws within `kTeamSpotRadius` 300 u of a marked point (a small table in `tf_bot_manager`, cleared each round). | AC3. |
| D8 | The as_ ban and the VIP | The ban removes the M61 at the give (D1); the throw only uses what the bot carries. The bot VIP throws his own M61 and flashbang by the same rules (they are not banned for him). | P15ba.4. |
| D9 | Logs (both builds) | `TFBOT grenades slot=<n> m61=<n> flashbang=<n> why=<round|spawn|keep> banned=<0|1>`; `TFBOT throw-plan slot=<n> kind=<frag|flash> why=<hunt|route|duel|group|shield> target=<ent> land=(x y z) dist=<u> pitch=<deg> impact-err=<u>`; `TFBOT throw slot=<n> kind=<k> result=<thrown|aborted> why=<...>`; `TFBOT push slot=<n> after=<flash|frag> until=<s>`. | |

## 2. Database / API / network / environment

None. Test build only: `tf_test_botgrenade` (6.2), cvar `tf_dev_bot_throwwill <-1|0|1>` (-1 = the roll, 0 never, 1 always).

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_types.h`

`TaskId`: `ThrowGrenade` appended after `Retreat` (P15ba.9), before `Count`; desire 88; name `"throw"`.

### 3.2 `game_shared/bot/tf_bot_grenade.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr float kThrowCooldown = 8.0f, kTeamSpotTime = 4.0f, kTeamSpotRadius = 300.0f;
constexpr float kFragSafetyMargin = 32.0f, kThrowShortFraction = 0.15f, kLandTolerance = 48.0f, kFlashCandRadius = 300.0f;
constexpr float kRoutePassDist = 400.0f, kRouteLookAhead = 600.0f, kGroupRadius = 150.0f, kPushDesire = 89.0f, kMinPushTime = 1.5f;
float ThrowWill( Difficulty d );		// 0.3 / 0.6 / 0.85 / 1.0
enum class Opportunity : unsigned char { None = 0, Hunt, Route, Duel, Group, Shield };
const char *OpportunityName( Opportunity o );	// "none" "hunt" "route" "duel" "group" "shield"
enum class GrenadeKind : unsigned char { None = 0, Frag, Flash };
struct GrenadeIn
{
	bool live, frozen, blind, busyTask;
	Opportunity opp; bool willRoll;		// the once-per-opportunity roll won
	bool hasFrag, fragLanding, fragCooldown;	// fragLanding: D4 found a valid landing; fragCooldown: still cooling down (own or team spot)
	bool hasFlash, flashLanding, flashCooldown;
	bool willPush;				// the opportunity is followed by a push (Hunt, Route, Duel, Shield)
};
GrenadeKind DecideGrenade( const GrenadeIn &in );	// D2 order; None when any gate fails
// D4: frag safety
bool FragSafe( float botToLanding, float blastRadius, const float *teammateToLanding, int nTeam );
// D3: flash landing, the traces done by the caller
struct FlashCand { bool botEyeBlocked; float botEyeDist; bool enemyEyeClear; bool teammateClearWithin; bool reachable; float toEnemy; };
int PickFlashLanding( const FlashCand *c, int n, float flashRadius );	// -1 none; the valid one nearest the enemy
// D5
bool GrenadeViewPitch( int grenadeWeaponId, float horiz, float dz, float releaseHeight, float &pitchOut );	// false beyond reach
int GrenadeArc( int grenadeWeaponId, const Vec3 &eye, float viewPitch, float viewYaw, Vec3 *out, int max );	// sample points, 0.05 s apart
Vec3 AimPointFor( const Vec3 &from, const Vec3 &landing );	// landing pulled kThrowShortFraction of the horizontal distance toward `from`
// D7
struct TeamSpot { Vec3 pos; float until; };
bool SpotTaken( const TeamSpot *spots, int n, const Vec3 &p, float now );
}
```

### 3.3 Server

- `server/bot/tf_bot_loadout_run.cpp`: `CTfBot::GiveRoundGrenades( CBasePlayer *pl, const char *why )` (D1); called next to every
  `GiveRolledPrimary` call in `tf_bot_manager.cpp` (the VIP and melee-only skips as there).
- `server/bot/tf_bot.h`: `void GrenadeStep( CBasePlayer *pl, float now );` (2 Hz, from `BrainDecide`), `void ThrowStep( CBasePlayer *pl, float dt );`,
  `bool PlanThrow( CBasePlayer *pl, tf_bot::GrenadeKind k, const Vector &landing, int targetEnt, tf_bot::Opportunity why );` (public: P15ba.8 calls it
  with `Opportunity::Shield` and its own landing point), the throw state (`m_throwKind`, `m_throwYaw`, `m_throwPitch`, `m_throwLand`, `m_throwPhase`,
  `m_throwAt[2]`, `m_pushUntil`, `m_oppRolled`).
- `server/bot/tf_bot_grenade_run.cpp` (new): `GrenadeStep` (opportunities, landing candidates and their traces, the arc traces), `PlanThrow`, `ThrowStep`.
- `server/bot/tf_bot_manager.{h,cpp}`: the team spot table (`MarkSpot`, `SpotTaken`), cleared at the round start.
- `server/bot/tf_bot_brain.cpp`: `RunTask` dispatches `ThrowGrenade`; `WeaponStep` does nothing while it runs; the push desire (D2).
- `server/bot/tf_bot_grenade_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botgrenade`.

## 4. Files

Fork: `game_shared/bot/tf_bot_grenade.{h,cpp}` (new), `game_shared/bot/tf_bot_types.h`, `game_shared/bot/tf_bot_tasks.cpp`, `server/bot/tf_bot.h`,
`server/bot/tf_bot_brain.cpp`, `server/bot/tf_bot_loadout_run.cpp`, `server/bot/tf_bot_manager.{h,cpp}`, `server/bot/tf_bot_grenade_run.cpp` (new),
`server/bot/tf_bot_grenade_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt`, `client/tf_bot_selftest.cpp`,
`TACTICAL_FORCE.md` (Bots: "Bot grenades (P15ba.10)"; Player grenades: the "bots do not throw" notes replaced). hl: plan, evidence, gitlink.

## 5. Edge cases

- A grenade in hand when the round ends or the bot dies: the normal P15ac paths (a pulled pin at death drops a live grenade as for a human).
- The enemy moves during the pin pull: the release re-check (D6) uses his current known position; a frag that is no longer safe is aborted.
- Low ceilings / doorways: the arc traces reject a blocked arc; no throw.
- Water: a landing point in water is skipped (`UTIL_PointContents`).
- Team spot table full (32 entries): the oldest entry is replaced.
- No waypoints: flash candidates are only the enemy's position itself; routes (b) do not exist; never a crash.
- Classic / free-for-all: "teammate" = `PlayerRelationship == GR_TEAMMATE` (none in free-for-all: only the self checks).

## 6. Tests

### 6.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotGrenadeDecide`: every gate of `DecideGrenade` (not live, frozen, blind, busy, no opportunity, roll lost, no landing, cooldown) and the order
  (flash before frag when both and a push follows; frag for a group; frag only; flash only; none).
- `TestBotFragSafe`: bot at 346 / 347 u (radius 315 + 32), a teammate inside / outside, NaN distances.
- `TestBotFlashLanding`: blocked eye vs open eye within 590 u vs beyond 590 u, enemy eye blocked, teammate clear within, unreachable; the nearest valid wins.
- `TestBotGrenadePitch`: for the M61 and the flashbang, horizontal 150 to 450 u and dz -64 / 0 / +64: flying `GrenadeArc` at the returned pitch meets the
  landing height within 8 u of the asked distance; 600 u -> false; `AimPointFor` pulls 15 % toward the thrower.
- `TestBotThrowWill`, `TestBotSpotTaken` (inside / outside 300 u, expired).
- `TestBotGrenadeGive`: a pure helper `BotGrenadeCounts( bannedFrag, meleeOnly, isVip, held[2], maxCarry[2] )` -> 2 + 2; banned -> 0 + 2; melee-only -> 0 + 0;
  VIP -> unchanged; a survivor holding 1 -> topped to 2.
- Unchanged and still passing: `TestGrenadeRegistry` ("a bot rates a grenade 0").

### 6.2 `tf_test_botgrenade <bot#> <stage>` (server, test build; `TFBOTGRENTEST stage=<s> ... ok|FAIL`)

`give` (the bot holds 2 + 2 on de_dust2_cz, 0 + 2 on as_oilrig, 0 + 0 on fy_dust_c11); `frag <target#>` (the target at 400 u behind a crate, known by a heard
shot; forced will 1): ok when a `throw ... kind=frag result=thrown` line, the burst within 64 u of the target's position, the target damaged, the bot and
its teammates not; `flash <target#>` (the target round a corner): ok when the target's `TFFLASH send` (human) or `TFBOT flashed` (bot) has img > 0.5,
the thrower and teammates are not blinded, and the thrower moves toward the target within 1 s (`push`); `unsafe` (the target 200 u away: no frag,
`fragLanding` false logged); `friend` (a teammate next to the target: no frag); `spam` (two bots, one target: one throw per spot per 4 s); `abort`
(the target appears at 300 u during the pin pull: aborted, nothing thrown, the pin back in, the grenade count unchanged).

### 6.3 Existing tests that must change

None.

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture)

1. Self-tests green.
2. MP de_dust2_cz `tf_mode classic`, host + 5 bots: every 6.2 stage ok; screenshots of a bot flashing a corner (the arc, the burst) and pushing round it.
3. MP de_dust2_cz bomb rounds with 8 bots, 4 rounds: `throw-plan` / `throw` lines with each opportunity kind seen at least once (or the log of why not),
   no bot damaged by its own or a teammate's M61 (`TFSHIELD` / damage logs), no bot blinded by its own flash.
4. MP as_oilrig with bots, 2 rounds: `TFBOT grenades ... m61=0` for every Rebel and Special Force bot except the VIP, flashbangs thrown.
5. fy_dust_c11: no grenades given.
6. Real-build smoke: MP de_dust2_cz and as_oilrig with bots, 1 round each, no `Host_Error`; SP fy_dust_c11 loads.

## 7. Done when

Self-tests pass, every 6.2 stage ok, evidence in the plan, x64 test and real builds succeed, fork PR merged and tagged, hl gitlink bumped,
TACTICAL_FORCE.md updated.
