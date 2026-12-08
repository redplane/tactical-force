# P15al: Flashbang effective range 15 m (its own constant; the M61 stays 8 m): architecture design

- **Task:** P15al (`plans/2026-12-07_2026-12-11/p15al-flashbang-range-15m/`). Feature ID: none yet. Source: the human, 2026-12-08, relayed
  by the coordinator: "raise the flashbang's effective range to **15 meters**". The M61's 8 m radius does not change.
- **Gap (for the product-owner):** this folder has no `description.txt` and `features.md` has no P15al entry. The architect does not write
  them (product-owner owned); this design is written against the human's sentence above and the defaults of section 0.
  The task ID **P15al** is the next free one found in `plans/` and `TACTICAL_FORCE.md` (P15ak is the latest); the coordinator confirms it.
- **Depends on:** P15ag (the flashbang: `tf_grenade::Def::blastKind`, `TF_FlashBlast`, `tf_flashbang` pure rules, `tf_test_flashbang`, the map
  `tf_flashtest`; merged, tags up to 166), P15ak (latest merge, tag `tf-base-167`).
- **Branches:** fork `redplane/PrimeXT` `tf/p15al-flashbang-range` from the latest `tf-base-N` tag when the work starts (**167** today); PR into
  the fork's `master`, tag `tf-base-N+1`. hl `features/p15al-flashbang-range` bumps the `game/primext` gitlink and carries this plan folder and
  its evidence. **No engine change, no map change, no network change** (`TFFlash` unchanged; the `TE_DLIGHT` radius byte stays in range, see D3).
