# P2 implementation plan: fork PrimeXT, replace the game submodule (x64 first)

Source: `../primext-investigation.md` section 7 P2/P3 and section 8 (decisions of 2026-11-28),
`../primext-fix-backport.md` section 5 (P7), `../p1-primext-spike/results.md` (findings F1 to F3b).
The product-owner has not formalised this task; this plan doubles as its description and design.

STATUS: PLAN ONLY. No fork, push, PR, commit or file change has been made. Fork creation and the
submodule swap wait for approval.

## 0. Decisions that shape the plan

| Topic | Decision |
|---|---|
| Pin | **`64fe05d5`** (PrimeXT master, 2026-10-16). It is the commit P1 built and ran; `ls-remote` shows upstream master has not moved today. Taking a newer master would invalidate the P1 evidence. Bumps follow the engine/PrimeXT pairing rule (risk R2). |
| x86 | Deferred (Q4). Fork still gets the F2 guard. No x86 verification in P2. |
| Fork layout | `redplane/PrimeXT`, default branch `master` (same as upstream), remote `upstream` = `SNMetamorph/PrimeXT`. Our work on branch `tf/build-fixes` (merged to fork `master` by the human). The `hl` gitlink pins the merged commit. |
| F1 fix | **Vendor the vcpkg port in the fork**, not an env var: `vcpkg-overlay/ports/physx/` (portfile with the 3 refreshed SHA512 values, plus the original `fix-compiler-flag.patch`, `remove-werror.patch`, `vcpkg.json`), and a new `vcpkg-configuration.json` next to `vcpkg.json` with `{ "overlay-ports": ["./vcpkg-overlay/ports"] }`. vcpkg manifest mode picks it up with no env var and works from a fresh clone. Better still (more robust than refreshing hashes): the portfile downloads the three patches from GitHub URLs whose bytes changed; vendor the three `.patch` files in the port dir and apply them as local `PATCHES` instead of `vcpkg_download_distfile`. That removes the network/hash dependency completely. Plan uses the vendored-patch variant. PhysX port licence is BSD-3 (port files MIT, vcpkg); keep the vcpkg MIT header. |
| F2 fix | Guard `/dynamicdeopt` with `CMAKE_SIZEOF_VOID_P EQUAL 8` in `client/CMakeLists.txt` and `server/CMakeLists.txt` (the P1 patch, `evidence/x86-dynamicdeopt-guard.patch`). Keep it a separate tiny commit so it can go upstream as a PR (Q10). |
| F3 fix | `install` fails on x86 Release because no `.pdb` exists. Cheap: wrap the `install(FILES $<TARGET_PDB_FILE:...>)` lines in `if(MSVC AND NOT CMAKE_BUILD_TYPE STREQUAL "Release")` or use `OPTIONAL`. Included only if it takes under 30 min; x64 does not need it, x86 is deferred. Marked optional, separate commit. |
| Vcpkg source | Keep upstream's `external/vcpkg` and `external/tracy` submodules unchanged (credential-free upstream URLs). Do not use the VS-bundled vcpkg: set `VCPKG_ROOT` to `game\primext\external\vcpkg` in P3 (P1 used the VS one by accident; P3 decides after the test below). |
| hlsdk-portable | **Not deleted by me** (Q2). I report the reference check (section 5). |

## 1. Changes

### 1.1 In the fork `redplane/PrimeXT` (GitHub actions, after approval)

1. `gh repo fork SNMetamorph/PrimeXT --clone=false --default-branch-only` under `redplane` (fork of a
   public repo; needs `gh` logged in as `redplane`, which it is). The fork keeps GitHub's fork
   relationship. No secrets touched (keyring auth).
2. Clone to `.tools\primext-fork\` (git-ignored), `--recursive`, add `upstream`
   (`https://github.com/SNMetamorph/PrimeXT.git`, no credentials), `git checkout -b tf/build-fixes 64fe05d5`.
3. Commits on the branch (each small, `Co-Authored-By` trailer per the session attribution rule):
   - `build: vendor physx vcpkg port with local patches (F1)`: add `vcpkg-overlay/ports/physx/*`,
     `vcpkg-configuration.json`.
   - `build: do not pass /dynamicdeopt on 32-bit targets (F2)`: two CMake files.
   - `build: tolerate missing pdb on install (F3)` (optional).
   - `docs: record fork provenance` (`TACTICAL_FORCE.md`: upstream commit, what the fork changes,
     licence note pointing to the P4 licence texts). Small, not in the README body.
