# P12s — `weapon_ar10` (AR-10 semi-automatic sniper rifle): architecture design

- **Task:** P12s (`plans/2026-11-30_2026-12-04/p12s-ar-10/`), item 2 of the human's 2026-11-29 request.
- **Feature ID:** none assigned (no product-owner pass). Suggested F12.17 "AR-10". `description.txt` is a DRAFT.
- **Depends on:** **P12r** (`tf-base-42`: same registry/armoury/self-test files, import script block order), **P12q**
  (scoped-weapon framework, `tf-base-41`), **P12p** (`tf-base-40`); as merged: P12o-B (`556nato`), P12g (`Settle` accuracy
  kind), P11o (AWP scope), P12m, P12e, P11p.
- **Status:** **ready** — the five existing self-test changes in §8.1 and every open question in §11 were approved by the
  human on 2026-11-29 ("approve", relayed by the coordinator; OQ-S3 = 30 + 1, the others at the recommended defaults).
- **Author:** architect agent, 2026-11-29. No production code written. Downloads read read-only with header readers run from
  the session scratch folder (files passed as arguments; nothing executed from the downloads). References: **[RGD]**
  ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839` (`wpn_shared/wpn_sg550.cpp`, `weapons.h:79-110, 1982-1994`,
  `weapontype.h`, `weapons.cpp:2501, 2678`) and **[CSC]** cs16-client `4120cba6ca205bed0e0b5e02a9ed51e08d73b080`
  (`cl_dll/events/event_sg550.cpp`).

## 1. Goal

Add the AR-10 as a semi-automatic sniper rifle with CS 1.6 SG550 handling, no crosshair unscoped, a one-level scope drawn
and behaving like the AWP's with its own reticle, and armoury item 21, identical on the predicting client and the server.

## 2. Findings

### 2.1 The download (`ar_-10_ultra_pack\AR -10 Ultra Pack`, read only)

| File (under `cstrike\`) | Size | SHA-256 | Notes |
|---|---|---|---|
| `models\v_sg550.mdl` | 2 959 140 | `8ec4913fb34932c9c26b24a9ebe80f5d3a27e9202daec67ba92e52ebac3f3377` | studio v10, 41 bones, 5 seq, 11 textures embedded, 1 seq group, 8 body parts, **2 attachments** |
| `models\p_sg550.mdl` | 2 379 132 | `aae8b7f327ac9811be24d1f26600d824b6b5ae7a7f435cfcf8a019f23ad5fb6a` | 13 bones, 1 seq, 9 textures embedded, 1 attachment (bone `flash`) |
| `models\w_sg550.mdl` | 2 428 972 | `8b165ccbce32a57382e725fad28da948c38260a0b66d140a6f11945df943b401` | 1 bone, 1 seq, 9 textures embedded |
| `sound\weapons\sg550-1.wav` | 85 046 | `4517881096a4465d06a3ea1a13ee5d2f197482fc84367393046e8d78d00f8d86` | PCM mono 22 050 Hz 16-bit, 1.927 s; **`sg550-2.wav` is byte-identical** |
| `sound\weapons\sbr_clipout.wav` | 20 046 | `c52e73afdbf5394cfe9ecb8863715baa56832f2818996b5fc202cef0889d8045` | 16-bit 22 050, 0.454 s |
| `sound\weapons\sbr_clipin.wav` | 25 046 | `018ae7ba36527e1dc60cdf3497f1e76e360c093c15523235a9e4b9499f5f0c70` | 16-bit 22 050, 0.567 s |
| `sound\weapons\sbr_boltpull.wav` | 20 046 | `f6ae3110c41173bd383fe7a41f140d5191e3f5ca60da8d631949307f5d064868` | 16-bit 22 050, 0.454 s |
| `gfx\vgui\sg550.tga`, `..\Texture Pack\…`, `..\*.jpg`, `..\Render.jpg` | — | — | buy-menu image, alternative skins, screenshots: **not used** |
| `..\Creidts.txt` | 450 | — | models SoulSlayer, Twinkie Masta, Hav0c, Stoke; skins Kimono, Twinkie masta, Stoke; sounds Valve, xLongWayHome, Teh Strelok; animations CaptainRev; port/compile Blaze The Cat, X-HaN. No licence: personal use, dev install only, never committed or copied |

Every WAV's `data` length fits the file (no repair).

`v_sg550.mdl` sequences (order = [RGD] `weapons.h:1988-1994` `sg550_e`):

| # | Label | Frames @ fps | `( n − 1 ) / fps` | Events |
|---|---|---|---|---|
| 0 | `idle` | 32 @ 30 | 1.0333 s | — |
| 1-2 | `shoot1`, `shoot2` | 32 @ 35 | **0.8857 s** | f0 5001 "22" |
| 3 | `reload` | 138 @ 36 | 3.8056 s | f23 `weapons/sbr_clipout.wav`; f52 `weapons/sbr_clipin.wav`; f91 `weapons/sbr_boltpull.wav` (all start by 2.53 s) |
| 4 | `draw` | 47 @ 33 | 1.3939 s | f15 5004 `weapons/sbr_forearm.wav` — **not in the pack** (OQ-S7) |

- **Attachments (CLAUDE.md rule holds).** Both on bone `Mesh_0009` (root (9.54, −31.42, −12.62)): **0** at local
  (−0.6, −65.5, 5.7) → root y −96.9; **1** at (0, −3.0, 6.0) → root y −34.4, z −6.6. The magazine bone `Mag` is at y −35.8,
  z −17.9 and `bolt` at y −27.9: attachment 0 is ~61 units forward of the magazine → **the muzzle**; attachment 1 sits above
  the magazine/bolt → **the ejection port**. E7 confirms in game.
- Renaming is safe (textures embedded, no `T.mdl`/`01.mdl`). Longest path `models/weapons/ar-10/v_ar-10.mdl` = 31 chars.

### 2.2 Scope sprite (`…\1main\sprites\scope_sg550.spr`, read only)

| Size | SHA-256 | Format |
|---|---|---|
| 309 966 | `3e07b69da23643b4693988473d89f4f69f8f80654e1e29e07014c4432f8a8c3b` | `IDSP` v2, type 2, texFormat 3, **556 × 556**, 1 frame (the AWP reticle's format) |

A heavy duplex cross with a thin centre and a bullet-drop scale (marks 2-5) below the centre, worn speckles (looked at as a
PNG). It is the pack's SG550 reticle, so it matches the item the AR-10 replaces. Other pack candidates (`scope_g3sg1`,
`scope_scout`) are for other rifles (OQ-S8).

### 2.3 CS install (`%CS_ROOT%\cstrike`, read only)

`640hud14.spr` / `640hud15.spr` (hashes in P12r §2.4) hold the SG550 select icons at **`0 180 170 45`** (CS
`weapon_sg550.txt`). `zoom.wav` and `dryfire_rifle.wav` as P12r. The 5.56 NATO shell/pick-up/icon come from the FAMAS block.

### 2.4 CS 1.6 SG550 reference ([RGD] `wpn_sg550.cpp` unless stated)

| Quantity | CS 1.6 | Source |
|---|---|---|
| Ammo / clip / give / weight / slot / position | `556Nato` / 30 / 30 / 20 / 0 / 16 | `:48-57`, `weapontype.h:199, 169, 230` |
| Damage / range modifier / distance / penetration | 70 / 0.98 / 8192 / 2 | `weapons.h:1984-1985`, `:171` |
| Cycle | **0.25 s**, semi-automatic (CS fires once per press for snipers) | `:100-112` |
| Zoom | 90 → 40 → 15 → 90, `zoom.wav` (CHAN_ITEM, 0.2, 2.4), +0.3 s | `:71-94` |
| Spread | air 0.45·(1 − acc); moving (> 0 u/s) 0.15; duck 0.04·(1 − acc); stand 0.05·(1 − acc); **+0.025 unzoomed** | `:96-124` |
| Accuracy | each shot: acc = 0.65 + 0.35 × (time since the previous shot), max 0.98; deploy 0.9 (ReGameDLL fix) | `:126-136`, `:64-66` |
| Kick (retail branch) | `punch.x −= U(0.75, 1.25) + punch.x × 0.25; punch.y += U(−0.75, 0.75)` (shared seeds +4, +5) | `:196-199` |
| Reload / dry fire / idle | 3.35 s, unzooms; +0.2 s; idle 1.8 s after a shot, 60 s | `weapons.h:1986`, `:202-218`, `:143`, `:189`, `:233` |
| Move speed | 210, **150 zoomed** | `weapons.h:1982-1983`, `:238-241` |
| Client event | random shoot1-2, `sg550-1.wav`, `rshell`, right-handed offsets (17, −8, 10) | [CSC] `event_sg550.cpp:50-66` |
| Armoury | `ARMOURY_SG550` = **21** (a ReGameDLL addition like FAMAS 20: retail maps never contain it); row `{ "weapon_sg550", "556Nato", 90, … }`; `models/w_sg550.mdl` | `weapons.h:102`, `weapons.cpp:2501, 2678` |

## 3. Database / API / environment

- **Database changes:** none.
- **API changes:** none. Game protocol: new event `events/ar10.sc`; `weapon_data_t.iuser3` = scope resume (P12q base,
  always 0 here); `delta.lst` unchanged.
- **Environment variables (import script only; no secret):**

| Name | Purpose | Required | Default | Read by | Validation |
|---|---|---|---|---|---|
| `TF_AR10_ADDON_DIR` | the pack's `cstrike` folder | no | `%USERPROFILE%\Downloads\ar_-10_ultra_pack\AR -10 Ultra Pack\cstrike` | `import-dev-assets.bat` | all-or-nothing block |

`TF_SCOPE_ADDON_DIR`, `CS_ROOT` reused.

## 4. Design

### 4.1 Identifiers

| Item | Value | Justification |
|---|---|---|
| Code / classname / classes | **`ar-10`** / `weapon_ar10` / `CAR10` (server), `CAR10WeaponContext` (shared) | the human's classname; the registry rule |
| Weapon id | **20** (`WEAPON_AR10`) | lowest free after the AUG's 19 (CS 13 is in the HL range) |
| Class | `WeaponClass::SniperRifle` | no crosshair unscoped (P12q rule) |
| HUD name | `"AR-10"` | the font covers `-` (`hud_panels.cpp:73`) |
| Slot / position / weight | 0 / **5** / 20 | next free primary position |
| Player animation set | `"bow"` | the AWP's set (HL `player.mdl` has no `rifle`) |
| Clip / give / chamber | 30 / 30 / **chamber: 30 + 1** | clip CS SG550 (the pack replaces it), OQ-S2; chamber **decided by the human 2026-11-29 (OQ-S3)**: the FAMAS/AUG rule (P11f flag) — a reload with rounds left fills to 31, from empty to 30; a new AR-10 comes with 30 loaded |
| Ammo | `556nato`, DefaultCarry **90** | CS SG550 ammo. OQ-S1 (a real AR-10 fires 7.62 NATO) |
| Trigger modes | `tf_trigger::kSemiOnly` | the human: semi-auto only |
| Speed penalty | **40**, **100** zoomed (210 / 150) | CS `SG550_MAX_SPEED*` |
| Scope row | `{ WEAPON_AR10, 40, true, true, false, 1.5f, true, reticle, zoom sound }` | FOV 40 one level (the AWP's single-level rule, OQ-W1; CS has 40/15, OQ-S5); no crosshair unscoped; view model hidden; **no** drop-and-resume (CS SG550 keeps the zoom, OQ-S6); zoom picks the tier (CS +0.025 unscoped) |
| Reticle / zoom sound | `sprites/weapons/ar-10/scope_ar-10.spr` / `weapons/ar-10/zoom_ar-10.wav` | convention |
| Fire event | `events/ar10.sc` | |
| Bullet | `BULLET_PLAYER_556NATO_AR10` appended (= 16): `{ …, 70, 0.98f, 8192.0f, "AR-10" }` | CS damage 70 |

### 4.2 Weapon context (`game_shared/weapons/ar10.{h,cpp}`)

```cpp
#define WEAPON_AR10		20
#define AR10_CODE		"ar-10"
#define AR10_CLASSNAME		weapon_ar10
#define AR10_MAX_CLIP		30	// [RGD] weapontype.h:199 (OQ-S2)
#define AR10_DEFAULT_GIVE	30	// [RGD] weapontype.h:169
#define AR10_DEFAULT_CARRY	90
#define AR10_AMMO		"556nato"	// OQ-S1
#define AR10_WEIGHT		20	// [RGD] weapontype.h:230
#define AR10_CYCLE_TIME		0.25f	// [RGD] wpn_sg550.cpp:100-112
#define AR10_ZOOM_FOV		40
#define AR10_RELOAD_TIME	3.35f	// [RGD] weapons.h:1986 (the model's reload is 3.81 s; its sounds all start by 2.53 s; OQ-S9)
#define AR10_DEPLOY_DELAY	0.75f	// CS DefaultDeploy
#define AR10_DRY_DELAY		0.2f
#define AR10_IDLE_AFTER_SHOT	1.8f
#define AR10_IDLE_TIME		60.0f
#define AR10_DISTANCE		8192.0f
#define AR10_SPEED_PENALTY	40.0f	// 250 - 210
#define AR10_SPEED_PENALTY_ZOOM	100.0f	// 250 - 150
#define AR10_UNSCOPED_ADD	0.025f	// [RGD] wpn_sg550.cpp:121-124
#define AR10_SETTLE_TIME	( 0.33f / 0.35f )	// 0.943 s: acc 0.65 -> 0.98 at 0.35 per s ([RGD] :126-136)
#define AR10_CHAMBER		true	// [human] 2026-11-29 (OQ-S3): 30 + 1, the FAMAS / AUG rule (P11f)
#define AR10_EJECTS_SHELLS	true
#define AR10_TRIGGER_MODES	tf_trigger::kSemiOnly
#define AR10_SHOOT_ANIM_TIME	tf_shoot_anim::FrameLength( 32, 35.0f )	// 0.886 s
enum ar10_e { AR10_IDLE = 0, AR10_SHOOT1, AR10_SHOOT2, AR10_RELOAD, AR10_DRAW };	// = the model and [RGD] sg550_e
namespace ar10 { inline float SpeedPenaltyFor( bool zoomed ) { return zoomed ? AR10_SPEED_PENALTY_ZOOM : AR10_SPEED_PENALTY; } }

