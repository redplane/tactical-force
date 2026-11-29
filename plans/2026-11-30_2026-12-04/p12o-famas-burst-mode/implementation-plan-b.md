# P12o-B implementation plan: FAMAS G2 (weapon, 5.56 NATO, Rifle accuracy kind, armoury item 20)

Status: **IMPLEMENTED** (plan approved by the human 2026-11-29; amendments in section 10, marked human-approved).
Spec: `architecture-design.md` in this folder ("D§"). The human approved the design, every recommended default of OQ-2 to OQ-12
(burst damage 34 on all 3 rounds, 5.56 NATO MaxCarry 180 / DefaultCarry 90, weapon id 17, no `weapon_famas` alias, Semi values of
OQ-11, `ATTN_IDLE` switch sound) and the self-test changes of D§8.1 rows 4-9. No `description.txt` exists by the human's choice.
Read for this plan: `implementation-plan-a.md` section 10, `evidence/README.md`, the fork at `tf-base-38` (`tf_accuracy.{h,cpp}`,
`crosshair_math`, `hud_crosshair`, `weapon_predicting_context.cpp`, registry/ammo/armoury/carry rows), `scripts/import-dev-assets.bat`.

## 1. Branch / PR plan

| Repo | Branch | Base | PR target | After merge |
|---|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p12o-b-famas-g2` | tag `tf-base-38` (P12o-A, fork PR #38, a1dce53; it is the latest tag) | `master` | tag **`tf-base-39`** (checked free at start: tags are `...tf-base-37`, `tf-base-38`; I re-check with `git ls-remote --tags origin` right before tagging; if taken I stop and report, never move or delete a tag) |
| `redplane/tactical-force` (`hl`) | `features/p12o-b-famas-g2` | `main` (A's hl PR #49 is merged) | `main` | none |

The design said B tags `tf-base-38`; A took `tf-base-38`, so B is `tf-base-39`. Order: branch -> implement, self-tests, smoke
runs -> fork PR -> merge (merge commit, I may merge once tests pass) -> tag -> hl PR bumping the gitlink -> merge. Not stacked. No
`Backport-of` trailers. Attribution lines per the session reminder. Nothing is deleted.

## 2. Carried forward from A (section 10 of the A plan and the A evidence)

- **Idle rule**: the "player next attack elapsed" test compares the countdown with 0 (not the absolute time base). B uses the A
  base context unchanged; nothing in B re-implements it.
- **Bind migration** runs on the first `CHud::Redraw`; B does not touch binds.
- **`tf_dev_firemode`** (dev cvar 1/2/4) exists; B uses it only for indicator crops; real modes come from the FAMAS.
- **`import-dev-assets.bat` keeps CRLF** line endings. I edit it with a CRLF-preserving method (Edit tool then verify with `file`
  that it still reports "CRLF line terminators", and `git diff --stat` shows only the added lines, not a whole-file rewrite).
- **HUD amendments** (horizontal bullets, length = 0.5 x ammo panel height, side by side in one row) are A code; B does not
  change `hud_panels*`. B only produces the missing indicator crops (AWP, M3, Colt) and the real 1/2/3 bullet views with the FAMAS.
- A's `TFTrigger` message, `TFBURST`/`TFTRIGGER`/`TFSOUND firemode` logs and `StartBurst`/`FireBurstRound` hooks are reused as is.
- `Profile::rifle` is appended **after** P12n's `Profile::crosshair` (the current last member), so every existing initializer
  (which stops at `settle` / `crosshair` or earlier) stays valid.

## 3. Changes (paths relative to `game/primext/` unless noted)

New files in the fork:
1. `game_shared/weapons/famas_g2.h` / `.cpp` (D§5.3): `WEAPON_FAMASG2 17`, the `FAMASG2_*` constants with `[RGD]` citations (each
   re-checked against ReGameDLL `1f16a7f2` when writing the comment), `FAMASG2_TRIGGER_MODES` with `static_assert( IsValidDef )`,
   sequence enum (IDLE, RELOAD, DRAW, SHOOT1..3), `CFamasG2WeaponContext` (`iItemSlot` 1, `GetItemInfo`, `Deploy`, `PrimaryAttack`,
   empty `SecondaryAttack`, `FireBurstRound`, `Reload`, `WeaponIdle`, `FallbackShootAnimLength`, `EmptySound`, `GetSpeedPenalty`,
   `m_iKickDirection`, `m_usFireFamasG2`), `AssignedWeaponID` specialisation, kick parameter tables `famasg2::kKick{Move,Air,Duck,Stand}`.
   `PrimaryAttack`: dry click as the AWP (one per press, latched, +0.2 s); `ConsumeShotSpread( ModeForTrigger(...) )`; kBurst calls
   `StartBurst()` last; the bullet type is `BULLET_PLAYER_556NATO_BURST` in Burst, `BULLET_PLAYER_556NATO` otherwise.
2. `server/weapons/weapon_famasg2.h` / `.cpp` (M3 pattern: `Spawn`, `Precache` with v/p/w models, shell, fire and dryfire sounds and the
   three baked reload sounds under `weapons/famas_*.wav`). Globbed by CMake (checked).
3. `server/entities/ammo_556nato.h` / `.cpp` (copy of `ammo_338mag`; `ammo_556nato`, 30 rounds).
4. `client/events/famasg2_fire_event.h` / `.cpp` (D§5.9, pattern of `hkusp_fire_event`): local `EV_WeaponAnimation( iparam1, 2 )`, shell
   `TF_AMMO_SHELL( "556nato" )`, tracer via `GameEventUtils::FireBullet`, fire sound on `CHAN_WEAPON` with pitch 94 + rand(0,15).
5. Client self-test additions (section 6) go into existing selftest files; no new selftest file (so no CMake list change; the
   `client/CMakeLists.txt` explicit list is re-checked, `events/` and `server/weapons|entities` are globbed).

Changed files in the fork:

| File | Change |
|---|---|
| `game_shared/item_info.h` | append `BULLET_PLAYER_556NATO`, `BULLET_PLAYER_556NATO_BURST` after `BULLET_PLAYER_12GAUGE` (older values keep their numbers) |
| `game_shared/weapons/tf_ballistics.cpp` | two rows `{ 556NATO, 30, 0.96, 8192, "FAMAS 5.56" }`, `{ BURST, 34, 0.96, 8192, "FAMAS 5.56 burst" }` with [RGD] citations |
| `game_shared/weapons/tf_ammo.cpp` | row `{ 20, "556nato", "5.56 NATO", 180, "ammo_556nato", 30, TF_AMMO_MODEL, "items/9mmclip1.wav", TF_AMMO_SPRITE, "556Nato" }` |
| `game_shared/weapons/tf_carry.cpp` | `{ WEAPON_FAMASG2, FAMASG2_DEFAULT_CARRY }` (90) |
| `game_shared/weapons/tf_weapon_registry.cpp` | row `{ FAMASG2_CODE, "weapon_famasg2", WEAPON_FAMASG2, "FAMAS G2", FAMASG2_TRIGGER_MODES }` (and the include) |
| `game_shared/weapons/tf_armoury.cpp` / `.h` | new last row `{ 20, "weapon_famasg2", TF_WEAPON_MODEL( FAMASG2_CODE, "w" ), "FAMAS" }`; header comment item list |
| `game_shared/weapons/tf_accuracy.h` / `.cpp` | `ProfileKind::Rifle`, `RifleParams`, `Profile::rifle` (appended AFTER `crosshair`), `ModeForTrigger`, Rifle branches of `NextAccuracy`, `NextSpread`, `ConsumeShot`, `ResetState`, profile `kFamasG2`, registry row `{ WEAPON_FAMASG2, &kFamasG2 }`; file header comment (how to add a weapon) gains the Rifle kind. The crosshair setting of `kFamasG2` is left zero-filled = `CrosshairGap::Spread` (design: Spread is the default for every weapon but the M3; the design gives the FAMAS no other setting; `Range` is only allowed for Fixed kinds) |
| `game_shared/weapons/tf_recoil.h` / `.cpp` | `CsKickParams`, `CsKickBack` (pure) |
| `server/entities/armoury_entity.cpp` | header comment "20 -> weapon_famasg2" (the item resolves through the table; a take uses P12m rules unchanged) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_famasg2" )`, `UTIL_PrecacheOther( "ammo_556nato" )` |
| `server/client.cpp` `GetWeaponData` | `iuser3` for `WEAPON_FAMASG2` (kick direction), else-if chain beside the M3 |
| `client/weapon_predicting_context.cpp` / `.h` | factory case, `iuser3` read/write, `LocalAccuracySample::triggerMode` filled from the context |
| `client/crosshair_math.h` (sample struct) and `weapon_predicting_context.cpp` `LocalNextSpread` | `LocalNextSpread` uses `ModeForTrigger( profile, triggerMode )` for Rifle profiles, today's `tf_scope::AccuracyMode` for the other four (unchanged). Re-read at `tf-base-38` first (P12n changed the crosshair path); if the P12n gap model forces a different insertion point I adapt to it and report it in the PR |
| `client/events/game_event_manager.cpp` / `.h` | register `CFamasG2FireEvent` |
| `TACTICAL_FORCE.md` | FAMAS G2 section (modes, per-mode table, damage, kick, 5.56 NATO, armoury item 20, asset names) |

