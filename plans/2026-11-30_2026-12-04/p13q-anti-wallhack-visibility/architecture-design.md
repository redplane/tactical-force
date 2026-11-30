# P13q — Anti-wallhack: do not send what the client cannot see: architecture design

- **Task:** P13q (`plans/2026-11-30_2026-12-04/p13q-anti-wallhack-visibility/`). Given directly by the human (relayed by the
  coordinator, 2026-11-30, while approving P13p). No product-owner pass; `description.txt` is a DRAFT (P13i / P13o / P13p precedent).
- **Feature ID:** none yet (suggested F13.12).
- **Depends on:** P9 (`server/tf_radar.cpp`: the existing eye-to-target line-of-sight rule), P13a (free-for-all only, no teams),
  P13e / P13m (the back weapon and the in-hand p_ model travel in the player's own `entity_state_t`), P11d / P12e (`weaponbox`,
  `armoury_entity`). **Lands after P13o and P13p** (both touch `AddToFullPack`'s neighbourhood: P13p copies `iuser2`): fork branch
  `tf/p13q-anti-wallhack-visibility` from the latest `tf-base-N`, tag `tf-base-N+1`. **Order (human, 2026-11-30): P13p (in progress,
  `tf-base-66`) -> P13q (`tf-base-67`) -> P13r, remove the flashlight (`tf-base-68`).** P13q does not depend on P13r; hl branch `features/p13q-anti-wallhack-visibility`.
- **Status:** **READY** (2026-11-30). Q1 to Q8 and Q10 approved ("accept all"). Revised twice after human feedback the same day: the
  lighting part (2.7, 4.8) first added a flashlight proxy and shadow / muzzle-flash rules; then the human removed the player flashlight
  (task P13r) and approved the rest: "approve, just prevent the wallhack first". Q11 is moot (no proxy), Q12 and Q14 approved, Q13 keeps
  its default (sun shadows not covered), Q15 answered (what the human saw was probably the dynamic sun being off, `r_sun_allowed 0`, not
  P13q). Q16 (new, a finding) keeps its default. It changes no existing test (`AddToFullPack` has none).
- **Author:** architect agent, 2026-11-30. No production code. Sources: fork `game/primext` at `tf-base-64`, engine
  `engine/xash3d-fwgs` (read only: `engine/server/sv_frame.c`, `sv_game.c`, `sv_world.c`, `engine/client/cl_frame.c`), the P13o and
  P13p designs.

## 0. Open questions for the human (each has a default; the design uses the default)

| # | Question | Default (used by this design) |
|---|---|---|
| Q1 | What is culled? | **Players and items**: other players (their p_ and back weapon go with them), `weaponbox`, `armoury_entity`, map-placed `weapon_*`, `item_*`, `ammo_*`, `bodyque` corpses. **Not** NPCs (single-player / co-op only, not a cheat target), brush entities (doors, lifts, walls: the client needs them for movement prediction), beams, sprites, effects. |
| Q2 | Sounds (footsteps, reload, gunfire `EMIT_SOUND`) still reach every client in the fat PAS, with the source position. | **Unchanged.** Hearing through walls is normal gameplay, and the engine picks the recipients (`SV_StartSound` -> `MSG_PAS_R`); filtering would need an engine change or replacing every sound call. A "sound ESP" cheat can still place a noisy player. Option: a later task that rounds the origin of footstep sounds. |
| Q3 | Gunfire events (`PLAYBACK_EVENT_FULL`: muzzle flash, tracer, shell) are sent by the engine to every client in the fat PHS of the shooter, with his origin and angles. | **Unchanged** (no game hook can filter an event per client without an engine change). The client already draws a hidden shooter's tracer from the eye fallback (the weapon-model muzzle is stale, `ChooseMuzzleSource`). Accepted leak, same class as Q2. |
| Q4 | Teammates always sent? | **Yes, by rule, but inert today**: there are no teams (P13a). The rule is one function (`SameSide`, like the radar) so team play would only need to turn it on. Co-op (`IsCoOp`): the check is **off** (players are allies). |
| Q5 | Does the listen-server host get culled too? | **Yes**, like every client (one rule; the host can read server memory anyway, so it gains no protection, but the in-game test is easier). |
| Q6 | Dead players and spectators: see everyone? | **No.** The check runs from their view origin like for a living player (no "ghosting"). The HLTV proxy keeps seeing everything (engine `pSet == NULL`). |
| Q7 | Tolerances. | Margin **8 u** around the target box, look-ahead = ping + interpolation + recheck + 0.05 s, capped at **0.5 s**, sideways peek **16 u**, linger **0.25 s**, always-send radius **48 u**. All are constants; margin, look-ahead cap, peek and linger are also server cvars. |
| Q8 | Client-side model swaps ("his own model"): also force the client's `terror.mdl` and p_ models to match the server (`ENGINE_FORCE_UNMODIFIED` + engine `mp_consistency`)? | **Not in P13q** (follow-up task if wanted). It only stops honest model swaps (a cheat can lie in the check), and a client whose dev install lacks the asset would be kicked instead of using the fallback model. P13q is the part that works against any client. |
| Q9 | ~~A hidden player's flashlight light and his dynamic shadow are not drawn on walls the client can see: accepted.~~ | **Withdrawn after the human's feedback (2026-11-30)**; replaced by section 4.8 and Q11 to Q15 below. |
| Q10 | Portal / monitor entities (`EF_MERGE_VISIBILITY`): the engine runs a second pass from the camera. | That pass stays **PVS only**, so an entity hidden in the main pass can still be sent through a portal camera. Accepted: Tactical Force multiplayer maps have no portal cameras. |

**Revised after human feedback (2026-11-30): new questions for the lighting part (4.8), needing fresh approval.**

The trade-off: the server can only stop a wallhack by not sending data, and any light or shadow the client draws has to come from data
it was sent. A shadow cannot be drawn without the body that casts it, so showing it means sending the player for that moment.

| Option | What the client sees | What a cheating client learns |
|---|---|---|
| A. Cull fully (the withdrawn Q9) | a hidden player's shadow is missing | nothing |
| C. Send the player "shadow only" (the client draws his shadow, not the model) | exact | the exact position, but only while his shadow falls where the client can see |

| # | Question | Default (used by this design) |
|---|---|---|
| Q11 | ~~Flashlight of a hidden player.~~ | **Moot (2026-11-30):** the human removes the player flashlight (P13r, which lands **after** P13q). No proxy. Until P13r lands, a hidden player's flashlight (only possible with `mp_flashlight 1`, default 0) is simply not drawn for that viewer (option A); a visible or shadow-only player's flashlight is drawn as today. |
| Q12 | Shadow of a hidden player cast by a shadow-casting dynamic light (`env_dynlight` without "no shadow") onto a surface the client can see. | **APPROVED 2026-11-30 ("Allow shadow to be shown"): C, shadow only**, server cvar `tf_anti_wallhack_shadows` (default 1; 0 = option A). |
| Q13 | Sun shadows (PrimeXT's dynamic sun). | **Default kept (approved 2026-11-30): not covered** (option A): the dynamic sun is off by default (client `r_sun_allowed 0`) and the server cannot see that client setting. |
| Q14 | Third-person muzzle flash of a hidden shooter. | **APPROVED 2026-11-30 ("Allow ... muzzle flash")**: rebuilt on the client from the gunfire event (which reaches the client anyway, Q3, with the shooter's origin): the flash sprite, its light and the gun smoke, at the event's muzzle estimate, for a shooter the client does not draw. No extra leak (4.8.4). |
| Q15 | Did you see a lighting change in a game you played? | **Answered 2026-11-30:** "The light change I saw perhaps was about dynamic sun is off" (`r_sun_allowed 0`, the PrimeXT default), not P13q, which is not implemented yet. No action in P13q. |
| Q16 | Today **no** third-person muzzle flash **sprite** is drawn for any remote shooter: `terror.mdl`'s shoot sequences fire studio event 5001 (options 10 to 50), but `HUD_MuzzleFlash` needs `models/m_flash1.mdl`, which is in neither the dev install nor `D:\Games\valve`; only the light (`DlightFlash`) and the gun smoke show. | **P13q makes a hidden shooter match a visible one** (light and smoke, and the sprite through the same `HUD_MuzzleFlash`, so it appears for both as soon as the model exists). Adding a flash model (through `scripts\import-dev-assets.bat`) is a separate small asset task, if wanted. |

## 1. Goal

In multiplayer the server drops a player or an item from a client's entity packet when no line of sight from the client's view (with
a look-ahead for latency and movement) reaches it, so a modified client has nothing to draw through walls, at a bounded CPU cost.

## 2. Findings

### 2.1 How the engine builds a client's packet (stock FWGS, read only)

- `SV_AddEntitiesToPacket` (`engine/server/sv_frame.c:56`) runs once per client per **sent packet** (the client's `cl_updaterate`,
  clamped by `sv_minupdaterate` 10 / `sv_maxupdaterate` 60). It calls the game's `pfnSetupVisibility` once, then `pfnAddToFullPack` for
  every edict `1 .. numEntities-1`, with `pSet` = the client's PVS (or PHS when the entity has `EF_REQUEST_PHS`). A `1` puts the entity in
  the packet. Players that are not spawned and the HLTV proxy are skipped by the engine itself.
- `pSet == NULL` (fullvis) only for the HLTV proxy (`SetupVisibility` returns `*pvs = NULL` for `FL_PROXY`).
- Portal pass: for an accepted entity with `EF_MERGE_VISIBILITY`, the engine **recurses**: `SetupVisibility` again with the portal entity
  as view, and `hostflags` gets `SVF_MERGE_VISIBILITY` (`BIT(1)`, `engine/server/server.h:43`) during that pass. `SVF_SKIPLOCALHOST` is
  `BIT(0)` (the `hostflags & 1` already tested in `AddToFullPack`).
- The game decides alone; the engine adds nothing the game rejected (except the portal re-pass). **So `AddToFullPack` is the single
  place to implement the cull: no engine change is needed.**

### 2.2 What `AddToFullPack` culls today (`server/client.cpp:1169`)

1. `effects == EF_NODRAW` (not the host); 2. no `modelindex` or model string (weapons in an inventory: `modelindex 0`); 3. `FL_SPECTATOR`
players; 4. **PVS / PHS only** (`ENGINE_CHECK_VISIBILITY`, plus the second point of a projected light); 5. `FL_SKIPLOCALHOST`;
6. `groupinfo` masks. There is **no occlusion**: on `fy_dust_c11` and other small maps almost the whole map is one PVS, so every player
and every dropped weapon is sent to every client all the time. A client that draws models through walls (a transparent or fullbright
`terror.mdl`, `r_drawentities` tricks, a patched renderer) sees everyone.

`SetupVisibility` (`client.cpp:1119`) computes the view origin: the view entity's (`SET_VIEW`) or the client's origin + `view_ofs`, with
the duck correction; a portal entity uses its origin.

### 2.3 What travels with a player (so it is culled with him)

| Thing | How it reaches the client | Culled with the player? |
|---|---|---|
| Player model (`terror.mdl`) | the player's `entity_state_t` | yes |
| In-hand p_ model | `state->weaponmodel` (player state) | yes |
| Back weapon (P13e/P13m) | `state->playerclass` (id) + `state->weaponanim` (model index) of the player state; the client builds its own temporary entity only when the player is in the current packet (`client/tf_back_weapon_draw.cpp:405`, `messagenum` check) | yes |
| Weapons in his inventory | own edicts, `modelindex 0`, `EF_NODRAW`, `MOVETYPE_FOLLOW` (`weapons.cpp:679`) | never sent today |
| Flashlight (until P13r) / shadow | from the player's state on the client | yes; the shadow is kept visible by 4.8 (shadow only); the flashlight of a hidden player is not drawn until P13r removes it |

No server entity follows a player with a visible model, so no "attachment inherits its parent's decision" rule is needed today. The design
still makes a `MOVETYPE_FOLLOW` entity with a visible model inherit its `aiment`'s decision (one line, future-proof).

### 2.4 Other channels (not culled by P13q)

| Channel | Path | Leaks position? | P13q |
|---|---|---|---|
| Sounds | `SV_StartSound` -> `MSG_PAS_R` (fat PAS), origin in the message | yes, of a noise | unchanged (Q2) |
| Gunfire events | `SV_PlaybackEventFull` (`sv_game.c:4006`): fat PHS of the shooter's eye, `args.origin/angles` | yes, of a shot | unchanged (Q3) |
| Radar `TFRadar` (P9) | server: enemies inside the client's view cone **and** with a clear trace (`CTFRadar::IsSpottedBy`) | no (already LOS) | unchanged; consistent (the radar is stricter: it treats glass as blocking) |
| Minimap markers | `client/minimap_markers.cpp:319` uses the entity when it is in the packet, else the radar's x y z | no | unchanged |
| Scoreboard, death notices, `SayText` | names, frags, pings; no position | no | unchanged |
| Player ID on aim (status bar) | server trace from the eye | no | unchanged |
| Decals, sparks (`TE_*`) | impact points (PVS/PAS) | the impact, not the shooter | unchanged |
| Spectators (`FL_SPECTATOR`) | already never sent to others | no | unchanged |

### 2.5 What the client does when an entity leaves and comes back (stock FWGS)

- An entity not in the packet is simply not drawn (`messagenum != parsecount`), no fade. Its last state stays in `cl_entity_t`.
- When it comes back it is a **new entity in the delta**: decoded from its **baseline** and `SETVISBIT( frame->flags )`, so
  `CL_ResetLatchedState` resets the interpolation (`cl_frame.c:772`, `:580`). It appears at its new position with **no lerp slide**
  from the old one. Cost: a delta from the baseline (tens of bytes) instead of a delta from the previous frame.
- Consequences: (a) a player who steps out of cover pops in at once (no slide from where he was last seen); (b) because the client draws
  others about 0.1 s in the past (interpolation), cutting an entity the moment it is hidden on the server would make it vanish **before**
  it visibly reaches the corner: hence the **linger** (>= interpolation + two packets); (c) flicker in and out at a doorway costs a
  baseline delta each time: hence linger and the recheck interval.
- P13o's slide (`MOVETYPE_TOSS`, interpolated by `CL_EntityCustomLerp`) is smooth while sent; a weaponbox that slides out of sight and
  back in reappears at its new place (reset, no slide). P13p's ground tag (`iuser2`) travels in the state, so a re-sent item is drawn
  flat at once.
- **Prediction:** the client's movement prediction collides with the players in the packet. A hidden player is behind an opaque brush,
  so no collision is lost, except at touching range: the always-send radius (48 u) keeps any player close enough to touch.
- Crosshair (P10b), accuracy, scope, HUD: read only the local player. Unaffected.

### 2.6 Traces available to the game

`UTIL_TraceLine( start, end, ignore_monsters, ignore_glass, pIgnore, &tr )`:
- `ignore_monsters` (`MOVE_NOMONSTERS`) skips every non-brush solid except `MOVETYPE_PUSHSTEP` (`sv_world.c:1121`): players and NPCs never
  occlude (conservative). `SOLID_TRIGGER` items are never in the clip list.
- `ignore_glass` skips brush entities with `rendermode != kRenderNormal` unless `FL_WORLDBRUSH` (`sv_world.c:1131`): glass, grates
  (`kRenderTransAlpha` func_wall), additive and texture-transparent brushes **do not occlude**. Water is not solid for a point trace.
  `func_illusionary` is `SOLID_NOT` (does not occlude: safe direction). Doors, `func_wall`, `func_breakable` (opaque), `func_pushable`
  and the world **occlude**; a moving door is traced where it is now.
- The radar already does 2 such traces per pair at 5 Hz (logs its budget at `developer 2`); P13q uses the same call.

### 2.7 How the cull changes lighting (revised after human feedback, 2026-11-30)

Read in the fork at `tf-base-64` (`client/render/gl_scene.cpp`, `gl_studio_draw.cpp`, `gl_shadows.cpp`, `gl_backend.cpp`,
`client/entity.cpp`, `server/lights.cpp`, `server/player.cpp`) and the engine (`engine/client/cl_tent.c`, read only).

1. **Player flashlight: not drawn for a hidden player, until P13r removes it.** It is `EF_DIMLIGHT` on the player, drawn by the client
   in `R_SetupPlayerFlashlight` (`gl_scene.cpp:380`) from the player entity, so a culled player's beam is not drawn (option A). Only
   possible with `mp_flashlight 1` (default 0). The human removes the flashlight in P13r, which lands after P13q; P13q needs nothing
   for it.
2. **Dynamic shadows of a hidden player: lost.** Shadow maps are drawn from `tr.draw_entities` (`gl_shadows.cpp:375`): only entities in
   the packet cast shadows. A hidden player standing in the light of a shadow-casting `env_dynlight` / projected light throws a shadow onto a surface the client can see; culled, the shadow disappears. Sun shadows
   only exist with the client opt-in `r_sun_allowed 1` (default 0) on a map with a day time (`gl_backend.cpp:297`).
3. **Muzzle flash of a hidden shooter: lost.** The third-person flash comes from studio event 5001 (5011 for the dual-pistol set) of
   the drawn player model: `terror.mdl`'s `ref_/crouch_shoot_*` sequences carry it at frame 0 with options 10 (one-handed), 30 (mp5,
   rifle), 40 (ak47, carbine), 50 (shotgun, m249) (read from the model with a scratch script; the p_ models have no events).
   `HUD_StudioEvent` (`client/entity.cpp:380`) then calls `HUD_MuzzleFlash` (a `models/m_flash1.mdl` temp entity: **missing** from the
   installs, so no sprite today, Q16), `DlightFlash` (omni 128 u, 0.06 s, no shadows) and `GunSmoke`. A culled shooter is not drawn,
   so his studio events never run: light and smoke disappear. The TF fire events make no third-person flash themselves (only the view
   model's `EF_MUZZLEFLASH`).
4. **Not affected (checked):**
   - Light entities: `env_dynlight` (`server/lights.cpp:589`, `renderfx` `kRenderFxDynamicLight` 71 / `kRenderFxCinemaLight` 72,
     model `sprites/null.spr`) and projected lights (`EF_PROJECTED_LIGHT`, second PVS point in `pev->enemy`) are `CBaseEntity`
     classes, so `TF_OcclusionClass` is `None`: never culled. **One hole in the approved design:** the rule "a `MOVETYPE_FOLLOW` entity
     takes its `aiment`'s decision" would cull a light that follows a culled player. Fix in 4.8.4: a light entity never inherits.
   - Static lights (`light`, `light_spot`, `light_environment`, light styles): baked into lightmaps or sent as light styles, never
     entities in the packet.
   - Lighting of a visible model: computed on the client from the world (`R_LightForStudio`, light probes, world lights) at the model's
     own origin; the cull never changes it.
   - Re-entry: when a culled entity comes back, the studio light cache does not fade from stale values: `CStudioModelRenderer` resets
     `oldlight = newlight` when the instance was not drawn for more than 2 frames (`gl_studio_draw.cpp:1838`), and the world lights
     affecting it are searched again because its origin changed (`MF_POSITION_CHANGED`, `:271`, `:1855`). The flashlight smoothing value
     (`cached_smooth_values[index]`) restarts from its old value: at most a 0.1 s cone-width settle.
   - Nothing else on the player entity affects the light of the world: `rendermode/renderamt/renderfx/rendercolor` (his own look),
     `iuser1` (`CF_*` flags) and `iuser3` (vertex light cache, 0 for players) only change how he is drawn.
5. **Candidates if the human saw a lighting change in game (P13q is not implemented, so it cannot be P13q):** nothing in
   `tf-base-50..tf-base-64` changes a light, shader or shadow file. Two unconfirmed candidates, both from models drawn far from their
   origin: (a) the back weapon (P13e/P13j/P13m) is a client entity at the player's origin whose p_ mesh is posed 44 to 68 u away; the
   world lights that light it are searched with that mesh box around the player's origin, so a nearby dynamic light can light the back
   gun differently from the player; (b) the same for P13p's floor gun once it lands. The human's answer (Q15): what he saw was probably the dynamic sun being off.

## 3. Database / API / environment

- **Database:** none. **API:** none (no user message, no `delta.lst` change, no new network field).
- **Environment variables:** none. Server cvars (section 4.4) are game configuration, not secrets.

## 4. Design

### 4.1 The rule, per `AddToFullPack( state, e, ent, host, hostflags, player, pSet )` call

Inserted **after** the PVS block and the `FL_SKIPLOCALHOST` check, **before** the `groupinfo` block (so no group trace is active while
P13q traces):

```
if( !TF_Occlusion_ShouldSend( ent, pEntity, host, hostflags, pSet ))
	return 0;
```

`TF_Occlusion_ShouldSend` returns **true (send)** at the first of these that holds, else it decides by line of sight:

1. Not active: `tf_anti_wallhack 0`, `gpGlobals->maxClients == 1` / not `IsMultiplayer()`, `IsCoOp()`, `pSet == NULL` (proxy),
   `hostflags & TF_HOSTFLAG_MERGE_VISIBILITY` (portal pass, Q10), `ent == host`, or no view recorded for this host this frame.
2. (4.8.1) A light entity (`tf_occlusion_light::IsLightEntity`): always sent.
   Not a culled class: `pEntity->TF_OcclusionClass() == None` (section 4.3). A `MOVETYPE_FOLLOW` entity with a model takes its
   `aiment`'s decision (recursion depth 1).
3. Same side (`SameSide( host, target )`, teammates; inert in free-for-all, Q4).
4. Near: the distance from the view origin to the target's box centre is below `kNearRadius` (48 u).
5. Cached: the pair's recheck time has not come; answer `now < visibleUntil`.
6. Over budget: the frame's trace budget is spent: **send** (fail open), keep the pair due (retried next packet), count a budget hit.
7. Trace: build the viewer points and target points (4.2), trace pairs in coherence order (the pair that saw it last time first) until
   one is clear; record the result (visible: `visibleUntil = now + linger`); answer `now < visibleUntil`.

A trace is "clear" when `tr.flFraction == 1.0f` (`UTIL_TraceLine( from, to, ignore_monsters, ignore_glass, host, &tr )`).

### 4.2 Points and look-ahead (pure, `tf_occlusion`)

- **Look-ahead** `L = clamp( ping + lerp + recheckHidden + kLeadExtra, 0, leadMax )`. `ping` = the host's round trip in seconds
  (`PLAYER_CNX_STATS`, engine `pfnGetPlayerStats`); `lerp` = the host's `usercmd_t::lerp_msec` / 1000, stored by `CmdStart` in a new
  `CBasePlayer::m_flTfLerpSeconds` (clamped 0 .. 0.25); `kLeadExtra` 0.05 s; `leadMax` cvar (default 0.5 s). Including the recheck
  interval in `L` is what lets the cache skip rechecks without late pop-in.
- **Viewer points** (at most `kMaxViewerPoints` = 4): the view origin `E` recorded by `SetupVisibility`; `E + v_viewer * L` when that
  moves more than 4 u; `E ± right(yaw) * sidePeek` when `sidePeek > 0` (cvar, default 16 u). Every point other than `E` is **clipped**
  by one world trace from `E` (`ignore_monsters`, `ignore_glass`) to its end position, so a lead point never ends on the far side of a
  wall. Viewer points are built **once per host per frame** and reused for all targets (cost: up to 3 traces per client per packet).
- **Target points** (at most `kMaxTargetPoints` = 10): the box is `absmin .. absmax` (players: the hull; items: P13o's ±16 × 0..16)
  swept to `+ v_target * L` (the axis-aligned union of the box now and the box at the lead), expanded by `margin` (cvar, default 8 u).
  Points: the centre of the **current** box, the head (`EyePosition()`, players only), the 8 corners of the swept expanded box.
  Order: centre, head, then corners. A slit (window, gap under a door) is caught by the centre or head; a corner peek by the corners.
- **Coherence:** the pair remembers `(lastViewer, lastPoint)` of the last clear trace and tries it first: a visible pair usually costs
  **1 trace** per recheck. A hidden pair costs the full `viewers × points` (at most 4 × 10 = 40).

### 4.3 Classification: `virtual int CBaseEntity::TF_OcclusionClass( void )`

| Class | Returns | Why |
|---|---|---|
| `CBaseEntity` (default) | `None` | brushes, NPCs, effects, beams: PVS only, as today |
| `CBasePlayer` | `Player` | the main target |
| (4.8) any light entity (`IsLightEntity`) | always sent | never culled, never inherits (4.8.1) |
| `CWeaponBox`, `CArmoury`, `CBasePlayerItem`, `CBasePlayerAmmo`, `CItem`, `CItemSoda`, `CCorpse` (`bodyque`) | `Item` | lying on the floor; a weapon in an inventory is never sent anyway |

A virtual (not a classname compare) keeps the per-call cost to one call. Values come from the pure enum `tf_occlusion::CullClass`.

### 4.4 Constants and cvars

Pure constants (`game_shared/weapons/tf_occlusion.h`, namespace `tf_occlusion`):

| Constant | Value | Meaning |
|---|---|---|
| `kDefaultMargin` | 8 u | expansion of the target box (tolerance) |
| `kMarginMin/Max` | 0 / 64 u | cvar clamp |
| `kDefaultLeadMax` | 0.5 s | look-ahead cap (engine `sv_maxunlag` is 0.5) |
| `kLeadMaxMin/Max` | 0 / 1 s | cvar clamp |
| `kLeadExtra` | 0.05 s | added to ping + lerp + recheck |
| `kMaxLerp` | 0.25 s | clamp of the client's `lerp_msec` |
| `kDefaultSidePeek` | 16 u | sideways viewer points (0 disables) |
| `kSidePeekMin/Max` | 0 / 32 u | cvar clamp |
| `kDefaultLinger` | 0.25 s | still sent after the last clear trace |
| `kLingerMin/Max` | 0.1 / 2 s | cvar clamp (never below the client's 0.1 s interpolation) |
| `kNearRadius` | 48 u | always sent (touching range for prediction) |
| `kMinLeadMove` | 4 u | below it no lead viewer point |
| `kRecheckVisible` | 0.1 s | recheck of a visible pair (linger covers it) |
| `kRecheckHiddenPlayer` | 0.05 s | recheck of a hidden player (one per packet at 20 Hz) |
| `kRecheckHiddenItem` | 0.2 s | recheck of a hidden item (static, cheaper) |
| `kMaxViewerPoints` / `kMaxTargetPoints` | 4 / 10 | |
| `kMaxTracesPerFrame` | 1024 | trace budget per server frame, then fail open |

Server cvars (registered in `TF_Occlusion_RegisterCvars`, called next to `TFRadar_RegisterCvars` in `server/game.cpp`; all
`FCVAR_SERVER`, read live each frame through `tf_occlusion::SanitizeParams`, an invalid value falls back to the default):

| Cvar | Default | Range | Purpose |
|---|---|---|---|
| `tf_anti_wallhack` | 1 | 0/1 | master switch; no effect in single-player or co-op |
| `tf_anti_wallhack_margin` | 8 | 0..64 u | tolerance around the target |
| `tf_anti_wallhack_lead_max` | 0.5 | 0..1 s | look-ahead cap |
| `tf_anti_wallhack_peek` | 16 | 0..32 u | sideways viewer points |
| `tf_anti_wallhack_linger` | 0.25 | 0.1..2 s | send after losing sight |
| `tf_anti_wallhack_debug` | 0 | 0..2 | 1: one `TFVIS` summary line per client per second (`at_aiconsole`); 2: also each change `TFVIS host=<n> ent=<i> <class> hidden->visible` |

The `TFVIS` summary: `TFVIS host=<n> sent=<players>/<items> culled=<players>/<items> traces=<t> cachehits=<c> budgethits=<b> lead=<L>`.

### 4.5 State and cache (`server/tf_occlusion.cpp`)

- `struct PairState { int serial; float nextCheck; float visibleUntil; uint8_t lastViewer; uint8_t lastPoint; }` (pure, in the header).
- Table `[maxClients][maxEntities]` allocated in `ServerActivate` (`TF_Occlusion_Reset( clientMax, gpGlobals->maxEntities )`), freed /
  cleared in `ServerDeactivate`. 32 × 2048 × 16 B = 1 MB worst case; 4 players × 1200 = 77 KB typical. `serial` = the target edict's
  `serialnumber`: a reused edict index resets its row (`tf_occlusion::BeginPair`).
- Per host per frame: `ViewState { int frame; Vector eye; Vector points[4]; int count; float lead; }`, written by
  `TF_Occlusion_SetView` from `SetupVisibility` **only on the main pass** (not when `pViewEntity` has `EF_MERGE_VISIBILITY`) so the portal
  recursion never overwrites it. The viewer points are built lazily on the first culled-class entity of that packet.
- `TF_Occlusion_StartFrame()` (from `StartFrame`, next to `g_TFRadar.Think()`) resets the frame's trace counter and emits the debug
  summary once per second.

### 4.6 Performance budget

Assumptions: a point trace through a small Tactical Force BSP costs about 1 to 3 µs (to be measured with `tf_anti_wallhack_debug 1`,
which logs traces per second); 20 packets per second per client; hidden recheck 0.05 s (every packet), items 0.2 s.

| Case | Pairs (players) | Traces / s, worst (every pair hidden, 40 each) | Typical (mixed, coherence) | CPU, worst at 2 µs |
|---|---|---|---|---|
| 4 players, 20 items | 12 + 80 | 12 × 20 × 40 + 80 × 5 × 40 = 25.6 k | about 3 k | 5 % of one core |
| 8 players, 30 items | 56 + 240 | 44.8 k + 48 k = 93 k | about 10 k | 19 % (capped: see below) |
| 16 players, 30 items | 240 + 480 | 192 k + 96 k | about 30 k | budget bound |

- The **per-frame cap** (`kMaxTracesPerFrame` 1024, about 1 to 3 ms) bounds the worst case at any player count; over the cap the
  remaining pairs are **sent** (fail open) and retried next packet, so the cost of an overload is a weaker cull, never a hitch and never a
  late pop-in. `budgethits` in the log shows when it happens.
- Viewer points: up to 3 traces per client per packet (negligible). Most real hidden pairs on a larger map fail the PVS first (no trace).
- The home use case (2 to 6 players) stays well under 5 %.

### 4.7 Module map

| Unit | Kind | Responsibility |
|---|---|---|
| `game_shared/weapons/tf_occlusion.{h,cpp}` (new) | pure (no engine calls), both DLLs through the existing `game_shared/weapons/*.cpp` glob (the P13o `tf_item_push` precedent) | constants, `CullClass`, params and their sanitising, look-ahead, viewer / target point generation, pair cache rules, coherence order, budget, activation rule |
| `server/tf_occlusion.{h,cpp}` (new) | server adapter | cvars, the pair table, the per-frame view state, traces, `TF_Occlusion_ShouldSend`, debug log, dev command |
| `server/client.cpp` | hooks | `SetupVisibility` -> `TF_Occlusion_SetView`; `AddToFullPack` -> `TF_Occlusion_ShouldSend`; `StartFrame` -> `TF_Occlusion_StartFrame`; `ServerActivate` / `ServerDeactivate` -> `TF_Occlusion_Reset` / `TF_Occlusion_Shutdown`; `CmdStart` stores `lerp_msec` |
| `server/cbase.h` + the overriding classes | classification | `virtual int TF_OcclusionClass( void )` |
| `client/tf_occlusion_selftest.cpp` (new) | dev self-test | `tf_occlusion_selftest` (pure module) |
| `client/tf_occlusion_dump.cpp` (new, `TF_DEV_TESTS`) or inside the self-test file | dev evidence | `tf_dev_vis_dump`: the client lists the entities in its current packet |
| (4.8) `game_shared/weapons/tf_occlusion_light.{h,cpp}` (new) | pure, both DLLs | the shadow-only tag, `IsLightEntity`, shadow points, the muzzle estimate for a hidden shooter |
| (4.8) `server/tf_occlusion_light.{h,cpp}` (new) | server | the shadow-light list and the per-player shadow points |
| (4.8) `client/render/gl_scene.cpp` (+ the one non-shadow draw-list walk) | client | shadow-only mark and skip; the hidden-shooter muzzle flash (`client/events/game_event_utils.cpp`) |

### 4.8 Lighting is not visibly affected (revised after human feedback, 2026-11-30; second revision the same day; approved)

The per-(host, player) decision becomes three-valued: **Full** (in sight, as 4.1), **ShadowOnly** (hidden, but his shadow falls where
the host can see, 4.8.3) or **Culled**. A hidden shooter's muzzle flash is rebuilt on the client from the gunfire event (4.8.4). Items
keep the two-valued rule (they carry no light and, lying flat, cast no visible shadow). Player flashlights: no special rule (Q11); a
Culled player's flashlight is not drawn until P13r removes the feature.

#### 4.8.1 Light entities are never culled, never inherit

`tf_occlusion_light::IsLightEntity( renderfx, effects )`: `renderfx` 71 (`kRenderFxDynamicLight`), 72 (`kRenderFxCinemaLight`) or
`effects & ( EF_PROJECTED_LIGHT | EF_DYNAMIC_LIGHT )`. Such an entity answers "send" before step 2 of 4.1, so the `MOVETYPE_FOLLOW`
inheritance can never hide a light that follows a culled player.

#### 4.8.2 (removed in the second revision: the flashlight proxy)

#### 4.8.3 Shadows: send "shadow only" (Q12 approved; `tf_anti_wallhack_shadows 1`)

- **Lights that can throw a hidden player's shadow into sight:** `env_dynlight` entities that are on and do not have `EF_NOSHADOW`
  (`SF_DYNLIGHT_NOSHADOW`), and projected lights with shadows. Player flashlights are not counted (removed by P13r). The server keeps a
  list (rebuilt at `ServerActivate`, toggles read live). Each light uses a conservative reach (its radius) and is treated as omni (a spot
  cone is ignored: more sends, never fewer). At most `kMaxShadowLights` (4) nearest lights per player. The sun is not a light here (Q13).
- **Shadow points, once per hidden player per 0.1 s (shared by all hosts):** for each light `L` within reach of the player's centre,
  for his centre, head and feet: one world trace from that point along `( point - L )` for `kShadowReach` (160 u); each hit, moved 2 u
  back toward the light, is a shadow point (at most 12).
- **Per host:** a Culled player becomes **ShadowOnly** when any shadow point is in the host's sight (viewer points of 4.2; same pair
  cache, recheck 0.1 s, linger 0.25 s).
- **What is sent:** the normal player state, then `state->renderfx = kRenderFxTfShadowOnly` (73; the player delta's `renderfx` has 8
  bits). The in-hand p_ (`weaponmodel`) and the back weapon (`playerclass` / `weaponanim`) stay, so his gun casts its shadow too.
- **Client:** `R_AddEntity` keeps a `renderfx 73` entity in `tr.draw_entities` with a shadow-only mark; every pass except the shadow
  passes (`gl_shadows.cpp`) skips it (main view, mirrors / reflections, minimap bake, any glow or decal pass). The back-weapon temporary
  entity already copies the player's `renderfx` (`tf_back_weapon_draw.cpp:467`), so it follows. The developer puts the skip in the one
  place the draw lists are walked for the non-shadow passes and lists it in the plan. A shadow-only shooter's flash comes from 4.8.4.
- **Trade-off (Q12, accepted by the human):** a cheating client can ignore the mark and draw him, so while his shadow falls where you
  can see, his exact position is exposed. `tf_anti_wallhack_shadows 0` is the strict rule (his shadow is missing).

#### 4.8.4 Muzzle flash of a hidden shooter (Q14 approved: shown, sprite and light)

- **Where:** the TF fire events (`client/events/*_fire_event.cpp`, through one helper `GameEventUtils::RemoteMuzzleFlash` in
  `client/events/game_event_utils.cpp`). They run on every client in the shooter's fat PHS (engine, Q3), whether or not the shooter is in
  the packet.
- **When:** the shooter is not the local player and the client does not draw him: not in the current packet
  (`curstate.messagenum != r_currentMessageNum`) or tagged shadow-only (`renderfx 73`). A drawn shooter keeps today's studio-event flash,
  so a flash is never doubled and never missing.
- **What:** the same three effects a drawn shooter's event 5001 makes, at the **muzzle estimate** `tf_occlusion_light::HiddenMuzzle( origin,
  angles, ducking )` = the eye (origin + view offset, the duck offset when `args->ducking`) + forward 24 u + right 6 u - up 4 u
  (`kHiddenMuzzleForward/Right/Down`, on the shooter's right like the tracer's eye fallback; tuned by eye against a visible shooter's
  flash on a screenshot pair): `HUD_MuzzleFlash` (the sprite; the flash type per weapon from `tf_occlusion_light::MuzzleFlashType`, the
  `terror.mdl` option of the weapon's player sequence set: pistols 10, SMGs 30, rifles 30 or 40, the M3 50), `DlightFlash` (the same 128 u,
  0.06 s light, **with shadows** for a hidden shooter so it never lights the visible side of a thin wall from behind) and `GunSmoke`.
  Whether the viewer sees it is decided by the renderer like any flash: the sprite is depth-tested, the light lights only what it reaches.
- **No extra leak:** the event already carries the shooter's origin and angles (Q3). No server change.
- **Sprite asset:** `HUD_MuzzleFlash` needs `models/m_flash1.mdl`, missing today for every shooter (Q16). P13q makes the hidden shooter
  identical to a visible one; the sprite appears for both once the asset exists.

#### 4.8.5 Cvars, constants and cost (added)

| Cvar | Default | Purpose |
|---|---|---|
| `tf_anti_wallhack_shadows` | 1 | 1: shadow-only send (C); 0: a hidden player's shadow is not drawn (A) |

Pure constants (`game_shared/weapons/tf_occlusion_light.h`): `kRenderFxTfShadowOnly` 73 (asserted above `kRenderFxCinemaLight` 72 and
below 256), `kShadowReach` 160, `kShadowSurfaceBack` 2, `kMaxShadowLights` 4, `kHiddenMuzzleForward` 24, `kHiddenMuzzleRight` 6,
`kHiddenMuzzleDown` 4. The `TFVIS` summary adds `shadowonly=<n>`.

Cost: shadows only for a hidden player near a shadow light: at most 12 traces per such player per 0.1 s, then at most 12 x 4 per pair,
inside the per-frame trace budget (over budget: the player is sent Full, never a missing shadow). With no `env_dynlight` on the map
(every Tactical Force map today) the cost is 0. The muzzle flash is client-side only (one short dlight with shadows per hidden shot).

## 5. Contract

### 5.1 Pure module `game_shared/weapons/tf_occlusion.h` (namespace `tf_occlusion`)

```cpp
enum class CullClass : int { None = 0, Player = 1, Item = 2 };

struct Params { float margin; float leadMax; float sidePeek; float linger; };
Params DefaultParams();
Params SanitizeParams( float margin, float leadMax, float sidePeek, float linger );	// clamp each; NaN / inf -> default

// activation (step 1 of 4.1); isPortalPass = hostflags & TF_HOSTFLAG_MERGE_VISIBILITY
bool Applies( bool enabled, int maxClients, bool multiplayer, bool coop, bool psetNull, bool isPortalPass, bool isHost );

float RecheckHidden( CullClass c );			// kRecheckHiddenPlayer / kRecheckHiddenItem; None -> 0
float LeadTime( float pingSeconds, float lerpSeconds, float recheckSeconds, float leadMax );	// clamped, negatives -> 0
float ClampLerp( float lerpMsec );			// msec -> s, clamped 0 .. kMaxLerp
bool IsNear( const Vector &eye, const Vector &absmin, const Vector &absmax );	// centre distance < kNearRadius

// unclipped viewer points: [0] = eye, then lead (if it moves >= kMinLeadMove), then eye -/+ right * sidePeek (if sidePeek > 0)
int ViewerPoints( const Vector &eye, const Vector &velocity, float yawDegrees, float lead, float sidePeek, Vector out[kMaxViewerPoints] );
// [0] = centre of the current box, [1] = head when hasHead, then the 8 corners of the swept box expanded by margin
int TargetPoints( const Vector &absmin, const Vector &absmax, const Vector &velocity, float lead, float margin,
	bool hasHead, const Vector &head, Vector out[kMaxTargetPoints] );

struct PairState { int serial; float nextCheck; float visibleUntil; uint8_t lastViewer; uint8_t lastPoint; };
bool BeginPair( PairState &s, int serial, float now );	// resets on a serial change; true when a recheck is due
bool CachedVisible( const PairState &s, float now );	// now < visibleUntil
void RecordClear( PairState &s, float now, float linger, int viewer, int point );	// visibleUntil = now + linger, nextCheck = now + kRecheckVisible
void RecordBlocked( PairState &s, float now, float recheckHidden );	// nextCheck = now + recheckHidden (visibleUntil kept: linger)
// the order to try: (lastViewer, lastPoint) first, then the rest row by row; index i -> (viewer, point)
void CoherentPair( int i, int viewers, int points, int lastViewer, int lastPoint, int &viewer, int &point );
bool TakeBudget( int &usedThisFrame, int cost, int maxPerFrame );	// false when it would exceed (fail open)
```

### 5.2 Server adapter `server/tf_occlusion.h`

```cpp
#define TF_HOSTFLAG_MERGE_VISIBILITY	(1<<1)	// = engine SVF_MERGE_VISIBILITY (engine/server/server.h)

void TF_Occlusion_RegisterCvars( void );
void TF_Occlusion_Reset( int maxClients, int maxEntities );	// ServerActivate
void TF_Occlusion_Shutdown( void );				// ServerDeactivate
void TF_Occlusion_StartFrame( void );				// StartFrame: trace counter, debug summary
void TF_Occlusion_SetView( edict_t *pClient, edict_t *pViewEntity, const Vector &viewOrigin );	// SetupVisibility, main pass only
bool TF_Occlusion_ShouldSend( edict_t *ent, CBaseEntity *pEntity, edict_t *host, int hostflags, const unsigned char *pSet );
```

Other signatures: `virtual int CBaseEntity::TF_OcclusionClass( void ) { return (int)tf_occlusion::CullClass::None; }` (overrides listed
in 4.3); `float CBasePlayer::m_flTfLerpSeconds` (not saved: runtime only, set every `CmdStart`).

Dev only (`TF_DEV_TESTS`): server command `tf_test_vis <client#>` prints, at that client's next packet, one line per player and item:
`TFVIS test host=<n> ent=<i> class=<player|item> pvs=<0|1> near=<0|1> result=<sent|culled|budget> traces=<t>`. Client command
`tf_dev_vis_dump` prints `TFVISCL packet=<parsecount> ent=<i> model=<name> player=<0|1>` for each entity whose `curstate.messagenum` is the
current one (from `r_currentMessageNum`, `client/entity.cpp:116`), which is the evidence that the entity is **absent from the client's
packet**. (4.8) Both also print `renderfx` (73 shadow only), and `tf_test_vis` prints `result=<sent|shadowonly|culled|budget>`.
Dev only (4.8): server command `tf_test_dynlight [radius]` spawns a shadow-casting `env_dynlight` at the host's aim point (no Tactical
Force map has one).

### 5.3 (4.8) Pure module `game_shared/weapons/tf_occlusion_light.h` (namespace `tf_occlusion_light`)

```cpp
constexpr int kRenderFxTfShadowOnly = 73;		// player state: draw into shadow maps only
enum class Decision : int { Culled = 0, ShadowOnly = 1, Full = 2 };

bool IsLightEntity( int renderfx, int effects );			// 71, 72, EF_PROJECTED_LIGHT, EF_DYNAMIC_LIGHT
Vector ShadowSurfacePoint( const Vector &hit, const Vector &light, float back );	// hit moved `back` units toward the light
Vector HiddenMuzzle( const Vector &origin, const Vector &angles, bool ducking );	// the muzzle estimate of 4.8.4
int MuzzleFlashType( int weaponId );					// the terror.mdl option of the weapon's sequence set; 10 when unknown
```

Server (`server/tf_occlusion_light.h`): `int TF_Shadow_Points( CBasePlayer *p, Vector out[12] )` (cached 0.1 s),
`void TF_ShadowLights_Rebuild( void )` (`ServerActivate`). `TF_Occlusion_ShouldSend` returns a `tf_occlusion_light::Decision` for players (the
caller writes `renderfx 73` for ShadowOnly). Client: `void GameEventUtils::RemoteMuzzleFlash( int entIndex, const Vector &origin,
const Vector &angles, bool ducking, int weaponId )`.

## 6. Files to create / change

Fork (`game/primext`, branch `tf/p13q-anti-wallhack-visibility`):
- `game_shared/weapons/tf_occlusion.h`, `game_shared/weapons/tf_occlusion.cpp` (new, pure)
- `server/tf_occlusion.h`, `server/tf_occlusion.cpp` (new); `server/CMakeLists.txt` (add `tf_occlusion.cpp` next to `tf_radar.cpp`)
- `server/client.cpp` (`SetupVisibility`, `AddToFullPack`, `StartFrame`, `ServerActivate`, `ServerDeactivate`, `CmdStart`)
- `server/game.cpp` (register the cvars)
- `server/cbase.h` (virtual), `server/player.h` (override, `m_flTfLerpSeconds`), `server/weapons.h` (`CBasePlayerItem`,
  `CBasePlayerAmmo`, `CWeaponBox` overrides), `server/items.h` (`CItem`), `server/entities/item_sodacan.h`,
  `server/entities/armoury_entity.h`, `server/world.cpp` (`CCorpse`)
- `client/tf_occlusion_selftest.cpp` (new, `TF_DEV_TESTS`, command `tf_occlusion_selftest` and `tf_dev_vis_dump`), `client/CMakeLists.txt`,
  and the registration call next to `Minimap_RegisterSelfTest`
- (4.8) `game_shared/weapons/tf_occlusion_light.h`, `.cpp` (new, pure); `server/tf_occlusion_light.h`, `.cpp` (new; `server/CMakeLists.txt`);
  `client/render/gl_scene.cpp` (`R_AddEntity`: shadow-only mark) and the non-shadow draw-list walk the developer identifies;
  `client/events/game_event_utils.{h,cpp}` (`RemoteMuzzleFlash`) and the fire events that call it; `client/entity.cpp` (expose
  `DlightFlash` / `HUD_MuzzleFlash` to the helper, a shadow flag on `DlightFlash`)
- `TACTICAL_FORCE.md`: new section "Anti-wallhack (P13q)": the rule, the classes, cvars, the `TFVIS` lines, the accepted leaks (Q2, Q3,
  Q10, Q13, Q16), the lighting rules of 4.8 and their trade-off, the dev commands

hl (branch `features/p13q-anti-wallhack-visibility`): the `game/primext` gitlink bump, `plans/.../p13q-anti-wallhack-visibility/`
(implementation plan, evidence logs, screenshots kept small). No content, FGD, data-file or script change.

## 7. Tests

### 7.1 Pure self-test `client/tf_occlusion_selftest.cpp`, command `tf_occlusion_selftest` (prints `N passed, M failed`)

- `TestApplies`: off for `enabled` 0, `maxClients` 1, not multiplayer, co-op, `psetNull`, portal pass, `isHost`; on for MP + enabled.
- `TestSanitize`: in-range values kept; each of margin, leadMax, sidePeek, linger clamped at both ends; NaN and inf -> default; linger
  never below 0.1.
- `TestLeadTime`: ping 0, lerp 0.1, recheck 0.05 -> 0.2; ping 0.3, lerp 0.1, recheck 0.05 -> 0.5 (cap); leadMax 0 -> 0; negative ping ->
  treated as 0. `ClampLerp`: -5 -> 0, 100 -> 0.1, 1000 -> 0.25. `RecheckHidden` for each class.
- `TestIsNear`: 47 u -> true, 49 u -> false (from the box centre).
- `TestViewerPoints`: still viewer, peek 0 -> 1 point (eye); moving 250 u/s with lead 0.2 -> 2 points, lead point = eye + 50 u along the
  velocity; velocity under `kMinLeadMove` / lead -> no lead point; peek 16 at yaw 0 -> points at eye ∓ 16 along Y (right = -Y at yaw 0);
  yaw 90 rotates them.
- `TestTargetPoints`: still player hull, margin 8 -> 10 points, corners at absmin - 8 / absmax + 8, [0] the centre, [1] the head;
  `hasHead` false -> 9 points; moving +X 250 u/s lead 0.2 -> the corners' max x = absmax.x + 50 + 8, min x unchanged; item box ±16 × 0..16.
- `TestPairCache`: a new serial resets and is due; `RecordClear` -> visible until now + linger, not due before `kRecheckVisible`;
  `RecordBlocked` within the linger -> still visible (linger); after the linger -> hidden; due again after `recheckHidden`; a serial change
  mid-linger resets to hidden and due.
- `TestCoherentOrder`: index 0 -> (lastViewer, lastPoint); the sequence visits each (viewer, point) exactly once for 1×1, 2×9, 4×10;
  a `lastPoint` out of range -> plain row order.
- `TestBudget`: `TakeBudget` true up to the limit, false at limit + 1 and leaves the counter unchanged.

(4.8) In the same command, `tf_occlusion_light` tests:
- `TestLightTags`: 73 differs from 71, 72 and from every `kRenderFx*` value in `common/const.h`, fits 8 bits; `IsLightEntity` true for
  71, 72, `EF_PROJECTED_LIGHT`, `EF_DYNAMIC_LIGHT`, false for 0 and 73.
- `TestShadowSurfacePoint`: moved 2 u toward the light; a light on the point itself -> the point.
- `TestHiddenMuzzle`: yaw 0 pitch 0 standing -> eye + (24, -6, -4) (right is -Y at yaw 0); ducking uses the duck view offset; yaw 90
  rotates the offsets.
- `TestMuzzleFlashType`: one value per registered weapon (10 for the pistols, 50 for the M3), 10 for an unknown id.

Branch coverage of the pure modules: every function's branches above (>= 80 %).

### 7.2 In-game checks (logged evidence; `TF_DEV_TESTS` dev build plus a release build)

1. Clean x64 build of the game (`scripts\build-game.bat`), all existing self-tests still pass, `tf_occlusion_selftest` passes.
2. Single-player `fy_dust_c11`: `tf_anti_wallhack_debug 1` logs no `TFVIS` traces (inactive); NPC-free map loads; no `Host_Error`.
3. Listen server (`+maxplayers 4`) plus a second client on the same machine. With `tf_test_tp` put client 2 behind a solid wall in the
   host's PVS; drop a weapon (`tf_test_drop`) behind the wall.
   - On the host: `tf_dev_vis_dump` lists neither client 2 nor the weaponbox; `tf_test_vis 1` shows `pvs=1 result=culled` for both.
   - Step to where they are in sight: both listed (`result=sent`); screenshot pair (behind the corner, stepping out) shows no visible
     late pop-in at local ping.
   - `tf_anti_wallhack 0`: both listed again from behind the wall (live, no map reload); back to 1: culled again.
   - Glass: behind a transparent `func_wall` (or a grate) client 2 is sent and visible.
   - The back weapon and the p_ of client 2 appear together with him (screenshot).
   - P13o: shooting the visible weaponbox still pushes it; P13p: a re-sent box is drawn flat.
4. `developer 2`, `tf_anti_wallhack_debug 1`: one `TFVIS` summary per client per second; record traces/s and budgethits (expect 0).
5. No `Host_Error`, no `SZ_GetSpace` overflow, no `TFBACK` / `TFRADAR` error in either log.
6. (4.8) Lighting, same listen server, each as a **screenshot pair at the same spot with `tf_anti_wallhack 0` and 1**, judged by eye
   (the visual-tuning rule):
   - `tf_test_dynlight` placed so client 2 (hidden) throws a shadow onto the floor the host sees: the shadow is in both shots; the host
     dump shows client 2 with `renderfx 73`, and client 2's model, p_ and back weapon are not drawn in the main view. With
     `tf_anti_wallhack_shadows 0` he is absent (and the shadow too, as documented).
   - An `env_dynlight` following nothing and one far from any player are lit in both shots (light entities never culled).
   - Client 2 fires from behind a corner at a wall the host sees: the flash light and smoke show on the host where a visible shooter's
     would; with client 2 in view, exactly one flash per shot (no double). A pistol, an SMG, a rifle and the M3. A thin wall between
     the hidden muzzle and the host stays dark on its visible side.
   - Before P13r only: `mp_flashlight 1`, client 2 hidden with his flashlight on: not drawn for the host (Q11, recorded, not a failure).
   - `tf_anti_wallhack_debug 1`: the `shadowonly` count in the summary; traces per second recorded.

### 7.3 Existing tests that must change

None.

## 8. Risks

| Risk | Mitigation |
|---|---|
| Late pop-in on a peek at high ping (the peeker sees the defender a little later than without P13q) | look-ahead includes ping + lerp + recheck; sideways peek points; margin; cvars to widen; `tf_anti_wallhack 0` restores today's behaviour live |
| A visible target culled by a wrong occluder (an opaque-rendered but see-through brush) | only `kRenderNormal` brushes occlude; a mapper's transparent texture on a normal-rendermode `func_wall` (alpha-tested `{` texture with `kRenderNormal`) would occlude: documented in `TACTICAL_FORCE.md`; maps should use `kRenderTransAlpha` (they must anyway for the transparency to draw) |
| CPU on many players | pair cache, coherence, PVS first, per-frame cap with fail open, debug summary |
| Flicker at a doorway costs baseline deltas | linger 0.25 s and the visible recheck 0.1 s |
| The portal pass leaks (Q10), sounds and events leak (Q2, Q3) | documented as accepted; no TF MP map uses portals |
| Merge conflicts with P13o / P13p / P13r in `client.cpp` | P13q lands after P13p and inserts one call between existing blocks |
| A new culled class forgotten (a future grenade, a dropped C4) | the virtual is the single place; `TACTICAL_FORCE.md` says a new world item overrides it |
| (4.8) A cheating client ignores the shadow-only mark and draws the player | accepted trade-off (Q12); only while his shadow falls in sight; `tf_anti_wallhack_shadows 0` for the strict rule |
| (4.8) The rebuilt muzzle flash sits a few units off a visible shooter's | constants tuned by eye on a screenshot pair; the flash lives 0.06 s |
| A hidden player's flashlight not drawn until P13r | accepted (Q11); only with `mp_flashlight 1`; P13r removes the feature |
| (4.8) A future PrimeXT `renderfx` value 73 | the self-test asserts it differs from every `kRenderFx*` in `common/const.h` |
| (4.8) A shadow-only player still drawn by some pass (mirror, minimap bake, decals) | the skip is in the one list walk; the test pair shows no model in the main view; mirrors are not used in TF maps |
| (4.8) Sun shadows lost when a player turns on `r_sun_allowed` | Q13; documented |

## 9. Done when

`tf_occlusion_selftest` and every existing self-test pass; a clean x64 build; the logged single-player run and the listen-server run of
7.2 (with `tf_dev_vis_dump` / `tf_test_vis` output and the screenshots) show hidden players and items absent from the client's packet,
present in sight and with `tf_anti_wallhack 0`; (4.8) the lighting screenshot pairs of 7.2 item 6 show the same lighting with
`tf_anti_wallhack` 0 and 1 and the human approves them; `TACTICAL_FORCE.md` updated; no engine, `delta.lst` or content change; conventions met
(fork PR, tag, hl gitlink PR).