class CAR10WeaponContext : public CScopedWeaponContext
{
public:
	CAR10WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );
	int iItemSlot() override { return 1; }
	int GetItemInfo( ItemInfo *p ) const override;	// iSlot 0, iPosition 5
	bool Deploy() override;			// DefaultDeploy( v_, p_, AR10_DRAW, "bow" ), ScopedDeploy(), next attack +0.75 s
	void PrimaryAttack() override;		// §4.3
	void Reload() override;			// tf_reload::CanReload( 30, AR10_CHAMBER, clip, reserve ); ScopedReload(); DefaultReload( 30, AR10_RELOAD, 3.35 ): fills to 31 with rounds left, 30 from empty (the FAMAS pattern)
	void WeaponIdle() override;		// idle anim when the clip is not empty, +60 s
	float FallbackShootAnimLength( int iAnim ) const override;	// SHOOT1..2 -> 0.886 s
	const char *EmptySound() const override;	// TF_WEAPON_SOUND( AR10_CODE, "dryfire" )
	float GetSpeedPenalty() const override { return ar10::SpeedPenaltyFor( IsZoomed()); }
	uint16_t m_usFireAR10;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CAR10WeaponContext> { static constexpr int32_t value = WEAPON_AR10; };
```

### 4.3 `PrimaryAttack`

Clip 0 → one dry click per press (+0.2 s). Else: `spread = ConsumeShotSpread( tf_scope::AccuracyMode( WEAPON_AR10,
false, IsZoomed()))` (zoomed → scoped tiers); `ScopedShot()` (no-op); `--m_iClip`; `SendShootAnim( AR10_SHOOT1 +
GetRandomInt( seed, 0, 1 ))`; server `PLAYER_ATTACK1`, `EF_MUZZLEFLASH`, `BIG_EXPLOSION_VOLUME`, `NORMAL_GUN_FLASH`
([RGD] `:160-161`); `FireBullets( 1, …, 8192, spread, BULLET_PLAYER_556NATO_AR10, seed )`; `NoteShotResult`; next
primary/secondary `GetNextPrimaryAttackDelay( 0.25 )`; fire event; kick (§4.5); idle +1.8 s. Semi latch (P12i).

### 4.4 Accuracy (`game_shared/weapons/tf_accuracy.cpp`) — `ProfileKind::Settle` (the P12g sniper model)

CS SG550's accuracy is a pure function of the time since the previous shot, linear from 0.65 to 0.98 over 0.943 s, and every
spread is linear in `1 − acc`, so the P12g Settle blend (worst right after a shot → settled after `settleTime`, `holdTime`
0) reproduces it exactly:

| Tier (air, move, duck, stand) | Worst (acc 0.65, settle 0) | Settled (acc 0.98, settle 1) |
|---|---|---|
| Scoped (Primary) | (**0.1575**, 0.15, 0.014, 0.0175) | (**0.1575**, 0.15, 0.0008, 0.001) |
| Unscoped (Secondary) | each + 0.025 | each + 0.025 |

`settle = { worstPrimary, worstSecondary, holdTime 0.0, settleTime AR10_SETTLE_TIME, stillSpeed 10, moveSpeed 150 }` (the
AWP's movement blend). **Air (TF deviation, OQ-S4):** CS's 0.45·(1 − acc) makes a rested rifle *more* accurate in the air
(0.009) than standing after a shot; TF keeps the CS right-after-a-shot value 0.1575 in both columns. The Settle clock
survives holster/deploy/reload and a new weapon is rested (P12g A10). Registry row `{ WEAPON_AR10, &kAR10 }`, `csName "SG550"`.

### 4.5 Kick (`game_shared/weapons/tf_recoil.{h,cpp}`)

```cpp
// P12s: CS 1.6 SG550 (retail branch, [RGD] wpn_sg550.cpp:196-199): punchX -= up + punchX * 0.25; punchY += side. Pure.
void CsSniperPunch( float up, float side, float &punchX, float &punchY );
```

`up = GetRandomFloat( KickSeed( seed ), 0.75, 1.25 )`, `side = GetRandomFloat( KickSeed( seed ) + 1, −0.75, 0.75 )`; the
current predicted punch is read and set (the FAMAS pattern); no networked state.

### 4.6 Server entity, client event, wiring

As P12r §4.6, with: `server/weapons/weapon_ar10.{h,cpp}` (`LINK_ENTITY_TO_CLASS( weapon_ar10, CAR10 )`; precache v/p/w,
`shell_556nato`, fire, dryfire, zoom, the three baked `sbr_*.wav` that exist — not `sbr_forearm.wav`);
`client/events/ar10_fire_event.{h,cpp}` (random shoot1-2 locally, shell at once from attachment 1 with the CS right-handed
start (17, −8, 10) tuned by E7, tracer, `TF_WEAPON_FIRE_SOUND( AR10_CODE )` on `CHAN_WEAPON`, pitch 94 + rand( 0, 15 ));
factory case; registry row `{ AR10_CODE, "weapon_ar10", WEAPON_AR10, "AR-10", AR10_TRIGGER_MODES,
WeaponClass::SniperRifle }`; `tf_carry` 90; `tf_scope` row; armoury row.

### 4.7 Armoury

New **last** row `{ 21, "weapon_ar10", TF_WEAPON_MODEL( AR10_CODE, "w" ), "SG550" }` ([RGD] `ARMOURY_SG550` = 21). Quantity
1, the P12m take rules, P12p mode rule (Semi-only → Semi). No `weapon_sg550` alias (OQ-S10). Item 21 is not on
`fy_dust_c11` or `tf_armourytest`: tested with `tf_dev_armoury 21` (OQ-S11).

### 4.8 Committed content (`hl`)

`content/tactical-force/events/ar10.sc`; `content/tactical-force/sprites/weapon_ar10.txt` (FAMAS layout; weapon /
weapon_s `weapons/ar-10/select_ar-10` / `select-active_ar-10` `0 180 170 45`; ammo `ammo/556nato/hud_556nato 0 96 24 24`;
crosshair/autoaim lines as the AWP's).

## 5. Dev assets (`scripts/import-dev-assets.bat`, AR-10 block, all-or-nothing, after the AUG block)

Total **96 → 108** (12 rows). `%A10%` = `%TF_AR10_ADDON_DIR%`.

| Source (read only) | Destination | SHA-256 |
|---|---|---|
| `%A10%\models\v_sg550.mdl` / `p_sg550.mdl` / `w_sg550.mdl` | `models\weapons\ar-10\{v,p,w}_ar-10.mdl` | §2.1 |
| `%A10%\sound\weapons\sg550-1.wav` | `sound\weapons\ar-10\ar-10.wav` | `45178810…78d00f8d86` |
| `%A10%\sound\weapons\sbr_clipout.wav`, `sbr_clipin.wav`, `sbr_boltpull.wav` | `sound\weapons\` same names (baked) | §2.1 |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\ar-10\dryfire_ar-10.wav` | `c80e1ae2…a636b60ed6` |
| `%CS%\sound\weapons\zoom.wav` | `sound\weapons\ar-10\zoom_ar-10.wav` | `15bc0611…be3fd9ef` |
| `%CS%\sprites\640hud14.spr` / `640hud15.spr` | `sprites\weapons\ar-10\select_ar-10.spr` / `select-active_ar-10.spr` | P12r §2.4 |
| `%TF_SCOPE_ADDON_DIR%\scope_sg550.spr` | `sprites\weapons\ar-10\scope_ar-10.spr` | `3e07b69d…c4432f8a8c3b` |

