# P14w — MAC-10 sub-machine gun: implementation plan

- **Task:** P14w (F14.20). Design: `architecture-design.md` (the BLOCKED header is lifted: the human approved it with all defaults on 2026-12-02; Q-W1 = A, Q-W2 = default, the
  section 8.2 test changes are confirmed, weight 3.5 kg, the MAC-10 empty click is the CS `dryfire_rifle`; the MP7 is not changed). The human waived the intermediate
  gates; this plan is written and followed at once.
- **Adjusted to main after P14v (not a new decision):** weapon id **29** (P14v took 28), ammo unchanged (id 25 is the 7.62x39; the MAC-10 uses `45acp` id 16), `MAX_WEAPON_POSITIONS`
  already 16, the tags are shifted by one (the fork branch starts from **`tf-base-107`**, the result is tag **`tf-base-108`**), the import total is **221 + 11 = 232**, the
  registry / armoury counts in the confirmed section 8.2 changes are therefore 13 to 14 (as the design lists), and P14x's `tf_dev_hold` (`ApplyDevHold` in `ExtensionFor`) is kept
  behind `#ifdef TF_DEV_TESTS` after the `holdExt` lookup.
- **Branches:** fork `redplane/PrimeXT` `tf/p14w-mac10` from `tf-base-107` -> PR #109 -> merge -> tag `tf-base-108` (tags fetched right before tagging); hl `features/p14w-mac10`
  from `main` (0f55c3d) -> PR bumping the `game/primext` gitlink to `tf-base-108`.
- **Work area:** the separate clone `D:\big-projects\hl-p14w` and its own `dist\x64`; the user's checkout and dist are never written (only `.tools\SDL2_VC` and `.tools\vcpkg-cache`
  copied read-only, and `dist\x64` copied from the P14v clone).

## Changes (fork `game/primext`)

New: `game_shared/weapons/mac10.{h,cpp}`, `server/weapons/weapon_mac10.{h,cpp}`, `client/events/mac10_fire_event.{h,cpp}`.
Changed: `game_shared/item_info.h` (`BULLET_PLAYER_45ACP_MAC10`, appended), `tf_ballistics.cpp` (29 / 0.82 / 8192), `tf_accuracy.cpp` (`kMac10`, registry row, no sustained row),
`tf_carry.cpp`, `tf_weapon_registry.{h,cpp}` (trailing `holdExt` on every row + the MAC-10 row), `tf_armoury.cpp` (item 3 appended), `tf_occlusion.cpp` (id 29 flash 30),
`game_shared/npc/tf_npc_player.cpp` (`ExtensionFor` reads `holdExt`), the 13 existing weapon headers (`<W>_HOLD_EXT`) and their `Deploy` lines, `client/weapon_predicting_context.cpp`,
`client/events/game_event_manager.{h,cpp}`, `server/weapons.cpp` (`W_Precache`), `server/entities/armoury_entity.cpp` (comment), the self-test files below, `TACTICAL_FORCE.md`.

## Changes (hl)

- `content/tactical-force/tactical-force-cs.fgd` (CRLF kept): item `3: "weapon_mac10 (CS MAC-10) [TF]"`, header comment lists `3 MAC-10`.
- New `content/tactical-force/sprites/weapon_mac10.txt`, `events/mac10.sc`.
- **New `content/tactical-force/data/weapons/weapon_mac10.json`** (`backWeapon` slot 0 row and `ground` row, tuned on screenshots).
- `scripts/import-dev-assets.bat`: MAC-10 block (11 files, all-or-nothing, env `TF_MAC10_ADDON_DIR`, header + default line), total 221 -> 232.
- `README.md`: MAC-10 paragraph, armoury list, import count, env table row. Gitlink `game/primext` -> `tf-base-108`. This plan and the evidence configs / logs (screenshots are not committed).

## Test cases

