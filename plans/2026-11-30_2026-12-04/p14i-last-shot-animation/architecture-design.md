# P14i — the last round plays the view model's last-shot animation: architecture design

- **Task:** P14i (`plans/2026-11-30_2026-12-04/p14i-last-shot-animation/`). Feature ID: none (suggested F14.9). `description.txt` is an
  architect DRAFT (approved as a process by the human on 2026-12-01).
- **Depends on:** P12i (`tf_shoot_anim`, `SendShootAnim`, model-read animation length), P11c / P11i (USP and Colt `shoot_empty`), P14e
  (test build). Fork branch `tf/p14i-last-shot-animation` from `tf-base-80` (P14h), tag `tf-base-81`. hl branch
  `features/p14i-last-shot-animation`. P14l and P14m use it.
- **Status:** **APPROVED by the human on 2026-12-01, READY for the developer** (Q1 to Q4 answered; Q4 at the default: no convention line). No existing test changes (the USP and Colt
  constants and their tests stay).
- **Author:** architect agent, 2026-12-01. No production code. Sources: fork `tf-base-79`: `game_shared/weapons/tf_shoot_anim.h`,
  `game_shared/weapon_context.cpp:655-690` (`ShootAnimLength`, `SendShootAnim`), `game_shared/weapons/hk_usp.cpp:91-160`,
  `colt_python.cpp`, `tf_weapon_registry.{h,cpp}`, `client/tf_trigger_selftest.cpp:2042` (the installed-model test pattern),
  `client/events/*_fire_event.cpp` (`EV_WeaponAnimation( iparam1 )`); the installed v_ models, read with a header parser on 2026-12-01.

## 0. Questions

| # | Question | Answer |
|---|---|---|
| Q1 | The USP and Colt already play `shoot_empty`. Is something wrong with them today? | **[human 2026-12-01, default] Treat them as working;** the task makes the rule shared and proves it with screenshots and logs. |
| Q2 | A weapon with no last-shot sequence? | **[human, default] The normal (random) shoot animation**, nothing else. |
| Q3 | After the last shot? | **[human, default] Hold the last frame** (slide back) until reload, switch or drop: no idle while empty. A redeployed empty weapon plays its normal draw (no model has a draw-empty sequence). |

## 1. Goal

One rule, declared once per weapon in its registry row: the shot that empties the magazine plays the weapon's last-shot sequence (or
its normal shoot animation when it has none), and a weapon with a last-shot sequence holds that pose while empty; a test-build self-test
keeps the declarations in step with the installed v_ models.

## 2. Findings (installed v_ models, 2026-12-01)

| Weapon | v_ sequences | Last-shot sequence |
|---|---|---|
| HK USP | idle, shoot1-3, **shoot_empty (4)**, reload, draw, inspect | 4 (already played, `HKUSP_SHOOT_EMPTY`) |
| Colt Python | idle1, shoot1, shoot2, **shoot_empty (3)**, reload, draw | 3 (already played, `COLTPYTHON_SHOOT_EMPTY`) |
| AR-10 | idle, shoot1, shoot2, reload, draw | none |
| AUG A2 | idle, reload, draw, shoot1-3 | none |
| AWP | awm_idle, awm_fire1-3, awm_reload, awm_draw | none |
| Dragunov | ak47_idle, ak47_fire1-2, ak47_reload, ak47_draw | none |
| FAMAS G2 | idle, reload_empty, deploy, fire1, fire2, fire2 | none (`reload_empty` is a reload) |
| M3 | idle, shoot1-2, insert, after_reload, start_reload, draw | none |
| MP7 | idle, reload, draw, shoot, shoot2, shoot3 | none |
| P90 | idle, reload, draw, shoot1-3 | none |
| XM1014 (P14l) | idle, shoot1-2, insert, after_reload, start_reload, draw | none |
| Glock 17 (P14m) | Idle..Idle5, Fire_Burst, Fire_Burst2, Fire1, **Fire_Empty (6)**, Reload, Draw, Draw2, Reload2 | 6 |

