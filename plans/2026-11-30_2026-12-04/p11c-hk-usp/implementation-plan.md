# P11c — HK USP, .45 ACP ammo, import-dev-assets script: implementation plan

- **Phase:** PLAN ONLY. No code, branches or commits until the human approves.
- **Inputs:** `description.txt` (reviewed, F11.3, criteria 1-17), `architecture-design.md` (ready; section 13 added by
  me in P11a), `../architecture.md`; the fork at `tf-base-11` (`git describe` = `tf-base-11`, P11a and P11b merged).
- **Existing tests touched:** ONE needs a change that the design missed (section 4). **Database impact:** none.
  **New environment variables:** `TF_USP_ADDON_DIR`, `CS_ROOT` (README table), `HL_ROOT` row extended.
- **description.txt gate:** nothing to raise (criteria 3f/3g are in). I do not edit it.

## 0. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p11c-hk-usp` | tag `tf-base-11` | PR into `master` (merge commit), tag `tf-base-12`. |
| `redplane/tactical-force` (`hl`) | `features/p11c-hk-usp` | `main` | gitlink bump, `scripts\import-dev-assets.bat`, `build-game.bat` / `run.bat` hooks, `content\tactical-force\sprites\weapon_hkusp.txt`, `events\hkusp.sc`, `.gitignore` guard, README, this plan with results, text-only `evidence/`. |

Commits end with the Co-Authored-By line. **No Valve, CS or addon file is committed** (the `.gitignore` guard is part of
the PR, and I check `git status` for stray assets before every commit). Engine untouched. I merge my own PRs once the
checks pass.

## 1. Step 0 results (done while planning, read-only)

### 1.1 CS numbers re-verified against ReGameDLL (pin `1f16a7f2...`) and cs16-client (pin `4120cba6...`)

I fetched `wpn_usp.cpp`, `weapontype.h`, `weapons.cpp`, `ammo.cpp`, `ammo.h`, `player.cpp`, `cbase.cpp` ([RGD]) and
`cl_dll/events/event_usp.cpp`, `cl_dll/include/events.h` ([CSC]) at those commits.

**Confirmed, no difference:** `USP_DAMAGE` 34 (`weapons.h:513`); `USP_RANGE_MODIFER` 0.79 (`:515`); distance 4096 and
penetration 1 (`wpn_usp.cpp` `USPFire`); with penetration 1 the `FireBullets3` loop runs once (`iPenetration--` to 0),
so no wall penetration (`cbase.cpp:1364,1428`); damage is `int *= pow( 0.79, d / 500 )`, truncated (`cbase.cpp:1432`), so the
design table 34 / 30 / 26 / 21 / 13 / 4 holds; spread tiers air 1.2, moving 0.225, ducking 0.08, standing 0.1, each
times `(1 - accuracy)`; accuracy start 0.92, per shot `-= (0.3 - dt) * 0.275`, clamp [0.6, 0.92]; reload and deploy set 0.92;
cycle `0.225 - 0.075` = 0.15 s; semi-auto `++m_iShotsFired > 1 -> return`; empty click +0.2 s; recoil `punchangle.x -= 2`;
idle +2.0 s after a shot and +60 s idle animation; `USP_MAX_CLIP` 12, `USP_DEFAULT_GIVE` 12, `USP_WEIGHT` 5,
`MAX_AMMO_45ACP` 100, `AMMO_45ACP_BUY` 12 (`weapontype.h`); `USP_RELOAD_TIME` 2.7; deploy next attack 0.75 s and idle
1.5 s (`weapons.cpp:1509`); hitgroups head x4, chest x1, stomach x1.25, arms x1, legs x0.75 (`player.cpp:722-790`);
dry-fire sound `weapons/dryfire_pistol.wav`, volume 0.8, `CHAN_WEAPON` (`weapons.cpp:1650`).

**Disagreements and clarifications (the design is wrong or silent on these):**

