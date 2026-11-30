# P13r — Remove the player flashlight: architecture design

- **Task:** P13r (`plans/2026-11-30_2026-12-04/p13r-remove-flashlight/`). Given directly by the human (relayed by the coordinator,
  2026-11-30). No product-owner pass; `description.txt` is a DRAFT.
- **Feature ID:** none yet (suggested F13.13).
- **Depends on:** P11b (flashlight without the suit), P12a (HUD colour). **Order (human, 2026-11-30):** P13p (`tf-base-66`) -> P13q
  (`tf-base-67`) -> **P13r** (`tf-base-68`; `tf-base-69` if P13t, the first-person muzzle flash, is approved to go first). Fork branch `tf/p13r-remove-flashlight` from the latest `tf-base-N`; hl branch `features/p13r-remove-flashlight`.
  P13r touches `server/player.cpp`, `server/client.cpp` and `client/render/gl_scene.cpp`, which P13o / P13p / P13q also touch; it
  lands last and rebases on them. The edits are small and in different functions. P13q (approved) needs nothing from P13r: until P13r
  lands, a hidden player's flashlight is simply not drawn for that viewer.
- **Status:** **DRAFT, awaiting the human's approval** of the defaults below. No existing test references the flashlight; none changes.
- **Author:** architect agent, 2026-11-30. No production code. Sources: fork `game/primext` at `tf-base-64`, hl `content/tactical-force`,
  engine (read only).

## 0. Open questions for the human (each has a default; the design uses the default)

