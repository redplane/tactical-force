# P15e — Bomb sites, planting, the planted bomb, defusing, the explosion: architecture design

- **Task:** P15e (`plans/2026-11-30_2026-12-04/p15e-bomb-plant-defuse/`). Feature ID **F15.5**.
- **Depends on:** **P15d** (`weapon_c4`, `C4_PLANTED_MODEL`, the sounds and glow sprite), **P15c** (teams), **P15b** (mode). Fork branch
  `tf/p15e-bomb-plant-defuse` from P15d's tag; hl branch `features/p15e-bomb-plant-defuse`.
- **Status: READY after P15d.** No question of its own: every value below is Counter-Strike's ([RGD]) or the human's answers of 2026-12-03:
  **no defuse kit** (P15f Q-F4: defusing always takes the no-kit 10 s), **multiplayer only** (P15f Q-F1), **no voices** (P15f Q-F6, applied to
  the CS radio lines too), and the **bomb-visibility rule** (new requirement, section 3.9; the radar part is P15i).
- **Author:** architect agent, 2026-12-03. Code at `tf-base-110`.
- **References** (no local CS source exists; public reference fetched 2026-12-03): **[RGD]** ReGameDLL_CS
  `1f16a7f25c14225931f8df1abc51f68d18ded839`:
  - `wpn_shared/wpn_c4.cpp:106-283` (`CC4::PrimaryAttack`: zone + ground checks, 3 s arming, freeze, `C4_DROP` 0.75 s before the end, cancel),
    `:285-320` (idle cancels arming when Fire is released);
  - `ggrenade.cpp:1266-1332` (`ShootSatchelCharge`: toss, bbox (-3,-6,0)-(3,6,8), yaw = planter yaw - 90, blow time = now + `mp_c4timer`),
    `:1403-1596` (`C4Think`: beep waves, blink, blow, defuse progress), `:1023-1216` (`DefuseBombStart` / `DefuseBombEnd`: 10 s, 5 s with kit,
    `NEXT_DEFUSE_TIME` 0.5 s, on-ground rule, +3 frags), `:1219-1263` (`Use`: CT only, one defuser), `:99-200` (`Explode2`: shake, effects,
    `RadiusDamage( m_flBombRadius )`, `SUB_UseTargets` of the site);
  - `basemonster.cpp:553-559` (radius = damage x 3.5, linear falloff: 500 damage reaches 1750 u); `mapinfo.cpp:60-95` (`info_map_parameters`
    `bombradius`, default 500); `triggers.cpp:1949-1975` (`func_bomb_target` touch signals the zone for a C4 carrier; its `Use` fires `target`);
    `player.cpp:7135-7139` (`info_bomb_target`: zone = within 256 u); `game.cpp:31` (`mp_c4timer` 45); `multiplay_gamerules.cpp:278-315`
    (clamps 10..90); `multiplay_gamerules.cpp:1640-1655` (`CheckMapConditions`).

## 1. Goal

In bomb defuse a Rebel holding the C4 inside a bomb site, on the ground, holding Fire for 3 s plants it; the planted bomb beeps faster and
faster and explodes after `mp_c4timer` seconds (500 damage, 1750 u, everyone) unless a Special Force player defuses it by holding Use on it
for 10 s; a Special Force client never receives the bomb's position unless a Special Force player can see it. Multiplayer only (a
single-player `de_` map runs the classic rules, P15b 3.1).

## 2. Findings (TF today)

- `func_bomb_target` and `info_bomb_target` are inert `CTFMapMarker`s (`server/entities/tf_map_markers.cpp:33-34`, P9); the client minimap reads the
  BSP entity lump for the site letters (`client/minimap_markers.cpp:264-271`), independent of the server classes.
