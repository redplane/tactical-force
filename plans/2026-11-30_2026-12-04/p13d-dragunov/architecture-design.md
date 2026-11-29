# P13d — Dragunov SVD sniper rifle (CS G3SG1 role, armoury item 9): architecture design

- **Task:** P13d (`plans/2026-11-30_2026-12-04/p13d-dragunov/`), item 3 of the human's 2026-11-30 request.
- **Feature ID:** none (no product-owner pass). Suggested F13.4. `description.txt` is a DRAFT.
- **Depends on:** **P13c** (`tf-base-53`; same registry, armoury, ammo, self-test and import files), P12q (scoped framework),
  P12s (AR-10: Settle profile and `CsSniperPunch`), P12u (sustained accuracy). Lands as `tf-base-54`.
- **Status:** **ready** — every open question in §10 (OQ-D1..D8, at the recommended defaults) and §8.1 were approved by the human on 2026-11-30 ("approves", relayed by the coordinator). See §14.
- **Author:** architect agent, 2026-11-30. No production code. References: **[RGD]** ReGameDLL_CS `1f16a7f2…d839`
  (`wpn_shared/wpn_g3sg1.cpp`, `weapons.h:1013-1025`, `weapontype.h`, `weapons.cpp:2666, 2487`), fetched 2026-11-30.

## 1. Goal

Add the Dragunov as a semi-automatic scoped sniper rifle in the CS G3SG1's role: G3SG1 damage, armoury item 9, and AR-10-style
sustained-fire accuracy with a 65 % floor, identical on the predicting client and the server.

## 2. Findings

### 2.1 The download `_3860-\DRAGUNOV\` (read only; the human chose `Model-1`)

There is no credits or licence file. The p_/w_ sequence and body names are `www.csexe.ru`. Personal use, dev install only, never
committed.

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `Model-1\v_g3sg1.mdl` | 1 572 576 | `94aeb0d1986a0674032066c46a066b5ee92cc0d430ea93a4da70f7f2e2491fab` | 54 bones, 5 seq, **att 0 bone `Body` (-1, -35.2, 1.75) = muzzle, att 1 (0.3, -8, 3) = shell** (plausible) |
| `Model-1\p_g3sg1.mdl` | 1 241 484 | `a2002d6229429447c1ac898530cee217d33b73b17e0aa18272b2a71fee91456a` | 13 bones, att 0 bone `flash` |
| `Model-1\w_g3sg1.mdl` | 1 241 484 | `8b155434c7fe25f5364b6c395d69431c8789da554f1e742b7ded876407fdb2e6` | **a p_-type model** (13 bones, `flash` attachment, same size as p_, 824 765 bytes differ); see R-1 |
| `Sounds\g3sg1-1.wav` (= `g3sg1-2.wav`, identical) | 37 921 | `348e66206513cc03d5ea4fe03acf94a12d2b3832408666336b32d0c2d5f09e44` | PCM mono 22 050 **8-bit**, 1.718 s |
| `Scope\g3sg1.spr` | 66 366 | `8abf2045383f1743e888b04eeae13de2a6869c71723753573d7a1223668ce224` | IDSP v2, 256 × 256, 1 frame: the pack's own reticle (OQ-D4) |
| `Scope\weapon_g3sg1.txt` | 518 | — | a CS HUD txt pointing `zoom` at `g3sg1`: not used (TF draws its own overlay) |
| `Model-2\*`, `Textures\*.bmp`, `*.jpg`, `Thumbs.db` | — | — | the other skin, previews: not used |

`v_g3sg1.mdl` sequences, in the order of [RGD] `weapons.h:1021-1025` (idle, shoot, shoot2, reload, draw):

| # | Name | fps / frames | Length | Events |
|---|---|---|---|---|
| 0 | ak47_idle | 30 / 1 | 0 | — |
| 1-2 | ak47_fire1, ak47_fire2 | 30 / 32 | 1.033 s | 5001 "22" @0 |
| 3 | ak47_reload | 38 / 103 | **2.684 s** | 5004 `weapons/g3sg1_clipout.wav` @16, `g3sg1_clipin.wav` @42, **`g3sg1_boltpull.wav`** @67 |
| 4 | ak47_draw | 30 / 33 | 1.067 s | — |

