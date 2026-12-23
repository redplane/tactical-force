# P15cf.5: Hard and expert bots crouch to aim and throw more grenades: architecture design

- **Task:** P15cf.5 (`plans/2026-12-21_2026-12-25/p15cf5-hard-expert-crouch-grenades/`), feature F15cf.5. Bots are multiplayer only.
- **Depends on:** P15cf.4 (the range bands, the weapon kinds, the shotgun / SMG approach).
- **Branches:** fork `tf/p15cf5-hard-expert-crouch-grenades` from the latest `tf-base-N` (after P15cf.4 is merged); hl
  `features/p15cf5-hard-expert-crouch-grenades`.
- **Status: ready.** No existing self-test changes (`ThrowWill` keeps its values; the multiplier is a new function). One numeric choice is
  explained in D5.5 for the human's information (the x1.5 / x2 chance caps at 100 %).
- **Author:** architect agent, 2026-12-23. Code read at fork `0ba6877b` (tf-base-327). No production code.

## Goal

Hard and expert bots crouch and stand still while firing at medium and long range (and stand up and take cover when hit from a better position);
their grenade throw chance is 1.5 (hard) and 2 (expert) times a normal bot's, capped at 100 %, with the carry cap of 2 unchanged.

## Findings (code)

- The bot fires standing still: the last line of `CTfBot::FightStep` is `Send( pl, 0, 0, 0, buttons, dt )` (`server/bot/tf_bot_brain.cpp:699`);
  crouching exists only for navigation (`ButtonsFor( ..., duck )`, `game_shared/bot/tf_bot_steer.cpp:49`) and the test-build `m_forceDuck`.
  A crouched shooter recovers sustained accuracy 20 % faster (1.2 s, `CBaseWeaponContext`), and P15bb.3 calibrated the hit share against crouched
  boxes too.
- `tf_bot::ThrowWill` (Easy 0.4, Normal 0.75, Hard 0.9, Expert 1.0, `game_shared/bot/tf_bot_grenade.cpp:45`) is the once-per-opportunity roll
  (`server/bot/tf_bot_grenade_run.cpp:714`) and the entry-flash roll (`:647`, one roll per `kEntryRollGap` 4 s); a bot then waits
  `kThrowCooldown` 8 s per grenade kind (`:736-737`, and the shield tactics `tf_bot_shield_run.cpp:192, 209`). `TestBotThrowWill` pins `ThrowWill`.
- `CTfBot::BeginRetreat( pl, threat, ent, why )` (`server/bot/tf_bot_retreat.cpp:174`) walks to the nearest node out of the threat's line of fire:
  the "move to cover" this task needs.
- The bot carries at most `kBotGrenadeCarry` 2 per type (P15bv.4); the as_ ban and the fy_ / aim_ rule decide the counts in `BotGrenadeCounts`.

## Decisions

