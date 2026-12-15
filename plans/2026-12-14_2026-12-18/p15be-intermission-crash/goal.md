# Goal: P15be - the end of a match never crashes the client

Status: **APPROVED on 2026-12-15** by the main session, which the human authorized to approve (the
human said "Ok, fix it"). Open questions: **8 of 8 resolved** (the product owner's recommendations,
accepted by the main session with the details noted). Feature list: `../features.md` (P15be,
F15be.1). Task folder: `p15be1-intermission-view-crash`.
Planning location: repo files in `plans/2026-12-14_2026-12-18/` (this sprint). Numbering: P15be is
the next free group after P15bd (P15bd.1 is done, PrimeXT tag tf-base-235).

## The bug (seen once, P15bd.1 evidence run `ffa15`)

A free-for-all on de_dust2_cz with bots (test build): when the kill limit ended the match and the
intermission began, the client crashed with an access violation:

```
Crash: address 00007FFAD6E8F9A6, code 00000000C0000005
Exception: r_view.cpp:684:0
 0: V_CalcIntermisionRefdef (r_view.cpp:684:0)
```

Source: `p15bd1-dropped-weapon-cleanup/implementation-plan.md` (the TDM / FFA runs ended on the
modes' own match limits) and the `ffa15` run of its evidence.

## Facts found in the code today (for the architect's context; the architect confirms the cause)

- `client/r_view.cpp` line 684 is in `V_CalcIntermisionRefdef`: it reads the origin and angles of
  the static pointer `v_intermission_spot` with no NULL check. The pointer is chosen once (only while
  it is NULL) by `V_FindIntermisionSpot` and is **never reset**, so a later intermission (the next
  match, the next map) reuses the pointer chosen earlier, which can point into the client entity list
  of an earlier map.
- `V_FindIntermisionSpot` collects up to 16 client entities flagged `EFLAG_INTERMISSION`. With 2 or
  more it does `j = RANDOM_LONG( 0, j ); ent = GET_ENTITY( spotindex[j-1] );`; RANDOM_LONG is
  inclusive, so `j` can be 0 and it reads `spotindex[-1]` (garbage: a NULL or a wrong entity). With
  none it falls back to `gEngfuncs.GetLocalPlayer()`, which the stock FWGS engine documents can
  return NULL ("client entities are not initialized yet", `engine/client/client.h`).
- **Unexpected for the stated cause:** de_dust2_cz has **no** `info_intermission` (the map's entity
  text holds none), so the `spotindex[-1]` path cannot have run in `ffa15`; the crash came from the
  fallback path (a NULL local player, or a stale pointer from an earlier intermission or map) or from
  something else at that moment. The `spotindex[-1]` bug is real all the same, on maps with 2 or
  more spots.
- **Unexpected too:** the server sets `EFLAG_INTERMISSION` in `AddToFullPack` (`server/client.cpp`)
  for `info_intermission`, but `CInfoIntermission::Spawn` gives it no model and `EF_NODRAW`, and
  `AddToFullPack` drops entities with no model before that line; so the client may **never** receive
  an intermission spot on any map, and every intermission today may use the player's own view.
  The server's own spot choice (`CBasePlayer::StartDeathCam`, `RANDOM_LONG( 0, 3 )` walk) is separate.
- When the intermission time runs out, multiplayer calls `ChangeLevel()`; if the client still draws
  the intermission view during the map change, the stale pointer is read after the client entities
  were reallocated: another candidate for the crash.

## Goal

The end of a match (and the intermission after it) never crashes the client, in any mode and on any
map, however many intermission spots the map has. During the intermission the view shows a valid
place: one of the map's intermission spots, chosen afresh for each intermission, else the player's
own view.

## Scope and assumptions

- In: the client's intermission view (choosing the spot, never reading a missing or stale entity),
  whether the client receives the map's intermission spots at all, any other cause of a crash at the
  start, during or at the end of an intermission found by the architect, a self-test of the spot
  choice, evidence runs ending several matches.
- Out: engine changes, a new intermission screen or scoreboard, changing the match limits, the
  intermission length (`mp_chattime`), what happens after the intermission (map change rules),
  the server's death-camera spot (`StartDeathCam`) unless the architect finds it involved.
- SP/MP parity (human 2026-12-02): single-player has no match end, but a single-player map change
  through a `trigger_changelevel` with an intermission uses the same client code; the rule is one
  shared client rule and covers SP too (Q6).

## Open questions (all decided by the main session, 2026-12-15)

Each answer is the product owner's recommendation, accepted by the main session on the human's
authorization; the details the main session added are noted.

- [x] **Q1. Where the view goes when the map has intermission spots.** **Decided by the main
  session, 2026-12-15:** a random one of the map's spots (each spot equally likely, never an invalid
  one), looking the way the spot looks (its target, as the map maker set it).
