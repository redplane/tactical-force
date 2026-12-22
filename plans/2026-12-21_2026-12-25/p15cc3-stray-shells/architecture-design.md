# P15cc.3: No shell casings from nowhere: architecture design

- **Task:** P15cc.3 (`plans/2026-12-21_2026-12-25/p15cc3-stray-shells/`). Feature F15cc.3. Single-player and multiplayer.
- **Depends on:** none. Third in the build order. Client-only shell code; no overlap with the kill cam server work (one line in the kill cam client).
- **Branches:** fork `tf/p15cc3-stray-shells` from the latest `tf-base-N`; hl `features/p15cc3-stray-shells`.
- **Status: READY.** One decision is stated for the human to see (D3.1); it follows the criterion as written, so it does not block.
- **Author:** architect agent, 2026-12-22. Code read at fork `d77b0fa7` (tf-base-307) and the engine's event path. No production code.

## Goal

A shell casing is only made at the ejection port of a weapon the client draws firing at that moment; the cause of the stray casings is removed.

## 1. Root cause (code reading; the human saw them in normal play on de_dust2_cz, not in a replay)

The kill cam is **not** the cause. Two places in the client make casings for a shooter the client does not draw:

1. **Delayed casings at a stale position (the "random places").** The AWP, Scout, M3, Serbu and XM1014 queue their casing
   (`tf_delayed_shells::Queue`, `client/events/awp_fire_event.cpp:41`, `scout_fire_event.cpp:43`, `m3_fire_event.cpp:40`, `serbu_fire_event.cpp:40`,
   `xm1014_fire_event.cpp:39`). When it is due, `tf_delayed_shells::Process` (`client/tf_delayed_shells.cpp:66-104`) places it at the shooter's
   **current client entity**: `origin = ent->origin + 12/17`, `angles = ent->angles * 3` (lines 87-91). Its only guard (line 76) is
   `!ent || !ent->player || ( local && dead )`.
   - The engine sends a gunfire event to every client in the shooter's PHS, whether or not the shooter himself is in that client's packet
     (`SV_PlaybackEventFull`, `engine/server/sv_game.c:4113-4133`; `SV_EmitEvents` marks it "not in pack" and still sends it,
     `engine/server/sv_frame.c:396-417`). P13q (anti-wallhack) leaves an unseen shooter out of the packet, and PVS / distance do too.
   - A shooter not in the current packet keeps a client entity with `player` set and the **origin of the last packet that had him**: where the client
     last saw him, possibly seconds ago and across the map. The casing appears there, from nothing. With bots on de_dust2_cz (AWPs, shotguns, many
     shots heard from behind walls) this happens often and at "random" places: the human's report.
   - The same applies when the shooter respawned, teleported or switched weapon in the 0.45 to 0.56 s delay (only the local player's death is checked).
   - Second defect on the same lines: `ent->angles[0] * 3` is the wrong sign. A remote player's networked pitch is `-v_angle / 3`
     (`sv_pmove.c:663`); the event path undoes it, this path does not, so a remote shooter looking down ejects his delayed casing as if looking up
     (about 30 u off at 60 degrees).
2. **Immediate casings of an unseen shooter.** Every other fire event calls `CBaseGameEvent::EjectShell` (`client/events/base_game_event.cpp:45-52`) at
   the event's origin, which is the shooter's real eye, whether the client draws him or not. A P13q-culled or shadow-only shooter (behind a crate, a
   corner) therefore throws casings into view with no body and no gun: "from nowhere" again. (The muzzle flash of such a shooter is drawn on purpose
   by P13q, `TF_RemoteMuzzleFlash`, `client/entity.cpp:334`; that is not changed here.)

Checked and ruled out: the kill cam replay makes no casing (its shot effects are sound and flash only, `tf_killcam_client.cpp:290-326`); live events are
dropped during a replay (`DropLiveEvent`), live temp entities made during it are hidden and expire (2.5 s life) before it ends; the studio shell events
of v_ / p_ models (5009, 5010, 5006) are disabled (`client/entity.cpp:647-747`).

## 2. Change

One pure rule decides whether a casing is made, and the delayed path keeps what it knew at the shot:

```cpp
// game_shared/weapons/tf_shells.h (namespace tf_shells, already holds the P11h event flag)
struct ShooterView
{
	bool local;		// the local player's own shot (his view model)
	bool inPacket;		// remote: the shooter's entity is in the current packet (curstate.messagenum == r_currentMessageNum)
	bool shadowOnly;	// remote: sent shadow-only by P13q (renderfx kRenderFxTfShadowOnly)
	bool alive;		// the shooter is alive
	bool sameWeapon;	// delayed only: his p_ model (remote) / active weapon id (local) is the one that fired; true for an immediate casing
};
bool CasingAllowed( const ShooterView &v );		// local: alive && sameWeapon; remote: inPacket && !shadowOnly && alive && sameWeapon
float RemoteViewPitch( float entityPitch );		// the view pitch of a remote player from his networked angles: -3 x entityPitch
```

- `CBaseGameEvent::EjectShell`: after the weapon's own flag (P11h, unchanged), a remote shooter's casing is made only if
  `CasingAllowed( { false, inPacket, shadowOnly, alive, true } )` (the same "drawn" test as `TF_RemoteMuzzleFlash`). Local shots are unchanged.
- `tf_delayed_shells::Queue` takes the shooter's weapon key at the shot (remote: `curstate.weaponmodel` of his entity; local: the current weapon id)
  and stores it in `Pending`. `Process` builds the `ShooterView` at the due time (alive from the client's per-player dead state that the scoreboard
  uses, or `CL_IsDead()` for the local player; same weapon = the stored key still matches) and skips the casing when not allowed, with the log line
  `TFSHELL due ent=<i> skipped why=<gone|not-drawn|shadow|dead|switched>` (`at_aiconsole`, both builds).
- The remote placement uses `RemoteViewPitch( ent->angles[0] )` instead of `ent->angles[0] * 3`.
- The queue is cleared when a kill cam replay starts and when it ends (`tf_killcam_client` `Play` and `Clear` call `tf_delayed_shells::Clear()`), so
  nothing queued before or during a replay can appear after it. It is already cleared on a map change (`CHudSniperScope::VidInit`).
- Weapons that eject nothing (grenades, melee, the shield, the Colt Python) are unchanged: their events never call `EjectShell` / `Queue`, or the P11h
  flag is off; the self-test covers them.
- **D3.1 (decision, from the criterion):** a shooter the client does not draw makes no casing at all, even at his true position. The criterion asks
  for casings "at the ejection port ... the shooter's p_ model for other players"; an undrawn shooter has none on screen, and a casing would also give
  away an unseen player's position (P13q). His sound and muzzle flash are unchanged.
- Single-player: the local player and NPCs. NPC shots do not use these player events (`entindex` is a monster, `IsEntityPlayer()` false); the rule only
  applies to player indices, so single-player and multiplayer run the same code.

## 3. Database, API, environment variables

None.

## 4. Tests to define

New, test build:
- `client/tf_weapons_selftest.cpp` (or a new `client/tf_shells_selftest.cpp` registered like the others), `TestCasingAllowed`: every input of
  `CasingAllowed` (local alive / dead / switched; remote in packet / not / shadow-only / dead / switched; all true) and `RemoteViewPitch` (-15 -> 45,
  0 -> 0, 29.67 -> -89, sign check: a remote player looking down gives a positive view pitch).
- `TestDelayedQueue` (pure, on `tf_delayed_shells::Queue` / `TakeDue` with the new key field): the key is kept, a queue cleared by `Clear()` returns
  nothing, the capacity rule is unchanged.
- No-shell weapons: for every registry weapon of class Grenade, Melee, Shield and the Colt Python, `EjectsShells()` is false (extends the existing
  P11h check if one exists, else new).
- Live check `tf_dev_shell_log 1` (client cvar, test build): logs `TFSHELL make ent=<i> local=<0|1> at=(x y z) shooter=(x y z) dist=<u>` for every casing
  made; the evidence asserts `dist` (casing to the shooter's drawn eye) stays under 40 u for every line.

Existing tests that must change: **none**.

Evidence (test build, `run.bat`, `TF_LOADOUT_DIR` scratch):
- The human's repro: a bot match on `de_dust2_cz` (`+maxplayers 8`, bots with AWPs and shotguns via `tf_test_give`), 5 minutes with kills and replays;
  the `TFSHELL` log shows every made casing within 40 u of a drawn shooter and the `skipped why=not-drawn` lines where the old code would have made one.
- A listen server with a second client firing an AWP from behind cover: no casing on the host's screen; in sight: the casing at his gun.
- A shooter who dies or switches weapon within 0.5 s of an AWP shot: `skipped why=dead|switched`.
- A replay ended naturally and one skipped: no casing appears after it.
- Single-player: the player and NPCs firing; casings only at the player's gun.
- Real-build smoke run.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/weapons/tf_shells.{h,cpp}` | `ShooterView`, `CasingAllowed`, `RemoteViewPitch` |
| `client/events/base_game_event.cpp` | `EjectShell`: the remote drawn check |
| `client/tf_delayed_shells.{h,cpp}` | `Pending` keeps the weapon key; `Process` applies the rule and `RemoteViewPitch`; the skip log |
| `client/events/awp_fire_event.cpp`, `scout_fire_event.cpp`, `m3_fire_event.cpp`, `serbu_fire_event.cpp`, `xm1014_fire_event.cpp` | pass the weapon key to `Queue` |
| `client/tf_killcam_client.cpp` | `tf_delayed_shells::Clear()` at play start and at the end of a replay |
| `client/tf_shells_selftest.cpp` (new) or `client/tf_weapons_selftest.cpp` | the tests of section 4; `client/CMakeLists.txt` if new |
| `TACTICAL_FORCE.md` | the shells section: no casing from an undrawn shooter (P15cc.3), the delayed path's checks |
| hl `plans/.../p15cc3-stray-shells/` | this design, `implementation-plan.md`, `evidence/` |

## 6. Contract

Section 2 signatures; `tf_delayed_shells::Queue( int entindex, double now, float delay, const char *model, int soundType, int weaponKey )` (one new
argument; its callers are the five events above).

## 7. Done when

The self-tests pass; the de_dust2_cz bot run shows no casing away from a drawn shooter and the skip lines where they used to appear; single-player is
unchanged for the player's own casings; x64 real and test builds clean; real-build smoke run clean.
