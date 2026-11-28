# P11f — Round in the chamber (reload to magazine + 1): architecture design

- **Task:** P11f (`plans/2026-11-30_2026-12-04/p11f-chambered-round/`). The requirement is in `description.txt`
  (an architect DRAFT; the product-owner owns it).
- **Feature ID:** proposed F11.6. It also amends F11.3: a documented deviation from CS 1.6.
- **Depends on:** P11c, P11d (merged); fork at `tf-base-14`. **Blocks:** nothing.
- **Status:** **ready for human review.** **No existing test changes** (§7). The developer builds the defaults
  of OQ-F1..F4 (§11) unless the human picks otherwise.
- **Author:** architect agent, 2026-11-28. No production code was written. Sources: `game/primext` at `tf-base-14`.

## 1. Goal

Give every weapon a read-only, per-weapon "can hold a round in the chamber" flag. With the flag set, a reload
while at least one round is loaded fills to magazine + 1; a reload from empty fills to the magazine size. The
HK USP sets the flag: 12 + 1. The same shared code runs on the server and in client prediction, so they agree.

## 2. Findings (fork at `tf-base-14`)

1. **The reload logic is in the shared context, not in `CBasePlayerWeapon`.**
   - `CBaseWeaponContext::DefaultReload` (`game_shared/weapon_context.cpp:237-257`):
     - refuses when the reserve is ≤ 0;
     - computes `j = min( iClipSize − m_iClip, reserve )` and refuses when `j == 0`;
     - sets the next-attack time, plays the reload animation, sets `m_fInReload`, and calls
       `ResetAccuracy( "reload" )`.
   - Completion is in `CBaseWeaponContext::ItemPostFrame` (`:76-86`). It **recomputes**
     `j = min( iMaxClip() − m_iClip, reserve )`, adds `j` to the clip and takes `j` from the reserve.
   - Both functions run in the server DLL and in client prediction (`client/weapon_predicting_context.cpp`).
     `CBasePlayerWeapon` (`server/weapons.h:139`) only owns and forwards to `m_pWeaponContext`.
   - `CHKUSPWeaponContext::Reload` (`game_shared/weapons/hk_usp.cpp:139-143`) calls
     `DefaultReload( HKUSP_MAX_CLIP /*12*/, HKUSP_RELOAD, HKUSP_RELOAD_TIME /*2.7*/ )`.
2. **Where the clip is assumed to fit the magazine:**
   - `ItemPostFrame`'s completion uses `iMaxClip()`;
   - `CBasePlayerWeapon::AddPrimaryAmmo` (`server/weapons.cpp:725-760`) fills only an **empty** clip, up to
     `iMaxClip` (fresh weapons). A non-empty clip is left alone and the ammo goes to the reserve;
   - `ExtractAmmo` (`:854-864`) uses `m_iDefaultAmmo`, which becomes 0 after the first pick-up, so a dropped
     weapon keeps its clip untouched;
   - no client HUD code reads `iMaxClip` to bound the display (searched: only `weapon_context.cpp:81,108,115,351`
     and `server/weapons.cpp:729-737,862`).
3. **Networking:** `m_iClip` is sent in `weapon_data_t` as 10-bit signed (`game_dir/delta.lst`), so 13 fits.
   The flag is a compile-time property of each context class, identical on both sides, so **no new field** is
   needed.
4. **The USP model has one reload sequence** (`HKUSP_RELOAD` = 5, 2.71 s, with clipout, clipin, slideback and
   sliderelease sounds; P11c §2.2). CS 1.6 also uses one reload for both cases (2.7 s).
5. The dev-only primary `CTFDevPrimaryWeaponContext` (`game_shared/weapons/tf_dev_primary.h:19`, built only
   with `TF_DEV_TESTS`) derives from `CHKUSPWeaponContext`, so it inherits the USP's value.

## 3. Where the flag lives, and why

**Decision: the flag lives in the shared weapon context `CBaseWeaponContext`, as a protected `const bool` set
once by the constructor. `CBasePlayerWeapon` gets a read-only forwarding accessor, so the property the human
asked for is visible there too.**

- Every use of the flag (the "can reload?" check, the amount loaded, the completion) is in
  `CBaseWeaponContext`. It runs on the server **and** in client prediction (`cl_lw 1`).
  - Storing the flag on `CBasePlayerWeapon` (a server-only entity) would leave the client's predicted reload
    without it. The client would fill to 12 while the server fills to 13: a correction jump every time,
    which breaks criterion 8.
  - Putting it in the context means one value, compiled into both DLLs from the same class, with no
    networking.