- No `info_map_parameters` class exists (the CS key `bombradius` is ignored today).
- No progress bar HUD and no "frozen while acting" speed state exist; `tf_speed` computes max speed from weapon weight.
- Anti-wallhack: `TF_OcclusionClass()` per entity class; a new world item overrides it (TACTICAL_FORCE.md P13q).
- `de_dust2_cz` (the test map, P14a) has two `func_bomb_target` brushes and a SyPB waypoint file.

## 3. Design

### 3.1 Bomb sites

| # | Decision |
|---|---|
| S1 | `func_bomb_target` -> new `CBombTarget` (`server/entities/tf_bomb_target.cpp`): `InitTrigger` (solid trigger, brush model, not drawn), touch by a player carrying `weapon_c4` sets `pl->m_tfBombZoneUntil = now + 0.1` and `pl->m_hTfBombSite = this` (CS signals are per frame). `Use` -> `SUB_UseTargets` (its `target` fires when the bomb planted there explodes). |
| S2 | `info_bomb_target` -> `CBombTargetPoint`: point entity; in `CBasePlayer::PreThink` a C4 carrier within **256 u** of one is in its zone (same fields). `func_bomb_target` wins when a map has both (CS order). |
| S3 | `info_map_parameters` -> `CMapInfo`: key `bombradius` (int, clamped to 1..2048, default 500); `buying` read and ignored (logged once). |
| S4 | `info_tf_objective` stays a `CTFMapMarker`. Outside bomb defuse the site entities never exist (P15b 3.5 removes them at map start) and the radar hides their badges (P15b 3.5), so S1-S3 run only in bomb defuse; `CBombTarget` / `CBombTargetPoint` also remove themselves on an SP-save restore outside bomb defuse. |
| S5 | At level start (`CBombDefuseMode::OnLevelStart`): count sites; `TFBOMB sites=<n> kind=brush|point radius=<r>`; with none: `TFBOMB map has no bomb target` (planting is then impossible: every attempt prints the "bomb site" text). |

### 3.2 Planting (server; `tf_bomb::PlantStep`, called by `CC4WeaponContext::PrimaryAttack` on the server)

Pure decision `tf_bomb_rules::PlantDecide( state, inZone, onGround, fireHeld, now )` -> `Start | Continue | DropAnim | Plant | Cancel(reason) | RefuseZone | RefuseGround`:

| Situation | Result ([RGD] wpn_c4.cpp) |
|---|---|
| not arming, not in zone | text "C4 must be planted at a bomb site", next attack +1.0 s |
| not arming, airborne | text "C4 must be planted on the ground", +1.0 s (ground = `FL_ONGROUND`, or a trace 8192 down hits and vertical speed is 0: the ReGameDLL fix) |
| not arming, in zone, on ground, **Rebel** (mode check) | **start**: armed-at = now + 3.0, v_ anim `C4_ARM`, third-person `PLAYER_ATTACK1`, the player is frozen (D-F), progress bar 3 s, log `TFBOMB plant start` |
| arming, still valid, now >= armed-at - 0.75 | v_ anim `C4_DROP` once, third-person hold pose |
| arming, still valid, now >= armed-at | **plant** (3.3), the weapon is removed from the player (`RemovePlayerItem`, then `GetNextBestWeapon`), the carrier's body back to 0 |
| arming and (left the zone, or airborne, or **Fire released** — checked in `WeaponIdle`, CS `:285-300`) | cancel: text "Arming cancelled" (left zone / released) or "must be on the ground", next attack +1.5 s, unfreeze, bar hidden, v_ back to draw (after the drop anim) or idle; log `TFBOMB plant cancel why=left-zone|airborne|released` |
| a non-Rebel holds the C4 (classic mode, `give c4`) | text "Bomb planting is only in bomb defuse" (classic) / never happens in bomb defuse (P15d D3) |

D-F **Freeze:** while arming or defusing, the player's max speed is 1 u/s (CS `SET_CLIENT_MAXSPEED( 1 )`), through a new `tf_speed` input
(`CBasePlayer::m_tfActionFreeze`) so the P11p speed code and prediction agree; jumping still breaks it (airborne cancels).