`hl` repo (`features/p12o-b-famas-g2`):
- gitlink `game/primext` -> `tf-base-39`;
- `content/tactical-force/events/famasg2.sc` (modelled on `hkusp.sc`);
- `content/tactical-force/sprites/weapon_famasg2.txt` (weapon `weapons/famas-g2/select_famas-g2 0 90 170 45`, weapon_s `.../select-active_famas-g2`, ammo
  `ammo/556nato/hud_556nato 0 96 24 24`, crosshair/autoaim as `weapon_awp.txt`; ammo crop checked by eye on the HUD as P11o did);
- `scripts/import-dev-assets.bat` (CRLF kept): FAMAS block of 14 files (D§7.3), all-or-nothing with `:check` first as the M3, new env var
  `TF_FAMAS_ADDON_DIR` (default `%USERPROFILE%\Downloads\famasrel`), header comment and the exit-code total 68 -> **82**
  (68 + 3 models + fire sound + 3 baked reload sounds + dryfire + 2 select sprites + ammo sprite + shell + 2 ammo boxes = 82);
- `content/tactical-force-src/maps/tf_armourytest.map` and `scripts/maps/gen_armourytest_map.py` (built with
  `scripts\build-maps.bat tf_armourytest`, reusing `scripts/maps/mapgen.py` as `gen_lighttest_map.py` does; I read both generators and
  `mapgen.py` first; one lit room, 1 `info_player_start`, 2 `info_player_deathmatch`, five `armoury_entity` (items 20, 20, 10, 11, 25),
  every entity `count` 1; the existing generator tests under `scripts/maps/tests` are run, and one test for the new generator is added
  if that folder has the pattern). If the mapgen cannot place point entities I stop and report (fallback `tf_dev_armoury 20`);
