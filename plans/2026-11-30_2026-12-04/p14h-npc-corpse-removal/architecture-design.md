# P14h — an NPC's corpse disappears 15 s after its death animation ends: architecture design

- **Task:** P14h (`plans/2026-11-30_2026-12-04/p14h-npc-corpse-removal/`). Feature ID: none (suggested F14.8). `description.txt` is an
  architect DRAFT (the human approved architect drafts for P14h to P14m on 2026-12-01).
- **Depends on:** P14c (`CNpcBase`, `CNpcHuman`, the death drop), P14e (test build), as built at `tf-base-79` (P14g). Fork branch
  `tf/p14h-npc-corpse-removal` from `tf-base-79`, tag `tf-base-80`. hl branch `features/p14h-npc-corpse-removal` (gitlink, plan, evidence).
- **Status:** **APPROVED by the human on 2026-12-01, READY for the developer** (Q1 to Q5 answered; Q5 at the default). No existing test changes.
- **Author:** architect agent, 2026-12-01. No production code. Sources: fork `tf-base-79`: `server/schedule.cpp:451-480` (`TASK_DIE`),
  `server/combat.cpp:290, 520-660` (`FadeMonster`, `BecomeDead`, `SUB_StartFadeOut`), `server/monsters.cpp:3530` (`ShouldFadeOnDeath`),
  `server/npc/npc_base.{h,cpp}`, `server/npc/npc_human.cpp:566` (`Killed`), `server/npc/tf_npc_spawner.cpp` (settings, the test respawner).

## 0. Questions

| # | Question | Answer / default |
|---|---|---|
| Q1 | When does the 15 s count start? | **[human 2026-12-01] When the death animation ends** (the `TASK_DIE` frame that sets `DEAD_DEAD`). |
| Q2 | Vanish at once or fade? | **[human] Vanish at once** (`UTIL_Remove`, no render fade). |
| Q3 | A server setting? | **[human, default] `tf_npc_corpse_time`**, both builds, default 15 s, 0 = corpses stay. |
| Q4 | The dropped weapon? | **[human, default] It stays** (its weaponbox keeps its own rules). |
| Q5 | What if the death animation never ends (an NPC killed in a scripted sequence, a schedule that never runs `TASK_DIE` to the end)? | **Failsafe: the count starts at the latest 5 s after `Killed`.** Without it, such a corpse would stay forever. |

## 1. Goal

Every Tactical Force NPC's corpse is removed `tf_npc_corpse_time` seconds (default 15) after its death animation ends, at once, on the
server, saved and restored with single-player games.

## 2. Findings

- `CBaseMonster::Killed` starts the death schedule. `TASK_DIE` (`schedule.cpp:451`) waits for `m_fSequenceFinished && frame >= 255`, then
  sets `DEAD_DEAD`, calls `SetThink( NULL )` and `StopAnimation()`, and fades only if `ShouldFadeOnDeath()` (spawn flag
  `SF_MONSTER_FADECORPSE` or an owner). TF NPCs have neither, so the corpse stays forever. A timer set in `Killed` would be cleared by that
  `SetThink( NULL )`.
- `CNpcHuman::RunTask` passes `TASK_DIE` to `BaseClass::RunTask` (`CNpcBase` -> `CBaseMonster`). `CNpcBase` does not override `RunTask` today.
- A gibbed NPC (`GibMonster`) is removed by the HL code; nothing to do.
- The test respawner (`CNpcSpawnerEntity::Poll`) counts `!e` (a removed NPC) as dead: unaffected.
- `tf_npc_*` settings are `cvar_t` in `tf_npc_spawner.cpp`, registered in both builds, read through `tf_npc_spawner::` accessors.

## 3. Database / API / environment

