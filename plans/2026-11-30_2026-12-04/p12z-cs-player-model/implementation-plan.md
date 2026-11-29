# P12z - CS player model (terror.mdl), ak47 set for rifles, `rifle` set while scoped: implementation plan

Phase: PLAN ONLY (nothing implemented). Design: `architecture-design.md`. Human approved the design and OQ-Z1..Z6 on 2026-11-30:
OQ-Z1 `rifle` = scoped set; OQ-Z2 snipers use `ak47` until zoomed; OQ-Z3 pistols/M3 keep `onehanded`/`shotgun`, no reload change;
OQ-Z4/Z6 defaults; OQ-Z5 team play removed by P13a.

## Branch / PR plan

1. **Order:** P13a merges first and takes `tf-base-50`. P12z starts only after that tag exists.
2. Fork `redplane/PrimeXT`: branch `tf/p12z-cs-player-model` from `tf-base-50` (P13a's tag; if P13a is not tagged yet, I wait,
   or branch from `tf-base-49` and rebase onto the tag before the PR). PR into the fork's `master`, merge, tag **`tf-base-51`**.
3. `hl`: branch `features/p12z-cs-player-model` from `main` (after the P13a hl PR is merged), PR into `main`, ready for review.
   Contents: gitlink bump to `tf-base-51`, `scripts/import-dev-assets.bat`, this plan, `evidence/`. No FGD change (no new weapon).
4. Never committed: `terror.mdl`. Source `C:\Users\Techbank Software\Downloads\Counter Strike RED\...\cstrike\models\player\terror\terror.mdl`
   (SHA-256 `77429810fbee2efa2fa796871832ddfcbebf0eb7b6e9846f030309f1a8235fa0`), installed only via `scripts\import-dev-assets.bat`.

## Overlap with P13a (rebase risk)

P13a changes (per its design): `server/gamerules/{gamerules.*,multiplay_gamerules.cpp}`, `server/game.*`, `server/client.cpp`,
`server/world.cpp`, `TACTICAL_FORCE.md`; it deletes `teamplay_gamerules.*`. P12z overlap:
- `server/client.cpp` (**real overlap**): P13a edits lines ~62 (`extern int g_teamplay`), 343, 654 (`if ( g_teamplay )` in `ClientUserInfoChanged`)
  and 825. P12z edits `set_suicide_frame` (~72), `ClientPrecache` (~929), `ClientPutInServer`, and the end of `ClientUserInfoChanged`
  (adjacent to the 654 hunk). I branch from P13a's tag, so no conflict, but P13a's rewrite of `ClientUserInfoChanged` decides where my
  `TF_ForcePlayerModelKey` call goes: I will read the post-P13a function first.
- `TACTICAL_FORCE.md`: both add a section (trivial conflict if parallel).
- `server/player.cpp`: P13a does not list it (it only reads lines ~1435, 3203 for `m_szTeamName`); no overlap expected. `gamerules/*` and `game.*`: none for P12z.
- `hl` repo: P13a touches `content/tactical-force/{settings.scr,tactical-force-cs.fgd}`; P12z touches `scripts/import-dev-assets.bat` only. No overlap.

## Changes (exact paths)

Fork `game/primext/`:
- NEW `game_shared/weapons/tf_player_anim.h`, `tf_player_anim.cpp`: `kPlayerModelName/Path`, `kRunGaitSpeed` 135, `kTorsoYawRange` 90,
  `AnimSet` table (Rifle/MarksmanRifle/SniperRifle = `{ "ak47", "rifle", true }`, Pistol/Shotgun = null), `ForClass`, `Resolve`,
  `Gait`/`PickGait`/`GaitActivity`, `TorsoYawBlend`. Pure, no engine dependency (CMake globs `game_shared/weapons/*.cpp`, no CMake edit).
- `game_shared/weapon_context.{h,cpp}`: `virtual bool IsAimingScoped() const` (false), `PlayerAnimExtension( deployExt )`, and
  `player->SetAnimation( PLAYER_RELOAD )` in `DefaultReload` (server half) when the class' `AnimSet::reloadAnim`.
