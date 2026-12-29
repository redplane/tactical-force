# P15cr.1: Zombie healing up to half health and a free sprint: architecture design

- **Task:** `27. P15cr.1 Zombie healing up to half health and a free sprint`, feature F10 (P15cr.1).
- **Depends on:** none. Fork branch `tf/p15cr1-zombie-heal-sprint` from the latest `tf-base-N` (433 at design time); hl branch
  `features/p15cr1-zombie-heal-sprint`. Own worktree and own dist.
- **Status: ready.** Approved under the human's standing authorisation of 2026-12-29 (goal Q7, Q8), including the existing self-test changes listed
  below.
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-433` (`d911bbe9`). No production code.

## Goal

A zombie heals only up to half of his start health, and his sprint costs no health and shows on his own screen (15 degrees wider view, speed
streaks), the same for a first-person spectator.

## What exists

- `tf_zombie_rules::HealStep` (both overloads) heals `row.amount` every `row.period` after `row.delay` of quiet, "never above maxHealth"
  (`server/tf_zombie_server.cpp` `Frame` passes `pev->max_health` = the start health).
- The Classic row (`game_shared/tf_zombie_class.cpp`) has `SkillRow{ Sprint, 275, 10, 20, 500 }`; `SkillTry` returns `NoHealth` at
  `health <= healthCost`; `tf_zombie_server::TryUseSkill` subtracts the cost and sets `g_lastHurt[i]` (no healing for 3 s); `SendCue( 2 )`
  shows "NOT ENOUGH HEALTH".
- Zombie bots: `tf_bot::SkillUseFor( kind, state, swarmRush, dist, health, startHealth, cost, ready )` keeps the health after the cost above
  `kFleePercent` (30 %); `ZombieResume` ends a heal at `kHealResumePercent` 80 %.
- No FOV change exists. clientdata `vuser2.y` is free (delta.lst sends it, 16 signed bits); `vuser2.x` is the view-model opacity.
  `tf_spectate::FillClientData` overrides clientdata for an in-eye spectator with the watched player's values.

## Decisions

| # | Decision |
|---|---|
| D1.1 | `kHealCapPercent = 50`; `HealCap( start ) = start * 50 / 100` (integer, 0 for start <= 0). `HealStep` adds at most `HealCap( maxHealth ) - health` and nothing when `health >= HealCap( maxHealth )`; everything else (quiet stretch, ticks, NaN, dead) unchanged. A zombie above the cap keeps his health (never lowered). |
| D1.2 | The Classic row's `healthCost` becomes **0**. `SkillTry` returns `NoHealth` only when `row.healthCost > 0 && health <= row.healthCost` (the generic rule stays for a future class). `TryUseSkill` subtracts and sets `g_lastHurt` only when `healthCost > 0` (never for Classic): the press no longer blocks healing. `SkillCueText( 2 )` stays (unreachable for Classic). |
| D1.3 | The sprint flag: server writes clientdata `cd->vuser2.y = SkillActive( player ) ? 1 : 0` in `UpdateClientData` (`server/client.cpp`, beside `vuser2.x`); `tf_spectate::FillClientData` sets `vuser2.y` from the watched player in the in-eye view and 0 otherwise. The client reads it in `HUD_TxferLocalOverrides` (`client/entity.cpp`, beside `vuser2.x`). |
| D1.4 | The effect is one pure ramp (`tf_sprint_fx`): level 0 -> 1 linearly over 0.3 s when the flag turns on, 1 -> 0 over 0.5 s when it turns off, continuous from the current level when the flag flips mid-ramp. The FOV add is `15 * smoothstep( level )` degrees, added in `CHud::UpdateClientData` to `cdata->fov` only (before the kill cam override, which still wins), never to `m_iFOV`, so sensitivity and zoom are untouched and the view returns exactly to the player's own FOV. |
| D1.5 | The streaks: 24 thin lines in the outer band of the screen (normalised radius 0.42 to 0.75 from the centre, aspect corrected), each moving outward over 0.35 s and restarting, alpha `0.35 * level`, white-blue (210, 230, 255), drawn with TriAPI additive in `CHud::Redraw` before the HUD panels (HUD, crosshair, scope and minimap stay on top). Positions are a deterministic function of the streak index and the client time (self-testable); no streak enters the central radius 0.42 (crosshair area). Values are tuned on screenshots and recorded in the PR. |
| D1.6 | Reset: `tf_sprint_fx_client::Reset()` on `VidInit` (new map) and when the local player's observer target changes; a round end, death or `Humanize` turns the server flag off, so the view narrows over 0.5 s and is exactly the player's FOV afterwards. Other players see nothing new (the sprint sound is unchanged). |
| D1.7 | Zombie bots: `SkillUseFor` skips the health gate when `cost <= 0` (a Rush within 15 m, a swarm rush and a Flee sprint whatever the health). `kHealResumePercent` becomes `tf_zombie_rules::kHealCapPercent` (50): a fleeing bot stops healing at the cap. `kFleePercent` 30 unchanged. |
| D1.8 | Classic and Survivor alike: nothing here reads the round kind (task 30's zombies get the rule when both are merged). Single-player and other game plays: no zombie exists, the flag is always 0 (`SkillActive` is false outside a match). |

## Database / API / Environment variables

None. No cvar. `tf_version.h` untouched. Network: clientdata `vuser2.y` (existing field, now used).

## Contract

```cpp
// game_shared/tf_zombie_rules.h (additions; HealStep comment changes to "never above HealCap( maxHealth )")
constexpr int kHealCapPercent = 50;		// P15cr.1 (human 2026-12-29): a zombie heals up to half of his start health
int HealCap( int startHealth );			// startHealth * kHealCapPercent / 100; 0 for startHealth <= 0

