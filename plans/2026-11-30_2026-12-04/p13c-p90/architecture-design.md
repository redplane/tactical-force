# P13c — FN P90 submachine gun (CS 1.6 P90 handling): architecture design

- **Task:** P13c (`plans/2026-11-30_2026-12-04/p13c-p90/`), item 2 of the human's 2026-11-30 request.
- **Feature ID:** none (no product-owner pass). Suggested F13.3. `description.txt` is a DRAFT.
- **Depends on:** **P13b** (`tf-base-52`: the `SubmachineGun` class, the D4 animation rule and the same registry, armoury, ammo,
  self-test and import-script files). Lands as `tf-base-53`.
- **Status:** **ready** — every open question in §10 (OQ-P1..P3, plus OQ-M4/M5, at the recommended defaults) and §8.1 were approved by the human on 2026-11-30 ("approves", relayed by the coordinator). See §14.
- **Author:** architect agent, 2026-11-30. No production code. References: **[RGD]** ReGameDLL_CS `1f16a7f2…d839`
  (`wpn_shared/wpn_p90.cpp`, `weapons.h:1563-1580`, `weapontype.h`, `weapons.cpp:2659, 2480`), fetched 2026-11-30.

## 1. Goal

Add the FN P90 as a 50-round full-auto submachine gun with the CS 1.6 P90's damage and handling, identical on the predicting
client and the server. If approved, it also becomes CS `armoury_entity` item 2.

## 2. Findings

### 2.1 The download `short_fuse_s_p90_on_iiopn_anims\` (read only)

There is no credits or licence file, so this is personal use, dev install only, never committed.

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `models\v_p90.mdl` | 1 433 816 | `bb273dbadfcc0be33d3a008dff14c2b24cc2e8ff4f922ba718d519fa963b4926` | internal `v_p90_nosil.mdl`, 44 bones, 6 seq, **att 0 bone `Base` (0, -6.5, 0) = muzzle, att 1 (0, 7, -2.5) = shell** (plausible; confirm in game with `tf_tracer_debug 1`) |
| `models\p_p90.mdl` | 1 097 492 | `401a14f8ff4da981f132bf12da8c992c0fad035888eb99cef7326aa80703cecc` | 13 bones, att 0 bone `flash` = muzzle |
| `models\w_p90.mdl` | 1 095 848 | `840c4844b90767b88d8d1f83cfd2f015df1ca215d8084dbd8315fac5ea5f925e` | 1 bone, no attachment |
| `sound\weapons\p90-1.wav` | 206 478 | `95c114efafc82ccfba59998988e6f16625cf40e534f371130477a43be2ef77a5` | PCM mono 22 050 16-bit, **4.681 s** (R-1) |
| `sound\weapons\p90_cliprelease.wav` | 22 174 | `33603d5d2b7bf90eb9da0d4b2b3ae76c84661739af995c7192c27b2817f98808` | 0.500 s |
| `sound\weapons\p90_clipout.wav` | 46 498 | `a5b90befd039c7d0aae9c1f54d348bc0881facb56fdbe69b2b7471f8aae8f34d` | 1.051 s |
| `sound\weapons\p90_clipin.wav` | 36 260 | `504e374f257fa846c35759161db39962c5c8170ac2929696ff081466a1d76615` | 0.821 s |
| `sound\weapons\p90_boltpull.wav` | 29 586 | `aec6a857ef5ff8d5f9fd1dba425514d7cd41f8b7a3b34dc497a910c6011b0d18` | 0.669 s |

Every `data` chunk fits its file. `v_p90.mdl` sequences match [RGD] `weapons.h:1575-1580` (idle, reload, draw, shoot1-3):

| # | Name | fps / frames | Length | Events |
|---|---|---|---|---|
| 0 | idle | 30 / 12 | 0.367 s | — |
| 1 | reload | 36 / 125 | **3.444 s** | 5004 `p90_cliprelease` @15, `p90_clipout` @31, `p90_clipin` @55, `p90_boltpull` @86 |
| 2 | draw | 38 / 45 | 1.158 s | 5004 `p90_boltpull` @10 |
| 3-5 | shoot1-3 | 30 / 22 | 0.700 s | 5001 "22" @0 |

