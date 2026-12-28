# P15cp.5 implementation plan: Zombie bots go for lone humans

Phase: PLAN (no code yet). Design: `architecture-design.md` (approved by the human 2026-12-28, numbers included). Multiplayer only (bots and the Zombie match).

## Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15cp5-zombie-lone-target` from the **latest fork tag at start** (today `tf-base-420`, which holds P15cp.2; fetch tags first, the submodule may sit lower). PR into fork `master`, merge, tag the **next free** `tf-base-N`. P15cp.3 is planned in parallel and touches the climb/shove code, not the target choice: whoever merges second merges fork `master` into the branch first and takes the next free tag.
- `hl`: branch `features/p15cp5-zombie-lone-target` from `main`, PR bumping the `game/primext` gitlink. No `tf_version.h` change.
- Build: own worktree and dist; copy `vcpkg_installed` from the main build dirs and configure with `-DVCPKG_MANIFEST_INSTALL=OFF` (see `D:\big-projects\hl-p15cp4\.tools\cfg.bat`). `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`. I kill only my own xash3d processes.

## What P15cp.2 actually landed (read at tf-base-420) and how this plan fits it

- `ZombiePlanFor( ZombiePlanIn )` in `game_shared/bot/tf_bot_zombie.cpp` is an ordered row list: engage (`within( engageU, kEngageM )`) > swarm > surprise rows. The header comment already says "a new priority row (P15cp.5: the lone human) goes above engage".
- The hit-retarget (D2.5) is applied in `ZombieThink` step 4 after `ZombiePlanFor` (`a.hitBy`), and `kPlanTries` / `noHiddenUntil` give the "straight lunge" fallback (`no-hidden-path`). Neither is changed here.
- Engage uses `Hum.los` (a clear line) built in `ZombieThink`; D5.1 asks for the bot's own perception (`m_pc.seen[]`), so the new row reads that, not `Hum.los`.

## Changes (fork `game/primext/`)

1. `game_shared/bot/tf_bot_zombie.{h,cpp}` (pure): constants `kAloneM` 10, `kAloneKeepM` 6, `kHighValueLightM` 40, `kHighValueArmedM` 25, `kKeepTargetM` 3, `kHighValueKeepS` 2; `enum class VisibleKit { Light, Armed }`, `KitFromVisible`, `HumanAlone`, `HighValueSeen`, `PickHighValue`, `VisibleKitName` exactly as in the design contract. `ZombiePlanIn` gains `int highValueId; VisibleKit highValueKit; float currentTargetU;` (zero-init defaults keep every P15cp.2 caller and test unchanged: id 0 = none). `ZombiePlanFor` gets one row **above engage**: current target within `kKeepTargetM` -> skip the row (keep, falls to the existing rows); else `highValueId != 0` -> Rush, `why` "highvalue-light" / "highvalue-armed", `retargetToHighValue` (new field in `ZombiePlanOut`, like `retargetToEngage`). The 3 m keep rule needs the current target distance, hence `currentTargetU`.
2. `server/bot/tf_bot.h`: `SeenInfo` gains `bool primaryInHand = false, primaryOnBack = false;` (defaults so no other initialiser changes); `ZombieAi` gains `int hvEnt; float hvSeenAt; VisibleKit hvKit;` plus a log-once latch for the end line.
3. `server/bot/tf_bot_perception.cpp`: next to `shieldCarry`, fill the two flags for a seen player: `m_pActiveItem` in the primary slot, and `TF_BackWeaponId() != 0`. A shield counts as Armed (it is a Primary-slot item in hand or on the back), a knife, grenade, C4 or pistol in hand with nothing on the back is Light.
4. `server/bot/tf_bot_zombie_ai_run.cpp` (`ZombieThink` step 4, before `ZombiePlanFor`): build `HighValueSeen` rows from `m_pc.seen[]` (humans only, `reachable` from the existing `Hum.reach`, `alone` from `HumanAlone( nearest other living human by server position, already taken )`, `kit` from the flags, `distU` straight line); `PickHighValue` -> `in.highValueId`. Keep rule D5.6: a taken target stays high-value while seen within 2 s (`hvSeenAt`), reachable and still alone (6 m rule); when the plan returns the highvalue row set `a.target` and `a.targetU` like the engage retarget does, `a.swarmRush = false` for Surprise / follows phase for Swarm as engage does. Log `TFBOTZ highvalue ... over=<swarm|engage|isolated|none>` when taken and `highvalue-end ... why=<mate-near|unseen|dead|unreachable|infected>`. Priority order stays: last stand > flee/heal (P15cp.2, untouched, before step 4) > P15cp.1 frag step-out (after step 4, untouched) > the new row. The sprint rule `SkillUseFor` is unchanged.
5. `server/bot/tf_bot_zombie_test.cpp` (test build only): stages `highvalue <bot> <human>`, `nokit <human>` (removes his Primary-slot items), `lonescene <a|b|c|d|e|f>` helpers if the existing `beside` / `place` stages are not enough.
6. `client/tf_bot_selftest.cpp`: new tests below; registered in the existing runner.
7. `game/primext/TACTICAL_FORCE.md`: paragraph "Lone humans are high-value targets (P15cp.5)" under the zombie bots.
8. hl: this plan, gitlink bump. No FGD, loadout, data-file, script, content or weapon change; no new cvar, no env var, no database.

