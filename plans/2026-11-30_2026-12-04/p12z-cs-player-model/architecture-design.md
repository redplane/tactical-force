# P12z — CS player model (terror.mdl), the ak47 set for every rifle, a scoped set while zoomed: architecture design

- **Task:** P12z (`plans/2026-11-30_2026-12-04/p12z-cs-player-model/`). The human sent the requirement straight to the
  architect (no product-owner pass). `description.txt` was written by the architect and only restates the human's words.
- **Feature ID:** none assigned. Suggested F12.21 "CS player model and animation sets". It touches P11o/P12q (scope
  framework), P12r (AUG), P12s (AR-10), P11p (CS move speed) and the weapon registry's `WeaponClass` (P12q).
- **Depends on (as merged):** P12q (`CScopedWeaponContext`, `tf_scope`, `WeaponClass`), P12r, P12s, P12t, **P12y
  (`tf-base-49`)**. The fork branch is `tf/p12z-cs-player-model` from the latest `tf-base-N`. It is tagged with the next
  free `tf-base-N` after the merge (`tf-base-51` if P13a merges first as recommended, otherwise `tf-base-50`). Then the
  `hl` PR `features/p12z-cs-player-model` (gitlink bump, import script).
- **Related:** **P13a** (`p13a-remove-teamplay`, its own task) removes team play (the human, 2026-11-30). P12z does not
  depend on it: it forces the `terror` model key unconditionally in multiplayer, and either task can merge first.
- **Status:** **ready: design approved by the human 2026-11-30 ("approve all")**; OQ-Z1..Z6 resolved (§11).
  No existing test changes (§8.2).
- **Author:** architect agent, 2026-11-30. No production code written. Read (read only) at `tf-base-49`:
  `server/player.{h,cpp}` (`SetAnimation` 722-890, `PostThink` 2405-2450, `Spawn` 2652), `server/animating.cpp`
  (`StudioGaitFrameAdvance` 89-176, `SetBlending` 343), `server/animation.cpp:537-575`, `server/client.cpp` (60-80,
  614-675, 929), `server/gamerules/teamplay_gamerules.cpp:160-330`, `game_shared/weapon_context.{h,cpp}`
  (`DefaultDeploy` 320, `DefaultReload` 344), `game_shared/bone_setup.cpp:1820-1960` (9-way blend),
  `game_shared/weapons/{tf_scoped_weapon,tf_scope,tf_weapon_registry,awp,ar10,aug_a2,famas_g2}.{h,cpp}`,
  `client/render/gl_studio_draw.cpp` (430-640, 1180-1300), `client/render/gl_studio_init.cpp:180-215`,
  `engine/xash3d-fwgs/ref/gl/gl_studio.c:2335-2375` (read only, not edited), `dist/x64/tactical-force/delta.lst`,
  `scripts/import-dev-assets.bat`. The model was parsed read only (`evidence/tools/*.py`, run with `python -I`, the path
  passed as an argument).

## 1. Goal

Every player is drawn with Counter-Strike's `terror.mdl` in single-player and multiplayer. A rifle (Rifle, MarksmanRifle and
SniperRifle classes) uses the CS `ak47` sequence set for aim, shoot and reload, standing and crouched. A scoped rifle switches
to the CS `rifle` set while the player is zoomed. The upper and lower body split, the pitch blend and the torso twist work
with CS's 9-way blends.

## 2. Findings

### 2.1 The model (`evidence/terror-mdl-sequences.txt`)

- `terror.mdl`, IDST v10, SHA-256 `77429810fbee2efa2fa796871832ddfcbebf0eb7b6e9846f030309f1a8235fa0`, 1 743 128 bytes.
  The 3 textures are inside the file and there is one sequence group, so there is no `terrorT.mdl` and no `terror01.mdl`.
  The folder holds only this file.
- 33 bones (the HL biped names: `Bip01`, `Bip01 Pelvis`, `Bip01 Spine`… `Bip01 R Hand`), 21 hitboxes, 2 attachments,
  **0 bone controllers**, 111 sequences. There are 2 body parts: `studio` (1 model) and **`backpack` (2 models; model 1 is
  the C4 pack)**.
- Weapon sets (`{ref,crouch}_{aim,shoot,reload}_<ext>`): `carbine`, `onehanded`, `dualpistols`, `rifle`, `mp5`,
  `shotgun`, `m249`, `ak47`, `shieldgun`; aim/shoot only: `grenade`, `knife`, `shieldgren`, `shieldknife`, `c4`,
  `shielded`. There is no `sniper`, `awp` or `m4a1` set: in CS the AWP, Scout, SG550 and M4A1 all use `rifle` (OQ-Z1).
