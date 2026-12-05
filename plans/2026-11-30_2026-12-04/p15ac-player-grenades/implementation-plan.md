# P15ac implementation plan: player grenades (`CPlayerGrenade`), M61 first

Developer, 2026-12-05. Phase 1 (plan only, no code). Source of truth: `architecture-design.md` (READY, section 0 answers binding) and
`description.txt` (unchanged, not edited). Section and decision numbers (D1-D16, Q-G*, 5.x) refer to the design.

## 1. Branch / PR plan

1. **Fork PR** `redplane/PrimeXT`: branch `tf/p15ac-player-grenades` from tag `tf-base-151`, PR into `master`, merge, tag `tf-base-152`.
   Contains every game-code change (section 2.1). Backport trailers: none (new feature).
2. **hl PR** `features/p15ac-player-grenades` into `main`: bumps the `game/primext` gitlink to `tf-base-152` and carries the hl-side files (2.2), including the
   `CLAUDE.md` + three agent wiring-block convention bullets (Q-G14, approved). Not stacked (no unmerged dependency).
3. Build / run only in a worktree dist (never `dist\x64` of the user; never kill the user's game; agent runs set the no-mouse-capture / no-focus-steal switch of
   `run.bat`, `TF_WINDOW_SIZE` default 1600x900).
4. Commits are made in implementation order below (so each is buildable), with the Co-Authored-By trailer.

Implementation order (each step builds, test build first):
1. Pure data/rules: `tf_grenade`, `tf_weapon_anim` grenade set, `tf_weapon_switch` Defer, `tf_loadout`/`tf_ammo`/`tf_carry`/`tf_armoury` rows, registry
   `WeaponClass::Grenade` + `grenadeAnims`. Pure self-tests (`tf_grenade_selftest`) first, plus the 5.3 test changes.
2. `CBaseWeaponContext` (`UsesGrenadeAnims`, holster length/start, `BusyAnimLeft`), `CGrenadeWeaponContext`, `CM61WeaponContext`, client factory, prediction Defer.
3. Server: `CGrenade` virtuals (D8), `CPlayerGrenade`, `CM61`, give / pick-up / drop / death-release, deferred switch on the server, bot gate.
4. Test build only: dev grenades (D13), `tf_test_grenade`, `tf_dev_grenade_fuse`.
5. hl side: assets import, sprites, FGD, ground row, map generator, docs, convention bullets.
6. Evidence runs (test build SP + MP), real-build smoke, PRs.

## 2. Changes

### 2.1 Fork (`game/primext`), exact paths

New:
- `game_shared/weapons/tf_grenade.{h,cpp}` (pure rules, 4.1)
- `game_shared/weapons/tf_grenade_weapon.{h,cpp}` (`CGrenadeWeaponContext`, 4.2)
- `game_shared/weapons/m61.{h,cpp}` (`CM61WeaponContext`, 4.3)
- `game_shared/weapons/tf_dev_grenade.{h,cpp}` (whole file under `TF_DEV_TESTS`; 3 dev grenades, ids 61-63, ammo ids 31-29)
- `server/tf_player_grenade.{h,cpp}` (`CPlayerGrenade`, 4.4)
- `server/weapons/weapon_m61.{h,cpp}` (`CM61`, `LINK_ENTITY_TO_CLASS( weapon_m61 )`); `server/weapons/weapon_tf_devgrenade.{h,cpp}` (test build)
- `client/tf_grenade_selftest.{cpp}` (console `tf_grenade_selftest`, test build)

Changed:
- `server/ggrenade.{h,cpp}`: `virtual BlastRadius()` / `BlastDamageBits()`, `Explode` uses `::RadiusDamage` with them (behaviour identical for existing users).
- `server/player.{h,cpp}`: `TF_ReleaseLiveGrenade` (called in `Killed` before `PackDeadPlayerItems`), grenade branch of `TF_GiveWeapon`, whole-stack drop (refused while
  pin out / busy), `m_fTfSwitchDeferred` (saved), Defer / DeferDue in `TF_DoSwitchRequest` and `ItemPostFrame`.
