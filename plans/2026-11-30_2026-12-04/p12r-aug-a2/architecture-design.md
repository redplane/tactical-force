# P12r — `weapon_auga2` (Steyr AUG A2 marksman rifle): architecture design

- **Task:** P12r (`plans/2026-11-30_2026-12-04/p12r-aug-a2/`), item 1 of the human's 2026-11-29 request.
- **Feature ID:** none assigned (no product-owner pass). Suggested F12.16 "AUG A2". `description.txt` is a DRAFT.
- **Depends on:** **P12q** (`CScopedWeaponContext`, row-driven scope, reticle cache, `scopezoom` event, weapon classes,
  network hook; `tf-base-41`), **P12p** (armoury firing-mode rule; `tf-base-40`); as merged: P12o-B (`556nato`, `Rifle`
  accuracy kind, `CsKickBack`, `tf_armourytest`), P12o-A (`switch_fire_mode`, indicator), P12m (`tf_carry`), P12e
  (armoury), P11p (speed penalty), P11h/P11e (shell flag, tracer).
- **Status:** **ready** — the five existing self-test changes in §8.1 and every open question in §11 (defaults) were
  approved by the human on 2026-11-29 ("approve", relayed by the coordinator).
- **Author:** architect agent, 2026-11-29. No production code written. Downloads and installs were read **read-only** with
  header readers run from the session scratch folder (each file passed as an argument; nothing executed from the
  downloads). CS references fetched read-only into the scratch folder: **[RGD]** ReGameDLL_CS
  `1f16a7f25c14225931f8df1abc51f68d18ded839` (`wpn_shared/wpn_aug.cpp`, `weapons.h:754-771`, `weapontype.h`,
  `weapontype.cpp`, `weapons.cpp:2485, 2664`) and **[CSC]** cs16-client `4120cba6ca205bed0e0b5e02a9ed51e08d73b080`
  (`cl_dll/events/event_aug.cpp`) — the pins of every earlier task.

## 1. Goal

Add the AUG A2 as a CS 1.6 AUG-handling marksman rifle with Semi and Full-Auto, a one-level FOV 55 scope drawn and behaving
like the AWP's (its own reticle), the dynamic crosshair when not zoomed, armoury item 7, identical on the predicting client
and the server, SP and MP.

## 2. Findings

### 2.1 The model download (`steyr_aug_a2_leupold_on_lynx9810_an_a3beb`, read only)

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `v_aug.mdl` | 1 066 744 | `e06d40a8f137da7fcb7f339b67178b424e7194efe47448e76be0a989a0bfe8a8` | studio v10, 49 bones, 6 seq, 4 textures embedded, 1 seq group, 3 body parts, **3 attachments** |
| `p_aug.mdl` | 903 400 | `1a98522efbe7862798dfc138276b8068db3f1f0ebde923832fd441ef83a65e3d` | 13 bones, 1 seq, 3 textures embedded, 1 attachment (bone `flash`: the muzzle) |
| `w_aug.mdl` | 901 836 | `e1c90bad758e1aa240098c29e115ed4f780360cc0f6d83627d232437974c51da` | 1 bone, 1 seq, 3 textures embedded, no attachment |
| `Textures\*.bmp`, `Textures\Scope Lenses\*.bmp` | 263 222 each | — | alternative skins and lens textures for recompiling; **not used** (the models embed their textures) |

No sound, no licence and no credits file. Personal use (CLAUDE.md, memory): dev install only, never committed.

`v_aug.mdl` sequences (the order equals [RGD] `weapons.h:764-771` `aug_e`):

| # | Label | Frames @ fps | `( n − 1 ) / fps` | Events |
|---|---|---|---|---|
| 0 | `idle` | 6 @ 10 | 0.5000 s | — |
| 1 | `reload` | 170 @ 40 | 4.2250 s | f20 5004 `weapons/mac10_boltpull.wav`; f40 `weapons/aug_clipout.wav`; f85 `weapons/aug_clipin.wav`; f101 `weapons/aug_boltslap.wav`; f122 `weapons/aug_boltpull.wav` |
| 2 | `draw` | 53 @ 35 | 1.4857 s | f14 5004 `weapons/aug_boltpull.wav` |
| 3-5 | `shoot1`-`shoot3` | 13 @ 30 | **0.4000 s** | f0 5001 "51" (muzzle flash) |

- **Attachments (CLAUDE.md rule holds).** All three are on bone `body` (root at (9.05, −21.66, −1.86)): **0** at local
  (−0.1, −47.3, −5.0) → root y −68.96; **1** at (1.5, 6.3, −4.5) → root y −15.36; **2** at (−0.1, −34.7, −5.0) → y −56.36.
  The `trigger` bone sits at y −30.34 and the magazine `pmag_30` at y −15.43, behind the trigger (a bullpup), so −y is
  forward: attachment 0 is 38.6 units ahead of the trigger on the bore line → **the muzzle**; attachment 1 is above the
  magazine, 1.5 units to the side → **the ejection port**. Attachment 2 (a point on the barrel) is unused. The reader does
  not evaluate the animated pose; E7 confirms both in game.
- **Baked sounds:** five CS-named paths under `sound/weapons/` (conflict C1, kept under their names; nothing else in TF
  uses them). `mac10_boltpull.wav` is the MAC-10 name, baked by the model author.