Missing from the pack: the three reload sounds, HUD sprites and the shell. The CS install has `g3sg1_clipout.wav`
(`52312827…1ad1db`) and `g3sg1_clipin.wav` (`17fa44af…aa0`), but **no `g3sg1_boltpull.wav`**; its slide sound is
`g3sg1_slide.wav` (`d392bce4…cb55a`) (OQ-D6). High-resolution scopes pack: `scope_g3sg1.spr` 556 × 556
(`555f4705886b73fbe6dc6ebd2990237c8bbab3c202fc5e66181b8104b2e94c48`).

### 2.2 CS 1.6 G3SG1 values ([RGD], verified)

| Value | CS | Source |
|---|---|---|
| Damage / range modifier | **80 / 0.98** | `weapons.h:1015-1016` |
| Distance, penetration, bullet | 8192, 3, `BULLET_PLAYER_762MM` | `wpn_g3sg1.cpp:168` |
| Cycle | 0.25 s, semi-automatic in practice | `:91-106` |
| Magazine / default give | 20 / 20 (TF: **10 / 10**, human 2026-11-30, OQ-D8) | `weapontype.h:209, :179` |
| Ammo | `762Nato`, MaxCarry 90, buy 30 | `:44`, `weapontype.h:255, :313` |
| Reload | 3.5 s (the model's is 2.684 s) | `weapons.h:1017` |
| Speed | 210, zoomed 150 | `weapons.h:1013-1014` |
| Zoom | 90 → 40 → 15 → 90, click `weapons/zoom.wav`, 0.3 s | `:64-87` |
| Spread tiers | air 0.45, moving 0.15, ducking 0.035, standing 0.055; unscoped + 0.025 | `:91-117` |
| Accuracy | acc = (time since last shot) × 0.3 + 0.55, max 0.98; 0.98 for the first shot; spread = (1 − acc) × tier | `:119-131, :168` |
| Kick (retail branch) | `punch.x -= rand(0.75, 1.75) + punch.x × 0.25; punch.y += rand(-0.75, 0.75)` (seeds +4, +5) | `:193-196` |
| Armoury | **item 9** `ARMOURY_G3SG1` (a retail CS item); row `{ "weapon_g3sg1", "762Nato", 30, MAX_AMMO_762NATO }` | `weapons.h:90`, `weapons.cpp:2666` |
| CS id | `WEAPON_G3SG1` = **24** (free in TF) | `weapontype.h` |

### 2.3 What "the accuracy will be the same as ar-10" means

The AR-10's tuning has two parts:

1. **Sustained-fire accuracy** (P12u): drop 5 % per shot, min 70 %, stable time 1.5 s (`ar10.h`).
2. **Spread model:** a `Settle` profile built from the CS SG550.

The human then says "but min accuracy will be 65 %", which is a sustained-fire property. So the architect reads the sentence as
**part 1: drop 5, stable 1.5, min 65**. Under that reading the spread model is the CS G3SG1's (the weapon whose role and damage it
takes), built the same way as the AR-10's. The other reading copies the AR-10's SG550 spread numbers as well (OQ-D2).

## 3. Design decisions