The four baked sound names are exactly the pack's files, so they are installed unchanged under `sound\weapons\` (AUG precedent).
The pack has no HUD sprites and no shell.

### 2.2 CS 1.6 P90 values ([RGD], verified)

| Value | CS | Source |
|---|---|---|
| Damage / range modifier | **21 / 0.885** | `weapons.h:1564-1565` |
| Distance, penetration, bullet | 8192, 1, `BULLET_PLAYER_57MM` | `wpn_p90.cpp:133` |
| Cycle | 0.066 s (full-auto) | `:75-83` |
| Magazine / default give | 50 / 50 | `weapontype.h:213, :185` |
| Ammo | `57mm`, MaxCarry 100, buy 50 | `:46`, `weapontype.h:259, :312` |
| Reload | 3.4 s (the model's is 3.444 s) | `weapons.h:1566` |
| Speed | 245 (penalty 5) | `weapons.h:1563` |
| Spread | air 0.3 × acc; above 170 u/s 0.115 × acc; otherwise 0.045 × acc (no ducking term) | `:73-84` |
| Accuracy | acc = shots² / 175 + 0.45, max 1.0; 0.2 at deploy and reload | `:95-98`, `weapons.h:1568`, `:64`, `:182` |
| Kick | air (0.9, 0.45, 0.35, 0.04, 5.25, 3.5, 4); moving (0.45, 0.3, 0.2, 0.0275, 4.0, 2.25, 7); ducking (0.275, 0.2, 0.125, 0.02, 3.0, 1.0, 9); standing (0.3, 0.225, 0.125, 0.02, 3.25, 1.25, 8) | `:153-168` |
| Animation extension | `carbine` | `:68` |
| Armoury | **item 2** `ARMOURY_P90`; row `{ "weapon_p90", "57mm", 50, MAX_AMMO_57MM }` | `weapons.h:83`, `weapons.cpp:2659` |
| CS id | `WEAPON_P90` = 30 (TF: the dev primary) | `weapontype.h` |

CS install sources: `sprites\640hud12.spr` `0439f675…a5ef39`, `640hud13.spr` `185f6b23…7d6a` (CS `weapon_p90.txt` `0 0 170 45`),
`640hud7.spr` (ammo icon `120 96 24 24`), `models\rshell.mdl` `6775dfe6…ed2e61`, `dryfire_rifle.wav`. CS's own `p90-1.wav` is
`1d05be3f…ef4d` (the R-1 alternative).

## 3. Design decisions

| # | Decision | Why |
|---|---|---|
| D1 | Weapon id **23** (`WEAPON_P90`), class `weapon_p90`, code `p90`, HUD `P90`, class `SubmachineGun`, Primary slot | Lowest free id after P13b's 22 (CS 30 is the dev primary). The real name is also the CS name. |
| D2 | Shots profile `kP90`: tiers air 0.3, move 0.115, duck 0.045, stand 0.045; divisor 175, base 0.45, max 1.0; rest accuracy 0.2 at deploy and reload; decay as the MP7 (CS shared `weapons.cpp` decay) | CS formula. CS's "move" is a hard step above 170 u/s. The TF Shots kind blends by speed (`SpeedBlend`), so the developer must check that P10a's blend reproduces the step, or add a step threshold field. Flag it in the PR if it needs a new field. |
| D3 | Damage 21, range modifier 0.885, `BULLET_PLAYER_57MM` (enum 18) | OQ-P2 (CS values assumed). |
| D4 | Ammo `57mm` ("5.7x28mm", id 22, MaxCarry 100, box 50, `ammo_57mm`), DefaultCarry 100 (2 magazines; it fits MaxCarry) | CS values. P12m pattern. |
| D5 | Modes Semi + Full-Auto, born Full-Auto; chamber 50 + 1 | The real P90 has semi and auto. Same rules as P13b OQ-M4 / OQ-M5 (one answer covers both). |
| D6 | Reload 3.4 s; speed penalty 5 (245); kick `CsKickBack` with the CS tiers; third-person extension `carbine` | CS. |
| D7 | Tracer and flash: on (`P90_TRACER true`) | Not suppressed (`v_p90_nosil`). |
| D8 | Sustained: defaults (drop 1, min 70, stable 1.5) | CLAUDE.md. |
| D9 | Armoury item 2 → `weapon_p90` ("P90"), appended after P13b's row (`At( 8 )`), **only if OQ-P1 = yes** | CLAUDE.md requires the FGD entry anyway. On fy_dust_c11 the 2 item-2 displays become P90s. |

## 4. Database changes

None.

## 5. API changes

None. New game names: `give p90`, `weapon_p90`, `ammo_57mm`, `events/p90.sc`.

## 6. Environment variables

| Name | Purpose | Required | Default | Read by |
|---|---|---|---|---|
| `TF_P90_ADDON_DIR` | the P90 pack folder (holds `models\`, `sound\weapons\`) | optional | `%USERPROFILE%\Downloads\short_fuse_s_p90_on_iiopn_anims` | `scripts\import-dev-assets.bat` |

## 7. Files to create / change

Fork (`tf/p13c-p90` from `tf-base-52`):
- New `game_shared/weapons/p90.{h,cpp}`, `server/weapons/weapon_p90.{h,cpp}`, `client/events/p90_fire_event.{h,cpp}`.
- Change `item_info.h`, `tf_ammo.cpp`, `tf_ballistics.cpp`, `tf_accuracy.cpp`, `tf_carry.cpp`, `tf_weapon_registry.cpp`,
  `tf_armoury.cpp` (if OQ-P1), the prediction registration, CMake lists, `TACTICAL_FORCE.md` ("FN P90 (P13c)").
- Self-tests: `TestP90` (weapons), `TestP90Profile` (accuracy), `TestP90Context` / `TestP90ModelLength` (trigger),
  `TestP90Crosshair`.

hl (`features/p13c-p90`):
- FGD `2: "weapon_p90 (CS P90) [TF]"` and the header comment (OQ-P1 = yes: item 2 joins the kept list. If no, the label still
  becomes `"weapon_p90 (CS P90) [TF, give only]"` and the header says the item is removed). Keep CRLF.
- `content/tactical-force/sprites/weapon_p90.txt`; import block (§9); gitlink `tf-base-53`.

## 8. Tests to define

| File | Function | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestP90` | registry row (id 23, code, class SubmachineGun, modes); ammo row 22 (`57mm`, 100, 50); DefaultCarry 100 ≤ 100; ballistics 21 × 0.885^(d/500) at 0/500/1000/2000/4096; chamber table 50 + 1; armoury `Find( 2 )` (if OQ-P1) as `At( 8 )`, linked to the registry, `Find( 1 )` and `Find( 3 )` unmapped |
| `client/tf_accuracy_selftest.cpp` | `TestP90Profile` | the spread sequence over shots 0..10 standing (0.045 × acc, acc from 0.2 rest, then 0.45 + k²/175 capped at 1.0); air and fast-move tiers; the 170 u/s step (D2); decay; `SustainedFor( 23 )` = defaults |
| `client/tf_trigger_selftest.cpp` | `TestP90Context`, `TestP90ModelLength` | 0.066 s Full-Auto, Semi latch, the armoury default Full-Auto, shoot anim 0.700 s from the model (SKIP if not installed) |
| `client/tf_player_anim_selftest.cpp` | extend | `terror.mdl` has the `carbine` aim/shoot/reload sequences |
| `client/crosshair_selftest.cpp` | `TestP90Crosshair` | Spread gap opens and recovers |

Smoke: SP fy_dust_c11 item-2 display taken (if OQ-P1), a 50-round magazine in Full-Auto, a reload to 51 / 50, `TFSHOT hit`
damage at three distances, and the tracer starting at the muzzle (`tf_tracer_debug 1` source `viewmodel`). Listen server with a
second client: third-person `carbine` pose, `p_` muzzle tracer. No `Host_Error`.

### 8.1 Existing tests that must change (approved by the human, 2026-11-30)

| # | Test | Change |
|---|---|---|
| 1 | `tf_trigger_selftest.cpp:208` | registry `Count() == 8` becomes `== 9` |
| 2 | `tf_weapons_selftest.cpp:498-499` | `tf_ammo::Count() == 6` becomes `7`; `ById( 22 ) == NULL` becomes `ById( 23 ) == NULL` (values after P13b) |
| 3 | `tf_weapons_selftest.cpp:1340-1343, 825, 1345` (if OQ-P1) | `i != 2` added to the unmapped loop; armoury `Count() == 8` becomes `9` |

## 9. Import script block (P90, all-or-nothing)

`v_p90.mdl`, `p_p90.mdl` and `w_p90.mdl` go to `models\weapons\p90\{v,p,w}_p90.mdl`. `p90-1.wav` goes to
`sound\weapons\p90\p90.wav` (R-1). The four reload/draw WAVs keep their baked names under `sound\weapons\`. From the CS install:
`dryfire_rifle.wav` goes to `sound\weapons\p90\dryfire_p90.wav`; `640hud12/13.spr` go to
`sprites\weapons\p90\select_p90.spr` / `select-active_p90.spr`; `640hud7.spr` goes to `sprites\ammo\57mm\hud_57mm.spr`;
`rshell.mdl` goes to `models\ammo\57mm\shell_57mm.mdl`; `w_9mmarclip(t).mdl` go to `models\ammo\57mm\w_57mm(T).mdl`. That is
15 files.

## 10. Open questions (recommended default in bold)

- **OQ-P1 — Armoury.** The request does not say. **Yes: item 2 (CS P90 display) gives the P90**, as the MP7 and the Dragunov do.
- **OQ-P2 — Damage.** **CS 1.6 P90: 21, range modifier 0.885** (the human said "same as CS" for the other two).
- **OQ-P3 — Fire sound.** The pack's `p90-1.wav` is 4.68 s long (a long echo tail). Each shot cuts the previous one on
  `CHAN_WEAPON`, so only the last shot rings out. **Use the pack's sound**; or CS's `p90-1.wav`.
- OQ-M4 / OQ-M5 of P13b (modes, chamber) apply here too.

## 11. Risks

- **R-1** The long fire sound (OQ-P3).
- **R-2** The v_ handedness of a third-party model (P11g): check in game.

## 12. Contract (signatures only)

The same shape as `CMP7WeaponContext` (P13b §12): `CP90WeaponContext : CBaseWeaponContext` with `WEAPON_P90 23`, `P90_CODE "p90"`,
`P90_MAX_CLIP 50`, `P90_DEFAULT_GIVE 50`, `P90_DEFAULT_CARRY 100`, `P90_AMMO "57mm"`, `P90_CYCLE_TIME 0.066f`,
`P90_RELOAD_TIME 3.4f`, `P90_DAMAGE 21.0f`, `P90_RANGE_MODIFIER 0.885f`, `P90_SPEED_PENALTY 5.0f`, `P90_CHAMBER true`,
`P90_TRACER true`, and `enum p90_e { P90_IDLE = 0, P90_RELOAD, P90_DRAW, P90_SHOOT1, P90_SHOOT2, P90_SHOOT3 }`.
`GetSpeedPenalty()` returns 5. Deploy uses the extension `"carbine"`.

## 13. Done when

The self-tests pass (with §8.1 as confirmed), the clean x64 build passes, the import installs 15 P90 files, and the smoke logs are
in `evidence/`. The fork is merged as `tf-base-53`, the hl PR is merged, and `TACTICAL_FORCE.md` and the FGD are updated.

## 14. Resolutions (human, 2026-11-30, "approves", relayed by the coordinator)

Every §10 question is **resolved at the recommended default**.

- OQ-P1: **yes**: armoury item 2 gives the P90 (D9 applies; FGD `2: "weapon_p90 (CS P90) [TF]"`, item 2 joins the kept list in the header).
- OQ-P2: damage 21, range modifier 0.885 (CS P90).
- OQ-P3: the pack's 4.7 s `p90-1.wav` is kept.
- OQ-M4 / OQ-M5 (shared with P13b): Semi + Full-Auto, born in Full-Auto; chambered round, 50 + 1.
- §8.1: the existing self-test changes, including row 3 (armoury), are approved.
