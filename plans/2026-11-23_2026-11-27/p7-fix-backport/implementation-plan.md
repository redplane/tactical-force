# P7 implementation plan and evidence: backport hlsdk-portable fixes into the PrimeXT fork

Source design: `../primext-fix-backport.md` section 5. Human approvals (2026-11-28): the plan gate is
waived; Q9 = port P0, P1, P2 except corpse angles (row 36) and HL25 movement (row 37); Q12 = sampled
coverage is enough; Q10 = prepare upstream branches only, no upstream PRs.

## Plan (as executed)
- Work in a clone `.tools/p7-fork` (git-ignored), branch `tf/backport-hlsdk-fixes` from `tf-base-1` (d4ec613).
- One commit per fix, order P0 -> P1 -> P2, trailers `Backport-of: FWGS/hlsdk-portable@<sha>` / `Original-fix:` and `Priority:`.
- Every row re-verified against the code before patching.
- Test hook: `tf_test_usermsg` server command compiled only with `TF_DEV_TESTS`.
- DB diagram: no change. Environment variables: none (the build-time define `TF_DEV_TESTS` is optional and dev only).
- Existing tests touched: none (no harness).
- Build: x64 only (x86 deferred), as in the P2 evidence.

## Row results (rows of the design, section 2)
Ported (33 commits, 34 rows): 1-8, 9-21, 22, 23, 25-35.
- Row 1: only the unbounded `Q_strcat` in MOTD was missing; the `Draw` signed-index part (`dd6995ec`) was already present (byte pointer).
- Row 4 also fixes the signed `charWidths[*pText]` index in the width pre-pass.
- Row 5 (`Original-fix`): also bounds the wrap-time `Q_strcat` calls in saytext.
- Row 16: `pGibName` skip when unknown material (no precache of garbage); client `traceNormal` init added.
- Rows 31 and 33 share one commit (both in `player.cpp`).
- Row 34: `AngleBetweenVectors` has no caller in the tree.
Skipped:
- Row 24 (`c2bd17f9`): not applicable. The upstream reorder matters only because of vehicle killer resolution; PrimeXT has no `func_vehicle`/`m_pDriver`.
- Rows 36, 37: excluded by the human (Q9).
- Sampling limits (about 240 unchecked commits) unchanged (Q12).

## Evidence (this folder: `evidence/`)
| Test | Result |
|---|---|
| T1 x64 build (RelWithDebInfo, VS vcpkg, x64-windows-static) | OK, `evidence/T1-x64-build.log`; no new warnings in touched files (4 warnings total, all pre-existing: `BIT` redefinition, `gl_backend.cpp`). |
| T2 malformed messages, `tf_test_usermsg`, listen server `de_crossfire`, host is client 1 | BEFORE (tf-base-1 + test cmd): `motd` crashed the client (segfault, exit 139), `saytext` crashed (139), `hudmsg` crashed (client died right after the send, exit 127). `textmsg` and `weaponlist` did NOT crash (silent memory corruption; no visible fault). AFTER (all fixes): all five survive, process runs on to `status`. See `evidence/T2-usermsg-before-after.txt`. |
| T3 `%s%s%s%s%n` typed on client 2 | Client 2 (second instance, `-port 27016`) stays alive, the server answers `Unknown command:` with `%` replaced (printed as `.s.s.s.s.n`), nothing crashes (`evidence/T-mp-client2.txt`). |
| T4 listen server + second client (x64, both with the fix DLLs) | Client 2 connected (2 active players on `status`), chat line delivered ("Player1 (1): hello from client two"), `kill` handled (frags -1 on the scoreboard), `+showscores/-showscores` accepted, all five `tf_test_usermsg` sent to client 2 while both stayed connected, no `Host_Error`. |
| T5 single player `c1a0`, save then load | Completed, no errors (`evidence/T-sp-c1a0-save-load.txt`). Release DLLs (without `TF_DEV_TESTS`). |

Not done (be honest):
- x86 build and run (deferred by the human).
- Dedicated server run, `func_friction`/`trigger_hurt` negative-heal/Gauss PAS/satchel/flashlight-on-disconnect repros, and the `tf_fixtest` map items (no map; the P5 pipeline is not done). Those fixes are verified by build and code review only.
- Before-fix repro of `weaponlist` and `textmsg` did not visibly fault, so those two P0 fixes are proven only by code reading plus the after-run.
- Dedicated MP host `status` after `kill` and disconnect/reconnect, save/restore of beams, `c1a0 -> c1a1` level change: not run.
- No automated coverage figure (no harness).

## Upstream candidate branches (pushed to `redplane/PrimeXT`, no upstream PRs opened)
- `upstream-candidate/client-message-hardening` (7 commits)
- `upstream-candidate/server-null-and-bounds` (15)
- `upstream-candidate/mp-gamerules-and-disconnect` (6)
- `upstream-candidate/save-restore-and-misc` (5)
The `SayTextPrint` `Q_max` bug also exists in FWGS/hlsdk-portable `cl_dll/saytext.cpp` (report there, Q10).