- `game_shared/weapons/tf_scoped_weapon.{h,cpp}`: `IsAimingScoped() override` = `IsZoomed() || m_fResumeZoom`.
- `game_shared/weapons/{awp,ar10,aug_a2,famas_g2}.cpp`: `DefaultDeploy` extension string becomes `"ak47"`.
- `server/player.{h,cpp}`: `PLAYER_RELOAD` appended to `PLAYER_ANIM`; `SetAnimation` per design 4.4 (ACT_RELOAD branch, reload/shoot hold rules,
  missing-name log-once and keep-current, jump keeps the upper-body sequence with the leg gait via `PickGait`, gait threshold 135, idle = `idle1`);
  `CurrentAnimExtension()` (+ non-saved last-value member, `TFPANIM ext=a->b zoomed= resume=` log); `Spawn` (`SET_MODEL( g_pszTfPlayerModel )`,
  `body = 0`, `blending[1] = TorsoYawBlend( 0 )`, `TFPLAYERMODEL spawn` log); `TF_ForcePlayerModelKey` (+ declaration, `extern g_pszTfPlayerModel`).
- `server/animating.cpp` (`StudioGaitFrameAdvance`): write `pev->blending[1] = TorsoYawBlend( flYaw )` directly for players (also on the early-return path).
- `server/client.cpp`: `ClientPrecache` (precache terror if `pfnGetFileSize > 0` else fallback + `TFPLAYERMODEL missing` log), `g_pszTfPlayerModel`,
  `set_suicide_frame` compares against it, `ClientPutInServer` and `ClientUserInfoChanged` call `TF_ForcePlayerModelKey` (unconditional in MP, no-op on fallback).
- `client/render/gl_studio_init.cpp` (~208): force `body = 1` only when the drawn model is `models/player.mdl`.
- NEW `client/tf_player_anim_selftest.cpp`; `client/CMakeLists.txt` (add after `tf_trigger_selftest.cpp`); register the command where the other self-tests are registered.
- `TACTICAL_FORCE.md`: section "Player model and animation sets".

`hl`: `scripts/import-dev-assets.bat` (new block, `TF_PLAYER_MODEL_DIR`, one `:row` for `terror.mdl` -> `models\player\terror\terror.mdl` with the SHA above,
header comment, totals 108 -> 109, CRLF kept; checked with `file`), gitlink, `plans/.../p12z-cs-player-model/{implementation-plan.md,evidence/}`.

Entities/DTOs/endpoints/migrations: none. No new cvar.

## Test cases (new, `tf_player_anim_selftest`, `TF_DEV_TESTS`; PASS/FAIL per case + summary)

- `TestClassRows`: Rifle/MarksmanRifle/SniperRifle -> `{ak47, rifle, true}`; Pistol, Shotgun -> null; out-of-range class -> null; each registry weapon
  (FAMAS/AUG/AWP/AR-10 non-null; USP/Colt/M3 null).
- `TestResolve`: null set -> deployExt; null set + null ext -> `""`; set not scoped -> `ak47`; scoped -> `rifle`; set with `scoped = nullptr`, scoped -> hip.
- `TestPickGait`: ducking at 0 -> CrouchIdle, 0.1 -> CrouchMove; standing 0 -> Idle, 0.1 -> Walk, 134.9 -> Walk, 135 -> Walk, 135.1 -> Run, 250 -> Run;
  airborne 1 -> Jump, 2 -> LongJump (also ducking, wins over speed); `GaitActivity` of every enum value.
- `TestTorsoYawBlend`: 0 -> 128; +90 -> 0; -90 -> 255; +45 -> 64; -45 -> 191 (+-1); +120 -> 0; -180 -> 255 (clamp); NaN -> 128.
- `TestScopedAim` (live contexts): AWP FOV 0/resume 0 -> not scoped, ext `ak47`; FOV 40 -> scoped, `rifle`; FOV 0 + resume 1 -> scoped; after `Holster()` -> not scoped;
  same for AR-10 and AUG; FAMAS never scoped; USP returns `onehanded`; id with no registry row returns deployExt.
- `TestModelSequences` (live; SKIP if the model is not installed): names {ref,crouch}x{aim,shoot,reload}x{ak47,rifle} and {ref,crouch}x{aim,shoot}x{onehanded,shotgun} exist;
  ak47/rifle aim+shoot have 9 blends; gait activities each resolve; `deep_idle` absent.