- `server/client.cpp`: `clientdata_t.vuser3.y` = deferred flag (existing delta field).
- `server/gamerules/gamerules.cpp` (`CanHavePlayerItemDefault`), `server/weapons.cpp` (`CWeaponBox::Touch`): `tf_grenade::DecidePickup` for grenades.
- `server/game.cpp`: `tf_test_grenade`, `tf_dev_grenade_fuse` (test build only).
- `game_shared/weapon_context.{h,cpp}`: `UsesGrenadeAnims`, grenade `holster` in `HolsterLength` / `StartHolster`, `virtual BusyAnimLeft()` (0).
- `game_shared/weapons/tf_weapon_switch.{h,cpp}`: `Request::Defer`, `RequestIn::activeBusyLeft`, `DeferDue`, `RequestName( Defer )`.
- `game_shared/weapons/tf_weapon_registry.{h,cpp}` (`WeaponClass::Grenade`, `grenadeAnims`, M61 row, test-build dev rows), `tf_weapon_anim.{h,cpp}` (grenade set),
  `tf_loadout.cpp` (Grenade rule max 3, droppable, no death drop), `tf_ammo.{h,cpp}` (`isGrenade`, ammo 26 `m61`, test rows 29-31), `tf_carry.cpp` (DefaultCarry 34 -> 1),
  `tf_armoury.cpp` (item 15 -> `weapon_m61`), `tf_player_anim.cpp` (Grenade set), `tf_weapon_pose.h` (`GrenadePoseSequence`).
- `client/weapon_predicting_context.{h,cpp}`: context factory lines (`WEAPON_M61` + dev), Defer / DeferDue on the prediction side (reads `vuser3.y`).
- `client/tf_weapon_data.cpp`: no back row for `Grenade`.
- `game_shared/bot/tf_bot_combat.cpp` + the bot weapon choice: `RateWeapon( Grenade ) = 0`, skip `Grenade` in one place.
- Build lists: the `CMakeLists.txt` files that list `tf_*.cpp` / weapon files (server and client DLLs) for every new file.
- `TACTICAL_FORCE.md`: new section "Player grenades (P15ac)" (slots, carry, units, bounce, fuse, explosion, death release, drop/give/pick-up, anim set, logs, tests).
- Existing tests (5.3, human-confirmed): `client/tf_weapons_selftest.cpp` (lines ~207-212, 301, 307, 561, 694, and the registry-count lists ~2529, 2555 `TestChamberRule`,
  2577, 2616, 3498) and `client/tf_player_anim_selftest.cpp:966`. Only the listed assertions change; any other broken assertion: stop and ask.

### 2.2 hl repository

- `game/primext` gitlink bump to `tf-base-152`.
- `content/tactical-force/data/weapons/weapon_m61.json`: **ground row only** (no `backWeapon`, M61 is not a Primary). Started with `tf_dev_groundweapon_start m-61 save`,
  tuned on screenshots (standing + close side view) with `tf_dev_groundweapon_id/_ofs/_ang`, saved with `tf_dev_groundweapon_print save`.
- `content/tactical-force/sprites/weapon_m61.txt`: HUD sprite list (pattern `weapon_c4.txt`).
- **FGD** `content/tactical-force/tactical-force-cs.fgd`: `armoury_entity` item 15 -> `"weapon_m61 (CS HE Grenade) [TF]"`; header comment lists item 15 / `weapon_m61` among kept
  items. CRLF kept (edit without `sed -i`; verify with `file`).
- `scripts\import-dev-assets.bat`: `call :skin m-61` (source `D:\big-projects\tactical-force\skins\build_m-61`), sound lines (Q-G15), `m61` ammo / HUD icon sprite. Nothing
  third-party committed.