| # | Decision | Why |
|---|---|---|
| D1 | Weapon id **24** (`WEAPON_DRAGUNOV`, = the CS G3SG1 id); class **`weapon_dragunov`, code `dragunov`, HUD `DRAGUNOV`** (OQ-D1) | Free, and the CS id is reused as for USP, AWP, M3 and Colt. "sovietdragonoov" is read as the weapon's description, not the classname. |
| D2 | `CScopedWeaponContext`, class `SniperRifle` (no crosshair unzoomed; the self-test requires a scope row) | Sniper rule (P12q). |
| D3 | **Sustained (all three explicit, sniper rule):** `DRAGUNOV_MIN_ACCURACY 65`, `DRAGUNOV_ACCURACY_DROP 5`, `DRAGUNOV_ACCURACY_STABLE_TIME 1.5` (crouched 1.2 s); `SetSustainedAccuracy` in the constructor; a row in `tf_accuracy::SustainedFor` with `burstDrop` = drop | [human] 2026-11-30. The stable time is the AR-10's 1.5 s (`ar10.h` `AR10_ACCURACY_STABLE_TIME`). |
| D4 | Spread: `Settle` profile `kDragunov` built like `kAR10` from the G3SG1. Settled (acc 0.98) scoped: air 0.0090, moving 0.0030, ducking 0.0007, standing 0.0011. Worst (acc 0.55) scoped: 0.2025, 0.0675, 0.01575, 0.02475. Unscoped = (1 − acc) × (tier + 0.025): settled 0.0095 / 0.0035 / 0.0012 / 0.0016, worst 0.21375 / 0.07875 / 0.027 / 0.036. Settle time 0.43 / 0.3 = **1.433 s**, hold 0. Air is always the worst value (the AR-10's TF deviation). Speed blend 10 → 150 u/s. | CS formula (OQ-D2 reading 1). |
| D5 | Damage 80, range modifier 0.98, distance 8192, `BULLET_PLAYER_762NATO_DRAGUNOV` (enum 19); no penetration (TF) | "Damage should be the same as g3sg1". |
| D6 | Ammo `762nato` ("7.62 NATO", id 23, MaxCarry 90, box **10**, `ammo_762nato`); DefaultCarry **30** (3 magazines of 10) | CS MaxCarry kept (90 = 9 magazines; "keep 90", §14 F-1). The box and DefaultCarry follow the 10-round magazine (TF pattern: box = one magazine, DefaultCarry = 3 magazines). |
| D7 | Magazine **10**; chambered round `true` (**10 + 1** after a tactical reload, 10 from empty; a new weapon comes with 10); Semi only; cycle 0.25 s | [human] 2026-11-30: "10 bullets in clip with bullet in chamber support" (the real SVD). Cycle is the G3SG1's. |
| D8 | Zoom: **one level, FOV 40** (the AR-10/AWP framework level); the shot keeps the zoom (`resumeAfterShot` false, CS G3SG1); `zoomSelectsTier` true; blur tap 1.5 | The P12q framework has one zoom level. CS's second level (15) would be a framework change (OQ-D3). |
| D9 | Reload **3.5 s** (CS) | The model's 2.684 s animation then holds 0.8 s (OQ-D5). |
| D10 | Speed penalty 40, zoomed 100 (210 / 150) | CS, P11p rule. |
| D11 | Kick `tf_recoil::CsSniperPunch( up, side )` with up = rand(0.75, 1.75) and side = rand(-0.75, 0.75) from the shot seed (the AR-10 uses 0.75..1.25) | CS G3SG1. The range constants live in `dragunov.h`. |
| D12 | Shoot animation: fire1 / fire2 at random from the command seed (AR-10 pattern); fallback length `FrameLength( 32, 30 )` = 1.033 s | The model. |
| D13 | Armoury `{ 9, "weapon_dragunov", TF_WEAPON_MODEL( DRAGUNOV_CODE, "w" ), "G3SG1" }`, appended (`At( 9 )` after P13b/P13c) | "support armoury entity which is similar to g3sg1" is read as **the CS G3SG1 display (item 9) gives the Dragunov** (OQ-D1). fy_dust_c11 has no item 9, so test with `tf_dev_armoury 9`. |
| D14 | Scope row `{ WEAPON_DRAGUNOV, 40, true, true, false, 1.5f, true, "sprites/weapons/dragunov/scope_dragunov.spr", "weapons/dragunov/zoom_dragunov.wav" }` | P12q row. |

## 4. Database changes

None.

## 5. API changes

None. New names: `give dragunov`, `weapon_dragunov`, `ammo_762nato`, `events/dragunov.sc`.

## 6. Environment variables

| Name | Purpose | Required | Default | Read by |
|---|---|---|---|---|
| `TF_DRAGUNOV_ADDON_DIR` | the pack's `DRAGUNOV` folder (holds `Model-1\`, `Sounds\`, `Scope\`) | optional | `%USERPROFILE%\Downloads\_3860-\DRAGUNOV` | `scripts\import-dev-assets.bat` |

`TF_SCOPE_ADDON_DIR` and `CS_ROOT` are reused.

## 7. Files to create / change

Fork (`tf/p13d-dragunov` from `tf-base-53`):
- New `game_shared/weapons/dragunov.{h,cpp}` (`CDragunovWeaponContext : CScopedWeaponContext`), `server/weapons/weapon_dragunov.{h,cpp}`,
  `client/events/dragunov_fire_event.{h,cpp}`.
- Change `item_info.h`, `tf_ammo.cpp`, `tf_ballistics.cpp`, `tf_accuracy.cpp` (profile, registry and **SustainedFor row**),
  `tf_carry.cpp`, `tf_scope.cpp` (row), `tf_weapon_registry.cpp`, `tf_armoury.cpp`, `tf_recoil` (if the up range needs parameters;
  `CsSniperPunch` already takes `up` and `side`), the prediction registration, CMake lists, `TACTICAL_FORCE.md` ("Dragunov (P13d)"
  and the P12u table gets a Dragunov column).

hl (`features/p13d-dragunov`):
- FGD `9: "weapon_dragunov (CS G3SG1) [TF]"`; the header lists item 9 among the kept items. CRLF.
- `content/tactical-force/sprites/weapon_dragunov.txt`; import block (§9); gitlink `tf-base-54`.

## 8. Tests to define

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestDragunov` | registry row (id 24, SniperRifle, Semi only); a scope row exists (existing sniper-rule loop); ammo row 23 (`762nato`, MaxCarry 90, box 10); DefaultCarry 30 ≤ 90; a new weapon gives 10 loaded + 30 reserve; ballistics 80 × 0.98^(d/500) at 0/500/1000/4096/8192; chamber table (`tf_reload`, magazine 10): 5 + 30 gives 11 + 24, 0 + 30 gives 10 + 20, 10 + 30 gives 11 + 29, 5 + 3 gives 8 + 0, 11 loaded does not reload; armoury `Find( 9 )` as `At( 9 )`, `Find( 8 )` unmapped |
| `client/tf_accuracy_selftest.cpp` | `TestDragunovProfile`, `TestDragunovSustained` | the D4 table at settle 0 / 0.5 / 1 in every tier, scoped and not; the settle time of 1.433 s; air always worst; **`SustainedFor( WEAPON_DRAGUNOV )` = { 65, 5, 1.5, burst 5 } and equals the constructor**; a simulation: 10 shots at 0.25 s from 100 % go 100 → 95 → … → 65 and stay at 65; recovery standing 1.5 s and crouched 1.2 s; paused while moving |
| `client/scope_selftest.cpp` | `TestDragunovScope` | row fields, `IsValidRow`, reticle path |
| `client/tf_trigger_selftest.cpp` | `TestDragunovContext`, `TestDragunovModelLength` | Semi only (T refused), zoom toggle, the zoom kept after a shot and dropped on reload, shoot anim 1.033 s from the model (SKIP when it is not installed) |
| `client/crosshair_selftest.cpp` | `TestDragunovCrosshair` | hidden unzoomed and under the scope |
| tf_recoil (in `tf_accuracy_selftest`) | `TestDragunovPunch` | the up range 0.75..1.75, side ±0.75, deterministic per seed |

Smoke: SP `tf_dev_armoury 9` gives the take log; a zoomed shot logs `TFSHOT hit` damage 80 near range; rapid fire logs `sust=` going
down by 5 to 65 in `tf_spread_log`; recovery after standing still. Listen server with a second client: the rifle pose when scoped
(P12z), the zoom click heard. No `Host_Error`.

### 8.1 Existing tests that must change (approved by the human, 2026-11-30)

| # | Test | Change |
|---|---|---|
| 1 | `tf_trigger_selftest.cpp:208` | registry `Count() == 9` becomes `== 10` |
| 2 | `tf_weapons_selftest.cpp:498-499` | ammo `Count() == 7` becomes `8`; `ById( 23 ) == NULL` becomes `ById( 24 ) == NULL` |
| 3 | `tf_weapons_selftest.cpp:1340-1345, 825` | `i != 9` added to the unmapped loop; armoury `Count()` +1 |

## 9. Import script block (Dragunov, all-or-nothing, 15 files)

| Source | Destination |
|---|---|
| `Model-1\{v,p,w}_g3sg1.mdl` | `models\weapons\dragunov\{v,p,w}_dragunov.mdl` |
| `Sounds\g3sg1-1.wav` | `sound\weapons\dragunov\dragunov.wav` |
| `%CS%\sound\weapons\g3sg1_clipout.wav`, `g3sg1_clipin.wav` | baked names `sound\weapons\g3sg1_clipout.wav`, `g3sg1_clipin.wav` |
| `%CS%\sound\weapons\g3sg1_slide.wav` | `sound\weapons\g3sg1_boltpull.wav` (baked name; OQ-D6) |
| `%CS%\sound\weapons\dryfire_rifle.wav`, `zoom.wav` | `sound\weapons\dragunov\dryfire_dragunov.wav`, `zoom_dragunov.wav` |
| `%CS%\sprites\640hud2.spr` (`465187f6…a61d4`), `640hud5.spr` (`80d03d13…d321c`) | `sprites\weapons\dragunov\select_dragunov.spr`, `select-active_dragunov.spr` (CS rect `0 180 170 45`) |
| `%TF_SCOPE_ADDON_DIR%\scope_g3sg1.spr` (OQ-D4) | `sprites\weapons\dragunov\scope_dragunov.spr` |
| `%CS%\sprites\640hud7.spr` | `sprites\ammo\762nato\hud_762nato.spr` (ammo rect `72 72 24 24`, re-measure the ink) |
| `%CS%\models\rshell.mdl` | `models\ammo\762nato\shell_762nato.mdl` |
| `%CSV%\w_9mmarclip(t).mdl` | `models\ammo\762nato\w_762nato(T).mdl` |

## 10. Open questions (recommended default in bold)

- **OQ-D1 — Name and armoury.** **`weapon_dragunov` / `dragunov` / HUD "DRAGUNOV"**, and **armoury item 9 (the CS G3SG1
  display) gives it**. Alternatives: the literal `weapon_sovietdragonoov`, or `weapon_svd`.
- **OQ-D2 — "Accuracy the same as ar-10".** **Only the sustained-fire properties (drop 5 %, stable 1.5 s), with min 65 %; the
  spread follows the CS G3SG1** (D4). The alternative copies the AR-10's SG550 spread table as well.
- **OQ-D3 — Zoom.** **One level, FOV 40** (framework); or CS's two levels (40 / 15), which is a P12q framework change and would get
  its own task.
- **OQ-D4 — Reticle.** **The high-resolution pack's `scope_g3sg1.spr` (556 px, sharp, like the other three scopes)**; or the
  Dragunov pack's own 256 px `g3sg1.spr`, which is probably the PSO-1 reticle but is upscaled, so softer at 1080p.
- **OQ-D5 — Reload.** **3.5 s (CS)**; or the model's 2.7 s.
- **OQ-D6 — Bolt sound.** **The CS `g3sg1_slide.wav` installed under the baked name `g3sg1_boltpull.wav`**; or leave it silent
  (one missing-sound warning, the AR-10 precedent).
- **OQ-D7 — Chamber.** **10 + 1** (AR-10 rule; superseded value 20 + 1, see §14).
- **OQ-D8 — Magazine.** ~~20 (G3SG1)~~ **10** (the real SVD), human change 2026-11-30 (§14).

## 11. Risks

- **R-1** The Model-1 `w_` is a p_-type model (13 bones, posed for the hand). Standing alone on an armoury or a weapon box it may
  float, sink or tilt. Check in game. If it looks wrong the options (for the human) are: accept, use Model-2's `w_` (the same kind),
  or later recompile a proper w_ with `scripts\build-tools.bat`. P13e's placement row covers the back view either way.
- **R-2** The 8-bit fire sound is low fidelity (the pack's choice); CS's own `g3sg1-1.wav` (`b383e621…595d`) is the alternative.
- **R-3** v_ handedness (P11g): check in game.

## 12. Contract (signatures only)

```cpp
// game_shared/weapons/dragunov.h
#define WEAPON_DRAGUNOV                24      // [RGD] weapontype.h WEAPON_G3SG1
#define DRAGUNOV_CODE                  "dragunov"
#define DRAGUNOV_MAX_CLIP              10      // [human] 2026-11-30 (CS G3SG1 20, [RGD] weapontype.h:209)
#define DRAGUNOV_DEFAULT_GIVE          10      // = DRAGUNOV_MAX_CLIP (CS 20, [RGD] weapontype.h:179)
#define DRAGUNOV_DEFAULT_CARRY         30      // 3 magazines of 10
#define DRAGUNOV_AMMO                  "762nato"
#define DRAGUNOV_DAMAGE                80.0f   // [RGD] weapons.h:1015
#define DRAGUNOV_RANGE_MODIFIER        0.98f   // [RGD] weapons.h:1016
#define DRAGUNOV_CYCLE_TIME            0.25f   // [RGD] wpn_g3sg1.cpp:91-106
#define DRAGUNOV_RELOAD_TIME           3.5f    // [RGD] weapons.h:1017 (OQ-D5)
#define DRAGUNOV_ZOOM_FOV              40
#define DRAGUNOV_SPEED_PENALTY         40.0f   // 250 - [RGD] weapons.h:1013
#define DRAGUNOV_SPEED_PENALTY_ZOOM    100.0f  // 250 - [RGD] weapons.h:1014
#define DRAGUNOV_UNSCOPED_ADD          0.025f  // [RGD] wpn_g3sg1.cpp:114-117
#define DRAGUNOV_SETTLE_TIME           ( 0.43f / 0.3f )   // [RGD] wpn_g3sg1.cpp:119-131
#define DRAGUNOV_KICK_UP_MIN           0.75f   // [RGD] wpn_g3sg1.cpp:194
#define DRAGUNOV_KICK_UP_MAX           1.75f
#define DRAGUNOV_KICK_SIDE             0.75f   // [RGD] wpn_g3sg1.cpp:195
#define DRAGUNOV_MIN_ACCURACY          65.0f   // [human] 2026-11-30
#define DRAGUNOV_ACCURACY_DROP         5.0f    // [human] 2026-11-30: the AR-10's
#define DRAGUNOV_ACCURACY_STABLE_TIME  1.5f    // [human] 2026-11-30: the AR-10's
#define DRAGUNOV_CHAMBER               true    // [human] 2026-11-30: 10 + 1
#define DRAGUNOV_EJECTS_SHELLS         true
#define DRAGUNOV_TRIGGER_MODES         tf_trigger::kSemiOnly
enum dragunov_e { DRAGUNOV_IDLE = 0, DRAGUNOV_SHOOT1, DRAGUNOV_SHOOT2, DRAGUNOV_RELOAD, DRAGUNOV_DRAW };

class CDragunovWeaponContext : public CScopedWeaponContext {
public:
    CDragunovWeaponContext( std::unique_ptr<IWeaponLayer> &&layer );  // calls SetSustainedAccuracy( 65, 5, 1.5 )
    int iItemSlot() override;  int GetItemInfo( ItemInfo *p ) const override;
    bool Deploy() override;  void PrimaryAttack() override;  void Reload() override;  void WeaponIdle() override;
    float FallbackShootAnimLength( int iAnim ) const override;  const char *EmptySound() const override;
    float GetSpeedPenalty() const override;   // 100 zoomed, 40 otherwise
    uint16_t m_usFireDragunov;
};
```

## 13. Done when

The self-tests pass (with §8.1 confirmed) and the clean x64 build passes. The import installs the 15 Dragunov files and the smoke
logs are in `evidence/`. The fork is merged as `tf-base-54` and the hl PR is merged. `TACTICAL_FORCE.md`, the P12u table and the
FGD are updated. CLAUDE.md conventions are met; in particular the sniper sets all three sustained properties, with a
`SustainedFor` row.

## 14. Resolutions (human, 2026-11-30, "approves", relayed by the coordinator)

Every §10 question is **resolved at the recommended default**.

- OQ-D1: `weapon_dragunov`, code `dragunov`, HUD "DRAGUNOV"; armoury **item 9** (the CS G3SG1 display) gives it.
- OQ-D2: only the sustained-fire values follow the AR-10: drop 5 %, stable 1.5 s (1.2 s crouched), min 65 %. The spread follows the CS G3SG1 (D4).
- OQ-D3: one zoom level, FOV 40.
- OQ-D4: the high-resolution pack's 556 px `scope_g3sg1.spr` (`555f4705…4c48`) as `scope_dragunov.spr`.
- OQ-D5: reload 3.5 s.
- OQ-D6: CS `g3sg1_slide.wav` installed under the baked name `sound\weapons\g3sg1_boltpull.wav`.
- OQ-D7: chambered round, **10 + 1** (updated 2026-11-30 with OQ-D8).
- OQ-D8: **magazine 10** (human change 2026-11-30, verbatim: "For dragoonov, it has 10 bullets in clip with bullet in chamber support. All weapons I mention in this task support bullet in chamber"; replaces the approved 20). Derived: default give 10, box 10, DefaultCarry 30 (3 magazines), MaxCarry 90 unchanged. MP7 30 + 1 and P90 50 + 1 are unchanged.
- §8.1: the existing self-test changes are approved.
- **F-1 (resolved 2026-11-30: the human said "keep 90", relayed by the coordinator; MaxCarry stays 90):** MaxCarry 90 is the CS G3SG1 figure and now means 9 magazines (CS: 4.5). No other value depended on the
  20-round magazine: damage, cycle, reload 3.5 s, spread, sustained accuracy, zoom, kick and the shoot-animation gate are unchanged. If the
  human wants a smaller reserve cap (for example 30 or 40), only the `762nato` row's MaxCarry changes.
