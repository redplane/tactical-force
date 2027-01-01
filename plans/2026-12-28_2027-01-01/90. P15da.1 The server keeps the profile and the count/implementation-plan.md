# Implementation plan - 90. P15da.1 The server keeps the profile and the count

Status: APPROVED by the human 2027-01-01 ("I care about the final result, go ahead"), relayed by the coordinator, with all five points of
"Disagreements / gaps" accepted (check once in the handler; Same beats Gun game, pinned by a test; note the ordering for task 91; keep the 64-entry
cap; the TFLoadSet traffic is fine). Implemented in the git worktree `hl-p15da1` next to the main checkout.

Changes found while implementing (all inside the approved scope):
- Tag: `tf-base-494` was taken meanwhile by P15cx.11; this task is based on `tf-base-494` and tags **`tf-base-496`** (`tf-base-495` was taken by the P15cx.5 docs PR while this one was open).
- The pure enum `Malformed` of the request is named `BadRequest` (it clashed with `tf_loadout_choice::Malformed` in the client self-test); `Refusal::Malformed` is unchanged.
- A "Same" profile changes nothing at all (AC3: "his loadout is unchanged"); the design's "the selected wire becomes his loadout" is applied only to Registered and Changed.
- A registered player's `_tfl` is not re-read at a spawn (source `spawn` is ignored when locked, even for an in-set wire): the server already holds the wire of his selected loadout, and a stale in-set value of another tab must not override a profile change kept for the next spawn. Tabs still follow the `userinfo` and `apply` paths (AC8).
- `tf_loadout_server::ApplyCommand( pl, wire, number )` (new) holds the lock check of `tf_loadout_apply` so the test stages can call it (`ClientCommand` calls it); `Apply()` itself is unchanged.
- Test files: `server/tf_loadout_lock_test.{h,cpp}` (stages), `client/tf_loadout_lock_selftest.inc` (client self-tests, included by `tf_loadout_selftest.cpp`); test hooks `TestModeForbids`, `TestSetFirstSpawn`, `TestAttachFake`, `TestDetachFake`, `TestEntryInfo`. The Gun game stage uses `TestModeForbids` (a real Gun game map would make the loadout verdict ModeForbids for every other check).
- The menu target also compiles `tf_loadout_lock.cpp` now (task 91 needs the same set tag and texts there).

Source: `description.txt` (AC1-AC20), `architecture-design.md`, `loadout-profile-change-p15da/goal.md` (L1-L17, C1-C6).
Code base checked: PrimeXT `tf-base-493` (latest tag). Tag, branch and PR names below are plans.

## Branch / PR plan

1. Fork `redplane/PrimeXT`: branch `tf/p15da1-profile-lock` from `tf-base-493`, in a separate `hl` worktree with its own dist (never the human's
   checkout or `dist\x64`). PR into the fork's `master`, merge, tag `tf-base-494`.
2. `hl`: branch `features/p15da1-profile-lock` from `main`: bump the `game/primext` gitlink to `tf-base-494`, add this plan and `evidence.md`.
   PR into `main` (ready for review, not merged by me unless the human says so; the memory rule allows self-merge after tests pass).
3. Task 91 (client and screen) depends on this one; it will branch from `tf-base-494`.
4. No DB, no env variables, no README table change. `tf_version.h` untouched. FGD untouched (no weapon added). No engine change.

## Changes (all paths under `game/primext/`)

### New
- `game_shared/tf_loadout_lock.h` / `.cpp`: pure rule, no engine calls (`kChangesPerMap = 2`, `kRequestVersion`, `ProfileSet`, `SameSet`,
  `IndexInSet`, `SetTag`, `ParseRequest`, `Decide` with the order Malformed -> first registration (free) -> Same -> ModeForbids -> Invalid ->
  NoChangesLeft -> Changed, `Entry`, `ChangesLeft`, `IdentityKey`, `Table` (Reset / Attach / Detach / At / Count / Serial), `RefusalText`,
  `EventName`, `RefusalName`). Exactly the contract of the architect's design.