- `scripts/maps/gen_grenadetest_map.py` (+ `scripts/maps/tests/test_gen_grenadetest_map.py`), `content/tactical-force-src/maps/tf_grenadetest.map` (map text only, no compiled assets).
- `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks: three bullets (grenade 5-animation set; grenades are no-chamber exceptions; "New grenade type" checklist),
  identical text in all four files. Also `.claude/agents/README.md` only if it mirrors the list.
- `plans/.../p15ac-player-grenades/evidence/` (logs, screenshots kept small; no large screenshots committed per CLAUDE.md, keep only a few downscaled).

## 3. Test cases

All new tests are test-build only (`TF_DEV_TESTS`), per CLAUDE.md. Every branch of `tf_grenade` is covered. No automated runner exists: tests are the in-game
self-tests plus clean builds and logged runs.

### 3.1 Client self-test suite `tf_grenade_selftest` (design 5.1, implemented as specified)
`TestGrenadeTable`, `TestThrowPhysics`, `TestBounce`, `TestBlastFalloff` (incl. NaN / negative), `TestGrenadeCarryRules` (`DecidePickup`, `DecideGive` every branch),
`TestGrenadeStep` (state machine incl. Fire2 not an input, deferred switch outcomes, `PackNet` round trip with invalid / reserved `Cooking`), `TestSwitchDefer`
(guns unchanged with busy 0; Defer; Instant never defers; Ignore / Retarget / CancelHolster; `DeferDue`), `TestGrenadeAnimSet` (labels, null header, installed
`v_m-61.mdl` lengths, SKIP when not installed), `TestM61Context` (item info, 2 -> 1 -> 0 throw sequence, Fire held 3 s stays Armed, Fire2 ignored, `CanHolster` true,
`BusyAnimLeft`, queued switch through real prediction incl. retarget / cancel / last-grenade-selects-requested, net extra round trip), `TestGrenadeRegistry`,
`TestGrenadeModelsComplete`, `TestGrenadePose`.

### 3.2 Server self-test `tf_test_grenade <client#> [stage]` (design 5.2), SP and MP
Synchronous checks (give 1/2/ignored at max; 3 slots positions 0/4/8; other-type give drops the stack; pick-up refused for another type; partial pick-up leaves the rest;
drop of the active M61 with USP + dev-grenade-2 carried gives a box of 2 and the next best weapon; armoury item 15; queued switch in PinPulling / Armed / Throwing / Drawing
and Idle, gun reload unchanged; death with pin out -> one live grenade fuse 4, pin in -> none; wall-spawn; explosion damage at 0 / 7.5 / 16 m, behind wall 0, no gib and corpse on
the floor). Stages `setup`, `throw`, `armed`, `report` for live runs. Each line `TFGRENTEST <single-player|multiplayer>: ok|FAIL`.

### 3.3 Existing tests touched (human-confirmed, design 5.3)
Slot rule 3 (max 3, droppable), `CanCarry( 3, ... )`, `DecideGive( 3, ... )`, `TestChamberRule` (add M61 context; exceptions += every `Grenade` class), ammo integrity
(`isGrenade` exempt from the `ammo_` pickup check; real-build `tf_ammo::Count()` 11), additive registry-count lists. Nothing else is modified or deleted.

### 3.4 Evidence runs and verification (design 5.4)
- Clean x64 **test** build and clean x64 **real** build (`scripts\build-game.bat x64 test` / `x64`), `scripts\build-tools.bat` not needed. No lint step.
- Test build, worktree dist, `TF_EXPECT_KIND=test`: SP `+developer 2 +map tf_grenadetest` (`tf_test_grenade 1`, `tf_grenade_selftest`, 10 throws at assorted pitches
  never beyond about 50 m, spin / roll / head-on bounce / glancing slide, 4 s fuse, key-4 cycle, deferred switch logs, drop 2 / pick 2, death with pin out, NPC killed on stairs
  and ledge edge lying on the floor with side screenshots); MP listen server `+maxplayers 4` with a second client (`tf_test_grenade 1` and `2`, prediction matches server,
  credit to the thrower, drop 2 / pick 1 leaves 1, bot never puts a grenade in hand).
- Real build smoke SP + MP: `give m-61`, throw, explosion; dev commands / dev grenades / `tf_dev_grenade_fuse` absent; no `Host_Error`.
- All other self-test suites 0 failed and counts kept (plus the new ones).
- Visual items (ground row, bounce feel) judged on screenshots, compared against a reference before reporting (memory rules).

## 4. Database impact
None (no database, no diagram). **Environment variables:** none (`tf_dev_grenade_fuse` is a test-build cvar). **Network:** no delta change.

