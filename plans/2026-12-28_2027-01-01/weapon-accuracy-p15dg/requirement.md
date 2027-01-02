# P15dg: one accuracy percentage per gun (the new weapon-accuracy model)

Sprint folder: `plans/2026-12-28_2027-01-01/` (2027-01-02 is a Saturday; the P15de / P15df precedent). Tasks `112. P15dg.1` to `115. P15dg.4`
(numbering continues after `111. P15df.3`). Each task folder has a short `description.txt` written by the architect at the coordinator's request
(no product-owner step: the human decided the model with the coordinator on 2027-01-02; the product-owner may replace those files and add a
`features.md` row later).

**Order:** after P15df.1-P15df.3 (tasks 109-111, in progress in the `p15df-hl` worktree, PrimeXT branch `tf/p15df1-16x-scope`). P15dg builds on
their result (the 16x item, the bare AR-10 and the bare Dragunov, `kZoomTierMounts`) and removes the accuracy-tier part of it.

## Requirement (human decisions, 2027-01-02, relayed by the coordinator; approved, not to be re-opened)

1. **Part A goes away.** The per-kind Counter-Strike formulas (pistol recovery, shots counter, rifle cubic, the AWP / Scout / AR-10 / Dragunov
   settle, the stance tiers) are removed for player guns. One accuracy percentage per weapon instance is the only model.