// game_shared/tf_zombie_class.cpp: the Classic row's skill: { SkillKind::Sprint, tf_speed::kZombieClassicSkillSpeed, 10.0f, 20.0f, 0 }
// SkillTry: NoHealth only when row.healthCost > 0 && health <= row.healthCost

// game_shared/tf_sprint_fx.h (new, pure; client DLL only)
namespace tf_sprint_fx
{
constexpr float kWidenDeg = 15.0f, kRampInS = 0.3f, kRampOutS = 0.5f;
constexpr float kBandInner = 0.42f, kBandOuter = 0.75f, kStreakLifeS = 0.35f, kStreakAlpha = 0.35f;
constexpr int kStreakCount = 24;
struct Ramp { bool on = false; float changedAt = -1.0f; float levelAtChange = 0.0f; };
void Note( Ramp &r, bool on, float now );	// a change of the flag (same value: nothing); keeps the level continuous; NaN now ignored
float Level( const Ramp &r, float now );	// 0..1; NaN -> 0
float FovAdd( const Ramp &r, float now );	// kWidenDeg * smoothstep( Level )
struct Streak { float x0, y0, x1, y1, alpha; };	// normalised screen coordinates, (0.5, 0.5) = centre, aspect applied by the caller
Streak StreakAt( int i, float now, float level, float aspect );	// i in 0..kStreakCount-1; alpha 0 when level is 0
}

// client/tf_sprint_fx_client.h (new)
namespace tf_sprint_fx_client
{
void NoteServer( int flag );	// clientdata vuser2.y (entity.cpp); logs "TFZOMBIE sprintfx on|off" (Con_DPrintf) on a change
float FovAdd( void );		// hud_update.cpp: cdata->fov = m_iFOV + FovAdd() (the kill cam override stays after it)
void Draw( void );		// hud_redraw.cpp, before the HUD elements; nothing when the level is 0
void Reset( void );		// VidInit and an observer-target change
}

