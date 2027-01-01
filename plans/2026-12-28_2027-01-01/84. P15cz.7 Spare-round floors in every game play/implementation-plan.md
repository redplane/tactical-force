# 84. P15cz.7 Spare-round floors in every game play - implementation plan

Status: the human pre-approved this plan on 2027-01-01 ("Do it, i care about the final result") and confirmed the design's list of existing-test
changes (`TestZombieSpareRounds` -> `TestSpareRoundFloors`, `tf_test_zombie ammo` values, the `tf_test_loadout` stage values). Implemented without a
further stop. Design: `architecture-design.md` (read as is).

## Branches
- Fork `redplane/PrimeXT`: `tf/p15cz7-spare-floors-everywhere` from `tf-base-485` (latest tag at the start; the next free tag is taken at merge time).
- hl: `features/p15cz7-spare-floors-everywhere` from `main` (after #550); the PR bumps the `game/primext` gitlink and adds this task folder.
- Worktree `d:\big-projects\hl-p15cz1` with its own dist; never the human's `dist\x64`.

## Changes (fork)
- `game_shared/weapons/tf_magazines.{h,cpp}`: `Context` and the `kZombie*` constants removed; `kRifleAmmoSpareFloor` 90, `k9mmSpareFloor` 120,
  `k12GaugeSpareFloor` 56; `SpareFloor( ammo )`, `TypeSpareAfter( fromGunsSoFar, classname )` floor in every game play.
- `game_shared/weapons/tf_ammo_packs.{h,cpp}`: `GunRowSpareInfo`, `GunRowSpare`, `GunRowSpareText` (the loadout screen row).
- `server/tf_magazines_server.cpp`: no `ZombieContext()`; `TFMAG floor` line; `OnGunRemoved` per D7.4.
- `menu/tf_loadout_menu.cpp`: the Primary / Secondary row uses `GunRowSpare` + `GunRowSpareText`.
- `server/tf_gungame_server.cpp`: the test-build `carry` stage also checks the floored Gun game roll (M4A1 90, FAMAS 90, Glock 120, M3 56, Scout 90).
- `TACTICAL_FORCE.md`: the P15cw.2 section becomes "Spare-round floors in every game play (P15cz.7)".
- No new weapon, so no FGD / catalogue / ground / back-weapon row; no new environment variable; no database.

## Tests
- Client `tf_loadout_selftest`: `TestSpareRoundFloors` (replaces `TestZombieSpareRounds`), `TestGunRowSpare` (new); the P15cu.7 / P15cu.8 `GunRowText` checks unchanged.
- Server `tf_test_loadout <n> floors` (new, cases a-n of the design; SKIP for the bot case in single-player).
- Changed expectations (the design's list, confirmed): `tf_test_zombie ammo`, `tf_test_loadout` stages `packs-spawn`, `packs-nogun`, `packs-old-wire`,
  `packs-apply`, `full`, `serbu`, `ninemm-shared`, `beretta`, `round-report`, `change`, `mags-spawn`, `mags-shared`, `mags-limit`, `mags-pickup`.
- Existing tests touched: only those listed above; nothing else.

## Evidence (test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, `TF_NO_MOUSE=1`, `run.bat` 1600x900; short runs)
Self-test; Default (de_) with bots: `floors` and the changed stages; TDM spawn; Gun game `carry`; Zombie `tf_test_zombie ammo`; single-player `floors`;
loadout screen screenshots; one real-build smoke run (`scripts\smoke-map.bat`).

## Implementation notes (2027-01-01)

Deviations (none changes a rule or an approved value):
- The Gun game `carry` stage (task 77's `tf_test_gungame carry`) got extra checks (M4A1 90, FAMAS 90, Glock 120, M3 56, Scout 90, human and bot); its existing checks were untouched and pass.
- The loadout row cut is raised from 40 to 50 characters (design D7.7). The longest row, the Serbu with the shared mark, still shows "Serbu Super-Shorty - 56 spare rounds (s..." in the row box (pixel-limited, the Serbu row was already cut today); "M3 - 56 spare rounds (shared)", "Glock 18 - 120 spare rounds", "M4A1 - 90 spare rounds + 60 rounds", "MP5 - 3 spare magazines" show whole.
- The bot case of the `floors` stage checks "not limited, no carry limit" (the bot's reserve is the type's own carry, unchanged).

Results (test build, own dist, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, 1600x900): `tf_loadout_selftest` 470 passed, 0 failed; `tf_test_loadout 1 floors` 14 PASS in Default MP, TDM, Zombie and single-player (bot case SKIP in SP);
the changed stages pass in MP and SP; `tf_test_zombie ammo` PASS in a Zombie match and outside one (same floored numbers); Gun game `carry` 12/0; real build smoke clean. Logs in `evidence/`.
