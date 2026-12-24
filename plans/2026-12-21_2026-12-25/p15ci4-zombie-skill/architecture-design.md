# P15ci.4: The Classic zombie's skill (sprint 275 u/s): architecture design

- **Task:** P15ci.4 (`plans/2026-12-21_2026-12-25/p15ci4-zombie-skill/`).
- **Depends on:** P15ci.2. P15ci.6 calls `tf_zombie_server::TryUseSkill` for the bots.
- **Branches:** fork `tf/p15ci4-zombie-skill` from P15ci.3's tag (P15ci.3 and P15ci.4 both touch `tf_zombie_server`); hl `features/p15ci4-zombie-skill`.
- **Status: ready.** Z24 (the T key, 10 s, 500 HP, 20 s cooldown, the TFM sound, no FOV change) and Z34 approved by the human, 2026-12-24.
- **Author:** architect agent, 2026-12-24. Code read at fork `2e89c58b` (`tf-base-347`). No production code.

## Goal

A generic skill clock driven by the class table's `SkillRow`, and the Classic `Sprint` handler that raises the zombie's run to 275 u/s for its
duration, on both the server and the client prediction.

## Findings

- The fire-mode switch is `IN_ALT1` (`server/player.cpp:4215`, P15cf finding); the knife has no fire modes, so a zombie never uses it.
- The zombie physics key `tfzm` (P15ci.2) already reserves "1s" for the sprint, and `FactorsFromKeys` returns the 275 factor for it.

## Decisions

| # | Decision |
|---|---|
| D4.1 | **Key (Z24).** In a Zombie match, a zombie's `IN_ALT1` press (edge, not held) calls `TryUseSkill`; the fire-mode code is not reached for a zombie. A human's `IN_ALT1` is unchanged. (The human chose T, 2026-12-24; no new key or Options entry.) |
| D4.2 | **Skill clock (pure).** `tf_zombie_class::SkillClock { state Ready / Active / Cooldown, until }`. `SkillTry( clock, now, health, row )` -> `Started` (health > `healthCost`, state Ready; Active until now + duration) / `NotReady` / `NoHealth` / `NoSkill` (`SkillKind::None`). `SkillTick( clock, now, row )`: Active past its end -> Cooldown until + cooldown; Cooldown past its end -> Ready. `SkillReset( clock )` on death, `Humanize`, the round start. Values (Z24): duration 10, cooldown 20, cost 500, speed 275. |
| D4.3 | **Sprint handler.** While Active the server writes the physics key "1s" (else "1"); `FactorsFromKeys` gives 275 / 147.5 on both sides, so prediction matches (the P15cf.8 pattern). `sv_maxspeed` raise covers 275 (P15ci.2's raise takes the class's top speed: max of run and skill). Walk and crouch commands are unchanged (silent). The ladder speed is unchanged. |
| D4.4 | **Cost.** `health -= healthCost` at the start (never below 1, refused at <= cost); the healing clock (P15ci.2) treats the payment as "hurt now" (no healing for 3 s). |
| D4.5 | **Feedback.** The sprint sound (`sound/zombie/classic/skill.wav`, the TFM `speed_up_skill.wav`; Z34) to everybody near (ATTN_NORM: a human hears it); `TFZombie` carries `skill state` and `skill tenths` (time left of Active or Cooldown); `tf_zombie_hud` draws a bar under the health number ("SPRINT 7.3" / "READY IN 12" / "READY"). No FOV change (Z24). |
| D4.6 | **Log.** `TFZOMBIE skill player=<n> class=<code> result=<started|not-ready|no-health> health=<h>`, `TFZOMBIE skill end player=<n>`. |

## Database changes / API changes / Environment variables

None.

## Contract

```cpp
// game_shared/tf_zombie_class.h (adds)
enum class SkillState : unsigned char { Ready = 0, Active, Cooldown };
struct SkillClock { SkillState state = SkillState::Ready; float until = 0.0f; };
enum class SkillResult : unsigned char { Started = 0, NotReady, NoHealth, NoSkill };
SkillResult SkillTry( SkillClock &c, float now, int health, const SkillRow &row );
void SkillTick( SkillClock &c, float now, const SkillRow &row );
void SkillReset( SkillClock &c );
float SkillTimeLeft( const SkillClock &c, float now );	// 0 when Ready

// server/tf_zombie_server.h (adds)
tf_zombie_class::SkillResult TryUseSkill( CBasePlayer *pl );	// the key and the bots
bool SkillActive( const CBasePlayer *pl );
bool SkillReady( const CBasePlayer *pl );
```

## Files to create / change (fork)

- `game_shared/tf_zombie_class.{h,cpp}`; `server/tf_zombie_server.{h,cpp}` (`TryUseSkill`, the clock in `Frame`, key "1s"); `server/player.cpp`
  (`IN_ALT1` edge for a zombie); `client/tf_zombie_hud.cpp` (the bar); tests. hl: `scripts/import-dev-assets.bat` (the skill sound), plan, evidence.

## Tests to define

Client `tf_zombie_selftest`: `TestSkillClock` (Ready -> Started at health 501, NoHealth at 500 and 10, NotReady while Active and Cooldown, Active
-> Cooldown at +10 s, Cooldown -> Ready at +20 s, Reset from each state, NaN time keeps the state, `SkillKind::None` -> NoSkill);
`TestZombieSpeed` "1s" -> 275 (P15ci.2 row extended).

Server `tf_test_zombie skill`: a zombie bot driven at full run: 250 +- 1 before, `TryUseSkill` -> Started, 275 +- 1 during, health - 500,
250 +- 1 after 10 s, a press at +15 s NotReady, Ready at +30 s; a 400 HP zombie -> NoHealth; a human's `IN_ALT1` still switches the fire mode.

Existing tests that must change: none.

## Evidence (test build)

1. `TFZOMBIE skill` lines and a speed log (250 -> 275 -> 250); HUD screenshots of the bar while Active and in Cooldown.
2. A refused press (health) and a human's T switching his rifle's fire mode.
3. Real-build smoke; single-player unchanged.

## Done when

Self-tests and `tf_test_zombie skill` pass; the evidence above; builds and smoke runs clean.