- **Read-only, as the human asked:** a `const bool` data member initialised in the constructor's initialiser
  list cannot be changed after construction, even by derived classes. It is `protected`, so derived contexts
  read it directly.
- The **public** const accessor `CanChamberRound()` lets non-context code read it without being able to write
  it: `CBasePlayerWeapon`, a future HUD or the weaponbox.
- **Per-weapon value:** each weapon context passes its value to the base constructor. The default is `false`,
  so weapons that say nothing keep today's behaviour (criterion 6).
- **Alternative considered:** a bit in `ItemInfo::iFlags` (`ITEM_FLAG_CHAMBER`). It is data-driven and already
  shared, but `iFlags` is also sent to the HUD and treated as mutable registration data. It is not the
  "protected read-only property" asked for. Not chosen.

## 4. Design

### 4.1 Pure reload math: `game_shared/weapons/tf_reload.h` (new, header-only, like `tf_semiauto.h`)

```cpp
namespace tf_reload {
// Loaded count a reload aims for. maxClip < 1 (no-clip weapon) -> maxClip. Chamber and at least 1 loaded -> maxClip + 1.
// Otherwise (no chamber, or empty) -> maxClip.
inline int ReloadTarget( int maxClip, bool canChamber, int clip );
// Rounds a reload adds = clamp( ReloadTarget - clip, 0, reserve ). 0 when clip < 0, reserve <= 0, or clip >= target.
inline int RoundsToLoad( int maxClip, bool canChamber, int clip, int reserve );
inline bool CanReload( int maxClip, bool canChamber, int clip, int reserve ) { return RoundsToLoad( maxClip, canChamber, clip, reserve ) > 0; }
}
```

### 4.2 Base context (`game_shared/weapon_context.{h,cpp}`)

```cpp
class CBaseWeaponContext {
public:
	CBaseWeaponContext( std::unique_ptr<IWeaponLayer> &&layer, bool canChamberRound = false );  // was (layer)
	bool CanChamberRound() const { return m_fCanChamberRound; }   // read-only, public
	...
protected:
	const bool m_fCanChamberRound;   // P11f: set once by the constructor; never written afterwards
};
```

- `DefaultReload( iClipSize, ... )`: replace the two first checks and `j` with
  `if ( !tf_reload::CanReload( iClipSize, m_fCanChamberRound, m_iClip, reserve ) ) return FALSE;`. The rest is
  unchanged: animation, timing, `m_fInReload`, `ResetAccuracy( "reload" )`.
- `ItemPostFrame` completion (`:81`): `j = tf_reload::RoundsToLoad( iMaxClip(), m_fCanChamberRound, m_iClip,
  reserve )`. This works because `m_iClip` does not change during a reload: firing is blocked by the
  next-attack time, and holster, drop and death clear `m_fInReload` without completing. So the start and
  the completion compute the same target. A self-test case checks this.
- `iMaxClip()` stays the **magazine** size (12). It is what `ItemInfo`, `WeaponList`, `AddPrimaryAmmo` and the
  HUD registration use.

### 4.3 Weapon value

- `CHKUSPWeaponContext( layer )` → `CBaseWeaponContext( std::move( layer ), true )` (OQ-F1). A new constant
  `HKUSP_CHAMBER true` sits next to `HKUSP_MAX_CLIP` in `hk_usp.h`, with the comment "TF deviation from CS 1.6
  (no chamber in CS); human request 2026-11-28".
- `CTFDevPrimaryWeaponContext` inherits `true` (dev only, used by P11d E10). No change.
- `CBasePlayerWeapon` (`server/weapons.h`): `bool CanChamberRound() const { return m_pWeaponContext &&
  m_pWeaponContext->CanChamberRound(); }`. It forwards and stores nothing.

### 4.4 Behaviour for each case the coordinator listed