`sg550-2.wav` (identical) and `Creidts.txt` are never copied. Full hashes from §2.

## 6. Contract summary

| Unit | Contract |
|---|---|
| `ar10.h` | constants §4.2, `ar10_e`, `ar10::SpeedPenaltyFor`, `CAR10WeaponContext`, `AssignedWeaponID` |
| `tf_recoil` | `CsSniperPunch` |
| Data rows | registry `ar-10` (20, SniperRifle, Semi only); `tf_accuracy` `kAR10` (Settle); `tf_ballistics` bullet 16 (70, 0.98); `tf_carry` 90; `tf_scope` row (40, true, true, false, 1.5, true, …); `tf_armoury` item 21 |
| Content | `events/ar10.sc`, `sprites/weapon_ar10.txt` |
| Invariants | never more than one shot per press; no crosshair unless zoomed (and none zoomed: the overlay); the zoom never survives a reload start, holster or death |

## 7. Files to create / change

Fork, branch `tf/p12s-ar-10` from `tf-base-42`, tag **`tf-base-43`**: `game_shared/weapons/ar10.{h,cpp}` (new);
`game_shared/item_info.h`, `tf_ballistics.cpp` (bullet 16); `tf_accuracy.cpp`, `tf_carry.cpp`, `tf_weapon_registry.cpp`,
`tf_scope.cpp`, `tf_armoury.{h,cpp}` (rows); `tf_recoil.{h,cpp}` (§4.5); `server/weapons/weapon_ar10.{h,cpp}` (new);
`server/weapons.cpp`, `server/entities/armoury_entity.cpp`; `client/events/ar10_fire_event.{h,cpp}`,
`game_event_manager.{h,cpp}`; `client/weapon_predicting_context.cpp` (factory); the five self-test files (§8);
`TACTICAL_FORCE.md`. `hl`, `features/p12s-ar-10`: gitlink → `tf-base-43`; §4.8 content; `import-dev-assets.bat` (§5);
`README.md`; evidence.

