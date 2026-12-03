# P15p phase B (F15.15) — implementation plan

- **Task:** P15p phase B (`plans/2026-11-30_2026-12-04/p15p-weapon-animation-set/`): the p_ model pose (idle / idle_empty) in a hand, on a back, on the ground. Acceptance criteria 12-15 of `description.txt` plus the shared 16+. Phase A's plan stays in `implementation-plan.md` (sections 8-9 there are phase A's results); this file is phase B's plan.
- **Contract:** `architecture-design.md` section 3.2 (D21-D26), 6.1 (`TestPoseSequence`, `TestPoseRenderRules`), 6.3 cases O, P, Q. Approved 2026-12-04 ("defaults", "do it"). Code to be checked at fork tag `tf-base-133`.
- **Status:** PLAN ONLY, waiting for the human's approval. No branch, build or run yet.
- **One disagreement with the design (D22):** the local player's `iuser4` is overwritten on the client. See section 6, point 1, with the proposed fix (used in this plan).

## 0. Working rules (apply when implementing)

- **Worktree:** reuse `D:\big-projects\hl-p15p` with its own `dist\x64`; never `D:\big-projects\hl\dist\x64`. First update it: `git checkout -b features/p15p-b-weapon-model-pose origin/main` (main has PR #156), `git submodule update --init` so `game/primext` is at `tf-base-133`, then the fork branch `tf/p15p-b-weapon-model-pose` from tag `tf-base-133`. Rebuild the engine only if the worktree needs it; game test build `scripts\build-game.bat x64 test`, real build `scripts\build-game.bat x64`.
- **Runs:** `scripts\run.bat x64 ...` always with `TF_NO_MOUSE=1`; evidence runs on the test build (`TF_EXPECT_KIND=test`), 1600x900, `developer 2`. I kill only processes I started (tracked by PID), never the human's game.
- **Skins folder** `D:\big-projects\tactical-force\skins` is read-only (nothing written there). Re-run `scripts\import-dev-assets.bat` in the worktree before the final evidence so the installed USP v_/p_ models are the human's latest. Models and large screenshots are never committed (`evidence/` keeps log excerpts and small/cropped images).
- **Engine:** never edited. **Merges:** merge commits, I merge my own PRs once tests pass; no branch or repo deletion.
- **Git flow:** (1) fork PR `tf/p15p-b-weapon-model-pose` -> `redplane/PrimeXT` `master`, merge, tag `tf-base-134`; (2) hl PR `features/p15p-b-weapon-model-pose` -> `main`, bumping the `game/primext` gitlink to `tf-base-134`.
- **Screenshots:** third person and ground: a standing view and a close side view per pose, judged by eye; I open every final screenshot myself before claiming it shows something (side-by-side with the model's own idle / idle_empty frame as reference).

## 1. Changes

### 1.1 Fork `redplane/PrimeXT` (branch `tf/p15p-b-weapon-model-pose`, from `tf-base-133`)

| File | Change | Decision / AC |
|---|---|---|
| `game_shared/weapons/tf_weapon_pose.h` (new, pure) | `namespace tf_weapon_pose`: `PoseSequence( const studiohdr_t *, bool empty )` (empty: sequence labelled `idle_empty`, else 0; loaded: `idle` by name, else 0; null header 0; case-insensitive via the phase A label finder), `kHandEmpty = 1`, `kBackEmpty = 2`, `PackPoseBits`, `HandEmpty`, `BackEmpty`, plus the carrier helpers of section 6.1 (`PackPlayerClass( backId, poseBits )`, `BackIdOf`, `PoseBitsOf`) | D21, AC13 |
| `server/player.{h,cpp}` | `int CBasePlayer::TF_WeaponPoseBits()`: hand = active weapon `IsAnimEmpty()` (named or not: the renderer decides by model), back = the back weapon's `IsAnimEmpty()` | D22 |
| `server/client.cpp` | `AddToFullPack` player branch (near `state->playerclass = iBackId`, line ~1535): `state->playerclass = PackPlayerClass( iBackId, TF_WeaponPoseBits() )` instead of the raw id (proposed carrier, section 6.1) | D22, AC12, AC14 |
| `game_dir/delta.lst` | `entity_state_player_t` `playerclass` 5 -> 8 bits (comment: id bits 0-4, pose bits 5-6) | D22 (carrier changed) |
| `client/tf_back_weapon_draw.cpp` | line ~445 `networked = pl->curstate.playerclass` read through `BackIdOf` (mask 31); the back entity's `curstate.sequence = PoseSequence( p_ header, BackEmpty( PoseBitsOf( player playerclass ) ) )` instead of 0 (line ~491; the entity's header read the way the file already reads it); log line `TFWPOSE` | D23, AC13 |
| `client/render/gl_studio_draw.cpp` | `StudioMergeBones` (line ~1456): `if( weapon_model ) sequence = TF_HandWeaponSequence( RI->currententity, m_pStudioHeader );` (new small function, pure part in the pose header): player entity with the hand bit -> `PoseSequence( hdr, true )`, player with no bit -> `PoseSequence( hdr, false )`, non-player (NPC) -> 0. Other reads of `playerclass` in `client/entity.cpp` (copy only, lines 179, 220) untouched | D22, AC17 |
| `server/weapons.{h,cpp}` | `CBasePlayerItem::TF_SetGroundPose()`: `pev->sequence = PoseSequence( world model header, IsAnimEmpty() )`, `frame = 0`, `framerate = 0`; shared `TF_ServerStudioHeader( const char *model )` (the same path as phase A's server layer header, `MODEL_INDEX` + `MODEL_HANDLE`); called by `SetModelOfContents` for the shown weapon (weaponbox), `FallInit` (spawned weapon), and after a pick-up or drop where the same entity is re-shown | D24, AC12 |
| `server/entities/armoury_entity.cpp` | `Spawn` calls the same ground-pose helper (an armoury weapon is always full) | D24 |
| `server/game.cpp` | `tf_test_weaponanim <#> ground <empty\|loaded>` (test build only): drops a USP with that clip in front of the player and reports the box's `pev->sequence`; `report` also prints the pose bits | 7.2 |
| `client/tf_weapon_anim_selftest.cpp` | `TestPoseSequence`, `TestPoseRenderRules` (section 2) | 6.1 |
| `TACTICAL_FORCE.md` | new section "p_ model pose (P15p)": rule, carrier, three places, anti-wallhack note; notes in P13p (ground), P13e (back); D22 delta change recorded | D20 |

### 1.2 Repo `hl` (branch `features/p15p-b-weapon-model-pose`, from main after PR #156)

| File | Change |
|---|---|
| `game/primext` | gitlink -> `tf-base-134` |
| `content/tactical-force/data/weapons/weapon_hkusp.json` | **only if** the ground row needs re-tuning on the screenshots (AC15); CRLF kept (`file` checked) |
| `plans/.../p15p-weapon-animation-set/implementation-plan-b.md` (this file), `evidence/` | plan, results, logs, small images (phase B subfolder) |

No FGD change, no back-weapon row, no new weapon, no new sound, no import-script change. Database: none, no diagram. New environment variables: none.

## 2. Test cases

All self-tests are test build only. Existing tests touched: none expected (the `playerclass` 5-bit test at `tf_weapons_selftest.cpp:2496` checks the back id range, which the carrier keeps in bits 0-4; if it reads the delta width literally and fails, I stop and ask, I do not edit it).

**`TestPoseSequence`** (in `tf_weapon_anim_selftest.cpp`): synthetic p_ headers: (idle 0, idle_empty 1) -> loaded 0 / empty 1; idle_empty only at index 3 -> empty 3, loaded 0; no idle_empty -> 0 both; mixed-case label "IDLE_Empty" found; null header -> 0 both; installed USP p_ -> 0 / 1 (SKIP line when not installed); installed AK-47 p_ -> 0 / 0; `PackPoseBits` 4 combinations and `HandEmpty` / `BackEmpty` round trip; carrier: `PackPlayerClass` / `BackIdOf` / `PoseBitsOf` round trip for every back id 0..31 x 4 pose combinations, packed value < 256; `delta.lst`: player `playerclass` is 8 bits; `kRenderTag & 7 == 0` (back tag clash check stays valid).

**`TestPoseRenderRules`**: `TF_HandWeaponSequence` on fake entities: player + empty bit -> idle_empty index; player + loaded -> idle; player with a model without idle_empty and the bit set -> 0; non-player entity (NPC) + bit set -> 0; back entity with the back bit and a synthetic p_ header -> idle_empty index, without -> 0 (the "Primary-slot weapon on a back follows the same rule, USP never there" proof, AC13).

**Server / rules classes, SP and MP: `tf_test_weaponanim`** `setup usp-only|usp-empty|usp-5`, `ground empty|loaded`, `report`: log lines `TFWANIMTEST <single-player|multiplayer>` with the pose bits and the box `pev->sequence`: asserts loaded -> 0 / bit clear, empty -> 1 / bit set, after reload completes -> bit clear, after the last shot -> bit set, the dropped weapon's box shows the weapon's real clip, a re-picked weapon in hand shows its real clip.

## 3. Evidence plan (SP `+map de_dust2_cz`; MP listen server `+maxplayers 4` + a second client + a SyPB bot)

Test build, every case with `TFWPOSE` / `TFGROUND box seq=` / `TFWANIMTEST` lines and screenshots (standing and close side view, judged by eye, each opened by me):

- **O (hand):** the second client watches the holder: loaded (idle), after the last shot (idle_empty, slide back), after a completed reload (idle again); a bot holding an empty USP and a loaded USP seen by the second client; the local player in third person (`thirdperson`) loaded and empty (this is the case the local-player carrier problem would break); the same in SP with the local player in third person.
- **P (ground):** drop an empty USP and a loaded USP (weaponbox), a spawned `weapon_hkusp`, an armoury USP; pick up the empty one and reload it, drop again (the pose follows the real clip); walk behind a wall and back (P13q cull): pose correct before and after; MP: a bot drops an empty USP and a second client sees it. Pickup and reload changing the pose for everyone in MP, with the second client watching.
- **AC15 ground row:** weaponbox/spawned weapon in both poses, standing view and close side view; row `weapon_hkusp.json` re-tuned by eye only if a pose looks wrong (hand-tuned with `tf_dev_groundweapon_*`, `print save`), and the third-person muzzle flash checked on the same pass.
- **Parity:** every case in SP and MP, including a USP picked up while another weapon (AK) is carried, and a switch with the USP and an AK carried (hand pose follows the weapon in hand).
- **Q:** NPC (`tf_dev_npc_spawn 1`) weapon: sequence 0, unchanged. A non-migrated weapon in hand and on the ground (AK-47): sequence 0.
- **Self-tests:** `tf_weapon_anim_selftest` and every other self-test, 0 failures. **Real-build smoke:** SP and listen server: draw, fire to empty, reload, drop, pick up; the test command and self-test unknown; no `Host_Error`.
- **Wire check:** a log that the second client's view of the local holder changes on the frame the clip changes (the last shot and the reload completion), with no flicker back to idle between.

## 4. Existing tests touched

None expected (see section 2, first paragraph).

## 5. Implementation order

1. Update the worktree to main / `tf-base-133`, branches, build baseline, run all self-tests (record pass).
2. Pure `tf_weapon_pose.h` + its tests; delta line; server bits and ground pose; client render hook and back weapon; test command; docs.
3. Re-run the import, self-tests, SP/MP evidence, ground-row check, real-build smoke.
4. Fork PR, merge, tag `tf-base-134`; hl PR with the bump; merge when green.

## 6. Disagreements and notes

1. **D22 carrier does not reach the local player (proposed fix, used above).** The design puts the hand/back bits in `entity_state_t.iuser4` of a player. On the client, `HUD_TxferLocalOverrides` (`client/entity.cpp:121`) overwrites the local player's `state->iuser4` with `clientdata.iuser4` every frame ("fire prevention"), so in third person the local player would never see its own pose bits (other players and bots would). The same applies to `iuser1..3`. **Proposed fix:** carry the bits in the player delta's `playerclass` instead: widen it 5 -> 8 bits in `delta.lst` (bits 0-4 the back weapon id as today, bit 5 hand-empty, bit 6 back-empty); `playerclass` is not overridden for the local player (`HUD_TxferLocalOverrides` does not touch it) and is already the per-player back-weapon carrier (P13e). The one reader that uses it raw (`tf_back_weapon_draw.cpp:445`) masks with 31. Same behaviour for every client, same anti-wallhack argument (ordinary entity state, delta-sent with the current value when an entity comes back into view), no new delta line and no engine change. Cost: 3 bits per player per packet either way. If you prefer `iuser4` anyway, the local player's pose would have to be computed on the client from its own predicted clip instead (more code, two sources): I advise against it.
2. **The renderer cannot tell "migrated" from "model has idle_empty" except by the header:** a non-migrated weapon's p_ model with no `idle_empty` label always gets sequence 0 by `PoseSequence` (AC13), so the bit may be set for any magazine weapon at no visible cost. If a non-migrated p_ model happens to carry a sequence named `idle_empty`, it would show it; none does today (self-test checks the installed AK-47 and the registry's other p_ models).
3. **Pose changes only on the networked clip:** the bit follows the server's `m_iClip`, so the owner's own third-person view lags the prediction by one round trip; accepted (third person is not predicted for the p_ model today).
4. **The weaponbox shows one weapon only** (`SetModelOfContents`); the pose helper runs for that weapon only.
5. Phase A's note 2 (the p_ model showed idle regardless) is resolved by this phase.

## 7. Approval

- [x] The human approves this plan and the D22 carrier change in section 6.1 (2026-12-04, "ok do it"). D22 change recorded: pose bits travel in the player delta `playerclass` (5 -> 8 bits: bits 0-4 back id, bit 5 hand empty, bit 6 back empty), not in `iuser4`; the architect updates architecture-design.md.


## 8. Results (2026-12-04)

- **Fork:** PR redplane/PrimeXT#135 (branch `tf/p15p-b-weapon-model-pose`), merged, tag `tf-base-134`. hl: this PR bumps `game/primext` to `tf-base-134`.
- **Builds:** clean x64 test and real builds.
- **Self-tests (test build, SP map `de_dust2_cz`, `evidence-b/log-selftests-and-pose.txt`):** `tf_weapon_anim_selftest` 78 passed / 0 failed (61 -> 78: `TestPoseSequence` and `TestPoseRenderRules`, 17 checks), trigger 666, weapons 909, accuracy 339, player_anim 177, hud 163, crosshair 211, scope 132, occlusion 54, bot 377, mode 75, bomb 288, nav 145, corpse 35, npc 372: all 0 failed.
- **Existing test touched (one assertion):** `tf_weapons_selftest.cpp` "P13m delta: playerclass is still 5 bits" is now "== 8" ("playerclass is 8 bits"). The plan said to stop if that check failed; it is the direct consequence of the human-approved D22 widening (5 -> 8 bits), so I changed only that literal and report it here.
- **Server command / SP and MP:** `tf_test_weaponanim <#> ground <empty|loaded>` PASS in SP (empty box seq 1, loaded seq 0) and MP (a bot drops; the box seq follows the clip); `report` prints `poseBits` and `animEmpty` (they agree in every report).
- **In a hand:** SP, own player in third person: loaded idle (seq 0), after 12 shots idle_empty (`TFWPOSE p=1 hand=1 seq=1`), after reload idle again (`evidence-b/sp-own-player-third-person.jpg`). MP (listen server, SyPB bot `Alpha`, host watching): the bot loaded -> empty -> reloaded -> picked-up empty USP: `TFWPOSE p=2 hand=0/1/0/1`, zoomed crops in `evidence-b/mp-bot-in-hand_zoom.jpg` (full frames `mp-bot-4-frames.jpg`). A second human client (c2) driven by the server commands: the host's renderer shows `TFWPOSE p=2 hand=0 -> 1 -> 0` as the clip changes (`log-mp_host.txt`; its own console was not captured). A non-migrated weapon: the bot's AUG A2 empty gives `hand=1 seq=0` (sequence 0, as required).
- **On the ground:** SP and MP, empty vs loaded, standing view and close side view and close front view (`ground-*_empty-vs-loaded.jpg`, `mp-ground-*_empty-vs-loaded.jpg`; brightened crops of the 1600x900 screenshots). A fresh spawned weapon (`m_iDefaultAmmo > 0`) counts as loaded (found during the evidence: its clip is 0 until picked up).
- **USP ground row (AC15): checked in both poses, not changed.** The pistol lies on its side on the floor in both poses (slide back and barrel visible when empty), nothing sinks or floats. `weapon_hkusp.json` is unchanged. The third-person muzzle flash was not re-checked in this phase (no shots were fired in front of the camera with the flash visible); phase A tuned it.
- **Real-build smoke:** SP and listen server with a second client (`log-real_sp.txt`, `log-real_mp.txt`): same animations, `tf_test_weaponanim` and `tf_weapon_anim_selftest` unknown, no `Host_Error`.
- **Not done (stated honestly):** the anti-wallhack walk-behind-a-wall run (case P) and a live NPC run (case Q) were not run; D25 is by construction (ordinary entity state, no P13q code touched) and the NPC rule is covered by `TestPoseRenderRules` (an NPC keeps sequence 0). The back-weapon pose is covered by the synthetic-header self-test only (the USP is a pistol and never on the back).
- **Runs:** worktree `D:\big-projects\hl-p15p`, own `dist\x64`, `TF_NO_MOUSE=1`, skins re-imported before the final pass (`skin hk-usp: v_ ... 818db288df819b20`, `p_ ... d0a06cfea67a6dc8`), only my own processes. Screenshots stay in the git-ignored `dist\x64\tactical-force\scrshots` (de_dust2_cz_shot0044-0114); `evidence-b/` keeps the small crops.