New (test build): `TestMac10` (weapons selftest), `TestMac10Profile` (accuracy, includes the default sustained row), `TestMac10Context`, `TestMac10ModelLength` (trigger),
`TestMac10Crosshair` (crosshair), `TestWeaponSlotTableMac10` (HUD), `TestHoldExtRegistry`, `TestHoldSetsInstalled` (player anim): the cases of design 8.1.
Existing tests touched (design 8.2, all confirmed): `TestModeTable` (14 rows, `autoRows` 2), `TestLastShotRegistry` (14 rows, MAC-10 row), armoury `Count() == 14` (two checks) and the
unmapped-items loop (`i != 3`), `TestNpcPlayerAnim` literal row `{ "mac10", "onehanded" }`, `TestBackPenetration` `kPrimaryCodes` (+ `mac10`), `TestReloadRateLive` row.
Same class (a list or count the new row breaks, no assertion weakened): `TestGetProfile` id list (29), `TestArmouryMode` (MAC-10 Full-Auto), the "1 and 3 stay unmapped" armoury
messages (item 3 is mapped now) and the AK-47 `Find( 3 ) == NULL` check, the two "one context per registry weapon" lists. No test was loosened.
In-game (design 8.3): SP `fy_dust_c11` (`evidence/p14w_sp.cfg`, `p14w_armoury.cfg`, `p14w_npc.cfg`), listen server + second client (`p14w_mpA/B.cfg`), real-build smoke run
(`p14w_real.cfg`), back / ground / hold screenshots (`p14w_back*.cfg`, `p14w_ground.cfg`, `p14w_hold.cfg`).

## Database, environment

No database. New optional env var for the import script only: `TF_MAC10_ADDON_DIR` (default `%USERPROFILE%\Downloads\m10new2\normal-sling\V_models`), documented in the script
header and the README table.

## Result (2026-12-02)

- Fork PR redplane/PrimeXT#109 merged, tag `tf-base-108` on the merge commit `4ea128d5`.
- Self-tests (test build, one SP run, 12 commands): tf_weapons 882/0, tf_accuracy 333/0, tf_crosshair 211/0, tf_hud 163/0, tf_scope 127/0, tf_player_anim 153/0 (0 skipped),
  tf_nav 145/0, tf_npc 377/0, tf_occlusion 54/0, tf_trigger 504/0, tf_studio_blend 19/0, tf_minimap 101/0. No `Host_Error` in any run.
- In-game: held fire every 0.07 s with `sust=` 1 per round to 70; reload from 27, 10 and 0 rounds gives 30 (never 31) and the shared .45 ACP reserve goes 100 -> 70 -> 67 -> 37; the
  USP and the MAC-10 share one reserve and keep their own magazines; the armoury (item 3) refuses with another primary, takes with a free slot and refuses at the cap; `TFPANIM ext=->onehanded`
  and the MP7 `ext=...->mp5`; a test-build devplayer NPC with `mac10` holds `onehanded`; the draw sounds (holster, bolt pull, dry fire) play with no WAV warning (risk R2 did not occur,
  `holster-1.wav` loads); the shoot animation length from the model is 0.8148 s (= the fallback constant).
- Data file `content/tactical-force/data/weapons/weapon_mac10.json`: back row origin [31.6, 35.6, -39.0] angles [-73.2, 31.3, 16.6] (started with
  `tf_dev_backweapon_start mac10 -8`, flattened with `tf_dev_backweapon_fit mac10`, then lowered 3 u along the spine so crouch and crouch-walk stay at -0.36 / -0.48 u (limit -1.0) while
  the standing idle gap is 0.66 u and the flat side 4.0 degrees; compared with the MP7 and the P90 from the right side, behind-right and behind); ground row origin [42.5, -34.7, -2.3]
  angles [0.3, 77.2, -87.4] (`tf_dev_groundweapon_start mac10 save`, lies flat like the MP7, centre 0.0 / 0.0, lowest point -0.1, 1.2 u high).
- Evidence: `evidence/*.cfg`, `sp-testbuild-engine.log`, `mp-host-engine.log` / `mp-client-engine.log`, `smoke-real-sp-engine.log`, `armoury-take-engine.log`; screenshots are not committed
  (local `evidence/shots/`: `back_cmp_*`, `ground_cmp_*`, `hold_*`, `N_devplayer_*`, `FP_mac10_*`).