## 8. Tests to define

### 8.1 Existing tests that must change — **approved by the human, 2026-11-29** (rows 1-5)

| # | File:line (at `tf-base-39`; re-located at `tf-base-42`) | Today (after P12r) | Change | Why |
|---|---|---|---|---|
| 1 | `tf_trigger_selftest.cpp:204-205` `TestModeTable` | `Count() == 6`; Semi-only list "HK USP, Colt Python, AWP and M3" | `Count() == 7`; the AR-10 joins the Semi-only rows (message lists it) | a seventh row |
| 2 | `tf_accuracy_selftest.cpp:123-124` `TestGetProfile` | exceptions 16/17/18/19/21/26 | add `WEAPON_AR10` (20) | the AR-10 profile |
| 3 | `tf_weapons_selftest.cpp` world-model guard (`:728-741`) | six branches | add `AR10_CODE` | the guard's instruction |
| 4 | `tf_weapons_selftest.cpp:814-815` (FAMAS test) | `Find( 21 ) == NULL` ("19, 21 and 30 stay unmapped"); `Count() == 6` | `Find( 21 )` → the AR-10 row (moved to the AR-10 test); keep `Find( 19 )`/`Find( 30 ) == NULL`; `Count() == 7` | item 21 mapped |
| 5 | `tf_weapons_selftest.cpp:1184-1189` `TestArmoury` | `others` excludes 7, 10, 11, 20, 25, 29; `Count() == 6` | also exclude 21; `Count() == 7 && At( 6 ).item == 21` | item 21 mapped |