| Topic | Behaviour | Why |
|---|---|---|
| Reserve deduction | exactly `RoundsToLoad`, taken at completion (as today) | criterion 5 |
| "Can reload?" | `CanReload`: 12 → yes (to 13); 13 → no; 0 → yes (to 12) if reserve > 0 | criterion 4 |
| Auto-reload on empty (`ItemPostFrame`, `m_iClip == 0`) | target 12 | empty chamber |
| HUD clip display | shows `m_iClip` as today, so 13 is drawn; no HUD change | criterion 7; checked by E5 |
| Weaponbox, drop (P11d) | the clip travels inside the weapon (`m_iClip`), so 13 stays 13; `ExtractAmmo` does not touch a dropped weapon's clip (`m_iDefaultAmmo` is 0) | criterion 9 |
| Fresh weapon (loadout, `give`, map, impulse 101) | `AddPrimaryAmmo` fills an empty clip to `iMaxClip` = 12; the loadout reserve (24) is unchanged | criterion 9; OQ-F2 |
| `ammo_45acp` pick-up | goes to the reserve (unchanged) | — |
| Semi-auto, dry fire | unchanged: 13 presses, 13 shots; the 13th plays `HKUSP_SHOOT_EMPTY` (that logic tests `m_iClip > 0` after the decrement); then one dry click per press | criterion 10 |
| P10a accuracy | `ResetAccuracy( "reload" )` runs whenever `DefaultReload` starts a reload, including a 12 → 13 top-up | criterion 11 (unchanged rule) |
| Reload interrupted (switch, drop, death) | `m_fInReload` cleared, nothing added (unchanged) | — |
| Prediction | same shared code and value on both sides; `m_iClip` and the reserve are already networked | criterion 8 |
| Save/restore | `m_iClip` is saved as-is; the flag is code, not saved | — |

## 5. Database / API / environment changes

- **Database changes:** none.
- **API changes:** no HTTP API, no network change (§2.3).
- **Environment variables / cvars:** none. The value is code: a property of the weapon, not a setting.

## 6. Files to create / change (fork `redplane/PrimeXT`, branch `tf/p11f-chambered-round` from `tf-base-14`)

| Path | Change |
|---|---|
| `game_shared/weapons/tf_reload.h` | **new** (§4.1) |
| `game_shared/weapon_context.{h,cpp}` | constructor parameter, `m_fCanChamberRound`, `CanChamberRound()`, `DefaultReload` and completion use `tf_reload` |
| `game_shared/weapons/hk_usp.{h,cpp}` | `HKUSP_CHAMBER`, pass `true` |
| `server/weapons.h` | `CBasePlayerWeapon::CanChamberRound()` forwarder |
| `client/tf_weapons_selftest.cpp` | **new cases** (§7.1) |
| `TACTICAL_FORCE.md` | the chamber rule and the CS deviation |

In `hl` (`features/p11f-chambered-round`): the gitlink bump to `tf-base-15`; in the README USP section, "12 + 1
with a round chambered (TF deviation from CS 1.6)"; and `evidence/`.

## 7. Tests to define

**Existing tests that must change: none.** A search of `client/tf_weapons_selftest.cpp` and
`client/tf_accuracy_selftest.cpp` found no reload or clip-size assertions; the only 12s are the `ammo_45acp`
pickup amount and the old-ID range. P11c's smoke E4 ("13 presses empty the magazine") was about a fresh
12-round weapon plus the dry click, and it stays true (a fresh weapon has 12).

### 7.1 `tf_weapons_selftest` (added cases, `TF_DEV_TESTS`)

`tf_reload::ReloadTarget` / `RoundsToLoad` / `CanReload`, with maxClip 12:

| Case | Flag | Clip | Reserve | Target | Load | CanReload |
|---|---|---|---|---|---|---|
| empty | true | 0 | 30 | 12 | 12 | yes |
| partial | true | 5 | 30 | 13 | 8 | yes |
| one left | true | 1 | 30 | 13 | 12 | yes |
| full magazine | true | 12 | 30 | 13 | 1 | yes |
| full + chamber | true | 13 | 30 | 13 | 0 | no |
| reserve short | true | 5 | 3 | 13 | 3 | yes |
| reserve 0 | true | 5 | 0 | 13 | 0 | no |
| reserve negative (guard) | true | 5 | -4 | 13 | 0 | no |
| empty, reserve short | true | 0 | 7 | 12 | 7 | yes |
| flag false, partial | false | 5 | 30 | 12 | 7 | yes |
| flag false, full | false | 12 | 30 | 12 | 0 | no |
| flag false, empty | false | 0 | 30 | 12 | 12 | yes |
| no-clip weapon | true | -1 | 30 | maxClip -1 → -1 | 0 | no |
| over target (guard) | false | 13 | 30 | 12 | 0 | no |

