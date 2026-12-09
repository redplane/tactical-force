# P15as.1 implementation plan: the melee base and the knife (draw, idle, holster, slash 35, not droppable), SP and MP

Design: `architecture-design.md` (READY; design approval delegated to the architect by the human). Goal: `../p15as-melee-knife/goal.md`. Phase: PLAN, then implementation without a stop
(the human delegated the intermediate gates; the coordinator said to write the plan and go on).
The two points still open with the human are implemented as the design's single constants: **O1** `tf_melee::kSlashSwitchLock = SwitchLock::WholeAnimation`,
**O2** `tf_melee::kAutoSelectWeight = 4`. O3 (the `slash` tilt) keeps the default: `slash` is untilted.

## Branches and PRs

1. Fork `redplane/PrimeXT`: branch `tf/p15as1-melee-knife` from tag `tf-base-179`; PR into `master`; merge; tag `tf-base-180`.
2. `hl`: branch `features/p15as1-melee-knife` from `main`; bumps `game/primext` to `tf-base-180`; PR into `main` (not stacked). Carries this plan folder (description,
   design, plan, evidence), `CLAUDE.md` and the three agent wiring blocks, the import script, the sprite list, the data files and the FGD.
No `Backport-of` trailer (not an upstream fix). Nothing from `D:\big-projects\tactical-force\skins\build_knife` or the Counter-Strike install is ever committed.

## Changes

Fork (`game/primext`), new files:
- `game_shared/weapons/tf_melee.{h,cpp}` (pure rules: `Def` table, `Step`, `SlashCycle`, `SlashDamage`, `BusyLeft`, net packing, names; `kSlashSwitchLock`, `kAutoSelectWeight`).
- `game_shared/weapons/tf_melee_weapon.{h,cpp}` (`CPlayerBaseMelee`: the droppable property, the slash, the switch lock, net extra, deploy / holster / idle).
- `game_shared/weapons/knife.{h,cpp}` (`CPlayerMeleeKnife`, every constant), `game_shared/weapons/tf_dev_melee.h` (test build: droppable `weapon_devmelee`, id 59).
- `server/weapons/weapon_knife.{h,cpp}` (`CKnife`, and `CDevMelee` in the test build), `server/tf_player_melee.{h,cpp}` (the server swing).
- `client/tf_melee_selftest.cpp` (`tf_melee_selftest`), `server/tf_melee_test.cpp` (`tf_test_melee`); added to the two `CMakeLists.txt`, registered in `client/hud.cpp` and `server/game.cpp`.

Fork, changed: `game_shared/weapon_context.{h,cpp}` (melee set helpers, `kFromMeleeSet` deploy, holster branch, `DropOverride`), `game_shared/weapons/tf_weapon_anim.{h,cpp}` (`MeleeRole`, `ResolveMelee`),
`tf_weapon_registry.{h,cpp}` (`WeaponClass::Melee`, column `meleeAnims`, the knife and dev melee rows), `tf_loadout.{h,cpp}` (`DropOverride`, `CanDropItem`, `DropsOnDeath`,
override-aware `ChooseDeathDrops` / `DecideGive`; the old forms stay), `tf_player_anim.cpp` (Melee hold set), `tf_aim_distance.cpp` (Melee has no muzzle), `client/tf_weapon_data.cpp` (no back row for Melee),
`client/weapon_predicting_context.cpp` (the contexts), `server/weapons.{h,cpp}` (`TF_DropOverride`, precache), `server/player.cpp` (`TF_DropItem`, `PackDeadPlayerItems`, `TF_GiveWeapon`),
`TACTICAL_FORCE.md` (a "Melee weapons and the knife" section).

