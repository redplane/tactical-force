# P15ag: Flashbang grenade (`weapon_flashbang`): white flash + afterimage + tinnitus, 5 s effect property, 8 m, about 15 damage, any wall blocks the flash (damage and ears by thickness), glass ignored, facing away -5 %: architecture design

- **Task:** P15ag (`plans/2026-12-07_2026-12-11/p15ag-flashbang-grenade/`). Feature ID: none yet. `description.txt` was written by the architect from the
  human's request (no product-owner breakdown existed) and is flagged for the product-owner.
- **Depends on:** P15ac (player grenades: `tf_grenade`, `CGrenadeWeaponContext`, `CPlayerGrenade`; fork tags 152-156), P15af (6-animation grenade set,
  per-type `throwRange` / `runThrowRange`, `PinReturning`; tags 159-160), P15r (the `target_view` tilt), P15ae (`weapon_meter`, used in the evidence).
- **Branches:** fork `redplane/PrimeXT` `tf/p15ag-flashbang` from the **latest `tf-base-N` tag when the work starts (160 today)**, own worktree and own dist
  (never the user's `dist\x64`); PR into the fork's `master`, tag `tf-base-N+1`; hl `features/p15ag-flashbang` bumps the gitlink and carries the content,
  script, map and doc changes (section 6). **No engine change.** One new user message (`TFFlash`), no delta change.
- **Status: BLOCKED: awaiting the human's answers to section 0 (Q-F1 to Q-F5, Q-F7 to Q-F16) and confirmation of the existing-test changes of section 5.3.** The proposed
  default of each question is what this design is written against; a different answer changes only the rows named in the question.
- **Human decision 2026-12-07 (relayed by the coordinator), the wall rule for the eye:** any non-glass wall between the blast and the player's eye **blocks the
  screen effect completely** (no white flash, no afterimage, whatever the thickness). **Damage and the ear effect (tinnitus + muffle) still go through walls**,
  reduced by range and by the wall thickness ("because of the noise"). This replaces the earlier "20 % of the afterimage per 0.1 m" rule and answers Q-F6.
- **Author:** architect agent, 2026-12-07. No production code.

## 0. Questions for the human

Values the human did not give. Each row has a proposed default; "tune" means the value is a header constant tuned by eye / ear on screenshots.

| # | Question | Proposed default | Alternatives |
|---|---|---|---|
| **Q-F1** | **Grenade slot, max carry** | **Grenade slot 2** (HUD key 4, position `( 2 - 1 ) * 4` = 4; the M61 keeps slot 1, slot 3 stays free for a smoke), **max carry 2** (as CS and the M61). | Slot 3; max carry 1. |
| **Q-F2** | **Fuse** (from the release) | **1.5 s** (the CS flashbang and a real M84 are 1.0-2.3 s; a flashbang that rolls 4 s gives the target time to turn away). | 4 s as the M61; 2 s. |
| **Q-F3** | **Throw range** | **12 m standing / 15 m at a full forward run**, the M61 values (`FLASHBANG_THROW_RANGE_M`, `FLASHBANG_RUN_THROW_RANGE_M`). | Further (a flashbang is lighter: e.g. 15 / 18 m). |
| **Q-F4** | **Weight** | **0.24 kg** (a real M84, 236 g): speed penalty from `tf_speed::PenaltyFromWeight`, as every weapon. | 0.45 kg as the M61. |
| **Q-F5** | **Damage / ear wall curve: continuous or per whole 0.1 m step?** ("for each 0.1 m ... an additional 10 %"; the afterimage is no longer a curve: any wall blocks it, human 2026-12-07) | **Continuous and additive, clamped at 0:** damage and tinnitus x `max( 0, 1 - 0.10 x t / 0.1 m )` (t = the summed non-glass wall thickness on the path), applied **after** (multiplied with) the range falloff. A typical 8 u (0.20 m) wall: x 0.80; 16 u (0.41 m): x 0.59; a 1.0 m wall: 0. | (b) Whole steps: `floor( t / 0.1 m )` steps (a 5 cm plank reduces nothing; 8 u = 2 steps: x 0.8). (c) Compounding: `0.9 ^ ( t / 0.1 m )` (never reaches 0). |
| **Q-F6** | ~~Walls and the tinnitus~~ **Answered [human] 2026-12-07:** walls reduce the tinnitus and the muffle (the noise goes through). | **Rate taken by the design: the damage rate, 10 % per 0.1 m** (same function as the damage, so one curve answer in Q-F5 covers both), times the range falloff; **no facing reduction** (ears do not face). The human may name another rate; it is one constant (`FLASHBANG_WALL_EAR_PER_01M`). | - |
| **Q-F7** | **What "opposite direction" means, and is 5 % enough?** | **The flash point is behind the view plane:** `dot( view forward, unit( flash - eye )) < 0` (more than 90 degrees off the view direction) -> afterimage x 0.95. A step, no blend. Flagged: 5 % is small (CS:GO cuts a behind-the-head flash to a fraction); the value is `FLASHBANG_FACING_AWAY_FACTOR 0.95`, one constant to change. | (b) A cone: only beyond 120 degrees. (c) A larger cut (e.g. 50-70 %), or a blend by angle. |
| **Q-F8** | **How the strength maps to the screen effect** | **The strength scales the time; the start is always white.** With strength s in (0, 1] and the effect time T (5 s): the afterimage lasts `T x s`; it starts fully white for any s >= 0.02 (CS:GO-like: even a weak flash whites out briefly), then the white fades and the frozen frame shows through and fades to 0 at `T x s` (curve in D7). s < 0.02 (under 0.1 s): no effect. So "reduced by 5 %" (facing away) = 5 % shorter. Full strength = exactly T. | (b) The strength scales the time **and** the peak opacity (a weak flash is never fully white). (c) Only the opacity (every flash lasts T). |
| **Q-F9** | **The effect-time property: where?** | **A per-type header constant** `FLASHBANG_EFFECT_TIME 5.0f` (s), carried in the type's `tf_grenade::Def` row (`effectTime`), as every other grenade value; tested `> 0`. | (b) Also a real-game server cvar `tf_flashbang_time` (default 5, clamped 0.5-15) that overrides it for a server admin. |
| **Q-F10** | **Muffled world sound: how, how long** | The engine's DSP "underwater" room preset (`FLASHBANG_MUFFLE_ROOMTYPE`, tuned by ear among 14 / 15 / 16), sent by the **server** as the player's room type while it lasts (the env_sound room type is restored by itself at the end); **while the tinnitus lasts, if its strength is >= 0.25** (`FLASHBANG_MUFFLE_MIN_STRENGTH`); a weaker tinnitus only rings. The stock engine has no per-sound low-pass: this is the closest muffle without an engine change. | (b) No muffle, the ringing only. (c) Lower the world volume instead (a client cvar change: rejected by the design, it can stick after a crash). |
| **Q-F11** | **Thrower and team mates** | **Everyone in range is affected the same:** the thrower and team mates too (as CS), in SP and MP. The damage follows the existing friendly-fire rule (`g_pGameRules->FPlayerCanTakeDamage`), exactly like the M61. | Thrower immune; team mates only flashed, never damaged. |
| **Q-F12** | **NPCs and bots** | **Damage only in this task:** human NPCs, zombies and bots take the damage (the same rule as players; the NPC corpse rule holds through `DMG_NEVERGIB`). **No blindness for NPCs and bots in this task**; if wanted, a follow-up task (P15ah) gives them a "blinded until" timer (no sight of enemies for `T x s`). Bots are multiplayer only (P15ac; SyPB / TF bots never throw grenades yet). | (b) Blind NPCs and bots in this task (larger: AI perception in `server/monsters.cpp` and `server/bot/tf_bot_perception.cpp`). |
| **Q-F13** | **The HUD during the flash** | **The HUD stays visible** (the effect covers the 3D view and the view model; it is drawn before the HUD). | The HUD is whited out too. |
| **Q-F14** | **Screen shake, light, decal** | **No screen shake** (`shakeRadius` 0), a bright white dynamic light at the blast (`TE_DLIGHT`, radius 8 m, 0.2 s), **no scorch decal**, no fireball (a small spark / smoke puff). | Shake as the M61 (18 m). |
| **Q-F15** | **Model** | The human's `D:\big-projects\tactical-force\skins\build_flashbang\v_flashbang.mdl` (compiled 2026-12-05) has **5 sequences** (`idle`, `pullpin`, `throw`, `draw`, `holster`), and its `holster` is the **old pin-out holster** (QC: "83 frames, starts at the end of pullpin: pin re-inserted"). It lacks the pin-in `holster` and `holster_pulledpin` of the 6-animation set (P15af), and **there is no `p_flashbang.mdl`** (needs `idle` and `idle_armed`). **The human updates the model** (rename the current `holster` to `holster_pulledpin`, add a short pin-in `holster`, add the p_ model): `TestGrenadeModelsComplete` fails until then. Code `flashbang`, so `call :skin flashbang` copies `build_flashbang\{v,p}_flashbang.mdl` unchanged. | Ship on the M61 p_ model as a stand-in until the human's p_ exists (the registry row points at it; a visible "M61" on the floor). |
| **Q-F16** | **Sounds** | **Explosion:** the CS flashbang `sound\weapons\flashbang-1.wav` from the CS install, imported by `scripts\import-dev-assets.bat` to `sound/weapons/flashbang/explosion_flashbang.wav` (a hash-pinned `call :row`, never committed), unless the human has his own (`call :skinsound`). **Ringing:** none exists in CS 1.6. Proposed: the human supplies one (`raw\flashbang\sound\...`), else a **generated** 3.5 kHz ring with a slow fade (made by a committed script `scripts\gen-flash-ring.ps1` at import time: our own sound, no third-party content). **Bounce:** the M61's `weapons/he_bounce-1.wav`. | The human's own sounds for both. |

Not questions (decided by the design, the human may still object):
- **Range falloff = the M61's:** linear, `1 - d / R`, R = 8 m = 314.96 u (the same derivation `8 x 39.37`; `FLASHBANG_BLAST_RADIUS_M 8.0f`). For the effect d is
  blast -> the player's **eye**; for the damage d is blast -> the target's `BodyTarget` (the point `::RadiusDamage` uses for the M61). Damage = 15 x range x
  wall: 15 at the centre, 7.5 at 4 m, 0 at 8 m, no truncation (float health, as the M61).
- **Walls (human 2026-12-07):** for the **screen effect**, any non-glass solid on the blast -> eye path blocks it completely (afterimage factor 0, no
  `TFFlash` screen part), whatever its thickness (a single 1 u step of solid is enough). For **damage and the ear effect** walls do not block completely (the
  M61's `::RadiusDamage` does): they reduce by thickness (Q-F5 / Q-F6). A player behind a wall therefore can get the ring and the muffle and the damage but no
  white screen. Players' and NPCs' bodies never shield (the path ignores monsters).
- **Glass** (D4): a surface counts as glass, and its thickness as 0, when **any** of: (1) the hit entity is a brush entity drawn with a render mode other than
  `kRenderNormal` (the engine's own definition of glass for `ignore_glass`: `func_breakable` windows, translucent `func_wall` / `func_illusionary`);
  (2) the hit entity is a `func_breakable` / `func_pushable` / `env_physbox` whose material is `matGlass`; (3) the hit brush surface's PrimeXT material
  (`COM_MatDefFromSurface( TRACE_SURFACE( ... ))`) is named `glass` (`scripts/materials.def` already defines it; a map texture is mapped to it by a `.mat`
  file, e.g. world glass). **Mixed paths:** every solid segment is classified on its own; only non-glass segments count (glass only: the screen effect is
  not blocked and nothing is reduced; a window then a wall: the wall part **blocks** the screen effect, and only the wall's thickness reduces damage and ears).
- **The effect is client-side presentation; the strength is decided by the server** (one authority; SP and MP the same). A modified client could ignore it,
  as in CS: accepted.
- **Death and respawn:** a dead player gets no new flash; the effect running at death is cleared at respawn (`ResetHUD`) and on a level change / save load
  (the client state is not saved; the server's muffle end time is saved and still restores the room type).

## 1. Goal

A new grenade type `weapon_flashbang` (grenade slot 2) whose explosion gives each affected player a white flash with a fading frozen-frame afterimage and
a ringing, muffled tinnitus lasting up to a per-type effect time (5 s), plus up to 15 damage; strength falls linearly to 0 at 8 m; any non-glass wall
between the blast and the eye blocks the screen effect, while damage and tinnitus fall a further 10 % per 0.1 m of non-glass wall; the afterimage is 5 %
weaker when the flash is behind the view. SP and MP behave the same.

## 2. Findings (fork `tf-base-160`, hl `main` d3c65c3)

- **Grenade type plumbing** is data-driven (P15ac / P15af): one `tf_grenade::Def` row (`tf_grenade.cpp:23`), a header, a thin context on
  `CGrenadeWeaponContext` (copy `m61.{h,cpp}`), a server entity (`server/weapons/weapon_m61.cpp`, `LINK_ENTITY_TO_CLASS`), the client prediction factory
  (`client/weapon_predicting_context.cpp:507`), registry (`tf_weapon_registry.cpp:54`), ammo (`tf_ammo.cpp:46`, ids 27-28 free), carry
  (`tf_carry.cpp:54`), armoury (`tf_armoury.cpp:52`, CS item 15 = HE; **item 14 is the CS flashbang**: the FGD line 1033 reads `14: "weapon_flashbang"`
  today, unmarked), precache (`server/weapons.cpp:403`), HUD sprite list (`content/tactical-force/sprites/weapon_m61.txt`).
- **Weapon ids:** M61 34; dev grenades 61-63; **35 is the next free id**.
- **The explosion is M61-specific:** `CPlayerGrenade::Explode` (`server/tf_player_grenade.cpp:203`) always plays `M61_EXPLODE_SOUND`, the fireball, the
  scorch, `::RadiusDamage` (walls block) and the shake. `Spawn` / `BounceSound` use `M61_BOUNCE_SOUND`. A second blast kind needs a per-type dispatch.
- **No wall-penetration code exists** (`tf_ballistics` says "penetration is not modelled"); the thickness measure is new.
- **Glass signals that exist:** `ignore_glass` traces (engine: skips entities with a non-normal render mode), `CBaseEntity::DamageDecal` (`cbase.cpp:1709`,
  "shot_glass" when `rendermode != kRenderNormal`), `matGlass` (`func_break.h`), and the PrimeXT material system: `materials.def` has `"glass"`,
  `COM_MatDefFromSurface( TRACE_SURFACE( ... ))` is used by `DecalGunshot` (`server/weapons.cpp:178`); `.mat` files map BSP textures to materials
  (`content/tactical-force/scripts/tf_dev.mat`).
- **Client rendering:** PrimeXT draws the scene in the client DLL; `gl_backend.cpp:497-510` runs the 2D post passes (`RenderNerveGasBlur`,
  `RenderPostprocessing`, `R_RenderScreenQuad` for HDR) before the HUD; `gl_postprocess.cpp` has the screen-copy helpers (`tr.screen_color`,
  `GL_DrawScreenSpaceQuad`). The post-effects can be disabled by `gl_posteffects 0`, so the flash must not depend on that path.
- **Sound:** the stock engine DSP has room-type presets (`room_type` cvar, set by `SVC_ROOMTYPE`, `engine/client/sound/s_dsp.c`; 14-16 are the underwater
  presets). The server already sends the player's room type in `UpdateClientData` when `m_iSndRoomtype != m_iClientSndRoomtype` (`player.cpp:4396`).
  The client can change the volume of a playing sound with `SND_CHANGE_VOL` (to be verified in FWGS, R3).
- **Models:** see Q-F15 (5 sequences, old holster, no p_ model).
- **Test maps** are generated by committed Python scripts (`scripts/maps/gen_*_map.py` + `scripts/maps/tests/`), textures by `scripts/maps/gen_textures.py`.

## 3. Design

| # | Decision |
|---|---|
| **D1** | **The type.** Header `game_shared/weapons/flashbang.h` (constants in section 4), code `flashbang`, class `weapon_flashbang`, id **35**, ammo `flashbang` id **27** (`isGrenade true`, CS ammo name `Flashbang`), grenade slot 2, HUD iSlot 3 position 4, `FLASHBANG_CHAMBER false`, `FLASHBANG_NAMED_ANIMS false`, `FLASHBANG_GRENADE_ANIMS true`, trigger `kSemiOnly`, hold extension `grenade`, `<W>_PIN_SEAT_FRAME` from the human's updated model (Q-F15; 34 in the current file's `holster`, the frame of its `pinpull.wav` event). Context `CFlashbangWeaponContext : CGrenadeWeaponContext` (a copy of `CM61WeaponContext` with its own constants). Server entity `CFlashbang` (`server/weapons/weapon_flashbang.{h,cpp}`), prediction factory case, registry row (`WeaponClass::Grenade`), carry row (default 1), armoury row `{ 14, "weapon_flashbang", "Flashbang" }` appended, precache. Sustained accuracy: exempt by construction (no shot), as the M61. |
| **D2** | **`Def` grows the per-type blast fields** (trailing, so existing rows read naturally): `BlastKind blastKind` (`Frag`, `Flash`), `const char *explodeSound`, `float explodeVolume`, `float explodeAttn`, `const char *bounceSound`, `float effectTime` (s; 0 for `Frag`). M61 row: `Frag`, its current sound / volume / attenuation / bounce, 0. Flashbang row: `Flash`, radius 314.96 u, damage 15, shake 0, throw 12 / 15 m (Q-F3), fuse 1.5 s, effectTime 5 s. `IsValid`: `Flash` requires `effectTime > 0`; `Frag` requires `effectTime == 0`; sounds non-null. Dev rows: `Frag`, the M61 sounds. |
| **D3** | **Blast dispatch (no if chain).** `CPlayerGrenade::Explode` keeps the common part (model off, out of the wall by 8 u, `TFGREN explode` log, owner cleared, `CSoundEnt` combat sound so NPCs react, the type's `explodeSound`) and calls a handler from a table indexed by `BlastKind`: `TF_FragBlast` (today's fireball, `::RadiusDamage`, scorch, `TF_GrenadeShake`: unchanged behaviour for the M61) and `TF_FlashBlast` (D5). `Spawn` / `BounceSound` / `Precache` use the `Def`'s sounds instead of the M61 macros. A future smoke adds a kind and a handler. |
| **D4** | **Wall thickness on a path** (`server/tf_flash_trace.{h,cpp}`, engine side; the arithmetic in the pure module). `TF_FlashPath( from, to, ignore ) -> FlashPath { float wallU; float glassU; int segments; bool capped; bool blocked; }` (`blocked` = at least one non-glass segment, however thin: the screen effect is then 0): loop: `UTIL_TraceLine( cur, to, ignore_monsters, dont_ignore_glass, ignore )`; fraction 1 (or the hit entity is the target itself) -> done. Else, entry point `P`; classify the hit (glass rules of the "Not questions" list); find the exit by stepping along the path in **1 u** steps from `P` (a 0.5 u probe trace from each step point: the first point whose probe is not `startsolid` is outside; the same test works for the world and for brush entities); add the segment length to `wallU` or `glassU`; continue from the exit + 0.1 u. Stops at `to`, or when `wallU >= kMaxWallU` (1.0 m = 39.37 u: beyond it every factor is 0; `capped` true), or after 16 segments. Resolution 1 u = 2.54 cm (at most 2.5 % of damage / tinnitus per wall; a non-glass hit always sets `blocked`, even when its exit is at the first step). Sky / void at the far side is solid in the BSP and is simply thick (capped). |
| **D5** | **`TF_FlashBlast`** (shared, both rules classes call nothing: it runs from the grenade): for every entity in the sphere of `blastRadius` with `takedamage != DAMAGE_NO`: **damage** = `tf_flashbang::Damage( def, dist( blast, BodyTarget ), path( blast -> BodyTarget ).wallU )`, applied with `TakeDamage( grenade pev, owner pev, dmg, DMG_BLAST | DMG_NEVERGIB )` when > 0 (friendly fire through the game rules, as the M61; the kill feed shows `grenade`). **Then** for every client `1..maxClients` that is a live, non-observer player with its eye within `blastRadius`: path blast -> eye, `tf_flashbang::StrengthFor( def, in )` -> `{ afterimage, tinnitus }` (afterimage 0 when the eye path is `blocked`); if either >= `kMinStrength` (0.02): send `TFFlash` (D6) to that player (a blocked player gets afterimage byte 0: ring and muffle only, no screen effect, no frame capture) and set his muffle (D8). One `TFFLASH hit` log per affected entity. Players in SP and MP take exactly this path (no rules-class code). NPCs and bots: damage only (Q-F12). Visuals: `TE_DLIGHT` white, radius 8 m, life 0.2 s at the blast (MSG_PVS), a small `TE_SPARKS`; no fireball, no scorch, no shake (Q-F14). |
| **D6** | **Message `TFFlash`** (`server/user_messages.cpp`, `MSG_ONE` reliable): `BYTE afterimage` (strength x 255, rounded), `BYTE tinnitus` (x 255), `SHORT effectTime` (centiseconds), `COORD x 3` the blast point (for the log and a future spectator view). A new flash while one runs: the client keeps the **stronger** of the remaining and the new (by remaining time), and recaptures the frame only when the new one wins (D7). |
| **D7** | **Client screen effect** (`client/tf_flash_effect.{h,cpp}`, curves pure in `game_shared/weapons/tf_flashbang.{h,cpp}`). On the message: arm a capture; on the **next rendered frame** after the scene (after `R_RenderScreenQuad`, before the HUD, `gl_backend.cpp:~510`, independent of `gl_posteffects`), copy the final colour buffer into a persistent texture `*tfflashframe` (screen size, recreated on resize). Each frame while active, with `D = T x s` and `u = t / D`: draw the frozen frame with alpha `A(u)` and **brightened** (the burn-in: colour `min( 1, c x 1.5 + 0.25 )`), then a white quad with alpha `W(u)`. Curves (pure `tf_flashbang::Overlay( t, s, T ) -> { white, frame }`): `W` = 1 for `u < kWhiteHold` (0.15), linear to 0 at `kWhiteHold + kWhiteFade` (0.15 + 0.25), then 0; `A` = 1 until `kWhiteHold`, linear to 0 at u = 1. So a full flash: 0.75 s pure white, white gone at 2.0 s, the frozen frame fades out at 5.0 s. All four constants are header values tuned by eye on screenshots (`FLASHBANG_WHITE_HOLD`, `_WHITE_FADE`, `_FRAME_GAIN`, `_FRAME_LIFT`). The view model is under the overlay; the HUD stays on top (Q-F13). Cleared on `ResetHUD`, `InitHUD`, death and `VidInit`. |
| **D8** | **Tinnitus.** Client: on the message with tinnitus strength `st > 0`, play the ring (`FLASHBANG_RING_SOUND`) on the local player, own channel, `ATTN_NONE`, volume `st`; every 0.1 s lower it linearly to 0 at `T x st` with `SND_CHANGE_VOL`, then stop it. Server: `CBasePlayer::m_flFlashMuffleEnd` (`FIELD_TIME`, saved) = now + `T x st` when `st >= FLASHBANG_MUFFLE_MIN_STRENGTH`; `UpdateClientData` sends the effective room type `now < m_flFlashMuffleEnd ? FLASHBANG_MUFFLE_ROOMTYPE : m_iSndRoomtype` through the existing `m_iClientSndRoomtype` compare (so the env_sound room type comes back by itself, also after a save load). Cleared at spawn. |
| **D9** | **Strength rules** (pure `tf_flashbang`, section 4): `range = max( 0, 1 - d / R )` (NaN / negative d = 0 -> 1; d >= R -> 0); `wallDmg = max( 0, 1 - kWallDamagePer01m x t / kStepU )`, `wallEar = max( 0, 1 - kWallEarPer01m x t / kStepU )` (Q-F6: 0.10, the damage rate) with `kStepU` = 0.1 m = 3.937 u (Q-F5 default; option (b)/(c) is a one-function change); **`wallImg = eyeBlocked ? 0 : 1`** ([human] 2026-12-07: any non-glass wall blocks the screen effect, whatever the thickness; glass never blocks); `facing = dot( viewFwd, unit( blast - eye )) < 0 ? kFacingAwayFactor : 1` (Q-F7; a zero-length vector = facing); `afterimage = range x wallImg x facing`; `tinnitus = range x wallEar` (Q-F6; the muffle follows the tinnitus, D8); `damage = maxDamage x range x wallDmg`. Each clamped to [0, 1] (damage to [0, maxDamage]). |
| **D10** | **SP / MP parity.** Everything is in shared code: `tf_flashbang`, `TF_FlashBlast`, `CBasePlayer` (muffle), the client effect. No `CHalfLifeRules` / `CHalfLifeMultiplay` change. Self-tests and evidence cover SP and MP, incl. the multi-item case (an M61 in slot 1 and a flashbang in slot 2 carried; key 4 cycles; throwing one keeps the other; drop of one keeps the other). |
| **D11** | **Logs (both builds, `developer 2`):** `TFFLASH hit ent=<n> kind=<player|npc|bot|other> d=<m> wall=<m> glass=<m> capped=<0|1> range=<f> dmg=<f> img=<f> tin=<f> facing=<toward|away>`, `TFFLASH send p=<n> img=<0-255> tin=<0-255> T=<s>`, client `TFFLASH show img= tin= dur= captured=<0|1>`, `TFFLASH muffle p=<n> until=<t>` / `TFFLASH muffle-end p=<n>`, plus the existing `TFGREN explode`. |
| **D12** | **Test build only (`TF_DEV_TESTS`):** the client suite checks, the server command `tf_test_flashbang` (5.2), the cvar `tf_dev_flash_draw 1` (draws the last blast's paths: green open, red wall segments, cyan glass, 5 s), the map `tf_flashtest`. The real game has the weapon, the effect, the logs. |

## 4. Contract (signatures only)

```cpp
// game_shared/weapons/flashbang.h (new)
#define WEAPON_FLASHBANG		35
#define FLASHBANG_CODE			"flashbang"
#define FLASHBANG_CLASSNAME		weapon_flashbang
#define FLASHBANG_V_MODEL		TF_WEAPON_MODEL( FLASHBANG_CODE, "v" )
#define FLASHBANG_P_MODEL		TF_WEAPON_MODEL( FLASHBANG_CODE, "p" )	// also the world model: no w_
#define FLASHBANG_AMMO			"flashbang"		// tf_ammo id 27
#define FLASHBANG_GRENADE_SLOT		2			// Q-F1
#define FLASHBANG_MAX_CARRY		2			// Q-F1
#define FLASHBANG_FUSE_TIME		1.5f			// s, Q-F2
#define FLASHBANG_BLAST_RADIUS_M	M61_BLAST_RADIUS_M	// 8 m, [human] 2026-12-07 "the same radius as the M61"
#define FLASHBANG_MAX_DAMAGE		15.0f			// [human] about 15
#define FLASHBANG_EFFECT_TIME		5.0f			// s, [human] the effect-time property (Q-F9)
#define FLASHBANG_THROW_RANGE_M		12.0f			// Q-F3
#define FLASHBANG_RUN_THROW_RANGE_M	15.0f
#define FLASHBANG_WALL_DAMAGE_PER_01M	0.10f			// [human] per 0.1 m of wall
#define FLASHBANG_WALL_EAR_PER_01M	0.10f			// tinnitus + muffle per 0.1 m of wall ([human] 2026-12-07: walls reduce the ears; rate = the damage rate)
// no afterimage rate: any non-glass wall on the eye path blocks the screen effect completely ([human] 2026-12-07)
#define FLASHBANG_FACING_AWAY_FACTOR	0.95f			// [human] -5 % (Q-F7)
#define FLASHBANG_MUFFLE_ROOMTYPE	15			// tune by ear, Q-F10
#define FLASHBANG_MUFFLE_MIN_STRENGTH	0.25f
#define FLASHBANG_WHITE_HOLD		0.15f			// fractions of the effect, tune on screenshots (D7)
#define FLASHBANG_WHITE_FADE		0.25f
#define FLASHBANG_FRAME_GAIN		1.5f
#define FLASHBANG_FRAME_LIFT		0.25f
#define FLASHBANG_WEIGHT_KG		0.24f			// Q-F4
#define FLASHBANG_WEIGHT		2
#define FLASHBANG_DEFAULT_CARRY		1
#define FLASHBANG_CHAMBER		false
#define FLASHBANG_NAMED_ANIMS		false
#define FLASHBANG_GRENADE_ANIMS		true
#define FLASHBANG_HOLD_EXT		"grenade"
#define FLASHBANG_TRIGGER_MODES		tf_trigger::kSemiOnly
#define FLASHBANG_PIN_SEAT_FRAME	/* from the human's updated model, Q-F15 */
#define FLASHBANG_PULLPIN_TIME / _THROW_TIME / _DRAW_TIME / _HOLSTER_TIME / _HOLSTER_PULLEDPIN_TIME / _PIN_SEAT_TIME	// fallbacks, from the model
#define FLASHBANG_EXPLODE_SOUND		TF_WEAPON_SOUND( FLASHBANG_CODE, "explosion" )	// sound/weapons/flashbang/explosion_flashbang.wav
#define FLASHBANG_RING_SOUND		TF_WEAPON_SOUND( FLASHBANG_CODE, "ring" )	// sound/weapons/flashbang/ring_flashbang.wav
#define FLASHBANG_EXPLODE_VOLUME	1.0f
#define FLASHBANG_EXPLODE_ATTN		0.35f			// as the M61
static_assert( FLASHBANG_EFFECT_TIME > 0.0f && FLASHBANG_MAX_CARRY >= 1 && FLASHBANG_MAX_CARRY <= 2, "P15ag" );

class CFlashbangWeaponContext : public CGrenadeWeaponContext { /* as CM61WeaponContext: GetItemInfo, PlayerWeaponModel, WeightKg,
	FallbackGrenadeAnimLength, ViewModel, WorldModel, HoldExtension, PinSeatFrame, FallbackPinSeatTime */ };
template<> struct CBaseWeaponContext::AssignedWeaponID<CFlashbangWeaponContext> { static constexpr int32_t value = WEAPON_FLASHBANG; };

// game_shared/weapons/tf_grenade.h (changed)
enum class BlastKind : unsigned char { Frag = 0, Flash, Count };
struct Def { /* ...existing... */ BlastKind blastKind; const char *explodeSound; float explodeVolume; float explodeAttn; const char *bounceSound; float effectTime; };
const char *BlastKindName( BlastKind k );	// "frag" / "flash"

// game_shared/weapons/tf_flashbang.h (new, pure: no engine calls; both DLLs)
namespace tf_flashbang {
constexpr float kStepU = 0.1f * tf_grenade::kInchesPerMeter;	// 3.937 u
constexpr float kMaxWallU = 1.0f * tf_grenade::kInchesPerMeter;	// past it every factor is 0
constexpr float kMinStrength = 0.02f;
float RangeFactor( float distance, float radius );		// max( 0, 1 - d / R ); NaN / negative d -> 1; R <= 0 -> 0
float WallDamageFactor( float wallU );				// max( 0, 1 - 0.10 * wallU / kStepU ); NaN / negative -> 1
float WallEarFactor( float wallU );				// max( 0, 1 - 0.10 * wallU / kStepU ); NaN / negative -> 1
float WallAfterimageFactor( bool eyeBlocked );			// eyeBlocked ? 0 : 1 ([human] 2026-12-07)
float FacingFactor( const tf_grenade::V3 &viewForward, const tf_grenade::V3 &eyeToBlast );	// < 0 dot -> 0.95, else 1; zero vectors -> 1
struct StrengthIn { float distance; float wallU; bool eyeBlocked; tf_grenade::V3 viewForward; tf_grenade::V3 eyeToBlast; };
struct Strength { float afterimage; float tinnitus; float range; float wallDamage; float wallEar; float wallAfterimage; float facing; };
Strength StrengthFor( const tf_grenade::Def &d, const StrengthIn &in );	// D9; afterimage / tinnitus in [0, 1]
float Damage( const tf_grenade::Def &d, float distance, float wallU );		// maxDamage * range * wallDamage
float EffectDuration( float strength, float effectTime );	// strength * effectTime; strength < kMinStrength -> 0
struct Overlay { float white; float frame; };
Overlay OverlayAt( float t, float strength, float effectTime );	// D7 curves; t < 0 or past the duration -> { 0, 0 }
float RingVolumeAt( float t, float strength, float effectTime );	// strength * ( 1 - t / duration ), 0 outside
unsigned char PackStrength( float s );				// round( clamp( s, 0, 1 ) * 255 )
float UnpackStrength( unsigned char b );
struct Pending { float strength; float startTime; float effectTime; };
bool NewFlashWins( const Pending &running, float now, float newStrength, float effectTime );	// D6: the longer remaining wins
}

// server/tf_flash_trace.h (new, server)
struct FlashPath { float wallU; float glassU; int segments; bool capped; bool blocked; };	// blocked: any non-glass segment
FlashPath TF_FlashPath( const Vector &from, const Vector &to, edict_t *ignore, edict_t *target );	// D4
bool TF_IsGlassHit( const TraceResult &tr, const Vector &start, const Vector &end );	// the three glass rules

// server/tf_player_grenade.{h,cpp} (changed)
using TF_BlastFn = void (*)( CPlayerGrenade &g, const tf_grenade::Def &def, const Vector &center, entvars_t *owner );
void TF_FragBlast( CPlayerGrenade &, const tf_grenade::Def &, const Vector &, entvars_t * );	// today's M61 body, moved
void TF_FlashBlast( CPlayerGrenade &, const tf_grenade::Def &, const Vector &, entvars_t * );	// D5

// server/player.h (changed)
float m_flFlashMuffleEnd;	// FIELD_TIME, saved; D8
void TF_ApplyFlash( float afterimage, float tinnitus, float effectTime, const Vector &blast );	// sends TFFlash, sets the muffle

// client/tf_flash_effect.h (new)
int  TF_MsgFlash( const char *name, int size, void *buf );	// HOOK_MESSAGE( TFFlash )
void TF_FlashEffect_Render( void );				// called after the scene, before the HUD (gl_backend.cpp)
void TF_FlashEffect_Frame( double time );			// ring volume steps
void TF_FlashEffect_Reset( void );				// ResetHUD / InitHUD / VidInit / death
```

## 5. Tests to define

All self-tests and test commands exist only in the test build (`TF_DEV_TESTS`).

### 5.1 Client suite (new `client/tf_flashbang_selftest.cpp`, run from `tf_grenade_selftest`; plus checks in `client/tf_grenade_selftest.cpp`)

- `TestGrenadeTable` (extended): the flashbang row: slot 2, carry 2, fuse 1.5, radius 314.96 (+-0.1, equal to the M61's), damage 15, shake 0, throw 472.44 /
  590.55, `Flash`, effectTime 5, sounds set; `IsValid` false for a `Flash` row with effectTime 0 and for a `Frag` row with effectTime > 0; one type per slot
  across the real rows.
- `TestGrenadeRegistry` (extended): `weapon_flashbang` id 35, `Grenade` class, `grenadeAnims` true, `namedAnims` false, p_ model `FLASHBANG_P_MODEL`, ammo id 27
  `isGrenade`, HUD iSlot 3 position 4, chamber false, armoury item 14.
- `TestFlashRange`: 1 at 0, 0.5 at 157.48 u, 0 at 314.96 and beyond, NaN / negative -> 1, radius 0 -> 0.
- `TestFlashWalls`: `WallDamageFactor` and `WallEarFactor` 1 at 0, 0.9 at 3.937 u, 0.8 at 7.874, 0.797 (+-0.002) at 8 u, 0.594 at 16 u, 0.187 at 32 u, 0 at
  39.37 and 100; NaN / negative -> 1. `WallAfterimageFactor( true )` 0, `( false )` 1.
- `TestFlashFacing`: toward (dot > 0) 1, exactly sideways (dot 0) 1, behind 0.95, zero vectors 1.
- `TestFlashStrength`: d 0, no wall, facing -> afterimage 1, tinnitus 1, damage 15; d 4 m, open, behind -> afterimage 0.5 x 0.95 (+-0.005); d 4 m, 8 u wall
  (blocked) -> **afterimage 0** (toward or away), tinnitus 0.5 x 0.797, damage 15 x 0.5 x 0.797; a 1 u wall (blocked, wallU 1) -> afterimage 0, tinnitus
  and damage x 0.975; glass only (wallU 0, not blocked) -> as the open case; d >= 8 m -> all 0; wall >= 1 m -> all 0; facing never changes damage or tinnitus.
- `TestFlashOverlay`: s 1, T 5: white 1 at 0.5 s, 0 at 2.0 s and after; frame 1 at 0.5 s, 0.5 (+-0.01) at 2.875 s, 0 at 5 s; s 0.5: everything ends at 2.5 s;
  s 0.01 -> no effect; t < 0 -> {0, 0}. `RingVolumeAt` linear to 0. `PackStrength` / `UnpackStrength` round trip within 1/255. `NewFlashWins`: a stronger
  later flash wins, a weaker one does not.
- `TestGrenadeModelsComplete` (existing, now covers the flashbang row): all 6 sequences on `v_flashbang.mdl` (fails until the human's model update, Q-F15);
  `TestFlashbangContext` (GrenSim, as `TestM61Context`): pullpin / hold / throw / draw, the switch with the pin out plays `holster_pulledpin`, count unchanged.

### 5.2 Server self-test `tf_test_flashbang <client#> [stage]` (`server/game.cpp`; SP **and** MP, `TFFLASHTEST <single-player|multiplayer>: ok|FAIL`; map `tf_flashtest`)

- **Synchronous path checks** (the map's fixed geometry, D4): open line -> wall 0, not blocked; through the 8 u wall -> 8 (+-1), blocked; 16 u -> 16 (+-1),
  blocked; 32 u -> 32 (+-1), blocked; 48 u -> capped, blocked; through the `func_breakable` glass (render mode texture) -> wall 0, glass 4 (+-1), **not
  blocked**; through a world brush textured `tf_dev_glass` (material `glass`) -> wall 0, not blocked; through a solid `func_wall` (normal render) -> counted,
  blocked; glass then an 8 u wall -> wall 8 only, blocked; a player and an NPC standing in the line -> not counted, not blocked.
- **Blast checks** (a forced `TF_FlashBlast` at known points, the player teleported): at 0 / 4 / 9 m in the open: health loss 15 / 7.5 / 0 (+-0.5) and the
  sent afterimage byte 255 / 128 / none; **behind each of the 8 / 16 / 32 / 48 u walls at 2 m: afterimage byte 0 (no screen effect, no capture logged), damage 15 x 0.75 x f and tinnitus byte
  0.75 x f x 255 with f = 0.797 / 0.594 / 0.187 / 0 (48 u: no damage, no message)**; behind the glass at 2 m: as the open case (byte 191); glass + 8 u wall:
  afterimage 0, damage / tinnitus x 0.797; facing away at 2 m in the open: afterimage byte x 0.95; a dead player and
  a spectator get no message; the muffle end is set only when tinnitus >= 0.25; an NPC at 4 m loses 7.5 and gets no message; the room type returns to the
  env_sound value after `T x st`.
- **Multi-item (SP and MP):** carry an M61 and a flashbang: key 4 cycles both; throwing the flashbang keeps the M61 count; drop one, the other stays.
- **Stages for live runs:** `setup` (give 2 flashbangs + an M61 + a USP), `blast <m> [wall|glass|mixed|away]` (detonate a flashbang at that distance
  behind that feature, in front of the player's eye), `report`.

### 5.3 Existing tests that must change (BLOCKED: awaiting human confirmation)

| Test | Change | Why |
|---|---|---|
| `client/tf_weapons_selftest.cpp:566` / `:568` (`tf_ammo::Count() == 14` test build / `== 11` real) | 15 / 12 | a new ammo row (id 27) |
| `client/tf_weapons_selftest.cpp:887` and `:2347` (`tf_armoury::Count() == 16`) | 17 (item 14 appended; the existing indices are unchanged) | a new armoury item |
| `client/tf_weapons_selftest.cpp:145` (`Count() == 32` "17 weapons, 13 ammo, 2 HEV items") | +1 weapon / +1 ammo if this table lists grenades (the developer checks; if it does not, no change) | a new weapon |
| `client/tf_grenade_selftest.cpp` registry / table checks that assume the M61 is the only real grenade (if any) | include the flashbang | a new type |
| Any check that asserts `CPlayerGrenade` plays `M61_EXPLODE_SOUND` / `M61_BOUNCE_SOUND` directly | read the `Def` sounds | D2 / D3 |

No M61 behaviour changes (D3 moves its blast body into `TF_FragBlast` unchanged): the M61 damage, shake and throw checks stay as they are. If the developer
finds another existing assertion that breaks, they stop and ask.

### 5.4 Evidence runs (test build `TF_EXPECT_KIND=test`, worktree dist, `run.bat` 1600x900, no mouse capture, map `tf_flashtest`)

1. **SP** `+developer 2 +map tf_flashtest`: the client suite 0 failed; `tf_test_flashbang 1` PASS. Screenshots of a full-strength flash at 0.3 s (white),
   1.5 s (white fading, frozen frame), 3.5 s (afterimage fading over the live view) and 5.2 s (clear); the same at 4 m (shorter); behind the 8 / 16 / 32 u walls
   (**no white, no afterimage**: the screen stays clear while the ring and muffle play and the health drops), behind the glass (same as open), glass + wall
   (clear screen), facing away. `TFFLASH hit` lines match. The ringing and the muffle heard and logged (`muffle` / `muffle-end`). An NPC killed by
   a flashbang (low health) on the stairs lies on the floor (side screenshot, the NPC corpse rule).
2. **MP** listen server `+maxplayers 4` + a second client: `tf_test_flashbang 1` and `2` PASS on `multiplayer`; client 2 throws at the host: both flashed per
   their own distance / wall / facing; team mate and thrower flashed (Q-F11); a bot takes the damage only (Q-F12).
3. **Real-build smoke** (`scripts\build-game.bat x64`) SP and MP: `give flashbang`, throw, flash, ring, an M61 also carried; no `Host_Error`; the test
   commands and the debug cvar do not exist.
4. **Ground row:** standing and close side screenshots of a flashbang lying on the floor (`tf_dev_groundweapon_*`).

## 6. Files to create / change

Fork (`game/primext`):

| File | Change |
|---|---|
| `game_shared/weapons/flashbang.{h,cpp}` (new) | D1, section 4 |
| `game_shared/weapons/tf_flashbang.{h,cpp}` (new, pure) | D7, D9 |
| `game_shared/weapons/tf_grenade.{h,cpp}` | `BlastKind`, the new `Def` fields, the flashbang row, `IsValid` (D2) |
| `game_shared/weapons/tf_weapon_registry.cpp`, `tf_ammo.cpp`, `tf_carry.cpp`, `tf_armoury.cpp` | the rows (D1) |
| `game_shared/weapons/tf_dev_grenade.h` | the dev rows' new fields (test build) |
| `server/weapons/weapon_flashbang.{h,cpp}` (new) | `CFlashbang`, `LINK_ENTITY_TO_CLASS( weapon_flashbang )`, Precache (v_, p_, explosion, ring, bounce) |
| `server/weapons.cpp` | `UTIL_PrecacheOtherWeapon( "weapon_flashbang" )` |
| `server/tf_player_grenade.{h,cpp}` | D3 dispatch, `TF_FragBlast`, `TF_FlashBlast`, sounds from the `Def` |
| `server/tf_flash_trace.{h,cpp}` (new) | D4 |
| `server/player.{h,cpp}` | `m_flFlashMuffleEnd` (saved), `TF_ApplyFlash`, the room-type override in `UpdateClientData`, cleared at spawn (D8) |
| `server/user_messages.{h,cpp}` | `gmsgTFFlash` = `REG_USER_MSG( "TFFlash", -1 )` |
| `server/game.cpp` | `tf_test_flashbang` (test build), `tf_dev_flash_draw` |
| `client/tf_flash_effect.{h,cpp}` (new) | D7, D8 client side |
| `client/render/gl_backend.cpp` | one call `TF_FlashEffect_Render()` after the screen quad, before the HUD |
| `client/hud.cpp` (message hook, reset), `client/weapon_predicting_context.cpp` (factory case) | D1, D7 |
| `client/tf_flashbang_selftest.cpp` (new), `client/tf_grenade_selftest.cpp`, `client/tf_weapons_selftest.cpp` | 5.1, 5.3 |
| `CMakeLists.txt` of server / client | the new sources |
| `TACTICAL_FORCE.md` | new section "Flashbang (P15ag)": the rules, the glass rules, the effect curve, the effect-time property, logs, test commands; "Player grenades": blast kinds |

hl repository:

| File | Change |
|---|---|
| `content/tactical-force/data/weapons/weapon_flashbang.json` (new) | `ground` row (started with `tf_dev_groundweapon_start flashbang save`, tuned on screenshots); no back row (not a Primary) |
| `content/tactical-force/sprites/weapon_flashbang.txt` (new) | HUD sprites (CS 640hud flashbang cells, as `weapon_m61.txt`) |
| `content/tactical-force/scripts/tf_dev.mat` | `"tf_dev_glass"` -> material `glass` (for the test map) |
| `content/tactical-force/tactical-force-cs.fgd` (CRLF kept) | item 14 -> `14: "weapon_flashbang (CS Flashbang) [TF]"`; the header comment's kept list gains `14 Flashbang (weapon_flashbang, P15ag)` |
| `scripts/import-dev-assets.bat` | `call :skin flashbang`; the explosion sound row (`%CS%\sound\weapons\flashbang-1.wav`, hash-pinned) or `call :skinsound`; the HUD sprite rows; the ring (Q-F16) |
| `scripts/gen-flash-ring.ps1` (new, only if Q-F16 keeps the generated ring) | writes a 16-bit mono PCM ring |
| `scripts/maps/gen_flashtest_map.py`, `scripts/maps/tests/test_gen_flashtest_map.py`, `content/tactical-force-src/maps/tf_flashtest.map` (new) | a hall with walls of 8 / 16 / 32 / 48 u, a glass `func_breakable` (render mode texture), a `tf_dev_glass` world pane, a solid `func_wall`, a glass + 8 u wall pair, stairs, spawns |
| `scripts/maps/gen_textures.py` (+ its test) | a `tf_dev_glass` texture, if it does not exist |
| `CLAUDE.md` and the three `.claude/agents/*.md` wiring blocks | "New grenade type" bullet: the `Def` row also carries `blastKind`, the sounds and `effectTime` (identical in all four) |
| `plans/2026-12-07_2026-12-11/architecture.md` | the P15ag row |

## 7. Database, API, environment variables

- **Database changes:** none (no database).
- **API changes:** none. Network: one new user message `TFFlash` (D6); the room type rides on the existing `SVC_ROOMTYPE`.
- **Environment variables:** none. (`import-dev-assets.bat` may get an optional `TF_FLASHBANG_EXPLOSION_WAV` path override, like `TF_M61_EXPLOSION_WAV`; not a secret.)

## 8. Risks

- ~~R1 thin walls flash the next room~~: removed, the human decided 2026-12-07 that any non-glass wall blocks the screen effect. Through an 8-16 u wall a
  player still takes 59-80 % of the damage and hears the ring / muffle (intended, "because of the noise").
- **R2 glass detection depends on the map (more important now).** A missed glass pane now blocks the whole screen effect: a world brush with a
  glass-looking texture that no `.mat` file maps to `glass`, and a solid-render `func_wall`, count as walls. CS maps often use `func_breakable` /
  translucent entities for windows (detected). Thin non-glass detail (a fence, a grate, a sign brush, a `func_illusionary` is not solid) on the eye path
  also blocks: shown in the evidence; the developer reports any surprising map case.
- **R3 the ring fade.** `SND_CHANGE_VOL` from the client DLL must work in stock FWGS; if not, the ring plays at `st` and is cut at the end (the developer
  reports which).
- **R4 DSP presets are reverbs.** The underwater preset is the only muffle the stock engine offers; `dsp_off 1` on a client disables it.
- **R5 frame capture cost.** One full-screen copy per flash (not per frame); the texture is reused.
- **R6 the model.** `TestGrenadeModelsComplete` fails until the human's 6-sequence v_ and the p_ model exist (Q-F15).

## 9. Done when

- Test and real x64 builds are clean; every client suite reports 0 failed (5.3 applied only after the human's yes); `tf_test_flashbang` and the existing
  `tf_test_grenade` pass in SP and MP.
- The 5.4 evidence (logs, the four-moment screenshots, wall / glass / facing comparisons, the NPC corpse side shot, the ground row screenshots) is under
  `evidence/`; the real-build smoke runs.
- FGD, `weapon_flashbang.json`, `import-dev-assets.bat`, `TACTICAL_FORCE.md`, `CLAUDE.md` and the three agent wiring blocks updated; fork PR merged and
  tagged; hl PR bumps the gitlink.
- Conventions met: the grenade animation set found by name, no chamber, SP/MP parity incl. the multi-item case, test-only code under `TF_DEV_TESTS`, `TF...`
  logs in both builds, real units (1 u = 1 inch).
