# 80. P15cz.4 Bots in Gun game - architecture design

- **Task:** folder 80, P15cz.4, feature F61. Decision G18 (`gun-game-p15cz/goal.md`, approved 2027-01-01).
- **Depends on:** 77 (the bot spawn wiring: `GiveBotKit` skipped and `RefillReserve` off in a Gun game match, bots carry-limited, the
  re-equip), 78 (`PickupBanned` for the bots' weapon searches, the refusals). **Needed by:** 82. Fork branch `tf/p15cz4-gungame-bots` from the
  `tf-base-N` that contains 78; hl branch `features/p15cz4-gungame-bots`. Own worktree and dist.
- **Status:** ready after 78. No existing test changes. Q-GG1 is answered (G20, human 2027-01-01: "Bot can slash and stab, if stab could
  kill enemy in one hit, they will prefer stabbing", "Every game play"): the attack rule is built once for every game play by task 85
  (P15cz.8); this task builds no attack rule (D4.6). **Not a dependency:** 80 may merge before or after 85 (see D4.6 and the evidence).
- **Author:** architect agent, 2027-01-01. Code read at `tf-base-481`: `server/bot/tf_bot.cpp` (`RunAlive`), `server/bot/tf_bot_brain.cpp`
  (`WeaponStep`, `MeleeFightStep`, `HuntStep`, `BrainDecide` pick-up branch), `server/bot/tf_bot_zombie_ai_run.cpp` (`ZombieHunt`),
  `server/bot/tf_bot_perception.cpp` (`PickupEnabled`, the weapon searches), `server/bot/tf_bot_manager.cpp` (`GiveBotKit`, `ShieldPickupOk`,
  `RefillReserve`), `server/bot/tf_bot_loadout_run.cpp` (`ResetLife`), `server/bot/tf_bot_ammo.cpp`, `game_shared/bot/tf_bot_combat.h`
  (`WeaponUsable`, `DecideMeleeFire`), `game_shared/bot/tf_bot_weapon_tactics.h` (the weapon kinds,
  bands, zoom and close-in rules), `game_shared/bot/tf_bot_roam.h` (`HuntFollows`).
- **Conventions followed:** pure bot rules in `game_shared/bot` checked by `client/tf_bot_selftest.cpp`; server behaviour as `CTfBot`
  members in a `server/bot/tf_bot_*_run.cpp` file; `TFBOT...` logs in both builds; stages under `#ifdef TF_DEV_TESTS`.

## Goal

Bots in a Gun game match play by the same rules as humans, fight with whatever pool gun they get (shown for every gun), keep fighting after a
re-roll, use the knife when the gun is dry, and rush as knife fighters in the knife stage.

## Check: can a bot fight with every pool gun? (findings)

- Weapon choice (`WeaponStep`) rates every carried gun by its registry class (`RateWeapon`) and falls back to the knife when no gun is
  usable (`WeaponUsable`: clip 0 and reserve 0 while a knife is carried). Knife + one gun is handled: the gun is chosen while it has rounds,
  the knife after (AC5 needs no new code once the pick-up walk is off, D4.2).
- The tactics (`tf_bot_weapon_tactics`) cover every pool class: Pistol, Shotgun (M3, XM1014, the Serbu in slot 2 is class Shotgun), Rifle,
  Marksman (AR-10, Dragunov, AUG A3 zoom), Sniper (AWP, Scout zoom), SMG (the TMP in slot 2 is class SMG). The fire-mode switch (FAMAS, Glock,
  ...) is the P15ct.1 stepper (between contacts only). No gun of the pool is outside a class the bots know.
- Risks found: (1) a bot's per-weapon state (low-ammo action, burst, zoom, fire-mode switch, `m_reserveInit`) can point at the removed gun
  after a re-roll -> D4.3; (2) the pick-up walks (`PickupEnabled`, the low-ammo pick-up, `ShieldPickupOk`) would send a dry bot to a gun it is
  refused -> D4.2; (3) in the roam modes a hunt does not follow the target's server position (P15bc.2 D2), so a knife-only bot would wander
  -> D4.4 (D-GG6); (4) the low-ammo rule prefers "switch to the other weapon": with knife + gun it switches to the knife, which is right.
  The per-gun check (D4.7) proves every gun in play.

## Decisions

| # | Decision |
|---|---|
| D4.1 | **Same rules (AC1):** nothing bot-specific in the rules: task 77 equips bots through `EquipSpawn` and re-rolls / strips them in `Frame()`; task 78's refusals apply to bots. Bots are carry-limited in a Gun game match (the spare the shared spare rule gives for the rolled gun, the same as a human's: the normal spare magazines, raised to the ammo type's floor once task 84 is in (G23, R7); `tf_bot_unlimited_ammo` ignored there, logged once per map `TFBOTGG unlimited-ammo off why=gungame`). |
| D4.2 | **No pick-up walks:** `tf_bot_perception::PickupEnabled()` false in a Gun game match; `tf_bot_manager::ShieldPickupOk` false; the low-ammo pick-up finds nothing (every weapon search asks `PickupBanned`, task 78). A dry bot fights with the knife (AC5). Ammo boxes: the bot takes one it walks over (refill up to its limit, as a human). |
| D4.3 | **Re-roll mid-fight (AC4):** `tf_gungame_server::Reequip` calls `tf_bot_manager::OnGunGameReequip( pl )` for a bot, which calls `CTfBot::ResetWeaponState()`: the low-ammo action None, the burst / pause state, the fire-mode switch state, the zoom wish, `m_reserveInit` 0, `m_nextWeapon` and `m_lastSwitch` 0 (so the next `WeaponStep` may act at once), the target and the memory kept. The new gun is already selected by `Reequip` (instant, no holster); the bot fires as soon as the draw ends. |
| D4.4 | **Knife stage rush (AC3, D-GG6):** new `CTfBot::GunGameStep( pl, now )`, called in `RunAlive` after `BrainDecide` (10 Hz) when `tf_gungame_server::KnifeStage( pl )`: the candidates are the living enemies (FFA every other player, TDM the other team), not spawn-protected (`IsSpawnProtected`), with their route length from `tf_nav_world` (the waypoint / mesh source `tf_nav_source::Choose` picked; unreachable -> straight distance only when no one is reachable); `tf_bot::PickRushTarget` picks the nearest; every 0.5 s the bot hunts his current server position (`m_huntEnt`, `m_huntPos`, `m_huntUntil = now + 2 s`, `HuntEnemy` pushed as `ZombieHunt` does) with the hunt allowed to follow the Server source (`HuntFollows( src, roam && !m_ggRush )`); the cover, hold, camp and pick-up tasks are removed while the rush runs. Log `TFBOTGG rush bot=%d target=%d route=%.0f why=enter|retarget|lost` on entry and on a target change (at most once a second per bot). |
| D4.5 | **The approach:** `MeleeFightStep` with `approachUnaimed = m_za.on \|\| m_ggRush` (it closes in before its reaction time ends; the swing still waits for it) and, inside `kMeleeChaseDirect` (300 u) and outside 60 u, a side strafe from `tf_bot::RushStrafe( dist, now, m_index )` (alternating left / right every 0.45 s, full side speed) so it "strafes in". |
| D4.6 | **The attack (G20, replaces the Q-GG1 slash-only default):** this task builds no attack rule. The rush ends in `MeleeFightStep`, whose buttons come from the every-game-play bot melee rule of task 85 (`tf_bot_melee::DecideMeleeButtons`: the slash, or a stab when one stab kills the target in one hit). Before 85 is merged the rush slashes (today's attack); after it, it slashes and stabs with no change here. Whichever of 80 / 85 merges second shows a knife-stage bot's one-hit stab in its evidence (task 82 shows the combined result). The rush must not override the buttons 85's rule asks for (D4.5's strafe only sets the side move). |
| D4.7 | **Per-gun check (AC2):** test-build stage `tf_test_gungame botguns [seconds=40]`: on a Gun game FFA match with 6-8 bots, every pool gun is assigned in turn to the living bots (one gun per bot at a time, the next untested gun when a bot's gun passed or its time ran out), through the same `Reequip` with the gun forced; while the check runs, kills of a test bot do not re-roll it (`tf_dev_gungame_hold 1`) and its spare is refilled at each assignment. Pass for a gun: at least one kill of an enemy with it, else at least one hit (damage dealt with that weapon id) plus shots; logged `TFBOTGG botgun weapon=%s bot=%d shots=%d hits=%d kills=%d zoomed=%d mode-switches=%d reloads=%d result=pass|fail` and a final `TFBOTGG botguns passed=%d/%d failed=<list>`. 26 guns / 7 bots x up to 40 s: about 2-3 minutes. |
| D4.8 | **Rules kept (AC6):** the bots-fire-at-once rules (`StepModeSwitch` between contacts, `BurstMaxPause`, the trace budget, `FirstSightTurnScale`) are untouched; the check's log includes `TFBOTREACT` lines to show them. |
| D4.9 | Sniper on a close map, shotguns: the existing tactics (zoom per band, close-in for shotguns / SMGs) apply unchanged; no new behaviour. |

## Database changes

None.

## API changes

None.

## Environment variables

None. Test build only: `tf_dev_gungame_hold` (0 / 1: a test bot's kill does not re-roll it during `botguns`).

## Contract

```cpp
// game_shared/bot/tf_bot_gungame.h (new, pure)
namespace tf_bot
{
constexpr float kRushRetargetS = 0.5f, kRushStrafeFarU = 300.0f, kRushStrafeNearU = 60.0f, kRushStrafePeriodS = 0.45f;
struct RushCand { int ent; float routeU; float straightU; bool reachable; };
int PickRushTarget( const RushCand *c, int n );		// the nearest reachable by route; none reachable: the nearest straight; ties by the lower ent; -1 for n == 0 (NaN routes are unreachable)
float RushStrafe( float distU, float now, int seed );	// -1 / +1 inside (near, far], alternating every kRushStrafePeriodS with a per-bot phase; 0 outside or for NaN
}

// server/bot/tf_bot.h (additions)
void GunGameStep( CBasePlayer *pl, float now );		// D4.4
void ResetWeaponState( void );				// D4.3
bool m_ggRush = false; int m_ggTarget = -1; float m_ggNextPick = 0.0f, m_ggLogAt = 0.0f;

// server/bot/tf_bot_manager.h (addition)
void OnGunGameReequip( CBasePlayer *pl );		// D4.3 (a bot only)

// game_shared/bot/tf_bot_roam.h: HuntFollows( KnowSource src, bool roam ) unchanged; the caller passes roam && !m_ggRush
```

## Files to create / change

Fork: new `game_shared/bot/tf_bot_gungame.{h,cpp}`, new `server/bot/tf_bot_gungame_run.cpp` (`GunGameStep`, the `botguns` stage);
changed `server/bot/tf_bot.{h,cpp}` (`RunAlive` call), `server/bot/tf_bot_brain.cpp` (`MeleeFightStep`, `HuntStep`),
`server/bot/tf_bot_perception.cpp` (`PickupEnabled`), `server/bot/tf_bot_manager.{h,cpp}` (`ShieldPickupOk`, `OnGunGameReequip`, the
unlimited-ammo log), `server/bot/tf_bot_loadout_run.cpp` (`ResetWeaponState` beside `ResetLife`), `server/tf_gungame_server.cpp` (the call
and the hold cvar), `server/CMakeLists.txt`, `client/CMakeLists.txt`, `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md` (bots in Gun game).
hl: the gitlink.

## Tests to define

Client `tf_bot_selftest` (new functions):
- `TestPickRushTarget`: the nearest reachable wins over a nearer unreachable; none reachable -> the nearest straight; a tie -> the lower
  ent; NaN route -> unreachable; n == 0 -> -1.
- `TestRushStrafe`: 0 beyond 300 u and inside 60 u; alternates sign across one period; two seeds differ in phase; NaN -> 0.

Server (test build), `tf_test_gungame` new stages:
- `bot-same-rules`: every living bot holds the knife and one pool gun, armour 0, no grenade, a reserve and a limit equal to what
  `tf_magazines_server::GiveSpare` gave for that gun (the shared rule, so the check holds before and after task 84); after
  `tf_bot_unlimited_ammo 1` and 10 s of fighting no bot reserve is above its limit.
- `bot-dry`: a bot's reserve and clip set to 0 -> within 2 s the knife is in hand (`TFBOT melee` lines) and no `PickupItem` task starts.
- `bot-reroll`: `tf_dev_gungame_roll <bot> 1` while it fights -> the new gun in hand next frame, `TFBOTREACT` shows a shot within the draw
  time + 1 s of its next sight.
- `bot-rush`: `tf_dev_ffa_score <bot> <limit - 1>` -> `TFBOTGG rush ... why=enter`, its distance to the target shrinks over 3 s, `TFBOT melee
  ... action=attack` lines; no `SeekCover` task. (When task 85 is merged the same run also shows `TFBOT stab ... decision=` lines; not
  checked here.)
- `botguns`: D4.7.

Existing tests that must change: **none** (the bot self-tests and stages of other modes run with `MatchOn()` false).

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`; short)

1. `tf_bot_selftest` and the new stages: 0 failed; `botguns passed=26/26` (the list of every pool gun with its counts).
2. One short FFA Gun game match with 7 bots: rolls per kill, no pick-up (`TFGUNGAME refuse` only from walk-overs, no `PickupItem` task on a
   gun), the knife stage rush (screenshots of a bot running at its target with the knife).
3. One short TDM Gun game match with bots: the team knife stage, every member rushing; a knife kill ends the match.
4. Real-build smoke.

## Done when

The tests pass; the evidence shows each item (with a one-hit stab of a knife-stage bot when task 85 is already merged); fork PR merged and
tagged; hl PR merged.