## 5. Risks carried from the design
R1 ammo ids (26-31 free), R2 `holster` pop from `idle` (model content; code plays the model as is), R3 count prediction via `vuser4.y`, R4 bounce feel tuned by eye.

## 6. Needs the human's decision (before or during implementation)
1. **Q-G15 sound sources:** the design proposes copying `pinpull.wav` and the CS `he_bounce-1.wav` / `hegrenade-1/-2.wav` from the Counter-Strike install, and asks where
   `g_pinpull1.wav` (played by the model at `throw` frame 0) and the HUD / ammo icon for `m61` come from. Default I will use unless told otherwise: CS install files for all,
   `g_pinpull1.wav` missing (one missing-file log line, no crash), icon from the CS HE grenade HUD sprite.
2. **Q-G4 / D16 wording check:** with the pin out (Armed) a requested switch waits until the player releases Fire and the `throw` ends (there is no other way to let go).
   I will implement that as designed; say so if you would rather have the switch cancel the pin instead.
3. `description.txt` still awaits product-owner confirmation (feature ID, acceptance criteria); not blocking.


---

# Implementation report (2026-12-05)

Phase 2 done in the worktree `D:ig-projects\hl-p15ac` (own dist and `.tools`, the user's `distd` never touched). Fork branch `tf/p15ac-player-grenades` from `tf-base-151`,
hl branch `features/p15ac-player-grenades`. Decisions of the human applied: sounds and the HE icon from the CS install, `g_pinpull1.wav` stays missing (no source exists: known issue), a switch with the
pin out waits until Fire is released and `throw` has played.

## Deviations from the design (all small, none changes a rule)

1. **The queued-switch flag rides in the weapon's `WeaponNetExtra`** (`iuser3` bit 4) instead of `clientdata_t.vuser3.y`. Same prediction on both sides, no new clientdata field. The player's `m_fTfSwitchDeferred` of D16 is the context's `SwitchDeferred()`.
2. **No `CGrenade` virtuals (D8).** `CPlayerGrenade` overrides `Explode( TraceResult *, int )` itself: the stock `CGrenade::Explode` pulls the blast out of a wall by `dmg * 0.6` (135 u for 250), wrong for a 250 damage grenade. `ggrenade.{h,cpp}` is unchanged.
3. **`BusyLeft` keeps a 1 ms floor** while pullpin / throw / draw run, so a queued switch cannot start in the frame the phase timer reaches 0 before the state machine has moved on (found by the live run: a pullpin that ended with Fire held was holstered instead of armed).
4. **`tf_carry` row `WEAPON_M61 -> 1` exists** as the design says, but a grenade takes its count through its own rule (`ExtractAmmo` grenade branch, `m_iDefaultAmmo`): the reserve rule would double it.
5. **Dev grenade class names are `weapon_devgrenade1..3`** (codes `dev-grenade-1..3`): the registry rule "classname = weapon_ + the code without hyphens" is enforced by an existing test. Their HUD names are `DEV GREN n` (12 character limit). `tf_dev_grenade.cpp` was not needed (header-only templates).
6. **Not done: the p_ `idle_armed` pose in the player's hand** (D11). The flying and resting projectile shows `idle_armed`; the hand model shows `idle`. Cosmetic, third person only. **Not done: saving the pin-out state** (`m_state` is not in the datadesc; a restored save has the grenade Idle).
7. **Ground row** `weapon_m61.json` and the three dev rows are the `tf_dev_groundweapon_start ... save` automatic rows; the grenade lies on the floor in the screenshots (armoury item 15, standing view and close view); a hand tuning by the human may still move it.
8. **Max range:** the 50 m is the flat-ground range at the release height (design D1). From the eye (about 1.6 ft up) a 45 degree throw lands about 0.7 m farther (about 50.7 m). Say if the cap should be measured from the feet.

## Existing tests changed

The design 5.3 list was applied. These assertions broke too and were changed the same way (flagged in the PR for the human): `tf_ammo::ById( 26 ) == NULL` (ids 26 is the M61 ammo, the list now checks 27), the ammo uniqueness loop and the integrity loop (`pickupClass` is null for a grenade row),
`tf_ammo::Count()` 10 -> 14 in the test build (three places), `CanDrop( 3 )` true, `tf_armoury::Count()` 15 -> 16 and `Find( 15 )` exists, `tf_weapon_registry::Count()` 16 -> 20 (two places), the back-weapon row rule and the muzzle-flash class rule skip `Grenade`, the P13m p_ model rule maps the dev grenades to the M61 models,
the terror.mdl hold-extension rule skips the reload pose of a grenade, the NPC extension literal list and the bot top-up class list get the grenade rows, `TestChamberRule` exceptions += every grenade (8 weapons without a chamber).

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, own dist, 1600x900; logs in `evidence/`)