| # | Decision |
|---|---|
| D5.1 | **Crouch rule** (`tf_bot::CrouchToFire`): a Hard or Expert bot crouches while it fires at a Seen target in the Medium or Long band (P15cf.4 `BandFor`, with its hysteresis), standing still (the fight's stand-and-shoot branch only). Never: Easy / Normal (unchanged), the Close band, a shotgun or SMG bot closing in (P15cf.4 `Approach` Cover or Rush), a bot moving for any reason (sidestep, spacing slide, follower slot, duel advance, retreat, mission walk), reloading, the knife, the shield tactics. |
| D5.2 | **Line of sight crouched:** before it crouches (and every 0.5 s while crouched) the bot traces from its crouched eye (origin + `VEC_DUCK_VIEW`) to the aim point; blocked -> it stands (edge case "low cover"); a low ceiling never matters (crouching only lowers the hull). |
| D5.3 | **Outmatched -> stand and take cover** (`tf_bot::Outmatched`): when a crouched bot is hit by its target and either (a) the target's eye is at least `kHighGroundU` 48 u (1.2 m) above the bot's standing eye, or (b) at most 1 of 3 points of the target (head, chest, feet) is visible from the bot's eye while at least 2 of the bot's 3 points are visible from the target's eye (he is in cover, the bot is exposed), the bot stands and starts `BeginRetreat( why="outmatched" )`; it does not crouch again for `kCrouchRetryAfter` 4 s. Reason: 48 u is a crate or a stair flight, the height where the crouched hit share drops for the lower man; the 3-point test reuses the P13q / perception traces (6 traces, once per hit). |
| D5.4 | **Grenade chance** (decision 9): `tf_bot::ThrowMultiplier`: Easy 1, Normal 1, Hard 1.5, Expert 2. `tf_bot::ThrowChance( d )` = `ThrowWill( d )` for Easy and Normal, `min( 1, ThrowWill( Normal ) x ThrowMultiplier( d ))` for Hard and Expert ("1.5 times a normal bot's"). The opportunity roll and the entry roll use `ThrowChance` instead of `ThrowWill`. |
| D5.5 | **More often, also past the cap:** 0.75 x 1.5 and 0.75 x 2 both reach the 100 % cap, so a chance alone would make hard and expert throw equally. The per-bot waits are therefore divided by the multiplier too: `ThrowCooldownFor( d )` = `kThrowCooldown` / multiplier (8 s, 5.3 s, 4 s) and `EntryRollGapFor( d )` = `kEntryRollGap` / multiplier (4 s, 2.7 s, 2 s). The team spot table (`kTeamSpotTime`, no two throws at one spot), the safety rules and the carry cap 2 are unchanged, so a bot never throws more than it carries. |
| D5.6 | **Logs:** `TFBOT crouch slot= state=on|off why=band|close|moving|no-los|outmatched|fight-end` on change (both builds); the existing `TFBOT throw-roll ... will=` line now prints the chance; a per-round count already exists in `TFBOT grenade-stats ... thrown=`. |

## Database changes / API changes / Environment variables

None. Test build only: `tf_test_botcrouch`.

## Contract

```cpp
// game_shared/bot/tf_bot_weapon_tactics.h (P15cf.4 file)
constexpr float kHighGroundU = 48.0f, kCrouchRetryAfter = 4.0f, kCrouchLosRecheck = 0.5f;
struct CrouchIn { Difficulty d; Band band; WeaponKind kind; Approach approach; bool standingStill, firing, reloading, crouchLosClear; float sinceOutmatched; };
bool CrouchToFire( const CrouchIn &in );		// D5.1 / D5.2
struct OutmatchIn { bool hitByTarget; float targetEyeAboveU; int myPointsSeenByHim; int hisPointsSeenByMe; };
bool Outmatched( const OutmatchIn &in );		// D5.3: hit && ( above >= kHighGroundU || ( hisSeen <= 1 && mySeen >= 2 ))

// game_shared/bot/tf_bot_grenade.h
float ThrowMultiplier( Difficulty d );			// 1, 1, 1.5, 2 (unknown difficulty: 1)
float ThrowChance( Difficulty d );			// D5.4, in [0, 1]
float ThrowCooldownFor( Difficulty d );			// kThrowCooldown / ThrowMultiplier
float EntryRollGapFor( Difficulty d );			// kEntryRollGap / ThrowMultiplier
```

## Files to change (fork)

- `game_shared/bot/tf_bot_weapon_tactics.{h,cpp}`, `game_shared/bot/tf_bot_grenade.{h,cpp}`.
- `server/bot/tf_bot_tactics_run.cpp` (crouch state, the outmatched check), `server/bot/tf_bot_brain.cpp` (`FightStep`: the duck button on the
  stand-and-shoot `Send`, the outmatched retreat on a hit), `server/bot/tf_bot_grenade_run.cpp` (lines 647, 714, 736-737, 833),
  `server/bot/tf_bot_shield_run.cpp` (192, 209: `ThrowCooldownFor`).
- New `server/bot/tf_bot_crouch_test.cpp`: `tf_test_botcrouch` (test build).
- `client/tf_bot_selftest.cpp`: tests below; `TACTICAL_FORCE.md`; hl: gitlink bump, plan, evidence.

## Tests to define

Client self-test `tf_bot_selftest` (pure):
- `TestThrowChance`: multipliers 1 / 1 / 1.5 / 2; chance Easy 0.4, Normal 0.75, Hard 1.0, Expert 1.0 (capped, never above 1); cooldowns 8 / 8 /
  5.33 / 4; entry gaps 4 / 4 / 2.67 / 2; an unknown difficulty reads multiplier 1. `TestBotThrowWill` stays as it is.
- `TestCrouchToFire`: Hard and Expert, Medium and Long, still, firing, LOS clear -> true; Close -> false; Easy / Normal -> false; Smg closing
  (Approach Cover / Rush) -> false; moving -> false; reloading -> false; LOS blocked -> false; `sinceOutmatched` 3.9 s -> false, 4.0 s -> true.
- `TestOutmatched`: not hit -> false; 48 u above -> true; 47 u above, his 1 point seen, my 2 seen -> true; his 2 seen -> false; my 1 seen -> false.

Server in-game test `tf_test_botcrouch` (test build; `TFBOTCROUCHTEST ok|FAIL`): an expert rifle bot against a dummy at 15 m crouches while it fires
and stands when the dummy comes to 5 m; a normal bot never crouches; an expert SMG bot closing from 25 m does not crouch while it moves; a dummy on a
48 u higher ledge hitting the crouched bot makes it stand and retreat (`why=outmatched`).

Existing tests that must change: none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, a map with a `.pwf`)

Screenshots and `TFBOT crouch` lines of a hard and an expert bot crouched and still while firing at medium range, an SMG bot not crouching while it
closes in, a crouched bot standing and retreating when hit from a higher position; `TFBOT grenade-stats ... thrown=` summed per difficulty over 5
rounds (normal vs hard vs expert, same map and teams); the self-test and `tf_test_botcrouch` PASS lines; real-build and single-player smoke runs.

## Done when

The self-tests and `tf_test_botcrouch` pass, the evidence shows the crouch, the stand-up and more throws by hard / expert, both builds and the smoke
runs are clean, `TACTICAL_FORCE.md` documents the rules.