### 3.3 The planted bomb (`tf_planted_c4`, `server/entities/tf_planted_c4.{h,cpp}`, class `CPlantedC4`)

| # | Decision ([RGD] ggrenade.cpp) |
|---|---|
| B1 | Created at the planter's origin, `MOVETYPE_TOSS` (falls to the floor), `SOLID_BBOX` (-3,-6,0)-(3,6,8), yaw = planter yaw - 90, owner = planter, site = the planter's current site. Model `C4_PLANTED_MODEL`; the client lays it down with the weapon's ground row by giving the entity the same `iuser2 = tf_ground_weapon::MakeTag( WEAPON_C4 )` a dropped C4 has (P13p path, no new client code). Saved in SP (datadesc of every field). |
| B2 | Blow time = plant time + `mp_c4timer` (clamped 10..90 at read, [RGD] multiplay_gamerules.cpp:306-315). |
| B3 | **Beeps:** CS schedule: the first wave starts at the plant, the wave interval starts at `timer / 4` in **integer** division (`float( m_iC4Timer / 4 )`, [RGD] ggrenade.cpp:1308: 11 s for 45) and is multiplied by 0.9 after each wave; waves 1-5 switch to `beep1_c4` .. `beep5_c4` with attenuation 1.5, 1.0, 0.8, 0.5, 0.2; a beep every 1.4 s (`CHAN_VOICE`). Pure: `tf_bomb_rules::BeepWaveAt( elapsed, timer )`. |
| B4 | **Blink:** every 2 s a `TE_GLOWSPRITE` (glow_c4.spr, z + 5, life 0.1 s, scale 0.3, brightness 255), sent `MSG_ONE` **only to clients allowed to know the bomb's position (3.9) whose last anti-wallhack decision for the bomb was "sent"** (P13q helper `TF_Occlusion_WasSent( client, ent )`; with `tf_anti_wallhack 0`: the 3.9 rule alone, clients in the bomb's PVS). |
| B5 | **Entity culling:** `CPlantedC4::TF_OcclusionClass()` returns the world-item class (P13q per-client culling), **and** `AddToFullPack` applies the 3.9 team rule first, **independent of `tf_anti_wallhack`**: a client not allowed to know the bomb position is never sent the entity. Beeps, plant / disarm sounds and the blink follow 3.9 (they are **not** the P13q accepted sound leak any more). The `TFBomb` HUD message carries no position. |
| B6 | **Explosion** at blow time (the explosion effects, sound and shake go to every client through the PVS / PAS as any explosion: at that moment the bomb stops existing and the round ends, so its position is no longer hidden; stated here as the one exception to 3.9), unless a defuse has completed (ReGameDLL fix: a defuse that completes first wins; a defuse still running at blow time is cut and the bomb explodes): `RadiusDamage` damage = `bombradius` (500), radius = damage x 3.5 (1750), linear falloff, `DMG_BLAST`, attacker = planter (nullptr -> world), **hits everyone, friendly fire setting ignored** (CS); screen shake (amplitude 25, frequency 150, 1 s, radius 3000); the TF explosion temp entities used by grenades (fireball, smoke, decal) at CS sizes; `explode_c4` at `ATTN_NONE`; the site's `target` fires; planter +3 frags (CS `give_c4_frags`); notify the mode `OnBombExploded`; the entity is removed 3 s later. |
| B7 | **Out of the world / in water:** if the bomb leaves the world it is put back at its plant origin and dropped to the floor (ReGameDLL fix), never removed; water does not stop it (the CS bug "infinite round" avoided). |

### 3.4 Defusing