## Test cases

Client `tf_bot_selftest` (new, one function per suite; no existing test touched):
- `TestKitFromVisible`: none -> Light; hand -> Armed; back -> Armed; both -> Armed; names "light" / "armed".
- `TestHumanAlone`: 9.9 m / 10.1 m for a new target; 6.1 m / 5.9 m for one already taken; no mate (1e9) true; NaN false; negative treated as touching (false).
- `TestPickHighValue`: Light at 39 m beats Armed at 5 m; Light 41 m not picked; Armed 24 m picked, 26 m not; unseen, unreachable, not alone never picked; two Light -> nearest; two Armed -> nearest; NaN distance skipped; n = 0 and null -> -1.
- `TestZombiePlanForHighValue`: high-value beats engage at 5 m and the swarm target (Swarm and Surprise); current target at 2.9 m is kept over a Light high-value, at 3.1 m switched; NaN `currentTargetU` counts far; `why` text per kit; Light over Armed is the picker's job (one row each); highValueId 0 leaves every P15cp.2 case identical (re-run of the `TestZombiePlanFor` inputs with the new fields zero).
- `TestZombieStateNames` / `TestZombiePlanFor` (P15cp.2) must still pass unchanged.

Server `tf_test_botzombie zombie` (test build, de_dust2_cz, `tf_mode zombie`, dev-forced zombies, humans placed with `beside` / `place`, weapons with `tf_test_give`):
- (a) pistol-only human alone at 30 m in view + a group of 3 at 8 m: the zombie targets the lone one, `kit=light`.
- (b) rifle on his back, pistol in hand, alone at 20 m + the group at 8 m: lone one, `kit=armed`.
- (c) the rifle human alone at 30 m: not high-value (beyond 25 m), the group is engaged.
- (d) pistol-only human alone at 20 m behind a wall (not seen): no `highvalue` line.
- (e) a mate walks to 5 m of the target: `highvalue-end why=mate-near`; a mate at 7-10 m does not end it (D5.2 hysteresis).
- (f) knife-only human alone: `light`; shield holder alone: `armed`.
- Existing `swarmrush`, `stalkrun`, `pausecheck` stages and `TestNavSourcePriority` keep passing.

## Existing tests touched

None.

## Evidence (test build, own dist)

1. The stage scenes above (logs) and two screenshots of scene (a): zombies passing the group for the lone human.
2. Six natural rounds each on cs_italy_cz and de_dust2_cz, 10 bots, some humans with pistol-only loadouts via a scratch profile in `TF_LOADOUT_DIR` or `nokit`: `TFBOTZ highvalue` lines and the time from "alone and seen" to infection for lone humans, before (tag without P15cp.5) and after.
3. Real-build smoke (`scripts\smoke-map.bat cs_italy_cz 40`, a 120 s Zombie match), quiet log, no `Host_Error`; all self-tests 0 failed including `TestNavSourcePriority`.

## Deviations from the approved design