4. Push `tf/build-fixes`, open PR in the **fork** (`redplane/PrimeXT`, base `master`) so the diff is
   reviewable; human merges. (Alternative: push straight to fork `master` if the human prefers; fork
   history is ours.) Note the project rule "one PR per task": the fork PR is the PR for the fork part
   of P2; the `hl` PR is the second part (see 3).
5. After the fork PR is merged, tag the merged commit `tf-base-1` (pinned for `hl` and for P7).

### 1.2 In `hl` (after the fork exists and its PR is merged)

Branch `features/p2-primext-fork` from `main` (no unmerged dependency branches exist; `main` is the
default). Files:

| File | Change |
|---|---|
| `.gitmodules` | Replace the `game/hlsdk-portable` section by `[submodule "game/primext"]`, `path = game/primext`, `url = https://github.com/redplane/PrimeXT.git`. Credential-free. Keep engine section. |
| `game/primext` | New gitlink = merged fork commit (tag `tf-base-1`). |
| `game/hlsdk-portable` | Removed from the index with `git rm` (gitlink) and the `.git/modules/game/hlsdk-portable` metadata cleaned (`git submodule deinit -f`, delete the module dir in `.git/modules`; local-only). This only drops the **reference**; the GitHub repo `redplane/hlsdk-portable` is untouched. |
| `content/tactical-force/gameinfo.txt` | Only the stale comment line 3 ("built from game/hlsdk-portable") is changed to say `game/primext`; the real PrimeXT keys are P4. |
| `scripts/build-game.bat` | **Not rewritten here** (P3). It would break (path `game\hlsdk-portable` no longer exists). To avoid a broken main, P2 changes only the one `cd` path and header comment? No: leaving it half-edited is worse. Decision: P2 leaves it as is and the PR states "build-game.bat is broken until P3 (stacked)". See section 3 for stacking so main never carries the broken state. |

Nested submodules: `git submodule update --init --recursive game/primext` pulls
`external/vcpkg` (microsoft/vcpkg, large, about 300 MB working tree plus history) and
`external/tracy`. Mitigation noted for P3/README: `--depth 1` shallow submodules are not enough for
vcpkg baseline resolution (vcpkg needs git history for `builtin-baseline`); keep full history for
`external/vcpkg` or use `VCPKG_ROOT` to a shared checkout. Measured in the test below.

### 1.3 Not changed

`engine/xash3d-fwgs`, `scripts/build-engine.bat`, `scripts/run.bat` (P4), `CLAUDE.md` and the
agent files (P6, human-approved text only), the DB diagram (none exists), env vars (P3).

## 2. Branch and PR strategy

- Two repos, two PRs, both ready for review (not draft), never merged by me:
  1. **Fork PR**: `redplane/PrimeXT` `tf/build-fixes` -> `master`.
  2. **hl PR**: `redplane/tactical-force` `features/p2-primext-fork` -> `main`, titled
     "P2. Fork PrimeXT and replace the game submodule". It depends on the fork PR being merged first
     (the gitlink must point at a commit that exists on the fork `master`), so I will not open it
     until then. Interim check: the gitlink commit is reachable from fork `master`
     (`git -C game/primext merge-base --is-ancestor <sha> origin/master`).
- **Stacking with P3:** P3 (build script rewrite) touches `scripts/build-game.bat`, which P2 breaks.
  Plan: the hl branch `features/p3-build-scripts` is branched off `features/p2-primext-fork` and its
  PR targets the P2 branch (diff shows only P3). The human merges P2 and then P3 together
  (P3 PR retargets to `main` after P2 merges). Main therefore never sits with the broken script if
  both are merged in order in one sitting. If the human prefers, P2 and P3 can be one PR; flagged as
  a decision below.
- The PR description lists: summary, tests run, the fork commit SHAs, licence note, and the
  reference-check result. A link to this task folder.
- Commits in `hl`: one for `.gitmodules`+gitlinks, one for the gameinfo comment.

## 3. Test cases and evidence (no automated harness exists; these are manual, scripted, logged)

