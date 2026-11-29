# P12o — Burst fire mode, `switch_fire_mode` (T), fire-mode HUD indicator and the FAMAS G2: architecture design

## 0. Source requirement (the human's words in substance, relayed by the main session; no `description.txt` exists for this task by the human's choice)

1. Add `weapon_famasg2` from `C:\Users\Techbank Software\Downloads\famasrel` (`p_famas.mdl`, `v_famas.mdl`, `w_famas.mdl`,
   `Credits.txt`, `sound\{famas-1, famas_boltpull, famas_magin, famas_magout}.wav`), mapped to the CLAUDE.md asset
   convention through `scripts\import-dev-assets.bat`; choose the `<code>`; verify the `v_` attachments (0 muzzle, 1 shell)
   and the sequences; specify HUD sprites, ammo type (5.56 NATO), clip and carry values (P12m), slot and position.
2. Add **Burst** to the firing-mode enum: 3 bullets per trigger pull, then the trigger is released like Semi; every burst
   round plays the shoot animation and the fire sound; CS FAMAS damage per bullet. Cite CS 1.6 values. Cover an empty clip,
   a weapon switch, death and a reload mid-burst, client prediction and MP sync, and the P10a/P10b crosshair.
3. Mode switching must not use the secondary attack: a console command `switch_fire_mode` cycles the current weapon's modes,
   bound to **T** by default; check where default binds live and what T does today; migrate any P12i mode-switch path.
4. A bullet-icon indicator above the ammo panel: 1 bullet = Semi, 2 = Full-Auto, 3 = Burst.

Additions relayed later by the coordinator (verbatim in substance):

5. **Armoury:** `armoury_entity` must place the FAMAS. Map the CS armoury FAMAS item to `weapon_famasg2`; cover the CS item
   value (cited), the P12e table, any `weapon_famas` alias (`give`, map entities, FGD), the `w_` model, quantity 1 (P12m)
   and what it gives; tests in SP and MP.
6. **All three modes on the FAMAS:** `switch_fire_mode` cycles Semi, Full-Auto and Burst. Define the cycle order, the
   default when drawn or picked up, persistence (switch, drop, pick-up, MP), the per-mode stats (CS has only Auto and
   Burst: propose and justify Semi), the indicator per mode, tests for each mode and each transition.
7. **Switch sound:** play `…\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound\Hecate_boltup.wav`
   when the mode changes, installed as `select-fire-mode.wav` (path to be justified), dev install only via the import
   script, untrusted (read only); check the WAV; predicted locally and heard by others in MP; channel, volume, precache.
8. **Idle only:** `switch_fire_mode` is ignored while firing (also mid-burst), reloading, drawing, holstering, during the
   pump/bolt cycle or whenever the next-attack timers have not elapsed. Define "idle" precisely; rejected press silent by
   default; client and server agree; tests for each blocked state and an allowed switch.

- **Task:** P12o (`plans/2026-11-30_2026-12-04/p12o-famas-burst-mode/`), split into two ordered subtasks (§3):
  **P12o-A** fire-mode framework (Burst, `switch_fire_mode`, switch sound, idle rule, HUD indicator) and
  **P12o-B** FAMAS G2 (weapon, 5.56 NATO, Rifle accuracy kind, armoury item 20).
- **Feature ID:** none assigned (the product-owner step was skipped, as P12m). Suggested rows for `features.md`: F12.11
  "Firing-mode framework: Burst, switch command, indicator" and F12.12 "FAMAS G2". Touches F12.9 (P12i firing modes),
  F12.5 (P12e armoury), P12m carry rules, F10.1/F10.2 (P10a accuracy, P10b crosshair), P12f/P12h/P12j/P12k HUD panels.
- **Depends on (as merged):** P12i (`tf_trigger`, shoot-animation reload gate, `tf-base-32`), P12m (`tf_carry`, armoury
  quantity 1, `tf-base-36`), P12e (armoury), P12k/P12l (HUD panel geometry, crosshair), P11j (`give`), P11h (shell flag),
  P11e (tracer), P11p (speed penalty). Latest fork tag: **`tf-base-36`**.
- **Status:** **BLOCKED — awaiting human confirmation** of (a) the existing self-test changes in §8.1 (rows 1-9) and
  (b) the open questions in §12 (each has a recommended default that this design already uses). Without a "yes" to §8.1
  the developer must not start either subtask.