hl: `scripts/import-dev-assets.bat` (`call :skin knife`, 9 CS sounds and 2 HUD cells; 293 files), `content/tactical-force/sprites/weapon_knife.txt`,
`content/tactical-force/data/weapons/weapon_knife.json` and `weapon_devmelee.json` (ground rows only: a melee weapon has no back row), `content/tactical-force/tactical-force-cs.fgd`
(`weapon_knife` key "Give Knife [TF]", header comment; CRLF kept), `CLAUDE.md` and `.claude/agents/{architect,developer,product-owner}.md` (the two new rules), `README.md` (a Knife section),
the `game/primext` gitlink.

Database impact: none (no database). New environment variables: none (`TF_SKINS_DIR` and `TF_LOADOUT_DIR` already exist).

## Test cases (test build, in-game; no unit runner, no endpoints)

New:
- `tf_melee_selftest`: `TestMeleeTable`, `TestMeleeStepSlash` (every branch of `Step`), `TestSlashCycleAndDamage`, `TestBusyLeft` (pins O1 and O2), `TestMeleeNetPack`, `TestMeleeAnimSet` (shuffled names, case, missing labels, null header),
  `TestMeleeModelsComplete` (the installed v_knife has all 6 sequences; tilt in draw and holster, not idle; lengths; the p_ model has idle), `TestKnifeContext` (deploy, slash, held rhythm 0.35 s, queued switch, Holster reset, net round trip, never dry-fires, dev melee droppable), `TestMeleeExemptions`.
- `tf_weapons_selftest` `TestDropOverride` (`CanDropItem`, `DropsOnDeath`, `ChooseDeathDrops` with overrides, `DecideGive` with an occupant).
- `tf_test_melee` stages on the live server, single-player and multiplayer (cfgs in `evidence/`): setup, target (npc, bot, breakable, wall), slash, expect (result and damage, hull near-miss), hold (0.4 s / 0.35 s gaps), the queued switch, G with the knife in hand, the death drop, give (replace, throw), the edge cases (air, ladder, underwater, crouched, kill, corpse, floor weapon, strip mid-slash).

Existing tests touched (the human confirmed the exemption tests in Q9; the "a new weapon adds its row" lists are routine):
- `tf_weapons_selftest.cpp`: `TestChamberRule` (melee exempt, 9 -> 11), the P13m source, P15x rate of fire and P14p empty lists (the knife and dev melee contexts), `TestDefaultCarry` and the back-weapon guard and the muzzle-flash class check (Melee exempt), the P13m source `expect` (the dev melee shares the knife p_ model).
- `tf_player_anim_selftest.cpp` (`TestHoldExtRegistry`: the two rows; the terror.mdl reload check skips Melee), `tf_npc_selftest.cpp` (literal extension list), `tf_bot_selftest.cpp` (class 9 has no magazine), `tf_trigger_selftest.cpp` (registry row count 24 -> 26 in two places).
- `tf_loadout_selftest.cpp` `TestLoadoutCatalogueCoversRegistry`: Melee is exempt from the catalogue-row demand until P15as.3 adds the Melee row (flagged: the design left this to P15as.3, and the test fails without it).

## Verification and evidence