| # | Decision ([RGD] ggrenade.cpp:1023-1263) |
|---|---|
| F1 | `CPlantedC4::ObjectCaps` = `FCAP_CONTINUOUS_USE`; `Use` from a **Special Force** player who is on the ground starts the defuse (others: nothing; airborne: text "must be on the ground to defuse"). Only one defuser at a time; the defuser keeps it going by holding Use (each `Use` extends `nextDefuse = now + 0.5`). |
| F2 | Duration **10 s** (no defuse kit: human 2026-12-03, P15f Q-F4; CS's 5 s kit time is noted for a later task, not built); start text "Defusing the bomb"; `disarm_c4` routed by 3.9 (the defuser's team counts as seeing the bomb while a defuse runs); frozen (D-F); progress bar. |
| F3 | Cancel when Use is released for 0.5 s, the defuser is airborne, dies, or the blow time is reached first: unfreeze, bar hidden, log `TFBOMB defuse cancel why=released|airborne|died|time`. |
| F4 | Success: beeps stop (`SND_STOP` on the current beep), `disarmed_c4` on the defuser, defuser +3 frags, notify the mode `OnBombDefused`, the bomb stays as a dead model (not defusable again, no blink) until P15f's round cleanup (or 30 s when P15f is absent). |
| F5 | **No defuse kit** in this sprint: no `m_tfHasDefuser`, no kit command, `DefuseDuration()` takes no argument. |

### 3.5 Mode wiring

`CBombDefuseMode` gains `OnBombPlanted( planter, site )`, `OnBombDefused( defuser )`, `OnBombExploded()`: in this task they only log and send the
`TFBomb` message; P15f turns them into round ends. A planted bomb in the classic mode cannot exist (planting is refused there).

### 3.6 Messages

| Message | Payload | Sent |
|---|---|---|
| `TFBarTime` (new) | short seconds (0 = hide) | `MSG_ONE` to the planter / defuser at start, 0 on cancel / finish. Client: a thin bar bottom-centre (new `CHudProgressBar`, `client/hud_progress_bar.cpp`), size and colour by eye on screenshots. |
| `TFBomb` (new, consumed by P15g) | byte state (0 none, 1 planted, 2 defused, 3 exploded), short elapsed x 10 (tenths of a second since the plant), byte timer seconds; **no position** | `MSG_ALL` on plant, defuse, explosion; `MSG_ONE` in `InitHUD` while a bomb is planted (late joiner); state 0 on round cleanup (P15f) and level start. |
| `TFBombSnd` (new) | byte sound (0 beep1 .. 4 beep5, 5 plant, 6 disarm, 7 disarmed), coord x y z, byte volume, byte attenuation x 64 | `MSG_ONE` (unreliable for beeps, reliable for the others) **only to clients allowed by 3.9**; the client plays it at that point (`EV_PlaySound`, channel `CHAN_VOICE` for beeps, `CHAN_ITEM` otherwise), so a client that is not allowed gets neither the sound nor its origin. Replaces `EMIT_SOUND` (which goes to the whole PAS). |
| center text | "The bomb has been planted!", "The bomb has been defused!" | `HUD_PRINTCENTER` to all (plain text: TF has no CS titles.txt). |
| radio | **none** | The human chose no voices (P15f Q-F6, 2026-12-03); the architect applies it to the CS `bombpl` / `bombdef` radio lines too, so nothing is imported for them. The plant is announced by the center text and the P15g notification. |

### 3.7 Single-player (human decision 2026-12-03: bomb defuse is multiplayer only)

A recorded exception to the SP/MP parity rule. In SP the mode is always classic (P15b 3.1), so the bomb sites have no logic, there is no
plant (`give c4` then Fire prints "Bomb planting is only in bomb defuse", 3.2), no planted bomb and no defuse. Bomb-site brushes stay inert
triggers (the minimap still shows their letters). To practise alone, run a one-player listen server (`scripts\run.bat x64 +maxplayers 2
+map de_dust2_cz`); the test build adds `tf_dev_bomb_plant [a|b|here]` (an owner-less bomb at a site's centre or at the host's feet, as if a
Rebel planted it; refused outside bomb defuse) and `jointeam 2` to defuse it.