| # | Topic | [RGD] / [CSC] says | Design says | Plan |
|---|---|---|---|---|
| 1 | Hud slot position | `iSlot = 1`, `iPosition = 4` (`wpn_usp.cpp`) | position 0 | Use 0. It is the only weapon in the slot, so the HUD is identical; P11d can renumber. **Confirm.** |
| 2 | Fire sound volume and pitch | `PLAY_EVENT_SOUND` = `EV_PlaySound( ..., CHAN_WEAPON, snd, VOL_NORM (1.0), ATTN_NORM, 0, 94 + rand(0..15) )` (`events.h:59`) | "copy from EV_FireUSP" (left blank) | Volume 1.0, `ATTN_NORM`, pitch `94 + RandomLong( 0, 15 )`. |
| 3 | Shell model | `g_iPShell` = CS `models/pshell.mdl` | HL `models/shell.mdl` | Keep `shell.mdl` (pshell is CS-only and not in the HL base; the CS install could supply it later). Cosmetic. |
| 4 | Muzzle flash | the CSC event calls `EV_MuzzleFlash()` only in the branch it names "silencer on" (`!bparam2` inverted naming), i.e. an unsilenced shot gets no event flash there; the server sets `EF_MUZZLEFLASH` when unsilenced | `SpawnMuzzleflash()` in our event | The addon `v_` model has its own muzzle event 5001. I will not call `SpawnMuzzleflash()` for the local player, to avoid a double flash; E4 checks and I flip it if no flash shows. Cosmetic. |
| 5 | Dry-fire accuracy | `USPFire` updates `m_flAccuracy` before the empty check, so a dry click changes accuracy | "accuracy unchanged on dry fire (P10a D3)" | Keep the P10a deviation D3 (already approved). |
| 6 | Moving tier | `velocity.Length2D() > 0` is the full moving tier at any speed | P10a blends by speed up to 250 u/s | Keep P10a (already approved deviation). |
| 7 | Pickup amount | `ammo_45acp` has no `AddAmmo` in [RGD] (`ammo.cpp:165-178`); the only 12 is the buy size `AMMO_45ACP_BUY` | pickup gives 12 | Use 12 (matches the human's "12 rounds"). |
| 8 | Pickup model | `models/w_9mmclip.mdl` | same | Same. |

### 1.2 The 15 asset hashes (design 6.1) re-checked against the real files today: all 15 match

Addon at `C:\Users\Techbank Software\Downloads\01_usp_compact\czero_addon` (folders `Models`, `Sound`, `GFX`): the three
`.mdl` and five `.wav` hashes match. CS at `C:\Games\Counter-Strike Half-Life Edition` (folders `cstrike`, `cstrike_hd`,
`valve`, `platform`, `update`, `crashes`): `cstrike\sound\weapons\usp_unsil-1.wav`, `dryfire_pistol.wav`,
`cstrike\sprites\640hud1.spr`, `640hud4.spr`, `640hud7.spr` match.

**Where `w_9mmclip.mdl` / `w_9mmclipT.mdl` live.** This CS install **does** have a `valve` folder:
`C:\Games\Counter-Strike Half-Life Edition\valve\models\w_9mmclip.mdl` and `w_9mmclipt.mdl` (a `cstrike\models` copy does
not exist; the file is not in `cstrike`). Their hashes are byte-identical to the Half-Life base at
`D:\Games\valve\models\` (`2afde7ef...` and `18ce87d7...`, equal to the design's pins). Note the CS `valve\sprites\640hud*.spr`
files are **different** from the `cstrike` ones (hashes differ), so the HUD sprites must come from `cstrike\sprites`, as
the design says. The script will read the clip pair from `%HL_ROOT%\valve\models` first (the design's choice, default
`D:\Games`) and fall back to `%CS_ROOT%\valve\models`; the SHA-256 pin decides, so either source gives the same file.
The renamed destination keeps the upper-case `T`: `w_45acpT.mdl` (the engine appends `T.mdl`).

## 2. Changes (fork paths relative to `game/primext/`)

### M1: pure data and shared helpers (no gameplay change; builds and self-tests)

| File | Change |
|---|---|
| `game_shared/weapons/tf_weapon_assets.h` | NEW: the path macros (design 4.1). |
| `game_shared/weapons/tf_ammo.{h,cpp}` | NEW: `AmmoType` table (one row: `45acp`, id 16, ".45 ACP", max 100, `ammo_45acp`, 12, model, `items/9mmclip1.wav`, icon, "45ACP"), `ByName` (case-insensitive), `ById`, `Count`, `At`. |
| `game_shared/weapons/tf_ballistics.{h,cpp}` | NEW: `BulletDef` table (`BULLET_PLAYER_45ACP`: 34, 0.79, 4096), `GetBulletDef`, `DamageAtDistance` (`int( base * pow( mod, d / 500 ))`, d < 0 as 0), `PlayerHitgroupMultiplier`. |
| `game_shared/weapons/tf_loadout.{h,cpp}` | NEW: `DefaultLoadout` returns `{ "weapon_hkusp", "45acp", 24 }`. |
| `game_shared/item_info.h` | `BULLET_PLAYER_45ACP` appended to the `Bullet` enum. |
| `game_shared/weapons/tf_accuracy.cpp` | `kUSP` profile (design 3.1) and the registry row `{ WEAPON_HKUSP, &kUSP }`; the `{0, nullptr}` sentinel row is **removed** (the array now has a real row). Each number carries a `[RGD] file:line` comment from section 1.1. |
| `game_shared/weapons/hk_usp.h` | NEW (constants and `hkusp_e` only in M1: `WEAPON_HKUSP` 16, clip, cycle, reload, deploy). |

### M2: weapon context, server entity, client event, semi-auto

| File | Change |
|---|---|
| `game_shared/weapon_context.{h,cpp}` | `IsSemiAuto()`, `EmptySound()`, `m_fTriggerLatched`; latch cleared on `!IN_ATTACK` (next to the existing `m_flLastFireTime` reset, line ~88), checked before `PrimaryAttack`; `PlayEmptySound` uses `EmptySound()`; a pure helper `NextTriggerLatch( latch, attackHeld, firedThisFrame )` used by `ItemPostFrame` (section 13 note). |
| `game_shared/weapons/hk_usp.cpp` | NEW: `CHKUSPWeaponContext` (design 4.2, 5.1-5.3): `PrimaryAttack`, empty click +0.2 s with latch, `SecondaryAttack() {}`, `Reload` (`DefaultReload( 12, HKUSP_RELOAD, 2.7 )`), `WeaponIdle` (+2.0 s after a shot, idle anim then +60 s), `Deploy` (draw anim, next attack +0.75 s, idle +1.5 s), recoil `AddPlayerPunchangle( -2, 0, 0 )`, no autoaim. No `Holster` override. |
| `server/weapons/weapon_hkusp.{h,cpp}` | NEW entity `weapon_hkusp` (Spawn, Precache: three models, `shell.mdl`, fire and dry sounds, the five baked `CustomOffensive` sounds). |
| `server/server_weapon_layer_impl.cpp` | `FireBullets` uses `GetBulletDef` and `DamageAtDistance` when a def exists. |
| `server/player.cpp` | `TraceAttack` hitgroup factors via `PlayerHitgroupMultiplier` for bullets hitting a player (NPC unchanged); `GetWeaponData` / `client.cpp`: the `iuser2` latch for `IsSemiAuto()` weapons. |
| `client/weapon_predicting_context.cpp` | `WEAPON_HKUSP` case; read and write `iuser2`. |
| `client/events/hkusp_fire_event.{h,cpp}`, `game_event_manager.cpp` | NEW event `events/hkusp.sc`: shoot animation passed in `iparam1`, shell, decals via `FireBullet( BULLET_PLAYER_45ACP )`, sound `TF_WEAPON_FIRE_SOUND( "hk-usp" )`, volume 1.0, pitch 94 + rand(0..15). |

### M3: ammo registry, pickup, loadout

| File | Change |
|---|---|
| `server/weapons.cpp` | `RegisterTFAmmoTypes()` first in `W_Precache` (fills `AmmoInfoArray[16]`); `AddAmmoNameToAmmoRegistry` becomes a check only (logs `unknown ammo`, index -1, never assigns an ID); `MaxAmmoCarry` reads the table; `UTIL_PrecacheOtherWeapon( "weapon_hkusp" )` and `ammo_45acp`; a `developer 2` dump line of `AmmoInfoArray` (E15). |
| `server/player.cpp` | `GetAmmoIndex` from the table; `TF_GiveDefaultLoadout` (weapon, then `GiveAmmo( 24, "45acp", 100 )`); impulse 101 gives `weapon_hkusp` + ammo + one `ammo_45acp`. |
| `server/entities/ammo_45acp.{h,cpp}` | NEW pickup (`AddAmmo` gives 12, stays on the ground at the 100 cap). Not on the filter list. |
| `server/gamerules/singleplay_gamerules.cpp`, `multiplay_gamerules.cpp` | call `TF_GiveDefaultLoadout` from `PlayerSpawn` (MP always, even with `game_player_equip`); SP only on a new game (not on changelevel or restore). |

### M4: tests, docs (fork)

| File | Change |
|---|---|
| `client/tf_accuracy_selftest.cpp` | **One existing case changes (section 4)** plus new USP cases (3.1). |
| `client/tf_weapons_selftest.cpp` | New cases (3.2), registered in the existing command. |
| `TACTICAL_FORCE.md` | the USP, the ammo table, the asset convention. |

### hl repo (after the fork tag)

| File | Change |
|---|---|
| `scripts\import-dev-assets.bat` | NEW. Reads only; writes only under `dist\<arch>\tactical-force\`. For each of the 15 rows: skip with a message if the file is missing (exit 7 at the end), verify SHA-256 with `certutil`, copy and rename only on a match (mismatch: skip, exit 6), exit 0 when all 15 are in place, 1 on bad usage. The ammo pair is searched in `%HL_ROOT%\valve\models`, then `%CS_ROOT%\valve\models`. It never writes to the source folders; it runs nothing from them. Defaults: `TF_USP_ADDON_DIR` = `%USERPROFILE%\Downloads\01_usp_compact\czero_addon`, `CS_ROOT` = `C:\Games\Counter-Strike Half-Life Edition`, `HL_ROOT` = `D:\Games`. |
| `scripts\build-game.bat`, `scripts\run.bat` | `build-game.bat` calls the import at the end and prints `WARNING: dev assets not imported (see scripts\import-dev-assets.bat)` on a non-zero exit **without failing the build**; `run.bat` prints the same warning when `models\weapons\hk-usp\v_hk-usp.mdl` is missing, then starts. |
| `content\tactical-force\sprites\weapon_hkusp.txt`, `content\tactical-force\events\hkusp.sc` | NEW (our own text; the `.sc` is a one-line placeholder so MP clients validate the event resource). |
| `.gitignore` | guard block for the five asset folders (design 6.2). |
| `README.md` | the USP and ammo, the asset import, the Environment Variables table (two new rows, `HL_ROOT` extended), the accuracy profile list (USP). |

## 3. Test cases

### 3.1 `tf_accuracy_selftest` (client, `TF_DEV_TESTS`), new cases
- `GetProfile( 16 )` is non-null, Pistol, named "USP"; 0..15 and 17..31 are null; -1 and `MAX_WEAPONS` are null.
- The four tiers, resting (0.0080 / 0.0064 / 0.0180 / 0.0960) and maximum (0.0400 / 0.0320 / 0.0900 / 0.4800), 1e-4.
- The 10-shot sequence at 0.15 s: 0.0080, 0.0121, 0.0162, 0.0203, 0.0244, 0.0285, 0.0326, 0.0367, then 0.0400 from shot 9.
- Recovery after a 9-shot burst: 0.732 s is partial (between 0.008 and 0.040), 1.464 s is 0.0080 (1e-4).
- Frame-rate independence at 30, 60, 144 and 1000 Hz stepping (0.001).

### 3.2 `tf_weapons_selftest`, new cases
- `tf_ammo::ByName( "45acp" )` and `( "45ACP" )`: id 16, max 100, pickup 12, `ammo_45acp`, ".45 ACP"; `"9mm"`, `"buckshot"`, `""`,
  `nullptr` give nullptr. `ById( 16 )` is `45acp`; 0, 1..12, 15, 17, 32, -1 give nullptr.
- Table integrity: ids in [16, 32), unique ids and names, each `pickupClass` starts with `ammo_` and is **not** on the
  map-filter list, `maxCarry` > 0.
- `GetBulletDef`: 45ACP gives 34 / 0.79 / 4096; `BULLET_PLAYER_9MM`, `BULLET_NONE`, -1, 999 give nullptr.
- `DamageAtDistance`: 0 gives 34; 250 gives 30; 500 gives 26; 1000 gives 21; 2000 gives 13; 4096 gives 4; negative gives 34.
- `PlayerHitgroupMultiplier`: GENERIC 1, HEAD 4, CHEST 1, STOMACH 1.25, arms 1, legs 0.75, unknown 10 gives 1.
- `DefaultLoadout`: count 1, `weapon_hkusp`, `45acp`, 24; its ammo name resolves with `ByName`.
- Path macros: the exact strings for model, fire sound, ammo model; every path is shorter than 64 chars (including the
  `w_45acpT.mdl` name).
- `hkusp_e`: `HKUSP_DRAW == 6`, `HKUSP_INSPECT == 7`.
- Filter: `Find( "weapon_hkusp" )` and `Find( "ammo_45acp" )` give nullptr.
- **Semi-auto latch (section 13 of the design), pure function `NextTriggerLatch( latch, attackHeld, fired )`:**
  held and fired sets 1; held with latch 1 and not fired keeps 1 (still held after the 0.15 s cycle: no new shot);
  released clears to 0 from 0 and from 1; a fresh press after release with latch 0 is allowed to fire; fired without
  hold (scripted) still sets 1.

### 3.3 Smoke evidence (logs in `evidence/`; screenshots in `.tools\p11c\`, not committed)
Method as P10a and P11a/b: dev build, a de_crossfire copy as the test map (only de_crossfire is installed), each game
instance in its own install folder, at most two instances. Section 13 items are explicit cases:

| ID | Run | Pass condition |
|---|---|---|
| E1 | release and `TF_DEV_TESTS` builds | clean |
| E2 | all self-tests (accuracy, weapons, crosshair, minimap) | all PASS, counts reported (crosshair 72, minimap 48 unchanged) |
| E3 | `import-dev-assets.bat x64` twice; then against a scratch copy with one file changed; sources hashed before and after | first: 15 files, exit 0; second: exit 6 and that file skipped; the sources unchanged; a run with `HL_ROOT` pointing nowhere finds the ammo pair under `CS_ROOT\valve` |
| E4 | SP spawn: 12 / 24, key 2, draw, one shot per press, 13 presses then one dry click each, auto reload 2.7 s, no inspect, fire sound is `hk-usp.wav` (`s_show 1`) | as listed; HUD icon and weapon select sprite show |
| E4a (sec. 13) | `+attack` held more than 1 s with 12 loaded | exactly one bullet (clip 12 to 11); release and press again gives one more |
| E4b (sec. 13) | `+attack` held on an empty magazine | one dry click, not repeated |
| E4c (sec. 13) | `+attack2` held and tapped | no shot, no animation, no ammo or clip change, no spread change (`TFSPREAD` shows no new line) |
| E5 | scripted presses at 0.15 s and 0.1 s | interval never below 0.15 s |
| E6 | P10a E3/E4 style: first shots standing, ducking, walking, running, airborne; a 12-shot burst; pauses 0.73 s and 1.5 s | spreads equal section 3.1 (0.001); recovery partial, then resting |
| E7 | second client at 100, 500, 1000, 2000 units; body, head, leg hits | 34 / 26 / 21 / 13; head x4; legs x0.75; stomach x1.25 |
| E8 | `punchangle.x` per shot | -2 per shot, decaying |
| E9 | listen server, second client firing with `cl_lw 1` and `cl_lw 0` | predicted and server `TFSPREAD` match (0.001); no double shots; the latch (E4a-c) also holds under prediction in both modes |
| E10 | `thirdperson`; `give weapon_hkusp` on the floor | `p_` model in hand, `w_` model on the floor (R1 risk: bone merge) |
| E11 | rename the weapon and ammo asset folders away; SP and listen server with a second client | no `Host_Error` (otherwise apply the `!` optional precache and report); `run.bat` prints the warning |
| E12 | after E4 | the `.tbn` cache file exists or its absence is logged as harmless |
| E13 | `give ammo_45acp` at 24 reserve, again at 100; HUD | 24 to 36 with the sound; at 100 nothing is taken and the box stays; `.45` icon in the ammo counter and pickup history |
| E14 | `ent_create ammo_45acp` in the world | `w_45acp` is textured (the `T` file found after the rename) |
| E15 | `developer 2` at map start | the ammo dump shows `45acp` at 16; no `unknown ammo` |
| E16 | `impulse 101`, respawn in SP and MP | USP 12 / 24 each time; impulse 101 adds ammo up to 100 |

Anything that cannot be exercised here (no real HL maps; no brush-based checks) goes in `evidence/NOT-VERIFIED.txt`.

## 4. Existing tests that must change (needs your confirmation)

The design says "none", but one P11a case cannot stay as written:
- `client/tf_accuracy_selftest.cpp`, `TestGetProfile`, case **"GetProfile ids 0..31 -> nullptr (empty registry after P11a)"**.
  After P11c, id 16 has a profile, so this case fails by construction. P11a's own plan said "P11c adds the USP case".
  Change: the same loop over 0..31, expecting null except 16, which must be the USP; the name becomes "GetProfile ids
  0..31 -> nullptr except 16 (USP)". The three other cases in that function (`-1`/`MAX_WEAPONS`, fixtures, dev override
  on id 7) stay. I will not touch any other expected value. This is my own P11a test; I ask for your OK because the rule
  says existing tests change only with confirmation.

No other test changes: `tf_weapons_selftest` already asserts `weapon_hkusp` and `ammo_45acp` are not filtered;
`tf_crosshair_selftest` and `tf_minimap_selftest` do not depend on the registry (the `tf_test_profile` dev command uses
`GetProfile` as a source only).

## 5. Risks and open points
- **R1 (design):** the third-person `p_` model (bone merge) may be misplaced; E10 decides, a fix would be a follow-up.
- **Import hook:** the build must still succeed with no assets (warning only); E3 and E11 cover it.
- **Disagreement 1 and the hud slot position** need your OK (section 1.1); items 3 and 4 are cosmetic and I will report
  what I see.
- **Real HL maps are not installed**, so SP checks run on the de_crossfire test map.
- **Asset handling:** I will not read or modify the downloaded addon beyond hashing and copying into `dist\`; nothing from
  `C:\Games\...` or the Downloads folder enters git.

## 6. Approval needed
1. The change to the P11a case in `tf_accuracy_selftest` (section 4).
2. The HUD slot position 0 instead of CS's 4 (section 1.1, row 1).
3. The ammo-model source order: `HL_ROOT\valve\models`, then `CS_ROOT\valve\models`.

## 7. Result (phase 2, 2026-11-28)

- Fork PR redplane/PrimeXT#12 merged, tag `tf-base-12`. This hl PR bumps the gitlink and adds the import script, hooks,
  HUD list, `.gitignore` guard and README.
- Self-tests (dev build): `tf_accuracy_selftest` 86/0 (78 before), `tf_weapons_selftest` 44/0 (21 before),
  `tf_crosshair_selftest` 72/0, `tf_minimap_selftest` 48/0. Release and dev builds clean.
- Smoke: E1-E16 summarised in `evidence/`; gaps in `evidence/NOT-VERIFIED.txt`.
- Deviations: the ammo box AddAmmo compares counts (GiveAmmo returns the index even when full); `TFSHOT` and `TF ammo`
  developer 2 log lines were added (also compiled in release, printed only at `developer 2`) to make the smoke checks
  observable; the model's muzzle-flash event is used instead of `SpawnMuzzleflash()` (as planned); an `HL_ROOT` fallback to
  `CS_ROOT\valve\models` in the import script as approved; tf_semiauto.h holds the pure latch helper.