- `server/tf_loadout_lock_server.h` / `.cpp`: engine wiring (`LevelStart`, `OnConnect`, `OnDisconnect`, `EntryFor` lazy attach, `Locked`,
  `Allows`, `NoteInSetWire`, `Receive`, `SendState`, `OnSpawn`, `Think`); `TFLoadSet` x3 + `TFLoadProf` only to a connection that sent
  `tf_loadout_profile` this map; every log line of AC19 in both builds, never a profile name.
- `server/tf_loadout_lock_test.cpp` (whole file `#ifdef TF_DEV_TESTS`): the `profile-*` stages, `TestSuspend`, `TestReconnect`, `TestIdentity`,
  `TestLines`, and cvar `tf_dev_loadout_profile_lock` (default 1).

### Changed
- `server/tf_loadout_server.{h,cpp}`: `OnUserInfo` asks `Allows` (sources `userinfo`, `spawn`); new internal `SetFromProfile`; `PlayerSpawn` calls
  `EntryFor` before the re-read and `OnSpawn` at the end; `ClientCommand` gets `tf_loadout_profile` -> `Receive`, `tf_loadout_apply` -> `Allows`
  first then `Apply` then `NoteInSetWire`, `tf_loadout_status` also `SendState`; `ThinkStatus` calls `Think`.
- `server/client.cpp`: `OnConnect` (after the two connect checks), `OnDisconnect`, `LevelStart` in `ServerActivate` next to `tf_chat_server::LevelStart`.
- `server/user_messages.cpp` + header: `gmsgTFLoadProf` (6 bytes), `gmsgTFLoadSet` (-1).
- `game_shared/tf_chat_notes.{h,cpp}`: new outcomes `ProfileNextSpawn`, `ProfileRefused` (appended), `LoadoutFacts` gets `changesLeft`,
  `refusal`; Same text "Same profile: nothing changed".
- `server/tf_chat_server.{h,cpp}`: `ProfileNotes` overload (MP only; SP gets the centre print only).
- `server/tf_loadout_test.cpp`: one dispatcher branch `RunProfileStage` and usage text only.
- `client/tf_loadout_selftest.cpp`: new cases only.
- CMake lists: `game_shared/tf_loadout_lock.cpp` into the server (`server/CMakeLists.txt`), client (`client/CMakeLists.txt`) and menu targets
  (root `CMakeLists.txt` near line 186); the two server files into `server/CMakeLists.txt` (test file only under the test build).
- Docs in the task folder: `implementation-plan.md`, `evidence.md`. (`TACTICAL_FORCE.md`, CLAUDE.md, agent blocks belong to task 92.)

## Test cases

### Client self-test (`tf_loadout_selftest`, pure functions; every branch of `tf_loadout_lock`)
- `TestProfileRequestParse`: good; argc 5 / 7 (Args); version 0 / 2 (Version); 80-char wire (TooLong); selected 0 / 4 (Selected); empty wires ok;
  null argv entry no crash; exactly 79 chars ok.
- `TestProfileDecideOrder`: malformed beats all; first registration free with entry count at 0 left, in Gun game, with invalid wires, never counts;
  same set with a different selected tab -> Same (even in Gun game? no: Same is before ModeForbids per the rule, pinned); Gun game before Invalid;
  Invalid before NoChangesLeft; 0 left -> NoChangesLeft; 2 then 1 left -> Changed + counts; `lockOff` -> Changed, counts false, also with 0 left.
- `TestProfileSetCompare`: `SameSet` ignores the selected tab; renamed copy same; one wire differing differs; `IndexInSet` exact, `""`, null.
- `TestProfileSetTag`: stable, never 0, differs on one changed wire, differs when two wires swap.
- `TestProfileIdentity`: port stripping (`1.2.3.4:27005`, `loopback`, null); Table attach / detach / re-attach keeps set and count; two connected
  slots with one key get two entries; listen host (`ID_LOOPBACK|loopback`) apart from a LAN instance on 127.0.0.1; Reset clears and bumps serial;
  cap drops the oldest unowned entry, never an owned one; `ChangesLeft` clamps at 0.
