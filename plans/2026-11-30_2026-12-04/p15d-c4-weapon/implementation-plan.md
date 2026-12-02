# P15d — C4 weapon (weapon_c4): implementation plan

- **Phase:** plan (pre-approved by the main session, the human's approver, because it follows `architecture-design.md`), then implemented in the same run. Feature F15.4.
- **Code read at:** fork `tf-base-115` (fork master `aaf984bb`), hl `main` `96088fdd`. Branches: fork `tf/p15d-c4-weapon` from `tf-base-115`; hl `features/p15d-c4-weapon` from `main` (not stacked: P15a to P15c are merged).
- **Where I work:** `D:\big-projects\hl\.tools\p15d\` (fork worktree `fork\`, hl worktree `hl\`, run dir `run\`, build dirs `.tools\build\primext-x64-p15d-<kind>`). Never the user's `dist\x64`. MP ports `-port 27415` (server) and `27416` (second client). Third-party assets reach my run dir only through `scripts\import-dev-assets.bat` (SHA-pinned) and are never committed.
- **Not touched:** `p14v-ak47/`, `p14w-mac10/`, `p14x-aug-a2-hold-check/`, `goal.md` in the main tree.

## 1. Changes against the design (found while reading the code, none material)

The design's sections 3 to 7 are binding. Corrections of detail, all forced by the code as it is at `tf-base-115`:

1. The contract's constructor type: the weapon contexts take `std::unique_ptr<IWeaponLayer>` (not `IWeaponContextBackend`); `GetItemInfo` returns `int`. I follow the code.
2. **The ground tag (P13p) holds ids 1..31 only** (`tf_ground_weapon::kMaxId = 31`, mask `& kMaxId`). The C4 is id 32, so the ground tag is widened to 63 (the low 6 bits of `iuser2`, the tag bit 0x2000 stays; `kMinIuser2Bits` 14 is unchanged). The back-weapon range stays 31 (`tf_back_weapon::kMaxId`), as the design says. One existing assertion has to follow: `static_assert( tf_ground_weapon::kMaxId == tf_back_weapon::kMaxId )` in `TestGroundWeapon` (`tf_weapons_selftest.cpp:2794`) becomes "ground kMaxId == 63 and back kMaxId == 31" (the checks that follow still loop over `1..kMaxId`). Same fix in `server/tf_item_push_server.cpp:209` (`iuser2 & 31`, a dev command).
3. The back-weapon file loader (`tf_weapon_data.cpp` `Targets`) takes every non-pistol registry weapon, so it would warn about a missing `backWeapon` file of the C4. `Targets` also skips `WeaponClass::Equipment` (no back row for slot 5).
4. The crosshair: `HidesHipCrosshair` is cross-checked against the scope table by an existing test, so it is not used. A new `tf_weapon_registry::HidesCrosshair( WeaponClass )` (true for `Equipment`) feeds `VisState::hasWeapon` in `CHudCrosshair::UpdateStock`. `weapon_c4.txt` has no crosshair rows.
5. A weapon with no clip and no ammo must set `m_iClip = WEAPON_NOCLIP` (else the base class auto-reloads an empty "clip 0") and the flags `NOAUTORELOAD | NOAUTOSWITCHEMPTY | SELECTONEMPTY`; `IsUseable()` returns true.
6. Client prediction: the client context's `PrimaryAttack` does nothing (the plant is server-decided, design D2); the server's `PrimaryAttack` is the stub of D1.

## 2. Changes (fork `game/primext`)

New files
- `game_shared/weapons/c4.h`, `c4.cpp`: `CC4WeaponContext` (design 7): `WEAPON_C4 32`, `C4_CODE "c4"`, `C4_CLASSNAME weapon_c4`, `C4_V_MODEL`, `C4_P_MODEL`, `C4_PLANTED_MODEL`, `C4_HOLD_EXT "c4"`, `C4_WEIGHT_KG 0.0f`, `C4_WEIGHT 3`, `C4_TRIGGER_MODES kSemiOnly`, `C4_ARMING_TIME 3.0f`, `C4_CLICK_SOUND`, `c4_anim_e`. Slot 4 / position 0, no ammo, `WEAPON_NOCLIP`. `Deploy` plays draw; `WeaponIdle` replays idle every 10 to 15 s (CS); `PrimaryAttack` (server only) centre-prints the "bomb site" text and sets the next attack +1.0 s (the P15e hook point). No `SetSustainedAccuracy`, no `SustainedFor` row (exempt by construction: no shot).
- `server/weapons/weapon_c4.h`, `weapon_c4.cpp`: `CC4 : CBasePlayerWeapon`, `LINK_ENTITY_TO_CLASS( weapon_c4 )`, precache (v_, p_, click, the P15e sounds and glow sprite are imported but precached by P15e), `Spawn` (named map entity: `TFC4 map weapon_c4 named=<name> ignored (pre-planted bombs are not supported)` and removed; unnamed: a pickup lying with the p_ model), `TF_IsBomb()`.
- `server/weapons.cpp`: `UTIL_PrecacheOtherWeapon( "weapon_c4" )` in `W_Precache`.

Changed files
- `game_dir/delta.lst`: `m_iId` 5 -> 6 bits (lines 24 and 282).
- `game_shared/weapons/tf_weapon_registry.h/.cpp`: `WeaponClass::Equipment` (appended), name `"equipment"`, `HidesCrosshair`, the `c4` row.
- `game_shared/weapons/tf_ground_weapon.h/.cpp`: `kMaxId` 63 (item 2 above).
- `game_shared/weapons/tf_muzzle_flash.cpp`: nothing needed (no class row gives scale `kUnknownWeaponScale`; asserted by `TestC4`: no flash).
- `client/weapon_predicting_context.cpp`: `case WEAPON_C4`.
- `client/tf_weapon_data.cpp`: `Targets` skips Equipment (item 3). `client/hud_crosshair.cpp`: item 4.
- `server/gamerules/tf_mode.cpp`: `CBombDefuseMode::CanHavePlayerItem` refuses `weapon_c4` to a non-Rebel (silent). Classic: unchanged answer, so `give c4` and a pickup work.
- `server/weapons.h/.cpp`: `CWeaponBox::TF_IsBomb()`; `CBasePlayerItem::TF_IsBomb()` (virtual, false) used by P15e.
- `server/player.h/.cpp`: `TF_UpdateCarrierBody()` (D4: `pev->body = 1` while a C4 is carried and is not the active item, else 0; called each `PostThink`).
- `server/tf_item_push_server.cpp`: the tag mask (item 2).
- `server/game.cpp`: test-build command `tf_test_c4` (occlusion class of the item and the weaponbox, `TF_IsBomb`, the filter recognising the class).
- `game_shared/weapons/tf_map_filter.cpp`: nothing (it matches the classname; now proven by `TestC4` and the logged runs).
- `server/CMakeLists.txt`, `client/CMakeLists.txt`: new sources.
- `client/tf_weapons_selftest.cpp`: `TestC4`, `TestWeaponIdWidth`; item 2 assertion. `client/tf_accuracy_selftest.cpp`: C4 case in `TestWeaponSustained`. `client/tf_player_anim_selftest.cpp`: C4 case in `TestModelSequences`.
- `TACTICAL_FORCE.md`: "C4 (P15d)".

hl repo
- `content/tactical-force/data/weapons/weapon_c4.json` (ground row only, tuned on screenshots).
- `content/tactical-force/sprites/weapon_c4.txt` (HUD text only).
- `content/tactical-force/tactical-force-cs.fgd` (CRLF): header comment (C4 is not in the armoury list, no CS item), `weapon_c4` PointClass title. **No `armoury_entity` row: CS has no armoury item for the C4 (design D9).**
- `scripts/import-dev-assets.bat`: block "C4 (P15d)", env var `TF_C4_ADDON_DIR`.
- `README.md` dev-assets list; evidence under `plans/.../p15d-c4-weapon/evidence/` (small PNGs and logs); this file; the `game/primext` gitlink bump.

## 3. Test cases

Self-tests (test build only, `#ifdef TF_DEV_TESTS`; commands `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_player_anim_selftest`):
- `TestC4`: registry row (code `c4`, class `weapon_c4`, id 32, HUD `C4`, `Equipment`, `kSemiOnly`, p_ model, weight 0, last-shot -1, hold `c4`); `Resolve( "c4" )`, `Resolve( "weapon_c4" )`, `FindById( 32 )`; ItemInfo slot 4 / position 0 / no ammo / no clip / flags; `WeaponClassName( Equipment ) == "equipment"`; `HidesCrosshair`; asset macros; `tf_npc_weapon::SpecFor( 32 ) == nullptr`; `tf_muzzle_flash::Scale( 32, ... ) == 0`; armoury `FindByClassname` has no C4 row; ground tag round trip for 32; `Targets` has no C4.
- `TestWeaponIdWidth`: every registry id < 64; id 32 survives `& ((1 << 6) - 1)`; the old 5-bit mask would not (the widening is needed); back-weapon `kMaxId` is 31 and refuses 32; ground `kMaxId` is 63 and accepts 32 and refuses 64.
- `TestGroundDataFiles`, `TestGroundModelSingleSource`, `TestWeaponDataFiles`: unchanged code, now see `weapon_c4.json` (ground row present, no back row required).
- `TestWeaponSustained` (C4 case): `SustainedFor( WEAPON_C4 )` equals the defaults; `GetProfile( 32 ) == nullptr`.
- `TestModelSequences` (C4 case): `ref_aim_c4`, `crouch_aim_c4` resolve on terror (and sas when installed).
- Server `tf_test_c4`: `CC4` occlusion class is item; a weaponbox holding it reports `TF_IsBomb`; an empty box does not; `ShouldRemove( "weapon_c4", false, true )` true, `( ..., true, true )` false.

Logged runs (test build, `TF_EXPECT_KIND=test`, own run dir, ports 27415 and 27416; logs and screenshots in `evidence/`):
1. v_ model sequences by eye: idle, draw, drop, arm (clicks heard).
2. SP `fy_dust_c11`: `give c4`, key 5 deploys, Fire shows the bomb-site text, G drops it, the p_ model lies per the ground row (standing and close side screenshots), pickup works; drop while another weapon is carried (the primary or secondary is selected), SP and MP (parity).
3. MP `de_dust2_cz` listen server + second client: a Special Force player walks over a dropped C4 (not picked), a Rebel picks it; the carrier model shows the pack when the C4 is holstered and not when in hand (screenshot as seen by the other client); death drops it; named and unnamed map `weapon_c4` (a temporary map entity via the test build) log lines.
4. Classic mode MP: `give c4` works, a map `weapon_c4` is removed by P15b's filter.
5. Real-build smoke (`build-game.bat x64`): `give c4` in SP, deploy, drop, pick up; listen server join; no `Host_Error`, no `delta` warning.
6. Builds: `scripts\build-game.bat x64` and `... x64 test` clean. No lint step.

## 4. Existing tests touched (as implemented)

All edits are the extension a new registry weapon needs; no check was removed or weakened for the other weapons:
- `TestGroundTag` (`tf_weapons_selftest.cpp`): the `static_assert` and the `MakeTag( 32 ) == 0` check: the ground tag range is 1..63 now (id 32 is valid, 64 is out of range); the back-weapon range stays 31 (static_assert). `TestGroundRows` `SetLoadedRows`: the "ignored" id 32 became 64.
- Registry-wide loops that the C4 (Equipment: no ammo, no back row, no flash class, no reload) is exempt from, each with a P15d comment: DefaultCarry row > 0, back placement row for non-pistols, `ScaleForWeapon` one class row; and the three "one context per registry weapon" lists (`TestBackModelSingleSource`, `TestSelectOnEmptyFlag`, `TestHoldExtRegistry`) gained `CC4WeaponContext`.
- `TestHoldSetsInstalled`: `reload` sequences are not required for Equipment (terror.mdl has `ref_reload_c4` only).
- `tf_trigger_selftest.cpp`: registry row count 14 -> 15 (and the last-shot table gained the C4 row); `tf_npc_selftest.cpp`: the literal hold-extension list gained `c4`.
- New: `TestC4`, `TestWeaponIdWidth`, `TestC4Sustained`, `TestC4Carry`, a C4 row in `TestModelSequences`, server `tf_test_c4`.
Result: all 13 self-test commands pass (904 / 336 / 177 / 75 / 211 / 163 / 505 / 372 / 54 / 127 / 110 / 145 / 19, 0 failed).

## 5. Other

- Database / diagram: none. Environment variables: `TF_C4_ADDON_DIR` (optional, import script only; default `%USERPROFILE%\Downloads\this_cannot_be_god_until_you_relea`; README dev-assets list). No new cvars.
- SP/MP parity: the weapon, drop, pickup and carrier look are shared code in both rules classes; the Rebel-only rule lives in the bomb-defuse mode (MP only by the approved P15b exception); logged runs cover SP and MP including the multi-weapon drop.
- Anti-wallhack: a dropped C4 is a `CWeaponBox` (item class, culled by P13q); a map pickup is a `CBasePlayerItem` (same); the carried one has no model of its own. `TF_IsBomb()` is the hook of P15e/P15i.
- FGD, ground row, back row: as listed above (no back row: slot 5, not Primary).
- Third-party assets: v_c4, p_c4, click, CS sounds and sprites are never committed.