- Aim and shoot sequences: **9 blends**, blend axis 0 = XR −90…90, blend axis 1 = none. Reload sequences: 1 blend.
  Aim sequences: 2 frames, looping. Shoot: 5-6 frames, not looping, 1 event. Reload: `ak47` 91 frames at 30 fps (3.0 s),
  `rifle` 91 frames (3.0 s).
- Gait and full-body sequences, by activity: `idle1` ACT_IDLE, `crouch_idle` ACT_CROUCHIDLE, `walk` ACT_WALK (64 u/s
  linear movement), `run` ACT_RUN (150), `crouchrun` ACT_CROUCH (75), `jump` ACT_HOP, `longjump` ACT_LEAP, `swim`
  ACT_SWIM, `treadwater` ACT_HOVER, deaths (`death1-3`, `head`, `gutshot`, `left`, `back`, `right`, `forward`) on the HL
  death activities. **There is no `deep_idle`** and no `crouch_walk`: CS's crouch gait is `crouchrun`.

### 2.2 How the player model is chosen today

- Server: `CBasePlayer::Spawn` (`player.cpp:2652`) does `SET_MODEL( "models/player.mdl" )` and stores
  `g_ulModelIndexPlayer`. `ClientPrecache` (`client.cpp:929`) precaches only `models/player.mdl`.
  `set_suicide_frame` (`client.cpp:72`) compares `pev->model` with `"models/player.mdl"`.
- Client renderer (`gl_studio_init.cpp:199`) asks the engine `IEngineStudio.SetupPlayerModel( index )`. Stock FWGS
  (`gl_studio.c:2339`) returns `models/player/<info.model>/<info.model>.mdl` **only in multiplayer, with `developer` set,
  or in the menu preview**; otherwise it returns the entity's own model (`pev->model`). If the file is missing it falls back
  to the entity's model too.
- So SP draws `pev->model` and MP draws the userinfo `model` key. Both must name the same file. Otherwise the server picks
  sequence numbers from one model and the client draws another, which gives wrong poses.
- `gl_studio_init.cpp:208-209`: in MP, when the drawn model equals the entity model, the client forces `body = 1` (the HL
  "force helmet" hack). On `terror.mdl`, body 1 selects **backpack model 1, the C4 pack**: every MP player would wear a bomb.
  This must be changed.
- Teamplay (`teamplay_gamerules.cpp`) uses the `model` key as the team name and writes it back with `SetClientKeyValue`.
  **P13a removes team play** (the human, 2026-11-30), so P12z need not protect it.

### 2.3 How animation works today (HL code, server-side)

- `m_szAnimExtention` (`player.h:270`, saved) is written only by `CBaseWeaponContext::DefaultDeploy` (server half). Today
  the AWP and AR-10 pass `"bow"`, the AUG and FAMAS `"mp5"`, the M3 `"shotgun"`, and the USP and Colt `"onehanded"`.
  `terror.mdl` has every one of these except `bow`.
- `SetAnimation` builds `ref_|crouch_` + `aim_|shoot_` + ext. There is **no `PLAYER_RELOAD`** in the `PLAYER_ANIM` enum,
  so no weapon plays a third-person reload. When a name is missing it uses sequence 0 (`dummy` on `terror.mdl`).
- Jump (`ACT_HOP`/`ACT_LEAP`) plays as a full-body sequence with `gaitsequence = 0`. On `terror.mdl` the arms would leave
  the rifle (the `p_` model follows the hand bone).
- Gait: crouched → `ACT_CROUCHIDLE`/`ACT_CROUCH`; `speed > 220` → `ACT_RUN`; moving → `ACT_WALK`; still → `"deep_idle"`.
  `deep_idle` is missing on `terror.mdl` (−1, which the client clamps to 0 = no gait). 220 is above most CS rifle speeds
  (AWP 210, P11p), so a running AWP player would show the walk gait.
- `PostThink` calls `SetAnimation( PLAYER_IDLE | PLAYER_WALK )` **every frame**, then `StudioGaitFrameAdvance()`, which:
  - turns the whole model to the gait yaw (`pev->angles[YAW] = m_flGaitYaw`);
  - twists the torso back toward the view through **bone controllers 0-3**, but `terror.mdl` has no controllers, so the
    torso would not twist;
  - sets the pitch with `SetBlending( 0, angles.x * 3 )`. This maps onto the −90…90 range of the CS sequences, as CS's own
    `StudioPlayerBlend` does;
  - leaves `blending[1]` untouched. It stays 0.
