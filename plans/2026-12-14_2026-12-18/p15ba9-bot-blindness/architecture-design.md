# P15ba.9: bots are blinded by flashbangs: architecture design

- **Task:** `p15ba9-bot-blindness/`. Feature **F15ba.9** (human, 2026-12-13, answer to OQ-8.5 of P15ba.8).
- **Depends on:** P15ag (the flashbang rules `tf_flashbang`, `TF_FlashBlast`, `TF_FlashPath`), P15o phases A to D (perception, memory, tasks,
  `StepWalk`), P14b (waypoints). **Build order:** this task first, then P15ba.10 (bot grenades), then P15ba.8 (shield tactics); both reuse the
  `Retreat` task and the facing override defined here.
- **Branches:** fork `tf/p15ba9-bot-blindness` from the latest `tf-base-N` (today `tf-base-218`); hl `features/p15ba9-bot-blindness`.
- **Status: READY.** No existing test changes. No open questions.
- **Author:** architect agent, 2026-12-13. No production code.

## 0. What the code does today

- `TF_FlashBlast` (`server/tf_player_grenade.cpp`) damages every player and NPC in range, then for each live **non-bot** player computes
  `tf_flashbang::StrengthFor( def, { distance, wallU, eyeBlocked, viewForward, eyeToBlast } )` and calls `CBasePlayer::TF_ApplyFlash`
  (the `TFFlash` message, the muffle end time). Bots are skipped (`FL_FAKECLIENT`): "bots take the damage only".