### 8.2 New self-test cases

- **`tf_weapons_selftest.cpp` `TestAR10`:** constants (id 20, clip 30, give 30, carry 90, weight 20, cycle 0.25, FOV 40,
  reload 3.35, penalties 40/100 → 210/150, chamber true, ejects true, `ar10_e` 0..4); registry row (hudName "AR-10",
  Semi only, SniperRifle); `Resolve( "ar-10" )`, `Resolve( "weapon_ar10" )` → row; `Resolve( "sg550" )`,
  `Resolve( "weapon_sg550" )` → nullptr; asset strings < 64; bullet 16 `DamageAtDistance` 0/500/1000/2000/3000 →
  70/68/67/64/62, head ×4 = 280; chamber (the FAMAS checks, `tf_weapons_selftest.cpp:782-789` pattern): `ReloadTarget( 30, true, 20 ) == 31`,
  `( …, 0 ) == 30`, `( …, 31 ) == 31`; `RoundsToLoad( 30, true, 20, 90 ) == 11`, `( …, 0, 90 ) == 30`, `( …, 20, 5 ) == 5`;
  `CanReload( 30, true, 31, 90 )` false, `( …, 30, 90 )` true, `( …, 12, 0 )` false; `ForNewWeapon` → 30 loaded + 90 reserve (no chambered
  round on a new weapon); armoury `Find( 21 )` → `weapon_ar10`, w_ model, "SG550", `At( 6 )`; `Decide` cases;
  `ArmouryMode( kSemiOnly ) == kSemi`; P12q class rule (hidden unscoped).
