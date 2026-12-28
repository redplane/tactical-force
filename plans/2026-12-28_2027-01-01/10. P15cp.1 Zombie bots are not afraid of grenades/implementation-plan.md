# P15cp.1: Zombie bots are not afraid of grenades: implementation plan

Phase: PLAN ONLY, waiting for human approval. Design: `architecture-design.md` (approved by the human 2026-12-28).

## Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15cp1-zombie-grenade-fear` from tag `tf-base-416`; PR into `master`; merge; tag `tf-base-417` (or the next free number at merge time, since P15cp.4 is planned in parallel and may tag first; rebase on master and retag as needed).
- `hl`: branch `features/p15cp1-zombie-grenade-fear` from `main`; PR with the `game/primext` gitlink bump plus this plan file. P15cp.2 stacks on this fork branch / hl branch.
- Work in a worktree with its own dist (never the human's `dist\x64`).

## Changes (all under `game/primext/`)

1. `game_shared/bot/tf_bot_zombie.h` / `.cpp`: add `kFragNearerM` (1.0 m), `struct LiveFrag { distU; radiusU; maxDamage }`, `float FragExpectedDamage( const LiveFrag *, int n, float nearerU )` (same linear falloff as `tf_grenade::BlastDamageAt`; NaN or negative distance = centre; radius <= 0 or NaN maxDamage -> 0; null list or n <= 0 -> 0) and `bool ZombieFragLethal( int health, float expected )` (health < 1 -> false; NaN expected -> true; else expected >= health).
2. `server/bot/tf_bot_zombie_ai_run.cpp`: `ZombieDodgeFrag` gathers every live `Frag`-kind grenade with `dmgtime` in the future into `LiveFrag` rows, computes the expected damage, and steps out (existing 12-direction step-out, 0.35 s re-armed) only when lethal. Keeps the last-stand and 2 m rush-target exemptions. Logs `TFBOTZ grenade ... action=stay-not-lethal|step-out|stay-exempt` on a new nearest frag and on action change.
3. `server/bot/tf_bot_retreat.cpp`: `BlindCheck` does not push `Retreat` when `m_za.on`; logs `TFBOTZ blind bot=<n> action=press-on`. The blind effect itself is unchanged.
4. `server/bot/tf_bot_react_run.cpp`: `ReactTick` consumes a new `HitKind::Blast` hit on a bot with `m_za.on` (no `AnswerHit`, no `SeekCover`), still setting `m_hitAt`; logs `TFBOTZ hit-react-skip bot=<n> kind=blast attacker=<e>`.
5. `server/bot/tf_bot_zombie_test.cpp` (test build): new stages `fragstay <bot>` and `blindstay <bot>`.
6. `client/tf_bot_selftest.cpp`: new test functions only, registered after the P15ci.6 block.
7. `TACTICAL_FORCE.md`: rewrite the "Zombie bots (P15ci.6)" grenade paragraph (D6.6a -> P15cp.1).
8. `hl`: `plans/.../10. .../implementation-plan.md` (this file), gitlink bump.

No FGD, catalogue, ballistics, back/ground, version, cvar, README or env-var change. Files P15cp.4 touches (knockback) are not touched here; the only overlap risk is `tf_bot_react_run.cpp` with P15cp.2 (stacks later), none with P15cp.4.

## Test cases

`client/tf_bot_selftest.cpp` (new):
- `TestFragExpectedDamage`: one M61 at 0/2/4/8/9 m, nearer 0 -> equals `tf_grenade::BlastDamageAt` (150 / 112.5 / 75 / 0 / 0); nearer 1 m at 2 m -> 131.25; two frags add; NaN and negative distance = centre; radius 0 -> 0; NaN maxDamage -> 0; n = 0 -> 0; null list -> 0.
- `TestZombieFragLethal`: 2500 vs 150 false; 150 vs 150 true; 149 vs 150 true; 151 vs 150 false; health 0 false; negative health false; NaN expected true.

Server `tf_test_botzombie zombie` stages (test build, de_dust2_cz, `tf_mode zombie`):
- `frag <bot> <thrower> 2` then `fragstay <bot>`: ok when a full-health bot is still in the radius at burst and `action=stay-not-lethal` logged.
- `hurt <bot> 4` (100 HP), `frag ... 2`, existing `fragcheck <bot>`: ok (stepped out, 131 >= 100).
- Exemption branches: last stand and rush-within-2 m with lethal health log `stay-exempt` (covered by a `fragstay` run on a bot set to lethal health in those states).
- `blindstay <bot>`: real `TF_FlashBlast` at 2 m; ok when no `Retreat` task ran, state stayed rush/roam, and `blind ... press-on` printed.
- Blast hit (`frag` at 3 m, full health): `hit-react-skip kind=blast` logged and no `TFBOT hit-react` / `hit-cover` line for that bot; a non-zombie bot still reacts (control).

Existing self-tests that must stay green: `tf_bot_selftest`, `tf_zombie_selftest`, `tf_navmesh_selftest` (incl. `TestNavSourcePriority`), `tf_nav_selftest`, 0 failed.

## Existing tests touched

None. `fragcheck` keeps its meaning (outside the radius); evidence runs it on a lethal-health bot.

## Evidence / verification

Test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`): the stages above on de_dust2_cz and cs_italy_cz; a 5-minute natural Zombie match with 10 bots, counting `TFBOTZ grenade` actions before (tf-base-416) and after, expecting `step-out` only when `expected >= health`, and zero `Retreat` / `hit-cover` for zombie bots. Real build `scripts\build-game.bat x64`: Zombie match 8 bots 120 s on cs_italy_cz, quiet `engine.log` clean; `scripts\smoke-map.bat de_dust2_cz 40`. Single-player unchanged (bot code only runs in MP).

## Database impact / env vars

None.

## Open points for the human

- Tag number: I will use the next free `tf-base-N` at merge time (P15cp.4 may merge first).
- No other decisions needed.