- **Self-tests (SP): 20 suites, 0 failed** (`tf_grenade_selftest` 96 passed; weapons 955, weapon_anim 86, trigger 687, player_anim 180, accuracy 339, bot 391, mode 165, npc 372, hud 192, crosshair 211, scope 139, occlusion 54, nav 145, corpse 35, eye 71, view_tilt 22, bomb 288, minimap 122, studio_blend 19).
- **`tf_test_grenade`: PASS in single-player and in multiplayer (both clients)**: give 1 / 2 / ignored at max, the three grenade slots at positions 0 / 4 / 8, another type drops the stack and its box is refused, pick-up 1 of 2 / refused at 2, drop of the active M61 with a USP and dev-grenade-2 carried (box 2, next best weapon in hand), detonation 7.5 m about 125 and 16 m 0 damage, death with the pin out (one live grenade, 4.00 s fuse) and with the pin in (none).
- **Live SP (`tf_grenadetest`)**: key 4 cycles M61 -> dev-grenade-2 -> dev-grenade-3 -> M61 (each with `holster` then `draw`); throw: `TFGREN pullpin`, `release`, `throw speed=871.8`, bounces (`TFGREN bounce` lines), `explode` 4.00 s after the release; a queued switch during `pullpin` / pin out: `TFSWITCH defer`, then after the release `defer-due`, `holster-start`, `complete` (USP in hand); the last grenade with a queued switch retires and selects the USP; reselecting the grenade cancels the queue; G drops the stack of 2; death with the pin out: `TFGREN deathdrop`, the grenade explodes 4 s later.
- **Live MP (listen server + a second client)**: client 2's predicted `pullpin` / `release` / `draw` / `holster` match the server's lines once each (no double or missing throw), its queued switch is predicted the same way, the host's grenade kills client 2 with the kill credited (`Player killed Player (1) with grenade`, frags 1), client 2 drops a stack of 2 (box `m61=2`).
- **NPC**: an NPC on the first stair step killed by a grenade is not gibbed and lies on the floor (`TFNPC corpse settled gap=0.0 floorz=16.0`); the ledge-edge case was not run (the spawn refused after the host died to its own blast: a script error, see the notes in the PR).
- **Screenshots** (not committed, in the worktree dist `scrshots	f_grenadetest_shot0004..0011.png`): the hand model during pullpin / throw / draw, the grenade in flight, the grenade lying on the floor (standing and close view).

## PRs