- **`tf_accuracy_selftest.cpp` `TestAR10Profile`:** scoped standing: age 0 → 0.0175, age 0.25 → 0.0175 − 0.0165 × 0.265
  ≈ 0.01313 (CS acc 0.7375 → 0.05 × 0.2625 = 0.013125), age ≥ 0.943 → 0.001; unscoped each + 0.025; ducking 0.014 → 0.0008;
  moving ≥ 150 u/s 0.15 at every age; air 0.1575 at every age; `ResetState` keeps the age (Settle); `MarkRested` → settled.
- **`tf_accuracy_selftest.cpp` `TestCsSniperPunch`:** punch (0, 0), up 1, side 0.5 → (−1, 0.5); punch (−4, 1), up 1,
  side −0.5 → (−4 − 1 + 1 = −4, 0.5); identical inputs → identical outputs.
- **`tf_trigger_selftest.cpp`:** AR-10 context Semi, `SetTriggerMode( 2 )` refused; `switch_fire_mode` → `SingleMode`;
  `FallbackShootAnimLength` 1..2 = 0.886; the installed `v_ar-10.mdl` shoot sequences within 1 ms.
- **`scope_selftest.cpp`:** the AR-10 row values and `IsValidRow`; `AccuracyMode( WEAPON_AR10, *, true/false )` = Primary /
  Secondary; live context: zoom 0 → 40 → 0; a zoomed shot keeps FOV 40 and resume 0; `GetSpeedPenalty` 100 zoomed, 40
  not; reload/holster → FOV 0.