- The USP and Colt choose the animation after `m_iClip--` (`anim = SHOOT_EMPTY` when `m_iClip == 0`), send it through `SendShootAnim`
  (which also blocks the reload for the animation's length) and put it in the fire event's `iparam1`; every client event plays
  `EV_WeaponAnimation( iparam1 )`. Their `WeaponIdle` plays the idle only `if( m_iClip != 0 )`. So the behaviour is right; it is just per
  weapon, and nothing stops a new weapon from forgetting it.
- The weapon contexts run on the predicting client and the server with the same code, so the choice is already identical on both.
- `tf_weapon_registry::WeaponEntry` is the one row per weapon (P13m put the p_ model there); `FindById` gives a context its row.

## 3. Database / API / environment

None. No new setting, no `delta.lst` change, no new message.

## 4. Design

1. **Declaration:** a new `WeaponEntry` field `lastShotAnim` (int, `-1` = none), filled from a per-weapon header constant
   `<W>_LAST_SHOT_ANIM` (`HKUSP_SHOOT_EMPTY`, `COLTPYTHON_SHOOT_EMPTY`, `-1` for the other eight). The constant stays next to the sequence
   enum in each header, so the registry has a single source.
2. **Rule in the base:** `CBaseWeaponContext::LastShotAnim()` returns the registry row's `lastShotAnim` for `m_iId` (`-1` when there is no
   row, e.g. the dev primary). `PlaysLastShotAnim()` is `m_iClip == 0 && LastShotAnim() >= 0`, called after the magazine was
   decremented. `HoldsLastShotPose()` is `m_iClip == 0 && LastShotAnim() >= 0`, used by `WeaponIdle`.
3. **Weapons:** every weapon's fire code picks `PlaysLastShotAnim() ? LastShotAnim() : <its normal pick>` (the USP and Colt keep their
   random draw order: the random number is drawn only when the normal pick is used, as today, so client and server stay in step). For the
   eight weapons without one, nothing changes in behaviour; they call the helper so the rule is uniform. Every `WeaponIdle` returns early
   when `HoldsLastShotPose()` (the USP and Colt `m_iClip != 0` test is replaced by it). Burst rounds and multi-pellet shots count as one
   decrement each, as today.