| # | Question | Default |
|---|---|---|
| Q1 | Delete `content/tactical-force/gfx/flashlight.dds` (Git LFS, a copy of PrimeXT's `spotlight4.dds`, P8) and its paragraph in `licenses/NOTICE.txt`? Only the removed client flashlight loads it. | **Yes, delete both** (a file removal inside the repo, not a repo or branch deletion). |
| Q2 | An existing `config.cfg` still has `bind "f" "impulse 100"`. | **Leave it**: the key then does nothing (the server ignores impulse 100). P13r changes only the default layout (`kb_def.lst`) and the Controls list (`kb_act.lst`); it never edits a user's config. |
| Q3 | Keep the shared `HIDEHUD_FLASHLIGHT` bit (`game_shared/cdll_dll.h`)? | **Keep the define**, commented "unused since P13r": it is a bit of the `HideWeapon` mask; removing it gains nothing and could renumber nothing. |
| Q4 | Mask `EF_DIMLIGHT` out of every player's networked state as a safety net (a map `trigger` or a future code path could still set it)? | **Yes**: one line in `AddToFullPack` for players. The engine's own flashlight code then also never fires for a player, without touching the engine. |

## 1. Goal

Nobody can turn on a player flashlight in Tactical Force; every game-code part of the feature is removed, and the engine is untouched.

## 2. Findings: where the flashlight is wired (fork `tf-base-64` and hl)

| Area | Place | What |
|---|---|---|
| Toggle | `server/player.cpp:3604` `ImpulseCommands` `case 100` | `FlashlightIsOn` ? `FlashlightTurnOff` : `FlashlightTurnOn`. After removal impulse 100 falls to `default` -> `CheatImpulseCommands( 100 )`, which has no case 100: **ignored**, nothing printed. |
| On / off | `player.cpp:3489-3524` `FlashlightIsOn/TurnOn/TurnOff` | `EF_DIMLIGHT` on `pev->effects`, `items/flashlight1.wav`, `gmsgFlashlight` (on/off + battery). Gated by `g_pGameRules->FAllowFlashlight()`. |
| Battery | `player.cpp:4206-4232` (`UpdateClientData`) | drain / recharge, `gmsgFlashBattery` |
| HUD hide bit | `player.cpp:1707-1710` (`PreThink`) | `HIDEHUD_FLASHLIGHT` from `FAllowFlashlight` |
| Init / restore | `player.cpp:2749-2750` (`Spawn`), `:2875` (`Precache` / level change), `:3162-3163` (`Restore`) | `m_iFlashBattery = 99`, `m_flFlashLightTime` |
| Save fields | `player.cpp:88-89` | `DEFINE_FIELD( m_flFlashLightTime, FIELD_TIME )`, `DEFINE_FIELD( m_iFlashBattery, FIELD_INTEGER )` |
| Members, sounds | `server/player.h:52-53, 125-126, 260-262` | `SOUND_FLASHLIGHT_ON/OFF`, the two members, the three methods |
| Precache | `server/client.cpp:904-905` (`ClientPrecache`) | both sounds |
| Effects cleared | `server/client.cpp:138` | comment only ("clear any effects (flashlight, dlight)"); stays |
| Cvar | `server/game.cpp:44, 753`, `server/game.h:35` | `mp_flashlight` (default 0) |
| Game rules | `server/gamerules/gamerules.h:69` (pure virtual), `:180` (`CHalfLifeRules`, TRUE), `:267` + `multiplay_gamerules.cpp:989` (`mp_flashlight`) | `FAllowFlashlight` |
| User messages | `server/user_messages.cpp:11-12, 73-74`, `.h:7-8` | `Flashlight` (2 bytes), `FlashBat` (1 byte) |
| HUD | `client/hud_flashlight.cpp` (143 lines), `client/hud.h:360-368, 610` (`CHudFlashlight`, `m_Flash`), `client/hud.cpp:48, 231`, `client/CMakeLists.txt:22` | the icon, beam and battery bar (`flash_empty/full/beam` sprites) |
| Client light | `client/render/gl_scene.cpp:380-438` `R_SetupPlayerFlashlight`, called at `:541` for any entity with `EF_DIMLIGHT` | the projected spot light |
| Shadow pass | `client/render/gl_cull.cpp:48-53` | skip the local player in the flashlight's shadow pass (`FLASHLIGHT_KEY`) |
| Texture | `client/render/gl_export.cpp:993-996`, `gl_local.h:73` (`FLASHLIGHT_KEY`), `:509` (`flashlightTexture`) | loads `gfx/flashlight` |
| Key layout | `game_dir/gfx/shell/kb_act.lst:36` (`"impulse 100" "#Valve_Flashlight"`), `kb_def.lst:33` (`"f" "impulse 100"`) | Controls menu row, default F bind (copied to the install by `scripts\build-game.bat`) |
| Create Server menu | hl `content/tactical-force/settings.scr:71-76` | `mp_flashlight` BOOL option |
| Asset | hl `content/tactical-force/gfx/flashlight.dds` + `licenses/NOTICE.txt` ("Assets derived from PrimeXT") | Q1 |
| Docs | hl `README.md:68`, fork `TACTICAL_FORCE.md:84` | "the HUD and flashlight need no suit" / "flashlight work from the first frame" |
| Not found | any TF options menu, `client/ui`, `hud_panels*` (P12f), self-tests, data files | no flashlight reference |
| Engine (untouched) | `engine/client/cl_tent.c:2709-2740` | its `EF_DIMLIGHT` / `EF_BRIGHTLIGHT` dlights; never reached because nothing sets `EF_DIMLIGHT` on a player and Q4 masks it |
| Shared define (stays) | `common/const.h:116` `EF_DIMLIGHT` | engine ABI |

**Saves.** The save format stores fields by name; `CRestore` fills the fields of the class's own table and skips names it no longer has,
so removing the two `DEFINE_FIELD`s is safe for old saves (the developer confirms by loading one, 7.2). An old save can hold
`EF_DIMLIGHT` in the player's `pev->effects`: `CBasePlayer::Restore` clears it (replacing the `m_flFlashLightTime` fix-up at `:3162`).

**Clients that still send impulse 100** (old config, console, a script): ignored by the server, as above. A client built before P13r
connecting to a P13r server would simply never receive the two user messages; mixed builds are not supported anyway.

## 3. Database / API / environment

None. No user message is added; two are removed (`Flashlight`, `FlashBat`). The `mp_flashlight` server cvar is removed. No `delta.lst`
change.

## 4. Design (deletions; nothing new except one mask line and one restore line)

Server:
- `player.cpp`: delete `case 100`, the three methods, the battery block in `UpdateClientData`, the `HIDEHUD_FLASHLIGHT` block in
  `PreThink`, the init lines in `Spawn` / `Precache`, the two `DEFINE_FIELD`s; in `Restore` replace the flashlight fix-up with
  `ClearBits( pev->effects, EF_DIMLIGHT ); // P13r: no player flashlight (an older save may hold it)`.
- `player.h`: delete the sound defines, members and methods.
- `client.cpp`: delete the two `PRECACHE_SOUND`s; in `AddToFullPack`, players only: `state->effects &= ~EF_DIMLIGHT; // P13r` (Q4).
- `game.cpp` / `game.h`: delete `mp_flashlight`.
- `gamerules.h`, `multiplay_gamerules.cpp`: delete `FAllowFlashlight` (pure virtual and both overrides).
- `user_messages.cpp` / `.h`: delete the two messages.

Client:
- Delete `client/hud_flashlight.cpp`; remove it from `client/CMakeLists.txt`; delete `CHudFlashlight` and `m_Flash` from `hud.h` and the
  `Init` / `VidInit` calls in `hud.cpp`.
- `gl_scene.cpp`: delete `R_SetupPlayerFlashlight` and its call in `R_AddEntity`. `gl_cull.cpp`: delete the flashlight shadow-pass
  skip. `gl_local.h` / `gl_export.cpp`: delete `FLASHLIGHT_KEY`, `flashlightTexture` and its load.
- `game_shared/cdll_dll.h`: keep `HIDEHUD_FLASHLIGHT`, add "unused since P13r" (Q3).

Data and docs:
- Fork `game_dir/gfx/shell/kb_act.lst`: delete the `impulse 100` row; `kb_def.lst`: delete the `"f"` bind.
- hl `content/tactical-force/settings.scr`: delete the `mp_flashlight` block. Delete `gfx/flashlight.dds` and its NOTICE paragraph (Q1).
- hl `README.md:68`: "the HUD needs no suit"; fork `TACTICAL_FORCE.md:84`: drop "and flashlight"; add a short "No flashlight (P13r)"
  section: impulse 100 ignored, no `mp_flashlight`, the `EF_DIMLIGHT` mask, the engine left as is.
- `CLAUDE.md` and the agent wiring blocks: no change (no convention).

## 5. Contract

No new interfaces. Removed: `CBasePlayer::FlashlightIsOn/TurnOn/TurnOff`, `m_flFlashLightTime`, `m_iFlashBattery`,
`CGameRules::FAllowFlashlight`, `gmsgFlashlight`, `gmsgFlashBattery`, `cvar_t flashlight`, `CHudFlashlight`, `R_SetupPlayerFlashlight`,
`FLASHLIGHT_KEY`, `ref_globals_t::flashlightTexture`.

## 6. Files to create / change

Fork: `server/player.cpp`, `server/player.h`, `server/client.cpp`, `server/game.cpp`, `server/game.h`, `server/gamerules/gamerules.h`,
`server/gamerules/multiplay_gamerules.cpp`, `server/user_messages.cpp`, `server/user_messages.h`, `client/hud_flashlight.cpp` (deleted),
`client/CMakeLists.txt`, `client/hud.h`, `client/hud.cpp`, `client/render/gl_scene.cpp`, `client/render/gl_cull.cpp`,
`client/render/gl_local.h`, `client/render/gl_export.cpp`, `game_shared/cdll_dll.h` (comment), `game_dir/gfx/shell/kb_act.lst`,
`game_dir/gfx/shell/kb_def.lst`, `TACTICAL_FORCE.md`.
hl: `content/tactical-force/settings.scr`, `content/tactical-force/gfx/flashlight.dds` (deleted), `content/tactical-force/licenses/NOTICE.txt`,
`README.md`, the gitlink, `plans/.../p13r-remove-flashlight/` (implementation plan, evidence).

## 7. Tests

### 7.1 Build-time checks

- Clean x64 build (`scripts\build-game.bat`); every existing self-test still passes (none references the flashlight).
- A grep gate recorded in the evidence: no `Flashlight`, `FlashBat`, `FAllowFlashlight`, `mp_flashlight`, `flashlightTexture`,
  `FLASHLIGHT_KEY` or `impulse 100` left in `game/primext/{server,client,game_shared,game_dir/gfx/shell}` or `content/tactical-force`
  (except the P13r comments and `HIDEHUD_FLASHLIGHT`); `EF_DIMLIGHT` only in `common/const.h`, the `Restore` clear and the
  `AddToFullPack` mask.

### 7.2 In-game checks (logged, `-dev 2`)

1. Single-player: press F and type `impulse 100`: no light, no sound, no HUD icon, no console line; screenshot of the HUD (no flashlight
   icon).
2. A single-player save made **before** P13r with the flashlight on: loads with no light, no error.
3. Listen server + second client: both press F; neither sees a light from himself or the other; `mp_flashlight 1` prints the engine's
   unknown-command line.
4. Menus: Controls has no Flashlight row; Create Server has no Flashlight option; a fresh config has F unbound.
5. `tf_test_dynlight` (P13q, dev build): the dynamic light still lights the scene.
6. No `Host_Error`, no "unknown user message" or "svc_bad" in either log.

### 7.3 Existing tests that must change

None.

## 8. Risks

| Risk | Mitigation |
|---|---|
| A save from before P13r fails to load | name-based restore skips the removed fields; 7.2 item 2 |
| An old `config.cfg` F bind | harmless (Q2) |
| P13q relied on the flashlight | it does not: its flashlight proxy was dropped (P13q 4.8); after P13r its 7.2 "before P13r" flashlight check no longer applies |
| Merge conflicts with P13o / P13p / P13q | small deletions in separate functions; P13r lands after P13q and rebases on it (the P13q `AddToFullPack` hook and the P13r `EF_DIMLIGHT` mask are separate lines) |

## 9. Done when

The build and self-tests pass; the grep gate and the 7.2 runs are logged with screenshots; the docs are updated; no engine or `delta.lst`
change; fork PR merged and tagged `tf-base-N+1`, hl PR bumps the gitlink with the content and doc changes.