- Renaming the models is safe (textures embedded, no `T.mdl`, no `01.mdl`). Longest path
  `models/weapons/aug-a2/v_aug-a2.mdl` = 33 characters (< `MAX_QPATH` 64).

### 2.2 Sounds (`Counter Strike RED\…\cstrike\sound`, read only)

| Use | Source (under `weapons\`) | Size | SHA-256 | Format | Notes |
|---|---|---|---|---|---|
| Fire | `default\aug-1.wav` | 27 646 | `62e06dd320e74972c771ef9c9b3f04bc4ba51c479ff4a5eb3d55c93e9b01736e` | PCM mono 22 050 Hz 8-bit, 1.249 s; `LIST` before `data` | CS RED's own AUG shot (differs from stock CS). The other copy, `TFM_WPN\default\aug-1.wav`, is byte-identical to stock CS `aug-1.wav` (`282f7370…`). OQ-R1 |
| Baked | `aug_boltpull.wav` | 10 907 | `138da3cbffad6909054b8906d0b4f2eadcf20421e5f443923fc35103be6e3040` | 8-bit 22 050, `fmt ` 18 bytes, 0.370 s | trailing `bext`/junk chunks after `data` |
| Baked | `aug_boltslap.wav` | 8 744 | `08c8354ccf065792bc68ff34529e8ce1de5054f19600c1a0140cb9bed5564cbd` | as above, 0.271 s | idem |
| Baked | `aug_clipin.wav` | 6 936 | `8b4a0b430750c8c2311fcd7414df19eede5933024c4a55e58f61bc98d8bdbe1b` | as above, 0.189 s | idem |
| Baked | `aug_clipout.wav` | 9 454 | `2e15b172279c3b654f97bc4d5c5598486f7e8fa2659e103b17b86ea00b6a8218` | as above, 0.303 s | idem |
| Baked | `mac10_boltpull.wav` | 33 146 | `0494e2a44787f7127c29e0010fba3e2fcc3bcbdbf599887e6d95f058d8bd4d5f` | PCM mono 22 050 Hz **16-bit**, 0.750 s | — |
| Dry fire | `dryfire_rifle.wav` | 3 062 | `c80e1ae22325a45302f107899e9feb99b23d2ee867f071745df916a636b60ed6` | 8-bit | identical to the CS install's copy already used by the AWP/M3/FAMAS rows |
| Zoom | `zoom.wav` | 8 016 | `15bc0611f8e78fb5cfa360cf1b821973cf025ea2d32db90171420804be3fd9ef` | 8-bit, 0.357 s | identical to the AWP's `zoom_awp.wav` source |

**WAV safety:** every `data` chunk declares no more bytes than the file holds (no repair needed, unlike P12o's
`Hecate_boltup.wav`). The four CS RED reload WAVs carry malformed chunks *after* `data`; the stock loader
(`engine/client/soundlib/snd_wav.c` `FindNextChunk`) clamps any chunk length to the bytes remaining, so they parse safely
(at worst a developer-level "truncated" line for a `LIST`/`cue ` chunk). E2 checks the console.

### 2.3 Scope sprite (`high_resolution_scopes_f1905\…\1main\sprites\scope_aug.spr`, read only)

| Size | SHA-256 | Format |
|---|---|---|
| 262 974 | `70af7b63a45c0bbefbebdd6dee2d4e135c93c82291d9ad3d0aa0feb56d6e2441` | `IDSP` v2, type 2, texFormat 3 (alpha test, as `scope_awp.spr`), **512 × 512**, 1 frame, 256-colour palette |

A cross with a small ring at the centre, side ticks and a range scale lower right (looked at as a PNG in the scratch
folder). It contains red and blue pixels; the overlay uses only the alpha (P12q OQ-Q2: drawn black like the AWP's). 512 ≤
the baker's 1024 limit. The pack's own `weapon_aug.txt` (a CS sprite list pointing `zoom` at it) is **not** used: TF
draws the scope in code (P11o).

### 2.4 CS install (`%CS_ROOT%\cstrike`, read only; already used by earlier rows)

`sprites\640hud14.spr` `553e8bbc844f30b0452336a939f122c83396cae24d194ae11c2e2c12f898a41d` and `640hud15.spr`
`50844dc10cb16960ddf734515b5357fd410cb10b79bc803987702b14c9ad8d66` hold the AUG select icons at `0 45 170 45` (the CS
`weapon_aug.txt`). The 5.56 NATO ammo icon, shell (`shell_556nato.mdl`) and pick-up model are already installed by the FAMAS
block (P12o-B) and are **reused, not re-imported** (rule: no two rows share a destination).

### 2.5 CS 1.6 AUG reference ([RGD] unless stated; the developer re-checks and cites `file:line` in code)

| Quantity | CS 1.6 | Source |
|---|---|---|
| Ammo / clip / default give / weight | `556Nato` / 30 / 30 / 25 | `wpn_aug.cpp:46`, `weapontype.h:195, 164, 225` |
| Slot / position | 0 / 14 | `wpn_aug.cpp:51-52` |
| Damage / range modifier / distance / penetration | 32 / 0.96 / 8192 / 2 | `weapons.h:755-756`, `wpn_aug.cpp:152-153` |
| Cycle | **0.0825 s** at FOV 90, **0.135 s** zoomed | `wpn_aug.cpp:90` |
| Zoom | one level: FOV 90 ↔ **55**; next secondary +0.3 s; no zoom sound; no move-speed change | `wpn_aug.cpp:69-86` |
| Spread (acc term) | air 0.035 + 0.4·acc; moving > 140 u/s 0.035 + 0.07·acc; else 0.02·acc; the zoom does not change it | `wpn_aug.cpp:92-103` |
| Accuracy | after a shot shots³ / 215 + 0.3 (max 1); deploy/spawn 0.2; reload 0 | `wpn_aug.cpp:114-117`, `:13`, `:62`, `:207` |
| Kick (up_base, lat_base, up_mod, lat_mod, up_max, lat_max, dir_change) | moving (1.0, 0.45, 0.275, 0.05, 4.0, 2.5, 7); air (1.25, 0.45, 0.22, 0.18, 5.5, 4.0, 5); duck (0.575, 0.325, 0.2, 0.011, 3.25, 2.0, 8); stand (0.625, 0.375, 0.25, 0.0125, 3.5, 2.25, 8) — the FAMAS values | `wpn_aug.cpp:173-188` |
| Reload / dry fire / idle | 3.3 s, unzooms; +0.2 s; idle 1.9 s after a shot, 20 s after idle | `weapons.h:757`, `wpn_aug.cpp:198-205`, `:124`, `:171`, `:223` |
| Move speed | 240 | `weapons.h:754` |
| Firing modes | full-auto only | — |
| Client event | random shoot1-3, `aug-1.wav`, `rshell`, shell offsets right-handed (17, −8, 14) | [CSC] `event_aug.cpp:50-66` |
| Armoury | `ARMOURY_AUG` = **7** (retail CS 1.6 item, unlike FAMAS 20); row `{ "weapon_aug", "556Nato", 60, MAX_AMMO_556NATO }`; `models/w_aug.mdl` | `weapons.h:79-88`, `weapons.cpp:2485, 2664` |

`fy_dust_c11` contains **four** item-7 armouries (today removed as unmapped); this task makes them AUGs.

## 3. Database / API / environment

- **Database changes:** none. Save: the P12i mode field and the existing weapon fields; nothing new.
- **API changes:** none. Game protocol: new event `events/auga2.sc`; `weapon_data_t`: `iuser3` = scope resume (P12q base),
  `fuser2` = CS kick direction (0/1) for id 19; `delta.lst` unchanged.
- **Environment variables (import script only; no secret):**

| Name | Purpose | Required | Default | Read by | Validation |
|---|---|---|---|---|---|
| `TF_AUG_ADDON_DIR` | the AUG model download | no | `%USERPROFILE%\Downloads\steyr_aug_a2_leupold_on_lynx9810_an_a3beb` | `import-dev-assets.bat` | the AUG block is all-or-nothing (`:check` every source first) |
| `TF_AUG_SOUND_DIR` | the CS RED `cstrike\sound` folder | no | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound` | `import-dev-assets.bat` | as above |

`TF_SCOPE_ADDON_DIR` (P11o) and `CS_ROOT` are reused.

## 4. Design

### 4.1 Identifiers

| Item | Value | Justification |
|---|---|---|
| Code | **`aug-a2`** | maker model + variant with a hyphen (`famas-g2` precedent); the registry rule gives exactly `weapon_auga2` |
| Classname / classes | `weapon_auga2` / `CAugA2` (server), `CAugA2WeaponContext` (shared) | the human's classname |
| Weapon id | **19** (`WEAPON_AUGA2`) | lowest free id in [16, 32) (used: 16, 17, 18, 21, 26, 30, 31); CS 8 is in the HL range. OQ-R6 |
| Class | `WeaponClass::MarksmanRifle` (P12q) | the human's word; crosshair shown unscoped |
| HUD name | `"AUG A2"` | covered by the 5×7 font |
| Slot / position / weight | 0 / **4** (dev 0, AWP 1, M3 2, FAMAS 3) / 25 | CS slot; next free position |
| Player animation set | `"mp5"` | CS `carbine` is not in HL `player.mdl` (FAMAS precedent) |
| Clip / give / chamber | 30 / 30 / **chamber true** (30 + 1) | CS clip; chamber: the human's FAMAS rule for rifles (P12o-B). OQ-R2 |
| Ammo | `556nato` (P12o-B), DefaultCarry **90** | CS 5.56 carry 90 (P12m pattern, MaxCarry 180 from the ammo row) |
| Trigger modes | `{ kSemi | kFullAuto, kFullAuto }` | the human: Semi and Full-Auto; CS AUG is automatic → default Full-Auto. Armoury → Full-Auto (P12p) |
| Speed penalty | **10** zoomed and unzoomed (250 − 240) | CS has no zoom speed change. OQ-R3 |
| Scope row | `{ WEAPON_AUGA2, 55, false, true, false, 1.5f, false, reticle, zoom sound }` | FOV 55 (CS); crosshair shown unscoped; view model hidden; **no** drop-and-resume after a shot (CS keeps the zoom through full-auto fire); the AWP blur tap; `zoomSelectsTier` false (CS spread ignores the zoom). OQ-R4 |
| Reticle / zoom sound | `sprites/weapons/aug-a2/scope_aug-a2.spr` / `weapons/aug-a2/zoom_aug-a2.wav` | CLAUDE.md convention (role `scope`, `zoom` as the AWP) |
| Fire event | `events/auga2.sc` | |
| Bullet | `BULLET_PLAYER_556NATO_AUG` appended (= 15): `{ …, 32, 0.96f, 8192.0f, "AUG 5.56" }` | CS damage 32 ≠ FAMAS 30 |

### 4.2 Weapon context (`game_shared/weapons/aug_a2.{h,cpp}`)

```cpp
#define WEAPON_AUGA2		19
#define AUGA2_CODE		"aug-a2"
#define AUGA2_CLASSNAME		weapon_auga2
#define AUGA2_MAX_CLIP		30	// [RGD] weapontype.h:195
#define AUGA2_DEFAULT_GIVE	30	// [RGD] weapontype.h:164
#define AUGA2_DEFAULT_CARRY	90	// P12m pattern (CS 5.56 carry)
#define AUGA2_AMMO		"556nato"
#define AUGA2_WEIGHT		25	// [RGD] weapontype.h:225
#define AUGA2_CYCLE_TIME	0.0825f	// [RGD] wpn_aug.cpp:90 (FOV 90; Semi uses it too, the FAMAS rule)
#define AUGA2_CYCLE_TIME_ZOOM	0.135f	// [RGD] wpn_aug.cpp:90 (zoomed)
#define AUGA2_ZOOM_FOV		55	// [RGD] wpn_aug.cpp:72
#define AUGA2_RELOAD_TIME	3.3f	// [RGD] weapons.h:757 (the model's reload is 4.23 s; OQ-R5)
#define AUGA2_DEPLOY_DELAY	0.75f	// [RGD] weapons.cpp DefaultDeploy (draw animation 1.49 s)
#define AUGA2_DRY_DELAY		0.2f	// [RGD] wpn_aug.cpp:124
#define AUGA2_IDLE_AFTER_SHOT	1.9f	// [RGD] wpn_aug.cpp:171
#define AUGA2_IDLE_TIME		20.0f	// [RGD] wpn_aug.cpp:223
#define AUGA2_DISTANCE		8192.0f
#define AUGA2_SPEED_PENALTY	10.0f	// 250 - [RGD] weapons.h:754 AUG_MAX_SPEED 240
#define AUGA2_CHAMBER		true	// OQ-R2 (FAMAS rule)
#define AUGA2_EJECTS_SHELLS	true
#define AUGA2_TRIGGER_MODES	tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto, tf_trigger::kFullAuto }
static_assert( tf_trigger::IsValidDef( AUGA2_TRIGGER_MODES ), "P12r: the AUG mode table is valid" );
#define AUGA2_SHOOT_ANIM_TIME	tf_shoot_anim::FrameLength( 13, 30.0f )	// 0.4 s, used only when the model cannot be read

enum auga2_e { AUGA2_IDLE = 0, AUGA2_RELOAD, AUGA2_DRAW, AUGA2_SHOOT1, AUGA2_SHOOT2, AUGA2_SHOOT3 };	// = the model and [RGD] aug_e
namespace auga2 { extern const tf_recoil::CsKickParams kKickMove, kKickAir, kKickDuck, kKickStand; }	// §2.5 values, cited

class CAugA2WeaponContext : public CScopedWeaponContext
{
public:
	CAugA2WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;	// iSlot 0, iPosition 4, iFlags 0, iMaxAmmo1 from tf_ammo
	bool Deploy() override;			// DefaultDeploy( v_, p_, AUGA2_DRAW, "mp5" ), ScopedDeploy(), next attack +0.75 s
	void PrimaryAttack() override;		// §4.3
	void Reload() override;			// tf_reload::CanReload; ScopedReload(); DefaultReload( 30, AUGA2_RELOAD, 3.3 )
	void WeaponIdle() override;		// idle anim, +20 s
	float FallbackShootAnimLength( int iAnim ) const override;	// SHOOT1..3 -> 0.4 s
	const char *EmptySound() const override;	// TF_WEAPON_SOUND( AUGA2_CODE, "dryfire" )
	float GetSpeedPenalty() const override { return AUGA2_SPEED_PENALTY; }
	void WriteNetExtra( WeaponNetExtra &out ) const override;	// base (iuser3 resume) + fuser2 = m_iKickDirection
	void ReadNetExtra( const WeaponNetExtra &in ) override;
	int m_iKickDirection;			// CS m_iDirection
	uint16_t m_usFireAugA2;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CAugA2WeaponContext> { static constexpr int32_t value = WEAPON_AUGA2; };
```

`SecondaryAttack`, `Holster`, `ItemPostFrameBegin` come from `CScopedWeaponContext` unchanged (zoom toggle, drop on
holster, resume rule — idle because `resumeAfterShot` is false).

### 4.3 `PrimaryAttack` (every Semi and Full-Auto round)

Clip 0 → one dry click per press (`PlayEmptySound`, next attack +0.2 s, latch), as the FAMAS. Else:
`spread = ConsumeShotSpread( tf_accuracy::ModeForTrigger( *AccuracyProfile(), GetTriggerMode()))`; `ScopedShot()` (no-op:
`resumeAfterShot` false); `--m_iClip`; `SendShootAnim( AUGA2_SHOOT1 + GetRandomInt( seed, 0, 2 ))`; server
`PLAYER_ATTACK1`, `EF_MUZZLEFLASH`, `NORMAL_GUN_VOLUME`, `BRIGHT_GUN_FLASH`; `FireBullets( 1, src, aim, 8192, spread,
BULLET_PLAYER_556NATO_AUG, seed )`; `NoteShotResult`; `m_flNextPrimaryAttack = m_flNextSecondaryAttack =
GetNextPrimaryAttackDelay( IsZoomed() ? 0.135 : 0.0825 )`; fire event (`iparam1` = anim, P11h shell flag); CS kick
(`tf_recoil::CsKickBack` with the tier chosen as the FAMAS does, flip from `tf_recoil::KickSeed( seed )`); idle +1.9 s. The
trigger latch follows P12i (`LatchAfterAttack`: Semi latches, Full-Auto repeats). Underwater: fires (no TF weapon
implements `NOFIREUNDERWATER`).

### 4.4 Accuracy (`game_shared/weapons/tf_accuracy.cpp`)

Profile `kAugA2` (`ProfileKind::Rifle`, `csName "AUG"`): scale tiers (air, move, duck, stand) = (0.4, 0.07, 0.02, 0.02)
for both modes; `rifle.offsetPrimary = rifle.offsetSecondary = (0.035, 0.035, 0, 0)` (CS has no full-auto penalty for the
AUG, so Semi and Full-Auto have the same cone); `accRest 0.2, accBase 0.3, accDivisor 215, accMax 1.0, exponent 3`;
`decayDelay 0.4, decayStep 0.0225, shotsCap 15`. Registry row `{ WEAPON_AUGA2, &kAugA2 }`. TF keeps the linear speed blend
(R-B3 of P12o) and one rested value 0.2 after a reload (CS 0; P12o R-B2). Values: rest standing 0.004, air at rest 0.115.

**Crosshair:** the P10b dynamic crosshair is shown when not zoomed (scope row `hideHipCrosshair` false; class
MarksmanRifle) and hidden with the stock one while the overlay is up (P11o `scopeActive`). Its size uses the Rifle branch
of `LocalNextSpread` (`ModeForTrigger`), so the zoom never changes it.

### 4.5 Kick (`game_shared/weapons/aug_a2.cpp`)

`auga2::kKickMove/Air/Duck/Stand` = the §2.5 values (equal to the FAMAS's; kept as the AUG's own constants with the
`wpn_aug.cpp:173-188` citation so a later tuning of one rifle cannot change the other). `m_iKickDirection` is reset on
deploy and networked in `fuser2` (0.0 / 1.0, exact at ×128).

### 4.6 Server entity, client event, prediction wiring

- `server/weapons/weapon_auga2.{h,cpp}`: the FAMAS pattern (`Spawn`: classname, `SET_MODEL( w_ )`, `FallInit`; `Precache`:
  v/p/w, `TF_AMMO_SHELL( "556nato" )`, fire, dryfire, `Scope()->zoomSound`, the five baked sounds by their original
  paths). `LINK_ENTITY_TO_CLASS( weapon_auga2, CAugA2 )`. `W_Precache`: `UTIL_PrecacheOtherWeapon( "weapon_auga2" )`.
- `client/events/auga2_fire_event.{h,cpp}` (as `CFamasG2FireEvent`): local → `EV_WeaponAnimation( iparam1, 2 )`; shell
  `TF_AMMO_SHELL( "556nato" )`, `TE_BOUNCE_SHELL`, start offsets the CS right-handed values (forward 17, up −8, right 14;
  the view model is always mirrored, P11g) tuned to attachment 1 from the E7 screenshot; `GameEventUtils::FireBullet( …, 1 )`
  (tracer from the `p_` muzzle for others); `EV_PlaySound( …, CHAN_WEAPON, TF_WEAPON_FIRE_SOUND( AUGA2_CODE ), VOL_NORM,
  ATTN_NORM, 0, 94 + rand( 0, 15 ))`. Registered in `game_event_manager.cpp`.
- `client/weapon_predicting_context.cpp`: factory case for `WEAPON_AUGA2` (extras through the P12q hook, no new branch).
- Registry row `{ AUGA2_CODE, "weapon_auga2", WEAPON_AUGA2, "AUG A2", AUGA2_TRIGGER_MODES, WeaponClass::MarksmanRifle }`;
  `tf_carry` row 90; `tf_scope` row (§4.1); `tf_armoury` row (§4.7).

### 4.7 Armoury (`game_shared/weapons/tf_armoury.cpp`, `server/entities/armoury_entity.cpp`)

New **last** row `{ 7, "weapon_auga2", TF_WEAPON_MODEL( AUGA2_CODE, "w" ), "AUG" }` (item 7 = [RGD] `ARMOURY_AUG`,
appended so `At( 0..4 )` keep their indices); the header comment and `armoury_entity.cpp:3` list "7 -> weapon_auga2". Quantity 1
(P12m); a take is the P12m new-weapon rule (30 loaded + 90 reserve capped at 180, `take-weapon`; AUG held → `take-ammo`; at
180 → `refuse-at-cap`; another primary held → `refuse-slot-full`; no auto-switch); the new AUG starts in Full-Auto (P12p
`ArmouryMode`). No `weapon_aug` alias (as the FAMAS, OQ-R7).

### 4.8 Committed content (`hl`)

- `content/tactical-force/events/auga2.sc`.
- `content/tactical-force/sprites/weapon_auga2.txt` (10 lines, the FAMAS layout): weapon / weapon_s
  `weapons/aug-a2/select_aug-a2` / `weapons/aug-a2/select-active_aug-a2` `0 45 170 45` (320 and 640); ammo
  `ammo/556nato/hud_556nato 0 96 24 24`; crosshair `crosshairs 24 0 24 24`; autoaim `crosshairs 0 72 24 24`. No `zoom` line
  (the overlay is code).

## 5. Dev assets (`scripts/import-dev-assets.bat`, AUG block, all-or-nothing)

New header lines for `TF_AUG_ADDON_DIR`, `TF_AUG_SOUND_DIR`; total **82 → 96** files (14 rows). `%R%` = `%TF_AUG_SOUND_DIR%\weapons`.

| Source (read only) | Destination under `dist\x64\tactical-force\` | SHA-256 |
|---|---|---|
| `%TF_AUG_ADDON_DIR%\v_aug.mdl` / `p_aug.mdl` / `w_aug.mdl` | `models\weapons\aug-a2\{v,p,w}_aug-a2.mdl` | §2.1 |
| `%R%\default\aug-1.wav` | `sound\weapons\aug-a2\aug-a2.wav` | `62e06dd3…9b01736e` |
| `%R%\aug_boltpull.wav`, `aug_boltslap.wav`, `aug_clipin.wav`, `aug_clipout.wav`, `mac10_boltpull.wav` | `sound\weapons\` same names (baked paths) | §2.2 |
| `%R%\dryfire_rifle.wav` | `sound\weapons\aug-a2\dryfire_aug-a2.wav` | `c80e1ae2…a636b60ed6` |
| `%CS%\sound\weapons\zoom.wav` | `sound\weapons\aug-a2\zoom_aug-a2.wav` | `15bc0611…be3fd9ef` (the AWP's pin) |
| `%CS%\sprites\640hud14.spr` / `640hud15.spr` | `sprites\weapons\aug-a2\select_aug-a2.spr` / `select-active_aug-a2.spr` | §2.4 |
| `%TF_SCOPE_ADDON_DIR%\scope_aug.spr` | `sprites\weapons\aug-a2\scope_aug-a2.spr` | `70af7b63…56d6e2441` |

The developer copies the full hashes from §2. All 14 sources are `:check`ed first; any missing or different source skips
the whole AUG block (`AUG A2 skipped: …`). The 5.56 NATO shell, pick-up pair and HUD icon come from the FAMAS block; if the
FAMAS block was skipped, the AUG still imports but shows no shell/ammo icon (logged missing model, P12d criterion 14
precedent). Nothing is run from a source folder.

## 6. Contract summary

| Unit | Contract |
|---|---|
| `aug_a2.h` | constants §4.2, `auga2_e`, `auga2::kKick*`, `CAugA2WeaponContext`, `AssignedWeaponID` |
| Data rows | registry `aug-a2` (19, MarksmanRifle, Semi|FA default FA); `tf_accuracy` `kAugA2`; `tf_ballistics` `BULLET_PLAYER_556NATO_AUG` (32, 0.96); `tf_carry` 90; `tf_scope` row (55, false, true, false, 1.5, false, reticle, sound); `tf_armoury` item 7 |
| Network | `iuser3` resume (P12q base, always 0 here), `fuser2` kick direction |
| Content | `events/auga2.sc`, `sprites/weapon_auga2.txt` |
| Invariants | spread never depends on the zoom; the cycle does (0.0825 / 0.135); the zoom never survives a reload start, holster or death; the crosshair shows exactly when not zoomed |

## 7. Files to create / change

Fork, branch `tf/p12r-aug-a2` from `tf-base-41`, tag **`tf-base-42`**:

| Path | Change |
|---|---|
| `game_shared/weapons/aug_a2.{h,cpp}` | new |
| `game_shared/item_info.h`, `game_shared/weapons/tf_ballistics.cpp` | bullet 15 and its row |
| `game_shared/weapons/tf_accuracy.cpp`, `tf_carry.cpp`, `tf_weapon_registry.cpp`, `tf_scope.cpp`, `tf_armoury.{h,cpp}` | rows |
| `server/weapons/weapon_auga2.{h,cpp}` | new |
| `server/weapons.cpp`, `server/entities/armoury_entity.cpp` | precache; comment |
| `client/events/auga2_fire_event.{h,cpp}`, `client/events/game_event_manager.{h,cpp}` | new event |
| `client/weapon_predicting_context.cpp` | factory case |
| `client/tf_weapons_selftest.cpp`, `tf_accuracy_selftest.cpp`, `tf_trigger_selftest.cpp`, `scope_selftest.cpp`, `crosshair_selftest.cpp` | §8 |
| `TACTICAL_FORCE.md` | AUG A2 section; armoury item 7 |

`hl`, `features/p12r-aug-a2`: gitlink → `tf-base-42`; §4.8 content; `scripts/import-dev-assets.bat` (§5); `README.md` (AUG
paragraph: modes, zoom, armoury 7, the two new env vars); this folder's `implementation-plan.md` and `evidence/`.

## 8. Tests to define

### 8.1 Existing tests that must change — **approved by the human, 2026-11-29** (rows 1-5)

| # | File:line (at `tf-base-39`; re-located at `tf-base-41`) | Today | Change | Why |
|---|---|---|---|---|
| 1 | `tf_trigger_selftest.cpp:196-205` `TestModeTable` | `Count() == 5`; `semiOk` over every row except the FAMAS | `Count() == 6`; the AUG row excluded from `semiOk` like the FAMAS and checked on its own (§8.2) | a sixth row with two modes |
| 2 | `tf_accuracy_selftest.cpp:123-124` `TestGetProfile` | ids other than 16/17/18/21/26 have no profile | add `WEAPON_AUGA2` (19) and the message | the AUG profile |
| 3 | `tf_weapons_selftest.cpp:728-741` world-model guard | five branches, else fail ("a new weapon must be added here") | add the `AUGA2_CODE` branch | the guard's own instruction |
| 4 | `tf_weapons_selftest.cpp:815` (FAMAS test) | `Count() == 5 && At( 4 ).item == 20` ("item 20 is the last row") | `Count() == 6 && At( 4 ).item == 20` (message: "item 20 keeps index 4") | item 7 appended |
| 5 | `tf_weapons_selftest.cpp:1184-1189` `TestArmoury` | `others` loop excludes 10, 11, 25, 29, 20; `Count() == 5` | also exclude 7; `Count() == 6 && At( 5 ).item == 7` | item 7 mapped |

Searched every `client/*selftest*.cpp` for `Count() ==`, `GetProfile( i )`, `Find( 7 )`, `must be added here`,
`tf_armoury::At`, `semiOk`, hudName lists. If anything else needs changing, the work stops and goes back to the human.

### 8.2 New self-test cases

- **`tf_weapons_selftest.cpp` `TestAugA2`:** constants (id 19, clip 30, give 30, carry 90, weight 25, cycles 0.0825/0.135,
  FOV 55, reload 3.3, penalty 10, chamber true, ejects true, `auga2_e` 0..5); registry row (code, classname, hudName,
  modes 3 default 2, class MarksmanRifle); `Resolve( "aug-a2" )`, `Resolve( "weapon_auga2" )` → the row,
  `Resolve( "aug" )`, `Resolve( "weapon_aug" )` → nullptr; asset macro strings (models, fire, dryfire, zoom, reticle paths)
  < 64 chars; `DefaultCarryFor` 90 ≤ 180; bullet 15: `DamageAtDistance` 0/500/1000/2000/3000 → 32/30/29/27/25, head ×4 =
  128; armoury `Find( 7 )` → `weapon_auga2`, its w_ model, "AUG", `At( 5 )`; `Decide` item 7 free → TakeWeapon, held →
  TakeAmmo, at cap → RefuseAtCap, other primary → RefuseSlotFull; `tf_trigger::ArmouryMode( AUGA2_TRIGGER_MODES ) ==
  kFullAuto`; P12q class rule holds for the AUG (crosshair shown).
- **`tf_accuracy_selftest.cpp` `TestAugA2Profile`:** `NextAccuracy` k = 0 → 0.2, 1 → 0.30465, 5 → 0.88140, 6 → 1.0; standing
  rest 0.004; air rest 0.035 + 0.4 × 0.2 = 0.115; `ModeForTrigger` FA and Semi give equal spreads for every tier.
- **`tf_trigger_selftest.cpp`:** AUG context default FA; `SetTriggerMode` 1 and 2 accepted, 4 refused; `NextSupported`
  FA → Semi → FA; `FallbackShootAnimLength` 3..5 = 0.4; the installed `v_aug-a2.mdl` shoot sequences within 1 ms of the
  fallback (missing model = FAIL "run scripts\import-dev-assets.bat").
- **`scope_selftest.cpp`:** the AUG row values; `IsValidRow`; `AccuracyMode( WEAPON_AUGA2, *, zoomed )` = the non-scoped
  rule (`zoomSelectsTier` false); live AUG context: `SecondaryAttack` 0 → 55 → 0, a shot while zoomed keeps FOV 55 and
  resume 0, `Reload` with rounds missing → FOV 0, `Holster` → FOV 0; `WriteNetExtra`/`ReadNetExtra` round trip of kick
  direction 1.
- **`crosshair_selftest.cpp`:** `ComputeVisibility` with the AUG (not zoomed, overlay off) → Dynamic; overlay on → Hidden;
  an AUG sample's radius is the same zoomed and not zoomed.

### 8.3 Smoke runs (`evidence/`; developer 2, `sv_cheats 1`; screenshots in `.tools/p12r/`, crops ≤ 150 KB committed, each looked at)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 release and dev builds; every suite | 0 failed |
| E2 | `scripts\import-dev-assets.bat` | `96 of 96`; console of a map load with `developer 2` has no `truncated` line for the AUG sounds; a renamed source → AUG block skipped |
| E3 | `fy_dust_c11` load | `TF armoury: kept 12 of 64 …` (the four item-7 armouries kept); walk over one with the primary free → `take-weapon`, `TFTRIGGER armoury-default w=aug-a2 mode=full-auto`; HUD `30 / 90`, 2 bullets, name AUG A2 |
| E4 | `give aug-a2`; T twice | FA → Semi → FA; indicator 2 → 1 → 2; switch sound |
| E5 | each mode, Fire held 1 s then 10 clicks, unzoomed and zoomed | FA ≈ 12 shots ≥ 0.0825 apart unzoomed, ≈ 7 shots ≥ 0.135 apart zoomed; Semi one shot per click; every shot `TFANIM shoot`/`TFSOUND` |
| E6 | zoom: right click, move, shoot FA, reload, switch weapon, die | `TFSCOPE zoom=1 fov=55`; overlay with the AUG reticle; blur while moving (`TFSCOPE blur steady=0`), none still; view model hidden; no crosshair zoomed; FA keeps the zoom; reload/holster/death → `zoom=0`; screenshots zoomed still, zoomed moving, unzoomed with crosshair |
| E7 | screenshots: muzzle flash at the barrel tip, a shell leaving the ejection port, B's third-person tracer | as described; shell offsets adjusted |
| E8 | `tf_spread_log 1`: 5 FA then 5 Semi shots standing; same zoomed | first shot 0.004 in every case (zoom and mode do not change the cone) |
| E9 | crosshair: unzoomed FA hold | the P10b crosshair grows and recovers; hidden while zoomed |
| E10 | listen server `fy_dust_c11 +maxplayers 4`, client B `cl_lw 1`: armoury take, modes, zoom, FA, reload, death drop (Semi) picked up by A | B/host `side=client`/`side=server` pairs agree (`TFTRIGGER`, `TFSCOPE`, `TFKICK`); zero `TFANIMSYNC`; host hears B's zoom click and shots; A's pick-up fires Semi (P12p) |
| E11 | B `cl_lw 0`: zoom and one FA burst | server lines only; B's overlay and indicator follow |
| E12 | release `scripts\smoke-map.bat fy_dust_c11 60` | no `Host_Error` |

## 9. Done when

Clean x64 builds; every self-test passes with only the confirmed §8.1 changes; E1-E12 logged; no `Host_Error`;
`TACTICAL_FORCE.md`/`README.md` updated; fork PR merged and tagged `tf-base-42`; `hl` PR merged; nothing third-party
committed. Conventions: CLAUDE.md asset layout (`models/weapons/aug-a2/{v,p,w}_aug-a2.mdl`, `sound/weapons/aug-a2/aug-a2.wav`,
`<role>_aug-a2.wav`, `sprites/weapons/aug-a2/<role>_aug-a2.spr`), attachment 0 muzzle / 1 shell, fork style, `TF<TAG>` logs.

## 10. Risks

- **R-R1 — Reload animation 4.23 s vs CS 3.3 s:** the magazine is full at 3.3 s; firing then cuts the last 0.9 s of the
  animation (all reload sounds have started by 3.05 s). OQ-R5.
- **R-R2 — Retail CS item 7:** many CS maps contain AUG armouries; they now spawn AUGs where they were removed.
- **R-R3 — CS RED WAVs with junk chunks** parse safely today (§2.2); a future stricter loader could reject them.
- **R-R4 — The reticle is drawn black** (OQ-Q2); its red/blue marks lose their colour.
- **R-R5 — Shell origin** is fixed offsets tuned by eye (the TF event pattern).
- Deviations from CS (recorded): no penetration; linear speed blend; one rested accuracy after a reload; chamber 30 + 1
  (if OQ-R2 stands); Semi mode added; the AWP-style overlay and blur instead of CS's plain zoom; the zoom click.

## 11. Open questions (all resolved by the human 2026-11-29 at the recommended defaults)

- **OQ-R1 — Fire sound:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended CS RED's own `weapons\default\aug-1.wav` (the folder the human named; it differs
  from stock CS). Alternative: `weapons\TFM_WPN\default\aug-1.wav` (= stock CS `aug-1.wav`).
- **OQ-R2 — Chambered round:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **30 + 1** (the human's FAMAS rule for rifles). Alternative: CS, never 31.
- **OQ-R3 — Move speed when zoomed:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **240 always** (CS AUG). Alternative: an AWP-like slowdown when zoomed
  (e.g. 220).
- **OQ-R4 — Zoom after a shot:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **kept** (CS AUG; drop-and-resume would make full-auto through the scope
  flicker). Alternative: the AWP drop-and-resume.
- **OQ-R5 — Reload time:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **3.3 s** (CS, the FAMAS precedent). Alternative: 4.2 s (the animation length, the
  AWP precedent).
- **OQ-R6 — Weapon id 19** **RESOLVED (human, 2026-11-29): the recommended default.** (lowest free). Any free id 22-25, 27-29 works the same.
- **OQ-R7 — `weapon_aug` alias:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended none (no TF weapon has a CS alias). Alternative: link `weapon_aug` and add
  `aug` to `give`.

> **Decision note (human, 2026-11-30):** OQ-R1 is reversed. The AUG A2 main fire sound is the stock Counter-Strike `cstrike\sound\weapons\aug-1.wav` (SHA-256 `282f7370b8752b7b92f6f8b6ff5f5d140cde2548cf6a2b5fe37f4f8b97963476`), not the CS RED `weapons\default\aug-1.wav`. See `implementation-plan.md`.