- Blending: PrimeXT's `CStudioBoneSetup` **does implement the GoldSrc 9-way blend** (`bone_setup.cpp:1873`). It is a 3×3
  grid: `blending[0]` picks the row (pitch: up, middle, down) and `blending[1]` picks the column (yaw: the torso twisted
  left, centre, right). The server's hitbox setup (`Server_GetBlendingInterface`) uses the same code. With `blending[1] = 0`
  every CS aim pose would use the **outermost torso-twist column**. CS's client fills the yaw column from
  (view yaw − gait yaw), and we must do the same.
- Upper/lower split: the client (`gl_studio_draw.cpp:1263-1286`) lays the gait sequence over the bones from `Bip01` and
  `Bip01 Pelvis` down the legs and stops at `Bip01 Spine`, which is the same rule as CS. `terror.mdl` has those exact bone
  names, so **the split works unchanged**. `gaitsequence` (8 bits), `blending[0..1]` and `fuser1` (the gait frame) are
  already networked for players (`delta.lst:158-190`). `sequence` has 16 bits, enough for 111.

### 2.4 Zoom state today

- "Zoomed" means `tf_scope::IsZoomedFov( player FOV )` (0 < fov < 90). `CScopedWeaponContext::IsZoomed()` wraps it.
  FOV changes come from `SecondaryAttack` (toggle), `Holster`, `ScopedDeploy`, `ScopedReload`, `ScopedShot` and the resume
  in `ItemPostFrameBegin`.
- **Order inside a scoped shot:** the AWP and AR-10 call `ScopedShot()` (FOV → 0, `m_fResumeZoom = 1`) **before**
  `SetAnimation( PLAYER_ATTACK1 )` (`awp.cpp:176-189`). If the animation read only the FOV, a scoped shot would play the hip
  `ref_shoot_ak47`. While the resume is pending the shooter is still "on the scope" (cycling the bolt). Every rifle calls
  `ScopedReload()` before `DefaultReload()`, so a reload starts unzoomed with the resume cleared.

## 3. Database / API / environment

- **Database changes:** none. Save/restore: `m_szAnimExtention` stays saved. No new saved field: the resolved extension
  is derived each time (§4.3).
- **API changes:** none (no HTTP API). Game protocol: no new event and no `delta.lst` change. `pev->blending[1]` already
  goes over the network.
- **Environment variables:** one new optional variable for the import script:

