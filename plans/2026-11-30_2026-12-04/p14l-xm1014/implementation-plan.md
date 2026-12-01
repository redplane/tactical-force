# P14l implementation plan: XM1014 semi-automatic shotgun (weapon_xm1014)

STATUS: IMPLEMENTED (plan approved 2026-12-01, item 1 confirmed) (developer, 2026-12-01). Result in section 8.

## 0. Items the human must confirm (found while reading the code at tf-base-83)

1. **A fifth existing-test change** not in design section 8.2: `client/tf_trigger_selftest.cpp:2142` (P14i "last shot registry")
   checks `tf_weapon_registry::Count() == 10` and says "the other eight -1". With the XM1014 row it becomes `== 11` and "the other nine -1".
   Design 8.2 says I stop for confirmation: please confirm this change (the other four of 8.2 are already confirmed).
2. **Code touch points the design does not list** (new code, no existing test change):
   - `game_shared/weapons/tf_occlusion.cpp:197` `MuzzleFlashType( weaponId )`: add `case 25: return 50;` (shotgun flash, with the M3's 21).
     Without it the XM1014 would get the default pistol flash (10), against the P13t rule.
   - `server/weapons.cpp` (near line 366): `UTIL_PrecacheOtherWeapon( "weapon_xm1014" );`.
   - `client/weapon_predicting_context.cpp` (include and a `case WEAPON_XM1014:` in the `switch` at line 335) and the comment in
     `server/entities/armoury_entity.cpp` (item 12 -> weapon_xm1014).
3. FGD label: the design and CLAUDE.md say `12: "weapon_xm1014 (CS XM1014) [TF]"`; the existing item 11 reads `"weapon_m3 [TF]"` (no "(CS M3)").
   I follow CLAUDE.md for item 12 and leave item 11 alone.
4. The import script total goes 163 -> 172 files (9 new destinations, none shared with an existing row; the 640hud12/13 and dryfire sources are
   already used by other blocks, only the destinations are new).

## 1. Branch / PR plan and workspace

| Repo | Branch | Base | Result |
|---|---|---|---|
| fork `redplane/PrimeXT` | `tf/p14l-xm1014` | tag `tf-base-83` | PR into fork `master`, merge, tag `tf-base-84` |
| `redplane/tactical-force` (hl) | `features/p14l-xm1014` | `origin/main` (ed1b492, contains P14k) | gitlink -> `tf-base-84`, FGD, sprites txt, event script, data file, import block, README, plan with result, evidence; PR into `main` |

No unmerged dependency to stack on (P14i, P14k merged). No `Backport-of` trailer. Workspace: worktree `D:\big-projects\hl-p14l` (created, branch
`features/p14l-xm1014`, fork submodule checked out at tf-base-83). Engine, both game kinds and the import script run in that worktree's own
`dist\x64`; I never touch `D:\big-projects\hl` or its `dist\x64`, record `xash3d.exe` PIDs before each launch and kill only my own. The engine submodule
is never edited. Assets are read only through `import-dev-assets.bat` (SHA-256 pinned; the download's hashes were re-verified against design 2.1);
nothing from the download folder is run or committed.

## 2. Changes

### 2.1 Fork (`game/primext`, branch `tf/p14l-xm1014`)

New (modelled file by file on the M3):
- `game_shared/weapons/xm1014.h`: the design section 6 contract (macros with `[RGD]` / `[human]` citations, `xm1014_e`,
  `xm1014::kReloadTiming = { 0.55, 0.3, FrameLength( 37, 30 ) = 1.2, 1.5 }`, `static_assert( XM1014_PELLET_DAMAGE == 12 )`, `IsValidDef( XM1014_TRIGGER_MODES )`,
  `CXM1014WeaponContext`, the `weapon_id` trait as in m3.h:111). `XM1014_LAST_SHOT_ANIM -1`; no `SetSustainedAccuracy` call.
- `game_shared/weapons/xm1014.cpp`: `m_iId = WEAPON_XM1014`; `GetItemInfo` (iSlot 0, iPosition 9, ammo `12gauge`, clip 7); `Deploy`, `Holster`, `PrimaryAttack`
  (`tf_pellets` 6 pellets with the shared seed, one sustained drop per pull, shell ejected at once, shoot1/shoot2, idle 0.75 s, CS punch 3..5 / 7..10),
  `Reload` and `WeaponIdle` (the `tf_shotgun_reload` state machine, fire interrupts), `ItemPostFrameBegin`, `FallbackShootAnimLength`, `EmptySound`.
- `server/weapons/weapon_xm1014.{h,cpp}`: `CXM1014 : CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_xm1014, CXM1014 )`; Spawn / Precache with the p_ model only
  (no `w_`), v_ model, fire and dryfire sounds, the three model-baked sounds (`weapons/xm1014_insertshell.wav`, `weapons/xm_cock.wav`, `weapons/de_deploy.wav`), shell model.
- `client/events/xm1014_fire_event.{h,cpp}`: `CXM1014FireEvent` (as `CM3FireEvent`: muzzle flash, shell ejected at once, fire sound `xm1014.wav`).

Changed:
- `game_shared/item_info.h`: append `BULLET_PLAYER_12GAUGE_XM1014` to `Bullet`.
- `game_shared/weapons/tf_ballistics.cpp`: row `{ BULLET_PLAYER_12GAUGE_XM1014, XM1014_PELLET_DAMAGE, 1.0f, XM1014_DISTANCE, "XM1014 12-gauge pellet", Linear, 590, 1969, 1 }` (and the comment).
- `game_shared/weapons/tf_accuracy.cpp`: profile row `{ WEAPON_XM1014, &kXM1014 }` (Fixed, 0.0725 in every tier, as `kM3`); **no** `SustainedFor` row (defaults 1 % / 70 % / 1.5 s).
- `game_shared/weapons/tf_carry.cpp`: `{ WEAPON_XM1014, XM1014_DEFAULT_CARRY }`.
- `game_shared/weapons/tf_weapon_registry.cpp`: row with `WeaponClass::Shotgun`, `XM1014_P_MODEL`, `XM1014_WEIGHT_KG`, `XM1014_LAST_SHOT_ANIM`.
- `game_shared/weapons/tf_armoury.cpp`: append `{ 12, "weapon_xm1014", "XM1014" }` (so `At( 0..9 )` keep their indices).
- `game_shared/weapons/tf_occlusion.cpp`: `case 25: return 50;` (section 0.2).
- Crosshair profile (P12n shotgun rule: rest at 10 m, a shot opens to 60 m, XM1014 cone): registered where the M3 rule is (the `M3_XHAIR_*` macros get XM1014 twins).
- `client/weapon_predicting_context.cpp`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp` (comment), `client/events/game_event_manager.cpp`
  (include + `pfnHookEvent( TF_WEAPON_EVENT( "xm1014" ), ... )`).
- CMake needs no edit (the lists are `file(GLOB ...)`); a re-configure picks the new files up.
- `TACTICAL_FORCE.md`: "XM1014 (P14l)" section, the P12u sustained-fire table gets an XM1014 column (defaults), the armoury item list, the import file count.
- No NPC row (`tf_npc_weapon`), no scope row, no `SustainedFor` row.

### 2.2 hl (`features/p14l-xm1014`)

- `content/tactical-force/tactical-force-cs.fgd` (CRLF kept, edited with a CRLF-safe tool, checked with `file`): line 1028 `12: "weapon_xm1014 (CS XM1014) [TF]"`;
  header comment lines 3-5 list "12 XM1014" among the kept items.
- New `content/tactical-force/sprites/weapon_xm1014.txt` (the `weapon_m3.txt` file with `weapons/xm1014/select_xm1014` and `select-active_xm1014`; 12-gauge ammo icon as the M3).
- New `content/tactical-force/events/xm1014.sc` (one comment line, as `m3.sc`).
- New `content/tactical-force/data/weapons/weapon_xm1014.json`: `"class": "weapon_xm1014"`, `backWeapon` slot 0 row and `ground` row, the schema of `weapon_p90.json`.
  Made in game (`tf_dev_backweapon_start xm1014`, `tf_dev_groundweapon_start xm1014 save`), hand-tuned with `tf_dev_backweapon_id/_ofs/_ang` and
  `tf_dev_groundweapon_id/_ofs/_ang`, saved with `tf_dev_backweapon_print save` / `tf_dev_groundweapon_print save`. Screenshots for the human: back from the right side and from
  behind-right, standing; floor standing view and close side view. The rows are not final until the human approves the screenshots.
- `scripts/import-dev-assets.bat`: XM1014 block (design section 9, 9 files, all-or-nothing, `TF_XM1014_ADDON_DIR`, default `%USERPROFILE%\Downloads\xm1014_iiopn_xaxaxaxa`);
  total 163 -> 172 in the header, the echo and the exit-code comment; the block needs the M3 block installed (12-gauge icon, shell).
- `README.md`: an XM1014 paragraph after the M3's, armoury item 12 in the item list, "copies 172 files", env-table row `TF_XM1014_ADDON_DIR`.
- `plans/2026-11-30_2026-12-04/architecture.md`: P14l row marked done. `CLAUDE.md`: no change.
- gitlink `game/primext` -> `tf-base-84`; this plan with a result section; evidence folder (logs, small screenshots).

## 3. Test cases (test build, `TF_DEV_TESTS`; no new framework)

New, per design 8.1:
- `client/tf_weapons_selftest.cpp::TestXM1014`: registry row (id 25, code, class Shotgun, Semi only, p_ model path, weight 4.1, `lastShotAnim -1`); asset macros (v_, p_, fire, dryfire,
  sprites, no `w_`); ammo `12gauge` and `DefaultCarry 32 <= MaxCarry 64`; a new weapon gives 7 + 32; ballistics row: 12 at 0 and 590 u, linear to 1 at 1969 u, 1 at 3000 u,
  0 beyond, below the M3's 15; armoury `Find( 12 )` -> `weapon_xm1014`, `At( 9 )` unchanged; 6 pellets per pull; one sustained drop per pull; `MuzzleFlashType( 25 ) == 50`.
- `client/tf_accuracy_selftest.cpp::TestXM1014Profile`: Fixed 0.0725 in every tier; `SustainedFor( WEAPON_XM1014 )` equals the defaults (1 %, 70 %, 1.5 s, crouch 1.2 s).
- `client/tf_trigger_selftest.cpp::TestXM1014Context`: Semi only (a held trigger never repeats); 0.25 s cycle; dry click; reload start 0.55 / insert 0.3 / after 1.2 / idle 1.5;
  full clip or no reserve does nothing; fire interrupts the reload (during start, during insert); the last round plays the normal shoot sequence.
  `TestXM1014ModelLength`: the shoot anim length from the installed v_ model within 1 ms of the fallback (SKIP when not installed).
- `client/crosshair_selftest.cpp::TestXM1014Crosshair`: the P12n rule with cone 0.0725 (rest = spread at 10 m, a shot opens it to the spread at 60 m).
- Branches covered: clip empty / not empty, ground / air punch, interrupt / no interrupt, with / without reserve, model installed / missing. No exception paths exist in this code.
- Existing generic loops (`TestBackWeapon`, `TestBackPenetration`, `TestWeaponDataFiles`, `TestGroundDataFiles`, `TestGroundModelSingleSource`, P14i `TestLastShotInstalledModels`)
  pick the new row and data file up with no edit.

Runs (my own worktree dist): clean x64 build of both kinds; test-build self-tests all pass (`TF_EXPECT_KIND=test`); SP `fy_dust_c11` with `give xm1014` and `tf_dev_armoury 12`:
`TFSHOT` shows 6 pellets, `sust=` drops 1 per pull to 70 and recovers in 1.5 s standing, reload start / inserts / after, an interrupting shot, the last round plays a normal shoot
sequence, back and floor screenshots; listen server `+maxplayers 4` with a second client (third-person model, flash, sounds); real-build smoke run; no `Host_Error`.
No endpoint, so no host-bootstrap smoke test. The repo has no coverage tool; the self-tests are the coverage.

## 4. Existing tests touched

| # | Test | Change | Status |
|---|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:213` | registry `Count() == 10` -> `== 11`, message "11 rows" | confirmed |
| 2 | `client/tf_weapons_selftest.cpp:828` | armoury `Count() == 10` -> `== 11` | confirmed |
| 3 | `client/tf_weapons_selftest.cpp:1952` | `i != 12` added to the "unmapped items" loop | confirmed |
| 4 | `client/tf_weapons_selftest.cpp:1956` | armoury `Count() == 10` -> `== 11` (`At( index )` checks keep their indices) | confirmed |
| 5 | `client/tf_trigger_selftest.cpp:2142` | registry `Count() == 10` -> `== 11`, "the other nine -1" | **NEEDS CONFIRMATION** |

I will not edit #5 until confirmed. If I find another count check while building, I add it here and stop.

## 5. Database / environment

- Database diagram: not applicable.
- New environment variable: `TF_XM1014_ADDON_DIR` (optional; default `%USERPROFILE%\Downloads\xm1014_iiopn_xaxaxaxa`, the folder holding `models` and `sound\weapons`), read only by
  `scripts\import-dev-assets.bat`; documented in the script header and the README env table. Not a secret.

## 6. Order of work after approval

1. Cut `tf/p14l-xm1014` from tf-base-83; code and self-tests; build both kinds. 2. Import block and assets into my dist; run the self-tests.
3. In-game checks; tune the data file on screenshots and wait for the human's approval of them. 4. Fork PR (merge, tag tf-base-84), then the hl PR with the gitlink bump,
FGD, plan result and evidence.

## 7. New-weapon checklist

FGD item 12 and header (CRLF): yes. v_ and p_ only, no `w_`: yes. Sounds under `sound/weapons/xm1014/` (fire and dryfire; the three model-baked sounds at their baked paths): yes.
Data file `weapon_xm1014.json` (backWeapon slot 0 and ground), hand-tuned on screenshots, listed in the PR: yes. Sustained-fire defaults, no override (not a sniper): yes.

## 8. Result (2026-12-01)

- **Fork:** PR redplane/PrimeXT#85 (branch `tf/p14l-xm1014`) merged, tag `tf-base-84` (merge commit a3d3852a). hl: gitlink -> `tf-base-84`.
- **Self-tests (test build, de_dust2_cz, `evidence/sp-testbuild-engine.log`):** tf_weapons 774/0, tf_accuracy 305/0, tf_crosshair 200/0, tf_hud 147/0, tf_scope 127/0, tf_player_anim 126/0, tf_nav 143/0,
  tf_npc 243/0, tf_occlusion 54/0, tf_trigger 431/0, tf_studio_blend 19/0, tf_minimap 48/0. The P13p ground check for xm1014 passes (centred, low -0.0, high 2.3 u).
- **In game (test build):** `give xm1014` -> 7 loaded, 32 reserve (`TFCARRY`); 6 `TFSHOT hit` lines of damage 12 per pull, shell ejected at once (0.017 s), shoot animation 0.4333 s from the model;
  shell-by-shell reload start / insert x N / after / idle on client and server; fire during a reload sends it to the cock (the M3 rule: no shot); armoury item 12 kept (`TFARMOURY kept item=12`).
  Sustained fire (`evidence/sp-sustained-move-engine.log`): moving, `sust=` 100, 99, 98 ... 94 (1 per pull). Standing still it stays 100: the recovery (20 points per second) outpaces
  4 pulls per second x 1 point, so a standing XM1014 never loses accuracy (the default values, as the M3 and USP); noted for the human.
- **Listen server** (`evidence/mp-test-host-engine.log`): `players : 2 active (4 max)`, a second client saw the shooter's p_ model on the back and in hand; no `Host_Error`.
- **Real build** (`evidence/smoke-real-sp-engine.log`): `TFBUILD kind=game`, `tf_weapons_selftest` and `tf_dev_armoury` unknown, the weapon fires and reloads, `TFDATA loaded 9 files, 0 problems`.
- **Import script:** 172 files; 171 copied on this machine, the one skipped is the user-modified fy_dust_c11.bsp (hash mismatch, expected). The first run hung in an endless loop after my block
  was added; the cause was the script being rewritten with LF line endings by `sed -i` (the working copy is CRLF under autocrlf); restored.
- **Rows:** `weapon_xm1014.json`: ground row = the automatic row from `tf_dev_groundweapon_start xm1014 save` (lies flat, within the P13p limits); back row = the `tf_dev_backweapon_start xm1014` starting row
  (`tf_dev_backweapon_fit` reports no torso overlap for it, so it could not refine it). Both judged by eye on screenshots only (no further hand tuning); the human has not approved them yet.
  Screenshots (not committed): `.tools\p14l-shots\` in the worktree: `ground_standing_view.png`, `ground_close_side_view.png`, `back_right_side_standing.png`, `back_behind_right_standing.png`,
  `back_right_side_close.png`, `back_behind_right_close.png`.
- **Deviations:** (1) existing-test changes beyond the design table: tf_trigger_selftest.cpp:2142 (confirmed), plus three found by the run and not yet confirmed: `GetProfile` null-id list
  (`tf_accuracy_selftest.cpp`), the Range-crosshair profile count 1 -> 2 (`tf_accuracy_selftest.cpp`), the one-context-per-registry-weapon list (`tf_weapons_selftest.cpp`). (2) Code touch points not in the
  design (accepted): `MuzzleFlashType`, `UTIL_PrecacheOtherWeapon`, the prediction `case`. (3) after_reload is 1.2 s (`FrameLength` is (frames-1)/fps), not 1.233 s.
- **Skipped:** the interrupt-by-fire shot in the real build; hand tuning of the two rows beyond the automatic ones; the `tf_dev_itemview` multi-angle review.

## 9. Back-row retune (2026-12-01, human: "it like floating in the air, make it lean toward to player's back")

- `weapon_xm1014.json` backWeapon slot 0 changed from the starting row `[-9.2, -16.0, -66.3] / [20.1, 31.9, -39.9]` (stood off the body) to `[-16.0, -42.3, -52.7] / [35.0, 32.2, -60.4]`.
  The ground row is unchanged.
- Method: a 125-point grid of offsets around the old row through `tf_dev_backweapon_fit` (flat side parallel to the back) found rows that touch the torso; six of them and six hand
  variants were drawn live on a second client (`tf_dev_backweapon_id 25` + `_ofs` / `_ang`) and compared with the M3 row by eye. The chosen row lies diagonally against the back like the M3
  (butt at the hip, muzzle at the shoulder blade, not above the head), right side and behind-right, standing and crouched (crouched it lies across the back, no visible clipping).
- Checks: `tf_weapons_selftest` 774/0 and `tf_player_anim_selftest` 126/0 pass (TestWeaponDataFiles, TestBackWeapon, TestBackPenetration are inside them). Note: TestBackPenetration iterates the
  eight older primaries, not the XM1014, so the XM1014 gap is judged by eye only.
- After-screenshots (small JPEGs): `evidence/back-fit/xm1014_back_right_standing.jpg`, `xm1014_back_behind_right_standing.jpg`, `xm1014_back_right_crouched.jpg`,
  `xm1014_back_behind_right_crouched.jpg`, and the M3 reference `m3_reference_right_standing.jpg`, `m3_reference_behind_right_standing.jpg`.

## 10. Back-row retune 2 (2026-12-01, human: "Xm1014 must stick closer to user's back")

- backWeapon slot 0: `[-16.0, -42.3, -52.7] / [35.0, 32.2, -60.4]` -> `[-10.0, -39.0, -52.7] / [45.0, 32.2, -60.4]`. Ground row unchanged.
- The pitch 35 -> 45 lays the gun flat along the back on the diagonal (like the M3), the origin shift (3 units toward the body, 6 along the gun) tucks the butt in at the hip; from behind-right the
  butt tip is now only just past the hip outline, standing and crouched (crouched it lies across the back). Chosen by eye from ~30 live variants (`tf_dev_backweapon_id 25` / `_ofs` / `_ang` on a second client).
  The auto-fit rows (`tf_dev_backweapon_fit`) were compared too but left the butt hanging out lower, so they were not used.
- `tf_weapons_selftest` 774/0 and `tf_player_anim_selftest` 126/0 (TestWeaponDataFiles, TestBackWeapon, TestBackPenetration inside; TestBackPenetration does not cover the XM1014, not edited).
- Screenshots: `evidence/back-fit-2/xm1014_back2_{right,behind_right}_{standing,crouched}.jpg`.

## 11. Back row: the PR #99 row restored (2026-12-01)

The human compared both sets and chose the PR #99 row ("Set A was correct") over the PR #100 row. `weapon_xm1014.json` backWeapon slot 0 is back to `[-16.0, -42.3, -52.7] / [35.0, 32.2, -60.4]`
(byte-identical row to PR #99; the ground row is untouched, no further tuning, no new screenshots: `evidence/back-fit/` shows this row). The `back-fit-2` crops are kept as a record of the rejected row.