- **`crosshair_selftest.cpp`:** `ComputeVisibility` for the AR-10 not zoomed → Hidden (hipHidden); zoomed → Hidden
  (scopeActive).

### 8.3 Smoke runs (as P12r §8.3, AR-10)

| ID | Run | Pass condition |
|---|---|---|
| E1 | clean x64 builds; every suite | 0 failed |
| E2 | import | `108 of 108`; no `truncated` lines; renamed source → AR-10 block skipped |
| E3 | `fy_dust_c11`: `tf_dev_armoury 21`, take; `give ar-10` | `take-weapon`, `TFTRIGGER armoury-default w=ar-10 mode=semi`; HUD `30 / 90`, 1 bullet, "AR-10"; T → `switch-refused reason=single-mode` |
| E4 | Fire held 2 s, then clicks at max rate | one shot per press; shots ≥ 0.25 s apart |
| E4b | chamber: fire 10, R; empty the magazine, R; R at 31 | `31 / …` after the first reload, `30 / …` after the empty one, nothing at 31 (no animation, zoom kept) |
| E5 | no crosshair unscoped (screenshot); zoom, move (blur), shoot (zoom kept), reload, switch, die | `TFSCOPE zoom=1 fov=40`; AR-10 reticle; blur when moving; `TFSPEED max=150` zoomed, 210 not; zoom dropped on reload/holster/death |
| E6 | `tf_spread_log 1`: two scoped shots 0.25 s apart, one after 1 s rest; one unscoped | ≈ 0.0175 → ≈ 0.0131; rest 0.001; unscoped + 0.025 |
| E7 | screenshots: muzzle flash at attachment 0; shell from attachment 1; B's third-person tracer | as described |
| E8 | listen server, B `cl_lw 1` and `cl_lw 0` | client/server pairs agree; zero `TFANIMSYNC`; host hears B's zoom click and shots; death drop picked up by A |
| E9 | draw with `developer 2` | at most one missing-sound line for `weapons/sbr_forearm.wav` per map (OQ-S7) |
| E10 | release `smoke-map.bat fy_dust_c11 60` | no `Host_Error` |