- **Author:** architect agent, 2026-11-29. No production code written. Sources read (read only) in `game/primext` at
  `tf-base-36`: `game_shared/weapon_context.{h,cpp}`, `weapons/{tf_trigger_mode,tf_weapon_registry,tf_weapon_assets,
  tf_ammo,tf_accuracy,tf_ballistics,tf_recoil,tf_armoury,tf_map_filter,awp,hk_usp}.{h,cpp}`, `item_info.h`;
  `server/player.cpp` (`ItemPostFrame` 3851-3871, `UpdateWeaponTimers` 2281), `server/client.cpp` (`GetWeaponData`
  1750-1800, dev commands 440-509), `server/weapons/weapon_m3.{h,cpp}`, `server/user_messages.cpp`;
  `client/input.cpp` (`CL_ButtonBits` 649-750, `+alt1` 830), `client/weapon_predicting_context.cpp` (25-60, 180-330, 340-440),
  `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp` (382-470), `client/hud_glyph_bake.h`, `client/ammo.cpp:858-880`,
  `client/ammohistory.cpp:30`, `client/crosshair_math.cpp:137-170`, `client/events/{hkusp,m3}_fire_event.cpp`,
  `client/{tf_trigger,tf_weapons,tf_accuracy,hud_panels}_selftest.cpp`; `game_dir/delta.lst:264-288`,
  `game_dir/gfx/shell/kb_{def,act}.lst`; engine (read only, never edited): `3rdparty/mainui/menus/Controls.cpp:112-147`
  (kb_def.lst = the menu's "Use defaults"), `engine/common/host.c:1299-1312` (startup execs `<game>.rc`, then
  `config.cfg`), `engine/client/soundlib/snd_wav.c:80-330` (WAV loader). The CS references were fetched read-only into the
  session scratch folder (never into the repo): **[RGD]** ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`
  (`regamedll/dlls/wpn_shared/wpn_famas.cpp`, `weapons.h`, `weapons.cpp`, `weapontype.h`, `weapontype.cpp`) and **[CSC]**
  cs16-client `4120cba6ca205bed0e0b5e02a9ed51e08d73b080` (`cl_dll/events/event_famas.cpp`): the same pins as P10a-P12m
  (`../architecture.md`). The downloads were read with a header reader run from the session scratch folder, passing each
  file as an argument; nothing in them was executed.

## 1. Goal

Give the firing-mode framework a third mode, Burst (three rounds per pull, each with its own animation, sound and bullet,
then the trigger latches), a predicted `switch_fire_mode` command on T that cycles the active weapon's supported modes only
while the weapon is idle and plays a switch sound, and a bullet-count indicator above the ammo panel; then add the FAMAS G2
(Semi, Full-Auto, Burst; CS 1.6 FAMAS handling; new 5.56 NATO ammo type; armoury item 20), all identical on the predicting
client and the server, SP and MP.

## 2. Findings that shape the design

### 2.1 The download (`famasrel`, read only, 2026-11-29)

| File | Size | SHA-256 | Notes |
|---|---|---|---|
| `v_famas.mdl` | 955 052 | `aa66dce2f56d01e774d57bde44798a10a4c713517e0e650d7ce7bed35f40a343` | studio v10, 45 bones, 6 seq, 4 textures embedded, 1 seq group, 3 body parts, 2 attachments |
| `p_famas.mdl` | 631 176 | `b385fd0956fbc9b33265a51f04aaf12a5021957c2775cf9dc3ffde1818da7e05` | 12 bones, 1 seq (`idle`), 3 textures embedded, **1 attachment** (bone `p_famas`, local (−23, 0, 3.9): the muzzle) |
| `w_famas.mdl` | 606 156 | `dd9ce3c9127d9d3aedb8c282c1154cf92a3eba28f66728fa8694250e6edcdfeb` | 1 bone, 1 seq, 2 textures embedded, no attachment |
| `sound\famas-1.wav` | 141 306 | `526cc4d5583449152cde56446e6b34db4e7d6ee6586370533db0c7144273bcaf` | PCM mono **44 100 Hz** 16-bit (≈1.6 s) |
| `sound\famas_boltpull.wav` | 18 044 | `66f7290cb043829618597bb7cc3957c0ef2a770f76dcdd8065f382da67aed0f2` | PCM mono 22 050 Hz 16-bit |
| `sound\famas_magin.wav` | 16 666 | `a2eaa5d9490f703e8be4192282cc014abd9972f818b6071fbd75dd955bdf1128` | PCM mono 22 050 Hz 16-bit |
| `sound\famas_magout.wav` | 4 262 | `12f580d32fd26a6e3629697c5d307537eee1ae4588a433ad948390cd86fb9a25` | PCM mono 22 050 Hz 16-bit |
| `Credits.txt` | 249 | `9f2859259450821ee1f06b88539de64984a00a96b53bbea3d6aa4b238d675a91` | "FA-MAS G2": model The Spork, skin Millenia, animations Ghost Ops (Strykerwolf), sounds Vunsunta, compile The End; "Replaces: FAMAS". No licence: personal use, dev install only, never committed |

`v_famas.mdl` sequences (the order equals [RGD] `weapons.h:2093-2101` `famas_e`: idle, reload, draw, shoot1-3):

| # | Label | Frames @ fps | `( n − 1 ) / fps` (P12i rule) | Events |
|---|---|---|---|---|
| 0 | `idle` | 31 @ 30 | 1.0000 s | — |
| 1 | `reload_empty` | 98 @ 30 | 3.2333 s | f14 5004 `weapons/famas_magout.wav`; f34 5004 `weapons/famas_magin.wav`; f56 5004 `weapons/famas_boltpull.wav` |
| 2 | `deploy` | 31 @ 30 | 1.0000 s | — (no draw sound) |
| 3 | `fire1` | 31 @ 30 | **1.0000 s** | f0 5001 "11" (muzzle flash) |
| 4 | `fire2` | 31 @ 30 | 1.0000 s | f0 5001 "11" |
| 5 | `fire2` (duplicate label) | 31 @ 30 | 1.0000 s | f0 5001 "11" |

- **Attachments (verified, CLAUDE.md rule holds).** Both are on bone `famas_body`: **0** at local (0, 23.4, 2.7), **1** at
  local (0.9, −4.5, 3.6). In that bone's frame the trigger bone sits at y = +4.8, the carrying handle at y = +7.4 / z = +4.6
  and the magazine at y = −4.7 / z = −1.2 (a bullpup: the magazine is behind the trigger), so +y is forward and +z up.
  Attachment 0 is 18.6 units ahead of the trigger, slightly above the bore line → **the muzzle**; attachment 1 is above the
  magazine, 0.9 units to the side → **the ejection port**. The header reader does not evaluate the animated pose; E-B6
  confirms both in game (muzzle flash at the barrel tip, shell from the port).
- **Sounds.** The fire sound is not in the model (no 5004 in `fire*`; [CSC] `event_famas.cpp:76` plays it from the event),
  so `famas-1.wav` is renamed to the convention. The three reload sounds are baked into the model at `sound/weapons/` with
  their original names; they stay there (conflict C1 in `../architecture.md`, the P11i/P11o/P12d precedent: renaming needs
  a binary model patch, which the human rejected in P11i). No other TF file uses those names. The 44.1 kHz fire sound is
  supported by the engine loader (any rate; it resamples).
- **Renaming the models is safe** (textures embedded, no `T.mdl`, no `01.mdl`; the header name is not used for loading).
  Longest new path `models/weapons/famas-g2/v_famas-g2.mdl` = 37 characters (< `MAX_QPATH` 64).

### 2.2 The switch sound (`Counter Strike RED\…\cstrike\sound\Hecate_boltup.wav`, read only)

| Size | SHA-256 | Format |
|---|---|---|
| 6 612 | `757f3fb19c29d559dc4e4dc6e9ad2d8108e245b5d97f297e8d2c1c2be6d17a74` | RIFF/WAVE, `fmt ` 18 bytes, tag 1 = **PCM, mono, 22 050 Hz, 8-bit**; a `fact` chunk; `data` at offset 50 |

- **Defect found:** the `data` chunk header (offset 54) declares **6 631** bytes but only **6 554** follow (77 short).
  The stock loader (`snd_wav.c:269-326`) takes the sample count from the declared length and `memcpy`s `sound.size` bytes
  from the buffer: it would read 77 bytes past the end of the file buffer (undefined behaviour, at best a click of heap
  garbage at the end). The RIFF size (6 604 = file − 8) is correct.
- **Decision (OQ-9):** the import writes a **repaired copy**: identical bytes except the 4-byte `data` length set to the
  real 6 554 (0.297 s). The source hash and the repaired output hash are both pinned. The engine is not touched. The
  alternative (another sound) is in OQ-9.

### 2.3 CS 1.6 FAMAS reference ([RGD] unless stated; the developer re-checks each and cites `file:line` in code)

| Quantity | CS 1.6 | Source |
|---|---|---|
| Weapon id / ammo | `WEAPON_FAMAS` 15; `556Nato` | `weapontype.h:48`; `wpn_famas.cpp:49` |
| Clip / default give / weight | 25 / 25 / 75 | `weapontype.h:201`, `:171`, `:232` |
| Max carry (5.56) / buy amount | 90 / 30 | `weapontype.h:253`, `:310` |
| Slot / position / flags | 0 / 18 / `ITEM_FLAG_NOFIREUNDERWATER` | `wpn_famas.cpp:54-57` |
| Damage | **30** (auto, burst rounds 2-3); **34** first burst round (`FAMAS_DAMAGE_BURST`) | `weapons.h:2084-2085`; `wpn_famas.cpp:160-166`; `weapons.cpp:836-840` (FireRemaining uses `FAMAS_DAMAGE`) |
| Range modifier / distance / penetration | 0.96 / 8192 / 2 | `weapons.h:2086`; `wpn_famas.cpp:165-166`; `weapons.cpp:851` |
| Full-auto cycle | 0.0825 s | `wpn_famas.cpp:97-105` |
| Burst | round 1 at the pull, round 2 **+0.05 s**, round 3 **+0.10 s** later (0, 0.05, 0.15 s); next pull after **0.55 s** | `wpn_famas.cpp:114-118`, `:209-214`; `weapons.cpp:815`, `:861-866`, `:994-996` |
| Burst rounds 2-3 | same spread as round 1 (`m_fBurstSpread`), no accuracy update, no kick, an event (anim + sound) each; an empty clip ends the burst silently | `wpn_famas.cpp:212`; `weapons.cpp:813-866` |
| Spread (acc = accuracy term) | air 0.030 + 0.3·acc; moving > 140 u/s 0.030 + 0.07·acc; else 0.02·acc; **full-auto + 0.01** (burst without) | `wpn_famas.cpp:95-106`, `:119-122` |
| Accuracy term | after a shot: shots³ / 215 + 0.3, max 1.0; deploy 0.2; reload 0 | `wpn_famas.cpp:125-130`, `:68`, `:233`; `weapons.h:2088` |
| Shots-fired decay | 0.4 s delay, then one shot per 0.0225 s, cap 15 (as P10a cites) | `weapons.cpp:1124-1154` |
| Kick (KickBack up_base, lat_base, up_mod, lat_mod, up_max, lat_max, dir_change) | moving (1.0, 0.45, 0.275, 0.05, 4.0, 2.5, 7); air (1.25, 0.45, 0.22, 0.18, 5.5, 4.0, 5); duck (0.575, 0.325, 0.2, 0.011, 3.25, 2.0, 8); stand (0.625, 0.375, 0.25, 0.0125, 3.5, 2.25, 8) | `wpn_famas.cpp:192-207` |
| Reload / dry fire / idle | 3.3 s / next attack +0.2 s / idle 1.1 s after a shot, 20 s after idle | `weapons.h:2083`; `wpn_famas.cpp:137`, `:190`, `:246` |
| Move speed | 240 | `weapons.h:2082` |
| Mode switch | secondary attack toggles burst ↔ auto, 0.3 s; default = auto (the burst bit starts clear) | `wpn_famas.cpp:75-89`; `weapontype.h:149` |
| No reload during a burst | `m_flFamasShoot == 0` required | `weapons.cpp:1105`, `:1178` |
| Client event | random shoot1-3 anim **every event**, `famas-1`/`famas-2` on `CHAN_WEAPON` every event, `rshell` | [CSC] `event_famas.cpp:59`, `:62-76` |
| Armoury | `ARMOURY_FAMAS` = **20** in `ArmouryItemPack`; `armouryItemInfo` row `{ "weapon_famas", "556Nato", 90, MAX_AMMO_556NATO }`; model `models/w_famas.mdl`; primary item | `weapons.h:79-110` (line 101); `weapons.cpp:2500`, `:2677`, `:2712` — all under `REGAMEDLL_ADD`: retail CS 1.6 FGDs end at item 19 (shield). P12e already uses the ReGameDLL numbering (25 USP, 29 Desert Eagle are also `REGAMEDLL_ADD`) |

### 2.4 Code findings

1. **P12i left no runtime mode-switch path.** `SetTriggerMode` is called only by the self-test; `tf_dev_trigger` (dev build,
   `server/client.cpp:491`) only prints. There is nothing to migrate: `switch_fire_mode` becomes the single runtime caller
   of `SetTriggerMode`; `tf_dev_trigger` stays a read-only print. The secondary attack is untouched (the AWP keeps its zoom).
2. **Burst needs a third flag and more networked bits.** `tf_trigger_mode.h` states it: `m_iWeaponState` is 2 bits in
   `delta.lst:279`. `delta.lst` is fork data (`game_dir`), not engine code, so widening it is allowed (P12i R3).
   Other free `weapon_data_t` fields at `tf-base-36` (grep: no reader or writer): `m_flPumpTime` (22-bit signed ×1000, the
   context member exists but nothing writes it), `m_fNextAimBonus` (22-bit signed ×1000), `m_fReloadTime` (16-bit ×100),
   `m_fAimedDamage` (6 bits ×0.1). `iuser3` is per weapon (AWP resume flag, M3 interrupt) and free for the FAMAS.
3. **A predicted command needs a usercmd bit.** `usercmd_t.buttons` reaches both the server and the predicting client in
   the same command. `IN_ALT1` (`const.h:697`) is wired in `client/input.cpp` (`in_alt1`, `+alt1`, `CL_ButtonBits`) and
   no game code reads it (`player.cpp:4932` is only a name table). A non-`+` command that sets `in_alt1.state |=
   IMPULSE_DOWN` puts `IN_ALT1` into **exactly one** usercmd (`CL_ButtonBits( 1 )` clears `IMPULSE_DOWN` after the first
   command). A server-only `ClientCommand` would not be predicted (the client would fire one RTT in the old mode).
4. **Default binds.** `kb_def.lst` is used only by the menu's "Use defaults" (`Controls.cpp:112-147`: `unbindall` then the
   list). A real install gets its binds from `config.cfg`, found in the game folder or, on a fresh install, in the base
   folder `valve` (`host.c:1309`). Both the dev install (`dist/x64/tactical-force/config.cfg`) and `D:\Games\valve\config.cfg`
   contain `bind "t" "impulse 201"` (spray logo, the HL/CS default; `kb_def.lst` line "t" "impulse 201"). Editing
   `kb_def.lst` alone would never reach an existing player; a one-time client bind migration is needed (§4.6).
5. **`ItemPostFrame` is not called while the player's next attack is pending** (server `player.cpp:3861`, client
   `weapon_predicting_context.cpp:55`): deploy and reload set it. The switch decision must therefore run **before** that gate
   on both sides, or a rejected press during deploy/reload could not be logged or tested (§4.4).
6. **The idle timer is not an idle signal.** `m_flTimeWeaponIdle` is re-armed by `WeaponIdle` to +20 s / +60 s (USP, AWP,
   FAMAS in CS), so "the idle timer has elapsed" would block switching for up to a minute after the idle animation. The
   idle rule (§4.4) uses the attack timers, the reload flags, the burst and the P12i shoot-animation timer instead.
7. **Crosshair inputs.** P10b detects a shot by `m_uShotCounter` (predicted) or a `TFAccuracy` message with
   `lastShotSpread > 0` (`crosshair_math.cpp:137-170`); the size comes from `NextSpread` with the mode chosen by
   `tf_scope::AccuracyMode( id, secondaryHeld, zoomed )` (`weapon_predicting_context.cpp:440`). No code branches on
   `ProfileKind` except the Settle readout, so a new kind needs no crosshair change beyond the mode choice.
8. **Registry rules** (`tf_weapons_selftest.cpp:586-608`): code `[a-z0-9-]`, classname = `weapon_` + code without hyphens,
   id in [16, 32) and unique. `weapon_data_t.m_iId` is 5 bits (`delta.lst:280`): ids ≤ 31. Used: 16, 18, 21, 26, 30 (dev),
   31 (self-test context only). CS 15 is excluded (HL ids 1-15 are never reused, `hk_usp.h:20`).
9. **No CS alias exists for any TF weapon** (`weapon_usp`, `weapon_deagle` are not linked): CS maps reach TF weapons only
   through `armoury_entity` items. `primext.fgd` has no `armoury_entity` and no TF weapon entries.
10. **HUD neighbours.** The pick-up history and the secondary-ammo row are placed from `ReservedAmmoTop` (top of the ammo
    box), which three existing checks pin (`hud_panels_selftest.cpp:577-583`). A strip above the box must not move them
    onto it, and must not change `ReservedAmmoTop` (§5.4).

## 3. Split and order

| Order | Subtask | Fork branch / tag | Content | Status |
|---|---|---|---|---|
| 1 | **P12o-A** fire-mode framework | `tf/p12o-a-fire-mode-framework` from `tf-base-36` → **`tf-base-37`** | `kBurst`, burst state machine in the base context, idle rule, `switch_fire_mode` + `IN_ALT1`, T bind (kb files + migration), switch sound + event, `TFTrigger` message, HUD indicator, delta/networking, self-tests | BLOCKED (§8.1 rows 1-3, §12) |
| 2 | **P12o-B** FAMAS G2 | `tf/p12o-b-famas-g2` from `tf-base-37` → **`tf-base-38`** | weapon, 5.56 NATO ammo + pick-up, Rifle accuracy kind, CS kick, bullets, armoury item 20, test map, assets import | BLOCKED (§8.1 rows 4-9, §12); starts after A merges |

Each subtask has its own `hl` PR (`features/p12o-a-fire-mode-framework`, `features/p12o-b-famas-g2`) bumping the gitlink.
If another tag lands first (P12n is expected to take `tf-base-37`, §10): branch from the latest and tag latest + 1.

## 3a. Database / API / environment

- **Database changes:** none (no database). Save/restore: no new saved field (the P12i `m_iTriggerMode` field now also
  carries Burst; burst progress, the switch latch and the burst spread are not saved, §4.9).
- **API changes:** none (no HTTP API). Game protocol: new client command `switch_fire_mode` (client DLL only, never sent
  as a string to the server); new usercmd use of `IN_ALT1`; new user message `TFTrigger` (3 bytes); new event
  `events/firemode.sc`; `weapon_data_t` fields `m_iWeaponState` (widened to 6 bits, packed), `m_flPumpTime`,
  `m_fNextAimBonus` now used; P12o-B: event `events/famasg2.sc`, `iuser3` for the FAMAS.
- **Environment variables / cvars:**

| Name | Kind | Purpose | Required | Default | Example | Read by | Binding / validation |
|---|---|---|---|---|---|---|---|
| `tf_binds_version` | client cvar, `FCVAR_ARCHIVE` | the one-time bind migration has run (§4.6) | no | `0` | `1` | client DLL | registered in `HUD_Init`; read as int; `< 1` → migrate, then set `1` |
| `TF_FIREMODE_SOUND_DIR` | import-script env | folder holding `Hecate_boltup.wav` | no | `%USERPROFILE%\Downloads\Counter Strike RED\Counter Strike RED\Counter Strike RED\cstrike\sound` | same | `import-dev-assets.bat` | missing file → `MISSING`, exit 7; hash checked before and after the repair |
| `TF_FAMAS_ADDON_DIR` | import-script env | the FAMAS download folder | no | `%USERPROFILE%\Downloads\famasrel` | same | `import-dev-assets.bat` | the FAMAS block is all-or-nothing (as the M3) |

No secret is involved.

## 4. P12o-A — fire-mode framework

### 4.1 `game_shared/weapons/tf_trigger_mode.h` (changed, pure, header-only)

```cpp
namespace tf_trigger
{
enum TriggerMode : uint8_t { kNone = 0, kSemi = 1u << 0, kFullAuto = 1u << 1, kBurst = 1u << 2 };	// P12o: Burst
constexpr ModeMask kKnownModes = kSemi | kFullAuto | kBurst;		// 7

// P12o: a burst = `rounds` rounds per pull; the 2nd round `firstGap` s after the 1st, each later one `laterGap` s after the
// previous; the next pull is allowed `cycle` s after the 1st round. All zero = no burst (every existing ModeDef initializer stays valid).
struct BurstDef { uint8_t rounds = 0; float firstGap = 0.0f; float laterGap = 0.0f; float cycle = 0.0f; };
struct ModeDef { ModeMask supported; TriggerMode defaultMode; BurstDef burst = {}; };	// P12o: burst appended
constexpr bool IsValidBurst( const BurstDef &b );	// rounds in [2, 3] (the net field holds 0..3 left) && gaps > 0 && cycle >= firstGap + ( rounds - 2 ) * laterGap
constexpr bool IsValidDef( const ModeDef &d );	// P12i rule && ( !( supported & kBurst ) || IsValidBurst( d.burst ))

const char *ModeName( int v );			// + "burst" for 4
constexpr int BulletCount( int mode );		// HUD (§4.8): kSemi 1, kFullAuto 2, kBurst 3, anything else 0
constexpr int LatchAfterAttack( TriggerMode mode, int latch );	// kSemi and kBurst -> 1 (a burst is one pull); kFullAuto -> latch

// Cycle order (A-6): ascending bit order Semi -> Full-Auto -> Burst -> Semi, skipping unsupported modes. A single-mode mask
// returns `current` (the caller treats that as "nothing to switch").
constexpr TriggerMode NextSupported( const ModeDef &d, TriggerMode current );

// The idle rule (§4.4). The first failing condition is reported, in this order.
enum class SwitchBlock : uint8_t { None = 0, Reload, Burst, Deploy, FireHeld, Cycle, Animation, SingleMode };
const char *SwitchBlockName( SwitchBlock b );	// "none","reload","burst","deploy","fire-held","cycle","animation","single-mode"; "" out of range
struct IdleIn
{
	bool inReload;		// m_fInReload
	bool inSpecialReload;	// m_fInSpecialReload != 0 (M3 shell-by-shell phases)
	int burstLeft;		// m_iBurstLeft
	bool playerReady;	// player next attack <= time base (deploy / draw delay, reload, the delay after a holster+deploy)
	bool primaryReady;	// CanAttack( m_flNextPrimaryAttack ): the shot / burst / bolt / pump cycle and the 0.2 s dry-click delay
	bool secondaryReady;	// CanAttack( m_flNextSecondaryAttack ): the AWP zoom toggle delay, the M3 pump and deploy timers
	bool shootAnimOver;	// ShootAnimOver() (P12i): the last shoot animation has played to its last frame
	bool attackHeld;	// IN_ATTACK
	bool attack2Held;	// IN_ATTACK2
};
constexpr SwitchBlock IdleBlock( const IdleIn &in );	// Reload (inReload || inSpecialReload), Burst, Deploy (!playerReady), FireHeld, Cycle (!primary || !secondary), Animation, else None

struct SwitchOut { TriggerMode mode; int latch; bool press; bool switched; SwitchBlock block; };
// bitDown = IN_ALT1 in this command; latch = the networked switch latch. press = bitDown && !latch (a held +alt1 switches once).
// press && IdleBlock != None -> block, mode unchanged; press && NextSupported == current -> SingleMode; press otherwise -> switched.
// latch out = bitDown.
constexpr SwitchOut DecideSwitch( const ModeDef &d, TriggerMode current, bool bitDown, int latch, const IdleIn &in );

// Burst progress, one call per weapon frame while a burst runs.
enum class BurstStep : uint8_t { Wait, Fire, EndEmpty };
constexpr BurstStep NextBurstStep( int burstLeft, bool due, int clip );	// left 0 -> Wait (nothing running); !due -> Wait; clip <= 0 -> EndEmpty; else Fire

// weapon_data_t.m_iWeaponState (delta.lst widened to 6 bits): bits 0-2 mode flag, bit 3 switch latch, bits 4-5 burst rounds left.
constexpr int PackNetState( int mode, int switchLatch, int burstLeft );
constexpr void UnpackNetState( int raw, int &mode, int &switchLatch, int &burstLeft );	// masks each part; never fails
}
```

- `IsSingleKnownMode`, `IsSupported`, `TrySet`, `FromState`, `ShouldFire` keep their P12i definitions; with
  `kKnownModes` = 7 they accept 4 for a Burst-capable mask and keep refusing it elsewhere.
- The header comment "a third mode flag must widen that field there first" is replaced by the packing description.

### 4.2 Base weapon context (`game_shared/weapon_context.{h,cpp}`, changed)

New members and functions of `CBaseWeaponContext`:

```cpp
// P12o burst (A-2). Rounds 2..n run from ItemPostFrame on both sides; the weapon fires each one in FireBurstRound().
int m_iBurstLeft;		// rounds still to fire in the running burst, 0 = none (weapon_data_t.m_iWeaponState bits 4-5)
float m_flBurstNext;		// countdown to the next burst round (weapon time base); -0.001 = none (weapon_data_t.m_flPumpTime)
float m_flBurstSpread;		// the 1st round's spread, quantised to 0.001, reused by every later round (weapon_data_t.m_fNextAimBonus)
int m_fSwitchLatched;		// IN_ALT1 was down in the previous command (weapon_data_t.m_iWeaponState bit 3)
bool BurstRunning() const { return m_iBurstLeft > 0; }
void StartBurst();		// called by a weapon right after the 1st round in kBurst: left = rounds - 1, next = time base + firstGap,
				// spread = tf_accuracy::Quantize( m_flLastShotSpreadForBurst ), m_flNextPrimaryAttack = GetNextPrimaryAttackDelay( cycle )
