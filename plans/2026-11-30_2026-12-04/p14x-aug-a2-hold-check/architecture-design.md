# P14x — AUG A2 third-person hold check: architecture design

- **Task:** P14x (`plans/2026-11-30_2026-12-04/p14x-aug-a2-hold-check/`). Feature ID: **F14.21**.
- **Depends on:** none in this round (independent of P14v / P14w; may run in parallel). Background: P12r (AUG A2), P12q (scoped weapons), P12z (CS player
  model hold sets), P13e / P13j (back weapon), P14r (the test-build devplayer NPC used for the screenshots).
- **Shape:** two phases. **Phase 1 (evidence and proposal)** changes nothing in the real game: it adds one test-build-only dev command and produces the
  screenshot report. **Phase 2 (only if the human approves a change)** changes the AUG's hold. Fork branch `tf/p14x-aug-hold-check` from the latest
  `tf-base-N` at branch time (P14v / P14w may have moved it), tagged with the next free number at merge; hl branch `features/p14x-aug-hold-check`.
- **Status:** Phase 1 **ready** once the human approves this design (Q-X1 decides whether the dev command is acceptable under acceptance criterion 2).
  Phase 2 **BLOCKED — awaiting the human's keep / change decision** on the Phase 1 report, and the existing-test changes of section 8.3 (only
  if a change is chosen).
- **Author:** architect agent, 2026-12-02. No production code. References: **[RGD]** ReGameDLL_CS `1f16a7f25c14225931f8df1abc51f68d18ded839`
  (`wpn_shared/wpn_aug.cpp:66`, `wpn_famas.cpp:72`, `wpn_awp.cpp:63`, `wpn_sg552.cpp:65`, `wpn_m4a1.cpp:74-91`), fetched 2026-12-02; fork `tf-base-105`
  (`aug_a2.cpp:89-91`, `tf_player_anim.cpp:19-30`, `game_shared/weapon_context.cpp:350-355`, `server/player.cpp:738-758`, `game_shared/npc/tf_npc_player.cpp:96-109`,
  `server/npc/npc_dev_player.cpp`, `client/r_view.cpp:90`); the installed `terror.mdl` source parsed as data (`python -I`).

## 0. Questions

| # | Question | Answer / default |
|---|---|---|
| Q10 | Separate task, nothing changes until approved | **[human]** as recommended. |
| **Q-X1** | Phase 1 needs the `carbine` hold shown with the AUG's own p_ model, but nothing in the game can show it today. Is a **test-build-only** dev command (`tf_dev_hold`, section 3) acceptable under "nothing in the game changes until the human approves"? It is compiled only with `TF_DEV_TESTS` (the real game is byte-for-byte unaffected in behaviour) and stays useful for the later MP7 hold change. | **[architect default] yes.** Alternative with no code at all: photograph the `carbine` hold with the P90 in hand (the P90 deploys `carbine` today) next to the AUG; the pose is the same, only the gun differs. |
| Q-X2 | The check found that CS also holds the **FAMAS** with `carbine` (`wpn_famas.cpp:72`); TF's FAMAS uses `ak47` like the AUG. | Out of scope here (the description: "any other weapon's hold" is out). Reported for the human; a later task if wanted. |

## 1. Goal

Show the human, on third-person screenshots, how the AUG A2 is held today next to how Counter-Strike holds it, propose keep or change with the
reason, and make the approved change (if any) without touching any other weapon's hold or the AUG's back-weapon drawing.

## 2. Findings (the check itself)

### 2.1 How the hold is chosen in TF today