- The client draws the white for 15 % of the duration, fading by 40 %, and the frozen frame fading to 0 at 100 % (`tf_flashbang::OverlayAt`).
- Bot perception (`tf_bot_perception::Update`, 10 Hz) admits sightings through the view cone and traces (`Sees`), hears sounds (`CSoundEnt`,
  source `Heard`), takes the damage direction (`Hit`) and the lenient `Server` positions (never allows aim or fire).

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Same strength as a human | `TF_FlashBlast` runs the same `StrengthFor` for bots (the skip goes); for a bot it calls `CTfBot::OnFlashed( afterimage, tinnitus, effectTime, blast )` through `tf_bot_manager::OnPlayerFlashed( pl, ... )` instead of sending the message (a bot has no client). The `TFFLASH hit ... kind=bot` log keeps its name; a new `TFBOT flashed slot=<n> img=<s> tin=<s> dur=<s> from=(x y z)` line. A new flash replaces the running one only if it lasts longer (`tf_flashbang::NewFlashWins`, the human rule). | AC1: "the same rule as a human". One computation, no second model. |
| D2 | What blinded means for a bot | Pure `tf_bot::BlindLevel( t, img, effectTime )` = `max( white, frame )` of `OverlayAt` (what covers a human's screen). **Blind** while the level is >= `kBotBlindSee` 0.5: `Sees` admits nothing (no new Seen, no `CanAimAt`; the memory keeps its entries, which age into LastSeen as today). **Dazzled** while 0.15 <= level < 0.5: sight works with the reaction time x 2 (`kDazzleReactionScale`). **Deaf** while `now < muffleEnd` (tinnitus >= `kMuffleMinStrength` 0.25, `EffectDuration( tinnitus )`, the human's muffle rule): no `Heard` notes. `Hit` (the damage direction: a blinded human still feels a hit) and `Team` (a teammate's shared position) notes still arrive. `Server` notes continue (they never allow aim or fire). | A human with a white screen sees nothing, then sees through a fading afterimage, and hears nothing under the muffle. |
| D3 | The reaction: retreat (AC2) | Becoming **Blind** pushes the new task **`Retreat`** (appended to `TaskId`, desire **96**: above a fight while hit, 90, below `EscapeFromBomb` 100) with reason `blind`. The threat point: the nearest enemy entry in memory (any source except `Server`) newer than 3 s, else the flash burst point. Goal node: pure `PickRetreatNode` (D5). The bot walks there along the graph while its view stays on the threat (D4). At the node it crouches when the node is a crouch node, faces the threat and waits. The task ends when the level drops below `kBotBlindSee` (it sees again: the brain resumes fight / hunt / mission, AC4), or after the effect duration. The VIP's and the C4 carrier's mission desires (88 to 92) stay below 96: a blinded carrier retreats too. | AC2. |
| D4 | Facing the threat while walking | `CTfBot` gains `struct Face { bool on; int ent; Vector pos; } m_face;` read by `StepWalk` and the direct branch of `WalkTo`: when on, `lookYaw` = the yaw to the threat (the entity's position while it is known, else `pos`), with no 60 degree pre-aim limit, pitch to its chest clamped to +-30; the path still drives `moveYaw` and `MoveFromDirection` turns it into backward / side input. Pure `tf_bot::FacedLookYaw( on, known, threatYaw, moveYaw )`. Ladder and swim links keep the normal look (logged). | AC2: "never turning its back". The mechanism is generic: P15ba.8 uses it for the raised shield and the shield fallback. |
| D5 | The safe node | Pure `tf_bot::PickRetreatNode( const RetreatCand *, int n )` over `NearestCandidates` within `kRetreatRadius` 900 u: rejected when nearer than 64 u, unreachable, when its path has a `Ladder` link, or when it lies toward the threat (the angle between bot -> node and threat -> bot above `kRetreatMaxAwayDeg` 100); first choice the nearest node **out of the threat's line of fire** (trace threat point -> node floor + 36 u blocked by the world, `ignore_monsters`); else the node that most increases the distance (`why=no-cover`); none -> it backs straight away for 1 s steps (direct `WalkTo`, still facing). No waypoints: the same straight backing. | "a safe position" = out of the line of fire, on the graph (the P15ba.8 AC4 wording). |
| D6 | Blind fire (AC3) | Pure `tf_bot::DecideBlindFire( in )`. Allowed when, at the moment the bot becomes Blind: the weapon in hand is a gun with **`maxClip >= kBlindFireMinMag` 20** ("contains many bullets": rifles, SMGs, the P90, the AK, not pistols, shotguns, snipers or the knife) and clip >= 10, and a once-per-flash roll wins: Rusher 0.8, Normal 0.5, Careful 0.25 (`kBlindFireChance`, "they can try"). While Blind and retreating: bursts of 3 to 5 rounds toward the threat point with an extra aim error of `kBlindSpreadDeg` 6 degrees, a pause of 0.4 to 0.8 s between bursts, stop when clip < 5 or the bot can see again; `FriendInLine` (the existing teammate capsule) still holds the fire; never during the round freeze. The weapon's own cone and the sustained-fire accuracy rule apply on top. No reload while blind (the existing idle reload waits). | AC3: "if they have weapon that contains many bullets, they can try attacking blindly while retreat". |
| D7 | Humans | Unchanged: the message, the overlay, the ring and the muffle are as before (the human branch of the loop is untouched). | AC5. |
| D8 | SP | Bots are multiplayer only; SP NPCs are not blinded (unchanged, P15ag known issue). | Bots-MP-only decision (2026-12-03). |

## 2. Database / API / network / environment

None. No new message (bots have no client), no cvar in the real game. Test build: `tf_test_botflash` (6.2).

## 3. Contract

### 3.1 `game_shared/bot/tf_bot_types.h`

```cpp
enum class TaskId : unsigned char { Normal = 0, Pause, MoveToPosition, PickupItem, Camp, PlantBomb, DefuseBomb, FightEnemy, HuntEnemy, SeekCover,
	EscapeFromBomb, DestroyBreakable, Retreat, Count };	// P15ba.9: Retreat appended before Count
```
`TaskStack::DefaultDesire( Retreat )` = 96; the task-name tables gain `"retreat"`.

### 3.2 `game_shared/bot/tf_bot_blind.{h,cpp}` (new, pure, both DLLs)

```cpp
namespace tf_bot
{
constexpr float kBotBlindSee = 0.5f, kBotDazzle = 0.15f, kDazzleReactionScale = 2.0f;
constexpr int kBlindFireMinMag = 20, kBlindFireMinClip = 10, kBlindFireStopClip = 5, kBlindBurstMin = 3, kBlindBurstMax = 5;
constexpr float kBlindPauseMin = 0.4f, kBlindPauseMax = 0.8f, kBlindSpreadDeg = 6.0f;
constexpr float kRetreatRadius = 900.0f, kRetreatMinDist = 64.0f, kRetreatMaxAwayDeg = 100.0f, kRetreatMaxBackDeg = 90.0f;
constexpr float kFacePitchClamp = 30.0f;

enum class Sight : unsigned char { Clear = 0, Dazzled, Blind };
float BlindLevel( float t, float afterimage, float effectTime );	// max( white, frame ) of tf_flashbang::OverlayAt; 0 outside the duration
Sight SightAt( float level );						// >= 0.5 Blind, >= 0.15 Dazzled, else Clear
bool DeafAt( float now, float muffleEnd );				// now < muffleEnd
float BlindFireChance( Personality p );					// 0.8 / 0.5 / 0.25
struct BlindFireIn { bool gun; int maxClip, clip; float roll; Personality p; };
bool BlindFireAllowed( const BlindFireIn &in );				// D6 entry rule
struct BlindBurstIn { bool blind, frozen, friendInLine; int clip; float sincePhase; int roundsInBurst, burstSize; float pause; };
struct BlindBurstOut { bool attack; bool startPause; bool stop; };
BlindBurstOut DecideBlindBurst( const BlindBurstIn &in );

float FacedLookYaw( bool faceOn, bool threatKnown, float threatYaw, float moveYaw );	// threatYaw when on and known, else moveYaw
bool BackTurned( float viewYaw, float threatYaw );					// |NormalizeAngle( view - threat )| > kRetreatMaxBackDeg
struct RetreatCand { float dist; bool reachable, ladderOnPath, blockedFromThreat; float awayDeg, threatDist; };
int PickRetreatNode( const RetreatCand *c, int n );	// -1 none; cover first (the nearest), else the largest threatDist
}
```

### 3.3 Server

- `server/tf_player_grenade.cpp` `TF_FlashBlast`: the eye loop includes bots; a bot -> `tf_bot_manager::OnPlayerFlashed( pl, img, tin, effectTime, center )`.
- `server/bot/tf_bot_manager.{h,cpp}`: `void OnPlayerFlashed( CBasePlayer *pl, float img, float tin, float effectTime, const Vector &blast );`
- `server/bot/tf_bot.h`: `void OnFlashed( float img, float tin, float effectTime, const Vector &blast );`, `tf_bot::Sight SightNow( float now ) const;`,
  `bool DeafNow( float now ) const;`, the state (`m_flashAt`, `m_flashImg`, `m_flashT`, `m_muffleEnd`, `m_blindFire`, burst state), `Face m_face`,
  `void RetreatStep( CBasePlayer *pl, float dt );`, `void BeginRetreat( CBasePlayer *pl, const Vector &threat, int threatEnt, const char *why );`
  (public to the brain; P15ba.8 calls it with `why=shield`).
- `server/bot/tf_bot_perception.cpp`: `Sees` returns false while `SightNow == Blind`; the Heard loop skips while `DeafNow`; `CanAimAt` uses the
  reaction x 2 while Dazzled (the brain passes the scaled reaction).
- `server/bot/tf_bot_brain.cpp`: `BrainDecide` pushes `Retreat` on the Blind edge; `RunTask` dispatches it; the blind-fire output feeds the
  buttons in `RetreatStep` (aim = threat point + the extra error).
- `server/bot/tf_bot.cpp` `StepWalk`, `tf_bot_brain.cpp` `WalkTo` (direct): `FacedLookYaw` (D4).
- `server/bot/tf_bot_blind_test.cpp` (new, `#ifdef TF_DEV_TESTS`): `tf_test_botflash`.

### 3.4 Logs (both builds)

`TFBOT flashed slot=<n> img=<s> tin=<s> dur=<s> from=(x y z) blindfire=<0|1>`; `TFBOT sight slot=<n> blind|dazzled|clear t=<s>`;
`TFBOT retreat slot=<n> why=<blind|...> threat=<ent|point> node=<n> cover=<0|1> away=<deg>`; `TFBOT retreat end slot=<n> why=<sight|time|lost> max-back=<deg>`;
`TFBOT blindfire slot=<n> rounds=<n> clip=<n>` per burst (`at_aiconsole`).

## 4. Files

Fork: `game_shared/bot/tf_bot_blind.{h,cpp}` (new), `game_shared/bot/tf_bot_types.h`, `game_shared/bot/tf_bot_tasks.cpp`,
`server/tf_player_grenade.cpp`, `server/bot/tf_bot_manager.{h,cpp}`, `server/bot/tf_bot.{h,cpp}`, `server/bot/tf_bot_brain.cpp`,
`server/bot/tf_bot_perception.cpp`, `server/bot/tf_bot_blind_test.cpp` (new), `server/CMakeLists.txt`, `client/CMakeLists.txt`,
`client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md` (Flashbang: the "Known issues" line about bots is replaced; Bots: "Blinded bots (P15ba.9)").
hl: plan, evidence, gitlink.

## 5. Edge cases

- Flashed twice: the longer remaining wins (D1); a running retreat keeps its node, the threat point is refreshed.
- Behind a wall: `eyeBlocked` -> afterimage 0 -> not blind (the ears may still ring: deaf only).
- Flash behind the bot: x 0.95 only (the human rule): still blind.
- Blinded while planting / defusing: the Retreat desire wins; the plant / defuse is aborted (the existing abort path).
- Blinded on a ladder: the ladder link finishes with the normal look, then the retreat.
- Dead or spectating bots: skipped as for humans.
- The thrower bot is blinded by its own flash like anyone (P15ba.10 prevents throwing one that would).

## 6. Tests

### 6.1 Self-tests (`client/tf_bot_selftest.cpp`)

- `TestBotBlindLevel`: `BlindLevel` at 0, 15 %, 40 %, 99 %, 100 %, after the duration, strength 0.01 (below `kMinStrength`: 0); `SightAt` boundaries 0.5 / 0.15;
  `DeafAt` before / at / after.
- `TestBotBlindFire`: `BlindFireAllowed` for maxClip 30 / 20 / 17 / 7 / 1 and clip 10 / 9, gun false, each personality at rolls just under / at the chance;
  `DecideBlindBurst`: not blind -> stop; frozen -> no attack; friend in line -> no attack; clip 4 -> stop; burst count reached -> pause; pause running -> no attack.
- `TestBotRetreatPick`: too near, ladder, unreachable, toward the threat (away 120) rejected; cover -> the nearest cover; no cover -> the largest threat distance; none -> -1.
- `TestBotFacedLook`: `FacedLookYaw` for every move yaw (0..350 step 10); a simulated retreat (threat fixed, path turning through 360 degrees, `TurnToward` at the
  Easy turn rate, 0.05 s steps, 4 s): `BackTurned` never true after 1 s; `MoveFromDirection` gives forward < 0 when the walk is opposite the view.
- `Retreat` desire 96 and name `"retreat"`.

### 6.2 `tf_test_botflash <bot#> <stage>` (server, test build; `TFBOTFLASHTEST stage=<s> ... ok|FAIL`)

`setup <thrower#> <dist> <open|wall|behind>` (places the bot facing / behind a wall from / with its back to the thrower; pauses it); `flash` (a live flashbang
at the bot's feet + 64 u toward the thrower, from the thrower: the real grenade entity, fuse 0.1 s) -> ok when `TFBOT flashed` has the img the
human formula gives for that place (the same call with the bot's eye, printed alongside) and `sight blind` follows for open / behind, not for wall;
`nosee` (while blind, the thrower stands in its cone: no Seen note, no fire on him); `deaf` (a gunshot sound at 300 u while deaf: no Heard note);
`retreat <seconds>` (unpaused, rifle in hand, `tf_dev_bot_blindfire 0|1` forces the roll): ok when `retreat` started, max view-to-threat angle <= 90 after 1 s,
the end node is out of the threat's line (or `why=no-cover`); `blindfire` (forced roll 1, AK-47): ok when at least one `blindfire` burst is logged
and none while a teammate stands in the line; `pistol` (USP, forced roll 1): no blind fire; `recover`: ok when `retreat end why=sight` and the bot fights
the thrower within 1 s of sight. Test cvar `tf_dev_bot_blindfire <-1|0|1>` (-1 = roll).

### 6.3 Existing tests that must change

None. (`tf_test_flashbang` stages measure human players; the bot branch is new.)

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, 1600x900, no mouse capture)

1. Self-tests green.
2. MP de_dust2_cz `tf_mode classic`, the host with flashbangs and 3 bots: every 6.2 stage ok; a screenshot sequence (side view, every 0.5 s) of a
   blinded bot backing away while facing the host; one of a bot spraying while it backs off.
3. MP as_oilrig with bots, 2 rounds, the host throwing flashbangs at Rebels: `TFBOT flashed` and `retreat` lines, no `Host_Error`.
4. Regression: a human is flashed exactly as before (`TFFLASH send` unchanged, `tf_test_flashbang` stages ok).
5. Real-build smoke: MP de_dust2_cz with bots, a flashbang thrown at a bot, no `Host_Error`; SP fy_dust_c11 loads.

## 7. Done when

Self-tests pass, every 6.2 stage ok, evidence in the plan, x64 test and real builds succeed, fork PR merged and tagged, hl gitlink bumped,
TACTICAL_FORCE.md updated.
