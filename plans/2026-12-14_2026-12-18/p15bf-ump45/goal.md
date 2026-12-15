# Goal: P15bf - the UMP-45 (Counter-Strike 1.6 spread and damage)

Status: **APPROVED on 2026-12-15** by the main session, which the human authorized to approve the agent
gates ("I only care about the final result"). Open questions: **12 of 12 resolved** (every recommendation
accepted as written by the main session, 2026-12-15). Feature list: `../features.md` (P15bf, F15bf.1).
Task folder: `p15bf1-ump45`.
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (this sprint). Numbering: P15bf is the
next free group after P15be (the end-of-match client crash).

## The human's request (2026-12-15)

"I have D:\big-projects\tactical-force\skins\build_ump45, create UMP-45 (based on CS 1.6 spread and
damage), sound could be found at: C:\Users\Techbank Software\Downloads\acogump\sound"

## Goal

A player can choose, carry, fire, reload, drop and pick up a Heckler & Koch UMP-45 sub-machine gun that
shoots like the Counter-Strike 1.6 UMP45 (its damage, range modifier, spread and recoil), looks like the
human's own models in first and third person, on the back and on the ground, and sounds like the
downloaded UMP-45 sounds. It follows every Tactical Force rule for a new weapon (round in the chamber,
sustained-fire accuracy, real-life movement speed, loadout, armoury, bots, single-player and
multiplayer alike).

## What exists (checked 2026-12-15, read only)

### The models (`D:\big-projects\tactical-force\skins\build_ump45`, the human's own; we never edit them)

- `v_ump45.mdl` (compiled 2026-12-15 02:58 from `v_ump45.qc`, which `make_v_qc.py` writes from
  `v_sequences.json`): right-handed (the CS:S UMP45 rig mirrored, its ACOG removed), **exactly the named
  11-animation set**, read from the compiled model: `idle` (32 fr @ 12 fps), `idle_empty`, `draw`
  (32 @ 30), `draw_initial` (46 @ 30), `draw_empty`, `shoot` (22 @ 30), `shoot_empty`, `reload`
  (83 @ 32, about 2.6 s), `reload_empty` (110 @ 32, about 3.4 s), `holster` (14 @ 30),
  `holster_empty`. The `_empty` sequences show the charging handle locked back.
  Attachment 0 muzzle, 1 shell ejection, 2 silencer_mount, 3 scope_mount, 4-6 `target_view` (the view
  tilts during draw up to 3.6 deg, reload up to 4.0 deg, holster up to 2.6 deg).