// game_shared/bot/tf_bot_zombie.h
constexpr int kHealResumePercent = tf_zombie_rules::kHealCapPercent;	// P15cr.1: was 80
bool SkillUseFor( int skillKind, ZombieState s, bool swarmRush, float distToTargetU, int health, int startHealth, int cost, bool ready );	// cost <= 0: health is not asked
```

Server log lines: `TFZOMBIE heal player=<i> +<n> health=<h> cap=<c>`; `TFZOMBIE skill player=<i> class=<code> result=<...> health=<h> cost=<c>`.

## Files to create / change

Fork:
- create `game_shared/tf_sprint_fx.h`, `game_shared/tf_sprint_fx.cpp`, `client/tf_sprint_fx_client.h`, `client/tf_sprint_fx_client.cpp`
- change `game_shared/tf_zombie_rules.{h,cpp}`, `game_shared/tf_zombie_class.{h,cpp}`, `server/tf_zombie_server.cpp` (`TryUseSkill`, the heal
  log in `Frame`), `server/client.cpp` (`vuser2.y`), `server/tf_spectate.cpp` (`FillClientData`), `client/entity.cpp`, `client/hud_update.cpp`,
  `client/hud_redraw.cpp`, `client/hud.cpp` or the HUD `VidInit` (Reset), `game_shared/bot/tf_bot_zombie.{h,cpp}`,
  `server/bot/tf_bot_zombie_ai_run.cpp` (the call passes the row's cost, now 0; the resume log), `client/CMakeLists.txt`,
  `client/tf_zombie_selftest.cpp`, `client/tf_bot_selftest.cpp`, `server/tf_zombie_test.cpp`, `TACTICAL_FORCE.md` ("Zombie healing" and
  "Zombie skill" paragraphs).
- hl: the gitlink only (CLAUDE.md and the agent blocks are updated by task 32).

**Shared with task 30 (parallel lane):** `server/tf_zombie_server.cpp`, `client/CMakeLists.txt`, `TACTICAL_FORCE.md`. Touch only
`TryUseSkill`, the heal lines of `Frame` and the two log formats; never reformat other lines. Whichever of 27 / 30 merges second rebases and
keeps both (see `architecture.md` P15cr section 3).

## Tests to define

Client `tf_zombie_selftest` (`client/tf_zombie_selftest.cpp`, test build):
- `TestHealCap` (new): `HealCap` 2500 -> 1250, 5000 -> 2500, 8000 -> 4000, 3001 -> 1500, 0 and -5 -> 0.
- `TestHealStep` (changed, see below): from 1100 of 2500 still and unhurt: +150 at the first tick (to 1250), then 0; from 1000: +250; at 1250,
  1300 and 2500 of 2500: 0 forever; a first zombie 2400 of 5000: +100 (to 2500); the delay, period, hurt, move, NaN and dead cases unchanged.
- `TestSkillClock` (changed): with the Classic row a press at 1 HP, 500 HP and 2500 HP starts the sprint (`Started`); a test row with cost 500
  still gives `NoHealth` at 500 and below (the generic rule); NotReady before NoHealth unchanged.
- `TestClassTable` (changed): the skill row is Sprint 275 u/s, 10 s, 20 s, **0 HP**.
- `TestSprintFx` (new): `Level` 0 at the change, 0.5 at 0.15 s, 1 from 0.3 s; off: 1 -> 0.4 at 0.3 s, 0 from 0.5 s; a flip mid-ramp is
  continuous (no jump > 0.05 between two 1 ms samples); `FovAdd` 0 / 15; NaN -> 0; every `StreakAt` (24 streaks x 50 times) lies in radius
  0.42..0.75, alpha 0 at level 0 and <= 0.35.

Client `tf_bot_selftest` (`client/tf_bot_selftest.cpp`):
- `TestSkillUseFor` (changed): with cost 0, a rush within 15 m sprints at 300 / 2500 HP (was refused), a flee at 1 HP sprints; the cost-500
  cases keep their old answers; the not-ready, distance, NaN and state cases unchanged.
- the zombie constants check (changed): `kHealResumePercent == 50`.
- `ZombieResume` (new lines): 1249 / 2500 not resumed, 1250 resumed.

Server `tf_test_zombie` (`server/tf_zombie_test.cpp`, test build):
- `skill arm` / `skill check` (changed): the press keeps the health (`health == before`), no "no-health" result at 1 HP, the clock (10 s
  active, 20 s cooldown) unchanged; a heal still comes 3 s after the press when still (the press no longer counts as hurt).
- `heal` / `regen` stages (changed): a zombie set to 1100 of 2500 heals to 1250 and stops; one at 2000 never heals; a first zombie of 5000 set
  to 2300 stops at 2500.
- new `sprintfx`: during the sprint `cd->vuser2.y` (read through the server's last clientdata of the host) is 1, 0 after the end, death and
  `Humanize`; an in-eye spectator of the zombie gets 1.

**Existing tests that change (approved under the standing authorisation, goal Q7 / Q8):** `TestHealStep` (the "capped at his start health"
case), `TestSkillClock` (the NoHealth lines for the Classic row), `TestClassTable` (500 HP), `TestSkillUseFor` and the zombie constants line
(`kHealResumePercent` 80), `tf_test_zombie skill` ("500 HP were paid", NoHealth at low health) and the heal stages that heal to the start health.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `tf_mode zombie`, `de_dust2_cz`)

1. Self-tests 0 failed (`tf_zombie_selftest`, `tf_bot_selftest`); `tf_test_zombie skill`, `heal`, `regen`, `sprintfx` all ok.
2. A zombie hurt to 1100 heals to 1250 and stops (`TFZOMBIE heal ... cap=1250` lines); a first zombie (5000) stops at 2500.
3. Screenshots of the zombie's screen: before, mid-sprint (wide view and streaks), 0.6 s after the end (exactly as before); the same from a
   first-person spectator; a third player's view shows nothing new.
4. A round that ends during a sprint: the next round's view is normal (screenshot).
5. Zombie bots sprint at low health (`TFBOTZ skill ... result=started` with health below 30 %).
6. Single-player and a Default match: no effect, no log change. Real-build smoke (`scripts\smoke-map.bat de_dust2_cz 40`, Zombie match).

## Done when

The tests above pass; the evidence shows the cap, the free sprint, the effect for the zombie and his spectator and its clean end; fork PR merged
and tagged; hl PR (gitlink) merged.