- Branch coverage: every `if`/table branch of the pure functions above is hit; untestable-by-unit paths (server `SetAnimation`, `Spawn`, precache fallback, renderer body rule)
  are covered by in-game checks G3-G10 of the design (SP + listen server, `developer 2` logs, screenshots), because the self-tests run only in the client DLL.
- Gates: clean x64 release + dev builds (`scripts\build-game.bat`), every existing self-test suite 0 failed, `scripts\smoke-map.bat fy_dust_c11 60` no `Host_Error`,
  import run `109 of 109` with hash match and a clean `git status`, then G3-G11 including listen server with a second client.

## Existing tests touched

None (design 8.2: `tf_trigger_selftest.cpp` passes `"bow"`/`"mp5"` to `DefaultDeploy` but asserts nothing on it). If any needs a change I stop and ask.

## Database / environment

No database. New optional env var `TF_PLAYER_MODEL_DIR` (import script only): add to the README Environment Variables table and the script header
(name, purpose, optional, default `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\terror`,
example `D:\cs\cstrike\models\player\terror`). No secrets.

## Risks I will watch

R-Z1 yaw column sign/order (G4; one-line swap in `StudioGaitFrameAdvance` if transposed); R-Z3 CS reloads are 3.0 s, pose drops when `m_fInReload` clears;
destination path `models/player/terror/terror.mdl` is a documented exception to the weapon-asset naming rule (the engine's MP lookup needs it).

## Implementation result (added after the build; the plan above was approved on 2026-11-30)

- Fork PR redplane/PrimeXT#51 merged (master `2c5f1c3`), tagged `tf-base-51` (branched from `tf-base-50`, P13a's tag).
- **Deviation from the design (found in the first SP run):** `TF_ForcePlayerModelKey` applies in single-player too, not only in multiplayer. With `developer` set the stock
  engine also uses the `model` userinfo key in SP (default `gordon`, whose `models/player/gordon/gordon.mdl` exists in the HL install), so the HL model was drawn with terror's
  sequence numbers (and `Couldn't create instance for entity 1` was logged). Forcing the key everywhere fixes both. The task description's "SP and MP" is unchanged.
- Self-tests (dev build, SP fy_dust_c11): weapons 421, accuracy 262, scope 117, crosshair 184, minimap 48, hud 147, trigger 304 (all 0 failed, same counts as before), new
  `tf_player_anim_selftest` 45 passed, 0 failed, 0 skipped (TestModelSequences ran: the model is installed). `evidence/selftests.txt`.
- Clean x64 release (`scripts\build-game.bat`) and dev builds. Release smoke `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights`: logcheck OK, no `Host_Error`.
- In game (`evidence/runs.txt`): SP spawn `TFPLAYERMODEL spawn ... seqs=111`; FAMAS `onehanded->ak47`; AWP/AR-10 zoom `ak47->rifle zoomed=1`, the scoped shot keeps `rifle`
  through the resume, unzoom and reload go back to `ak47`; reload logged; fallback run (terror.mdl renamed away): `TFPLAYERMODEL missing ... fallback=models/player.mdl`, no
  Host_Error; save/load keeps the set (`-->ak47` after load); listen server with a second client: `TFPLAYERMODEL key model=terror client=1` and `client=2` (client B had
  `model gordon` set before connecting), both players drawn as the CS terrorist with no backpack.
- `scripts\import-dev-assets.bat x64`: `108 of 109` (the one file not copied is the user-modified `fy_dust_c11.bsp`, expected hash mismatch); `terror.mdl` hash matches the pin.
- Not verified in game (stated honestly): the p_ weapon model in the hands could not be judged from the behind-the-player third-person camera (no side camera commands in
  this client); a live `model` cvar change on client B mid-session (only the pre-connect value was checked); G8 hit groups; `cl_lw 0` observation. The yaw-column sign (R-Z1)
  looks right from behind while standing/crouching, but strafing was not judged from a side view. Screenshots are not committed (size); the logs are.
- With the fallback HL model the rifles log `TFPANIM missing seq=ref_aim_ak47` once each and keep the current sequence (HL's player.mdl has no ak47 set).
- README: `TF_PLAYER_MODEL_DIR` in the Environment Variables table, import count 108 -> 109.
