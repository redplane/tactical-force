# P14m implementation plan: Glock 17 pistol (weapon_glock17) and the 9mm ammo type

STATUS: IMPLEMENTED AND MERGED (plan approved 2026-12-01 with Q-A to Q-D; the ById edit confirmed later, section 9) (developer, 2026-12-01). Read at fork tag `tf-base-84` (a3d3852a, P14l merged). Result in section 8.

## 0. Questions for the human (existing-test edits NOT in design section 8.2, found by reading the code at tf-base-84)

I will not make any of these until you confirm. Line numbers are at tf-base-84 (they moved by about 2 to 50 lines from the design's `tf-base-79` numbers).

| # | Test | Why it breaks | Proposed change |
|---|---|---|---|
| Q-A | `client/tf_weapons_selftest.cpp:187` `tf_ammo::ByName( "9mm" ) == NULL` ("unknown, empty and nullptr -> nullptr") | `9mm` becomes a real ammo type (id 24), so this check fails | Replace the unknown example `"9mm"` with another unknown name (`"10mm"`); every other check on that line stays. NEW, not in the design |
| Q-B | `client/tf_trigger_selftest.cpp:2191` P14i "last shot registry": `Count() == 11`, "the other nine -1" | A 12th registry row | `== 12`, "the other ten -1" (the Glock row has `lastShotAnim 6`, so I will also assert it in that check or in `TestGlock17`). Same kind of edit as P14l's confirmed item 1; NEW for P14m |
| Q-C | `client/tf_accuracy_selftest.cpp:130` `TestGetProfile` null-id list (ids that may have a profile) | The Glock has a profile row | Add `&& i != WEAPON_GLOCK17` and its name in the message. Same as what P14l found (surprise 1) |
| Q-D | `client/tf_weapons_selftest.cpp:~2170-2184` "P13m source: one context per registry weapon" (`all[]` list) | `sizeof( all ) == Count()` fails with 12 rows | Add `CGlock17WeaponContext glock( L() )` and `&glock` to `all[]`. Same as P14l surprise 3 |
| Q-E | `client/tf_accuracy_selftest.cpp:1368` Range-crosshair profile count (`ranges == 2`) | NOT affected: the Glock uses the Pistol profile kind, not Range (P14l's surprise 2 does not repeat) | No edit, listed so you know I checked it |

Design 8.2 item 7 (the entity-filter counts at `tf_weapons_selftest.cpp:130 / :656 / :680`): `ammo_9mm` is a TF ammo entity, not a Half-Life class in `tf_map_filter.h`
(the HL ones are `ammo_9mmclip` etc.), so I expect **no change** there; I record the result after the first run.

If the first self-test run shows yet another existing check failing, I add it here as a question and stop on it.

Other points to confirm or know:
1. **Line numbers in design 8.2 are stale.** Real places at tf-base-84: `tf_trigger_selftest.cpp:215` (registry Count 11 -> 12, message "12 rows"); `tf_weapons_selftest.cpp:521` (`ById( 24 ) == NULL` -> `ById( 25 ) == NULL`, message too),
   `:522` (`tf_ammo::Count() == 8` -> `== 9`, message "nine rows ... all nine"), `:830` (armoury `Count() == 11` -> `12`), `:1994` (`i != 24` added to the unmapped-items loop), `:1998` (armoury `Count() == 11` -> `12`). These are the five confirmed edits (design rows 1 to 6; row 3 includes the message text).
2. **Legacy `"9mm"` ammo name.** `server/stats.cpp:28` `AmmoDamage( "9mm" )` returns the old `plrDmg9MM` skill value. TF's real damage comes from `tf_ballistics`, so I leave it alone; I will grep for other users of the name `9mm` (ammo-name registry, `CBasePlayer::GetAmmoIndex`) and report them. No test touches it.
3. **Code touch points the design does not list (new code, no existing test change; same as P14l):** `game_shared/weapons/tf_occlusion.cpp` `MuzzleFlashType( 27 )` -> pistol flash value (size 0.20, as the USP; I will check the default already gives it and add the case only if needed);
   `server/weapons.cpp` `UTIL_PrecacheOtherWeapon( "weapon_glock17" )` and `UTIL_PrecacheOther( "ammo_9mm" )`; `client/weapon_predicting_context.cpp` (include and `case WEAPON_GLOCK17:`);
   `server/entities/armoury_entity.cpp` (comment, item 24); `client/events/game_event_manager.cpp` (include and `pfnHookEvent( TF_WEAPON_EVENT( "glock17" ), ... )`); the crosshair pistol-rule table where `WEAPON_HKUSP` is registered.
4. **Name clash check:** the design's ammo pick-up class is `ammo_9mm` (new CAmmo9mm in `server/entities/ammo_9mm.{h,cpp}`, a copy of `ammo_46x30`); it does not clash with the HL `ammo_9mmclip`.
5. FGD label: `24: "weapon_glock17 (CS Glock 18) [TF]"` between 21 and 25 (item 24 is not in the list today). Header line 3 "items 20, 21, 25 and 29 were added" becomes "20, 21, 24, 25 and 29"; the kept list gets "24 Glock 17" in id order.
6. Import script total 172 -> **186** (14 new destinations, none shared with an existing row; the dryfire, 640hud and w_9mmclip sources already used by the USP block, only destinations are new). The Glock block needs no other block installed (it carries its own 9mm pick-up pair and shell).
7. The ground row is tuned on screenshots and is not final until you approve them (as in P14l). No `backWeapon` row (Secondary slot).
8. NPCs: no `tf_npc_weapon` row, no NPC use (Q7).

## 1. Branch / PR plan and workspace

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14m-glock17` | tag `tf-base-84` | PR into fork `master`, merge, tag `tf-base-85` |
| `redplane/tactical-force` (hl) | `features/p14m-glock17` | `origin/main` (8b26de0, contains P14l) | gitlink -> `tf-base-85`, FGD, sprites txt, event script, data file, import block, README, TACTICAL_FORCE pointer (in fork), plan with result, evidence; PR into `main` |

No unmerged dependency (P14i, P14k, P14l merged), so no stacking. No `Backport-of` trailer. Workspace: worktree `D:\big-projects\hl-p14m` (created; branch `features/p14m-glock17`; fork submodule checked out at tf-base-84), with its own `dist\x64`. I never touch `D:\big-projects\hl` or its dist, record `xash3d.exe` PIDs before each launch and kill only my own. The engine submodule is never edited.
Assets: read only through `scripts\import-dev-assets.bat` with SHA-256 pins (the design's hashes re-verified against the download with a hash tool before pinning); nothing from `C:\Users\Techbank Software\Downloads\115_glock17\Glock 17` is run or committed. `import-dev-assets.bat` is edited with CRLF-safe means (Edit tool or a script writing CR LF), then checked with `file` (must say "CRLF"), and the script is run once to verify it does not hang (P14l lesson). Same check for the FGD.

## 2. Changes

### 2.1 Fork (`game/primext`, branch `tf/p14m-glock17`), modelled file by file on the HK USP (P11c) and the XM1014 (P14l)

New:
- `game_shared/weapons/glock17.h`: the design section 6 contract (macros with `[RGD]` / `[human]` citations; `WEAPON_GLOCK17 27`; `GLOCK17_MAX_CLIP 17`, chamber true, default give 17, carry 51, damage 28, range modifier 0.75, distance 8192, cycle 0.15, reload 2.2, deploy delay 0.75, `kSemiOnly`,
  `GLOCK17_SHOOT_ANIM_TIME` / `_EMPTY_ANIM_TIME`, `glock17_e`, `GLOCK17_LAST_SHOT_ANIM GLOCK17_FIRE_EMPTY`, `IsValidDef( GLOCK17_TRIGGER_MODES )`, `CGlock17WeaponContext`, the `weapon_id` trait). No `SetSustainedAccuracy` call.
- `game_shared/weapons/glock17.cpp`: `m_iId = WEAPON_GLOCK17`; `GetItemInfo` (iSlot 1, iPosition 2, ammo `9mm`, clip 17); `Deploy`; `PrimaryAttack` (semi latch, one dry click per press, `Fire1`, or `Fire_Empty` on the last round via the P14i rule, one sustained drop per pull, P13o push, shell ejected, no view punch);
  `Reload` (`DefaultReload`, chamber flag, `GLOCK17_RELOAD`); `WeaponIdle` (`Idle`, returns early while `HoldsLastShotPose()`); `FallbackShootAnimLength`; `EmptySound`.
- `server/weapons/weapon_glock17.{h,cpp}`: `CGlock17 : CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_glock17, CGlock17 )`; Spawn / Precache with the p_ model only (no `w_`), v_ model, fire and dryfire sounds, the four model-baked sounds (`weapons/Glock17/Magout|Magin|Slidepull|Sliderelease.wav`), shell model.
- `client/events/glock17_fire_event.{h,cpp}`: `CGlock17FireEvent` (as `CHKUSPFireEvent`: muzzle flash, shell, fire sound `glock17.wav`).
- `server/entities/ammo_9mm.{h,cpp}`: `CAmmo9mm` (copy of `ammo_46x30`; type `9mm`, box 30, model `models/ammo/9mm/w_9mm.mdl`).

Changed:
- `game_shared/item_info.h`: append `BULLET_PLAYER_9MM_GLOCK17` to `Bullet` (the legacy `BULLET_PLAYER_9MM` is not reused).
- `game_shared/weapons/tf_ballistics.cpp`: row `{ BULLET_PLAYER_9MM_GLOCK17, GLOCK17_DAMAGE, 0.75f, GLOCK17_DISTANCE, "Glock 17 9x19mm", ... }` (28 / 24 / 21 / 15 / 11 at 0 / 250 / 500 / 1000 / 1500 u); `BulletDef` unchanged.
- `game_shared/weapons/tf_ammo.cpp`: row `{ 24, "9mm", "9x19mm", 120, "ammo_9mm", 30, TF_AMMO_MODEL( "9mm" ), "items/9mmclip1.wav", TF_AMMO_SPRITE( "9mm" ), "9mm" }`.
- `game_shared/weapons/tf_accuracy.cpp`: profile `kGlock17` (Pistol kind, CS Glock semi tiers 1.0 / 0.165 / 0.075 / 0.1, accuracy 0.6..0.9, decay 0.325 / 0.275, csName "Glock 17"), row `{ WEAPON_GLOCK17, &kGlock17 }`; **no** `SustainedFor` row (defaults 1 % / 70 % / 1.5 s, crouch 1.2 s).
- `game_shared/weapons/tf_carry.cpp`: `{ WEAPON_GLOCK17, GLOCK17_DEFAULT_CARRY }`.
- `game_shared/weapons/tf_weapon_registry.cpp`: row (id 27, `Pistol`, `GLOCK17_P_MODEL`, `GLOCK17_WEIGHT_KG`, `GLOCK17_LAST_SHOT_ANIM`, `kSemiOnly`).
- `game_shared/weapons/tf_armoury.cpp`: append `{ 24, "weapon_glock17", "Glock 18" }` (existing `At( 0..10 )` keep their indices).
- `game_shared/weapons/tf_occlusion.cpp` (only if needed, section 0.3), the crosshair pistol table, `client/weapon_predicting_context.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp` (comment), `client/events/game_event_manager.cpp`.
- CMake: the lists are `file(GLOB ...)`; a re-configure picks the new files up.
- `TACTICAL_FORCE.md`: "Glock 17 (P14m)" section with the Credits.txt names (models, skins, UV: Kimono; animations Gooseman, Strykerwolf, Hav0c; sounds Vunsunta; compile Anti-Death), the 9mm ammo row, the P12u sustained-fire table column (defaults), armoury item list, import file count 186.

### 2.2 hl (`features/p14m-glock17`)

- `content/tactical-force/tactical-force-cs.fgd` (CRLF kept): item 24 line and header comment, as section 0.5.
- New `content/tactical-force/sprites/weapon_glock17.txt` (as `weapon_hkusp.txt`: weapon / weapon_s `weapons/glock17/select_glock17` and `select-active_glock17` `0 45 170 45`, ammo `ammo/9mm/hud_9mm` `48 72 24 24`, at 320 and 640, crosshair and autoaim lines unchanged).
- New `content/tactical-force/events/glock17.sc` (one comment line, as `hkusp.sc`).
- New `content/tactical-force/data/weapons/weapon_glock17.json`: `"class": "weapon_glock17"` and a `ground` row only (the `weapon_hkusp.json` schema). Started with `tf_dev_groundweapon_start glock17 save`, hand-tuned with `tf_dev_groundweapon_id / _ofs / _ang`, saved with `tf_dev_groundweapon_print save`.
  Screenshots for you (not committed): floor standing view and close side view. Not final until you approve them.
- `scripts/import-dev-assets.bat` (CRLF): the 14-file Glock 17 block of design section 9 (all-or-nothing via the existing `:check` / `:row` pattern; `TF_GLOCK17_ADDON_DIR`, default `%USERPROFILE%\Downloads\115_glock17\Glock 17`); total 172 -> 186 in the header comment, the echo and the exit-code comment.
- `README.md`: a Glock 17 paragraph after the XM1014's, armoury item 24 in the item list, "copies 186 files", env-table row `TF_GLOCK17_ADDON_DIR` (optional; default as above; example `D:\assets\115_glock17\Glock 17`; not a secret).
- `plans/2026-11-30_2026-12-04/architecture.md`: P14m row marked done. `CLAUDE.md`: no change.
- gitlink `game/primext` -> `tf-base-85`; this plan with a result section; evidence folder (logs, small screenshots).

## 3. Test cases (test build, `TF_DEV_TESTS`; no new framework)

New, per design 8.1:
- `client/tf_weapons_selftest.cpp::TestGlock17`: registry row (id 27, code, class Pistol, Semi only, p_ model path, weight 0.9, `lastShotAnim 6`); asset macros (v_, p_, fire, dryfire, sprites, shell, no `w_`); ammo row 24 (`9mm`, `9x19mm`, 120, box 30, `ammo_9mm`, pick-up model, CS name `9mm`); `ByName( "9mm" )` and `ById( 24 )` agree;
  `DefaultCarry 51 <= 120`; a new weapon gives 17 + 51 (`ForNewWeapon`); chamber: reload with rounds left gives 18, from empty 17, with little reserve capped; ballistics 28 / 24 / 21 / 15 / 11 at 0 / 250 / 500 / 1000 / 1500 u and the head multiplier on 28; `BULLET_PLAYER_9MM_GLOCK17` appended after the older values (old ones keep their numbers); armoury `Find( 24 )` -> `weapon_glock17`, earlier indices unchanged; `MuzzleFlashType( 27 )` is the pistol flash.
- `client/tf_accuracy_selftest.cpp::TestGlock17Profile`: the four tiers x (1 - accuracy) at accuracy 0.9 and 0.6; decay and clamp; reset on reload; `SustainedFor( WEAPON_GLOCK17 )` equals the defaults (1 %, 70 %, 1.5 s, crouch 1.2 s); sustained drop applies once per shot.
- `client/tf_trigger_selftest.cpp::TestGlock17Context`: Semi only (a held trigger never repeats; no burst mode in the mask); 0.15 s cycle; dry click once per press; reload 2.2 s; last round -> `GLOCK17_FIRE_EMPTY`, other rounds -> `GLOCK17_FIRE1`; no idle while the slide-back pose is held; reload or holster releases it.
  `TestGlock17ModelLength`: `Fire1` and `Fire_Empty` lengths from the installed v_ model within 1 ms of the fallbacks (SKIP when not installed).
- `client/crosshair_selftest.cpp::TestGlock17Crosshair`: the pistol rule with the Glock profile.
- Branches covered: clip empty / not empty, last round / not, chamber / none, reserve enough / not, trigger held / released, model installed / missing. No exception paths exist in this code.
- Existing generic loops (`TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestBackWeapon`, `TestBackPenetration`, P14i `TestLastShotInstalledModels`, the model/precache loops) pick the new row and file up with no edit.

Runs (my own worktree dist): clean x64 build of both kinds; test-build self-tests all pass (`TF_EXPECT_KIND=test`); SP `fy_dust_c11` and `de_dust2_cz` with `give glock17`, `tf_dev_armoury 24`, `give ammo_9mm`: semi fire at the cycle limit, `TFSHOT hit` damage 28 near range,
`sust=` down 1 per shot to 70 and back in 1.5 s still, last round plays `TFANIM shoot seq=6` on client and server and the slide stays back (screenshot right after the last round and 3 s later), reload with a round in the chamber gives 18, ground screenshots; listen server `+maxplayers 4` with a second client; real-build smoke run (`TFBUILD kind=game`, dev commands unknown, weapon fires and reloads, `TFDATA` 0 problems); no `Host_Error`.
No endpoint, so no host-bootstrap smoke test. The repo has no coverage tool; the self-tests are the coverage.

## 4. Existing tests touched

| # | Test | Change | Status |
|---|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:215` | registry `Count() == 11` -> `12`, message "12 rows" | confirmed (design 8.2 row 1) |
| 2 | `client/tf_weapons_selftest.cpp:521` | `tf_ammo::ById( 24 ) == NULL` -> `ById( 25 )`, message | confirmed (row 2) |
| 3 | `client/tf_weapons_selftest.cpp:522` | `tf_ammo::Count() == 8` -> `9`, message | confirmed (row 3) |
| 4 | `client/tf_weapons_selftest.cpp:830` | armoury `Count() == 11` -> `12` | confirmed (row 4) |
| 5 | `client/tf_weapons_selftest.cpp:1994` | `i != 24` added to the unmapped-items loop | confirmed (row 5) |
| 6 | `client/tf_weapons_selftest.cpp:1998` | armoury `Count() == 11` -> `12` | confirmed (row 6) |
| 7 | `tf_weapons_selftest.cpp:187` `ByName( "9mm" )` unknown | use another unknown name | **NEEDS CONFIRMATION (Q-A)** |
| 8 | `tf_trigger_selftest.cpp:2191` last shot registry | `Count() == 12`, "other ten" | **NEEDS CONFIRMATION (Q-B)** |
| 9 | `tf_accuracy_selftest.cpp:130` `GetProfile` null-id list | add `WEAPON_GLOCK17` | **NEEDS CONFIRMATION (Q-C)** |
| 10 | `tf_weapons_selftest.cpp` per-registry context list (`all[]`) | add the Glock context | **NEEDS CONFIRMATION (Q-D)** |

Rows 7 to 10 stay untouched until you confirm (I will build and run the self-tests with them as expected failures only to prove they are the cause, then wait).

## 5. Database / environment

- Database diagram: not applicable.
- New environment variable: `TF_GLOCK17_ADDON_DIR` (optional; default `%USERPROFILE%\Downloads\115_glock17\Glock 17`, the folder holding `models` and `sound`), read only by `scripts\import-dev-assets.bat`; documented in the script header and the README env table. Not a secret.

## 6. Order of work after approval

1. Cut `tf/p14m-glock17` from tf-base-84; code and self-tests; build both kinds. 2. Import block and assets into my dist (hash-verify first); run the self-tests. 3. In-game checks; tune the ground row on screenshots and wait for your approval of them.
4. Fork PR (merge, tag tf-base-85), then the hl PR with the gitlink bump, FGD, plan result and evidence.

## 7. New-weapon checklist

FGD item 24 and header (CRLF, checked with `file`): yes. v_ and p_ only, no `w_`, models under `models/weapons/glock17/`: yes. Sounds under `sound/weapons/glock17/` (fire, dryfire; the four baked ones at their `Glock17` paths); ammo assets under `ammo/9mm/`: yes.
Data file `weapon_glock17.json` with a `ground` row only (Secondary slot, no `backWeapon`), screenshot-tuned: yes. Sustained-fire defaults (not a sniper): yes. Last-shot `GLOCK17_LAST_SHOT_ANIM` declared: yes. Assets never committed: yes.

## 8. Result (2026-12-01)

- **Fork:** PR redplane/PrimeXT#86 (branch `tf/p14m-glock17`, head 06ba14f4) is **open and NOT merged, no `tf-base-85` tag yet** (see the blocker below). hl: the gitlink points at the PR head commit 06ba14f4 for review; after the fork merge it must be re-pointed at the merge commit tagged `tf-base-85`.
- **Blocker, an existing test the human has not confirmed:** `client/tf_weapons_selftest.cpp:197` (`tf_ammo::ById 0, 1..12 (old HL range), 15, 24, 32, -1 -> nullptr`) fails because id 24 is now `9mm`.
  Proposed edit: `24` -> `25` in the `others[]` array on line 193 and in the message. I did not make it. It is the only failing check.
- **Existing-test edits made** (all confirmed): `tf_trigger_selftest.cpp` registry Count 11 -> 12 (line 215) and the P14i last-shot check Count 11 -> 12 (with the Glock row `{ WEAPON_GLOCK17, 6 }` added to its rows table; the text stays "the other nine": 12 rows - USP - Colt - Glock = 9, not "ten" as written in the approval);
  `tf_weapons_selftest.cpp`: `ById( 24 )` -> `ById( 25 )`, `tf_ammo::Count()` 8 -> 9, armoury Count 11 -> 12 (twice), `i != 24` in the unmapped-items loop, `ByName( "9mm" )` -> `"10mm"` (Q-A), the Glock context in `all[]` (Q-D); `tf_accuracy_selftest.cpp`: `WEAPON_GLOCK17` in the GetProfile null-id list (Q-C). The entity-filter counts (design row 7) did not change. The Range-crosshair count did not change.
- **Self-tests (test build, de_dust2_cz, `evidence/sp-testbuild-engine.log`):** tf_weapons 788 passed / 1 failed (the blocker), tf_accuracy 312/0, tf_crosshair 202/0, tf_hud 147/0, tf_scope 127/0, tf_player_anim 126/0, tf_nav 143/0, tf_npc 243/0, tf_occlusion 54/0, tf_trigger 448/0, tf_studio_blend 19/0, tf_minimap 48/0. `TestGlock17ModelLength` ran against the installed model (not skipped). The ground row check for glock17 passes (centred -0.1 / -0.0, low -0.0, high 1.0 u).
- **SP in game (test build):** `give glock17` -> `TFCARRY new weapon_glock17 clip=17 reserve=0->51`; 16 rounds play `TFANIM shoot seq=5` (0.75 s from the model) on client and server, the 17th plays `seq=6` (Fire_Empty, 0.5714 s); `TFSHOT hit` damage 21 at 430 u (28 x 0.75^(430/500) = 21.9, truncated; 28 only at distance 0, which the self-test checks); a shell is ejected every shot; reload from empty `target=17 load=17`;
  a shot then reload with 16 in the magazine gives `target=18 load=2` -> clip 18 (the chamber); `give ammo_9mm` -> `TF ammo pickup: 9x19mm 29 -> 59`; `tf_dev_armoury 24` -> `TFARMOURY kept item=24 (Glock 18)` with the Glock p_ model. With reserve left the empty weapon reloads at once (the P14i rule: the pose is held only when there is nothing to reload; the shared pistol check proves the hold).
  Sustained fire (`evidence/sp-sustained-move-engine.log`): moving, `sust=` 100, 99, 98, 97, 96, 95, 94 (1 per pull); standing still it recovers (1.868 s later `sust=100`).
- **Listen server** (`evidence/mp-test-host-engine.log`): `+maxplayers 4`, a second client connected (`TFNET server player=2`, `TFPLAYERMODEL key ... client=2`), the host fired the Glock (`TFANIM shoot w=glock17`); no `Host_Error`. (Host and client share one log file, so it holds both.)
- **Real build** (`evidence/smoke-real-sp-engine.log`): `TFBUILD kind=game` (server and client), `tf_weapons_selftest` and `tf_dev_armoury` unknown commands, `TFDATA loaded 9 files, 0 problems`, the Glock gives 17 + 51, fires 3 rounds, reloads with a round left to 18; no `Host_Error`.
- **Import script:** 186 files; 185 copied on this machine, the one skipped is the user-modified fy_dust_c11.bsp (hash mismatch, expected). The Glock block hash-verified all 14 files (pack hashes re-checked with sha256sum against design 2.1). The script stayed CRLF (checked with `file`) and did not hang. fy_dust_c11 is not installed in this dist, so the runs used `de_dust2_cz`.
- **Ground row:** `weapon_glock17.json` = the automatic row from `tf_dev_groundweapon_start glock17 save` (`origin [-0.8, -39.9, 51.9]`, `angles [-0.2, 1.7, -174.5]`): the pistol lies flat on its side on the floor, centred, no twist, resting on the surface (screenshots, `r_drawviewmodel 0` did not hide the held USP). Judged by eye only; **not yet approved by the human**.
  Screenshots (not committed), `.tools\p14m-shots\` in the worktree `D:\big-projects\hl-p14m`: `ground_standing_view.png` (standing view, 90 u, 30 deg), `ground_close_side_view_a.png` (close side view, 28 u, 20 deg, yaw 90), `ground_close_side_view_b.png` (28 u, yaw 0), `ground_side_view_opposite.png` (yaw 180), `ground_top_view.png` (85 deg from above).
- **Deviations / notes:** (1) the entity-filter counts and Range-crosshair count were not touched (not affected). (2) `MuzzleFlashType` needed no case: the default 10 is the pistol flash (a self-test asserts it). (3) The first Glock sustained clicks at 0.33 s each do not drop `sust` below 100 while standing, as for the USP (recovery 20 points/s outpaces 1 point per pull). (4) A first attempt to clear old screenshots with a wildcard `rm` was refused by the safety check, so old shots stay in the dist `scrshots` folder; nothing else was affected. (5) Two stray build logs and engine logs live in the git-ignored `.tools/`.
- **Skipped:** the `tf_dev_itemview` multi-angle review beyond the five screenshots; a back-weapon check (Secondary slot, no `backWeapon` row); merging both PRs, tagging `tf-base-85` and re-pointing the gitlink (waiting on the blocker above and on the screenshot approval).
## 9. Final (2026-12-01)

- The human approved the ground row ("Glock17 ground ok") and the `tf_weapons_selftest.cpp` ById edit (24 -> 25 in `others[]` and its message). After it, test build self-tests: tf_weapons 789/0, tf_accuracy 312/0, tf_crosshair 202/0, tf_hud 147/0, tf_scope 127/0, tf_player_anim 126/0, tf_nav 143/0, tf_npc 243/0, tf_occlusion 54/0, tf_trigger 448/0, tf_studio_blend 19/0, tf_minimap 48/0 (`evidence/sp-testbuild-engine.log`).
- tf-base-85 did not exist when I merged, so fork PR #86 was merged (merge commit 1ca18c59) and tagged `tf-base-85`. The hl gitlink points at it. origin/main (the P14l back-row PRs) was merged into this branch, no conflicts.
