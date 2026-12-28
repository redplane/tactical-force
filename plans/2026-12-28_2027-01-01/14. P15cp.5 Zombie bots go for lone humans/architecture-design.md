# P15cp.5: Zombie bots go for lone humans: architecture design

- **Task:** `14. P15cp.5 Zombie bots go for lone humans` (the human's addition, 2026-12-28: "In addition, if human goes alone and zombie sees
  that, that will be a high value target, especially the human with only secondary weapon").
- **Depends on:** P15cp.2 (it adds one priority row to `ZombiePlanFor`). Fork `tf/p15cp5-zombie-lone-target` from P15cp.2's tag (or later);
  hl `features/p15cp5-zombie-lone-target`.
- **Status: ready (after P15cp.2), pending the usual confirmation of this design.** The distances and the order below are the architect's
  choices; the human may change any of them. No existing test changes. No open question.
- **Author:** architect agent, 2026-12-28. Code read at fork `ad1cd0b1` (`tf-base-416`). No production code.

## Why a separate task (not inside P15cp.2)

P15cp.2 removes pauses and is approved as written; this is a new targeting rule with its own sight and weapon-visibility inputs, its own tests
and its own evidence (who the zombies go for). Keeping it separate lets P15cp.2 merge and be measured first; P15cp.5 then adds one row above the
D2.2 engage row of `ZombiePlanFor` and one input field, without changing P15cp.2's rows.

## What exists (after P15cp.2)

- Surprise phase: `PickIsolatedHuman` picks, from **every** reachable human (server positions, the bot exemption P13q), the one with the fewest
  mates within 6 m; ties by distance. It is not limited to humans the zombie sees, and it knows nothing about weapons.
- Swarm phase: one team target group (`PickSwarmTarget`, fewest humans first).
- D2.2: a zombie that sees a reachable human within 10 m takes him (`engage`).
- Perception (`server/bot/tf_bot_perception.cpp`) fills `SeenInfo` for every enemy the bot really sees (its view cone and a clear line), with
  the shield already read as visible kit (`shieldCarry` 1 in hand, 2 on back).

## Decisions

| # | Decision |
|---|---|
| D5.1 | **"Sees"** = the human is in this zombie bot's `m_pc.seen[]` this tick (its own perception: view cone, clear line, flash state). A human known only by server position, sound or a teammate never becomes high-value (the anti-wallhack spirit: the bot judges what it sees). |
| D5.2 | **"Alone"** = no other living human within `kAloneM` **10 m** of him (straight line, server positions: a bot may know where players are, P13q; this is about him, not about what the zombie sees). Once a zombie has taken him as high-value, he stays alone until a mate comes within `kAloneKeepM` **6 m** (the P15ci.5 group radius), so a mate at 7-10 m does not make the target flicker. |
| D5.3 | **Visible kit.** Read only from what a player shows: the weapon in his hand (its p_ model) and the primary drawn on his back (`TF_BackWeaponId() != 0`, the P13e back weapon, which is drawn exactly when he carries a Primary-slot weapon that is not in hand). **Light** = no primary in hand (`iItemSlot() != 1`) and none on his back; **Armed** = a primary in hand or on his back. A shield is a Primary-slot item (in hand or on the back), so it is Armed. A knife, a grenade, the C4 or a pistol in hand with nothing on the back is Light: the zombie cannot see a holstered pistol, and the human's "only secondary weapon" means "no primary". The kit is read when the zombie sees him and kept with the sighting. |
| D5.4 | **High value.** A seen, reachable, alone human is high-value when he is within `kHighValueLightM` **40 m** (Light) or `kHighValueArmedM` **25 m** (Armed) of the zombie (straight line). Among several: Light before Armed, then the nearest. |
| D5.5 | **Priority** (per zombie bot, per tick, after the existing ones): last stand > flee / heal (P15cp.2 D2.7) > lethal frag step-out (P15cp.1) > **keep the current target when within `kKeepTargetM` 3 m (about to hit)** > **high-value Light** > **high-value Armed** > engage a seen human within 10 m (D2.2) > the swarm target (Swarm) or the isolated pick (Surprise) > roam. Every zombie that sees him goes (no cap: "use their number"). |
| D5.6 | **Keeping him.** The zombie keeps a high-value target while it has seen him within the last `kHighValueKeepS` **2 s** (then the hunt walks to his last seen point as for any lost target), he is reachable, and D5.2 still holds; then the normal plan resumes. State stays Rush (`why=highvalue-light` / `highvalue-armed`); the sprint rule (`SkillUseFor`) is unchanged and fires within 15 m. |
| D5.7 | **Logs.** `TFBOTZ highvalue bot=<n> human=<e> kit=<light|armed> nearest-mate=<m> dist=<m> over=<swarm|engage|isolated|none>` when taken, `TFBOTZ highvalue-end bot=<n> human=<e> why=<mate-near|unseen|dead|unreachable|infected>`. |

Single-player / multiplayer: multiplayer only. Human zombie players are not affected (bot code only). Anti-wallhack is unchanged: no new data
is sent to any client.

## Database changes / API changes / Environment variables

None. No cvar. `tf_version.h` untouched. No weapon.

## Contract

```cpp
// game_shared/bot/tf_bot_zombie.h (adds; pure)
namespace tf_bot
{
constexpr float kAloneM = 10.0f, kAloneKeepM = 6.0f, kHighValueLightM = 40.0f, kHighValueArmedM = 25.0f, kKeepTargetM = 3.0f, kHighValueKeepS = 2.0f;
enum class VisibleKit : unsigned char { Light = 0, Armed };
VisibleKit KitFromVisible( bool primaryInHand, bool primaryOnBack );		// D5.3: Armed when either
bool HumanAlone( float nearestMateU, bool alreadyHighValue );			// D5.2: > kAloneM, or > kAloneKeepM when already taken; NaN false; no mate = 1e9
struct HighValueSeen { int id; bool seen; bool reachable; bool alone; VisibleKit kit; float distU; };
int PickHighValue( const HighValueSeen *h, int n );				// D5.4: -1 none; Light before Armed, then nearest; NaN distance never picked
const char *VisibleKitName( VisibleKit k );					// "light" "armed"
}

// ZombiePlanIn (P15cp.2) gains: int highValueId; VisibleKit highValueKit; float currentTargetU;   ZombiePlanOut.why gains "highvalue-light" / "highvalue-armed"
// server/bot/tf_bot.h: SeenInfo gains `bool primaryInHand, primaryOnBack;` (filled in tf_bot_perception.cpp next to shieldCarry: the seen player's
//   m_pActiveItem->iItemSlot() == 1, TF_BackWeaponId() != 0); ZombieAi gains { int hvEnt; float hvSeenAt; VisibleKit hvKit; }.
// server/bot/tf_bot_zombie_ai_run.cpp: builds HighValueSeen rows from m_pc.seen[] (humans only) and the server positions of the other humans.
```

## Files to create / change (fork `game/primext/`)

`game_shared/bot/tf_bot_zombie.{h,cpp}`, `server/bot/tf_bot.h`, `server/bot/tf_bot_perception.cpp`, `server/bot/tf_bot_zombie_ai_run.cpp`,
`server/bot/tf_bot_zombie_test.cpp` (stages below), `client/tf_bot_selftest.cpp` (new functions), `TACTICAL_FORCE.md` (a "Lone humans are
high-value targets (P15cp.5)" paragraph under the zombie bots).

## Tests to define

Client `tf_bot_selftest` (new):
- `TestKitFromVisible`: none -> Light; in hand -> Armed; on back -> Armed; both -> Armed; the names.
- `TestHumanAlone`: 9.9 / 10.1 m new; 6.1 / 5.9 m already taken; no mate (1e9) -> true; NaN -> false.
- `TestPickHighValue`: Light at 39 m beats Armed at 5 m; Light at 41 m not picked, Armed at 24 / 26 m; unseen, unreachable, not alone never
  picked; two Light -> nearest; NaN distance skipped; n = 0 / null -> -1.
- `TestZombiePlanForHighValue` (extends the P15cp.2 cases, no existing case changed): high-value beats engage at 5 m and the swarm target;
  current target at 2.9 m kept over a Light high-value; at 3.1 m switched; Light over Armed.

Server `tf_test_botzombie zombie` (test build, de_dust2_cz, `tf_mode zombie`, dev-forced zombies; humans placed with `beside` / `place`,
weapons with `tf_test_give`, and the primary taken away by a new `nokit <human>` stage that removes his Primary-slot item):
- `highvalue <bot> <human>` (new): ok when the bot's target is that human with `why=highvalue-*` within 1 s.
- Scenes: (a) a pistol-only human alone at 30 m in view + a group of 3 at 8 m -> the lone one (`light`); (b) a rifle human (rifle on his back,
  pistol in hand) alone at 20 m + the group at 8 m -> the lone one (`armed`); (c) the rifle human alone at 30 m -> not high-value, the group is
  engaged; (d) the pistol-only human alone at 20 m **behind a wall** (not seen) -> no `highvalue` line (sight only); (e) a mate walks to 5 m of
  the target -> `highvalue-end why=mate-near`; (f) a knife-only human alone -> `light`; a shield holder alone -> `armed`.

**Existing tests that must change:** none.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`)

1. The stage scenes above (logs) and two screenshots (scene a: zombies passing the group for the lone human).
2. Six natural rounds on cs_italy_cz and de_dust2_cz with 10 bots (some human bots given pistol-only loadouts by a scratch profile in `TF_LOADOUT_DIR` or `nokit`):
   the `highvalue` lines, and the time from "alone and seen" to infection for lone humans, before (P15cp.2 only) and after.
3. Real-build smoke (`scripts\smoke-map.bat cs_italy_cz 40`, a 120 s Zombie match); self-tests 0 failed incl. `TestNavSourcePriority`.

## Done when

New self-tests and stages pass; evidence 2 shows lone humans reached sooner; TACTICAL_FORCE.md updated; fork PR merged and tagged; hl gitlink bumped.