- `README.md` (FAMAS paragraph, the three modes and T, armoury item 20, `TF_FAMAS_ADDON_DIR` in the Environment Variables table);
- `evidence/` for B; this plan.

Never committed: the FAMAS models, sounds, `Credits.txt`, any CS sprite, shell or ammo model; nothing under `dist/`.

### 3.1 Assets (untrusted, read only)

- `C:\Users\Techbank Software\Downloads\famasrel` is read only by the import script: it is hash-checked first (pinned SHA-256 values
  from D§2.1) and only then copied to `dist\x64\tactical-force\`; nothing in it is executed or opened by an interpreter from there; the
  script never writes to the source folder. A renamed or different file makes the FAMAS block skip (exit 6/7), not partially install.
- Pinned hashes and destination names: D§2.1 / D§7.3 (copied in full into the script). The CS rows (dryfire, `640hud17/18/7`,
  `rshell.mdl`, `w_9mmarclip*.mdl`) take the hashes listed in D§7.3, which I re-compute from the sources before pinning (the design
  gave truncated hashes for them; if a source hash cannot be confirmed I stop and ask).
- `v_` attachments (0 muzzle, 1 shell) and 6 sequences were verified in the design; E-B6 confirms by eye.
- `Credits.txt` is not copied; the credits (The Spork, Millenia, Ghost Ops/Strykerwolf, Vunsunta, The End) go into `TACTICAL_FORCE.md` and
  `README.md` third-party notes as text only, as for the other weapons.

## 4. Database impact, environment variables

- Database / DB diagram: none. No saved-game field is added (the P12i mode field already carries the FAMAS mode; `iuser3` is runtime).
- New variable (README Environment Variables table, no secret): `TF_FAMAS_ADDON_DIR`, import-script env, optional, default
  `%USERPROFILE%\Downloads\famasrel`, example the same. No new cvars. `tf_binds_version` and `TF_FIREMODE_SOUND_DIR` are A's.

## 5. Existing tests touched (all approved with the design, D§8.1 rows 4-9)

| # | File (line at `tf-base-38`, re-located) | Change |
|---|---|---|
| 4 | `client/tf_trigger_selftest.cpp` `TestModeTable` | `Count() == 5`; the `semiOk` loop over the four Semi weapons by id; the FAMAS row asserted separately |
| 5 | `client/tf_accuracy_selftest.cpp` `TestGetProfile` | add `WEAPON_FAMASG2` to the ids that have a profile (message too) |
| 6 | `client/tf_weapons_selftest.cpp` ~492 | `tf_ammo::Count() == 5` |
| 7 | `client/tf_weapons_selftest.cpp` `TestArmoury` ~1107 | `Count() == 5 && At( 3 ).item == 29 && At( 4 ).item == 20` |
| 8 | `client/tf_weapons_selftest.cpp` ~724-738 world-model guard | add the `FAMASG2_CODE` branch |
| 9 | `TestDefaultCarry` loop | no edit expected (loops over every registry row) |

Also inspected and not to be changed: `client/crosshair_selftest.cpp:309` `TestFiringKeepsCrosshair` iterates a fixed list of four weapons; it stays as is
and the FAMAS gets its own new case (section 6). If I find any other existing assertion that must change (for example a registry
`Count()` elsewhere or a `GetProfile` loop), I stop and ask. No test is edited to make code pass; nothing is deleted.

## 6. Test cases (client self-test suites; no automated suite beyond `TF_DEV_TESTS` commands, as in A; branch coverage reasoned, not measured)

### 6.1 `client/tf_weapons_selftest.cpp` `TestFamasG2` (new)
- Constants: `WEAPON_FAMASG2 == 17`, clip 25, give 25, carry 90, weight 75, cycle 0.0825, reload 3.3, deploy 0.75, dry 0.2, speed penalty 10,
  chamber false, ejects true, sequence enum 0..5 order, `FAMASG2_SHOOT_ANIM_TIME == 1.0`.
- Registry row: code, classname, id, hudName, modes mask 7, default Full-Auto, burst `{ 3, .05, .10, .55 }`, `IsValidDef` true;
  `Resolve( "famas-g2" )` and `Resolve( "weapon_famasg2" )` return the row; `Resolve( "famas" )` and `Resolve( "weapon_famas" )` are nullptr (no alias);
  id 17 unique and in [16, 32).
- Ammo: `ByName( "556nato" )` id 20, carry 180, pick-up 30, class `ammo_556nato`; no id/name collision with the four existing rows;
  `DefaultCarryFor( 17 ) == 90 <= 180`; `ForNewWeapon( 25, 90, 0, 180 )` = {25, 90}, with 150 held = {25, 30} (cap).
- Bullets: `DamageAtDistance` 556nato 0/500/1000/2000/3000 -> 30/28/27/25/23; burst row 34 at 0, 32 at 500, 31/28/26 at 1000/2000/3000; head x4; the older
  `Bullet` enum values unchanged.
- Armoury: `Find( 20 )` -> `weapon_famasg2`, w_ model path `models/weapons/famas-g2/w_famas-g2.mdl`, `At( 4 )`; `Decide` for item 20: free primary slot ->
  `TakeWeapon`, FAMAS held -> `TakeAmmo`, reserve at 180 -> `RefuseAtCap`, another primary held -> `RefuseSlotFull`; quantity 1 ignoring `count`.
- World-model guard branch for the FAMAS (row 8); asset-name macros expand to the import-script destinations (`TF_WEAPON_MODEL`, fire sound, dryfire).

### 6.2 `client/tf_accuracy_selftest.cpp`
- `TestRifleKind`: `NextAccuracy` k=0 -> 0.2, 1 -> 0.30465, 2 -> 0.33721, 5 -> 0.88140, 6 -> 1.0 (cap); standing Primary spread at k=0 -> 0.004, Secondary -> 0.014; air Primary k=1
  -> 0.030 + 0.3 x 0.30465; `ModeForTrigger`: Full-Auto -> Secondary, Semi and Burst -> Primary, a non-Rifle profile -> Primary for every mode; decay (10 shots, age 0.4 + 3 x 0.0225 -> k = 7);
  `ConsumeShot` increments to the cap 15 and returns the spread of the pre-shot state; `ResetState` rested (shots 0, age cap); existing kinds unchanged (spot values of the USP, AWP, M3 and Colt rows re-asserted).
- `TestGetProfile` (row 5): 17 has a profile, kind Rifle, `csName "FAMAS"`; crosshair member is Spread (zero-filled); all other kinds' `crosshair` unchanged.
- `TestCsKickBack`: shots 1 -> front = upBase; shots 4 standing -> 4 x 0.25 + 0.625; clamps at `-upMax` and `+-latMax`; direction flips exactly when `unitRandom x ( dirChange + 1 ) < 1`
  (dirChange 8); the four tiers (move, air, duck, stand) selected as CS does; same inputs -> same outputs (prediction).

### 6.3 `client/crosshair_selftest.cpp` (new cases only)
- FAMAS sample, Full-Auto vs Semi at rest: Full-Auto radius larger (spread 0.014 vs 0.004); Burst equals Semi (Primary).
- Three `shotCounter` increments within 0.15 s with unchanged accuracy -> three `DetectShot` hits (burst response); a mode change changes the size at once.
- FAMAS crosshair uses the Spread gap model (no `Range`); the four existing weapons' paths unchanged (their existing cases still pass).

### 6.4 `client/tf_trigger_selftest.cpp`
- `TestModeTable` (row 4) as in section 5.
- `TestBurstWeapons`: every registry row whose mask has `kBurst` overrides `FireBurstRound` (a constructed context fires one round with clip - 1); the FAMAS context defaults to Full-Auto;
  `SetTriggerMode` accepts 1, 2 and 4 and refuses 0, 3, 8; `FallbackShootAnimLength` of SHOOT1..3 = 1.0, of RELOAD/DRAW/IDLE per the base default; the three transitions Full-Auto -> Burst -> Semi -> Full-Auto on the real FAMAS context;
  burst of 3 on the FAMAS context with the 100 fps loop (rounds at 0 / 0.05 / 0.15, latch, 0.55 s cycle, clip 2 ends silently); Semi: one round per pull at 0.0825 s; Full-Auto: held rounds >= 0.0825 apart.
- The installed `v_famas-g2.mdl` shoot sequences within 1 ms of the fallback (P12i `TestShootAnimLength` pattern); a missing model is a FAIL "run scripts\import-dev-assets.bat".

Branches covered: every new `Profile` kind branch, each `ModeForTrigger` result, each armoury `Decide` outcome, empty-clip dry click, burst clip 0/1/2/3, each mode of `PrimaryAttack`.
Not unit-testable (smoke runs only): the real WAV/MDL assets, shell origin, muzzle, `GetWeaponData`/`iuser3` packing, `cl_lw 0` behaviour, the map generator output being loaded by the engine.

## 7. Verification and evidence (`evidence/`, logs from `developer 2`; full screenshots in the git-ignored `.tools/p12o/`; committed crops <= 150 KB; every screenshot looked at and described, otherwise "NOT verified")

The engine writes only **3 screenshots per run**, so every screenshot set below is a separate run (cfg with `wait` aliases, as A).
Setup as A: dev build, `developer 2`, `sv_cheats 1`, `host_framerate 0.01`, `fy_dust_c11` unless stated, plus `TF_DEV_TESTS` suites.

| ID | Run | Pass condition |
|---|---|---|
| E-B0 | clean x64 release and dev builds (`scripts\build-game.bat`); all suites (`tf_trigger`, `tf_weapons`, `tf_accuracy`, `tf_scope`, `tf_crosshair`, `tf_hud`, `tf_minimap`) | 0 failed; counts versus A (323/167/60/168/48/138/206) only increase |
| E-B1 | `scripts\import-dev-assets.bat`; then with `TF_FAMAS_ADDON_DIR` pointing at a copy with one file renamed | `82 of 82 files copied`; the second run installs no FAMAS file (block skipped); CRLF still intact |
| E-B2 | `give famas-g2`; HUD (screenshot run 1) | `25 / 90`, indicator 2 bullets (Full-Auto), name `FAMAS G2`, slot 1 position 3 icons |
| E-B3 | cycle: T x3 idle, screenshots after each (**run 1: Full-Auto/Burst/Semi** 3 shots, **run 2: Full-Auto again + switch-refusal view** 3 shots) | Full-Auto -> Burst -> Semi -> Full-Auto; `TFTRIGGER switch` both sides; indicator 2 -> 3 -> 1 -> 2; `TFSOUND firemode` each switch |
| E-B3b | idle-only refusals on the FAMAS: T during deploy, reload, Fire held, mid-burst (+0.02 s), 0.1 s after a Semi shot, during the shoot animation | `reason=deploy / reload / fire-held / burst / cycle / animation`, silent, mode unchanged; client and server lines agree |
| E-B4 | each mode: Fire held 1 s, then 10 clicks | Full-Auto >= 0.0825 apart; Semi one shot per click and none on hold; Burst 3 rounds at 0 / 0.05 / 0.15 +-0.01 per pull, bursts >= 0.55 apart, **3 `TFANIM shoot` lines and 3 `TFSOUND` lines per burst**, trigger release does not stop the burst and holding fires one burst only |
| E-B5 | burst edge cases: clip 2; key 2 at +0.07; `kill` at +0.07; G at +0.07; R at +0.02; T at +0.02 | `TFBURST end reason=empty` with no dry click; `reason=holster` with no 3rd round (also after switching back); `TFRELOADQ queued` then reload only after the last round's animation; `switch-refused reason=burst` |
| E-B6 | screenshots: muzzle flash at the barrel tip (attachment 0), shell leaving the port (attachment 1), `p_` tracer seen from client B | as described; shell offsets in the event adjusted by eye until the shell starts at the port; otherwise NOT verified |
| E-B7 | spread: `tf_spread_log 1`: 5 standing Full-Auto, 5 Semi, 1 burst | first-shot spreads 0.014 / 0.004; burst rounds 2-3 equal round 1 |
| E-B8 | crosshair: Full-Auto hold and Burst pull | grows under Full-Auto; flat but three shot responses in Burst; Semi vs Full-Auto rest size differs |
| E-B9 | damage in MP at ~500 u on a second player via the hit log | 28 body (Full-Auto, Semi), 32 (Burst) |
| E-B10 | persistence: set Burst, switch to the USP and back; G and pick up; SP `save` / `load`; MP: A sets Semi, drops, B picks up; then `give famas-g2` and an armoury FAMAS | Burst kept (switch, drop and pick-up, load); B sees 1 bullet and fires Semi; new entities start in Full-Auto |
| E-B11 | `tf_armourytest` in SP: spawn log; walk over item 20 with the primary slot free (quantity 1); the second item 20; reserve at 180; the AWP item 10 with the FAMAS held | `TF armoury: kept 5 of 5`; `take-weapon` 25 / 90, no auto-switch while holding the USP; `take-ammo` 90 -> 180; then `refuse-at-cap`; `refuse-slot-full` |
| E-B12 | same on `fy_dust_c11` with `tf_dev_armoury 20` | as E-B11 (fallback evidence) |
| E-B13 | **listen server** `scripts\run.bat x64 +map tf_armourytest +maxplayers 4` with client B, **`cl_lw 1`**: B takes the armoury FAMAS, cycles modes, fires every mode, edge cases (switch, death) | the same `TFTRIGGER`, `TFBURST`, `TFRELOADQ` sequence on `side=client` and host `side=server`; zero `TFANIMSYNC`; host hears B's switch and 3 burst sounds; no `Host_Error` |
| E-B14 | B with **`cl_lw 0`**: one switch and one burst | server lines only; B's indicator follows `TFTrigger`; B hears its own switch and burst sounds |
| E-B15 | indicator crops with the other weapons A missed: **AWP, M3, Colt** (1 bullet each) and the FAMAS 1 / 2 / 3 bullets; at 1280x720 and 1920x1080 (each weapon/resolution set a separate run of <= 3 screenshots, about 6 runs); a pick-up during one run | bullets horizontal, one row, right aligned above the ammo box, red when empty, pick-up history above the strip; crops of the bottom-right area in `evidence/` |
| E-B16 | release build `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights` and `smoke-map.bat tf_armourytest 60` | no `Host_Error`; `logcheck` passes |

Audibility of sounds cannot be heard by me: the log lines (`TFSOUND ...`) and absence of missing/truncated-file lines are the evidence; "heard by ear" stays NOT verified unless the human confirms.

## 8. Risks and notes

- The CS hashes for the dryfire, sprites, shell and ammo-box rows were truncated in the design; I recompute them from the sources and pin the full values (stop and ask on any mismatch).
- Item 20 is a ReGameDLL extension, so only `tf_armourytest` and ReGameDLL-era maps contain it (R-B7).
- Model `iuser3` is shared per weapon with the AWP/M3 usage; the FAMAS uses its own `WEAPON_FAMASG2` branch only.
- A wrong shell origin is only tunable by eye (R-B6): I iterate on the screenshot, within the 3-shots-per-run limit.
- Fork code edited in a tree with an older P12n history: I re-read `tf_accuracy`, `crosshair_math`, `hud_crosshair` at `tf-base-38` before editing and report any divergence from D§5.4.

## 9. Questions for the human

1. Tag: the design said `tf-base-38` for B; A took it, so B tags **`tf-base-39`**. OK?
2. The FAMAS crosshair gap model is left at the zero-filled default (Spread). The design offers no alternative for a Rifle; confirm.
3. `weapon_famasg2.txt` HUD sprite coordinates are the design's values; I adjust the ammo crop by eye if it is off (as P11o). OK?
4. `scripts/maps/gen_armourytest_map.py`: if `mapgen.py` cannot place point entities I stop and report instead of improvising. OK?

## 10. Amendments during implementation

**Human-approved (coordinator message, 2026-11-29):**
1. **Chambered round.** The FAMAS opts in to the P11f chamber (`FAMASG2_CHAMBER true`, as the HK USP): a reload with rounds left gives 30 + 1, an empty reload 30. The model has one reload sequence (`reload_empty`, 3.23 s) which is used for both; `DefaultReload` timing 3.3 s. The HUD count, drop and pick-up come from the existing base-context state (the clip is networked as before). A Burst counts the chambered round in the clip and still ends silently on an empty clip.
2. **Clip size 30** (not 25): `FAMASG2_MAX_CLIP` and `FAMASG2_DEFAULT_GIVE` 30. MaxCarry 180 and DefaultCarry 90 are 6 and 3 magazines of 30 and still satisfy the P12m rules (DefaultCarry <= MaxCarry; a new weapon brings a full magazine and DefaultCarry capped at MaxCarry); **kept unchanged**. A new weapon comes with 30 loaded (the chamber is not added, as the USP). Armoury pick-up per P12m: `take-weapon` 30 / 90, `take-ammo` 90 -> 180, `refuse-at-cap`.
Tests changed for it: `TestFamasG2` (30, chamber, reload target 31 / 30, `RoundsToLoad`, `CanReload`, `ForNewWeapon( 30 ... )`, magazines count) and `TestFamasContext` (ItemInfo clip 30, real tactical / empty reload through `ItemPostFrame`, 31-round Burst). No existing chambered-round list enumerates weapons (the USP / Colt / AWP / M3 asserts are per weapon and unchanged).

**Implementation notes (deviations, for the reviewer):**
- Existing assertions changed that were NOT in D 8.1 / section 5 (each is the direct consequence of a new row, changed minimally; flagged for the human): `tf_weapons_selftest.cpp` `tf_ammo::ById( 20 ) == NULL` (two places: the `ById` check and the `others[]` list, now 21) and the `TestArmoury` loop "every other item -> nullptr" (now excludes 20).
- The FAMAS shoot animation is chosen from the clip count (equal on both sides) rather than the command seed (it avoided `TFANIMSYNC` mismatches for held Full-Auto and Burst rounds).
- `tf_armourytest` has six displays (three FAMAS) instead of five, so the cap refusal can be shown; the items sit in a row in touch order.
- `famasg2::KickFor` returns a reference to a header `constexpr` table; the test compares values (internal linkage).
- `LocalAccuracySample::triggerMode` is filled in both the predicted sample and the `TFAccuracy` message sample (`HUD_FireModeFor`).
- The FAMAS fire event logs `TFSOUND weapons/famas-g2/famas-g2.wav` (as the AWP) so the sound count per burst is checkable.
- Crosshair report on the connected client: investigated, not reproduced; see the evidence README.