- **Status: READY (final).** The human answered section 0 on 2026-12-08 (relayed by the coordinator): **Q-R1 = (a), Q-R2 = (a), Q-R3 = (a)**,
  the proposed defaults, so the design below stands as written. The existing-test rewrites of section 5.2 are part of that design and are
  treated as approved; the human did not comment on them separately (flagged to the coordinator for an explicit confirmation if wanted).
  Task ID **P15al** confirmed by the coordinator (unused elsewhere in `plans/`, `TACTICAL_FORCE.md` and the fork's branches).
- **Author:** architect agent, 2026-12-08. No production code.

## 0. Questions for the human (answered 2026-12-08)

**Answers [human] 2026-12-08: Q-R1 (a), Q-R2 (a), Q-R3 (a).** That means:
- the radius is 15 m, where every effect reaches zero, with the same linear falloff;
- the damage shares the 15 m radius (no `damageRadius` column);
- the thrower is not exempt from his own flash.

The alternatives below are kept for the record only.

| # | Question | Proposed default (this design; **chosen**) | Alternatives |
|---|---|---|---|
| **Q-R1** | **What "effective range" means.** Today one radius R does everything: the flash, the ears (tinnitus + muffle) and the damage all fall **linearly from full at 0 m to nothing at R** (`max( 0, 1 - d / R )`). So with R = 8 m, at 4 m a player gets half a flash (2.5 s), at 7 m a weak 0.6 s one with no muffle. | **(a) R = 15 m:** the distance where every effect reaches zero. The falloff stays linear, so a full 5 s flash still needs 0 m, half (2.5 s) is at 7.5 m (was 4 m), and the muffle (strength 0.25 or more) now reaches 11.25 m (was 6 m). | **(b) Full strength out to 15 m**, then a falloff band beyond it to an outer distance the human names (e.g. 20 m): a new `FLASHBANG_FULL_RANGE_M` plus outer radius and a new range curve. **(c) 15 m is the distance where the flash is still "real"** (e.g. half strength at 15 m, so zero at 30 m). |
| **Q-R2** | **Does the damage reach 15 m too?** (15 damage at the centre, linear to 0 at the radius; today the flash and the damage share the one `blastRadius`) | **Yes, one radius:** 15 damage linear to 0 at 15 m (about 6 damage at 9 m, 11 at 4 m). No new table column. | **Damage stays 8 m**, only the flash and the ears reach 15 m: one new `Def` column (`damageRadius`), set to `blastRadius` for every other row. |
| **Q-R3** | **The thrower now flashes himself on a normal throw.** The standing throw lands at 12 m (run 15 m). With R = 8 m the thrower was out of range; with 15 m a thrower who watches his own grenade at 12 m gets strength 0.2 (a 1.0 s flash, a short ring, no muffle), 0.19 facing away. P15ag rule: "everyone in range the same: the thrower and team mates too". | **Accept it** (the P15ag rule stays: no thrower exemption). | Exempt the thrower from the flash (not from the damage); or raise the flashbang's throw range. |

The light of the blast (`TE_DLIGHT`) lights "the whole effect radius" (P15ag); with the default it grows from 8 m to 15 m (byte 31 to 59). This is
a look, judged on the evidence screenshots, not a question; if it looks too large the developer reports it and the human decides.

## 1. Goal

The flashbang's effect radius is its own constant, 15 m, in its header; the M61 keeps 8 m; every flashbang rule, self-test and document that
assumed "the flashbang's radius is the M61's 8 m" follows the new value, in single-player and multiplayer alike.

## 2. What depends on the radius (audit of the current code, `tf-base-167`)

| Where | Use of the flashbang radius | Change |
|---|---|---|
| `game_shared/weapons/flashbang.h:31` | `#define FLASHBANG_BLAST_RADIUS_M M61_BLAST_RADIUS_M` (8 m) | **Own value 15.0f** (D1). |
| `game_shared/weapons/flashbang.h:3` (file comment) | "8 m effect radius (the M61's)" | Wording: 15 m, own value, [human] 2026-12-08. |
| `game_shared/weapons/tf_grenade.cpp:27` | the flashbang `Def` row: `FLASHBANG_BLAST_RADIUS_M * kInchesPerMeter` -> `blastRadius` | **None** (reads the macro: 590.55 u). |
| `game_shared/weapons/tf_flashbang.cpp:50, 62` | `StrengthFor` (`s.range`) and `Damage` use `d.blastRadius` | **None** (radius-generic pure rules). The effect time (strength x 5 s), the muffle threshold 0.25, the wall curves, the 1 m wall cap, facing x 0.95: all unchanged and independent of R. |
| `server/tf_player_grenade.cpp:270` | `TE_DLIGHT` radius byte `(int)( blastRadius / 10 )` | **None** in code: 590.55 / 10 = 59, fits a byte (D3). |
| `server/tf_player_grenade.cpp:286` (`TF_FlashBlast`) | `R = def.blastRadius`: the `UTIL_FindEntityInSphere` damage loop and the eye loop's `dist < R` cut | **None** in code. The paths (`TF_FlashPath`) are line traces bounded by the 1 m wall cap and 16 segments, not by R: a 15 m path costs at most the same 16 segments. The eye loop already visits every client (no PVS cut), so a player out of the blast's PVS within 15 m is still flashed (as before within 8 m). |
| `server/tf_player_grenade.cpp:338` (`Explode`) | the `hits=` count of the `TFGREN explode` log uses the radius | **None** (the log shows `radius=590.6`). |
| `server/tf_player_grenade.cpp` `TF_FragBlast`, `m61.h:29`, `M61_SHAKE_RADIUS_M` and its `static_assert` | the M61 | **None** (the M61 keeps 8 m; asserted in 5.1). |
| Bots (SyPB), NPCs | no code reads the flashbang radius (grep of `tf_grenade::` / `FLASHBANG_` consumers: none in bot or NPC code) | **None**. |
| `client/tf_flashbang_selftest.cpp` | `kR = 8 m`; `TestFlashTable` pins 314.96 u **and "the flashbang radius equals the M61's"**; `TestFlashStrength` pins 4 m = half | **Change** (5.2). |
| `server/game.cpp` `Cmd_TestFlashbang_f` (`tf_test_flashbang`) | blast checks pin R = 8 m: 4 m = byte 128 / 7.5 damage, "9 m: outside, no message", "7.1 m: weak, no muffle", wall / glass / facing lanes at 2 m use the factor 0.75 = 1 - 2/8 | **Change** (5.2). |
| `client/tf_grenade_selftest.cpp:76, 97, 237` | the M61 row (314.96 u), the shake rule `shakeRadius == 0 or >= blastRadius` (flashbang shake 0) | **None** (M61 unchanged; still passes). |
| `content/tactical-force-src/maps/tf_flashtest.map`, `scripts/maps/gen_flashtest_map.py` | room inner x up to 640 u (16.26 m) from the blast point | **None**: every new check point fits (the farthest is 15.5 m = 610.24 u, the player hull ends at 626 u < 640). |
| `game/primext/TACTICAL_FORCE.md` section "Flashbang (P15ag)" (lines 1544, 1546) | "the 8 m radius (the M61's radius)", "R = 8 m = 314.96 u" | **Change** (6). |
| `CLAUDE.md`, the three agent wiring blocks | the grenade rule names `<W>_BLAST_RADIUS_M` generically; no flashbang number | **None**. |
| `plans/.../p15ag-flashbang-grenade/*` | historical (8 m) | **None** (records stay as written). |

## 3. Design

- **D1, the constant.** `flashbang.h`: `#define FLASHBANG_BLAST_RADIUS_M 15.0f // m, [human] 2026-12-08: the effective range (was the M61's 8 m)`,
  plus `static_assert( FLASHBANG_BLAST_RADIUS_M > 0.0f, ... )`. No reference to `M61_BLAST_RADIUS_M` remains in the flashbang header (the
  `#include "weapons/m61.h"` stays: removing it is out of scope and may break a transitive include).
- **D2, no rule change.** `tf_flashbang` stays radius-generic (Q-R1 default (a)). The strengths for the default:
  `range( d ) = 1 - d / 590.55 u`: 2 m 0.8667, 4 m 0.7333, 7.5 m 0.5, 9 m 0.4, 11.25 m 0.25 (muffle limit), 13.5 m 0.1, 14.7 m 0.02 (no effect
  below), 15 m 0. Effect length = strength x 5 s; damage = 15 x range x wall.
- **D3, the light.** `TE_DLIGHT` radius byte becomes 59 (590 u). No code change. Add a `static_assert`-free check in the self-test
  (5.1: `blastRadius / 10 < 256` for every row) so a later larger radius cannot wrap the byte silently.
- **D4, SP / MP.** `TF_FlashBlast` and `CBasePlayer::TF_ApplyFlash` run identically under `CHalfLifeRules` and `CHalfLifeMultiplay` (no game-rules
  hook): the change is one shared constant, and every test of section 5 runs in both.
- **Alternatives (not chosen: the human picked (a) for all three on 2026-12-08; kept for the record):** Q-R1 (b) adds `FLASHBANG_FULL_RANGE_M` and a `fullRange` `Def` column, and
  `RangeFactor( d, full, R )` = 1 up to `full`, linear to 0 at R (new branches in `TestFlashRange`); Q-R2 "damage stays 8 m" adds a `damageRadius`
  column used by `Damage` and the sphere search (search radius = max of the two); Q-R3 "exempt the thrower" adds an owner check in the eye loop
  only. Each changes only the rows named here; the design is re-issued if one is picked.

## 4. Database / API / environment variables

None (no database, no endpoint, no config key, no cvar).

## 5. Tests to define

All in the test build (`#ifdef TF_DEV_TESTS`). Pass criteria: `tf_grenade_selftest` (client; runs the `TestFlash*` functions) reports 0 failed;
`tf_test_flashbang <client#>` prints `TFFLASHTEST single-player: ok` on `tf_flashtest` in SP and `TFFLASHTEST multiplayer: ok` on a listen
server with a second client.

### 5.1 New checks

`game/primext/client/tf_flashbang_selftest.cpp`, `TestFlashTable`:
- the flashbang row: `blastRadius` = 590.55 u (15 m, eps 0.1), and `blastRadius > m61->blastRadius` (replaces the "equal to the M61's" pin);
- the M61 row still 314.96 u (8 m): the M61 is not touched;
- every row's light byte fits: `At( i ).blastRadius / 10 < 256` for every `tf_grenade::At( i )`.

`game/primext/server/game.cpp`, `Cmd_TestFlashbang_f` (blast section, lane 0, open, facing the blast):
- **9 m (354.3 u), the proof of the change:** a message is sent, afterimage and tinnitus 102 +-3 (0.4 x 255), damage `15 x 0.4` = 6 (window
  [lostWant - 1.2, lostWant + 0.1], the whole-point truncation rule of P15ag), muffle on (0.4 >= 0.25), lasting 2.0 s (+-0.25).
- **15.5 m (610.24 u), outside:** no message, lost < 0.01 (replaces the "9 m outside" check).
- **13.5 m (531.5 u), weak:** tinnitus 20..40 (0.1 x 255 = 25.5) and no muffle (replaces the "7.1 m weak" check).

### 5.2 Existing tests that must change (approved with the design, 2026-12-08; no separate human comment, flagged to the coordinator)

They pin the old 8 m radius on purpose; the human's new value makes them wrong. Each is rewritten to derive its expectation from the row's
radius (`fd->blastRadius` / `FbRow()->blastRadius`) wherever possible, so a later radius change moves them with it, plus the one literal pin of 5.1.

| Test | Today | After |
|---|---|---|
| `client/tf_flashbang_selftest.cpp` `kR` | `8.0f * kInchesPerMeter` | `FLASHBANG_BLAST_RADIUS_M * kInchesPerMeter` (15 m) |
| `TestFlashTable` (first check) | `Near( f->blastRadius, 314.96 )` and `Near( f->blastRadius, m->blastRadius )`, label "radius 8 m = the M61's" | 590.55 u and `>` the M61's, label "radius 15 m (own value; the M61 keeps 8 m)" |
| `TestFlashRange` | label "0.5 at 4 m, 0 at 8 m" (the math uses `kR`) | label "0.5 at R / 2, 0 at R (15 m)"; math unchanged |
| `TestFlashStrength` (2nd to 5th checks) | 157.48 u (4 m) = half the radius: 0.5 x ... | `kR * 0.5f` (7.5 m) for the half-strength cases; same expected values (0.5, 0.5 x 0.95, 0.5 x 0.797, 0.5 x 0.975); labels say "half the radius" |
| `TestFlashStrength` (last check) | "at 8 m everything is 0" | "at R (15 m) everything is 0" (uses `kR`) |
| `server/game.cpp` blast at 4 m | img / tin 128 +-2, lost 6.4..7.6, muffle 2..3 s | img / tin 187 +-2 (0.7333), lost window around 11.0, muffle 3.4..3.9 s (5 x 0.7333 = 3.67) |
| `server/game.cpp` "blast at 9 m (outside the 8 m radius): no message" | outside | becomes the 9 m inside check of 5.1 |
| `server/game.cpp` "blast at 7.1 m: weak, no muffle" | tin 20..40 at 280 u | moved to 13.5 m (5.1); at 7.1 m the tinnitus is now 134 with muffle |
| `server/game.cpp` wall lanes at 2 m (`walls[]` loop, lane 8) | `tinWant = 0.75 x f x 255`, `lostWant = 15 x 0.75 x f` | factor `r2 = 1 - kFlashEye2m / fd->blastRadius` (0.8667): e.g. 8 u wall tin 176, lost 10.4 |
| `server/game.cpp` glass lanes 5 and 6 at 2 m | img / tin 191 +-3, lost 10.0..11.35 | 221 +-3 (`r2 x 255`), lost window around 13.0 |
| `server/game.cpp` facing away at 2 m | img `191.25 x 0.95`, tin 191 | img `r2 x 255 x 0.95` (210), tin 221 |
| comments in `server/game.cpp` (the lane 0 "0 / 4 / 9 m checks") and the `scene far` note | 8 m wording | 15 m wording (the scenes stay; `far` 6 m is now strength 0.6) |

Unchanged and still passing: `TestFlashWalls`, `TestFlashFacing`, `TestFlashOverlay`, `TestFlashModel`, `TestFlashRegistry`, `TestFlashbangContext`,
`TestGrenadeTable` / `TestGrenadeRegistry` (M61 pins), the path checks of `tf_test_flashbang` (lane geometry at 2 m), `scripts/maps/tests/test_gen_flashtest_map.py`
and `gen_flashtest_map.py --check` (no map change).

### 5.3 Runs (SP and MP, test build `TF_EXPECT_KIND=test`, own worktree and dist, never the user's `dist\x64`)

1. Clean x64 test build and real build (`scripts\build-game.bat x64 test`, `scripts\build-game.bat x64`).
2. **SP:** `scripts\run.bat x64 +map tf_flashtest`: `tf_grenade_selftest` (0 failed), `tf_test_flashbang 1` (`TFFLASHTEST single-player: ok`; it
   includes the multi-item case: an M61 and two flashbangs carried, drop one type, the other stays).
3. **MP:** listen server `+maxplayers 4 +map tf_flashtest` with a second client: `tf_test_flashbang 1` and `tf_test_flashbang 2`
   (`TFFLASHTEST multiplayer: ok` for both), and a cross-client case: client 2 stands on lane 0 at 9 m, client 1 detonates (`scene` / `fire`
   stages): `TFFLASH hit ... d=9.00 ... range=0.400` and `TFFLASH send p=2` in the log, the second client's log has `TFFLASH show img=102`.
4. **Real throws, SP and MP:** a standing throw that lands at about 10-12 m with a player (SP: the player himself, Q-R3; MP: the second client)
   at 9-12 m from the landing point: the log shows a non-zero `range=` for him. Screenshots (1600x900, `run.bat`): the flash at 9 m in SP and in
   MP, and one of the blast light (D3) for the human's look check.
5. **M61 regression, SP and MP:** `tf_test_grenade` still passes its half-radius checks at 4 m and "1 m past the radius (9 m) does no damage".
6. Real-build smoke: SP map and listen server with a second client, a flashbang thrown, no `Host_Error`.

## 6. Files to create / change

Fork (`game/primext`, branch `tf/p15al-flashbang-range`):
- `game_shared/weapons/flashbang.h`: D1 (the constant, its comment, the static_assert, the file comment line 3).
- `client/tf_flashbang_selftest.cpp`: 5.1 and 5.2.
- `server/game.cpp`: `Cmd_TestFlashbang_f` checks and comments (5.1, 5.2).
- `TACTICAL_FORCE.md`, section "Flashbang (P15ag)": "up to 15 damage to every player and NPC in the **15 m** radius (its own value since P15al,
  human 2026-12-08; the M61 keeps 8 m)" and "R = **15 m = 590.55 u**", plus one line "P15al: radius 8 m -> 15 m; the falloff is unchanged
  (half strength at 7.5 m, muffle out to 11.25 m)".