- `CAugA2WeaponContext::Deploy` passes `"ak47"` to `DefaultDeploy` (`aug_a2.cpp:91`; its comment "the CS AUG uses carbine, which HL's player.mdl
  lacks" is outdated since P12z: `terror.mdl` has `carbine`).
- The AUG's class is `WeaponClass::MarksmanRifle`; `tf_player_anim::ForClass( MarksmanRifle )` = `kRifleSet` = `{ hip "ak47", scoped "rifle",
  reload pose }` (`tf_player_anim.cpp:19-27`), the same set as Rifle and SniperRifle. `CBaseWeaponContext::PlayerAnimExtension` resolves it:
  **hip (unscoped) `ak47`, scoped (`IsAimingScoped()`, FOV < 90) `rifle`**; the server logs `TFPANIM ext=ak47->rifle zoomed=1` on the switch
  (`player.cpp:752-756`).
- **The AUG is the only `MarksmanRifle`** in the registry (AWP, AR-10, Dragunov are `SniperRifle`), so a class-row change affects only the AUG.
- Reload pose: `ref_/crouch_reload_ak47` (91 f @ 30 = 3.0 s) scaled to `AUGA2_RELOAD_TIME` 3.3 s (rate 0.909).
- The back weapon (P13e / P13j) is drawn on the `Bomb` bone from the AUG's `backWeapon` row; it is not drawn while the AUG is in the hand and
  does not depend on the hold. The ground row is independent too.

### 2.2 How Counter-Strike holds it ([RGD])

| Weapon | CS extension | Zoom changes it? |
|---|---|---|
| AUG | `carbine` (`wpn_aug.cpp:66`) | **no** (the AUG's `SecondaryAttack` only sets the FOV) |
| FAMAS | `carbine` (`wpn_famas.cpp:72`) | — |
| SG552 | `mp5` (`wpn_sg552.cpp:65`) | no |
| AK-47 | `ak47` | — |
| M4A1 | `rifle` | — |
| AWP | `rifle` (`wpn_awp.cpp:63`) | no |

So CS holds the AUG with **one** set, `carbine`, scoped or not. TF differs twice: hip `ak47` instead of `carbine`, and a switch to `rifle` while scoped.

### 2.3 The sequences on `terror.mdl` (all present; nothing would have to be faked)

| Set | aim (ref / crouch) | shoot | reload |
|---|---|---|---|
| `ak47` (TF hip today) | 2 f @ 30, 9 blends | ref 6 f @ 30 (0.167 s), crouch 5 f @ 30 | 91 f @ 30 = 3.0 s |
| `rifle` (TF scoped today) | 2 f @ 30, 9 blends | 6 f @ 20 (0.25 s) | 91 f @ 30 = 3.0 s |
| `carbine` (CS) | 2 f @ 30 | 5 f @ 15 (0.267 s) | **61 f @ 30 = 2.0 s** (scaled to 3.3 s: rate 0.606, inside [0.1, 10]) |

`carbine` is already used by the P90 (P13c) and passes the existing `TestModelSequences` / `TestReloadRateLive` / P13h stance-swap checks.

## 3. Phase 1 design (evidence; no real-game change)

### 3.1 Test-build dev command `tf_dev_hold` (Q-X1 default)

- **Server command, test build only** (`#ifdef TF_DEV_TESTS`, registered next to `tf_dev_npcplayer` in `server/npc/npc_dev_player.cpp` or with the
  other server `tf_dev_*` commands): `tf_dev_hold <weapon-code> <hip-ext> [<scoped-ext>]` sets a one-row override; `tf_dev_hold off` clears it;
  `tf_dev_hold` alone prints the current row. Codes resolve through `tf_weapon_registry::Resolve`; an unknown code or an extension longer than
  31 characters prints a usage line and changes nothing.