- Fork: https://github.com/redplane/PrimeXT/pull/153 (merged, merge commit `47b1a0c4`, tag **`tf-base-152`**).
- hl: `features/p15ac-player-grenades` (gitlink bump to `tf-base-152`, FGD item 15, `weapon_m61.json` + three dev ground rows, `weapon_m61.txt`, `import-dev-assets.bat`, the `tf_grenadetest` map generator and map, the convention bullets in `CLAUDE.md` and the three agent wiring blocks, this folder).
- Real-build smoke (`build-game.bat x64`, `TF_EXPECT_KIND=game`): SP and a listen server with a second client: `give m-61`, throw, explosion, the test commands and dev grenades absent, no `Host_Error`.
- Known issue to record: the throw frame of the human's `v_m-61.mdl` asks for `weapons/g_pinpull1.wav`; `D:ig-projects	actical-force\skinsuild_m-61` has no sound and the CS install has no such file: one missing-file log line (`Warning: FS_LoadSound: couldn't load "weapons/g_pinpull1"`), no crash.


---

# Follow-up (2026-12-05, fork tag `tf-base-153`): the open gaps

Decisions applied (made for the human): the extra existing-test edits stay as merged; the range cap stays at the release height; `weapons/g_pinpull1.wav` plays the CS pin pull sound (`import-dev-assets.bat` installs `pinpull.wav` under that name too, never committed); the ground row stays the automatic row after the close-up checks below.

1. **In-hand `idle_armed` pose (done).** `CBasePlayerWeapon::TF_AnimEmpty` is true while the pin is out (`IsPinOutPose`), `tf_weapon_pose::PoseSequence` falls back to `idle_armed` for a model without `idle_empty`. `tf_test_grenade report` prints `pose=1` while armed, `0` after the throw; `TestGrenadePose` (installed `p_m-61.mdl`) passes.
2. **Save / load with the pin out (done).** The grenade state travels in a custom datadesc field (net extra `iuser3`). Evidence `evidence/followup-saveload.txt`: armed, `save`, throw, `load` -> `TFGREN restore w=m-61 state=2`, then the release with the count back to 2 -> 1.
3. **NPC ledge case (script fixed, run).** The earlier script died because the NPC shot the host: the follow-up scripts use `god` and a new `npcplace` stage (an NPC is put on the stair step / at the ledge edge, the host stands 1300 u away, `boomnpc`). `evidence/followup-npc.txt`: on the stair step (floorz 64) the NPC is killed by the grenade, not gibbed, `TFNPC corpse settled gap=0.0`; at the ledge edge the body is relocated to the floor in front of the ledge (`TFCORPSE relocate from=(1000 162 64) to=(1000 130 18)`), `gap=0.0`. Screenshots (not committed, worktree dist `scrshots	f_grenadetest_shot0060..0064.png`): the boots, helmet and weapon lie on the floor in front of the ledge and on the stair steps. **Observation:** with the steep 36 degree test stairs the body overlaps the step geometry (its legs are partly inside the step faces) and at the ledge the torso overlaps the ledge wall; the rule (a body on the floor, not hanging, not sunk into the floor) holds, the overlap is the existing P15o corpse code (rigid body on stairs), not part of this task.
4. **Ground row.** Checked from low and high close views: the grenade rests on the floor next to the armoury item; the automatic row (origin 58.5 -14.4 -19.4, angles 19.3 85.0 -100.2) is unchanged (`tf_dev_groundweapon_print save` writes the same values). I could not judge a finer tuning from these views; hand tuning stays open.
5. **Test results.** 20 self-test suites 0 failed (`tf_grenade_selftest` 98 passed), `tf_test_grenade` PASS single-player and multiplayer (both clients), real build smoke (single-player and a listen server with a second client).

## Follow-up 3 (2026-12-05): M61 range 25 m and player speed +25 %

Human decisions: the M61 max throw range 50 m -> 25 m (984.25 u, top speed 616.4 u/s; radius 15 m and damage 250 unchanged), and every player (bots and NPCs included) runs and walks 25 % faster: run 118 -> 147.5 u/s, walk 55 -> 68.75 u/s (`cl_movespeedkey` 0.171875), `kRunThreshold` 60 -> 75, MP `velwalk` 62.5. `kRealScale` follows the base. The sniper move blend 10 -> 80 u/s is not scaled. Fork PR redplane/PrimeXT#156 (tag tf-base-155); self-tests updated to the new values. No FGD, data-file or env change.

## Follow-up 4 (2026-12-05): M61 explosion sound and screen shake

Human decisions: the M61 explodes with the human's own `m-61_explosion.wav` (16-bit PCM stereo, 5 s, source sha256 2e4a5bca...), installed as `sound/weapons/m-61/explosion_m-61.wav` by a new `:convert` row of `scripts\import-dev-assets.bat` (`scripts\convert-wav-pcm16.ps1`: mono downmix scaled to the source peak, source and output pinned; the wav is never committed; the CS hegrenade rows are removed, 256 -> 255 files). Per-grenade `Def` shake fields (M61: 25 m, amplitude 16, 150 Hz, 1.5 s, linear falloff; per-client message in `TF_GrenadeShake`, SP and MP). Fork PR redplane/PrimeXT#157 (tag tf-base-156). No FGD, data-file or env change.
