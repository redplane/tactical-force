# P15cd.3: A hit pushes a player back only a little: implementation plan

Developer, 2026-12-22. The design (`architecture-design.md`) is confirmed and the human approved all questions on 2026-12-22 ("Approve all"), so this plan is
followed straight into implementation (pre-authorized). Fork branch `tf/p15cd3-weapon-knockback` from `tf-base-314`; hl branch `features/p15cd3-weapon-knockback`.

## Changes (fork `redplane/PrimeXT`)

- Create `game_shared/tf_damage_kind.{h,cpp}` (pure kind-from-bits; built here first, reused by P15cd.2) and `server/tf_damage_bits.h` (`TF_DamageMasks`, `TF_DamageBitsFor`).
- Create `game_shared/tf_knockback.{h,cpp}` (`MaxPush`, `PushSpeed`, `kDeathToss`).
- `game_shared/dmg_types.h`: `DMG_CONCUSSION` (= `DMG_SONIC`).
- `server/combat.cpp` (`CBaseMonster::TakeDamage`): the push is `tf_knockback::PushSpeed( kind, damage, DamageForce( damage ))`; the `TFKNOCK` line (`at_aiconsole`).
- `server/player.cpp` (`CBasePlayer::Killed`): the random upward toss is guarded by `tf_knockback::kDeathToss` (false).
- `server/CMakeLists.txt`, `client/CMakeLists.txt`: the new sources. `client/hud.cpp`, `server/game.cpp`: register the test commands.
- Tests: `client/tf_damage_kind_selftest.cpp` (`tf_damage_kind_selftest`), `server/tf_knockback_test.cpp` (`tf_test_knockback`), test build only.
- `game/primext/TACTICAL_FORCE.md` ("A hit pushes a player only a little"), hl `CLAUDE.md` and the three agent wiring blocks (a "Hit knockback in real units" convention).
- No weapon is added: no FGD, catalogue, ground, back or ballistics row. No cvar, no environment variable, no database.

## Test cases

- `tf_damage_kind_selftest`: `FromBits` per single bit, `NEVERGIB` mix, priority (concussion > explosion > bullet > melee), other kinds, `Name` incl. `Count`; `PushSpeed` per kind
  (bullet 0/30/100/460, melee, explosion 15/100/150, concussion, other pass-through, negative and NaN damage); caps below the walk speed and the hit cap below a tenth of the run; `MaxPush`; `kDeathToss` false.
- `tf_test_knockback <client#> <all|bullet|melee|explosion|concussion|other|death> [bot]`: every kind through the real `TakeDamage` (bullet through `TraceAttack` + `ApplyMultiDamage`), push
  magnitude within 0.5 u/s of `PushSpeed`, direction away from a probe 2 m in front; `death`: a killing 30-damage bullet leaves the body with no upward toss. Human and bot, SP and MP.

## Existing tests touched

None.

## Evidence

Test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch folder, own dist in the worktree): `tf_damage_kind_selftest`; SP `tf_test_knockback 1 all` and `death`; MP (`+maxplayers 4 +tf_mode classic`, bots)
`tf_test_knockback 1 all bot`; `TFKNOCK` lines from a real fight; real-build smoke run (quiet engine.log, no `Host_Error`).

## Result (2026-12-22)

- Fork PR https://github.com/redplane/PrimeXT/pull/315 merged, tag `tf-base-315`.
- `tf_damage_kind_selftest`: 19 passed, 0 failed. `tf_test_knockback all` (11 stages) and `death`: human and bot, single-player (`sp-engine.log`, the bot stage says there are no bots in SP) and multiplayer classic (`mp-engine.log`): all PASS.
- Real fights in `mp-engine.log` (`TFKNOCK` lines): bot bullets 14 to 36 damage push 1.4 to 3.5 u/s (before 70 to 180 u/s); a real M61 on the host (132 damage) pushes 59.06 u/s (1.5 m/s; before the 660 u/s legacy value, capped 1000).
- Before / after at the stock rule (5 u/s per damage point): AK-47 body hit 36 -> 180 u/s before, 3.5 u/s now; AWP body hit 115 -> 575 before, 9.84 now; M61 at 2 m (about 112) -> 560 before, 59.06 now. Killed body: vertical speed 0.37 u/s (the stock toss added 0 to 300 u/s).
- The test hardening: a stage fails when the victim takes no damage (a victim in spawn protection proved nothing in the first MP run).
- Deviations: no side screenshot of a killed body (the body's velocity is logged by the `death` stage instead); the AWP / AK-47 / M61 figures above are computed from the damage numbers, the live `TFKNOCK` lines are from bot pistol fire and a real M61.
- Real-build smoke runs: SP `smoke-map.bat de_dust2_cz` (logcheck OK) and MP classic with bots (`smoke-real-*-engine.log`): no `Host_Error`.
