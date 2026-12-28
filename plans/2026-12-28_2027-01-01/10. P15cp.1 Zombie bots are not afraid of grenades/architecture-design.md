# P15cp.1: Zombie bots are not afraid of grenades: architecture design

- **Task:** `10. P15cp.1 Zombie bots are not afraid of grenades` (the human's item 1, 2026-12-28).
- **Depends on:** none. Fork `tf/p15cp1-zombie-grenade-fear` from `tf-base-416`; hl `features/p15cp1-zombie-grenade-fear` (gitlink bump).
- **Status: ready.** The rule is the human's own words; no existing test changes (see Tests).
- **Author:** architect agent, 2026-12-28. Code read at fork `ad1cd0b1` (`tf-base-416`). No production code.

## Goal

A zombie bot moves away from a grenade only when the live frags can kill it where it stands; a flashbang, a blast hit and a blind never make it
turn away, stop or retreat.

## Root cause (found in the code)

Three separate paths made zombie bots "run away" from grenades:

1. **The frag dodge ignores the damage.** `CTfBot::ZombieDodgeFrag` (`server/bot/tf_bot_zombie_ai_run.cpp`, P15ci.6 D6.6a) steps out of
   **every** live frag within `blastRadius + kGrenadeAvoidM` (8 m + 1 m) for 0.35 s at a time (re-triggered every tick while inside), whatever
   the zombie's health. A Classic zombie has 2500 HP (first zombie up to 8000); the M61 does at most 150 at the centre
   (`tf_grenade::BlastDamageAt`, linear to 0 at 8 m), so the step-out is pointless in almost every case.
2. **A flashbang blind starts the generic Retreat.** `CTfBot::BlindCheck` (`server/bot/tf_bot_retreat.cpp`, P15ba.9) pushes the `Retreat` task
   (desire 96) for every blinded bot. Zombies are flashable (only a living ghost is exempt, `TF_FlashBlast`), and `ZombieMove` returns false in the
   Rush / Roam states, so the task stack runs and the zombie walks to a node out of the thrower's line.
3. **A blast hit starts the generic hit reaction.** `CTfBot::ReactTick` (`server/bot/tf_bot_react_run.cpp`, P15bb.2): a hit from an unseen attacker
   (the thrower is usually out of view) pushes `AnswerHit` (desire 97: `AnswerStep` stands still and turns), then `SeekCover` when the attacker
   is still unseen (`StepHitReact` `pushCover`).

(The P15ci.6 flee below 30 % health also triggers after grenade damage; it is a health rule, handled with item 2 in P15cp.2, Q2.1.)

## Decisions

| # | Decision |
|---|---|
| D1.1 | **Lethal check.** Every tick a zombie bot sums the expected damage of every live frag (blast kind `Frag`, `dmgtime` in the future) at its position: `BlastDamageAt( max( 0, dist - kFragNearerU ), def )`, `kFragNearerU` = 1.0 m (39.4 u: the frag may still roll toward it and it may still run toward the frag). The zombie has no armour (`armorvalue` 0 at zombify), so no armour share is applied. It steps out only when `expected >= health`. |
| D1.2 | **Exemptions kept.** In the last stand, or in a Rush within `kGrenadeKeepM` 2 m of its target, it never steps out (P15ci.6 D6.6a), even when lethal. |
| D1.3 | **Step-out unchanged.** When lethal, the existing 12-direction step-out runs (0.35 s re-armed each tick while lethal). |
| D1.4 | **Flashbang.** Never a reason to move: it is not in the sum (blast kind `Flash`), and a blinded zombie bot does not start the `Retreat` task: it keeps its zombie plan (the hunt walks to its target's server-known position, `KnowSource::Server`, bots exemption P13q). The blind itself (no sight, doubled reaction while dazzled) is unchanged: the rule is about running away, not about the flash's effect. |
| D1.5 | **Blast hit.** A zombie bot hit by an explosion (`HitKind::Blast`) gets no `AnswerHit` and no `SeekCover`; the hit still counts for `m_hitAt` (the P15ci.6 "hit" rush). P15cp.2 widens this gate to every damage kind. |
| D1.6 | **Logs.** `TFBOTZ grenade bot=<n> grenades=<k> expected=<dmg> health=<hp> action=<stay-not-lethal|step-out|stay-exempt>` once per new nearest frag and on each action change; `TFBOTZ blind bot=<n> action=press-on`; `TFBOTZ hit-react-skip bot=<n> kind=blast attacker=<e>`. |

Single-player / multiplayer: multiplayer only (bots, P15ci). Human zombie players are not touched (no rule outside the bot code changes).

## Database changes / API changes / Environment variables

None. No new cvar (the test-build `tf_dev_bot_zombie_log` covers the lines). `tf_version.h` untouched. No weapon (no FGD, catalogue, ballistics,
back or ground row).

## Contract

```cpp
// game_shared/bot/tf_bot_zombie.h (adds; pure, both DLLs)
namespace tf_bot
{
constexpr float kFragNearerM = 1.0f;		// D1.1: the frag counts this much nearer than it is
struct LiveFrag { float distU; float radiusU; float maxDamage; };		// one live frag of blast kind Frag
// D1.1: sum of tf_grenade-style linear damage at max( 0, distU - nearerU ); a NaN or negative distance counts as the centre; radius <= 0 or NaN maxDamage -> 0
float FragExpectedDamage( const LiveFrag *f, int n, float nearerU );
// D1.1: health >= 1 and expected >= health; NaN expected -> true (unknown counts as dangerous); health < 1 -> false
bool ZombieFragLethal( int health, float expectedDamage );
}

// server/bot/tf_bot.h (CTfBot): ZombieDodgeFrag keeps its signature; it gathers LiveFrag rows, calls FragExpectedDamage / ZombieFragLethal.
// server/bot/tf_bot_retreat.cpp  BlindCheck: no BeginRetreat( ..., "blind" ) when m_za.on (D1.4).
// server/bot/tf_bot_react_run.cpp ReactTick: a new hit with kindBlast on a bot with m_za.on is consumed (no phase change, no task) (D1.5).
```

`FragExpectedDamage` must give the same value as `tf_grenade::BlastDamageAt( d, def )` for one frag (the self-test pins the equality for the M61 row).

## Files to create / change (fork `game/primext/`)

- `game_shared/bot/tf_bot_zombie.{h,cpp}`: the two pure functions.
- `server/bot/tf_bot_zombie_ai_run.cpp`: `ZombieDodgeFrag` (sum, lethal check, log).
- `server/bot/tf_bot_retreat.cpp`: `BlindCheck` gate.
- `server/bot/tf_bot_react_run.cpp`: the blast gate in `ReactTick`.
- `server/bot/tf_bot_zombie_test.cpp`: new stages `fragstay <bot>` and `blindstay <bot>` (test build).
- `client/tf_bot_selftest.cpp`: new test functions only.
- `TACTICAL_FORCE.md`: the "Zombie bots (P15ci.6)" grenade paragraph rewritten (D6.6a -> P15cp.1).

## Tests to define

Client `tf_bot_selftest` (new functions, registered after the P15ci.6 block):
- `TestFragExpectedDamage`: one M61 at 0 / 2 / 4 / 8 / 9 m with nearer 0 equals `tf_grenade::BlastDamageAt` (150 / 112.5 / 75 / 0 / 0); nearer
  1 m at 2 m -> 131.25; two frags add; NaN and negative distance = centre; radius 0 -> 0; NaN maxDamage -> 0; n = 0 and null list -> 0.
- `TestZombieFragLethal`: 2500 HP vs 150 -> false; 150 vs 150 -> true; 149 vs 150 -> true; 151 vs 150 -> false; health 0 -> false; NaN
  expected -> true.

Server `tf_test_botzombie zombie` (test build, de_dust2_cz, `tf_mode zombie`, a dev-forced zombie bot):
- `frag <bot> <thrower> 2` then `fragstay <bot>` (new): ok when a full-health bot is still within the radius at the burst and logged
  `action=stay-not-lethal`.
- `hurt <bot> 4` (100 HP) then `frag <bot> <thrower> 2` then the existing `fragcheck <bot>`: ok (it stepped out: 131 expected >= 100).
- `blindstay <bot>` (new): flashes the bot (the real `TF_FlashBlast` at 2 m), ok when no `Retreat` task ran during the blind and it kept its
  state (`rush` / `roam`), and a `TFBOTZ blind ... press-on` line was printed.
- A blast hit (`frag` at 3 m, full health) logs `hit-react-skip kind=blast` and no `TFBOT hit-react` / `hit-cover` line for that bot.

**Existing tests that must change:** none. The `fragcheck` stage keeps its meaning (outside the radius); the evidence uses it on a bot set to a
lethal health first. An old evidence script that ran `fragcheck` on a full-health bot is evidence, not a test.

## Evidence (test build, own dist in a worktree, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`)

1. The stage runs above on de_dust2_cz and cs_italy_cz (logs).
2. A natural Zombie match, 10 bots, 5 minutes, human bots throwing frags (P15ci.5b throws at zombies): count `TFBOTZ grenade` actions before
   (tf-base-416) and after: `step-out` only with `expected >= health`; zero `Retreat` tasks and zero `hit-cover` lines for zombie bots.
3. Real-build smoke: `scripts\build-game.bat x64`, a Zombie match with 8 bots for 120 s on cs_italy_cz, quiet `engine.log` clean;
   `scripts\smoke-map.bat de_dust2_cz 40`. Single-player unchanged (no bot code runs there).
4. Self-tests: `tf_bot_selftest`, `tf_zombie_selftest`, `tf_navmesh_selftest` (keeps `TestNavSourcePriority`), `tf_nav_selftest`, 0 failed.

## Done when

The new self-tests and stages pass, the natural-match counts show no grenade fear below the lethal line, builds and smoke runs are clean,
TACTICAL_FORCE.md updated, fork PR merged and tagged, hl gitlink bumped.