virtual void FireBurstRound() {}	// a weapon with kBurst fires ONE later round: bullet, shoot animation, fire event; no accuracy update, no kick
float BurstRoundSpread();	// m_flBurstSpread; counts the round for the crosshair (m_uShotCounter++, m_flLastShotSpread, TFAccuracy message on the server)
void EndBurst( const char *reason );	// left = 0, next = -0.001; logs when a burst was running ("holster", "deploy", "empty", "done")
// P12o switch (A-3, A-8)
void TriggerSwitchFrame();	// once per command, BEFORE the player next-attack gate (§4.4)
tf_trigger::IdleIn GetIdleIn();	// fills §4.1 IdleIn from the state above
uint16_t m_usTriggerSwitch;	// events/firemode.sc, precached by the base constructor (every context; the engine dedups)
```

- **`ConsumeShotSpread`** additionally stores the returned spread in a private `m_flPendingBurstSpread` so `StartBurst`
  can reuse it without a second call (the existing behaviour is unchanged).
- **`ItemPostFrame`** (P12i table, new step **1b** after `ItemPostFrameBegin`, before the reload-completion block):
  `switch( NextBurstStep( m_iBurstLeft, tf_reload_gate::Due( m_flBurstNext - timeBase ), m_iClip ))`:
  `Fire` → `FireBurstRound(); --m_iBurstLeft; m_flBurstNext = m_iBurstLeft ? timeBase + burst.laterGap : -0.001f;` log
  `TFBURST round`; when it reaches 0 log `TFBURST done`; `EndEmpty` → `EndBurst( "empty" )` (no dry click, CS
  `weapons.cpp:817-821`). The Fire branch never runs a second round in the same command (at 20 fps the 2nd round slips by
  ≤ one frame, never doubles).
- **Reload gate inputs (P12i §4.5 steps 6-8):** `animOver` passed to `tf_reload_gate::Decide` becomes
  `ShootAnimOver() && !BurstRunning()`, and `AutoReloadDue`'s `animOver` likewise. Each burst round calls `SendShootAnim`,
  which moves the block to the end of that round's animation; the extra `!BurstRunning()` covers a weapon whose shoot
  animation is shorter than a burst (defensive, CS `weapons.cpp:1105`).
- **`Holster()`**: `EndBurst( "holster" )` first (switch, drop, give-replace, death — every path, P12i finding 6).
  **`DefaultDeploy()`**: `EndBurst( "deploy" )`, `m_fSwitchLatched = 0`.
- **Constructor:** `m_iBurstLeft( 0 ), m_flBurstNext( -0.001f ), m_flBurstSpread( 0.0f ), m_fSwitchLatched( 0 )`,
  `m_usTriggerSwitch = m_pLayer->PrecacheEvent( TF_WEAPON_EVENT( "firemode" ))`.
- A weapon whose mask contains `kBurst` must override `FireBurstRound`; the self-test checks every such registry row
  (§8.2 `TestBurstWeapons`).

### 4.3 Burst semantics (A-2) and edge cases

| Situation | Behaviour (both sides) | Log |
|---|---|---|
| Pull in Burst, clip ≥ 3 | round 1 now (normal `PrimaryAttack`), rounds 2 and 3 at `firstGap` and `+laterGap`; each round: one bullet, `SendShootAnim` with a random shoot sequence, the weapon's fire event (sound on `CHAN_WEAPON`, shell, tracer). The trigger latches (`LatchAfterAttack( kBurst )` = 1): holding Fire fires nothing more; release and pull again after `cycle` | `TFBURST start left=2`, `round left=1`, `round left=0`, `done` |
| Fire released mid-burst | the burst finishes (CS) | — |
| Pull again mid-burst | nothing: latched and inside `cycle` | — |
| Clip runs out mid-burst (clip 1 or 2 at the pull) | the burst ends at the empty round, silently (no dry click, no animation); the P12i automatic reload starts after the last fired round's shoot animation when Fire is not held | `TFBURST end reason=empty` |
| Weapon switch, drop (G), `give` swap, death mid-burst | `Holster` → `EndBurst`: the remaining rounds are never fired, also not after redeploying; a reload queue is cancelled as in P12i | `TFBURST end reason=holster` |
| R mid-burst | P12i queues it (`animOver` false); it starts when the last round's animation ends; never during the burst | `TFRELOADQ queued`, later `start` |
| `switch_fire_mode` mid-burst | refused, `SwitchBlock::Burst`, silent | `TFTRIGGER switch-refused reason=burst` |
| Save mid-burst, load | burst not saved: after the load no round follows | — |
| Frame rate | one burst round per command at most; the gap is measured from the previous round's frame (≤ one frame late at any rate) | `TFBURST round … late=` |
| Prediction (cl_lw 1) | each round runs in the command where its timer is due, on the client and the server, with that command's shared seed; every networked part of the burst (`left`, timer, spread) is in `weapon_data_t`, so a re-predicted command reproduces the same round; the client plays the event locally (`ShouldRunFuncs`), the server sends it `NotHost` | `side=client` and `side=server` pairs match |
| cl_lw 0 | only the server runs the burst; the owner gets the server's events (FEV_NOTHOST does not skip a client without local weapons) | server lines only |

### 4.4 The idle rule and `TriggerSwitchFrame` (A-3, A-8)

**Definition.** A weapon is **idle** for a mode switch exactly when `tf_trigger::IdleBlock( GetIdleIn() ) == None`, i.e. all of:

1. no reload: `m_fInReload == 0` and `m_fInSpecialReload == 0` (covers the whole M3 shell-by-shell reload);
2. no burst running: `m_iBurstLeft == 0`;
3. the player's next attack has elapsed: `GetPlayerNextAttackTime() <= GetWeaponTimeBase( false )` (the same test the
   reload completion uses): covers the draw/deploy delay, the reload delay and the moment after a holster (the newly
   deployed weapon sets it); HL has no separate holster phase;
4. neither Fire button is held (`IN_ATTACK`, `IN_ATTACK2`): "firing", including a latched Semi or an empty weapon still held;
5. both weapon attack timers have elapsed: `CanAttack( m_flNextPrimaryAttack ) && CanAttack( m_flNextSecondaryAttack )`
   (the shot cycle, the burst cycle 0.55 s, the AWP bolt 1.45 s, the M3 pump 0.875 s, the dry-click 0.2 s, the AWP zoom
   0.3 s);
6. the shoot animation has finished: `ShootAnimOver()` (P12i timer; FAMAS 1.0 s after the last round).

`m_flTimeWeaponIdle` is deliberately not used (finding 2.4.6). Condition 6 is this design's reading of "while firing"
(the weapon is visibly still recoiling); dropping it is OQ-7.

**Where it runs.** `CBaseWeaponContext::TriggerSwitchFrame()` is called once per command, before the player next-attack
gate, so conditions 1-3 are evaluated (and logged) instead of the press being silently lost:

- server `CBasePlayer::ItemPostFrame` (`player.cpp:3851`): after `ImpulseCommands()`, before `if ( m_flNextAttack > 0.0f )`:
  if `m_pActiveItem` is a `CBasePlayerWeapon` with a context and the HUD weapons are not hidden, call it;
- client `CWeaponPredictingContext` (`weapon_predicting_context.cpp:55`): the same call on `currWeapon` before
  `if (m_playerState.nextAttack <= 0.0f)`.

**Body:** `out = DecideSwitch( TriggerModeDef(), GetTriggerMode(), CheckPlayerButtonFlag( IN_ALT1 ), m_fSwitchLatched, GetIdleIn() )`;
`m_fSwitchLatched = out.latch`; if `out.switched`: `SetTriggerMode( out.mode )` (the P12i setter; it cannot fail because
`NextSupported` only returns supported modes), play the switch event (§4.5), log `TFTRIGGER switch w=<code> from=<m>
to=<m> side=…`; the client additionally updates the HUD state when `ShouldRunFuncs()` (§4.8). If `out.press && !out.switched`:
log `TFTRIGGER switch-refused w=<code> reason=<SwitchBlockName> side=…` at developer 2 — **no sound, no text, no HUD
change** (silent, the default asked for). A switch does not touch the trigger latch, the accuracy state or the reload
queue.

**Agreement.** Both sides evaluate the same pure function on the same networked inputs (reload flags, burst left, the three
timers, `m_flShootAnimEnd`, the buttons of the same usercmd, the switch latch, the mode), so a press is accepted or refused
in the same command on both; a mismatch would show as a `TFANIMSYNC`-free but `TFTRIGGER`-different log pair (E-A10).

### 4.5 Switch sound (A-7)

- **Path:** `sound/weapons/select-fire-mode.wav`, macro `TF_SHARED_WEAPON_SOUND( "select-fire-mode" )` =
  `"weapons/select-fire-mode.wav"` (new in `tf_weapon_assets.h`). Justification: the CLAUDE.md rule
  (`sound/weapons/<code>/<code>.wav`, `<role>_<code>.wav`) is for sounds of one weapon; this sound belongs to the
  firing-mode framework and is shared by every weapon, so it has no `<code>`. Putting it in `sound/weapons/` (not a fake
  `<code>` folder, not `sound/items/`, which HL uses for pick-ups) keeps it with the weapon sounds and uses the human's file
  name. A one-line addition to the CLAUDE.md convention ("a sound shared by every weapon: `sound/weapons/<role>.wav`") is
  proposed in the `hl` PR (OQ-10, CLAUDE.md changes need the human's approval).
- **Import:** a new row in `import-dev-assets.bat` (§7.3) copies the repaired file (§2.2). Never committed.
- **How it plays:** through a new weapon event `events/firemode.sc` (content file like `events/m3.sc`) with flags
  `WeaponEventFlags::NotHost`, played by the base context only when `m_pLayer->ShouldRunFuncs()`: the predicting client
  hears it at once in the command it switches (no RTT delay), the server sends it to every other client (they hear it at
  the player, MP), and a cl_lw 0 owner gets it from the server. Handler `client/events/firemode_event.{h,cpp}`
  (`CFireModeEvent`): `EV_PlaySound( entindex, origin, CHAN_ITEM, "weapons/select-fire-mode.wav", VOL_NORM, ATTN_IDLE, 0,
  PITCH_NORM )`. `CHAN_ITEM` so it never cuts a fire-sound tail on `CHAN_WEAPON`; `ATTN_IDLE` (2.0) so only players close
  by hear it; full volume (the 8-bit source is quiet). `iparam1` = new mode (for the log `TFSOUND firemode mode=<m>`).
- **Precache:** the sound in `W_Precache()` (`server/weapons.cpp`, next to the `UTIL_PrecacheOtherWeapon` list) with
  `PRECACHE_SOUND( TF_SHARED_WEAPON_SOUND( "select-fire-mode" ))`; the event by the base constructor (§4.2). A missing
  dev asset only logs a missing file (P12d criterion 14 precedent).

### 4.6 `switch_fire_mode` and the T bind (A-3)

- **Command** (`client/input.cpp`): `void IN_SwitchFireMode( void ) { in_alt1.state |= IMPULSE_DOWN; }`, registered with
  `ADD_COMMAND( "switch_fire_mode", IN_SwitchFireMode )` next to `+alt1`. One press = `IN_ALT1` in exactly one usercmd
  (finding 2.4.3). `+alt1` keeps working and switches once per hold (the switch latch).
- **Menu files** (fork `game_dir/gfx/shell/`): `kb_def.lst`: `"t" "switch_fire_mode"` replaces `"t" "impulse 201"`, and
  `"j" "impulse 201"` is added (J is free in the list). `kb_act.lst`: `"switch_fire_mode" "Switch fire mode"` after
  `"+reload"` in the Combat section (literal text, as the existing `"drop" "Drop weapon"` row).
- **One-time migration for existing configs** (`client/hud.cpp`, first `CHud::VidInit` after start; `config.cfg` has run
  by then): if `tf_binds_version < 1`: `spray = gEngfuncs.Key_LookupBinding( "impulse 201" )`; `ClientCmd( "bind t
  switch_fire_mode" )`; if `spray` was `"t"` → `ClientCmd( "bind j impulse 201" )`; `ClientCmd( "tf_binds_version 1" )`;
  log `TFBINDS migrated t=switch_fire_mode spray=<j|unchanged>`. The engine writes `config.cfg` on quit, so it persists;
  a player who later rebinds T keeps that choice (the cvar is archived). OQ-6 covers the spray key.

### 4.7 Networking (`server/client.cpp` `GetWeaponData`; `client/weapon_predicting_context.cpp`; `game_dir/delta.lst`)

| `weapon_data_t` field | delta | Value | Server write | Client read / write |
|---|---|---|---|---|
| `m_iWeaponState` | **6 bits** (was 2) | `PackNetState( mode, m_fSwitchLatched, m_iBurstLeft )` | packed | read: `UnpackNetState`, then `ApplyTriggerModeState( mode, mode != 0 )`, latch, burst left; write: packed |
| `m_flPumpTime` | unchanged (22-bit ×1000) | `m_flBurstNext` | `std::max( v, -0.001f )` | read / write |
| `m_fNextAimBonus` | unchanged (22-bit ×1000) | `m_flBurstSpread` (already quantised, + 0.0004 bias as `fuser1`) | biased | read: `tf_accuracy::Quantize`; write |

Timers: `CBasePlayer::UpdateWeaponTimers` and `CWeaponPredictingContext::UpdateWeaponTimers` count `m_flBurstNext` down
with the `-0.001` clamp, exactly as `m_flShootAnimEnd` (P12i §4.8).

**`TFTrigger` user message** (`server/user_messages.cpp`, `REG_USER_MSG( "TFTrigger", 3 )`): byte weapon id, byte mode,
byte supported mask. Sent `MSG_ONE` (reliable) from `CBasePlayer::UpdateClientData` when the pair (active weapon id, its
mode) differs from a new member `int m_iClientTriggerState` (reset to −1 with `m_fInitHUD`, so a join, respawn, level
change or save load resends it). It drives the HUD for cl_lw 0 and corrects the HUD after a server refusal. Not saved.

### 4.8 HUD indicator (A-4)

- **State** (`client/hud_firemode.{h,cpp}`, new): `void HUD_FireModeSet( int weaponId, int mode, int mask )` (message hook
  and the predicted switch); `int HUD_FireModeFor( int weaponId )`: the predicting context's `GetTriggerMode()` when
  `cl_lw` is 1 and a context exists for the id, else the last `TFTrigger` value for the id, else the registry default
  (`tf_weapon_registry::FindById`), else 0 (= no indicator). Message `TFTrigger` hooked in `HUD_FireModeInit()`
  (called from `CHud::Init`).
- **Drawing approach: code-drawn bullets** (no sprite asset, nothing to import or license, scales exactly like the P12k
  code-drawn digits, cross and vest). New in `client/hud_glyph_bake.{h,cpp}`:
  `int BulletCoverage( int px, int py, int w, int h )` and `void BakeBullet( unsigned char *rgba, int w, int h )`: an
  upright cartridge silhouette in a `w × h` cell — ogive tip over the top 38 % (a half-ellipse narrowing to 40 % width),
  a 6 %-high neck gap (coverage 0), the case 100 % width below, a 7 %-high rim groove at 85 % height — anti-aliased with
  6 × 6 supersampling like `VestCoverage`; grey = coverage, alpha 255.
- **Layout** (`client/hud_panels.{h,cpp}`, pure):

  ```cpp
  struct FireModeLayout { Rect strip; Rect cell[3]; int bullets; int bulletW, bulletH, gap; };
  // bullets = tf_trigger::BulletCount( mode ) (0 -> nothing drawn). Against the ammo box A.box (real pixels):
  // bulletH = max( kMinDigit, round( 0.55 * A.digitH )), bulletW = max( 2, round( 0.34 * bulletH )), gap = max( 1, round( 0.5 * bulletW ));
  // a fixed 3-cell strip, right-aligned to A.box.x + A.box.w - A.radius, bottom = A.box.y - RowPad( screenH ); cells filled from the
  // RIGHT, so the right edge never moves with the mode (the P12k no-jitter rule).
  FireModeLayout LayoutFireMode( const Metrics &m, const AmmoLayout &a, int mode );
  int ReservedAboveAmmo( const Metrics &m );	// HUD space: the top of the indicator strip minus RowPad (always reserved, even for 0 bullets)
  ```
  `ReservedAmmoTop` is **unchanged**; `ammohistory.cpp:30` and `ammo.cpp:870` switch to `ReservedAboveAmmo`, so the
  pick-up history and the secondary-ammo row sit above the indicator.
- **Draw** (`client/hud_panels_draw.cpp`): `HUD_DrawFireModeIndicator( const WEAPON *pw, const AmmoLayout &L, int r, int g, int b )`
  called at the end of `HUD_DrawAmmoPanel` (so it appears exactly when the ammo panel does, with the same colour, the
  same fade and the red empty colour); baked once per size into `s_bullet`, drawn `bullets` times with `DrawGlyph`; ends in
  `kRenderNormal` (P12l exit-mode rule). Dev builds: the `JitterGuard` key gains the mode and the three cells. A dev-2 line
  `TFHUD firemode <name> mode=<m> bullets=<n>` when it changes.
- **Which weapons show it:** every weapon whose ammo panel draws, including single-mode weapons (USP, Colt, AWP, M3 show
  1 bullet). OQ-5 offers "only weapons with two or more modes".

## 5. P12o-B — FAMAS G2

### 5.1 Identifiers

| Item | Value | Justification |
|---|---|---|
| Code | **`famas-g2`** | the maker/model with a hyphen, as `hk-usp` and `colt-python`; the registry rule turns it into exactly `weapon_famasg2` (finding 2.4.8); `famas` alone would hide the G2 variant |
| Classname / class | `weapon_famasg2` / `CFamasG2` (server), `CFamasG2WeaponContext` (shared) | the human's entity name |
| Files | `game_shared/weapons/famas_g2.{h,cpp}`, `server/weapons/weapon_famasg2.{h,cpp}`, `client/events/famasg2_fire_event.{h,cpp}`, `content/tactical-force/events/famasg2.sc`, `content/tactical-force/sprites/weapon_famasg2.txt` | the existing per-weapon pattern |
| Weapon id | **17** (`WEAPON_FAMASG2`) | CS 15 is forbidden (HL range); 17 is the lowest free id ≥ 16 and < 32 (5-bit `m_iId`). OQ-4 |
| HUD name | `"FAMAS G2"` | covered by the 5×7 font, 8 chars |
| Slot / position | iSlot **0** (Primary, key 1), iPosition **3** (0 dev primary, 1 AWP, 2 M3) | CS slot 0 |
| Weight | 75 ([RGD]) | `GetNextBestWeapon` order |
| Player animation set | `"mp5"` | CS uses `carbine`, which HL `player.mdl` lacks; `mp5` is HL's rifle set (the M3 used HL's `shotgun`, P12d) |
| Speed penalty | 10 (250 − [RGD] 240) | P11p rule |
| Clip / default give / chamber | 25 / 25 / **no chamber** (`FAMASG2_CHAMBER false`) | CS; reload to 25, never 26 |
| Ammo | new type **`556nato`** id 20, `.556 NATO` display `"5.56 NATO"`, csName `"556Nato"` | no 5.56 type exists today (`tf_ammo.cpp` rows 16-19) |
| MaxCarry / DefaultCarry | **180** / **90** | P12m pattern for three of four types: DefaultCarry = the CS carry limit, MaxCarry = 2 × that (.338 30→60, 12-gauge 32→64, .357 ~30→60); CS 5.56 carry 90. OQ-3 |
| Ammo pick-up | `ammo_556nato`, 30 rounds ([RGD] `AMMO_556NATO_BUY`) | |
| Ejects shells / shell model | true / `models/ammo/556nato/shell_556nato.mdl` (CS `rshell.mdl`) | [CSC] `event_famas.cpp:74` |
| Fire event | `events/famasg2.sc` (`TF_WEAPON_EVENT( "famasg2" )`) | |
| Trigger modes | `{ kSemi | kFullAuto | kBurst, kFullAuto, { 3, 0.05f, 0.10f, 0.55f } }` | A-6; CS default = auto |

