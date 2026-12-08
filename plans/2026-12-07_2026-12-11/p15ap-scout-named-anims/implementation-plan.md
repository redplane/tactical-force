# P15ap: Steyr Scout (weapon_scout, CS armoury item 8) on the human's models and the named 11-animation set: implementation plan

Status: **IN PROGRESS: plan approved by the human 2026-12-09 with one change (accuracy like the AWP); code, self-tests and rows done in the worktree, back and ground rows awaiting the human's screenshot approval.** Spec: `architecture-design.md` in this folder. The human replied "go" to the design (2026-12-09):
Q-S1 to Q-S12 take the architect's defaults, the 13 self-test changes of design section 8.2 are approved, and the `description.txt` / `features.md`
gate is waived (as for P15ak, P15an, P15ao).
Template: `game_shared/weapons/awp.{h,cpp}` (bolt action, scope, curve kick) and `m4a1.{h,cpp}` / `dragunov.{h,cpp}` (files, tests, import block).

## Change approved with the plan (human, 2026-12-09): "The accuracy should be similar to AWP"

The flat CS per-stance cone (design Q-S4 default, D4) is NOT used. The Scout gets the AWP's accuracy behaviour through the same shared path: a `ProfileKind::Settle` profile `kScout` built from the AWP's tiers (`kAWPBest` settled, `kAWPWorst` right after a shot, unscoped = scoped + 0.08), with the Scout's own timing constants (settle hold 1.25 s = its bolt cycle, settle time 1.0 s, still / move 10 / 80 u/s). The AWP is not changed. The explicit sustained row (1 % / 70 % / 1.5 s) is kept. `TestScoutProfile` now pins the AWP tiers and the 1.25 s / 2.25 s settle instead of the CS cone. Design D4 / Q-S4 / R4 are superseded by this.

## Branches and PRs

- Fork `redplane/PrimeXT`: branch `tf/p15ap-scout` from tag `tf-base-171`; PR into `master`; merge; tag `tf-base-172`.
- `hl`: branch `features/p15ap-scout` from `main`; PR into `main` (gitlink bump to `tf-base-172`). Not stacked (P15ao is merged).
- Work in a git worktree of `hl` with its own `dist`; never the human's `dist\x64`; agent runs use the no-mouse-capture / no-focus `run.bat`
  switch; the human's game is never killed or touched.
- No database, no API, no DB diagram. One new optional import-script variable, `TF_SCOUT_SOUND_DIR` (script header and README table; not secret).
  No new game environment variable.

## Changes

### Fork (`game/primext`, branch `tf/p15ap-scout`)

New:
- `game_shared/weapons/scout.h`, `scout.cpp`: the constants of design section 6 (`WEAPON_SCOUT 37`, `SCOUT_CODE "scout"`, `SCOUT_P_MODEL`, hold `ak47`,
  clip 10, give 10, carry 30, ammo `762nato`, weight 30 / 3.6 kg, cycle 1.25, reload 2.0 fallback, dry delay 0.2, damage 75, range modifier 0.98,
  distance 8192, zoom FOV 40, unscoped add 0.025, still / move 10 / 80, settle time 1.0, sustained 70 / 1 / 1.5, kick -8 / 1.5 / 0.03 / 1.20,
  shell delay 0.56, `SCOUT_CHAMBER true`, `SCOUT_EJECTS_SHELLS true`, `SCOUT_TRIGGER_MODES tf_trigger::kSemiOnly` with `static_assert( IsValidDef )`,
  six fallback anim times, `SCOUT_NAMED_ANIMS true`, `SCOUT_LAST_SHOT_ANIM -1`); `scout::SpeedPenaltyFor`, `scout::kKick` with the
  `static_assert( SCOUT_KICK_TIME < SCOUT_CYCLE_TIME )`, `scout::QueuesShell( bool lastRound )`; `CScoutWeaponContext : CScopedWeaponContext`
  (PrimaryAttack: dry click or one round, `ConsumeShotSpread( AccuracyMode( WEAPON_SCOUT, false, zoomed ))` before `ScopedShot()`, `m_iClip--`,
  `SendNamedShootAnim( m_iClip == 0 )`, `FireBullets`, `NoteShotResult`, `PlaybackFireEvent` with `bparam1` = last round, cycle on both next-attack
  times, curve kick; Deploy / Reload / WeaponIdle on the named set with no sequence-index enum; `Holster`; `ItemPostFrameBegin` -> `UpdateKick()`
  then the scoped base; `WriteNetExtra` / `ReadNetExtra` with `fuser2` yaw, `fuser3` pitch; `FallbackAnimLength`; `EmptySound`; `WeightKg`;
  `ExtraSpeedPenalty`; `SetSustainedAccuracy( SCOUT_MIN_ACCURACY, SCOUT_ACCURACY_DROP, SCOUT_ACCURACY_STABLE_TIME )`). No `SetRateOfFireRange`.
  The AWP is not touched.