- **Where it applies:** `CBaseWeaponContext::PlayerAnimExtension` (both the player's `CurrentAnimExtension` and the server-side reload pose use it)
  and `tf_npc_player::ExtensionFor` (the devplayer NPC): if the override row's weapon id equals the weapon, the override's hip (or scoped, when
  aiming scoped and a scoped ext was given) is returned instead of the class rule. Compiled out of the real game.
- The pure decision lives in `tf_player_anim` so it can be unit-tested: `const char *ApplyDevHold( const DevHold *row, int weaponId, bool scopedAim,
  const char *resolved )` (returns `resolved` when `row` is null, the id differs, or the field is empty). Declared under `#ifdef TF_DEV_TESTS`.
- It is a diagnostic only: no save, no networking change (the server picks the player's sequence; clients see the result), cleared on map change.

### 3.2 Screenshot procedure (developer, test build, own worktree dist, `scripts\run.bat`, 1600x900)

Map `fy_dust_c11`, SP. Two subjects, both side-on (`tf_npc_camside 120`) and from behind-right:

1. **Devplayer NPC with the AUG** (`tf_npc_spawn type=devplayer aug-a2`), driven by `tf_dev_npcplayer stand|crouch|fire`. The NPC never scopes, so the
   scoped pose is shown by forcing its extension: `tf_dev_hold aug-a2 rifle`.
2. **The player in third person** (`thirdperson`, `tf_dev_cam_yaw 90` and `135`) for the scoped case with the real zoom path (`TFPANIM ... zoomed=1`
   in the log), and a second client on a listen server (`+maxplayers 4`) looking at the first for the same pose from outside.

Matrix (each image named `aug-<hold>-<stance>-<action>-<aim>.png` under `plans/.../p14x-aug-a2-hold-check/evidence/`, small JPEG/PNG crops, never
large screenshots in git):

| Hold | Stances | Actions | Aim |
|---|---|---|---|
| **Today**: `ak47` hip / `rifle` scoped (no override) | standing, crouched | idle, firing | unscoped, scoped |
| **CS**: `carbine` (`tf_dev_hold aug-a2 carbine carbine`) | standing, crouched | idle, firing | unscoped, scoped |
| **Hybrid** (`tf_dev_hold aug-a2 carbine rifle`) | standing, crouched | idle, firing | scoped only (hip = CS) |

Plus one reload frame per hold (standing) and one reference shot of a P90 (`carbine`) and an AK-47 / FAMAS (`ak47`) for scale. The developer
verifies each image against its reference (side by side) before it goes to the human (memory: verify visual evidence first).

### 3.3 Proposal (written into the report next to the images; the human decides)

| Option | Hip | Scoped | For | Against |
|---|---|---|---|---|
| **K — keep** | `ak47` | `rifle` | no change; the scoped stance reads as "aiming through a scope" like the AWP / AR-10 / Dragunov | not CS; the bullpup is held like a long rifle |
| **C1 — CS** | `carbine` | `carbine` | exactly CS | scoped and unscoped look the same to other players (no visible "scoped" cue, as in CS) |
| **C2 — hybrid** | `carbine` | `rifle` | CS hip hold; keeps TF's scoped cue shared by every scoped weapon | a mix: the scoped pose is not CS |

**Architect's provisional recommendation: C2**, to be confirmed or replaced on the screenshots: `carbine` is the CS hold and fits a compact bullpup
(the P90 uses it too), and keeping `rifle` while scoped preserves the cue every other TF scoped weapon gives. If the screenshots show the AUG's
p_ model sitting badly in the `carbine` hands (the p_ model is bone-merged on the right hand; a long bullpup can clip the left arm in a compact
pose), the recommendation becomes **K**, with that image as the reason. Phase 1 ends with the report handed to the human; nothing else changes.

## 4. Phase 2 design (only if the human approves C1 or C2)

| Choice | Change |
|---|---|
| C1 | `tf_player_anim`: new `kMarksmanSet = { "carbine", nullptr, true }` (scoped nullptr = same as hip) and the `MarksmanRifle` row points to it; `aug_a2.cpp` `Deploy` passes `"carbine"` (or `AUGA2_HOLD_EXT "carbine"` if P14w's `holdExt` has landed); the outdated comment fixed. |
| C2 | as C1 with `kMarksmanSet = { "carbine", "rifle", true }`. |

Rationale for a class row rather than a per-weapon special case: the AUG is the only `MarksmanRifle`, the set is data (`AnimSet`), and a future
marksman rifle inherits a stated rule (the class name is the documented reason). `kRifleSet` (Rifle, SniperRifle) is untouched, so the FAMAS,
AK-47, AWP, AR-10 and Dragunov keep `ak47` / `rifle`. The `tf_npc_player::ExtensionFor` path follows through `ForClass` (no change). The back weapon,
ground row, AUG stats, sounds and models are untouched. `TACTICAL_FORCE.md`: the P12z hold table row for the AUG.

Phase 2 evidence: the same matrix as 3.2 for the chosen hold without the override (`tf_dev_hold off`), the back-weapon screenshot of the AUG
(right side, standing) unchanged, a smoke run where the USP, MP7, P90, FAMAS, AWP and M3 log the same `TFPANIM ext=` as before, self-tests,
real-build smoke run, no `Host_Error`.

## 5. Database / API / environment

None. (`tf_dev_hold` is a console command in the test build, not configuration.)

## 6. Files to create / change

Phase 1 (fork): `game_shared/weapons/tf_player_anim.{h,cpp}` (`DevHold`, `ApplyDevHold`, test build only), `game_shared/weapon_context.cpp`
(`PlayerAnimExtension` calls it under `TF_DEV_TESTS`), `game_shared/npc/tf_npc_player.cpp` (`ExtensionFor` calls it), the command registration
(`server/npc/npc_dev_player.cpp`), `client/tf_player_anim_selftest.cpp` (new test), `TACTICAL_FORCE.md` (the test-build command list).
hl: `plans/.../p14x-aug-a2-hold-check/evidence/` (images, report), gitlink bump.
Phase 2 (fork, only if approved): `tf_player_anim.cpp`, `aug_a2.cpp`, the tests of 8.3, `TACTICAL_FORCE.md`. hl: gitlink, evidence.

## 7. Contract (signatures only)

```cpp
// game_shared/weapons/tf_player_anim.h
#ifdef TF_DEV_TESTS
struct DevHold { int weaponId; char hip[32]; char scoped[32]; };      // P14x: a test-build override of one weapon's third-person extension
void SetDevHold( const DevHold *row );                                 // nullptr clears
const DevHold *GetDevHold( void );
const char *ApplyDevHold( const DevHold *row, int weaponId, bool scopedAim, const char *resolved );
#endif
// Phase 2 only (C1 / C2): const AnimSet kMarksmanSet = { "carbine", nullptr /* C1 */ or "rifle" /* C2 */, true };
```

## 8. Tests

### 8.1 Phase 1 new self-test (test build)

| File | Function | Covers |
|---|---|---|
| `client/tf_player_anim_selftest.cpp` | `TestDevHold` | `ApplyDevHold( nullptr, ... )` returns `resolved`; another weapon id returns `resolved`; hip override unscoped; scoped override when `scopedAim` and set; scoped empty falls back to hip; empty hip returns `resolved`; `SetDevHold( nullptr )` clears; a live AUG context with the override returns it from `PlayerAnimExtension` and returns `ak47` / `rifle` again after clearing. |

### 8.2 Phase 1 existing tests

None change (the override is off by default; every existing expectation holds).

### 8.3 Phase 2 existing tests that must change (**BLOCKED — only if a change is approved, then awaiting human confirmation**)

| # | Test | Change (C1 / C2) |
|---|---|---|
| 1 | `client/tf_player_anim_selftest.cpp` line 83 (the `ForClass( MarksmanRifle )` check) | `ForClass( MarksmanRifle )` = `{ carbine, nullptr, reload }` (C1) or `{ carbine, rifle, reload }` (C2) instead of `{ ak47, rifle, reload }` |
| 2 | `client/tf_player_anim_selftest.cpp:163` (`CheckScoped<CAugA2WeaponContext>`, lines 140-157) | AUG unscoped expects `carbine`; scoped expects `carbine` (C1) or `rifle` (C2); the AWP and AR-10 calls unchanged (needs a per-call hip parameter) |
| 3 | `client/tf_player_anim_selftest.cpp:305-307` (`TestReloadRateLive`) | `{ "AUG", "ak47", ... }` -> `"carbine"` |
| 4 | `client/tf_npc_selftest.cpp:978` (`TestNpcPlayerAnim` literal list) | `{ "aug-a2", "ak47" }` -> `"carbine"` |

### 8.4 Checks

Phase 1: clean x64 builds of both kinds (the real build has no `tf_dev_hold`: `tf_dev_hold` in its console prints "unknown command"); self-tests pass;
the screenshot matrix and report; no `Host_Error`. Phase 2: section 4 evidence.

## 9. Risks

- R1 — the devplayer NPC holds the AUG with the same p_ model and the same sequences as a player, but it never scopes; the scoped images of the
  player itself (third person and second client) are the authoritative ones.
- R2 — in Phase 2, `carbine`'s 2.0 s reload pose stretched to 3.3 s (rate 0.606) may look slow; it is visible in the reload frame of the report.
- R3 — if P14w lands first with `holdExt`, Phase 2 sets `AUGA2_HOLD_EXT` instead of the literal (same value); the order does not matter otherwise.

## 10. Done when

Phase 1: the report with the screenshot matrix and the proposal is in `evidence/` and handed to the human; test build and real build clean;
self-tests pass; fork and hl PRs merged (the dev command and the evidence). Phase 2 (if approved): the chosen hold in game, its screenshots
approved, self-tests (with the confirmed 8.3 changes) pass, real-build smoke run, no `Host_Error`, the AUG's back weapon and every other
weapon's hold unchanged.
