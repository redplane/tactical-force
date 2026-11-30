# P13j — Simple back weapon (rigid hand-tuned rows), cleanup, carried-over fixes: architecture design

- **Task:** P13j (`plans/2026-11-30_2026-12-04/p13j-back-weapon-simple/`). Given directly by the human (relayed by the coordinator,
  2026-11-30), after P13i failed its measured criteria. No product-owner pass. `description.txt` is a DRAFT.
- **Depends on:** P13h (`tf-base-59`, including its ancestry gait mask). It replaces P13i. Lands as `tf-base-60` (fork branch
  `tf/p13j-back-weapon-simple` from `tf-base-59`; hl branch `features/p13j-back-weapon-simple`).
- **Status:** **ready.** The test removals in §5.1 are what the human's simplification asks for. The developer's gate records the human's
  confirmation of them, per the team rule.
- **Author:** architect agent, 2026-11-30. No production code.

## 1. Design

### 1.1 Back weapon: rigid on the `Bomb` bone, one hand-tuned row per weapon (CS:S style)

- **Bone: `Bomb`.**
  - It sits on the back surface, mid back, and is a child of `Bip01 Spine2`.
  - Since `tf-base-59` the ancestry gait mask animates it with the upper body, so it follows the torso, not the legs.
  - It is the bone the P13e/P13g path already uses (`Placement` rows, the renderer hook, `TestBackWeapon`, `TestBackAnchor`), so no new
    plumbing is needed.
  - The `Bip01 Spine2` / `Bip01 Spine` fallback chain stays for other body models.
- **Model:** the weapon's **p_** model (P13h H9, unchanged), drawn as a free model with the row's transform.
- **Row:** the existing `tf_back_weapon::Placement { weaponId, origin[3], angles[3] }`, in the `Bomb` frame, PrimeXT
  `matrix3x4( origin, angles )` convention. Eight rows plus the default row, replacing the P13f values.
- **Orientation target** (the human's words, judged on screenshots):
  - right side of the back;
  - muzzle up behind the right shoulder;
  - stock leaning in toward the buttocks, about 15° off the spine line;
  - flat against the back, close but not inside.
  - No measured gap or flatness criteria.
- **Tuning aids (dev builds, `TF_DEV_TESTS`; small and kept):**
  - The existing id-scoped `tf_dev_backweapon_ofs "x y z"` / `tf_dev_backweapon_ang "p y r"` / `tf_dev_backweapon_id` nudge the row of
    one weapon live.
  - New `tf_dev_backweapon_print` prints the active weapon's effective row as a C++ line to paste.
  - New `tf_dev_backweapon_start <code>` prints a **starting** row computed once from the p_ mesh's 3D principal axes (kept from P13h
    H9): thin axis → `Bomb`'s back direction, long axis 15° off the spine toward the buttocks, muzzle up, the mesh centre 6 u right of
    the spine at mid back. It is a starting point only; the pasted rows are hand-tuned.

### 1.2 The only hard check: no visible penetration

- New self-test `TestBackPenetration` (`client/tf_player_anim_selftest.cpp`, SKIP if a model is missing):
  - Poses `terror.mdl` in **idle, run, crouch, crouch-walk and jump** (USP in hand, `onehanded`), with the shared `CStudioBoneSetup`.
  - Places each primary's p_ with `Bomb` × its row.
  - Asserts `gapMin ≥ −1.0` u against the skinned triangles of the torso, the head and the right arm.
  - Prints one line per weapon and pose.
- **Reused pieces of `client/tf_back_fit`:** skinning, the triangle surface rasterisation and `gapMin`. Everything else in it goes (§1.3).
- **Screenshots** for the human, per weapon: from behind and from the right side, standing and crouched (`evidence/`).

### 1.3 Remove the complex machinery (tf-base-59 code; P13i was never merged)

Removed:
- the P13h two-point sling (`SlingAnchors`, `FindSlingAnchors`, `SlingRoot`, `SolveSling`, `Relief`, the anchor cache, the sling branch
  in the renderer hook);
- `SlingRow` and its table;
- `tf_dev_backweapon_solve` and `backweapon_rows.txt`;
- the `tf_backweapon_debug 4` fit and shape lines (level 4 prints one `TFBACK pen` line: per-region `gapMin`);
- `CheckKnownFail` in both self-test files.

Kept:
- the `Placement` path;
- `TestBackWeapon` and `TestBackAnchor`;
- the 3D principal axes (only for `tf_dev_backweapon_start`);
- the penetration measure.

### 1.4 Carried over from the P13i branch (port by hand from `624ed57`; it is one WIP commit)

- `tf_player_anim::PickGaitHysteresis` (run above 150 u/s, walk below 120, keep the previous in between), used by `SetAnimation` with
  `m_tfLastGait`, plus `TestPickGaitHysteresis`.
- Client `ALERT` prints verbatim: `Con_Printf( "%s", buffer )` and the warning and error variants (`client/utils.cpp`), plus
  `TestAlertVerbatim`. It is offered upstream (`Original-fix:` trailer).
- **`architecture.md`:** the P13b–P13i notes exist only in main's working copy and were never committed. Commit them in the P13j hl PR,
  plus the P13j note.

### 1.5 Docs

- **`CLAUDE.md` (developer, in this PR, plus the three agent wiring blocks):** the back-weapon convention becomes:
  "a Primary-slot weapon is drawn on the player's back with its p_ model on the `Bomb` bone; every new Primary-slot weapon adds a
  `Placement` row to `tf_back_weapon` (origin and angles in the `Bomb` frame, hand-tuned with `tf_dev_backweapon_ofs/ang/print` and
  judged from screenshots); `TestBackWeapon` and `TestBackPenetration` fail without it".