## 9. Done when

As P12r §9, tag `tf-base-43`, and the confirmed §8.1 changes only.

## 10. Risks

- **R-S1 — Missing draw sound** `sbr_forearm.wav`: silent draw and a developer-level missing-sound line (OQ-S7).
- **R-S2 — Item 21 is a ReGameDLL addition**: retail CS maps never contain it.
- **R-S3 — 30-round magazine and 5.56 NATO** follow CS's SG550, not a real AR-10 (20 rounds, 7.62 NATO) (OQ-S1/S2).
- **R-S4 — Reload animation 3.81 s vs CS 3.35 s** (OQ-S9): a shot right after 3.35 s cuts the last 0.46 s of the
  animation; all reload sounds have started by 2.53 s.
- Deviations from CS (recorded): 30 + 1 chambered round (human, OQ-S3); one zoom level (FOV 40); no penetration; air spread fixed at 0.1575; TF movement blend
  (10 → 150 u/s) instead of "any movement = 0.15"; the AWP-style overlay, blur and click.

## 11. Open questions (all resolved by the human 2026-11-29)

- **OQ-S1 — Ammo:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **5.56 NATO** (CS SG550, shared with the FAMAS/AUG). Alternative: a new `762nato` type
  (new ammo row, pick-up entity, HUD icon, carry values).
- **OQ-S2 — Magazine:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **30** (CS). Alternative: 20 (a real AR-10).
- **OQ-S3 — Chambered round: RESOLVED by the human, 2026-11-29: 30 + 1** (the FAMAS/AUG rule). Applied in §4.1, §4.2, §8.2, §8.3 (E4b).
- **OQ-S4 — Air spread:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **0.1575 always** (see §4.4). Alternative: CS exactly (0.009 when rested).
- **OQ-S5 — Zoom levels:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **one level, FOV 40** (the human's AWP choice). Alternative: CS 40 → 15.
- **OQ-S6 — Zoom after a shot:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **kept** (CS SG550). Alternative: the AWP drop-and-resume after each shot.
- **OQ-S7 — Missing `sbr_forearm.wav`:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **leave it missing** (silent draw). Alternative: install CS's
  `aug_forearm.wav` under the baked name `sound/weapons/sbr_forearm.wav`.
- **OQ-S8 — Reticle:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended `scope_sg550.spr` (the pack's reticle for the replaced weapon). Alternatives:
  `scope_g3sg1.spr`, `scope_scout.spr`.
- **OQ-S9 — Reload time:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended **3.35 s** (CS). Alternative: 3.8 s (the animation).
- **OQ-S10 — `weapon_sg550` alias:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended none.
- **OQ-S11 — Test map:** **RESOLVED (human, 2026-11-29): the recommended default.** recommended no change to `tf_armourytest` (adding items 7/21 changes the approved Python test
  `test_gen_armourytest_map.py::test_armoury_items`); E3 uses `tf_dev_armoury 21`. Alternative: add them (one more existing
  test change).