Sequence enum (`famas_g2.h`): `FAMASG2_IDLE = 0, FAMASG2_RELOAD, FAMASG2_DRAW, FAMASG2_SHOOT1, FAMASG2_SHOOT2,
FAMASG2_SHOOT3` (= the model and [RGD] `famas_e`). `FAMASG2_SHOOT_ANIM_TIME = tf_shoot_anim::FrameLength( 31, 30.0f )`
(1.0 s), the P12i fallback.

### 5.2 Per-mode behaviour

| | Semi (TF proposal) | Full-Auto (CS auto) | Burst (CS burst) |
|---|---|---|---|
| Per pull / hold | one round per pull (latched) | rounds every 0.0825 s while held | 3 rounds at 0, 0.05, 0.15 s, latched |
| Cycle | **0.0825 s** | 0.0825 s | 0.55 s from round 1 |
| Spread | the CS **burst** formula (no +0.01): `FireMode::Primary` tiers | CS auto (+0.01): `FireMode::Secondary` tiers | round 1 `Primary`; rounds 2-3 reuse round 1's spread (`BurstRoundSpread`) |
| Accuracy update | every round (+1 shot) | every round | round 1 only (a burst counts as one shot, CS) |
| Kick | CS KickBack every round | CS KickBack every round | round 1 only |
| Damage per bullet | 30 (`BULLET_PLAYER_556NATO`) | 30 | **34** every burst round (`BULLET_PLAYER_556NATO_BURST`), OQ-2 |
| HUD bullets | 1 | 2 | 3 |