- Database: none. API: none.
- Environment variables: none. New **server setting** (cvar, not an env var): `tf_npc_corpse_time`, `FCVAR_SERVER`, both builds,
  default `"15"`, read by the server DLL through `tf_npc_spawner::CorpseTime()`, clamped to [0, 3600] by `tf_npc::ClampCorpseTime`.
  Non-numeric text reads as 0 (corpses stay), the cvar rule.

## 4. Design

### 4.1 Where

All in `CNpcBase`, so every NPC type (today only `npc_blackops`) gets it:
- `Killed( pevAttacker, iGib )`: calls `BaseClass::Killed`, then, if the NPC is still in the world and not gibbed, stores
  `m_flTfDiedAt = gpGlobals->time` and `m_flTfCorpseRemoveAt = 0` (not armed). `CNpcHuman::Killed` already calls `BaseClass::Killed`, so the
  chain is `CNpcHuman` -> `CNpcBase` -> `CBaseMonster`.
- `RunTask( pTask )`: calls `BaseClass::RunTask`. If the task was `TASK_DIE` and `pev->deadflag` is now `DEAD_DEAD` and the corpse timer is not
  armed, it arms it: `ArmCorpseTimer( gpGlobals->time )`.
- `ArmCorpseTimer( endTime )`: reads the setting once; `tf_npc::CorpseRemoveAt( endTime, seconds )` returns `-1` for "keep" (0 s) or
  `endTime + seconds`. When not -1: `SetThink( &CNpcBase::CorpseThink )`, `pev->nextthink = removeAt`. Logs
  `TFNPC corpse armed idx=%d at=%.2f in=%.1f` (debug level 1, test build).
- `CorpseThink()`: logs `TFNPC corpse removed idx=%d after=%.1f` (level 0, both builds, like `TFNPC death`) and `UTIL_Remove( this )`.
- **Failsafe (Q5):** a timer set in `Killed` cannot be a think of its own (`TASK_DIE` clears the think). So `CNpcBase::Killed` sets
  `m_flTfCorpseFailsafeAt = gpGlobals->time + tf_npc::kCorpseFailsafe` (5 s), and `CNpcBase::MonsterThink` (overridden; it calls the base
  first) arms the timer from that moment if it is still not armed (`tf_npc::CorpseFailsafeDue`). When `TASK_DIE` ends normally, the think is
  replaced and the failsafe never runs. The failsafe works only while the monster still thinks; a corpse whose think was cleared without
  `DEAD_DEAD` is a risk (section 9).

### 4.2 Save / load

`m_flTfDiedAt`, `m_flTfCorpseRemoveAt`, `m_flTfCorpseFailsafeAt` are `FIELD_TIME` in the `CNpcBase` datadesc, and `CorpseThink` is a
`DEFINE_FUNCTION`, so the restored think fires at the remaining time (the engine shifts `FIELD_TIME` and `nextthink` on restore).

### 4.3 Multiplayer and visibility

Server only. Clients see an entity removal. The P13q anti-wallhack never culled NPCs; nothing changes there. No `delta.lst` change, no
new message.

### 4.4 Extensibility

The rule is a pure function of (end time, setting), so a later per-type corpse time (a `tf_npc_types` row column) only changes the
`seconds` argument.

## 5. Contract (signatures only)