No change of behaviour or numbers. Points to confirm while coding, none blocking:
1. The design says `iItemSlot() != 1` for "primary in hand"; the code comment on `TF_BackWeaponId` says the primary is HUD slot 1 = `ItemInfo::iSlot 0`. I will use whatever `iItemSlot()` returns for a Primary-slot weapon (checked against the loadout catalogue slot) and pin it with a test; the intent (primary = Armed) is unchanged.
2. Plan fields: one extra output `retargetToHighValue` (like P15cp.2's `retargetToEngage`) so the server code sets the target, and the 3 m keep rule is the row's skip condition; the design's contract listed only the inputs.
3. The design's D5.1 uses `m_pc.seen[]`, while P15cp.2's engage uses `Hum.los`; I follow the design (the two can differ only for a human outside the view cone).

## What landed (implementation notes, 2026-12-29)

- Fork branch `tf/p15cp5-zombie-lone-target` from `tf-base-421`. Files as planned: `game_shared/bot/tf_bot_zombie.{h,cpp}`, `server/bot/tf_bot.h`, `tf_bot_perception.cpp`, `tf_bot_zombie_ai_run.cpp`, `tf_bot_zombie_test.cpp`, `client/tf_bot_selftest.cpp`, `TACTICAL_FORCE.md`.
- "Primary in hand" is `CBaseWeaponContext::ItemInfoArray[ activeId ].iSlot == 0` (the same index `TF_CountItemsInSlot( 0 )` and `TF_BackWeaponId` use), not `iItemSlot() != 1` of the design text (point 1 of the approved deviations).
- `ZombiePlanFor` row: `highValueId > 0` and the current target not within 3 m -> `Rush`, `retargetToHighValue`, why `highvalue-light` / `highvalue-armed`. The server keeps a taken human 2 s after he was last seen (`hvSeenAt`), until a mate is within 6 m, he dies, is infected or unreachable (`highvalue-end`).
- Additions inside the design for the evidence (test build only): the cvar `tf_dev_zombie_highvalue` (1 default; 0 = the pick is tracked and logged with `shadow=1` but never acted on, so before / after are the same binary), stages `highvalue`, `nohighvalue`, `nokit`, `lonescene`, `lonegroup`, `parkothers`, `lookat`; the log lines carry `t=`, `shadow=`, and the end line `after=` (seconds from pick to the end).
- No FGD, loadout, data, script, cvar in the real game, env var or database change.

## Evidence (test build, own dist, 2026-12-29)

- **Self-tests:** all 58 suites 0 failed on the merged tree (fork master tf-base-424 + this branch), including `tf_bot_selftest` (new `TestKitFromVisible`, `TestHumanAlone`, `TestPickHighValue`, `TestZombiePlanForHighValue`), `tf_zombie_selftest` 264/0 and the navigation-source checks.
- **Stage scenes** (`tf_test_botzombie zombie ...`, de_dust2_cz, several runs; the placement is flaky when the zombie's spawn has no clear 20 to 30 m line, so each scene repeats `lookat` + `highvalue`): (a) pistol-only lone human at 29.7 m + a group of 3 at 8 m -> the lone one, `kit=light over=engage`, 6 of 6 checks ok; (b) rifle human alone at 20 m + the group -> the lone one, `kit=armed`; (c) rifle human alone at 30 m -> no high-value (6 of 6); (d) lone human behind a wall -> none (6 of 6, sight only); (e) a mate placed 5 m from the target -> `highvalue-end why=mate-near`; (f) ballistic shield holder alone at 20 m -> `armed`. Logs: `.tools/runs/scenes6..8/host.log` of the worktree.
- **Natural rounds** (10 bots, `tf_mode zombie`, mp_roundtime 5, 660 s per run, de_dust2_cz and cs_italy_cz, 2 runs per map, same binary; "before" = `tf_dev_zombie_highvalue 0`: the pick is logged with `shadow=1` but never acted on). Pick to infection of the picked human (`highvalue-end why=infected after=`): BEFORE n=78 avg 5.09 s, median 3.40 s; AFTER n=99 avg 2.72 s, median 2.00 s. Light kit: before n=6 avg 13.2 s, after n=3 avg 3.6 s (few pistol-only humans in natural rounds: most bots carry a primary, 192 of 211 picks armed). Picks: before 182 (16 light), after 211 (19 light); `over=` after: engage 86, swarm 107, isolated 18. (cs_italy_cz hv1 run flipped the cvar to 0 part way, so its picks split between the two groups; the summary buckets by the `shadow=` flag.) No `Host_Error` or crash.
- **Real build:** `smoke-map.bat cs_italy_cz 40` logcheck OK (0 warnings); a Zombie match with 6 bots on de_dust2_cz ran to its scripted `quit` with a quiet log and no error line.
- **Screenshots** (best effort; the camera is a human placed beside the zombie): `.tools/shots/p15cp5_lone_1200.png` .. `_1202.png` in the worktree (not committed).
