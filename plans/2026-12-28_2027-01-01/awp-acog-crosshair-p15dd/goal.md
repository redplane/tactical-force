# P15dd: The AWP without a scope, the ACOG on the AWP, a crosshair on every gun, and 15 % slower while zoomed

Sprint folder: `plans/2026-12-28_2027-01-01/` (this feature's goal lives in `awp-acog-crosshair-p15dd/`; its task folders continue the numbering after `102. P15db.7`).

Status: **3 of 3 open questions resolved (human 2027-01-02). APPROVED by the human 2027-01-02** (answers relayed by the coordinator; no objection to R1-R5 or the task list).

## Requirement (human, 2027-01-02, verbatim)

> "I have updated the model of the AWP using Blender. By default the AWP will not have a scope; it can attach the ACOG scope and zoom like the AUG. Every weapon has a dynamic crosshair now, including sniper rifles."

## Goal

The AWP becomes a plain bolt-action rifle on its new model (no scope on the gun). A player who wants magnification builds an AWP **variant with the ACOG** (the P15db variants system), which zooms exactly like the AUG A3. At the same time every gun shows the dynamic crosshair when it is not zoomed (the snipers included, today they show none), and every zoomed weapon slows its holder by the same rule (15 %), the AUG A3 and the ACOG guns included. The aim is a consistent set of rules: one way to zoom a rifle that has no built-in optic (the ACOG), one crosshair rule, one zoomed-speed rule.

## Decisions already taken by the human (2027-01-02, approved)

| # | Decision |
|---|---|
| D1 | Only the AWP loses its built-in scope. The Scout, AR-10, Dragunov and AUG A3 keep theirs. |
| D2 | "When not zoomed, accuracy should be 80 %. Zoom will increase accuracy by 15 %." (the AWP). **Superseded by the Q1 answer: 75 % not zoomed, 85 % zoomed with the ACOG.** |
| D3 | The ACOG zoom on the AWP behaves exactly like the AUG A3's scope (the P15db ACOG rule): same zoom, overlay, sound, right button toggles, the zoom ends on reload, holster and death. |
| D4 | "Slow down by 15 % for all zoomed weapons including the AUG." Read by Q2: option A plus a walk-speed floor. |
| D5 | The AWP weighs **6.5 kg** without the ACOG (today 7.0 kg including its scope); the ACOG adds its 0.45 kg (6.95 kg). |
| D6 | The ACOG costs **0 points** on the AWP (as on the six P15db guns). |
| D7 | Bots and Gun game keep the P15db 50 / 50 Default / ACOG variant draw for the AWP too (the per-map pool gets an AWP ACOG variant; the long-hall sniper role of hostage rescue, H154, included). |
| D8 | Single-player NPCs that carry an AWP keep their sniper spread (unchanged). |
| D9 | No second sniper-scope attachment for now (the ACOG is the only optic the AWP can take). |
| D10 | The scope reticle still replaces the crosshair while zoomed; "every weapon has a dynamic crosshair" means **when not zoomed**. |

## Scope

In:
- **Crosshair:** every gun (pistols, SMGs, shotguns, rifles, marksman and sniper rifles) shows the dynamic crosshair while not zoomed, in single-player and multiplayer, in first person and for a first-person spectator. Today the AWP, Scout, AR-10 and Dragunov show none when not zoomed; the AUG A3 already shows it. Zoomed: the reticle / overlay as today.
- **Zoomed speed:** one 15 % rule for every zoomed weapon (the four built-in scopes, the AWP ACOG and the six P15db ACOG guns), replacing today's mix (a fixed extra penalty for the snipers, none for the AUG and the ACOG guns). The run threshold between walk and run (`kRunThreshold` 75) must stay between the walk (68.75) and the slowest run.
- **The AWP:** the new v_ and p_ models from the designer's build (`D:\big-projects\tactical-force\skins\build_awp\`, installed by `import-dev-assets.bat`, never committed); no built-in scope (the right button does nothing on a Default AWP); the AWP joins the ACOG guns (7 in all: MP5, MP7, TMP, Galil, M4A1, SG 552, AWP) with its `scope_mount` on both models and its `mounts` fit row; its back and ground rows re-fitted to the new p_ model; its weight 6.5 kg; its accuracy by Q1 (75 % / 85 %); the Variants page, Create, Equip, the wire v6, the server checks, drop / pick-up, save / load, the kill cam and spectators as for every P15db ACOG gun.
- **Bots:** a bot with a Default AWP fires unzoomed and never waits for a zoom it cannot have (every "is zoomed" test of the bot code must know the gun can zoom); a bot with an ACOG AWP zooms like the AUG A3; the hostage long-hall sniper role works with either.
- **Gun game:** the AWP roll draws Default or ACOG ("New weapon: AWP (ACOG)").
- Single-player and multiplayer alike for everything a human does; bots, Gun game and the per-map pool are multiplayer by nature.
- Documents: `TACTICAL_FORCE.md` (snipers have no hip crosshair today; the AWP scope; the speed rule), and, after approval of the finished work, `CLAUDE.md` and the agent wiring blocks.

Out:
- No change to the Scout, AR-10, Dragunov or AUG A3 scopes themselves (zoom levels, overlays, accuracy tiers), only their hip crosshair and zoomed speed.
- No second optic (D9), no change to the ACOG's cost, weight or the other six guns' accuracy.
- NPC AWP spread unchanged (D8).
- `tf_version.h` unchanged (the AWP ACOG is wire v6 like every ACOG loadout; an old server refuses it at connect by the P15db rule).

## Readings taken with their default (the human may object; not blocking)

- **R1 The AWP stays a sniper rifle** for every rule that names sniper rifles: the as_ ban, the Ghost Special Force ban, the magazine kind (2 spare magazines), the armour ratio 1.95, the sustained-fire row, the loadout cost, the bullet row. Only its scope and crosshair change.
- **R2 An ACOG-zoomed AWP follows the AUG in everything but accuracy:** the zoom stays on after a shot (today's AWP unzoom-after-shot-and-resume goes), the bolt cycle is unchanged; the accuracy is the D2 / Q1 rule.
- **R3 Existing profiles:** a saved loadout with the AWP becomes a Default AWP (no scope); the player makes an ACOG variant to get the zoom back. No automatic migration to an ACOG variant.
- **R4 The crosshair size follows the gun's real spread** by the existing dynamic crosshair rule (the same rule as the AUG A3 today); no per-weapon crosshair tuning.
- **R5 The shield and the C4 keep no crosshair, the knife and grenades keep theirs** (today the ballistic shield and the C4 show none; they are not aimed). This is open question Q3 only so that "every weapon" is confirmed.

## Open questions

- [x] **Q1 What do "80 % not zoomed" and "+15 % zoomed" mean for the AWP?**
  The AWP already has an accuracy scale set by the human on 2026-11-29: **accuracy = 1 - spread / 0.25** (spread 0 = 100 %). On it today, standing and settled: **zoomed 98 % (spread 0.005), not zoomed 66 % (spread 0.085, the scoped value + 0.08)**. Right after a shot and while moving the tiers are lower (zoomed standing 92 %, moving 85 %, ducking 98 %).
  - **Option A (recommended): points on that scale.** Standing and settled: **not zoomed 80 % (spread 0.05), zoomed with the ACOG 95 % (spread 0.0125)**. Every other tier keeps today's shape: zoomed = today's scoped tier minus 3 points (moving 82 %, right after a shot 89 % standing / 92 % ducking / 67 % moving), not zoomed = zoomed minus 15 points (spread + 0.0375 instead of + 0.08). Effect: the Default AWP is much better than today's unscoped AWP (0.085 -> 0.05), the ACOG AWP a little worse than today's scoped AWP (0.005 -> 0.0125), which fits a 4x-class optic against a sniper scope. The sustained-fire row (accuracy drop per shot) is unchanged on top.
  - Option B: multiply: zoomed = 80 % x 1.15 = **92 %** (spread 0.02); the same tier shape otherwise.
  - Option C: spread x 0.85 when zoomed (zoomed 83 %, spread 0.0425): a very small gain; listed only because "15 %" can be read that way.

  **Answer (human 2027-01-02, verbatim):** "For non zoomed, the accuracy should be 75% while zoom with acog, it should be 15% better, which means 75 + 15 = 85%". Read as points on the existing scale (accuracy = 1 - spread / 0.25), anchored on standing and settled; today's tier shape kept relative to the anchors (zoomed = today's scoped tier minus 13 points; not zoomed = zoomed minus 10 points, i.e. spread + 0.025 on every tier, instead of today's + 0.08):

  | Tier (AWP) | Today zoomed | **New zoomed (ACOG)** | Today not zoomed | **New not zoomed (Default, or ACOG unzoomed)** |
  |---|---|---|---|---|
  | Settled, standing | 98 % (0.005) | **85 % (0.0375)** | 66 % (0.085) | **75 % (0.0625)** |
  | Settled, ducking | 98 % (0.005) | **85 % (0.0375)** | 66 % (0.085) | **75 % (0.0625)** |
  | Settled, moving | 85 % (0.0375) | **72 % (0.07)** | 53 % (0.1175) | **62 % (0.095)** |
  | Right after a shot, standing | 92 % (0.02) | **79 % (0.0525)** | 60 % (0.10) | **69 % (0.0775)** |
  | Right after a shot, ducking | 95 % (0.0125) | **82 % (0.045)** | 63 % (0.0925) | **72 % (0.07)** |
  | Right after a shot, moving | 70 % (0.075) | **57 % (0.1075)** | 38 % (0.155) | **47 % (0.1325)** |
  | In the air (spread) | 0.85 | 0.85 | 0.93 | **0.875** |

  Effect: the Default AWP is more accurate than today's unscoped AWP (0.085 -> 0.0625 standing); the ACOG AWP is much less accurate than today's scoped AWP (0.005 -> 0.0375, 7.5 x the spread). The settle timing, the still / moving speeds (10 / 80 u/s) and the sustained-fire row are unchanged.

- [x] **Q2 How does "15 % slower for all zoomed weapons" combine with the snipers' fixed zoom penalty?**
  Today a zoomed Scout, AR-10, Dragunov (and the AWP) lose a fixed extra 39.3 u/s; the AUG A3 and the ACOG guns lose nothing extra. The run speed is 147.5 u/s minus 3.746 u/s per kg. Speeds in u/s, not zoomed -> zoomed:

  | Weapon (kg) | Not zoomed | Today zoomed | A: x 0.85, replaces the fixed extra | B: fixed extra kept, then x 0.85 |
  |---|---|---|---|---|
  | Scout (3.6) | 134.0 | 94.7 | **113.9** (faster than today) | 80.5 |
  | AR-10 (4.5) | 130.6 | 91.3 | **111.0** | 77.6 |
  | Dragunov (4.7) | 129.9 | 90.6 | **110.4** | 77.0 |
  | AUG A3 (4.0) | 132.5 | 132.5 | **112.6** | 112.6 |
  | AWP + ACOG (6.95) | 121.5 | (today's scoped AWP 81.9) | **103.2** | 103.2 (the ACOG follows the AUG) |
  | M4A1 / MP5 + ACOG (3.85) | 133.1 | 133.1 | **113.1** | 113.1 |
  | SG 552 + ACOG (4.15) | 132.0 | 132.0 | **112.2** | 112.2 |
  | Galil + ACOG (4.85) | 129.3 | 129.3 | **109.9** | 109.9 |
  | MP7 + ACOG (2.55) | 138.0 | 138.0 | **117.3** | 117.3 |
  | TMP + ACOG (2.25) | 139.1 | 139.1 | **118.2** | 118.2 |

  - **Option A (recommended): 15 % replaces the fixed extra**, one rule for every zoomed weapon: zoomed speed = not-zoomed speed x 0.85. The zoomed snipers move about 20 u/s faster than today (the sniper accuracy still blends from "still" 10 u/s to "moving" 80 u/s, so a zoomed sniper on the move keeps the moving spread). The slowest zoomed run is 103.2, far above the run threshold 75.
  - Option B: keep the snipers' fixed extra and take 15 % on top: the snipers stay about as slow as today (the Dragunov 77.0 is only 2 u/s above the run threshold 75, which then needs care).
  - The crouch floor (49.1 u/s) and the walk (68.75 u/s) are unchanged in both.

  **Answer (human 2027-01-02, verbatim):** "Accept recommendation, make sure the slowed down speed could not be slower than walking speed". So **option A** (zoomed speed = speed not zoomed x 0.85, replacing the snipers' fixed 39.3 u/s extra; the AUG A3 and the ACOG guns slowed too) **with a floor: a zoomed run is never below the walk speed, 68.75 u/s** (`tf_speed::kMinMaxSpeed`). No weapon reaches the floor today (slowest zoomed run 103.2, the AWP with the ACOG); the run threshold 75 stays between the walk and the slowest run. The crouch speed rule is unchanged (crouched zoomed: the crouch rule applied to the zoomed speed, floor 49.1).

- [x] **Q3 "Every weapon has a dynamic crosshair": the ballistic shield and the C4 too?** Today they show no crosshair at all (not aimed; the shield bashes). Recommended: **no, they keep none** (R5); every gun, the knife and the grenades show it.

  **Answer (human 2027-01-02):** "No". The ballistic shield and the C4 keep no crosshair (R5 confirmed).

## Tasks (created 2027-01-02 after approval)

| # | Task | Depends on |
|---|---|---|
| 103 | P15dd.1 A dynamic crosshair on every gun when not zoomed | none |
| 104 | P15dd.2 Every zoomed weapon 15 % slower | none (parallel with 103) |
| 105 | P15dd.3 The AWP without a scope, with the ACOG (new models, weight, accuracy, variants, bots, Gun game) | 103, 104 |
| 106 | P15dd.4 Acceptance and documents | 103-105 |

The speed rule is its own task because it touches eleven weapons and the run threshold, not only the AWP.

## Approval

- [x] The human approves this goal (2027-01-02, with the Q1-Q3 answers; relayed by the coordinator).
