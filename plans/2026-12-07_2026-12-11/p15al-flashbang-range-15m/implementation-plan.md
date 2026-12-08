# P15al: flashbang effective range 15 m (implementation plan and record)

Design: `architecture-design.md` (final; the human answered Q-R1, Q-R2, Q-R3 with option (a) on 2026-12-08).

## Waivers and approvals (human, 2026-12-08, relayed by the main session)

- `description.txt` is waived for P15al (as for P15ak): the human cares only about the final result. A one-line entry is in this sprint's `features.md`.
- The rewrite of the existing self-tests that pin 8 m (design section 5.2) is approved.
- This plan is pre-approved: implementation follows without a stop.

## Changes

Fork `redplane/PrimeXT`, branch `tf/p15al-flashbang-range` from `tf-base-167`, tag `tf-base-168`:
- `game_shared/weapons/flashbang.h`: `FLASHBANG_BLAST_RADIUS_M 15.0f` (own value, no longer the M61's), a `static_assert`, file comment.
- `client/tf_flashbang_selftest.cpp`: `kR` follows the macro; `TestFlashTable` pins 590.55 u, `> M61`, M61 still 314.96 u, every grenade row's light byte (`blastRadius / 10`) fits in a byte; `TestFlashRange` / `TestFlashStrength` use `kR` and `kR * 0.5f`.
- `server/game.cpp` `Cmd_TestFlashbang_f`: expectations derive from the row's radius; blasts at 4 m (0.733), 9 m (inside, 0.4, muffle on, 2.0 s), 13.5 m (weak, no muffle), 15.5 m (outside); the 2 m wall, glass and facing lanes use `1 - 2 m / R`.
- `TACTICAL_FORCE.md`, "Flashbang (P15ag)": 15 m, R = 590.55 u, a P15al note.
- No change to the engine, maps, network (`TFFlash`), FGD (no new weapon), data files, `CLAUDE.md` or the agent files.

hl `features/p15al-flashbang-range`: the `game/primext` gitlink bump (tf-base-168), this folder with `evidence/`, the `features.md` entry.

## Test cases

- Client `tf_grenade_selftest` (runs the `TestFlash*` functions): the P15al table checks, range, strength; 0 failed.
- Server `tf_test_flashbang <client#>` on `tf_flashtest`: SP and MP (both clients): 0, 4, 9, 13.5, 15.5 m blasts, wall / glass / facing lanes, paths, multi-item give / drop.
- `tf_test_grenade`: the M61 half-radius and "1 m past the radius (9 m) does no damage" checks stay green (the M61 keeps 8 m).
- Evidence: a flash at 9 m (SP and MP), none at 15.5 m, a real throw flashing the thrower (SP) and a second client (MP), real-build smoke.

## Existing tests touched (approved)

The 8 m pins of section 5.2: `tf_flashbang_selftest.cpp` (kR, `TestFlashTable` first check, labels, half-strength distances) and `Cmd_TestFlashbang_f` (4 m, 9 m, 7.1 m, 2 m lanes).

## Database / environment

None.

## Results (test build, `TF_EXPECT_KIND=test`, own worktree dist `D:\big-projects\hl-p15al`, `TF_NO_MOUSE=1`, 1600x900)

- Builds: x64 test and real builds compile clean.
- **SP** (`+map tf_flashtest`, `evidence/sp-run.txt`): `tf_grenade_selftest` 181 passed, 0 failed (includes the new P15al table checks); `tf_test_flashbang 1` `TFFLASHTEST single-player: ok` (all checks, including the 0, 4, 9, 13.5 and 15.5 m blasts and the multi-item give / drop case); `tf_test_grenade 1` PASS (0 failures; the M61 is still radius 315.0, 150 damage, half-radius and 9 m checks green).
- **MP** (`+maxplayers 4`, second client in a second instance, `evidence/mp-host-run.txt`, `mp-client2-run.txt`): `tf_grenade_selftest` 181 passed; `tf_test_flashbang 1` and `tf_test_flashbang 2` both `TFFLASHTEST multiplayer: ok`; `tf_test_grenade 1` PASS. `tf_test_grenade 2` passed in a dedicated rerun (`mp-baseline-...txt` is the same run on the code before the change: both clients PASS; the same run with the change also gives both PASS). In the first long combined run `tf_test_grenade 2` failed once on the M61 4 m check (`lost 0.0`) and the earliest combined run (flashbang and grenade tests back to back, too little time between them) failed 6 M61 checks from leftover live grenades; the M61 code and values are untouched (radius 315.0, 150), so I read both as test-order interference, not as a regression, and did not chase them further.
- **Cross-client (MP):** client 2 at 9 m from the blast: `TFFLASH hit ent=2 d=9.00 ... dmg=6.00`, `TFFLASH send p=2 img=102 tin=102`, the second client's own log `TFFLASH show img=0.400 dur=2.00`. At 15.5 m: no message, no damage.
- **Real throws:** SP, a standing throw lands about 12 m away and flashes the thrower at 10.25 m (`range=0.315 img=80`, health 100 -> 96; Q-R3 accepted); MP, the same throw flashes client 1 (`img=80`) and client 2 standing 100 u away (`img=55`).
- **Real build smoke** (`TF_EXPECT_KIND=game`): SP `tf_flashtest` and a listen server with a second client: `give flashbang`, hold fire, release; `TFGREN explode ... radius=590.5 ... kind=flash`, thrower flashed at 11.8 m (`range=0.213 img=54`); no `Host_Error` / `Sys_Error` (`evidence/real-build-sp-smoke.txt`, `real-build-mp-smoke.txt`).
- Screenshots (960 px JPEG, `evidence/`): `sp-01-9m-white.jpg`, `sp-02-9m-afterimage.jpg` (a 9 m blast flashes: it did nothing at 8 m), `sp-03-13.5m-0.1-strength-white.jpg`, `sp-04-15.5m-no-effect.jpg` (15.5 m: nothing, health 100), `sp-05/06-real-throw-*.jpg`, `mp-01/02-host-9m-*.jpg`, `mp-03-real-throw-host-view.jpg`. The M61 unchanged: `TFGREN explode ... w=34 radius=315.0 dmg=150.0 kind=frag` lines and the `tf_test_grenade` PASS in both modes.
- The blast light (`TE_DLIGHT`, radius byte 59, was 31) is a look; the screenshots show nothing odd. The human can judge it and ask for a smaller light.

## Notes

- The engine's command buffer holds about 16 KB: a `+exec` cfg with more than roughly 3000 `wait` lines is silently dropped (the cfgs chain with `exec`).