All on Windows x64 only (x86 deferred). Evidence under `plans\...\p2-primext-fork\evidence\`.

| ID | Test | Pass |
|---|---|---|
| T1 | **Fork integrity:** `git diff 64fe05d5..tf/build-fixes --stat` touches only `vcpkg-overlay\`, `vcpkg-configuration.json`, the two CMakeLists, `TACTICAL_FORCE.md` (and the F3 line). `git merge-base` with `upstream/master` is `64fe05d5`. | exact file list as planned |
| T2 | **Clean recursive clone of the fork** into a new empty dir under `.tools\p2-clone-fork\`: `git clone --recursive https://github.com/redplane/PrimeXT`. | `external\vcpkg` and `external\tracy` populated, no credentials in `.git/config` |
| T3 | **Clean recursive clone of `hl`** after the swap (branch `features/p2-primext-fork`): `git clone --recursive --branch features/p2-primext-fork https://github.com/redplane/tactical-force.git .tools\p2-clone-hl`. | `game\primext` at the pinned SHA with nested `external\vcpkg`/`tracy`; `engine\xash3d-fwgs` still resolves; no `game\hlsdk-portable` directory; `git submodule status --recursive` has no `-` or `+` prefixes |
| T4 | **`.gitmodules` credential check:** `git config -f .gitmodules --get-regexp url` and a grep for `@` or `token`. | only `https://github.com/...` URLs without userinfo |
| T5 | **x64 build from the clean `hl` clone** (cold vcpkg cache, `VCPKG_OVERLAY_PORTS` **unset**, no env var tricks): from vcvars64 `cmake -G Ninja -S game\primext -B build\x64 -DCMAKE_BUILD_TYPE=RelWithDebInfo -DVCPKG_TARGET_TRIPLET=x64-windows-static -DGAMEDIR=primext -DBUILD_GAME_LAUNCHER=OFF -DENABLE_PHYSX=ON -DBUILD_UTILS=OFF -DCMAKE_INSTALL_PREFIX=<scratch>\dist\x64` then `--target install`. Also run once with `VCPKG_ROOT` = the submodule vcpkg to decide which vcpkg P3 should use. | PhysX builds from the vendored port (no "unexpected hash"), `client_amd64.dll` + `server_amd64.dll` installed, PE `8664` |
| T6 | **F1 negative control:** the same configure on a checkout of upstream `64fe05d5` still fails with the hash error (proves the fix, not luck). | fails as in P1 |
| T7 | **F2 check (compile-only, x86):** configure x86 RelWithDebInfo and link `client`; no `LNK1246`. Install/runtime of x86 is out of scope (Q4). | link succeeds (or F3 optional commit handles install) |
| T8 | **Smoke run x64** with the pinned engine from `dist\x64` and the fresh DLLs: `xash3d.exe -rodir D:\Games -game primext -dev 2 -log -windowed +map de_crossfire +exec <wait-loop cfg>`: renderer v37 active, `*Physic Initialized!`, no `Host_Error`, responds for 60 s, then listen server plus a second client joins (`status` 2 players) as in P1 M2/M3. | same results as P1 x64 |
| T9 | **Repo hygiene:** `git status --porcelain` in `hl` shows only the intended files; `git diff main --stat` lists `.gitmodules`, `game/hlsdk-portable` (deleted), `game/primext` (new), `gameinfo.txt`. | matches |
| T10 | **Reference check for hlsdk-portable (Q2)** (section 5), result recorded in the PR. | no remaining reference except history/plan documents |

Existing tests touched: none (no harness).

## 4. What P3 still has to rewrite (`scripts\build-game.bat`) and related

The current script targets hlsdk-portable and must change, per section 7 P3 plus P1 findings:

1. `cd /d "%ROOT%\game\hlsdk-portable"` -> `game\primext`; build dir `build\%ARCH%` under `%ROOT%\build\<arch>` (out of the submodule, so the submodule worktree stays clean).
2. Generator args: `-DCMAKE_BUILD_TYPE=RelWithDebInfo` (x64; x86 deferred and blocked by F2/F3 until the fork fix is verified), `-DVCPKG_TARGET_TRIPLET=%ARCH%-windows-static`, `-DENABLE_PHYSX=ON`, `-DBUILD_UTILS=OFF`, `-DBUILD_GAME_LAUNCHER=OFF`, `-DGAMEDIR=tactical-force`. Drop `-D64BIT=ON`.
3. vcpkg: `VCPKG_ROOT` choice (submodule vs VS-bundled; T5 decides), `VCPKG_DEFAULT_BINARY_CACHE` default `%ROOT%\.tools\vcpkg-cache`. **No `VCPKG_OVERLAY_PORTS`** needed, because the fork carries it.
4. Install prefix `dist\<arch>`; the DLLs land in `<GAMEDIR>\bin`; then copy `game\primext\game_dir\*` (shaders, `gfx`, `scripts`, `delta.lst`, fonts, **not** the WADs pending Q3 permission) and then `content\tactical-force\*` over it. Exit codes 1 to 5 kept.
5. Update the header comment and arg parsing (`x64` default; `x86` prints "deferred").
6. `scripts\build-tools.bat` (new) for `BUILD_UTILS=ON` x64 into `devkit`.
7. `scripts\run.bat` and `gameinfo.txt` PrimeXT keys are **P4**, not P3.
8. Document a clone command in the README: `git clone --recursive` (add a "Clone and submodules" section; README does not exist yet. Decide with the human whether to create it in P3).

## 5. hlsdk-portable reference check (done now, read-only; to be re-run at PR time)

Searched `d:\big-projects\hl` (excluding `.git`, `.tools`, `dist`, the `engine` and `game` trees) for `hlsdk`:

| Where | Result |
|---|---|
| `.gitmodules` | section `game/hlsdk-portable` (removed by P2) |
| `scripts\build-game.bat` | header comment and `cd` path (rewritten by P3) |
| `content\tactical-force\gameinfo.txt` line 3 | comment (updated by P2) |
| `.claude\agents\*.md`, `CLAUDE.md`, `.claude\agents\README.md` | **no reference** (wiring still says "TBD"; P6 fills it with PrimeXT) |
| CI (`.github`, `.gitlab-ci.yml`) | none exist |
| `plans\...\primext-*.md`, stack-investigation | historical mentions only (documents); not code |
| Local memory file `hl-scope-hlsdk-only.md` (outside the repo) | says "all dev in hlsdk-portable"; **stale after P2**, the main session should update it |
| Other GitHub repos under `redplane` | `redplane/tactical-force` (this repo; its `main` and `chore/add-submodules` branches still carry the old submodule line until P2 merges) and the fork `redplane/hlsdk-portable` (fork of `FWGS/hlsdk-portable`, last push 2026-11-21, no custom commits). No other repo in the first 50 listed references it by name (repo names only; contents of other repos not scanned). |

Conclusion: after P2 and P3 merge, and the stale memory note is updated, nothing live references
it. I will re-run the check (including `git grep hlsdk` on the PR branch and the remote branches of
`redplane/tactical-force`) before the PR and report. **Deletion: not done by me.**
Note: the branch `chore/add-submodules` on the remote also contains the old `.gitmodules`; the human
should decide whether to delete that branch.

## 6. Risks and open points (decisions wanted)

1. **Fork creation and push** need approval (planned: `gh repo fork`, push `tf/build-fixes`, fork PR).
2. **Vendored PhysX port vs fresh hashes:** I plan to vendor the three patches as files, which adds
   about 6 KB of third-party patch text to the fork (from NVIDIA's PhysX PR 569, BSD-3). OK?
3. **Merge order / one PR or two for P2+P3** (section 2). Default: separate PRs, P3 stacked on P2.
4. **Fork default branch protection and `master` name** follow upstream; any push straight to fork
   `master` is the human's call.
5. **Nested vcpkg submodule size/clone time** (T3 measures it); `--depth` limits noted.
6. **`game_dir` WADs** (`zhlt.wad`, `develops.wad`) stay in the fork as upstream has them; the
   fork is public, so the permission question (Q3, ask upstream) applies to redistribution of our
   shipped build, and the fork inherits upstream's state. Flagged, not blocking.
7. **Licence:** no LICENSE file exists upstream. The fork adds none in P2; texts come in P4.
8. **Time:** about half a day (fork and commits 1.5 h, clones and cold build 1.5 h, smoke and write-up 1 h).
9. **Not in P2:** P7 backports (branch `tf/backport-hlsdk-fixes` from `tf-base-1`), x86 hang
   investigation, spectator mode.