```cpp
// game_shared/npc/tf_npc_corpse.h (new, pure, both DLLs)
namespace tf_npc {
constexpr float kDefaultCorpseTime = 15.0f;     // [human] 2026-12-01
constexpr float kMaxCorpseTime     = 3600.0f;
constexpr float kCorpseFailsafe    = 5.0f;      // Q5
float ClampCorpseTime( float seconds );         // NaN or < 0 -> 0; > kMaxCorpseTime -> kMaxCorpseTime
float CorpseRemoveAt( float animEndTime, float seconds );  // seconds (clamped) == 0 -> -1 (keep); else animEndTime + seconds
bool  CorpseFailsafeDue( float now, float failsafeAt, bool armed );  // !armed && failsafeAt > 0 && now >= failsafeAt
}

// server/npc/npc_base.h (changed)
class CNpcBase : public CBaseMonster {
public:
    void Killed( entvars_t *pevAttacker, int iGib ) override;
    void RunTask( Task_t *pTask ) override;
    void MonsterThink( void ) override;
    void CorpseThink( void );
    bool CorpseArmed( void ) const { return m_flTfCorpseRemoveAt > 0.0f; }
protected:
    void ArmCorpseTimer( float animEndTime );
    float m_flTfDiedAt = 0.0f;            // FIELD_TIME
    float m_flTfCorpseRemoveAt = 0.0f;    // FIELD_TIME, 0 = not armed, -1 = keep
    float m_flTfCorpseFailsafeAt = 0.0f;  // FIELD_TIME
};

// server/npc/tf_npc_spawner.h (changed)
namespace tf_npc_spawner { float CorpseTime( void ); }  // tf_npc::ClampCorpseTime( tf_npc_corpse_time.value )
```

## 6. Files to create / change

Fork (`tf/p14h-npc-corpse-removal` from `tf-base-79`):
- New `game_shared/npc/tf_npc_corpse.h` (header-only pure helpers; add to the client and server CMake source lists if the project lists headers).
- Change `server/npc/npc_base.{h,cpp}` (overrides, fields, datadesc), `server/npc/tf_npc_spawner.{h,cpp}` (cvar, registration,
  accessor), `client/tf_npc_selftest.cpp` (new group), `TACTICAL_FORCE.md` (NPC section: corpse removal, the setting).

hl (`features/p14h-npc-corpse-removal`): gitlink `tf-base-80`; `implementation-plan.md`, evidence; this design's architecture.md row.

## 7. Tests

### 7.1 Self-test (test build, `tf_npc_selftest`)

| File | Function | Covers |
|---|---|---|
| `client/tf_npc_selftest.cpp` | `TestNpcCorpse` | `ClampCorpseTime`: NaN, -1, 0, 15, 3600, 5000; `CorpseRemoveAt( 100, 15 ) == 115`, `( 100, 0 ) == -1`, `( 100, -3 ) == -1`, `( 100, 9999 ) == 3700`; `CorpseFailsafeDue`: not armed and due, armed, not yet due, failsafeAt 0; `kDefaultCorpseTime == 15`. |

### 7.2 In-game checks (test build, own worktree dist; logged)

1. SP, `fy_dust_c11` or `de_dust2_cz`: kill an NPC; `TFNPC corpse armed` at the end of the death animation and `TFNPC corpse removed
   after=15.0` 15 s later (± 0.1 s); screenshot before and after; its dropped weapon still lies there.
2. `tf_npc_corpse_time 0`: no `armed` line, the corpse is still there after 60 s.
3. `tf_npc_corpse_time 3`: removed 3 s after the animation ends.
4. Save 5 s after the animation ends, load: removed about 10 s after the load.
5. A gibbing kill (if a weapon gibs; otherwise skipped with a note): no corpse line, no error.
6. Listen server with a second client: both see the corpse vanish.
7. Real-build smoke run: the removal line appears at level 0. No `Host_Error` in any run.

## 8. Developer handoff

P14f section 8 rules apply: own worktree and dist, never `D:\big-projects\hl\dist\x64`, stop only your own PIDs, the second instance with
PowerShell `Start-Process`.

## 9. Risks

- An NPC whose death schedule is interrupted and whose think is cleared without `DEAD_DEAD` would keep its corpse (Q5 covers the normal
  think path only). Low: TF NPCs do not run scripted sequences yet.
- `UTIL_Remove` while a player stands in the corpse box: the corpse is non-solid or flat after `TASK_DIE`, so nothing is stuck.

## 10. Done when

The self-test group passes; clean x64 builds of both kinds; the logged checks of 7.2 with screenshots; no `Host_Error`; fork PR merged and
tagged `tf-base-80`; the hl PR bumps the gitlink.