### 3.8 Logs (both builds)

`TFBOMB sites=`, `TFBOMB map has no bomb target`, `TFBOMB plant start player=<n> site=<entindex>`, `TFBOMB plant cancel why=`,
`TFBOMB planted player=<n> site=<n> timer=<s> at=<x y z>`, `TFBOMB defuse start player=<n> left=<s>`, `TFBOMB defuse cancel why=`,
`TFBOMB defused player=<n> left=<s>`, `TFBOMB exploded damage=<d> radius=<r> hurt=<n> killed=<n>`.

### 3.9 Who may know where the bomb is (new requirement, human 2026-12-03)

"The bomb" is: the C4 carried by a Rebel, a dropped C4 (a weaponbox holding `weapon_c4`, P15d D7, or a map C4), and the planted bomb.
`server/tf_bomb_vis.{h,cpp}` computes, every 0.1 s and on every bomb event, one answer per team: `KnowsBomb( team )`.

| Client | Allowed to know the bomb's position |
|---|---|
| Rebel (alive or dead) | **always** (CS: the Terrorists always see the bomb on their radar) |
| Special Force (alive or dead) | only while **at least one living Special Force player sees it**: the radar's own spotting test `CTFRadar::IsSpottedBy( viewer, target )` (view cone `tf_radar_fov`, clear line of sight; target point = the planted bomb's or the weaponbox's origin + 4 u, or the carrier as a player) is true for some living SF player; also true while a SF player is defusing it. No linger: the moment nobody sees it, the next message stops. |
| Unassigned (before the first team join) | never |

Every path that could carry the position follows the rule: the entity send in `AddToFullPack` (B5: planted bomb and dropped C4, always on in
bomb defuse, even with `tf_anti_wallhack 0`), `TFBombSnd` (beeps, plant, disarm, disarmed), the blink (B4), and the radar entries (P15i).
The carrier is a player: he is sent or culled as any player (P13q), and his pack (body 1, P15d D4) is only visible when he is; the C4 in his
hands or on his back has no entity of its own. Not position data: `TFBomb` (state and timer only), the center texts. The explosion is the
stated exception (B6). Classic mode: the rule is off (no teams); P13q alone decides, as for any weapon.

This replaces the earlier note "its beeps are sounds (P13q's accepted leak)": that note let every client in the PAS hear the beep at the bomb's
position, which would leak the bomb to Special Force; beeps now go only to allowed clients.

Pure part (`game_shared/tf_bomb_rules`): `KnowsBomb( team, anySfSees, sfDefusing )`. Log (developer 2): `TFBOMBVIS sf=<0|1> why=<seen|defusing|hidden>
kind=<carried|dropped|planted>` on each change.

## 4. Database / API / environment