1. `scripts\build-game.bat x64 test` in the worktree install (`D:\big-projects\hl-p15as1\dist`, never the human's `dist\x64`), `import-dev-assets.bat`, every `tf_*_selftest` green (`evidence/log-selftests.txt`).
2. SP (`tf_breaktest`) and MP (listen server, a paused bot) `tf_test_melee` runs, `TF_LOADOUT_DIR` on a scratch folder, no mouse capture (`evidence/log-func-sp.txt`, `log-func-mp.txt`).
3. 1600x900 screenshots: first person draw (tilt), idle, slash; third person with the knife in the right hand and with the AK-47 (no knife on the body); the HUD slot 3; the ground row (standing view and close side view), compared with a reference (`evidence/*.jpg`).
4. Real build (`scripts\build-game.bat x64`) SP and MP smoke: give, draw, slash at a wall and an NPC, the `TFMELEE` lines, no `Host_Error` (`evidence/real-build-*-smoke.txt`).

Result is a clean x64 test and real build; no lint step exists.

## Result (2026-12-09)

Fork PR https://github.com/redplane/PrimeXT/pull/181 merged, tag `tf-base-180`. Evidence in `evidence/`:
- `log-selftests.txt`: all 23 self-test suites, 5146 checks, 0 failures (test build); `tf_melee_selftest` 82 checks, `TestDropOverride`, `TestMeleeModelsComplete` (the installed `v_knife.mdl` has all 6 sequences; draw and holster tilt the view, idle does not) not skipped.
- `log-func-sp.txt` (71 ok, 0 FAIL) and `log-func-mp.txt` (85 ok, 0 FAIL): `tf_test_melee` on `tf_breaktest` (cfgs `p15as1_func.cfg`, `p15as1_func_sp.cfg`, `p15as1_func_mp.cfg`): 35 damage on an NPC (also on the head line: no headshot bonus) and on a player (a paused bot), hull near-miss (hull=1), out of reach (miss), breakable (5000 hp crate takes 35), wall (no damage), hold gaps 0.400 s (hits) and 0.350 s (misses), queued switch (deferred at 0.33 s into the slash, still the knife at 0.83 s, no new slash with the attack held, the AK-47 after the animation), G with the knife (no box, knife and gun kept), give (replace, throw the droppable dev melee), `game_player_equip` `weapon_knife`, death drop (MP: the gun in a box and no knife box; the droppable dev melee after the gun: 2 boxes; SP: nothing, unchanged), edge cases (air, ladder, underwater, crouched, kill, corpse, floor weapon, strip mid-slash).
- `real-build-sp-smoke.txt`, `real-build-mp-smoke.txt` (cfgs `p15as1_real_sp.cfg`, `p15as1_real_mp.cfg`): the real build (`build-game.bat x64`), `give`, draw, a held attack (slashes 0.35 s apart, no target in front: misses), the queued switch, G with the knife in hand (nothing dropped), the `TFMELEE` lines, no `Host_Error`.
- Screenshots (1280x720 jpeg of the 1600x900 captures; cfgs `p15as1_shots.cfg`, `p15as1_shots_mp.cfg`, `p15as1_ground.cfg`): `fp-draw-tilt-1/2.jpg` (the draw, the view tilted by the camera bone), `fp-idle.jpg`, `fp-slash-hit-npc-*.jpg`, `fp-slash-end.jpg`, `fp-holster-tilt-1/2.jpg`; `tp-bot-knife-front|right-side|left-side|back-ak47-on-back.jpg` (the knife in the right hand, nothing on hip or back), `tp-bot-ak47-back-no-knife.jpg`, `tp-bot-ak47-right-side-no-knife.jpg` (the AK-47 in hand: no knife anywhere on the body); `ground-row-standing-knife-usp-m61.jpg` and `ground-row-close-side-knife.jpg` (the knife lies flat on the floor, centred, at the scale of the reference weapons next to it, the HK USP and the M61).
- Ground row: `tf_dev_groundweapon_start knife save` gave `origin [48.0, 0.9, -40.5]`, `angles [17.1, 112.9, -77.6]`, judged on the screenshots against the USP and the M61 lying beside it (flat on the floor, the same scale); kept as is; `weapon_devmelee.json` is the same row.

Notes for the human:
- **O1** (the slash locks the switch for its whole 1.2 s animation) and **O2** (auto-select weight 4) are the design's assumptions, one constant each (`tf_melee::kSlashSwitchLock`, `tf_melee::kAutoSelectWeight`); a self-test pins both so a change is deliberate.
- The knife shows no ammo panel (no ammo type); the HUD slot 3 (key 3) is `iSlot 2`; the select icon sheet is the CS knife cell (`weapon_knife.txt`).
- `TestLoadoutCatalogueCoversRegistry` exempts Melee until P15as.3 adds the catalogue row (an existing test changed, flagged in the PR).
- Bots: the bot brain rates class 9 (Melee) as 0, so a bot never picks the knife; P15as.4 makes it slash.