- [x] **Q2. Where the view goes when the map has none (or the spot cannot be read).** **Decided by
  the main session, 2026-12-15:** the player's own view at the moment the intermission began
  (position and angles, standing still, the usual idle sway), with the weapon hidden as today. If
  even the player cannot be read, the view stays where it was the frame before; never a crash.
- [x] **Q3. Choosing the spot again.** **Decided by the main session, 2026-12-15:** the spot is
  chosen afresh at the start of each intermission (the next match on the same map, a new map, a
  reconnect) and never reused from an earlier intermission or map. Within one intermission the view
  stays on the same spot (no jumping).
- [x] **Q4. Should the client actually receive the map's intermission spots?** **Decided by the main
  session, 2026-12-15:** yes. If the architect confirms the spots are never sent today (see Facts),
  the map's spots reach the client so Q1 works on maps that have them (as stock Half-Life intends),
  invisible (nothing drawn at those spots) and without breaking the anti-wallhack culling (P13q).
  Only if the architect finds that a large change does it become a recorded follow-up; this task then
  guarantees no crash plus the Q2 fallback.
- [x] **Q5. Other causes.** **Decided by the main session, 2026-12-15:** the architect checks the
  server side (which entities get `EFLAG_INTERMISSION`, what the server sends at intermission) and
  everything that runs at the start, during and at the end of an intermission (map change, bots,
  scoreboard, HUD, the player's view model) and fixes any other crash cause found; a cause that needs
  a large separate change is recorded as a follow-up.
- [x] **Q6. Modes and maps covered.** **Decided by the main session, 2026-12-15:** every way a
  multiplayer match ends (free-for-all, team deathmatch and classic on the kill limit and on the time
  limit, a round mode reaching its map end), on maps with 0, 1 and several intermission spots (a
  scratch test map or a test-build command may provide them), two matches in a row on the same map
  and a map change; and the real-build smoke run. A single-player `trigger_changelevel` intermission
  is covered only if a stock map in the dev install has one; otherwise the implementation result
  states that it was skipped and why.
- [x] **Q7. Self-test.** **Decided by the main session, 2026-12-15:** a test-build self-test of the
  spot choice as a pure function: 0 spots gives the player's view, 1 spot gives it, n spots always
  give one of them (many draws, every spot reached, never out of range), a NULL or missing entry is
  never returned, and a new intermission chooses again.
- [x] **Q8. Evidence.** **Decided by the main session, 2026-12-15:** at least 5 consecutive match
  ends with bots (FFA, TDM, classic kill limit, classic time limit, one round-mode map end), each
  followed by the intermission and the map change into the next match, with no crash and a log line
  per intermission naming the chosen spot (or "player view"); a screenshot of the intermission view
  on a map with spots and on one without. The stale-pointer and map-change path, the likely real
  cause, is part of the evidence: an intermission followed by the map change, twice in a row in one
  client session.

## Approval

Approved by the main session on the human's authorization, 2026-12-15. No question needs the human.