**Semi justification.** The rifle's mechanism does not change between modes, so the cycle stays CS's 0.0825 s and the
player's clicking rate is the only limit (any longer value would be an invented number). Semi gets the tighter CS
burst cone (no +0.01) because it is the aimed-fire mode — the same reason CS gives burst the tighter cone — but, unlike a
burst, every Semi round adds a shot and a kick, so rapid Semi clicking degrades like Full-Auto and three Semi clicks
(three accuracy steps, three kicks, ≥ 0.165 s) are less effective than one burst (one step, one kick, 0.15 s). Semi
therefore beats Full-Auto taps by 0.01 spread and loses to Burst on sustained damage: a clear role for each mode.

**Cycle order and default.** T cycles Semi → Full-Auto → Burst → Semi (ascending bit order; the HUD shows 1 → 2 → 3).
The FAMAS is born in **Full-Auto** (CS), so the first T gives Burst (the CS right-click toggle), the second Semi.

**Persistence (P12i A3 rules, unchanged):** the mode belongs to the weapon instance: it survives holster/deploy (weapon
switch), drop and pick-up (same entity, also by another player), the MP death drop (the box holds the same entity) and
SP save/load (the P12i save field). A new entity (`give`, armoury, spawn loadout, map weapon, respawn) starts in
Full-Auto. In MP the server is authoritative; the client learns the mode through `weapon_data_t` and `TFTrigger`.

### 5.3 Weapon context (`game_shared/weapons/famas_g2.{h,cpp}`)

```cpp
#define WEAPON_FAMASG2		17
#define FAMASG2_CODE		"famas-g2"
#define FAMASG2_CLASSNAME	weapon_famasg2
#define FAMASG2_MAX_CLIP	25	// [RGD] weapontype.h:201
#define FAMASG2_DEFAULT_GIVE	25	// [RGD] weapontype.h:171
#define FAMASG2_DEFAULT_CARRY	90	// P12m pattern (OQ-3)
#define FAMASG2_AMMO		"556nato"
#define FAMASG2_WEIGHT		75	// [RGD] weapontype.h:232
#define FAMASG2_CYCLE_TIME	0.0825f	// [RGD] wpn_famas.cpp:97-105 (Full-Auto and Semi)
#define FAMASG2_BURST_DEF	tf_trigger::BurstDef{ 3, 0.05f, 0.10f, 0.55f }	// [RGD] wpn_famas.cpp:117, :213; weapons.cpp:815
#define FAMASG2_RELOAD_TIME	3.3f	// [RGD] weapons.h:2083 (the model's reload_empty is 3.23 s)
#define FAMASG2_DEPLOY_DELAY	0.75f	// [RGD] weapons.cpp:1509 (CS DefaultDeploy), the draw animation is 1.0 s
#define FAMASG2_DRY_DELAY	0.2f	// [RGD] wpn_famas.cpp:137
#define FAMASG2_DISTANCE	8192.0f
#define FAMASG2_SPEED_PENALTY	10.0f	// 250 - [RGD] weapons.h:2082 FAMAS_MAX_SPEED 240
#define FAMASG2_CHAMBER		false
#define FAMASG2_EJECTS_SHELLS	true
#define FAMASG2_TRIGGER_MODES	tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto | tf_trigger::kBurst, tf_trigger::kFullAuto, FAMASG2_BURST_DEF }
static_assert( tf_trigger::IsValidDef( FAMASG2_TRIGGER_MODES ), "P12o: the FAMAS mode table is valid" );
#define FAMASG2_SHOOT_ANIM_TIME	tf_shoot_anim::FrameLength( 31, 30.0f )

namespace famasg2 { constexpr tf_recoil::CsKickParams kKickMove, kKickAir, kKickDuck, kKickStand; }	// §2.3 values

class CFamasG2WeaponContext : public CBaseWeaponContext
{
public:
	CFamasG2WeaponContext( std::unique_ptr<IWeaponLayer> &&layer );
	int iItemSlot() override { return 1; }	// server item-list index = HUD slot + 1 (as the AWP and the M3)
	int GetItemInfo( ItemInfo *p ) const override;	// iSlot 0, iPosition 3, iFlags 0, iMaxAmmo1 from tf_ammo
	bool Deploy() override;			// DefaultDeploy( v_, p_, FAMASG2_DRAW, "mp5" ), next attack +0.75 s, idle +1.5 s
	void PrimaryAttack() override;		// §5.2; dry click as the AWP (one per press, latched, +0.2 s)
	void SecondaryAttack() override {}	// none: mode switching is switch_fire_mode (A-3)
	void FireBurstRound() override;		// one round: BurstRoundSpread(), --m_iClip, SendShootAnim( random 3..5 ), FireBullets( 1, …, BULLET_PLAYER_556NATO_BURST ), fire event
	void Reload() override;			// DefaultReload( 25, FAMASG2_RELOAD, 3.3 ); CS: accuracy reset
	void WeaponIdle() override;		// idle anim, +20 s ([RGD] :246)
	float FallbackShootAnimLength( int iAnim ) const override;	// SHOOT1..3 -> FAMASG2_SHOOT_ANIM_TIME
	const char *EmptySound() const override;	// TF_WEAPON_SOUND( FAMASG2_CODE, "dryfire" )
	float GetSpeedPenalty() const override { return FAMASG2_SPEED_PENALTY; }
	int m_iKickDirection;			// CS m_iDirection, networked in weapon_data_t.iuser3 (0/1)
	uint16_t m_usFireFamasG2;
};
template<> struct CBaseWeaponContext::AssignedWeaponID<CFamasG2WeaponContext> { static constexpr int32_t value = WEAPON_FAMASG2; };
```

`PrimaryAttack` (round 1 / every Semi and Full-Auto round): clip 0 → dry click; else
`spread = ConsumeShotSpread( tf_accuracy::ModeForTrigger( *AccuracyProfile(), GetTriggerMode()))`; `--m_iClip`;
`SendShootAnim( FAMASG2_SHOOT1 + GetRandomInt( seed, 0, 2 ))`; server: `PLAYER_ATTACK1`, `EF_MUZZLEFLASH`,
`NORMAL_GUN_VOLUME`, `BRIGHT_GUN_FLASH`; `FireBullets( 1, src, aim, 8192, spread, mode == kBurst ? BULLET_PLAYER_556NATO_BURST :
BULLET_PLAYER_556NATO, seed )`; `NoteShotResult`; `m_flNextPrimaryAttack = m_flNextSecondaryAttack =
GetNextPrimaryAttackDelay( FAMASG2_CYCLE_TIME )`; fire event (`iparam1` = anim); CS kick (§5.5); idle +1.1 s; in Burst
`StartBurst()` last (it sets the 0.55 s cycle). Underwater: the FAMAS fires like every TF weapon (no TF weapon
implements `NOFIREUNDERWATER`; CS refuses, R-B4).

### 5.4 Accuracy (`game_shared/weapons/tf_accuracy.{h,cpp}`)

New archetype **`ProfileKind::Rifle`** (the CS rifle formula), appended as the last `Profile` member so every existing
initializer stays valid:

```cpp
struct RifleParams
{
	Tier offsetPrimary, offsetSecondary;	// spread = offset + scale * acc; scale = Profile::primary / ::secondary
	float accRest;		// acc with no counted shots (CS deploy value 0.2)
	float accBase, accDivisor, accMax;	// acc(k) = min( accBase + k^exponent / accDivisor, accMax ) for k >= 1
	int exponent;		// 3 for the CS rifles
};
// Profile gains:  RifleParams rifle;  (after `settle`)
FireMode ModeForTrigger( const Profile &p, int triggerMode );	// Rifle: kFullAuto -> Secondary, else Primary; other kinds: Primary
```

`NextAccuracy` (Rifle) = `k <= 0 ? accRest : min( accBase + k³ / accDivisor, accMax )` with `k = EffectiveShots`
(P10a decay fields: `decayDelay` 0.4, `decayStep` 0.0225, `shotsCap` 15). `NextSpread` (Rifle) =
`BlendTier( offset ) + BlendTier( scale ) × NextAccuracy`. `ConsumeShot` (Rifle) = the Shots rule (k + 1, age 0).
`ResetState` (Rifle): shots 0, age cap (deploy and reload both rest: TF uses one rested value 0.2 where CS uses 0.2 after
deploy and 0 after reload, R-B2).

FAMAS profile `kFamasG2` (`csName "FAMAS"`): scale tiers (air, move, duck, stand) = (0.3, 0.07, 0.02, 0.02) for both
modes; offsets Primary (0.030, 0.030, 0, 0), Secondary (0.040, 0.040, 0.010, 0.010); `accRest 0.2, accBase 0.3,
accDivisor 215, accMax 1.0, exponent 3`. CS uses a hard 140 u/s threshold between "stand" and "moving"; TF keeps P10a's
linear `SpeedBlend` (1 → 250 u/s) like every TF weapon (the crosshair grows smoothly). Registry row
`{ WEAPON_FAMASG2, &kFamasG2 }`.