hl (branch `features/p15al-flashbang-range`): the `game/primext` gitlink bump; this folder (`architecture-design.md`, the developer's
`implementation-plan.md`, `evidence/`). No change to `content/`, `scripts/`, the FGD (no new weapon), the data files, `CLAUDE.md` or the agent files.

## 7. Contract

```cpp
// game_shared/weapons/flashbang.h
#define FLASHBANG_BLAST_RADIUS_M	15.0f		// m, [human] 2026-12-08 (the effective range; was the M61's 8 m)
static_assert( FLASHBANG_BLAST_RADIUS_M > 0.0f, "P15al: the flashbang has a radius" );
```
`tf_grenade::Def`, `tf_flashbang::*`, `TF_FlashBlast`, `TFFlash` and `CPlayerGrenade` signatures: unchanged.

## 8. Done when

- The flashbang row's `blastRadius` is 590.55 u and the M61's is still 314.96 u.
- `tf_grenade_selftest` 0 failed; `tf_test_flashbang` ok in single-player and multiplayer (both clients) on `tf_flashtest`; `tf_test_grenade` ok in both.
- The SP and MP runs of 5.3 show a flash at 9 m (it did nothing before), none at 15.5 m, with logs and screenshots in `evidence/`.
- Clean x64 test and real builds; real-build smoke run with no `Host_Error`; `TACTICAL_FORCE.md` updated; fork PR merged and tagged, hl PR bumps the gitlink.
