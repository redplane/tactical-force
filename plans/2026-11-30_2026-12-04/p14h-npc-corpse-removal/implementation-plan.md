
## 8. Result (implemented 2026-12-01)

Fork: branch `tf/p14h-npc-corpse-removal` from `tf-base-79`, one code commit, fork PR #81 (merge commit), tag **tf-base-80** (merge commit `0a1be57`, the hl gitlink).
All builds and runs in the worktree `D:\big-projects\hl-p14h` with its own `dist\x64`; `D:\big-projects\hl\dist\x64` was not touched; each run stopped only the PID it started (`.tools/run1.sh`, `.tools/mp.sh`, the second client from PowerShell `Start-Process -PassThru`).

Deviations from the plan, both small:
- The corpse state is a plain integer (`m_iTfCorpse`: 0 alive or gibbed, 1 dead and waiting, 2 decided) plus `FIELD_TIME` values, instead of 0 / -1 markers inside the times: the engine shifts every `FIELD_TIME` on a load, which would turn a 0 or -1 into a wrong time. `CorpseArmed()` keeps its meaning.
- A gibbed NPC is detected before `BaseClass::Killed` (`ShouldGibMonster`), so no corpse state is set for it.

Builds: `build-game.bat x64 test` and `build-game.bat x64` clean (0 errors); `build-engine.bat x64` done for the worktree.
Self-tests (`evidence/run-test-selftests.log`): `tf_npc_selftest` 243 passed, 0 failed (235 before, +8 checks of `TestNpcCorpse`); nav 143, weapons 760, accuracy 300, scope 127, trigger 380, crosshair 197, player anim 126: all 0 failed.

Logged runs (test build, `de_dust2_cz`, `tf_npc_killall` kills with the death animation; no `Host_Error` in any log):

| # | Check | Result |
|---|---|---|
| 1 | default 15 s (`run-test-def.log`, `run-test-shot.log`, `shot-*.jpg`) | `TFNPC corpse armed ... in=15.0` about 2 s after the kill (end of the animation), `TFNPC corpse removed ... after=15.0` 15 s later; the screenshots show the corpse lying, then gone |
| 2 | `tf_npc_corpse_time 0` (`run-test-t0.log`) | no `armed` line; `tf_npc_info` after 60 s still lists 2 NPCs |
| 3 | `tf_npc_corpse_time 3` (`run-test-t3.log`) | `armed in=3.0`, `removed after=3.0`, info 0 NPCs |
| 4 | save / load (`run-test-save2.log`) | kill, the animation ended about 2.5 s later, saved 10 s after the kill (about 7.5 s into the count), loaded: removed 8 s after the load (not 15, not at once); `after=15.0` keeps its start time |
| 5 | failsafe | not run in game: no way to force a stuck death schedule in the test build; the pure rule `CorpseFailsafeDue` is covered by the self-test and the `MonsterThink` path is a plain call of the same `ArmCorpseTimer` |
| 6 | gibbing kill | skipped: `tf_npc_killall` and the NPCs' weapons deal bullet damage that never gibs |
| 7 | listen server + second client (`run-test-mp.log`) | `players : 2 active (4 max)` before and after the removal; both corpses `armed` then `removed after=15.0`; server and client alive, no error. The second client's own screen was not captured |
| 8 | real build (`run-game-sp.log`) | `tf_npc_corpse_time` is "15" in the real game, 3 NPCs run for about 100 s, no error. No NPC could be killed (`tf_npc_killall` is test-build only), so the real-build removal line was not seen; it is the same code as the test build |

Dropped weapon: the weaponbox is a separate entity and `CorpseThink` removes only the NPC (the logs show `TFDROP ... stays`); the box is tossed away from the corpse, so the screenshots do not show it, and it was not checked separately.

Files: fork `game_shared/npc/tf_npc_corpse.h` (new), `server/npc/npc_base.{h,cpp}`, `server/npc/tf_npc_spawner.{h,cpp}`, `client/tf_npc_selftest.cpp`, `TACTICAL_FORCE.md`; hl: gitlink, this plan, `evidence/` (configs, logs, three JPEGs). No FGD, back-weapon or ground-row change (no weapon).
