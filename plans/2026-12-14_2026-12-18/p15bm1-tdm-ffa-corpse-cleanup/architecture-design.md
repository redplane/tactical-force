# P15bm.1: dead bodies vanish 5 s after the death in team deathmatch and free-for-all: architecture design

- **Task:** P15bm.1 (`plans/2026-12-14_2026-12-18/p15bm1-tdm-ffa-corpse-cleanup/`). Feature: F15bm.1 (not yet in `features.md`; the description is a draft written at the main session's request).
- **Depends on:** none open. Builds on done work: **P15s / P15y** (team deathmatch, free-for-all, the 7 s respawn in `tf_respawn_protect`), **P15s2** (the per-mode stay time `ITfGameMode::WeaponStayTime`, the pattern reused here), **P15o phase B** (`tf_corpse_support`, `NoteCopy`), P15f / P15j (the round reset hides the `bodyque` copies).
- **Branches:** fork `tf/p15bm1-tdm-ffa-corpse-cleanup` from the latest `tf-base-N` (`tf-base-246` today); hl `features/p15bm1-tdm-ffa-corpse-cleanup` (gitlink, plan, evidence, `TACTICAL_FORCE.md` is in the fork). No engine, mainui or content change.
- **Status: READY.** The human chose the recommended reading on 2026-12-16 (Q1 a, Q2 a, Q3 a, Q4 a; section 10). No existing test changes.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. How bodies work today (read at `tf-base-246`)

- **Single-player:** there is no player body copy (the game ends at the player's death); nothing here changes SP. NPC corpses are separate entities and out of scope.
- **Multiplayer, every mode:** `server/world.cpp` keeps a **ring of 4 `bodyque` entities** (`InitBodyQue`, `CCorpse`). When a dead player's death animation has finished and the body rests (`CBasePlayer::PlayerDeathThink`, `server/player.cpp:1250-1257`), `CopyToBodyQue( this )` copies the body (model, frame, sequence, origin; `renderfx kRenderFxDeadPlayer`, `renderamt` = the player index, which the client renderer uses to draw it with the player's model state) into the next ring slot, and the player's own `modelindex` becomes 0. Other copies: `respawn( p, TRUE )` (`client.cpp:170`, HL classic respawn) and the death-cam / observer paths (`player.cpp:1341, 1348`).
- A copy **never expires**: it stays until its ring slot is reused by a later death (the 5th death after it) or until a round mode's map reset hides every `bodyque` (`tf_match_mode.cpp:113`: `EF_NODRAW`). Team deathmatch and free-for-all have no rounds, so the last 4 bodies of the match stay on the map, and an old body "jumps" to the newest death when its slot is reused.
- Team deathmatch and free-for-all respawn a dead player **7 s** after the death (`tdm::kRespawnDelay`, `tf_respawn_protect::Tracker::Update`), always with `respawn( p, FALSE )` (no second copy).

## 2. Goal (recommended reading of the request, see Q1)

In team deathmatch and free-for-all, every player body (human or bot) disappears **5 s after the moment of death**. With the 7 s respawn this means the body is always gone before the player respawns, so a player never has more than one body on the map ("when player respawns, his previous body will be cleared" and "the body only lasts 5 seconds after the player dies" are both met). Every other mode keeps today's behaviour.

## 3. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Where the rule lives | A per-mode stay time on the game-mode interface, the `WeaponStayTime` pattern: `virtual float CorpseStayTime() const { return -1.0f; }` on `ITfGameMode` (negative = keep, today's behaviour); `CTeamDeathmatchMode` and `CFreeForAllMode` return `tdm::kCorpseStaySeconds` (5.0 s, a new constant next to `kWeaponStaySeconds` in `game_shared/tf_tdm_rules.h`). Both rules classes reach it through `g_pGameRules->Mode()`; SP never makes a body copy, so it cannot differ by rules class. |
| D2 | The clock | The moment of death: a new `float m_flTfDiedAt` on `CBasePlayer`, set in `CBasePlayer::Killed` (shared player code). `m_fDeadTime` is not used: it is set later, when the death animation ends. |
| D3 | The pure rule | `game_shared/tf_corpse_rules.{h,cpp}` (new): `enum class CorpseAction { Keep, HideAt, HideNow }; CorpseAction Decide( float now, float diedAt, float stay, float &hideAt );` stay < 0 -> Keep; hideAt = diedAt + stay; hideAt <= now -> HideNow; else HideAt. A non-finite input -> Keep (never hide by accident). |
| D4 | Removal | **Instant** (Q2 a): at `hideAt` the `bodyque` slot gets `EF_NODRAW` (exactly what the round reset does; the engine stops sending it, the slot stays in the ring and is reused normally). A copy whose `hideAt` is already past when the animation ends (a body still falling after 5 s) is not made: the player's `modelindex` still becomes 0, so no body is left. A body still playing its death animation at 5 s is **not** cut mid-animation; it goes when the animation ends (that is the HideNow case). |
| D5 | Ring reuse | Each `CopyToBodyQue` sets (or clears) the slot's own expiry, so a reused slot never inherits the previous body's timer. The ring stays at 4 slots (Q4). |
| D6 | Logging | `TFCORPSE hide player=<i> slot=<edict> age=<s> why=<time|late> mode=<tdm|ffa>` when a body is hidden; `TFCORPSE keep ...` is not logged (classic, rounds) to keep logs quiet. The existing `TFTDM respawn ... body=` line is unchanged. |
| D7 | Scope | Team deathmatch and free-for-all only (the human's words); classic deathmatch, bomb defuse, team rounds (fy_ / aim_ / cs_), VIP rounds: unchanged (Q3). |

## 4. Contract

| Where | Contract |
|---|---|
| `game_shared/tf_tdm_rules.h` | `constexpr float kCorpseStaySeconds = 5.0f;	// P15bm.1: a dead body is hidden 5 s after the death in team deathmatch and free-for-all (before the 7 s respawn)` |
| `game_shared/tf_corpse_rules.h` / `.cpp` (new) | `namespace tf_corpse_rules { enum class CorpseAction : unsigned char { Keep, HideAt, HideNow }; CorpseAction Decide( float now, float diedAt, float stay, float &hideAt ); const char *ActionName( CorpseAction a ); }` (pure, no engine calls) |
| `server/gamerules/tf_mode.h` | `virtual float CorpseStayTime() const { return -1.0f; }	// P15bm.1: seconds a player's body stays after the death; < 0 = until its body-queue slot is reused (today)` |
| `server/gamerules/tf_tdm_mode.cpp`, `tf_ffa_mode.cpp` | `float CorpseStayTime() const override { return tdm::kCorpseStaySeconds; }` |
| `server/player.h` / `player.cpp` | `float m_flTfDiedAt;` (0 in the constructor / `Spawn`), set to `gpGlobals->time` in `Killed`; in `PlayerDeathThink`'s copy branch: ask `tf_corpse_rules::Decide( now, m_flTfDiedAt, Mode()->CorpseStayTime(), hideAt )`; HideNow -> no copy (log `why=late`), else `CopyToBodyQue( this )` then set the slot's expiry; `pev->modelindex = 0` in both cases |
| `server/world.cpp` | `CCorpse` gains `void EXPORT HideThink( void );` (sets `EF_NODRAW`, logs `TFCORPSE hide ... why=time`) and a member `int m_iTfOwner`; `CopyToBodyQue` gets an overload `CBaseEntity *CopyToBodyQue( CBaseEntity *pCorpse, float hideAt )` returning the slot used (`hideAt < 0`: `SetThink( NULL )`, else `SetThink( &CCorpse::HideThink ); pev->nextthink = hideAt`); the old one-argument form calls it with -1 (classic `respawn( p, TRUE )` and the observer paths keep today's behaviour unless the mode has a stay, in which case they pass the same `Decide` result) |
| `TACTICAL_FORCE.md` | team deathmatch / free-for-all sections: "a dead body is hidden 5 s after the death (`TFCORPSE`)"; the constant and the rule |

## 5. Database / API / environment

None. No new network message (the engine stops sending an `EF_NODRAW` entity). No new cvar (Q3 asks whether a server setting is wanted; default none, as the 15 s weapon stay).

## 6. Tests

### 6.1 New

| Test (file) | Covers |
|---|---|
| `TestCorpseRules` (`client/tf_mode_selftest.cpp`, pure) | `Decide`: stay -1 -> Keep (any now); stay 5, died 100, now 101 -> HideAt 105; now 105 -> HideNow (boundary); now 110 -> HideNow; died in the future (clock reset) -> HideAt diedAt + 5; NaN now / diedAt / stay -> Keep; stay 0 -> HideNow at once; `ActionName` of each value and of an out-of-range one; `kCorpseStaySeconds == 5` and `< kRespawnDelay` (the body is gone before the respawn) |
| `tf_test_tdm`, `tf_test_ffa` (existing server commands, new checks) | `CorpseStayTime() == 5` in the mode; a bot killed by the command: within 0.1 s after its copy the slot is visible, the slot's `nextthink` equals its death time + 5 (within one frame), and 5.1 s after the death the slot has `EF_NODRAW` (these commands run in one frame today, so the late check is a second step: `tf_test_corpse check`, run 6 s later, reads the slots the first step recorded) |
| `tf_test_corpse` (new, test build, `server/tf_corpse_test.cpp`) | any mode: lists the 4 ring slots (owner, visible, hideAt); in classic and elimination checks `CorpseStayTime() < 0` and that a copy gets no think; in TDM / FFA the HideNow path (a scratch death time 6 s ago: no copy, `modelindex 0`) and a reused slot clears the older timer |

### 6.2 Existing tests that must change

None found (the round-reset body hiding and `TFTDM respawn ... body=` keep their behaviour). If the developer finds one, stop and report.

### 6.3 Evidence (test build, worktree `dist`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch)

1. `tf_mode tdm` on `de_dust2_cz`, `+maxplayers 4`, bots: 3 minutes; the log has a `TFCORPSE hide ... why=time age=5.0` (+-0.1) for every death whose body was copied, and every `TFTDM respawn` line of a player comes after his body's hide line. Screenshots: a body 2 s after a death, the same spot at 6 s (empty), taken by the host in noclip.
2. The same in `tf_mode ffa` (`TFFFA`).
3. `tf_mode classic` and a team-round map (`fy_dust_c11`): no `TFCORPSE hide` line, bodies stay as today (screenshot at 10 s).
4. SP: one map load and a player death: no `TFCORPSE` line, no change.
5. `tf_test_tdm`, `tf_test_ffa`, `tf_test_corpse`, `tf_mode_selftest` with 0 failures; real-build smoke run in TDM (bodies vanish, no `Host_Error`).

## 7. Files to create / change

Fork: **new** `game_shared/tf_corpse_rules.{h,cpp}`, `server/tf_corpse_test.cpp`; **changed** `game_shared/tf_tdm_rules.h`, `server/gamerules/tf_mode.h`, `tf_tdm_mode.cpp`, `tf_ffa_mode.cpp`, `server/player.{h,cpp}`, `server/world.cpp`, `client/tf_mode_selftest.cpp`, `TACTICAL_FORCE.md` (the GLOBs pick up the new `.cpp` files). hl: the gitlink, this plan and its evidence.

## 8. Done when

In TDM and FFA every player body is hidden 5 s after the death (logged), before the 7 s respawn, in a listen server with bots and a second client; other modes and SP unchanged; the self-tests and test commands pass; test and real builds succeed; evidence in `evidence/`.

## 9. Not changed, noted

- **R1 the 4-slot ring.** With many players more than 4 bodies can be due in 5 s; the oldest is then taken over by the newest death before its 5 s (today's behaviour, now rarer because slots free up sooner). A bigger ring costs edicts (P15bd.1 measured edict pressure in long matches); out of scope unless the human asks (Q4).
- **R2 a fade.** The body copy is drawn by the client as a "dead player" (`kRenderFxDeadPlayer`, `renderamt` holds the player index), so the usual `renderamt` fade cannot be used on it; a fade needs client renderer work (a new alpha channel for these entities) and its own visual evidence. Offered as Q2 b.

## 10. Decisions of the human (2026-12-16, relayed by the coordinator)

| # | Question | Decision |
|---|---|---|
| Q1 | Which rule | **(a)** every body disappears 5 s after the death (so it is always gone before the 7 s respawn; one body per player at most) |
| Q2 | How | **(a)** instantly (`EF_NODRAW`, server only); no fade |
| Q3 | Which modes | **(a)** team deathmatch and free-for-all only; classic deathmatch and round modes unchanged; no server setting |
| Q4 | The 4-body ring | **(a)** kept at 4 slots (R1 stands) |