- `p_ump45.mdl` (compiled 2026-12-15 10:17 from `p_ump45.qc`): on the CS player Bip01 skeleton, held like
  the CS p_sg552, **`idle` and `idle_empty`** (handle forward / locked back), the same 7 attachments.
  (`p_ump45_prev.mdl` is the human's backup of an earlier build; not used.)
- **No model gap found.** Both models carry every sequence the rules require.

### The sounds (`C:\Users\Techbank Software\Downloads\acogump\sound\weapons\ump45\`)

| File | Format | Played by |
|---|---|---|
| `ump45-1.wav` | 16-bit 44.1 kHz **stereo** | the fire sound (game code) |
| `ump45_clipout.wav` | 16-bit 44.1 kHz **stereo** | v_ model event: `reload`, `reload_empty` frame 12 |
| `ump45_clipin.wav` | 16-bit 44.1 kHz **stereo** | v_ model event: `reload`, `reload_empty` frame 62 |
| `ump45_boltpull.wav` | 16-bit 44.1 kHz mono | v_ model event: `draw_initial` frame 21 |
| `ump45_boltslap.wav` | 8-bit 22 kHz mono | v_ model event: `draw_initial` frame 28, `reload_empty` frame 84 |
| `ump45_boltback.wav`, `boltpull.wav`, `boltrelease.wav` | 16-bit 44.1 kHz mono | **nothing** (not referenced by the model) |

The v_ model plays its sounds from **baked flat paths** `weapons/ump45_<role>.wav`, not the project's
`sound/weapons/<code>/<role>_<code>.wav`. The Galil (P15ay.2) and the TMP (P15aw) installed such files
under the model's names, an accepted deviation. `draw`, `draw_empty`, `holster`, `holster_empty` have no
sound event (silent, like the Galil).

### The code today (for context; the architect decides)

- .45 ACP is one shared ammo type (`45acp`, carry limit 100, the CS MAX_AMMO_45ACP), used by the HK USP
  and the MAC-10. The damage lives per bullet type: the USP's .45 row is the CS USP (34, 0.79, 4096) and
  the MAC-10 has its own row (29, 0.82, 8192); the UMP-45 needs the CS UMP45 numbers, not either of those.
- Free values: weapon id 44 (after the ballistic shield's 43), Primary HUD position 20 (the shield is 19).
- Armoury: the FGD already follows the ReGameDLL armoury numbering (19 shield, 20 FAMAS, 21 SG550,
  22 Galil, 24 Glock, 25 USP, 29 Desert Eagle). In that numbering **item 23 is ARMOURY_UMP45** and is not
  used yet. The FGD's `game_player_equip` already has a `weapon_ump45` key ("Give UMP 45 (45acp Calibre)").
  So Counter-Strike does have a UMP45 armoury item in the numbering this project uses.
- `scripts\import-dev-assets.bat` already has a `:convert` helper that installs a stereo WAV as 16-bit PCM
  mono (used for the M61 explosion; the engine plays stereo with no panning).

## The Counter-Strike 1.6 UMP45 values to be stated (ReGameDLL `wpn_ump45.cpp`, `weapons.h`, `weapontype.h`; the architect verifies each against the pinned ReGameDLL commit and cites it)

- Damage **30**, range modifier **0.82**, distance **8192**, penetration 1 (not modelled, as every TF gun),
  bullet .45 ACP.
- Magazine **25**, a new weapon gives 25 loaded; .45 ACP max carry 100 (shared).
- Cycle time **0.1 s** between rounds (600 rounds per minute); Full-Auto in CS.
- Spread: on the ground **0.04 x accuracy**, in the air **0.24 x accuracy**; accuracy =
  shotsFired^2 / 210 + 0.5, capped at 1.0 (starts at 0).
- Recoil (KickBack up_base, lat_base, up_mod, lat_mod, up_max, lat_max, dir_change): in the air
  0.125, 0.65, 0.55, 0.0475, 5.5, 4.0, 10; moving 0.55, 0.3, 0.225, 0.03, 3.5, 2.5, 10; ducking
  0.25, 0.175, 0.125, 0.02, 2.25, 1.25, 10; standing 0.275, 0.2, 0.15, 0.0225, 2.5, 1.5, 10.
- Reload time 3.5 s and the CS deploy time: only fallbacks (the named set reads every length from the
  human's v_ model). Dry-fire delay 0.2 s.
- CS max speed 250 (no penalty in CS; Tactical Force uses real weight instead, Q5). CS weight 25.
- Third-person hold: the CS UMP45 uses the `carbine` hold (as the TF P90 and AUG A1).

## Scope and assumptions

- In: the UMP-45 weapon with the CS 1.6 numbers above; its v_ and p_ models from build_ump45 installed by
  `call :skin`; its sounds installed by `scripts\import-dev-assets.bat` (never committed); a round in the
  chamber (magazine-fed: 25 + 1 after a reload with a round loaded, 25 from empty); sustained-fire
  accuracy defaults; no rate-of-fire range; the loadout catalogue row (Primary); the FGD
  (armoury item and game_player_equip key, CRLF kept); the back-weapon and ground rows
  (`weapon_ump45.json`); the `tf_ballistics::BulletForWeapon` row; HUD icons; bots can use it
  (multiplayer only); single-player and multiplayer behave the same.
- Out: the ACOG and any sight, suppressor or attachment (the download is an ACOG UMP; the human's model
  has the ACOG removed); NPCs carrying the UMP-45; editing or recompiling the human's models; the unused
  sounds (`ump45_boltback`, `boltpull`, `boltrelease`); wall penetration; a fire-mode switch sound.
- Not on the as_ ban list (it is neither a sniper rifle nor a shield). On fy_ / aim_ maps it is not given
  at spawn (melee only) but can be picked up.

## Constraints

- Windows x64, stock Xash3D FWGS engine (no engine edit), PrimeXT game code; SP and MP.
- Third-party models and sounds reach a dev install only through `scripts\import-dev-assets.bat`.

## Open questions (all decided by the main session, 2026-12-15: every recommendation accepted)

- [x] **Q1. Identity.** Recommended: class `weapon_ump45` (the Counter-Strike class name, so a CS map's
  `weapon_ump45` and the game_player_equip key give it), asset code **`ump-45`** (class = `weapon_` + code
  without hyphens, the `mp-7` / `mac-10` / `m-3` style): `models/weapons/ump-45/{v,p}_ump-45.mdl`
  installed by `call :skin ump-45 ump45`, fire sound `sound/weapons/ump-45/ump-45.wav`, sprites
  `sprites/weapons/ump-45/<role>_ump-45.spr`; wire token `ump45`; display name **"UMP-45"**; weapon id 44;
  Primary slot (key 1), HUD position 20; weapon class SubmachineGun; third-person hold `carbine` (CS).
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q2. How much of CS 1.6 beyond spread and damage.** The human named spread and damage.
  Recommended: take **all** the CS 1.6 UMP45 handling listed above (range modifier, distance, magazine
  25, 0.1 s cycle, spread and accuracy formula, the four recoil tables), as the MP5, TMP and Galil did;
  only the speed (Q5), the chamber (the project rule) and the fire modes (Q3) differ from CS.
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q3. Fire modes.** The CS UMP45 is Full-Auto only; the real UMP-45 also fires single shots.
  Recommended: **Semi and Full-Auto**, switched with T, born in Full-Auto, an armoury UMP-45 in Full-Auto
  (as the TMP and MAC-10, and the human added Semi to the MP5). Alternative: Full-Auto only (as the
  Galil, the fire-mode key refused).
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q4. Ammo and reserve.** Recommended: the shared .45 ACP (carry limit 100, with the USP and the
  MAC-10); a new UMP-45 brings 25 loaded + **75 reserve** (3 magazines, the MP5 / MAC-10 pattern); a hit
  does the CS UMP45 damage (30, range modifier 0.82, distance 8192), not the USP's or the MAC-10's.
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q5. Movement speed (weight).** The CS UMP45 runs at 250 (no penalty), and the precedents (MP5
  3.4 kg, MAC-10 3.5 kg, Galil 4.4 kg) all use the **real weight** through `tf_speed`, never a CS number.
  Recommended: real weight **3.0 kg** (UMP-45 about 2.3 kg empty + a loaded 25-round magazine about
  0.7 kg), penalty through `tf_speed` as every other weapon.
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q6. Sustained-fire accuracy and rate of fire.** Recommended: the defaults (drop 1 % per round,
  min 70 %, stable 1.5 s, 1.2 s crouched); no rate-of-fire range (the human named none).
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q7. Armoury and FGD.** Recommended: armoury **item 23** (ReGameDLL ARMOURY_UMP45) gives the
  UMP-45 in Full-Auto; the FGD lists `23: "weapon_ump45 (CS UMP45) [TF]"`, its header comment adds item 23
  to the added and kept items, and the `weapon_ump45` key of game_player_equip reads "Give UMP-45 [TF]"
  (CRLF kept). (The main session's note "CS 1.6 has no UMP45 armoury item" holds for the retail 1.6 FGD,
  but the ReGameDLL numbering the FGD already follows has item 23 for it.)
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q8. Sounds.** Recommended: the fire sound is `ump45-1.wav` installed as
  `sound/weapons/ump-45/ump-45.wav`; the four model sounds are installed under the model's baked names
  `sound/weapons/ump45_{clipout,clipin,boltpull,boltslap}.wav` (the Galil / TMP deviation; the human's
  model is not recompiled); the three **stereo** files (fire, clipout, clipin) are installed as 16-bit
  mono through the existing `:convert` helper (the fire sound is a positional world sound; the engine
  does not pan stereo); the dry-fire click is the CS rifle click as `dryfire_ump-45.wav`; the three unused
  files are not installed; draw and holster stay silent (the model has no event there).
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q9. HUD icons.** Recommended: the Counter-Strike UMP45 cells of the installed CS 640hud sprites
  as `select_ump-45.spr` / `select-active_ump-45.spr` (the Galil pattern); the .45 ACP ammo icon and
  shell are the existing ones.
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q10. Bots.** Recommended: bots of the sub-machine gunner class can carry and use it (multiplayer
  only); a bot's default spawn loadout stays the HK USP and the knife.
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q11. Back and ground placement.** Recommended: `content/tactical-force/data/weapons/weapon_ump45.json`
  with a `backWeapon` slot 0 row and a `ground` row, tuned by eye in game and judged on screenshots
  (back: right side and behind-right, standing; ground: standing view and close side view), checked
  side by side against an existing SMG's (the MP5's) before they are reported as done.
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.
- [x] **Q12. Evidence.** Recommended: self-tests green in the test build (the model, catalogue,
  ballistics, chamber, ground and back-weapon tests cover the UMP-45); a test-build run in single-player
  and in multiplayer (worktree install, `TF_LOADOUT_DIR` scratch) showing draw_initial, firing in both
  modes, a tactical reload (25 + 1) and an empty reload (25), holster, drop and pick-up while a secondary
  is carried, the armoury item 23 and the back and ground screenshots; a bot carrying it in a multiplayer
  match; and a real-build smoke run.
  **Decided by the main session, 2026-12-15:** the recommendation is accepted as written.

## Approval

Approved by the main session on the human's authorization, 2026-12-15. No question needs the human. The
CS 1.6 values above must be verified against the pinned ReGameDLL source and cited by the architect; if
that source is not on this machine, the architect may fetch ReGameDLL's UMP45 source (read only).