**Crosshair (P10b/P12l):** `LocalAccuracySample` gains `int triggerMode` (filled from the context); `LocalNextSpread`
uses `tf_accuracy::ModeForTrigger( profile, triggerMode )` when the profile is Rifle, else today's `tf_scope::AccuracyMode`
(unchanged for the four weapons). Burst rounds 2-3 do not change the accuracy state, so the crosshair size does not grow
during a burst, but each round counts as a shot for `DetectShot` (`BurstRoundSpread` increments `m_uShotCounter`; the
server's `TFAccuracy` message carries `lastShotSpread > 0`), so the P12l shot response happens three times. A mode switch
changes the crosshair size immediately (Full-Auto adds 0.01).

### 5.5 Kick (`game_shared/weapons/tf_recoil.{h,cpp}`)

```cpp
struct CsKickParams { float upBase, latBase, upMod, latMod, upMax, latMax; int dirChange; };
// CS KickBack ([RGD] weapons.cpp KickBack): shots = the counted shots INCLUDING this one. Pure; unitRandom from the shot's seed.
void CsKickBack( const CsKickParams &p, int shots, float unitRandomFlip, float &punchX, float &punchY, int &direction );
```

`shots == 1` → front = upBase, side = latBase; else front = shots × upMod + upBase, side = shots × latMod + latBase;
`punchX -= front`, clamped at `−upMax`; `punchY ±= side` by `direction`, clamped at `±latMax`; flip `direction` when
`unitRandomFlip * ( dirChange + 1 ) < 1` (CS `RANDOM_LONG( 0, dirChange ) == 0`). The tier is chosen as CS does
(moving if `speed2D > 0`, else air, else ducking, else standing). The seed is `tf_recoil::KickSeed( seed )` (the AWP
precedent), so both sides agree; `direction` is networked in `iuser3`.

### 5.6 Bullets (`game_shared/item_info.h`, `tf_ballistics.cpp`)

`BULLET_PLAYER_556NATO` and `BULLET_PLAYER_556NATO_BURST` appended to `Bullet`. Rows:
`{ BULLET_PLAYER_556NATO, 30, 0.96f, 8192.0f, "FAMAS 5.56" }`, `{ BULLET_PLAYER_556NATO_BURST, 34, 0.96f, 8192.0f, "FAMAS 5.56 burst" }`
(CsPower falloff; [RGD] citations in the comment; penetration 2 is not modelled, as for every TF bullet). Body damage:
30 at 0 u, 28 at 500, 27 at 1000, 25 at 2000, 23 at 3000 (truncated; burst 34 / 32 / 31 / 28 / 26); head ×4.

### 5.7 Ammo (`tf_ammo.cpp`, `server/entities/ammo_556nato.cpp`)

Row `{ 20, "556nato", "5.56 NATO", 180, "ammo_556nato", 30, TF_AMMO_MODEL( "556nato" ), "items/9mmclip1.wav",
TF_AMMO_SPRITE( "556nato" ), "556Nato" }` (comment: [RGD] `weapontype.h:253`, `:310`; P12m pattern, OQ-3).
`CAmmo556Nato` copies `ammo_338mag.cpp`. `tf_carry::DefaultCarryFor( WEAPON_FAMASG2 )` = 90.

### 5.8 Armoury (A-5) (`game_shared/weapons/tf_armoury.cpp`, `server/entities/armoury_entity.cpp`)

- New **last** row `{ 20, "weapon_famasg2", TF_WEAPON_MODEL( FAMASG2_CODE, "w" ), "FAMAS" }` (item 20 = [RGD]
  `ARMOURY_FAMAS`, `weapons.h:101`; appended so `At( 0..3 )` keep their indices). The header comment's item list and
  `armoury_entity.cpp:3` gain "20 -> weapon_famasg2".
- It shows `models/weapons/famas-g2/w_famas-g2.mdl`; quantity 1 (P12m, the `count` key ignored); a take is P12m's
  new-weapon rule: primary slot free → the FAMAS with 25 loaded + DefaultCarry 90 capped at MaxCarry 180
  (`take-weapon`); FAMAS already held → 90 reserve capped (`take-ammo`); reserve at 180 → `refuse-at-cap`; another
  primary held → `refuse-slot-full`; never an auto-switch (P12m). The FAMAS is born in Full-Auto.
- **No `weapon_famas` alias** anywhere (no `LINK_ENTITY_TO_CLASS`, no `give` alias, no FGD row): CS maps never place
  `weapon_*` entities (finding 2.4.9), no TF weapon has a CS alias, and `give famas-g2` / `give weapon_famasg2` resolve
  through the registry. Retail CS 1.6 maps cannot contain item 20 (a ReGameDLL extension, §2.3), so this maps only maps
  made for ReGameDLL (and TF's own test map). OQ-8 if the human wants an alias. No FGD change (the FGD has no
  `armoury_entity`; P12e did not add one).
- **Test map** (committed, our own content): `content/tactical-force-src/maps/tf_armourytest.map`, generated by a new
  `scripts/maps/gen_armourytest_map.py` that reuses `scripts/maps/mapgen.py` exactly as `gen_lighttest_map.py` does (the
  developer reads both first): one lit room with generated textures, 1 `info_player_start`, 2 `info_player_deathmatch`,
  and five `armoury_entity` (items 20, 20, 10, 11, 25), built with `scripts\build-maps.bat tf_armourytest`. No
  third-party content. If the generator cannot place point entities, the developer stops and reports (fallback:
  `tf_dev_armoury 20` only).

### 5.9 Client event (`client/events/famasg2_fire_event.{h,cpp}`)

As `CHKUSPFireEvent`: local → `EV_WeaponAnimation( iparam1, 2 )`; shell `TF_AMMO_SHELL( "556nato" )`, `TE_BOUNCE_SHELL`,
origin offsets tuned to attachment 1 (a bullpup ejects near the cheek: start with `forward × 4, right × 6, up × −8` and
adjust from the E-B6 screenshot); `GameEventUtils::FireBullet( …, 1 )` (P11e tracer from the `p_` muzzle for others);
`EV_PlaySound( …, CHAN_WEAPON, TF_WEAPON_FIRE_SOUND( FAMASG2_CODE ), VOL_NORM, ATTN_NORM, 0, 94 + rand( 0, 15 ))`. Each
burst round is its own event, so each plays animation and sound; a new round on `CHAN_WEAPON` restarts the sound (three
distinct onsets, as CS). Registered in `game_event_manager.cpp`.

### 5.10 Server entity and prediction wiring

`server/weapons/weapon_famasg2.{h,cpp}` copy the M3 pattern (`Spawn`: classname, `SET_MODEL( w_ )`, `FallInit`;
`Precache`: v/p/w models, `TF_AMMO_SHELL( "556nato" )`, fire and dryfire sounds, the three baked sounds under their
original paths). `server/weapons.cpp` `W_Precache`: `UTIL_PrecacheOtherWeapon( "weapon_famasg2" )` and
`UTIL_PrecacheOther( "ammo_556nato" )` as the other types. `client/weapon_predicting_context.cpp`: factory case,
`iuser3` read/write for `WEAPON_FAMASG2` (else-if chain beside the M3). `server/client.cpp` `GetWeaponData`: the same
`iuser3`. Registry row `{ FAMASG2_CODE, "weapon_famasg2", WEAPON_FAMASG2, "FAMAS G2", FAMASG2_TRIGGER_MODES }`.

## 6. Contract summary

| Unit | Contract |
|---|---|
| `tf_trigger` | `kBurst`, `kKnownModes = 7`, `BurstDef`, `ModeDef::burst`, `IsValidBurst`, `BulletCount`, `NextSupported`, `SwitchBlock`, `SwitchBlockName`, `IdleIn`, `IdleBlock`, `SwitchOut`, `DecideSwitch`, `BurstStep`, `NextBurstStep`, `PackNetState`, `UnpackNetState`; `ModeName( 4 ) = "burst"`; `LatchAfterAttack( kBurst ) = 1` |
| `CBaseWeaponContext` | `m_iBurstLeft`, `m_flBurstNext`, `m_flBurstSpread`, `m_fSwitchLatched`, `m_usTriggerSwitch`, `BurstRunning`, `StartBurst`, virtual `FireBurstRound`, `BurstRoundSpread`, `EndBurst`, `TriggerSwitchFrame`, `GetIdleIn`; `ItemPostFrame` step 1b; reload gate `animOver && !BurstRunning()`; `Holster`/`DefaultDeploy` end the burst |
| Assets | `TF_SHARED_WEAPON_SOUND( role )`; `sound/weapons/select-fire-mode.wav`; `events/firemode.sc`, `events/famasg2.sc` |
| Client | `switch_fire_mode`; `tf_binds_version`; `HUD_FireModeSet/For/Init`; `hud_bake::BulletCoverage/BakeBullet`; `hud_panels::FireModeLayout`, `LayoutFireMode`, `ReservedAboveAmmo`; `HUD_DrawFireModeIndicator`; `CFireModeEvent`, `CFamasG2FireEvent`; `LocalAccuracySample::triggerMode` |
| Network | `m_iWeaponState` 6 bits packed; `m_flPumpTime` = burst timer; `m_fNextAimBonus` = burst spread; `iuser3` = FAMAS kick direction; `TFTrigger` (id, mode, mask) |
| `tf_accuracy` | `ProfileKind::Rifle`, `RifleParams`, `Profile::rifle`, `ModeForTrigger`, `kFamasG2` |
| `tf_recoil` | `CsKickParams`, `CsKickBack` |
| Data rows | `tf_ammo` 556nato (id 20, 180, 30); `tf_ballistics` two 5.56 rows; `tf_carry` FAMAS 90; registry `famas-g2` (id 17); `tf_armoury` item 20 |
| Invariants | the current mode is always one supported flag; a burst never exceeds `rounds` rounds and never survives a holster; no reload starts while a burst runs; a switch happens only when `IdleBlock == None`, identically on both sides; the indicator shows `BulletCount( mode )` bullets and never moves its right edge |

## 7. Files to create / change

### 7.1 P12o-A (fork `redplane/PrimeXT`, `tf/p12o-a-fire-mode-framework` from `tf-base-36`, tag `tf-base-37`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_trigger_mode.h` | §4.1 |
| `game_shared/weapons/tf_weapon_assets.h` | `TF_SHARED_WEAPON_SOUND` |
| `game_shared/weapon_context.{h,cpp}` | §4.2-§4.5 |
| `server/player.{h,cpp}` | `ItemPostFrame` hook (§4.4), `UpdateWeaponTimers` (burst timer), `m_iClientTriggerState` + `TFTrigger` send in `UpdateClientData` (§4.7) |
| `server/client.cpp` | `GetWeaponData` packing (§4.7) |
| `server/user_messages.{h,cpp}` | `gmsgTFTrigger` |
| `server/weapons.cpp` | precache the switch sound |
| `client/input.cpp` | `switch_fire_mode` |
| `client/hud.cpp` | `tf_binds_version`, the one-time migration (§4.6), `HUD_FireModeInit()` |
| `client/hud_firemode.{h,cpp}` | new (§4.8) |
| `client/hud_panels.{h,cpp}`, `client/hud_glyph_bake.{h,cpp}`, `client/hud_panels_draw.cpp` | §4.8 |
| `client/ammohistory.cpp:30`, `client/ammo.cpp:870` | `ReservedAboveAmmo` |
| `client/weapon_predicting_context.{h,cpp}` | packed state, timer, spread, `TriggerSwitchFrame` call |
| `client/events/firemode_event.{h,cpp}`, `client/events/game_event_manager.{h,cpp}` | switch-sound event (events/ is globbed) |
| `client/CMakeLists.txt` | add `hud_firemode.cpp` to the explicit list (the selftest files are already listed) |
| `game_dir/delta.lst:279` | `m_iWeaponState` 2 → 6 bits |
| `game_dir/gfx/shell/kb_def.lst`, `kb_act.lst` | §4.6 |
| `client/tf_trigger_selftest.cpp`, `client/hud_panels_selftest.cpp` | §8.1 rows 1-3 (after confirmation), §8.2 |
| `TACTICAL_FORCE.md` | "Firing modes" section: Burst, `switch_fire_mode` (T), the idle rule, the switch sound, the indicator |

`hl`, `features/p12o-a-fire-mode-framework`: gitlink → `tf-base-37`; `content/tactical-force/events/firemode.sc`;
`scripts/import-dev-assets.bat` (§7.3, switch-sound row); `README.md` (controls: T = switch fire mode, J = spray; the
indicator); `CLAUDE.md` one line on shared weapon sounds (only if OQ-10 is approved); this folder's
`implementation-plan.md` and `evidence/`.

### 7.2 P12o-B (fork, `tf/p12o-b-famas-g2` from `tf-base-37`, tag `tf-base-38`)

| Path | Change |
|---|---|
| `game_shared/weapons/famas_g2.{h,cpp}` | new (§5.3) |
| `game_shared/weapons/tf_accuracy.{h,cpp}` | §5.4 |
| `game_shared/weapons/tf_recoil.{h,cpp}` | §5.5 |
| `game_shared/item_info.h`, `game_shared/weapons/tf_ballistics.cpp` | §5.6 |
| `game_shared/weapons/tf_ammo.cpp`, `tf_carry.cpp`, `tf_weapon_registry.cpp`, `tf_armoury.{h,cpp}` | rows (§5.7, §5.8, §5.10) |
| `server/weapons/weapon_famasg2.{h,cpp}`, `server/entities/ammo_556nato.cpp` | new (globbed) |
| `server/entities/armoury_entity.cpp`, `server/weapons.cpp`, `server/client.cpp` | §5.8, §5.10 |
| `client/events/famasg2_fire_event.{h,cpp}`, `client/events/game_event_manager.{h,cpp}` | §5.9 |
| `client/weapon_predicting_context.{h,cpp}` | factory, `iuser3`, `LocalAccuracySample::triggerMode` |
| `client/tf_weapons_selftest.cpp`, `client/tf_accuracy_selftest.cpp`, `client/tf_trigger_selftest.cpp`, `client/crosshair_selftest.cpp` | §8.1 rows 4-9, §8.2 |
| `TACTICAL_FORCE.md` | FAMAS G2 section; armoury item 20; 5.56 NATO |

`hl`, `features/p12o-b-famas-g2`: gitlink → `tf-base-38`; `content/tactical-force/events/famasg2.sc`;
`content/tactical-force/sprites/weapon_famasg2.txt` (weapon `weapons/famas-g2/select_famas-g2 0 90 170 45`, weapon_s
`weapons/famas-g2/select-active_famas-g2 0 90 170 45`, ammo `ammo/556nato/hud_556nato 0 96 24 24`, crosshair/autoaim as
`weapon_awp.txt`; the developer checks the ammo crop visually as P11o did, which moved the .338 crop to `24 97 24 23`);
`content/tactical-force-src/maps/tf_armourytest.map`, `scripts/maps/gen_armourytest_map.py`; `scripts/import-dev-assets.bat`
(FAMAS block); `README.md` (FAMAS paragraph, modes, armoury item 20); this folder's evidence.

### 7.3 `scripts/import-dev-assets.bat`

New env vars `TF_FIREMODE_SOUND_DIR`, `TF_FAMAS_ADDON_DIR` (§3a) in the header comment. Total 67 → **82** files (1 switch sound + 14 FAMAS).

| Source (read only) | Destination under `dist\x64\tactical-force\` | SHA-256 |
|---|---|---|
| P12o-A: `%TF_FIREMODE_SOUND_DIR%\Hecate_boltup.wav` | `sound\weapons\select-fire-mode.wav` (**repaired**: bytes 54-57 = 6554 LE) | source `757f3fb1…6d17a74`; output pinned by the developer after the first run |
| `%TF_FAMAS_ADDON_DIR%\v_famas.mdl` / `p_famas.mdl` / `w_famas.mdl` | `models\weapons\famas-g2\{v,p,w}_famas-g2.mdl` | §2.1 |
| `…\sound\famas-1.wav` | `sound\weapons\famas-g2\famas-g2.wav` | §2.1 |
| `…\sound\famas_magout.wav`, `famas_magin.wav`, `famas_boltpull.wav` | `sound\weapons\famas_magout.wav`, `famas_magin.wav`, `famas_boltpull.wav` (baked paths, original names) | §2.1 |
| `%CS%\sound\weapons\dryfire_rifle.wav` | `sound\weapons\famas-g2\dryfire_famas-g2.wav` | `c80e1ae2…a636b60ed6` |
| `%CS%\sprites\640hud17.spr` / `640hud18.spr` | `sprites\weapons\famas-g2\select_famas-g2.spr` / `select-active_famas-g2.spr` | `02e09b29…60aaa` / `d6cad193…260e60ee` |
| `%CS%\sprites\640hud7.spr` | `sprites\ammo\556nato\hud_556nato.spr` | `41236e63…7998916` |
| `%CS%\models\rshell.mdl` | `models\ammo\556nato\shell_556nato.mdl` | `6775dfe6…ed2e61` |
| `%CSV%\w_9mmarclip.mdl` / `w_9mmarclipt.mdl` | `models\ammo\556nato\w_556nato.mdl` / `w_556natoT.mdl` | `85fb3214…f7ddf7d2` / `9781029e…aef44016` |

(Full hashes in §2.1 / §2.2 and the P11o/P12d tables; the developer copies them in full.) The FAMAS block (14 files) is
all-or-nothing with `:check` first, as the M3. The repair is a `:repair` subroutine: hash-check the source, then
`powershell -NoProfile -Command` with the source and destination passed as **environment variables** (read the bytes,
write the 4-byte length, write the copy), then hash-check the output; nothing is run from the source folder. Rule kept:
no two rows share a destination.

## 8. Tests to define

There is no automated suite beyond the `TF_DEV_TESTS` self-test commands; tests are those suites plus logged smoke runs
(`evidence/`; `developer 2`; full screenshots in the git-ignored `.tools/p12o/`, committed crops ≤ 150 KB; every
screenshot is looked at and described in the evidence README, otherwise recorded as NOT verified).

### 8.1 Existing tests that must change — **BLOCKED, awaiting human confirmation**

| # | Subtask | File:line (at `tf-base-36`) | Today | Change | Why |
|---|---|---|---|---|---|
| 1 | A | `tf_trigger_selftest.cpp:143` `TestModeFlags` | `kKnownModes == 3` | add `kBurst == 4`, disjoint, `kKnownModes == 7` | Burst is a known mode |
| 2 | A | `tf_trigger_selftest.cpp:144-145, 150-152` | `!IsSingleKnownMode( 4 )`; `unknownBit = { 4, kSemi }`, `mixedUnknown = { 5, kSemi }` invalid | `IsSingleKnownMode( 4 )` true, `( 8 )` false; `unknownBit = { 8, kSemi }`, `mixedUnknown = { 9, kSemi }`; `{ 4, kSemi }` stays invalid with the message "default outside the mask" | 4 is now a known bit, so the two cases no longer test "unknown bits" (they stay invalid only because of the new burst rule) |
| 3 | A | `tf_trigger_selftest.cpp:146-147` | ModeName 0-3 | add `ModeName( 4 ) == "burst"`, `ModeName( 8 ) == "invalid"` | additive, but inside an existing check |
| 4 | B | `tf_trigger_selftest.cpp:158-166` `TestModeTable` | `Count() == 4`; `semiOk` over **every** row | `Count() == 5`; `semiOk` over the rows of the four Semi weapons by id; the FAMAS row checked separately (§8.2) | a five-row registry with a three-mode row |
| 5 | B | `tf_accuracy_selftest.cpp:120-124` `TestGetProfile` | ids other than 16/18/21/26 have no profile | add `WEAPON_FAMASG2` (17) to the exceptions and the message | the FAMAS profile |
| 6 | B | `tf_weapons_selftest.cpp:492` | `tf_ammo::Count() == 4` | `== 5` | 5.56 NATO |
| 7 | B | `tf_weapons_selftest.cpp:1107` `TestArmoury` | `Count() == 4 && At( 3 ).item == 29` | `Count() == 5 && At( 3 ).item == 29 && At( 4 ).item == 20` | item 20 appended |
| 8 | B | `tf_weapons_selftest.cpp:724-738` (world-model guard) | four branches, else fail ("a new weapon must be added here") | add the `FAMASG2_CODE` branch | the guard's own instruction (P11o/P12d precedent) |
| 9 | B | `tf_weapons_selftest.cpp` `TestDefaultCarry` table-integrity loop | already loops over every registry row | no edit expected; listed in case the developer finds an explicit four-weapon list | — |

No other existing assertion changes: searched every `client/*selftest*.cpp` for `kKnownModes`, `IsSingleKnownMode`,
`Count() ==`, `GetProfile( i )`, `ReservedAmmoTop`, `m_iWeaponState`, `tf_armoury::At`. `ReservedAmmoTop` is unchanged on
purpose (§4.8). If the developer finds any other needed change, the work stops and goes back to the human.

### 8.2 New self-test cases

**P12o-A, `client/tf_trigger_selftest.cpp`** (new functions; the test context `CTriggerTestContext` gains a variant with
`{ 7, kFullAuto, { 3, 0.05f, 0.10f, 0.55f } }` that overrides `FireBurstRound` to count rounds and decrement the clip):

| Function | Cases |
|---|---|
| `TestBurstDef` | `IsValidBurst`: {3, .05, .10, .55} T; rounds 0, 1, 4 F; gap 0 or negative F; cycle 0.1 < 0.15 F; `IsValidDef( { 7, kFullAuto, burst } )` T; `{ 7, kFullAuto, {} }` F (burst in mask without a def); `{ 3, kSemi, {} }` T (no burst: def ignored); `BulletCount` 0,1,2,4,3,8 → 0,1,2,3,0,0; `LatchAfterAttack( kBurst, 0 ) == 1` |
| `TestCycleOrder` | `NextSupported` for mask 7: Semi→FA→Burst→Semi; mask 5: Semi→Burst→Semi; mask 6: FA→Burst→FA; mask 1, 2, 4: returns current; an unsupported `current` (defensive) → the lowest supported flag; a 3-press walk from the FAMAS default FA → Burst → Semi → FA |
| `TestPackState` | round trip for every mode 0-7 × latch 0-1 × left 0-3; packed value < 64 (fits 6 bits); `Unpack` of 0 → mode 0 (the "not sent" case still applies defaults) |
| `TestIdleRule` | `IdleBlock` for the all-ready input → None; each condition alone false/true → exactly its reason (Reload via `inReload`, Reload via `inSpecialReload`, Burst, Deploy, FireHeld via attack, FireHeld via attack2, Cycle via primary, Cycle via secondary, Animation); two failing → the first in order; `SwitchBlockName` for all and "" for 99 |
| `TestDecideSwitch` | idle + press → switched, next mode, latch 1; held next command (latch 1, bit down) → no press; release → latch 0; press with each block → mode unchanged, `block` = reason, `press` true, `switched` false; single-mode mask + press → SingleMode; no bit → nothing |
| `TestBurstSimulation` | 100 fps frame loop of step 1b + `ShouldFire` + timers on the test context, clip 25: pull (one frame) → rounds at t = 0, 0.05, 0.15 (±1 frame), then nothing while Fire stays held 2 s; release, pull at 0.30 → nothing (cycle 0.55), pull at 0.56 → next burst; clip 2 → 2 rounds then `EndEmpty`, no dry click counted; clip 1 → 1 round; holster (`Holster`) at 0.07 → round 3 never fires, also after `DefaultDeploy`; R held at 0.02 → `Decide` never starts a reload before the last round's animation end; 20 fps and 300 fps → 3 rounds each, never 2 in one frame; a re-run of the same command sequence from a packed/unpacked state copy (prediction) yields the same rounds |
| `TestSwitchOnContexts` | on a USP context: idle press → SingleMode, mode Semi; on the 3-mode test context: each blocked state set up for real (reload running, M3-style `m_fInSpecialReload = 1`, burst running, player next attack 0.5 s, Fire held, primary timer 0.05, secondary timer 0.2, shoot anim 0.4 s left) → refused with the matching reason and mode unchanged; all clear → switched FA→Burst, then Burst→Semi, then Semi→FA (every transition) |

**P12o-A, `client/hud_panels_selftest.cpp`** — `TestFireModeLayout`: for 1280×720, 1920×1080, 2560×1440 and hudScale 1/2:
`bullets` 1/2/3 for Semi/FA/Burst and 0 for mode 0 and 3; the strip's right edge identical for all modes (no jitter);
cells inside the strip, no overlap, bottom = box.y − RowPad; `bulletH ≥ kMinDigit`; `ReservedAboveAmmo < ReservedAmmoTop`
and `PickupHistoryBase( …, ReservedAboveAmmo …)` above the strip top; `BulletCoverage`: ink in the case centre, zero in
the neck gap row, symmetric left/right, `BakeBullet` alpha 255 everywhere; the live check (in a map) that the ammo draw
leaves `kRenderNormal` with the indicator drawn.

**P12o-B, `client/tf_weapons_selftest.cpp` `TestFamasG2`** — constants (`WEAPON_FAMASG2 == 17`, clip 25, give 25,
carry 90, weight 75, cycle 0.0825, reload 3.3, speed penalty 10, chamber false, ejects true, enum 0..5 order); registry row
(code, classname, id, hudName, modes = 7, default FA, burst {3, .05, .10, .55}); `Resolve( "famas-g2" )`,
`Resolve( "weapon_famasg2" )` → the row, `Resolve( "famas" )`, `Resolve( "weapon_famas" )` → nullptr (no alias);
`tf_ammo::ByName( "556nato" )` id 20, carry 180, pickup 30, class `ammo_556nato`; `DefaultCarryFor` 90 ≤ 180;
`ForNewWeapon( 25, 90, 0, 180 )` → {25, 90}, at 150 → {25, 30}; bullets: `DamageAtDistance` 556nato 0/500/1000/2000/3000
→ 30/28/27/25/23, burst row 34 at 0 and 32 at 500; armoury `Find( 20 )` → `weapon_famasg2`, w_ model path, `At( 4 )`; `Decide` for item
20 free slot → TakeWeapon, held → TakeAmmo, at cap → RefuseAtCap, other primary → RefuseSlotFull.

**P12o-B, `client/tf_accuracy_selftest.cpp` `TestRifleKind`** — `NextAccuracy` k = 0 → 0.2, 1 → 0.30465, 2 → 0.33721,
5 → 0.88140, 6 → 1.0 (cap); standing Primary spread at k = 0 → 0.004, Secondary → 0.014; air Primary k = 1 → 0.030 +
0.3 × 0.30465; `ModeForTrigger`: FA → Secondary, Semi/Burst → Primary, a non-Rifle profile → Primary; decay: 10 shots, age
0.4 + 3 × 0.0225 → k = 7; `ConsumeShot` increments to the cap 15; existing kinds unchanged (spot values of the USP, AWP and
M3 rows re-asserted).

**P12o-B, `TestCsKickBack`** (in `tf_accuracy_selftest.cpp` next to the P12g kick tests) — shots 1 → front = upBase;
shots 4 stand → 4 × 0.25 + 0.625; clamp at `−upMax`, `±latMax`; direction flips exactly when `unitRandom × 9 < 1`
(dirChange 8); identical results for identical inputs (prediction).

**P12o-B, `client/crosshair_selftest.cpp`** — a FAMAS sample in FA vs Semi at rest: FA radius larger (0.014 vs 0.004);
three `shotCounter` increments within 0.15 s with unchanged accuracy → three `DetectShot` hits.

**P12o-B, `client/tf_trigger_selftest.cpp`** — the FAMAS context: `TestBurstWeapons` (every registry row whose mask has
`kBurst` overrides `FireBurstRound`: a constructed context fires one round with clip − 1); default FA; `SetTriggerMode`
of each of 1, 2, 4 accepted; `FallbackShootAnimLength` of 3..5 = 1.0; the installed `v_famas-g2.mdl` shoot sequences
within 1 ms of the fallback (P12i `TestShootAnimLength` pattern; missing model = FAIL "run scripts\import-dev-assets.bat").

### 8.3 Smoke runs and evidence

Set-up as P12i §8.3 (dev build, `developer 2`, `sv_cheats 1`, `host_framerate 0.01`, timed cfg files with `wait`
aliases). Map `fy_dust_c11` unless stated.

**P12o-A** (evidence before the FAMAS exists: the USP/Colt/AWP/M3 are single-mode, so burst and switching run through
`TestBurstSimulation`/`TestSwitchOnContexts`; the in-game runs show the command, the refusals, the bind, the sound path
and the indicator):

| ID | Run | Pass condition |
|---|---|---|
| E-A1 | clean x64 release and dev builds; every suite (`tf_trigger_selftest`, `tf_weapons_selftest`, `tf_accuracy_selftest`, `tf_scope_selftest`, `tf_crosshair_selftest`, `tf_hud_selftest`, `tf_minimap_selftest`) | 0 failed; summary lines in `E-A1-selftests.txt` |
| E-A2 | fresh copy of the dev install's `config.cfg` with `bind "t" "impulse 201"`; start, load the map, quit; restart | `TFBINDS migrated t=switch_fire_mode spray=j`; `config.cfg` now has `bind "t" "switch_fire_mode"`, `bind "j" "impulse 201"`, `tf_binds_version "1"`; second start: no `TFBINDS` line; rebinding T to something else survives a restart |
| E-A3 | menu Options → Controls → "Use defaults" | T shows "Switch fire mode", J shows spray |
| E-A4 | USP, idle, press T | `TFTRIGGER switch-refused w=hk-usp reason=single-mode`; no sound; indicator 1 bullet unchanged |
| E-A5 | USP: press T during the draw, during a reload, with Fire held, 0.1 s after a shot | `reason=deploy`, `reload`, `fire-held`, `cycle` or `animation` respectively; silent |
| E-A6 | indicator screenshots (1280×720, 1920×1080, 2560×1440): USP, AWP, M3, Colt; a pick-up during the run | one bullet above the ammo panel's right end, same colour and fade; red when empty; the pick-up history above the indicator, never over it; no `TFHUD` jitter count |
| E-A7 | `play weapons/select-fire-mode.wav` | audible 0.3 s click; console has no `truncated` line for the file (`developer 2`); the import log shows the repair and both hashes |
| E-A8 | release build `scripts\smoke-map.bat fy_dust_c11 60 --no-world-lights`; listen server with client B | no `Host_Error`; B joins and plays (delta.lst change accepted by both) |

**P12o-B:**

| ID | Run | Pass condition |
|---|---|---|
| E-B1 | `scripts\import-dev-assets.bat` | `82 of 82 files copied`; a renamed source file → FAMAS block skipped, no FAMAS file installed |
| E-B2 | `give famas-g2`; HUD | ammo `25 / 90`, indicator 2 bullets (FA), HUD name `FAMAS G2`, select icons in slot 1 position 3 |
| E-B3 | every transition: from FA press T 3 times idle (screenshots after each) | FA→Burst→Semi→FA; `TFTRIGGER switch` lines both sides; indicator 2→3→1→2; the switch sound heard each time (`TFSOUND firemode`) |
| E-B4 | each mode, Fire held 1 s, then 10 clicks | FA: ~12 shots ≥ 0.0825 apart; Semi: 1 shot for the hold, one per click; Burst: 3 rounds at 0/0.05/0.15 ±0.01 for the hold, one burst per click ≥ 0.55 apart; every round has a `TFANIM shoot` and a `TFSOUND` line (3 animations, 3 sounds per burst) |
| E-B5 | burst edge cases: clip 2 then pull; pull then key 2 at +0.07; pull then `kill` at +0.07; pull then G at +0.07; pull then R at +0.02; T at +0.02 | 2 rounds + `TFBURST end reason=empty`, no dry click; `reason=holster` and no 3rd round (also after switching back); same for death and drop; `TFRELOADQ queued` then reload only after the last round's animation; `switch-refused reason=burst` |
| E-B6 | screenshots: first frame of a shot (muzzle flash at the barrel tip = attachment 0), a shell leaving the ejection port (attachment 1), the third-person `p_` tracer from client B's view | as described; the shell offsets adjusted until the shell starts at the port |
| E-B7 | spread: `tf_spread_log 1`, 5 standing shots FA then 5 Semi then 1 burst | `TFSPREAD` values match §5.4 (FA first 0.014, Semi 0.004; burst rounds 2-3 equal to round 1) |
| E-B8 | crosshair (P10b/P12l): FA hold, Burst pull | the crosshair grows under FA; during a burst it does not grow but shows three shot responses; Semi vs FA rest size differs |
| E-B9 | damage: bot-less check with `tf_spread_log` hit lines on a second player in MP at ~500 u | 28 body (FA/Semi), 32 (Burst) at 500 u |
| E-B10 | persistence: set Burst, switch to the USP and back; G and pick up; SP `save`/`load`; MP: player A sets Semi, drops, B picks up | Burst kept; Burst kept; Burst kept after load; B's indicator shows 1 bullet and B fires Semi; a `give famas-g2` and a new armoury FAMAS start in FA |
| E-B11 | armoury on `tf_armourytest` (built by `scripts\build-maps.bat tf_armourytest`) SP: spawn log; walk over item 20 with the primary slot free; over the second item 20; reserve at 180 | `TF armoury: kept 5 of 5 …`; `take-weapon` 25 / 90, model hidden, no auto-switch (P12m) while holding the USP; second: `take-ammo` 90 → 180; then `refuse-at-cap`, the armoury stays; the AWP item 10 with the FAMAS held → `refuse-slot-full` |
| E-B12 | the same on fy_dust_c11 with `tf_dev_armoury 20` | as E-B11 (fallback) |
| E-B13 | listen server `scripts\run.bat x64 +map tf_armourytest +maxplayers 4`, client B (`cl_lw 1`): B takes the FAMAS armoury, switches modes, fires FA/Semi/Burst, edge cases E-B5 (switch, death) | B's `side=client` and host `side=server p=2` lines: same `TFTRIGGER`, `TFBURST`, `TFRELOADQ` sequence per action; zero `TFANIMSYNC`; host hears B's switch sound and three burst sounds; B's indicator follows; no `Host_Error` |
| E-B14 | B with `cl_lw 0`: switch and one burst | server lines only; B's indicator updates from `TFTrigger`; B hears its own switch sound and burst sounds (server events) |
| E-B15 | release build SP run and `smoke-map.bat tf_armourytest 60` | no `Host_Error` |

## 9. Done when

Each subtask: clean x64 release and dev builds; every self-test suite passes with only the confirmed §8.1 changes; its
evidence runs logged (screenshots looked at); no `Host_Error`; `TACTICAL_FORCE.md` and `README.md` updated; fork PR merged
and tagged (`tf-base-37`, then `tf-base-38`); the `hl` PR bumping the gitlink merged; nothing third-party committed.
Conventions followed: the fork's style (tabs, `constexpr` data rows instead of `if` chains on ids, pure
`game_shared/weapons/tf_*` decisions shared by both DLLs and covered by the client self-test, `TF<TAG>` developer-2 logs),
the CLAUDE.md asset, branch, tag and PR rules. No guidelines are installed.

## 10. Fork tag order

`tf-base-36` (P12m) → **P12o-A `tf-base-37`** → **P12o-B `tf-base-38`**. Files shared between A and B:
`weapon_context.{h,cpp}`, `weapon_predicting_context.cpp`, `server/client.cpp`, `tf_trigger_selftest.cpp`; B branches
only after A is merged and re-reads them at `tf-base-37`.

**Parallel task P12n** (`p12n-m3-crosshair-expand`, designed 2026-11-29, fork working tree already modified) also plans
`tf-base-37` and edits `client/crosshair_math.{h,cpp}`, `client/hud_crosshair.cpp`, `game_shared/weapons/m3.h` and
`tf_accuracy.cpp`. If P12n merges first, P12o-A branches from its tag and becomes **`tf-base-38`**, P12o-B **`tf-base-39`**;
the developer re-reads those files (and §5.4's crosshair wiring) at that tag. P12o-A does not touch P12n's files; P12o-B
touches `tf_accuracy.cpp` and the crosshair sample path, so it must follow P12n.

## 11. Risks

- **R-A1 — One-command pulse.** `switch_fire_mode` lives for one usercmd; if a usercmd is lost and its backup copies too
  (heavy loss), the press is lost (the player presses again). Same exposure as every HL button tap.
- **R-A2 — Spray moves to J.** Players used to T for the spray must use J (OQ-6). A player who had bound J to something
  else and T to spray gets J overwritten once.
- **R-A3 — Condition 6 delays switching.** With the shoot-animation condition the FAMAS can switch 1.0 s after its last
  round (1.15 s after a burst pull). Drop it with OQ-7 if that feels slow.
- **R-A4 — delta.lst change.** Server and client must ship the same `delta.lst` (they do: same install, `build-game.bat`
  copies it). A mixed old/new pair would desync the packed field.
- **R-A5 — Repaired third-party WAV.** The import changes 4 bytes of the source; a different download with the same name
  fails the source hash and is skipped.
- **R-B1 — Burst damage 34 on all rounds** differs from CS's 34/30/30 quirk (OQ-2).
- **R-B2 — One rested accuracy (0.2)** after deploy and reload; CS uses 0 after a reload (a perfect first shot).
- **R-B3 — Speed blend instead of CS's 140 u/s threshold**, as every TF weapon (P10a).
- **R-B4 — Fires underwater** (CS refuses): no TF weapon implements the underwater rule; a later task can add it to all.
- **R-B5 — Penetration 2 not modelled**, as for every TF bullet.
- **R-B6 — Shell origin** is fixed offsets tuned by eye (the TF event pattern); the attachment check is visual.
- **R-B7 — Item 20 is a ReGameDLL extension**: retail CS 1.6 maps never contain it; only ReGameDLL-era maps and our test map do.

## 12. Open questions for the human (each has a recommended default the design already uses)

- **OQ-1 — Confirm the existing self-test changes in §8.1** (rows 1-8). The blocking item.
- **OQ-2 — Burst damage:** recommended **34 for every burst round** (the requirement: "each bullet does CS FAMAS damage";
  three identical rounds). Alternative: CS exactly, 34 / 30 / 30 (the 30 comes from CS's FireRemaining using the auto
  damage). Full-Auto and Semi: 30.
- **OQ-3 — 5.56 NATO carry:** recommended **MaxCarry 180, DefaultCarry 90** (P12m pattern). Alternative: CS 90 / 90 or
  90 / 50.
- **OQ-4 — Weapon id 17** (lowest free; CS 15 is in the HL range TF never reuses). Any free id 19-29 works the same.
- **OQ-5 — Indicator on single-mode weapons:** recommended **shown** (USP/Colt/AWP/M3 show 1 bullet, so the player always
  sees the mode). Alternative: only weapons with two or more modes.
- **OQ-6 — Spray key:** recommended **J** (free in the default list) and a one-time migration of existing configs.
  Alternatives: leave spray unbound, or another key.
- **OQ-7 — "Idle" includes the shoot animation:** recommended **yes** (§4.4 condition 6). Alternative: only the attack
  timers, so the FAMAS can switch 0.0825 s after a shot (0.55 s after a burst pull).
- **OQ-8 — `weapon_famas` alias:** recommended **none** (no TF weapon has a CS alias; CS maps reach weapons through
  armoury item 20). Alternative: link `weapon_famas` to `CFamasG2` and add `famas` as a `give` alias.
- **OQ-9 — The truncated switch sound:** recommended **repair at import** (data length 6631 → 6554, nothing else
  changed). Alternative: another sound.
- **OQ-10 — CLAUDE.md line** for shared weapon sounds (`sound/weapons/<role>.wav`): recommended yes, added in the P12o-A
  `hl` PR.
- **OQ-11 — Semi values:** recommended cycle 0.0825 s and the CS burst cone (§5.2). Alternative: the USP's 0.15 s cycle.
- **OQ-12 — Switch sound attenuation:** recommended `ATTN_IDLE` (heard only nearby) on `CHAN_ITEM`, full volume.
  Alternative: `ATTN_NORM`, or local-only (others never hear it).