- `server/weapons/weapon_scout.h`, `weapon_scout.cpp`: `CScout`, `LINK_ENTITY_TO_CLASS( weapon_scout, CScout )`; Spawn uses `SCOUT_P_MODEL` +
  `FallInit`; Precache: v_, p_, `TF_AMMO_SHELL( SCOUT_AMMO )`, fire sound, dry click, zoom sound (from the scope row), `weapons/scout_boltopen.wav`,
  `_boltpull`, `_boltpush`, `_boltclose`, `_clipout`, `_clipin`, `weapons/holster-1.wav`, `weapons/dryfire_pistol.wav`.
- `client/events/scout_fire_event.h`, `scout_fire_event.cpp`: `CScoutFireEvent` (fire sound, tracer from attachment 0, delayed shell from attachment 1
  through `tf_delayed_shells::Queue( ..., SCOUT_SHELL_DELAY )` only when `scout::QueuesShell( bparam1 != 0 )`; a `TFSHELL skip-last` log line otherwise).

Changed:
- `game_shared/item_info.h`: append `BULLET_PLAYER_762NATO_SCOUT`.
- `game_shared/weapons/tf_weapon_registry.cpp`: include + the SniperRifle row (`SCOUT_P_MODEL`, 3.6 kg, last shot -1, hold `ak47`, named anims).
- `game_shared/weapons/tf_armoury.cpp`: include + appended row `{ 8, "weapon_scout", "Scout" }`.
- `game_shared/weapons/tf_scope.cpp`: include + one row (FOV 40, the AWP's flags, reticle `scope_scout.spr`, click `zoom_scout.wav`). One level, no new zoom code.
- `game_shared/weapons/tf_accuracy.cpp`: include, `kScoutCone`, `kScout` Settle profile (settled tier = worst tier, no settle effect), profile row,
  and a `kSustainedRegistry` row `{ WEAPON_SCOUT, { 70, 1, 1.5, kSustainedMaxSpread, 1 } }`.
- `game_shared/weapons/tf_ballistics.cpp` (row 75 / 0.98 / 8192), `tf_carry.cpp` (`{ WEAPON_SCOUT, 30 }`), `tf_occlusion.cpp` (`case 37:` in the
  `return 40` row), `game_shared/bot/tf_bot_loadout.cpp` (Sniper row).
- `client/weapon_predicting_context.cpp` (`case WEAPON_SCOUT:`), `client/events/game_event_manager.{h,cpp}` (`RegisterScoutEvents`, hook `"scout"`),
  `server/weapons.cpp` (`UTIL_PrecacheOtherWeapon( "weapon_scout" )`), `server/entities/armoury_entity.cpp` (header comment, item 8).
- `TACTICAL_FORCE.md`: "Scout (P15ap, tf-base-172)" section; the 7.62 NATO ammo row lists the Scout.
- No CMake change (globs), no `delta.lst` change (id 37 fits 6 bits), no `ammohistory.h` change (HUD position 15 is the last free Primary position).

### hl (`features/p15ap-scout`)

- `content/tactical-force/tactical-force-cs.fgd` (**FGD update; CRLF kept, edited without git-bash `sed -i`, verified with `file`**): line for item 8
  becomes `8: "weapon_scout (CS Scout) [TF]"`; the header comment lists `8 Scout` in item order. **Listed in the PR.**
- New `content/tactical-force/sprites/weapon_scout.txt` (Dragunov layout; `weapons/scout/select_scout`, `select-active_scout`, `ammo/762nato/hud_762nato`).
- New `content/tactical-force/events/scout.sc`.
- **New data file `content/tactical-force/data/weapons/weapon_scout.json`**: `backWeapon` slot 0 row and `ground` row (below). **Listed in the PR.**
- `scripts/import-dev-assets.bat`: 12-file all-or-nothing Scout block after the M4A1 block (design section 9, hashes as designed), the
  `TF_SCOUT_SOUND_DIR` header line and default, the weapon list in line 2, `call :skin scout`, file-count comment updated. Sources are hashed and copied
  only, nothing run. `holster-1.wav` and `dryfire_pistol.wav` are not rowed (MAC-10 block owns them).
- `scripts/run.bat`: one warning line when `models\weapons\scout\v_scout.mdl` is missing.
- `README.md`: "Scout sniper rifle (P15ap)" entry, item 8 in the armoury paragraph, `TF_SCOUT_SOUND_DIR` in the env table, import file count.
- Gitlink `game/primext` -> `tf-base-172`; `evidence/` of this folder.
- Nothing from `skins\build_scout`, the sound pack or the CS install is committed.

## Back and ground rows (weapon_scout.json)

Started with `tf_dev_backweapon_start scout` (or `_fit scout save`) and `tf_dev_groundweapon_start scout save`, hand-tuned with
`tf_dev_backweapon_id` / `_ofs` / `_ang` + `tf_dev_backweapon_print save` and `tf_dev_groundweapon_id` / `_ofs` / `_ang` + `_print save`.
Screenshots (back: right side and behind-right, standing; ground: standing view and close side view), each placed side by side with the AWP reference
and checked by eye before it is reported; the scope and bolt handle must not sit against the spine (turn 180 degrees about the barrel if they do).
Approval of both rows is the human's, by screenshot.

## Test cases (self-tests, test build only; design section 8.1)

- `client/tf_weapons_selftest.cpp` `TestScout`: constants; asset macros; registry row (all fields); id 37 within back / ground max id and pose round
  trip; the existing `762nato` row, `DefaultCarryFor( 37 ) == 30`, `tf_ammo::Count()` unchanged; chamber `ReloadTarget( 10, true, 5 ) == 11` and
  `( 10, true, 0 ) == 10`; ballistics 75 / 74 / 73 / 72 / 69 / 66 / 63; armoury `Find( 8 )`, `ModelFor`, csName, `At( 18 ).item == 8`; profile kind Settle;
  muzzle flash equals the AWP's; no NPC spec; `HidesHipCrosshair`; ItemInfo (slot 0, position 15 < `MAX_WEAPON_POSITIONS`, clip 10, id 37);
  `iItemSlot() == 1`, `UsesNamedAnims()`, `PlayerWeaponModel()`, `EmptySound()`, default ammo 10; speed penalty 13.49 (134.0 u/s, 94.7 zoomed);
  `RangeFor( 37 )` is `kNone`.
- `client/scope_selftest.cpp` `TestScoutScopeRow` (row valid, FOV 40, flags, reticle, sound; one level: `ToggleFov` 0 -> 40 -> 0 -> 40, never 15;
  `AccuracyMode` Primary scoped / Secondary unscoped) and `TestScoutShellRule` (`QueuesShell( false ) == true`, `QueuesShell( true ) == false`).
- `client/tf_accuracy_selftest.cpp` `TestScoutProfile` (scoped standing 0.007, ducking 0.0, air 0.2, moving 0.075 at 80+ u/s, 0.041 at 45 u/s; unscoped +0.025;
  no settle effect at age 0 / 1.25 / 2.25 s), `TestScoutSustained` (`SustainedFor( 37 )` = 70 / 1 / 1.5 equal to the context; 1.5 s standing, 1.2 s crouched,
  none while moving; 30 shots reach 70 and stay).
- `client/tf_trigger_selftest.cpp` `TestScoutContext`: Semi only, `switch_fire_mode` refused; one round per press, held trigger fires once, next press
  accepted at 1.25 s not before; one dry click per press at clip 0 (0.2 s); `shoot_empty` on the last round, `shoot` otherwise (by name); scoped shot
  drops the FOV, resume at 1.25 s and not when a reload is pending; reload 11 with rounds, 10 from empty, a full or no-reserve reload does nothing and
  keeps the zoom; kick starts at the shot, peaks within 0.05 s, is 0 at 1.20 s, round-trips through `WriteNetExtra` / `ReadNetExtra` with the resume flag;
  holster and deploy clear it; **drop with the pistol carried selects the pistol, in both SP and MP rules** (P14z non-trivial case); re-pick keeps the clip.
- `client/tf_weapon_anim_selftest.cpp` `TestScoutNamedSet`: `UsesNamedAnims()`; fallback lengths per role (1.2, 1.333, 1.333, 0.444, 1.152, 2.0, idle /
  holster 0); with the installed model (SKIP if absent) the same lengths within 1 ms and the 11 names found.
- `client/hud_panels_selftest.cpp` `TestWeaponSlotTableScout`: pistol + M4A1 (14) + Scout (15) + METER (13): `GetFirstPos( 0 )`, next / previous reach all,
  no shared cell, 15 is the last cell.
- Registry-driven loops that must pass unchanged with the new row, data file and model: `TestMigratedModelsComplete`, `TestBackWeapon`, `TestBackPenetration`,
  `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponNames`, `TestLastShotInstalledModels`, the `tf_scope` rows loop.

## Existing tests touched (approved by the human 2026-12-09; design section 8.2)

1. `tf_trigger_selftest.cpp:224` `TestModeTable`: `Count()` 23 -> 24, Scout in the Semi-only message (`:225`).
2. `tf_trigger_selftest.cpp:708`: ArmouryMode message adds the Scout (wording only).
3. `tf_trigger_selftest.cpp:2376` `TestLastShotRegistry`: row `{ WEAPON_SCOUT, -1, "Scout" }`, `Count()` 23 -> 24.
4. `tf_weapons_selftest.cpp:889`: armoury `Count()` 18 -> 19.
5. `tf_weapons_selftest.cpp:2438-2442`: `i != 8` in the "every other item" loop, `Count()` 18 -> 19.
6. `tf_weapon_anim_selftest.cpp:496` `TestNonMigratedUnchanged`: `WEAPON_SCOUT` joins the named-set id list.
7. `tf_npc_selftest.cpp:952`: literal row `{ "scout", "ak47" }`.
8. `tf_player_anim_selftest.cpp:968-977`: `CScoutWeaponContext sc( L() )` and `{ &sc, SCOUT_HOLD_EXT }`.
9. `tf_player_anim_selftest.cpp:318`: reload-rate row `{ "Scout", "ak47", SCOUT_RELOAD_TIME }`.
10. `tf_bot_selftest.cpp:977`, `:991`: pool count 13 -> 14; Sniper check adds `weapon_scout`.
11. `tf_player_anim_selftest.cpp:580` `kPrimaryCodes`: add `"scout"`.
12. `tf_view_tilt_selftest.cpp:118-125`: row for the Scout v_ model.
13. `tf_weapons_selftest.cpp:146` / `:716` / `:740`: only if a count moves (not expected); recorded if so.

As in P15ao, the "one context per registry weapon" lists and the `Find( 8 ) == NULL` checks in `tf_weapons_selftest.cpp` are likely to need the same
mechanical update (a new registry row, item 8 now mapped). I will make only those, loosen no expectation, and **report each one**. Any other existing
check the new rows break: I stop and ask first. No test is edited to make code pass.

## Progress notes (2026-12-09)

- Fork branch `tf/p15ap-scout` (worktree D:/big-projects/hl-p15ap, submodule `game/primext`): all fork files done; test build clean; all 21 self-test suites 0 failed (accuracy 364, bomb 288, bot 391, corpse 35, crosshair 211, eye 71, grenade 181, hud 200, meter 61, minimap 122, mode 165, nav 145, npc 372, occlusion 54, player_anim 188, scope 161, studio_blend 19, trigger 699, view_tilt 27, weapon_anim 149, weapons 1002; `evidence/log-selftests.txt`), installed-model checks ran.
- Back row (final, `weapon_scout.json`): origin [34.4, -36.3, -62.8], angles [2.5, 44.0, -77.3] (found by the fit tool plus a scan of offsets along the spine; player idle gap 0.52 u, flat side 8.2 degrees, crouch torso 2.07 / head 0.77; sas idle 3.86, crouch 3.67 / 2.30; `TestBackPenetration` passes for player and sas). Ground row: the automatic start row [-9.5, -49.6, 50.2] / [-0.8, -8.0, -170.7] (`TestGroundDataFiles` and the scout floor test pass). Screenshots: `evidence/back-scout-vs-awp-right-behind-front.jpg` (top Scout, bottom AWP; right side, behind-right, front) and `evidence/ground-scout-vs-awp-standing-and-close.jpg`.
- Existing tests changed beyond the approved 13 (same cause: item 8 is mapped and one more registry row): four `Find( 8 ) == NULL` probes in `tf_weapons_selftest.cpp` (AUG, Dragunov, AK-47, MAC-10 armoury tests) now probe item 1; four "one context per registry weapon" lists in `tf_weapons_selftest.cpp` gained the Scout context. No expectation was loosened. `TestScoutContext` lives in `scope_selftest.cpp` (next to the AWP sim) instead of `tf_trigger_selftest.cpp`.
- Import script: the worktree build hung on the vcpkg registry fetch, so an untracked `scripts/build-game-offline.bat` (`-DVCPKG_MANIFEST_INSTALL=OFF`, the main install's `vcpkg_installed`) was used; not committed. Note for the human: `scripts/import-dev-assets.bat` must keep CRLF line endings in the working copy (an LF-only copy makes cmd restart the script in loops); git normalizes it to LF in the repo as before.

## Verification

- Clean x64 builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` (real). No lint step.
- All self-test suites pass (`evidence/log-selftests.txt`), counts per suite; installed-model checks run (no SKIP for the Scout).
- In-game checks of design section 8.3 in **SP** (`+map fy_dust_c11`) and **MP** (`+maxplayers 4`, second client), logged to `evidence/log-play-{sp,mp}.txt`,
  including the single zoom level (40 only), the last-round no-shell line, both reloads, speed 134.0 / 94.7, drop with the pistol carried, baked sounds
  without a missing-sound line, third person with the `ak47` hold.
- Real-build smoke run SP and MP (`evidence/real-build-{sp,mp}-smoke.txt`), no `Host_Error`.
- Screenshots: first person (reload tilt, scope overlay), back and ground rows side by side with the AWP.

## Database impact

None.

## Risks / notes for the human

- R1: after this task the Primary slot is full (position 15 is the last below `MAX_WEAPON_POSITIONS` 16). The next Primary weapon must raise it first.
- R2: the draw's `holster-1` and click sounds come from the MAC-10 import block (byte-identical files); without the MAC-10 pack the Scout draw has no
  such sounds (console missing-sound line only).
- R4: the flat CS cone means a Scout's second shot is as accurate as its first (only the 1 % sustained drop applies), unlike the AWP's settle. Balance call.
- R5: the AWP has no explicit sustained row (existing gap, not fixed here).
- R6: the sound pack has no licence: personal dev install only, never committed. The sound pack, `skins\build_scout` and the CS install are read as data only.
- `fy_dust_c11` and `de_dust2_cz` have no item-8 armoury; evidence uses `tf_dev_armoury 8`.
- If the vcpkg fetch hangs again, an uncommitted offline build helper is used in the worktree only (as P15ao).