4. **Name lookup (pure, `tf_shoot_anim`):** `FindLastShotSequence( hdr )` scans the sequence labels case-insensitively for, in this order,
   `shoot_empty`, `shootempty`, `shoot_last`, `shootlast`, `fire_empty`, `fire_last`, `lastshot`, `shoot_lastround`; returns the first index
   found or -1. Used only by the self-test (runtime uses the compiled constant, so the server never depends on reading the client's model).
5. **Self-test:** for every registry row, load `TF_WEAPON_MODEL( code, "v" )` with `CL_LoadModel`; SKIP when not installed; otherwise check
   `FindLastShotSequence( hdr ) == row.lastShotAnim`. A new weapon whose model has a last-shot sequence fails until it declares it.

### 4.1 Extensibility

A later "draw empty" or "idle empty" sequence would be two more registry fields and two more names lists, through the same helper.

## 5. Contract (signatures only)

```cpp
// game_shared/weapons/tf_shoot_anim.h (changed, pure)
namespace tf_shoot_anim {
constexpr int kNoSequence = -1;
int FindSequenceByLabel( const studiohdr_t *hdr, const char *label );        // case-insensitive; -1 for null hdr, wrong ident, no match
int FindLastShotSequence( const studiohdr_t *hdr );                           // the names list of 4.4, first match wins; -1 none
inline int ChooseShootAnim( bool lastShot, int lastShotAnim, int normalAnim ) // lastShot && lastShotAnim >= 0 ? lastShotAnim : normalAnim
}

// game_shared/weapons/tf_weapon_registry.h (changed)
struct WeaponEntry { /* ...existing fields... */ int lastShotAnim; };       // P14i: <W>_LAST_SHOT_ANIM, -1 = none

// game_shared/weapon_context.h (changed)
class CBaseWeaponContext {
public:
    int  LastShotAnim() const;       // registry row of m_iId, else -1
    bool PlaysLastShotAnim() const;  // m_iClip == 0 && LastShotAnim() >= 0 (call after the decrement)
    bool HoldsLastShotPose() const;  // m_iClip == 0 && LastShotAnim() >= 0 (WeaponIdle returns early)
};

// each weapon header (changed): #define <W>_LAST_SHOT_ANIM  <sequence enum value or -1>
```

## 6. Files to create / change

Fork (`tf/p14i-last-shot-animation` from `tf-base-80`):
- Change `game_shared/weapons/tf_shoot_anim.h`, `tf_weapon_registry.{h,cpp}` (field + 10 rows), `game_shared/weapon_context.{h,cpp}`,
  the 10 weapon headers (`<W>_LAST_SHOT_ANIM`) and their `.cpp` fire and idle code (`hk_usp`, `colt_python`, `ar10`, `aug_a2`, `awp`,
  `dragunov`, `famas_g2`, `m3`, `mp7`, `p90`).
- Change `client/tf_trigger_selftest.cpp` (new groups), `TACTICAL_FORCE.md` (a "Last-shot animation" paragraph and the rule in the
  "Adding a weapon" checklist).

hl: gitlink `tf-base-81`; plan, evidence. No convention text change is proposed (the self-test enforces the rule; see Q4).

## 7. Tests

### 7.1 Self-tests (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_trigger_selftest.cpp` | `TestLastShotLookup` | `FindSequenceByLabel` and `FindLastShotSequence` on a synthetic in-memory header: null, wrong ident, no sequences, `Shoot_Empty` (case), `Fire_Empty`, two candidates (first in the names order wins), none. `ChooseShootAnim` both branches and `lastShotAnim -1`. |
| `client/tf_trigger_selftest.cpp` | `TestLastShotRegistry` | every registry row: `lastShotAnim` is -1 or within the model's `numseq` when installed; USP 4, Colt 3, the eight others -1 (constants, no model needed). |
| `client/tf_trigger_selftest.cpp` | `TestLastShotInstalledModels` | per registry row, the installed v_ model's `FindLastShotSequence` equals `lastShotAnim` (SKIP line per missing model). |
| `client/tf_trigger_selftest.cpp` | `TestLastShotContext` | USP and Colt contexts with a client layer: clip 2 -> fire -> normal anim; clip 1 -> fire -> the last-shot anim, `HoldsLastShotPose()`; `WeaponIdle` sends no idle while empty; after `Reload` completes the pose is released. An AR-10 context at clip 1 plays a normal shoot anim and its idle still runs. |

### 7.2 In-game checks (test build, own worktree dist)

1. USP and Colt: empty the magazine; screenshot right after the last shot and 3 s later (slide back / hammer pose held); `TFANIM shoot
   seq=4` (USP) / `seq=3` (Colt) on `side=client` and `side=server`.
2. One weapon without a last-shot sequence (MP7): the last round logs a normal shoot seq.
3. Listen server with a second client: the second client's own USP shows the same.
4. Real-build smoke run. No `Host_Error`.

## 8. Developer handoff

P14f section 8 rules apply.

## 9. Question (answered 2026-12-01: the default)

| # | Question | Default |
|---|---|---|
| Q4 | Add a line to the new-weapon conventions (`CLAUDE.md`, agent wiring): "declare `<W>_LAST_SHOT_ANIM` (the v_ model's last-shot sequence, or -1)"? | **No**: the self-test already fails a weapon that forgets it. |

## 10. Done when

The self-tests pass; clean x64 builds of both kinds; the logged checks and screenshots of 7.2; no `Host_Error`; fork PR merged and tagged
`tf-base-81`; the hl PR bumps the gitlink.