- **`TACTICAL_FORCE.md`:** the back-weapon section is rewritten to the simple row; the P13h sling and the criteria text are removed.

## 2. Database, API, environment

None. No new cvars outside `TF_DEV_TESTS` (the `print` and `start` commands).

## 3. Files

- `game_shared/weapons/tf_back_weapon.{h,cpp}`: `SlingRow` out; eight tuned `Placement` rows.
- `client/tf_back_weapon_draw.{h,cpp}`: sling and solver out; `print` and `start` commands.
- `client/tf_back_fit.{h,cpp}`: reduced to skinning, surface and `gapMin`, plus `PrincipalAxes`.
- `client/render/gl_studio_draw.cpp`: the hook back to `Bomb` × `Placement`; the level-4 `TFBACK pen` line.
- The two self-test files.
- From P13i: `game_shared/weapons/tf_player_anim.{h,cpp}`, `server/player.{h,cpp}`, `client/utils.cpp`.
- `TACTICAL_FORCE.md`. hl: the gitlink, `CLAUDE.md` plus the agent blocks, `architecture.md`, `evidence/`.

## 4. Contract

```cpp
// game_shared/weapons/tf_back_weapon.h (unchanged type): struct Placement { int weaponId; float origin[3]; float angles[3]; };
// client/tf_back_fit.h (reduced)
int   SkinVertices( const studiohdr_t *hdr, const matrix3x4 bones[], const int *boneFilter, int n, Vec3 *out, int maxOut );
float PenetrationGapMin( const Vec3 *weapon, int nw, const studiohdr_t *body, const matrix3x4 bones[], BodyRegion region );   // torso | head | rightArm
WeaponAxes PrincipalAxes( const Vec3 *posedWeapon, int n );   // tuning aid only
// game_shared/weapons/tf_player_anim.h (from P13i)
constexpr float kRunEnter = 150.0f, kRunLeave = 120.0f;
Gait PickGaitHysteresis( bool ducking, float speed2d, int airborneJump, Gait previous );
```

## 5. Tests

| Test | Covers |
|---|---|
| `TestBackPenetration` (new) | `gapMin` ≥ −1.0 u against torso, head and right arm, eight primaries × five poses |
| `TestBackWeapon`, `TestBackAnchor` (kept) | rows exist for every non-pistol weapon, finite and unique; `Bomb` anchor |
| `TestPickGaitHysteresis`, `TestAlertVerbatim` (from P13i) | as specified in P13i §8 |

**Evidence:** the `TestBackPenetration` output; the screenshots; the `TFPANIM` gait log at steady 120 to 150 u/s (no flips); a TFBACK
line with `%` printed correctly. No `Host_Error`.

### 5.1 Existing tests removed or changed (the human's simplification; confirmed at the developer's gate)

- `TestSlingLive`, `TestSlingRows`: removed, with the code they test.
- The `CheckKnownFail` helpers and their uses in `client/tf_player_anim_selftest.cpp` and `client/tf_weapons_selftest.cpp`: removed.
- `TestBackWeapon`: its row values change with the new rows. The test itself only checks presence, range and uniqueness, so it is
  unchanged.

## 6. Defaults chosen

| # | Default | Why |
|---|---|---|
| J1 | `Bomb` bone, existing `Placement` rows | Back surface, follows the torso since tf-base-59, and the path and tests already exist |
| J2 | Hand-tuned rows, judged on screenshots; the `start` command only gives a starting point | The human's choice after P13i; CS:S does the same |
| J3 | One hard check: `gapMin` ≥ −1.0 u (torso, head, right arm) in idle, run, crouch, crouch-walk and jump | No visible penetration; 1 u is under the skinning noise of a low-poly model |
| J4 | **Two back slots, prepared, not used** (human: "just prepare that in future, we can have 2 primary weapons"): `Placement` rows are keyed by (weapon id, back slot), and every row now uses slot 0. The client draw holds an array of 2 back slots per player; slot 1 is never filled. A server helper `TF_AssignBackSlots( primaries[], count, out[2] )` puts the first primary in slot 0 (a second one would go to slot 1). There is no second network field yet: slot 1 would be a second 5-bit field in `entity_state_player_t` (`game_dir/delta.lst`, for example `iuser3`'s unused bits or a new `DEFINE_DELTA( fuser3 … )` slot), documented in `TACTICAL_FORCE.md` and not added. Self-test `TestBackSlot1Unused`: slot 1 is empty for every player state, draws nothing, and `PlacementFor( id, 1 )` falls back safely | Prepares a second primary without changing behaviour or the network |
| J5 | Keep `PickGaitHysteresis` and the `ALERT` fix from P13i; drop everything else in it | Both are independent, working fixes |

## 7. Done when

- **Back weapon:** `TestBackPenetration` passes for all eight in the five poses, and the screenshots are posted for the human's review.
- **Cleanup:** the machinery is removed; no KNOWN-FAIL left.
- **Carried-over fixes:** the gait and ALERT fixes are in.
- **Merge:** the clean x64 build passes; the fork is merged as `tf-base-60`; the hl PR carries the gitlink, `CLAUDE.md` (plus the agent
  blocks), `TACTICAL_FORCE.md`, the `architecture.md` notes and the evidence.
- P13i's PRs are closed unmerged by the developer.

## 8. Change record

- **2026-11-30, human (relayed by the coordinator) approved P13j, adding verbatim:** "just prepare that in future, we can have 2 primary
  weapons".
  - Recorded as J4 (two back slots prepared, slot 0 used).
  - The former J4 (P13i carry-over) is now J5.
