# P14z implementation plan (gates waived: bug fix)

## Changes
Fork `redplane/PrimeXT`, branch `tf/p14z-sp-drop-next-weapon` from `tf-base-110`:
- `server/gamerules/gamerules.h`: `CGameRules::FShouldSwitchWeapon` and `GetNextBestWeapon` become real (non-pure) virtuals; the declarations in `CHalfLifeRules` and `CHalfLifeMultiplay` are removed.
- `server/gamerules/gamerules.cpp`: the one implementation (moved from `CHalfLifeMultiplay`; `FShouldSwitchWeapon` was an identical copy in both classes and moves with it).
- `server/gamerules/multiplay_gamerules.cpp`, `singleplay_gamerules.cpp`: the two copies / the stub are deleted.
- `server/game.cpp` (`TF_DEV_TESTS` only): server command `tf_test_nextweapon <client#>` and four `static_assert`s that fail the build if either rules class declares its own `GetNextBestWeapon` / `FShouldSwitchWeapon` again.
- Other call sites (`player.cpp` TF_DropItem and give-replace, `weapons.cpp` RetireWeapon, `util.cpp` UTIL_GetNextBestWeapon) all go through `g_pGameRules`, so they need no change.

Repo `hl`, branch `features/p14z-sp-drop-next-weapon`: gitlink bump to `tf-base-111`; the convention files `CLAUDE.md` and `.claude/agents/{product-owner,architect,developer}.md` (unchanged, CRLF); this task folder. No FGD, data file, DB or environment change.

## Tests
`tf_test_nextweapon <client#>` (test build, run on the active rules, once in single-player and once on a listen server): strip the player, give AK-47 + USP, drop the AK-47 -> USP in hand with a view model; drop the USP -> nothing in hand, no view/world model (HUD hidden). Compile-time guard: both classes use the `CGameRules` member. Plus the 12 existing self-tests, in-game screenshots, a real-build smoke run.

## Existing tests touched
None.

## Result (evidence, 2026-12-02)
- Fork PR #112 merged, tag `tf-base-111`. Test build, de_dust2_cz, after merging hl main (P14y): `tf_weapons_selftest` 882/0, `tf_accuracy_selftest` 333/0, `tf_crosshair_selftest` 211/0, `tf_hud_selftest` 163/0, `tf_minimap_selftest` 101/0, `tf_nav_selftest` 145/0, `tf_npc_selftest` 377/0, `tf_occlusion_selftest` 54/0, `tf_player_anim_selftest` 156/0, `tf_scope_selftest` 127/0, `tf_studio_blend_selftest` 19/0, `tf_trigger_selftest` 504/0; `tf_test_nextweapon` PASS in single-player and in multiplayer (clients 1 and 2 of a listen server).
- Live: `TFDROP weapon_ak47 dropped, now holding weapon_hkusp`, then `TFDROP weapon_hkusp dropped, now holding nothing else`; screenshots show the USP in hand after the AK-47 drop and no view model and no ammo panel after the last drop (SP and MP). Real build: no `tf_test_*` command, `drop` works, no errors.
- Found while testing (not fixed here): on the first map spot the dropped USP box is picked up again at once when a second box (the AK-47) already lies in front.