- `TestProfileNoteTexts`: ProfileNextSpawn (N=2,1,0; in-use variant), ProfileRefused (each reason, Invalid with loadout number), Same; no text
  contains a name.
- Existing client tests touched: none.

### Server stages (`tf_test_loadout <client#> profile-*`; each prints `TFLOADOUTTEST <stage>: ok|FAIL <why>`)
`profile-register`, `-change`, `-same`, `-limit`, `-invalid`, `-malformed`, `-lock-userinfo` (through the real `ClientUserInfoChanged`),
`-lock-apply`, `-now`, `-next-spawn` (dead, far, weapon used, before first spawn), `-reconnect` (1 left counts; 0 left keeps the registered
profile, AC13), `-clash`, `-mapchange`, `-gungame`, `-legacy`, `-bot`, `-rounds` (bomb defuse round restart keeps the count), `-notes`
(MP him / teammate / enemy; SP centre print only). SP run: register, change, limit, now, next-spawn, mapchange (level transition),
lock-userinfo (plus notes SP). MP run: all. The test-build exemption (`OnUserInfo( "test" )` suspends the lock) keeps every existing stage unchanged.
- Existing tests touched: none (dispatcher and usage text gain a branch; no assertion changes).

## Evidence (short, per "go faster"; test build, `TF_EXPECT_KIND=test`, scratch `TF_LOADOUT_DIR`, run.bat 1600x900, no mouse capture)
1. Client self-test output with the new cases.
2. One MP listen run (`+maxplayers 4`, one bot): all stages; grep logs for `FAIL`, `Host_Error`, a profile name.
3. One SP run: the SP stage list, including a level transition.
4. Spot run of existing stages `change`, `twice`, `budget-over-kick`, `packs-apply`.
5. One real-build smoke (`scripts\smoke-map.bat`), plus a check that the real build logs the `TFLOADOUT profile` lines.

## Disagreements / gaps found in the design (for the human and the architect)

1. **Double lock check in `tf_loadout_apply`.** `Apply()` itself calls `OnUserInfo( pl, wire, "apply" )`, so with the design's `Allows` also inside
   `OnUserInfo`, the apply path would be checked twice, and a locked out-of-set wire would continue through `Apply` (cooldown, "same" branch,
   status) instead of returning. Plan: `OnUserInfo` asks `Allows` only for sources `userinfo` and `spawn`; the apply check lives only in the command
   handler (as the design's "Changed" table says); `Apply()` stays untouched.
2. **Order rule vs. AC20 text.** AC20 lists "Same" before Gun game, and the design's `Decide` does too, so a "same" profile sent during Gun game is
   answered Same (nothing counted), not ModeForbids; AC6 says "a different profile" is refused, consistent. I will pin this in the test. Confirm.
3. **Ordering race at a Change.** The client will set its `_tfl` setting after `tf_loadout_profile` (task 91). If the userinfo arrives first it
   is ignored and logged once as a lock, harmless noise in the log. Task 91 should send the command first; I will note it in the PR.
4. **Table cap 64 and the oldest unowned drop** is new behaviour not in a description AC; kept as a defensive bound, tested. Say if unwanted.
5. **`TFLoadProf` flags bit 1 "registered set exists" vs. `TFLoadSet` sends**: the design sends three `TFLoadSet` before every `TFLoadProf` (about
   250 bytes each time); fine, but a spawn-time resend for every human every round is the only traffic cost. Acceptable; no change proposed.
6. `TestSuspend` makes the lock off until his next `Receive`: evidence stages of other tasks that rely on the lock being on must call `Receive`
   again. Noted, not a problem for this task.

No blocker. Ready to implement on approval.