Plus these checks:
- **start = completion:** for each row, `RoundsToLoad` evaluated twice with the same `clip` gives the same value
  (it documents the `DefaultReload` / `ItemPostFrame` agreement).
- `HKUSP_CHAMBER == true`.
- A context built with the default constructor argument reports `CanChamberRound() == false`. This uses a
  minimal test context in the self-test with a null layer, construct-only; if the layer cannot be null, the
  case is replaced by a `static_assert` on the default argument.

### 7.2 Smoke evidence (logs in `evidence/`; `developer 2`; the USP's existing `TFSHOT` / `ALERT` lines plus a new `TFRELOAD start clip=X reserve=Y target=T load=L` and `TFRELOAD done clip=X reserve=Y` pair at `at_aiconsole`)

| ID | Run | Pass condition (criterion) |
|---|---|---|
| E1 | build + `TF_DEV_TESTS`, `tf_weapons_selftest` | clean x64 build; all PASS |
| E2 | SP de_crossfire, spawn (12 + 24); fire 7, reload | 5 + 24 → 13 + 16; the log `load=8` (2, 5) |
| E3 | reload at 13 | nothing happens: no animation, no sound, no log line (4) |
| E4 | fire 1 (12), reload; then empty the gun and let it auto-reload | 12 → 13 with the reserve −1; empty → 12 (3, 4, 5) |
| E5 | HUD at 13; screenshot | shows 13 and the right reserve (7) |
| E6 | 13 presses | 13 shots; the 13th plays the last-round animation; the 14th press dry-clicks once (10) |
| E7 | `tf_spread_debug 1`: fire 5, reload 12 → 13 | the readout shows a `reset` and resting spread after the reload starts (11) |
| E8 | reserve 3, clip 5, reload; then reserve 0 | 8 + 0; then no reload (5) |
| E9 | 13 loaded, press G, pick it up | 13 loaded after the pick-up (9) |
| E10 | `give weapon_hkusp` to a player without one; impulse 101 | fresh 12 loaded (9) |
| E11 | listen server + second client; client B (`cl_lw 1`) does E2 and E4 | B's predicted log lines equal the server lines; no visible correction of the HUD count; repeat with `cl_lw 0` (8, 13) |
| E12 | switch weapon (or drop) halfway through a reload | nothing added; the reserve is unchanged |

## 8. Risks

- **R1:** future code that assumes `m_iClip <= iMaxClip()` (for example a HUD bar). Mitigation: §2.2 lists today's
  uses, and the `TACTICAL_FORCE.md` note states "the clip may be `iMaxClip() + 1` for chamber weapons".
- **R2:** realism versus CS feel. This is a documented, intended deviation from CS 1.6 parity (F11.3 note).

## 9. Extensibility

A future weapon declares its chamber value in one constructor argument: rifles typically true, revolvers or
open-bolt SMGs false. Nothing else changes.

## 10. Done when

- The fork PR is merged and tagged `tf-base-15`, and the `hl` PR bumps the gitlink.
- The self-tests pass and E1-E12 pass with logs. No `Host_Error` in SP or MP.
- The engine is untouched. No Valve/CS content is committed.
- The conventions followed are: PrimeXT style, pure math in a `game_shared/weapons/tf_*.h` header with
  `TF_DEV_TESTS` cases, and the fork branch, tag and gitlink rules.

## 11. Open questions for the human (each has a default the developer builds)

- **OQ-F1 — The truncated message:** "For HK USP, it has ..." was cut off. Default: **the HK USP has a chamber
  (flag true), so 12 + 1 = 13**, matching the real USP .45. Please confirm, or say what the sentence was
  meant to say.
- **OQ-F2 — Fresh weapons and the spawn loadout:** default: a fresh USP has **12** loaded (an empty chamber,
  like a just-inserted magazine), plus 24 reserve. A reload tops it up to 13 for 1 reserve round. The
  alternative is to spawn with 13 loaded (12 + 1, reserve 24), as a pre-chambered carry gun.
- **OQ-F3 — Tactical vs empty reload animation and timing:** the model has **one** reload sequence (index 5,
  2.71 s, including slide-back and slide-release sounds). CS 1.6 also uses one reload and 2.7 s. Default: the
  same animation and 2.7 s for both. A shorter tactical reload would need either a new animation (none in the
  addon) or a time cut that clips the sequence. Not proposed.
- **OQ-F4 — Existing tests:** none must change (§7). No confirmation needed; recorded for completeness.