2. **Accuracy to spread:** spread = 0.25 x ( 1 - accuracy ) (today's `kAccuracyRefSpread` / `SpreadForAccuracy`). Shotguns keep their own fixed
   pellet cone as the pattern; the accuracy percentage adds an aim error to the whole pattern.
3. **Per-weapon properties:** max accuracy, min accuracy, accuracy drop per shot (points), restore time = seconds per 1 % restored (a per-weapon value:
   handguns 0.10 / 0.12 s, every other gun 0.15 s; final table in item 8).
4. **Each shot** fires at the current accuracy (minus the movement penalty, item 7), then accuracy -= drop x ( 1 - optic drop cut ), floored at min.
   Once per shot: a multi-pellet shotgun pull = 1 shot; every round of a FAMAS burst counts (FAMAS Burst drop 4 per round, final table).
5. **Restore (reading B):** restore starts only when the next shot is ready (after the gun's cycle / bolt), not at a fixed hold. Standing still:
   +1 % per 0.15 s, up to ( max - 5 ). Crouched and idle (still, not firing) for 1 s: +1 % per 0.12 s (0.15 x 0.8), up to the full max. The max
   accuracy is reached only crouched and idle for 1 s. Moving or in the air: no restore (it pauses, it does not reset).
6. **Optics** (only while zoomed; points, not a multiplier; min unchanged; max capped at 100): ACOG +10 max, drop cut 20 %; 8x +15 max, drop cut
   30 %; 16x +20 max, drop cut 40 %. (The Dragunov's "+10 built-in" is removed: Q3 below.) The human's worked example: an AWP of max 75, drop 10, with the
   ACOG zoomed -> 85, each shot drops 8 (85, 77, 69, 61, 55 min). With the final AWP / Scout values (98) an optic zoomed gives 100 (capped); the
   drop cut still applies.
7. **Movement penalty** (on the shot only, it does not lower the stored accuracy, never below 0): walking -5, running -20, in the air -40 points.
8. **Per-weapon table, FINAL** (human 2027-01-03, "approve"): max / min / drop per shot (points; may be fractional) / restore time (seconds
   per 1 % standing; crouched and idle x 0.8). **The restore time is a per-weapon value of the table.**

| Gun | Max | Min | Drop | Restore (s per point) |
|---|---|---|---|---|
| HK USP | 99 | 85 | 1 | 0.10 |
| Glock 18 | 99 | 85 | 1 | 0.10 |
| Beretta M9 | 99 | 85 | 1 | 0.10 |
| Five-seveN | 99 | 86 | 1 | 0.10 |
| P228 | 99 | 84 | 1.5 | 0.10 |
| Desert Eagle | 99 | 80 | 1.5 | 0.12 |
| Colt Python | 100 | 80 | 1.5 | 0.12 |
| MP5 | 93 | 76 | 3 | 0.15 |
| MP7 | 93 | 76 | 3 | 0.15 |
| UMP-45 | 92 | 72 | 3 | 0.15 |
| TMP | 92 | 71 | 3 | 0.15 |
| P90 | 91 | 70 | 2 | 0.15 |
| MAC-10 | 90 | 68 | 4 | 0.15 |
| AUG A3 | 90 | 80 | 2 | 0.15 |
| M4A1 | 90 | 80 | 2 | 0.15 |
| AK-47 | 88 | 74 | 4 | 0.15 |
| Galil | 87 | 70 | 3 | 0.15 |
| SG 552 | 85 | 80 | 2 | 0.15 |
| FAMAS | 85 | 76 | 2 (Burst: 4 per round) | 0.15 |
| AWP (no optic) | 98 | 55 | 10 | 0.15 |
| Scout (no optic) | 98 | 55 | 8 | 0.15 |
| AR-10 (no optic; bare after P15df.2) | 88 | 65 | 5 | 0.15 |
| Dragunov (no optic; bare after P15df.3, takes the ACOG, 8x, 16x like the AR-10) | 88 | 65 | 5 | 0.15 |
| M3, XM1014, Serbu | 95 | 85 | 3 | 0.15 |

9. SP / MP parity applies; the client prediction and the server agree; every new gun sets these four values (the convention and its self-test are
   updated, replacing the `TestWeaponSustained`-style checks).

## Architect's readings (used by the designs; listed so the human can overrule any of them)

- **R1 The stored value is a deficit.** Each gun instance stores how many points it is below its full cap (`deficit` >= 0). The accuracy shown and
  fired = max( min, cap - deficit ), cap = min( 100, max + optic bonus while zoomed ). This reproduces the human's AWP example exactly (zooming in
  gives the +10 at once: 85 on the first zoomed shot) and makes "max - 5 standing" a floor of the deficit (5) rather than a second stored value.
- **R2 Standing caps at once.** While the player is not crouched the deficit is at least 5 (a crouched, rested gun that stands up shows max - 5 at
  once); the value above max - 5 is reached only crouched and idle for 1 s (item 5). Unzooming lowers the cap at once (the bonus is "only while
  zoomed").
- **R3 Crouched but not yet idle for 1 s** restores like standing: +1 % per 0.15 s down to a deficit of 5; after 1 s of crouched stillness with no
  shot, +1 % per 0.12 s down to 0. The 1 s clock restarts on a shot, on any movement (10 u/s or more), in the air and on standing up.
- **R4 "Next shot ready"** = the gun's own next-shot timer has run out (`m_flNextPrimaryAttack` <= 0 in the weapon time base: the fire cycle, the
  bolt, a pump) and no burst is running. A reload does not block the restore (the reload is a pause). The part of a frame before the timer ran out
  restores nothing, so the server (per frame) and the client prediction (per command) agree.
- **R5 Movement classes** use the game's existing thresholds: still below 10 u/s (`tf_accuracy::kStillSpeed`), walking from 10 up to 75 u/s
  (`tf_speed::kRunThreshold`: the walk key 68.75, a crouched move 49.1), running above 75 u/s, in the air when not on the ground (a ladder too).
  No blend between the classes.
- **R6 Reset rules (as today's sustained value):** the deficit survives deploy, holster, reload and weapon switches (switching never refreshes a
  gun); a newly obtained gun instance (spawn, loadout, give, pick-up of a dropped gun) starts rested (deficit 0); a holstered gun restores under
  the same rules as the gun in hand (the player's stillness).
- **R7 Shotgun aim error:** one random direction per pull, drawn from the shared seed (the same circular distribution as a single bullet) with the
  spread of the shot's accuracy, turns the whole pellet pattern; the pellet cone is the weapon's standing cone constant (M3 0.0675, XM1014 0.0725,
  Serbu the M3's), with no stance factors.
- **R8 Recoil is not accuracy.** The Counter-Strike kick (`tf_recoil::CsKickBack`) keeps its shots-fired counter and the AWP / Scout kick keeps the
  time since the shot; only the spread model changes.
- **R9 Optic bonuses apply at every zoom level** (the 16x at FOV 40 and at FOV 20: +20, 40 %). A gun with a scope of its own (only the
  test-build meter, which fires no bullet) counts as the ACOG (+10, 20 %).
- **R10 Continuous restore:** "+1 % per 0.15 s" is applied as a rate (6.67 points per second; 8.33 crouched idle), quantised to 0.01 like today's
  sustained value, so the crosshair closes smoothly and client and server agree.

## Human answers (2027-01-02, relayed by the coordinator)

- **Q1 Version: APPROVED.** `tf_version.h` goes to **1.2.0** for both the build and the minimum client version (task 113).
- **Q2 NPCs: the new table too.** Single-player NPCs use the same table (no optic); the P15dd.3 D8 NPC AWP profile is dropped (task 114).
- **Q3 Dragunov: YES.** It loses its built-in scope (P15df.3) and takes the three optics like the AR-10; the "+10 built-in" is removed.
- **Q4 Self-tests: APPROVED.** The rewrites and deletions listed in tasks 113 and 114 are explicitly approved; 113 and 114 are unblocked.

## Final table (human 2027-01-03)

The pistol rows, the SMG and rifle max values, the fractional drops and the per-weapon restore times of item 8 are final (nothing pending).
`WeaponAccuracy::restoreTime` is per row (header `<W>_ACCURACY_RESTORE_TIME`); `kDefaultRestoreTime` 0.15 is only the default argument of
`MakeWeaponAccuracy`. Crouched idle restores at 0.8 x the gun's own time (USP 0.08 s, Desert Eagle 0.096 s, rifles 0.12 s).

## Related task: shotgun damage (human 2027-01-03)

Task `116. P15dg.5 Shotgun damage x2.5, full damage to 8 m`: pellet damage M3 and Serbu 15 -> 38, XM1014 12 -> 30; full damage up to 8 m
(315 u) instead of 15 m, then linear to 1 per pellet at 50 m (unchanged); an unarmoured target dies to one pull within 8 m. Independent of
tasks 112-115 (it can go first or in parallel).

## Waiting for P15df

P15df (tasks 109-111) is still in progress (worktree `D:/big-projects/p15df-hl`, branch `features/p15df2-ar10-bare`). Tasks 112-115 branch
from the `tf-base-N` tag that P15df.3 produces (they need the 16x item, the bare AR-10 / Dragunov and `kZoomTierMounts`, which 113 removes);
each design states what waits. Task 116 touches no P15df file and does not wait.

## FYI for the human (consequences of the final numbers; no change proposed)

- Standing, rested spreads become wider than today for rifles and SMGs: M4A1 85 % = 0.0375 (today about 0.004), SG 552 80 % = 0.05, AK-47
  83 % = 0.0425 (today 0.0055), MP5 88 % = 0.03; handguns 94 % = 0.015 (USP today 0.008); snipers become tighter unzoomed: AWP 93 % = 0.0175
  (today 75 % = 0.0625).
- The SG 552 (max 85, min 80) standing sits at its floor (max - 5 = min): standing it never loses accuracy, crouched it drops 85 -> 80. The FAMAS
  (85 / 76) standing starts at 80.
- An AWP rested standing loses 10 per shot and needs 1.45 s (bolt) + 1.5 s (10 points) to be back: about 3 s between fully accurate shots.