Database: none. API: none. **Settings:** `mp_c4timer` (server, default 45, clamped 10..90 at read, both builds; the CS name, which the human's TFM
plugin also reads). Map keys: `info_map_parameters.bombradius`. No environment variables (no import rows: the C4 sounds and sprite are P15d's). No secrets.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/tf_bomb_rules.{h,cpp}` | new pure rules (contract 7). |
| `server/entities/tf_bomb_target.{h,cpp}` | `CBombTarget`, `CBombTargetPoint`, `CMapInfo`. |
| `server/entities/tf_map_markers.cpp` | drop the two bomb classes (keep `info_tf_objective`). |
| `server/entities/tf_planted_c4.{h,cpp}` | `CPlantedC4`. |
| `server/tf_bomb.{h,cpp}` | `tf_bomb::PlantStep`, cvar `mp_c4timer`, the test commands, `RegisterCvars`. |
| `server/weapons/weapon_c4.cpp`, `game_shared/weapons/c4.cpp` | call `PlantStep`; cancel on release in `WeaponIdle`; precache the P15d sounds and the glow sprite. |
| `server/player.{h,cpp}` | `m_tfBombZoneUntil`, `m_hTfBombSite`, `m_tfActionFreeze` (+ datadesc), the `info_bomb_target` radius check in `PreThink`. |
| `game_shared/weapons/tf_speed.{h,cpp}` | the freeze input (D-F). |
| `server/tf_occlusion.{h,cpp}` | `TF_Occlusion_WasSent( client, ent )` (B4). |
| `server/gamerules/tf_mode.cpp` | `OnBombPlanted` / `Defused` / `Exploded`, `OnLevelStart` site count. |
| `server/user_messages.{h,cpp}`, `client/hud.h`, `client/hud_progress_bar.cpp` (new), `client/hud_msg.cpp` | `TFBarTime`, `TFBomb` registration (client handler of `TFBomb` stores the state for P15g). |
| `client/tf_bomb_selftest.cpp` (new) | tests. |
| `TACTICAL_FORCE.md` | "Bomb defuse: sites, plant, defuse, explosion (P15e)". |
| `server/tf_bomb_vis.{h,cpp}` (new) | 3.9: per-team answer, cached per 0.1 s; used by `AddToFullPack`, `TFBombSnd`, the blink and P15i's radar. |
| `server/client.cpp` (`AddToFullPack`) | the 3.9 check for the planted bomb and a dropped C4, before the P13q decision. |
| `server/tf_radar.{h,cpp}` | `IsSpottedBy` made callable from `tf_bomb_vis` (a free function), no behaviour change. |
| `client/hud_msg.cpp` | `TFBombSnd` handler (plays the sample at the point). |

## 6. Tests to define (`client/tf_bomb_selftest.cpp`, command `tf_bomb_selftest`, `TF_DEV_TESTS`)

| Test | Branches |
|---|---|
| `TestPlantDecide` | every row of the 3.2 table: refuse zone, refuse ground, start, continue, drop-anim exactly once at armed-at - 0.75, plant at armed-at, cancel left-zone / airborne / released, non-Rebel refusal. |
| `TestTimerClamp` | 45 -> 45; 5 -> 10; 200 -> 90; NaN / negative -> 45 (default). |
| `TestBeepWaves` | timer 45: waves start at 0, 11, 20.9, 29.81, 37.829 s (interval 11 = 45 / 4 in integer division, x 0.9 each wave), file and attenuation per wave, wave 5 kept to the end; beeps every 1.4 s from 0.5 s; timers 10 (interval 2) and 90 (interval 22). |
| `TestDefuseTime` | 10 s always (`DefuseDuration()`); `DefuseDecide`: start only for SF on ground; extend on Use; cancel released (> 0.5 s gap), airborne, died, time; success at the end; second defuser ignored. |
| `TestBlastDamage` | radius = 3.5 x damage; damage at 0 = 500, at 875 u = 250, at 1750 u = 0, beyond = 0; `bombradius` clamp (0 -> 500 default, 5000 -> 2048). |
| `TestKnowsBomb` | Rebel: true with nobody seeing and when SF sees; SF: false when no SF sees, true when one sees, true while defusing, false the tick after the last viewer loses sight (no linger); Unassigned: always false; any other team value: false. |
| `TestInfoTargetZone` | 255.9 u in, 256 in, 256.1 out (3D distance). |
| `TestExplodeVsDefuse` | defuse completes at t < blow -> no explosion; blow reached while defusing -> defuse cancelled, explosion. |
| logged run (test build), `de_dust2_cz` listen server + 2nd client (one Rebel, one SF) | plant at A (bar, anims 3 then 2 by eye, `TFBOMB planted`), beeps speed up (audio check), blink visible only in sight (`tf_anti_wallhack_debug 2` shows the bomb culled from the SF client behind a wall), SF defuses (10 s); a third bomb left to explode: players within 1750 u hurt by distance, both teams, `TFBOMB exploded`; cancel cases: release Fire, step out of the site, jump; Use released while defusing. Screenshots: the planted bomb on the floor (side view: it lies on the ground, the ground row), the progress bar. |
| logged run (test build), **bomb visibility, both teams**, listen server + 2 clients | `tf_anti_wallhack_debug 2`, `developer 2`; the SF client behind a wall from the planted bomb: no `tf_planted_c4` in `tf_dev_vis_dump` on the SF client, no `TFBombSnd` received (client log), no blink; the SF player steps into sight -> entity, beeps and blink arrive (`TFBOMBVIS sf=1 why=seen`); he steps back -> they stop. The Rebel client gets the beeps the whole time and the entity whenever P13q allows. Repeated with `tf_anti_wallhack 0`: the SF client still never gets the hidden bomb. The same for a dropped C4. |
| logged run, SP `de_dust2_cz` | classic (`TFMODE singleplayer ...`); `give c4`, Fire -> "Bomb planting is only in bomb defuse", nothing planted; `tf_dev_bomb_plant a` -> refused (not bomb defuse). |
| logged run, one-player listen server `de_dust2_cz` | plant as Rebel, explosion; `jointeam 2`, `tf_dev_bomb_plant a`, defuse (10 s). |
| logged run, `fy_dust_c11` (classic) | `give c4`, Fire -> refused text, nothing planted. A forced `+tf_mode de` on `fy_dust_c11` -> `TFBOMB map has no bomb target`. |
| real-build smoke | listen server plant + explosion + defuse without dev commands (two clients), no `Host_Error`. |

**Existing tests that must change:** none.

## 7. Contract

```cpp
// game_shared/tf_bomb_rules.h
namespace tf_bomb_rules
{
constexpr float kArmingTime = 3.0f, kDropAnimLead = 0.75f, kZoneRadius = 256.0f;
constexpr float kDefuseTime = 10.0f, kDefuseGrace = 0.5f;	// no kit (human 2026-12-03)
constexpr float kBeepEvery = 1.4f, kBlinkEvery = 2.0f, kRadiusPerDamage = 3.5f;
constexpr int   kDefaultTimer = 45, kMinTimer = 10, kMaxTimer = 90, kDefaultBombRadius = 500, kMaxBombRadius = 2048, kFrags = 3;
enum class PlantAction { None, RefuseZone, RefuseGround, RefuseTeam, Start, DropAnim, Plant, CancelLeftZone, CancelAirborne, CancelReleased };
struct PlantState { bool arming; bool dropAnimDone; float armedAt; };
PlantAction PlantDecide( PlantState &s, bool inZone, bool onGround, bool fireHeld, bool isRebel, float now );
int   ClampTimer( float cvarValue );
int   ClampBombRadius( int key );		// 0 / negative -> default
struct Beep { int wave; const char *sound; float attenuation; };
Beep  BeepWaveAt( float elapsed, int timer );
float DefuseDuration( void );	// kDefuseTime
bool  KnowsBomb( int team, bool anySpecialForceSees, bool specialForceDefusing );	// 3.9: 1 Rebel -> true; 2 SF -> either flag; else false
float BlastDamageAt( float distance, float damage );	// linear, 0 at damage * 3.5
}
// server/tf_bomb.h
namespace tf_bomb { void PlantStep( CBasePlayer *pl, CBasePlayerWeapon *c4 ); void RegisterCvars( void ); int C4Timer( void ); }
```

## 8. Done when

Builds clean; `tf_bomb_selftest` passes; the logged runs and screenshots of section 6 (bomb on the floor, progress bar) approved; anti-wallhack
evidence shows the bomb culled out of sight; real-build smoke passes; TACTICAL_FORCE.md updated; PRs merged, tag, gitlink.