| Name | Purpose | Required | Default | Example | Read by | Validation |
|---|---|---|---|---|---|---|
| `TF_PLAYER_MODEL_DIR` | the folder holding `terror.mdl` | optional | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\models\player\terror` | `D:\cs\cstrike\models\player\terror` | `scripts\import-dev-assets.bat` | the existing `:row` helper: the file must exist and match the pinned SHA-256, or it is skipped with exit 7/6 |

  No cvar. No secrets involved.

## 4. Design

### 4.1 The player model (server, SP and MP)

- New pure constants in `game_shared/weapons/tf_player_anim.h`, compiled into both DLLs:
  `kPlayerModelName = "terror"` and `kPlayerModelPath = "models/player/terror/terror.mdl"`. The file follows the CS
  layout, so the MP userinfo path rule of the stock engine finds it.
- `ClientPrecache`: if `g_engfuncs.pfnGetFileSize( kPlayerModelPath ) > 0`, precache it and set a server global
  `g_pszTfPlayerModel = kPlayerModelPath`. Otherwise use `"models/player.mdl"` and log once
  `TFPLAYERMODEL missing path=… fallback=models/player.mdl`. This way a dev install where nobody ran the import still loads
  with no `Host_Error`. `models/player.mdl` stays precached because it is the fallback.
- `CBasePlayer::Spawn`: `SET_MODEL( g_pszTfPlayerModel )` (it was `"models/player.mdl"`), `g_ulModelIndexPlayer` as before,
  `pev->body = 0` (no backpack), and `pev->blending[1] = tf_player_anim::TorsoYawBlend( 0 )` (the centre column).
  Log `TFPLAYERMODEL spawn model=<path> seqs=<numseq>`.
- MP userinfo: a new helper `TF_ForcePlayerModelKey( CBasePlayer * )` (server, in `player.cpp`) sets the `model` key to
  `kPlayerModelName` with `SetClientKeyValue`, **only if it differs** (that check stops any loop). It is called from
  `ClientPutInServer` and at the end of `ClientUserInfoChanged`. It applies **unconditionally** in multiplayer: team play
  is removed (OQ-Z5 resolved, P13a), and there is no `g_teamplay` check. The only exception: it does nothing when the
  model fell back to `models/player.mdl`.
  Log `TFPLAYERMODEL key model=terror client=<n>`.
- `set_suicide_frame` (`client.cpp:72`): compare against `g_pszTfPlayerModel` (or `pev->modelindex == g_ulModelIndexPlayer`),
  not the literal string. Otherwise `kill` stops working.
- Client renderer `gl_studio_init.cpp:208-209`: force `body = 1` only when the drawn model is `models/player.mdl`
  (compare `RI->currentmodel->name`). On `terror.mdl` the body stays as the server sent it (0). This is game code in the
  fork, so the engine is not touched.
- Not changed: `monsters/playermonster.cpp` and `genericmonster.cpp` (HL NPCs, quarantined), `CopyToBodyQue` (corpses keep
  `modelindex`, so they draw `terror.mdl`).

### 4.2 Data: `tf_player_anim` (new, pure, `game_shared/weapons/tf_player_anim.{h,cpp}`)

```cpp
namespace tf_player_anim
{
constexpr const char *kPlayerModelName = "terror";
constexpr const char *kPlayerModelPath = "models/player/terror/terror.mdl";
constexpr float kRunGaitSpeed = 135.0f;      // CS: above this 2D speed the gait is "run" (was 220)
constexpr float kTorsoYawRange = 90.0f;      // CS: ±90° of view-minus-gait yaw spans the 3 yaw columns

struct AnimSet
{
    const char *hip;        // "ak47": aim/shoot/reload when not scoped
    const char *scoped;     // "rifle": aim/shoot while aiming through the scope; nullptr = same as hip
    bool reloadAnim;        // plays {ref,crouch}_reload_<hip> on a reload start
};

// One row per weapon class. nullptr = the class keeps the extension its weapon passed to DefaultDeploy (pistol, shotgun).
const AnimSet *ForClass( tf_weapon_registry::WeaponClass c );
// set == nullptr -> deployExt; scopedAim && set->scoped -> scoped; else hip. deployExt nullptr -> "".
const char *Resolve( const AnimSet *set, bool scopedAim, const char *deployExt );

enum class Gait : unsigned char { Idle, Walk, Run, CrouchIdle, CrouchMove, Jump, LongJump };
// airborneJump: m_Activity is ACT_HOP (Jump) or ACT_LEAP (LongJump); wins over everything else.
Gait PickGait( bool ducking, float speed2d, int airborneJump /*0 none, 1 hop, 2 leap*/ );
int GaitActivity( Gait g );   // ACT_IDLE, ACT_WALK, ACT_RUN, ACT_CROUCHIDLE, ACT_CROUCH, ACT_HOP, ACT_LEAP

// The yaw column byte for blending[1]: 255 - clamp( yaw / kTorsoYawRange * 128 + 127, 0, 255 ) (CS's mapping).
// yaw = view yaw - gait yaw, already wrapped to [-180, 180]. NaN -> TorsoYawBlend( 0 ) (128).
unsigned char TorsoYawBlend( float yaw );
}
```

Rows (data, not `if` chains): `Rifle`, `MarksmanRifle` and `SniperRifle` → `{ "ak47", "rifle", true }` (OQ-Z1 picks
`"rifle"`). `Pistol` and `Shotgun` → `nullptr` (unchanged: `onehanded`, `shotgun`, both in `terror.mdl`). A future SMG or
knife class adds a row.

### 4.3 The zoom hook (scoped-weapon framework)

- `CBaseWeaponContext` gains `virtual bool IsAimingScoped() const { return false; }` and the non-virtual
  `const char *PlayerAnimExtension( const char *deployExt ) const`. The second one returns
  `tf_player_anim::Resolve( ForClass( registry class of m_iId ), IsAimingScoped(), deployExt )`. A weapon id with no
  registry row (the cycler) returns `deployExt`.
- `CScopedWeaponContext` overrides `IsAimingScoped()` to return **`IsZoomed() || m_fResumeZoom`**. A scoped shot therefore
  plays `ref_shoot_rifle`, and the shouldered pose stays through the bolt cycle until the scope comes back. A reload, a
  holster or a manual unzoom clears the resume, so the pose returns to `ak47`.
- Every FOV change the framework makes (toggle, holster, deploy, reload, shot, resume, death) changes the result. The
  `fov` console command does too. Because the value is computed again on each `SetAnimation` call, which `PostThink` makes
  every frame, the pose switches on the same server frame and nothing can fall out of sync. There is no extra state to save
  or network.
- `CBasePlayer::CurrentAnimExtension()` (new, server) returns the active weapon context's
  `PlayerAnimExtension( m_szAnimExtention )`, or `m_szAnimExtention` when there is no active TF weapon. When the resolved
  value changes it logs `TFPANIM ext=<old>-><new> zoomed=<0|1> resume=<0|1>` (it keeps the last value in a non-saved
  member).
- The four rifles' `DefaultDeploy` strings change from `"bow"`/`"mp5"` to `"ak47"` so that the saved
  `m_szAnimExtention` matches what is drawn. The resolver gives the same result either way.

### 4.4 `SetAnimation` adapted to the CS model (`server/player.{h,cpp}`)

1. `PLAYER_ANIM` gains `PLAYER_RELOAD` (appended). It maps to `ACT_RELOAD` unless the activity is
   hover/swim/hop/leap/die, the same guard as `PLAYER_ATTACK1`.
2. `ACT_RELOAD`: `crouch_reload_` or `ref_reload_` + ext. Restart from frame 0, `m_Activity = ACT_RELOAD`. If the name is
   missing (−1), log once and fall through to the aim branch, never sequence 0.
3. `ACT_WALK` (aim) branch: re-pick the aim sequence unless (`m_Activity == ACT_RANGE_ATTACK1` and the sequence has not
   finished) or (`m_Activity == ACT_RELOAD` and the sequence has not finished **and** the active weapon's `m_fInReload` is
   set). A reload that is cancelled (switch, death) or finishes early drops the reload pose.
4. Every aim/shoot/reload name uses `CurrentAnimExtension()`. A missing aim/shoot name logs `TFPANIM missing seq=<name>`
   once per name and keeps the current sequence. It never falls to `dummy`.
5. Jump/long jump: the upper body keeps the current aim/shoot/reload sequence of the extension and the legs play
   `jump`/`longjump` as the gait (`PickGait` with `airborneJump`). The rifle stays in the hands mid-air. HL's rule
   "no new shoot animation while airborne" is kept. Swim, tread water and deaths stay full-body, as today.
6. Gait at the end: `pev->gaitsequence = LookupActivity( GaitActivity( PickGait( ducking, speed, airborne ) ) )`. Standing
   still is now `idle1`, not `deep_idle`, and the run threshold is 135.
7. `DefaultReload` (server half, after the start is certain, next to the `TFRELOAD start` line): if the weapon's
   `AnimSet` has `reloadAnim`, call `player->SetAnimation( PLAYER_RELOAD )`. Rifles only in this task (OQ-Z3).

### 4.5 Torso twist and pitch (`server/animating.cpp`, `StudioGaitFrameAdvance`)

- After `flYaw` is computed (and after the ±120° flip), for players: `pev->blending[1] = tf_player_anim::TorsoYawBlend(
  flYaw )`. Write it directly: `SetBlending( 1, … )` would return early because axis 1 has no blend type. The bone
  controllers stay as they are (harmless; `terror.mdl` has none). On the early-return path (no gait, `fixangle`) set
  `blending[1] = TorsoYawBlend( 0 )`.
- The pitch stays `SetBlending( 0, angles.x * 3 )`, the same scale CS uses with the same −90…90 range.
- The sign of the yaw column is **verified in game** (test G4). If it is mirrored, the fix is the documented
  `255 - …` term, one line plus its test.

### 4.6 Import (`scripts/import-dev-assets.bat`, `hl` repo)

- A new block after the AR-10 block: `set PM=%TF_PLAYER_MODEL_DIR%` (default above) and
  `call :row "%PM%\terror.mdl" "models\player\terror\terror.mdl" 77429810fbee2efa2fa796871832ddfcbebf0eb7b6e9846f030309f1a8235fa0`.
  A single file, so no all-or-nothing group is needed. The header comment gains the variable, the totals go from
  **108 to 109**, and the comment notes that the destination keeps CS's layout because the engine's MP rule needs
  `models/player/<name>/<name>.mdl` (a documented exception to the weapon-asset naming rule; it is not a weapon).
- Nothing is committed. `.gitignore` already covers `dist/`.

### 4.7 Out of scope (stated)

- Pistols (USP, Colt) and the M3 keep their current sets (`onehanded`, `shotgun`). They already exist in `terror.mdl`, so
  these weapons now show CS poses too, but they get no reload animation and no scoped set (OQ-Z3).
- **Knives and SMGs do not exist in the mod** (`WeaponClass` has no such class). Nothing to do, and a row is added when
  they arrive (OQ-Z4).
- Team models (CT/T skins, `gign`, `sas`…), the C4 backpack, the shield sets, the hit-group damage of the 21 hitboxes, and
  the first-person view are unchanged.

## 5. Contract summary

| Symbol | Where | Signature |
|---|---|---|
| `tf_player_anim::*` | `game_shared/weapons/tf_player_anim.{h,cpp}` (new) | §4.2 |
| `CBaseWeaponContext::IsAimingScoped` | `game_shared/weapon_context.h` | `virtual bool IsAimingScoped() const` |
| `CBaseWeaponContext::PlayerAnimExtension` | `weapon_context.{h,cpp}` | `const char *PlayerAnimExtension( const char *deployExt ) const` |
| `CScopedWeaponContext::IsAimingScoped` | `tf_scoped_weapon.{h,cpp}` | `bool IsAimingScoped() const override` |
| `PLAYER_RELOAD` | `server/player.h` | appended to `PLAYER_ANIM` |
| `CBasePlayer::CurrentAnimExtension` | `server/player.{h,cpp}` | `const char *CurrentAnimExtension()` |
| `TF_ForcePlayerModelKey` | `server/player.cpp` (declared in `player.h`) | `void TF_ForcePlayerModelKey( CBasePlayer *pl )` |
| `g_pszTfPlayerModel` | `server/client.cpp` (extern in `player.h`) | `const char *` |
| Log tags | server | `TFPLAYERMODEL`, `TFPANIM` (developer-level `at_aiconsole`, as the other `TF*` lines) |

## 6. Files to create / change

Fork `game/primext` (branch `tf/p12z-cs-player-model` → the next free `tf-base-N`):

- **New** `game_shared/weapons/tf_player_anim.h`, `game_shared/weapons/tf_player_anim.cpp` (both CMake files glob
  `game_shared/weapons/*.cpp`).
- **New** `client/tf_player_anim_selftest.cpp` (`TF_DEV_TESTS`, the `tf_player_anim_selftest` command), added to
  `client/CMakeLists.txt` after `tf_trigger_selftest.cpp` and registered where the other self-tests are.
- `game_shared/weapon_context.{h,cpp}`: `IsAimingScoped`, `PlayerAnimExtension`, and the `PLAYER_RELOAD` call in
  `DefaultReload` (server half).
- `game_shared/weapons/tf_scoped_weapon.{h,cpp}`: the override.
- `game_shared/weapons/{awp,ar10,aug_a2,famas_g2}.cpp`: the deploy string `"ak47"`.
- `server/player.{h,cpp}`: `PLAYER_RELOAD`, `SetAnimation` (§4.4), `Spawn` (§4.1), `CurrentAnimExtension`,
  `TF_ForcePlayerModelKey`.
- `server/animating.cpp`: torso yaw blend (§4.5).
- `server/client.cpp`: precache and fallback, `set_suicide_frame`, `ClientPutInServer`/`ClientUserInfoChanged` calls.
- `client/render/gl_studio_init.cpp`: limit the forced helmet to `models/player.mdl`.
- `TACTICAL_FORCE.md`: a short "Player model and animation sets" section (the class rows and the zoom rule).

`hl` (branch `features/p12z-cs-player-model`): the `game/primext` gitlink, `scripts/import-dev-assets.bat` (§4.6), and this
task's `implementation-plan.md` and `evidence/`. **No FGD change** (no new weapon).

## 7. Sustained-fire accuracy

Not affected: no weapon handling changes, and no `SetSustainedAccuracy` or `SustainedFor` row is touched.

## 8. Tests to define

### 8.1 New self-test cases (`client/tf_player_anim_selftest.cpp`, `TF_DEV_TESTS`)

| Function | Cases |
|---|---|
| `TestClassRows` | Rifle, MarksmanRifle and SniperRifle → `{ "ak47", "rifle", true }`; Pistol and Shotgun → `nullptr`; out-of-range class → `nullptr`; every registry row's class gives the expected row (FAMAS/AUG/AWP/AR-10 non-null, USP/Colt/M3 null) |
| `TestResolve` | null set → deployExt; null set and null deployExt → `""`; set, not scoped → `"ak47"`; set, scoped → `"rifle"`; a set with `scoped = nullptr`, scoped → hip |
| `TestPickGait` | ducking at speed 0 → CrouchIdle, at 0.1 → CrouchMove; standing at 0 → Idle, 0.1 → Walk, 134.9 → Walk, 135 → Walk, 135.1 → Run, 250 → Run; airborne 1 → Jump, 2 → LongJump (also while ducking); `GaitActivity` of each value is the documented `ACT_*` |
| `TestTorsoYawBlend` | 0 → 128; +90 → 0; −90 → 255; +45 → 64; −45 → 191 (±1 rounding); +120 → 0 and −180 → 255 (clamped); NaN → 128 |
| `TestScopedAim` (live, the `tf_trigger_selftest` harness) | an AWP context: FOV 0, resume 0 → `IsAimingScoped` false and `PlayerAnimExtension( "bow" ) == "ak47"`; FOV 40 → true and `"rifle"`; FOV 0, resume 1 → true; `Holster()` → false; the same for an AR-10 and an AUG context; a FAMAS context (not scoped) is never scoped; a USP context returns its deploy ext `"onehanded"`; an id with no registry row returns deployExt |
| `TestModelSequences` (live; **SKIP**, not FAIL, when `models/player/terror/terror.mdl` is not installed) | loads the model through the client studio API. Every name in {ref,crouch}×{aim,shoot,reload}×{ak47,rifle} plus {ref,crouch}×{aim,shoot}×{onehanded,shotgun} exists; the ak47/rifle aim and shoot sequences have 9 blends; the activities of `GaitActivity` (Idle, Walk, Run, CrouchIdle, CrouchMove, Jump, LongJump) each find a sequence; `deep_idle` is absent (documents the reason for §4.4.6) |

The command prints PASS/FAIL per case and a summary, like the other suites.

### 8.2 Existing tests that must change

**None.** Checked: `tf_trigger_selftest.cpp:474, 841, 974` pass `"bow"`/`"mp5"` to `DefaultDeploy`, which still compiles
and is not asserted. No suite reads `m_szAnimExtention`, `SetAnimation` or `PLAYER_ANIM`. If the developer finds any
needed change, the work stops and goes back to the human.

### 8.3 In-game checks (evidence in `evidence/`, `developer 2` logs plus screenshots, never large ones)

| ID | Run | Pass condition |
|---|---|---|
| G1 | clean x64 release and dev builds; every self-test suite | 0 failed; `tf_player_anim_selftest` 0 failed (TestModelSequences PASS on the dev install) |
| G2 | `scripts\import-dev-assets.bat x64` | `109 of 109`; `dist\x64\tactical-force\models\player\terror\terror.mdl` hash matches; `git status` clean |
| G3 | SP `scripts\run.bat x64 +map fy_dust_c11`, `thirdperson` (or `chase_active 1`), FAMAS | `TFPLAYERMODEL spawn model=models/player/terror/terror.mdl seqs=111`; the CS terrorist is drawn, no backpack; standing `ref_aim_ak47`, crouched `crouch_aim_ak47`; fire → `ref_shoot_ak47`; reload → `ref_reload_ak47` (`TFPANIM`, screenshot each) |
| G4 | SP, third person: look up/down, strafe while looking forward, turn in place | the rifle follows the pitch (up = up); while strafing the torso faces the view and the legs face the movement (the yaw column); turning in place lets the legs catch up; no outermost-column twist at rest |
| G5 | SP: walk (shift), run, crouch-walk, stand still, jump | gait `walk`/`run`/`crouchrun`/`idle1`/`jump`; the AWP at full speed (210) shows `run`; mid-jump the rifle stays in the hands |
| G6 | SP, AWP then AR-10 then AUG: zoom, hold, shoot, wait for the resume, unzoom, zoom then reload | `TFPANIM ext=ak47->rifle zoomed=1` on zoom; the scoped shot plays `ref_shoot_rifle` (resume=1); stays `rifle` through the resume; unzoom → `ak47`; reload → `ak47` and `ref_reload_ak47`; the same crouched (`crouch_*_rifle`) |
| G7 | Listen server `scripts\run.bat x64 +maxplayers 4 +map fy_dust_c11`, a second client B joins | both see each other as `terror.mdl`, **no C4 backpack** (body 0); `TFPLAYERMODEL key model=terror`; B's `model` cvar set to `gordon`, both live and after a reconnect → still terror (and, if P13a has not merged yet, the same with `+mp_teamplay 1`); G3-G6 observed by the host on B (host watches B, then B watches the host), with `cl_lw 1` and `cl_lw 0` |
| G8 | MP: B zooms the AWP while the host watches from the side | B's pose switches to the shouldered `rifle` pose within one frame of the zoom click; the host's hits on B's head use `terror.mdl`'s hitboxes (log line of the hit group if available, otherwise visual) |
| G9 | Fallback: rename the installed `terror.mdl` away, start SP and a listen server | `TFPLAYERMODEL missing … fallback=models/player.mdl`; the game runs with the HL model; no `Host_Error`; restore the file |
| G10 | `kill` in SP and MP; respawn; save/load in SP | the suicide death plays; respawn keeps `terror.mdl`; after loading a save the rifle pose is right |
| G11 | `scripts\smoke-map.bat fy_dust_c11 60` (release) | no `Host_Error` |

## 9. Done when

Clean x64 builds; all self-tests pass with no existing test changed; G1-G11 logged with screenshots; no `Host_Error`; the
fork PR is merged and tagged with the next free `tf-base-N`; the `hl` PR (gitlink, import script, plan and evidence) is merged; nothing
third-party is committed. Conventions: the fork's style, pure `tf_*` data and rules in `game_shared/weapons/`, a virtual
strategy instead of id chains, `TF<TAG>` logs, CRLF kept in `.bat`.

## 10. Risks

- **R-Z1 — Yaw column sign/order:** the CS client used `blending[0]` for yaw and `blending[1]` for pitch. PrimeXT's
  9-way code and the server use row = `blending[0]` = pitch. The design keeps PrimeXT's order, because the server already
  writes the pitch to `blending[0]` and the model's axis 0 is the pitch range. G4 checks it. If the grid turns out to be
  transposed, swap the two bytes for 9-blend sequences in one place (`StudioGaitFrameAdvance`).
- **R-Z2 — Twist beyond ±90°:** HL flips the gait at ±120°, CS's columns span ±90°, so between 90° and 120° the torso lags
  by up to 30°. Acceptable. `kTorsoYawRange` is the tuning knob.
- **R-Z3 — Reload length:** the CS reload sequences last 3.0 s and TF rifle reloads differ. The pose drops when
  `m_fInReload` clears (§4.4.3), so it never outlasts the reload. A shorter reload cuts the end of the animation.
- **R-Z4 — Hitboxes:** `terror.mdl`'s 21 hitboxes replace HL's. Hit groups follow the CS layout. Damage rules are
  unchanged, but where a hit lands may change slightly.
- **R-Z5 — `p_` model alignment:** the `p_` models are CS models made for this rig, so they should fit better than on the
  HL `player.mdl`. G3/G7 screenshots confirm it.

## 11. Open questions (all resolved by the human 2026-11-30, "approve all")

- **OQ-Z1 — The scoped set:** **RESOLVED (human, 2026-11-30, "approve all"): `rifle`.** **Recommended: `rifle`** (`ref_aim_rifle`, `crouch_aim_rifle`,
  `ref_shoot_rifle`, `crouch_shoot_rifle`). Reasons:
  1. It is the set Counter-Strike itself uses for every scoped rifle (AWP, Scout, SG550; also the M4A1), so it is what
     CS players expect to see behind a scope.
  2. Measured on the model (`evidence/terror-mdl-aim-poses.txt`, the centre blend, relative to the pelvis): standing
     `rifle` brings the trigger hand to **7.4 units from the head** at chest-to-shoulder height (13.4 above the pelvis) and
     lowers the head (19.2, was 21.3). That is a shouldered rifle with the cheek on the stock, which is how one looks
     through a scope. `ak47` holds the hand **16.8 from the head** at 6.1 above the pelvis, a lower hip/ready carry. So
     the switch is visible and reads as "brought the rifle up to the eye".
  3. Crouched, `crouch_aim_rifle` drops the head lower still (11.5, `ak47` 14.7), so the shooter is bent over the scope.

  Alternatives:
  - `carbine` (AUG/FAMAS in CS): in between (hand 10.2 from the head). It is shouldered less, and crouched it is
    identical to `rifle`.
  - `mp5`: as shouldered as `rifle` (7.4) but meant for an SMG (shorter reach of the support hand).
  - `m249`: a hip-held machine gun (14.5), wrong for a scope.
  - There is no sniper-specific set in `terror.mdl`. A truly prone/sniper pose would need a new model or new sequences
    (not available).
- **OQ-Z2 — Unscoped AUG/AR-10/AWP:** **RESOLVED (human, 2026-11-30, "approve all"): the recommended default (`ak47` until zoomed).** they use `ak47` until zoomed (as asked). Alternative: snipers always use `rifle`.
  Recommended: as asked.
- **OQ-Z3 — Pistols and shotgun:** **RESOLVED (human, 2026-11-30, "approve all"): the recommended default (keep `onehanded`/`shotgun`, no reload animation in this task).** they keep `onehanded`/`shotgun` (present in `terror.mdl`, so they look like CS
  already). Should they also play the CS reload (`ref_reload_onehanded`, and for the M3 `ref_reload_shotgun` once per
  shell-reload start)? Recommended: a small follow-up task. In this task: no reload animation for them.
- **OQ-Z4 — Knives and SMGs:** **RESOLVED (human, 2026-11-30, "approve all"): the recommended default (no action now).** none exist in the mod. When they are added, they get a class row (`knife`, `mp5` or
  `carbine`). No action now.
- **OQ-Z5 — Teamplay:** **RESOLVED (human, 2026-11-30): "Remove mp_teamplay, I don't need that".** Team play is removed
  in its own task, **P13a** (`p13a-remove-teamplay`). P12z forces the `terror` model key unconditionally in multiplayer.
- **OQ-Z6 — One model for everyone:** **RESOLVED (human, 2026-11-30, "approve all"): the default (everyone is `terror`).** every player is the terrorist (`terror`). CT/T skins per team are a later task.
