# P15ai: implementation plan

Design: `architecture-design.md` (this folder). **Status: READY** (2026-12-07). The human answered Q-S1 (the M3's start runs to its end,
the pull is remembered, then the end plays with no shell; the XM1014 keeps today's cut), Q-S2 (keep OQ-M10: the pull that ends a reload
never becomes a shot) and Q-S3 (keep today's rule: an insert in progress finishes and counts), and approved the 13 existing-test edits of
design section 7.2. Start with step 1.

**Route to the product owner first:** the `description.txt` edge case "interrupted before the first insert finishes: no shell was loaded"
contradicts Q-S3; ask the product owner to apply the wording in the design's status block. Implement the Q-S3 answer.

Rules for every run: `scripts\run.bat x64 ...` with `TF_NO_MOUSE=1` (no mouse capture, no focus steal), the 1600x900 default window,
`developer 2`, in a worktree with its own `dist\x64` (never the user's dist, never kill the user's game). Evidence uses the test build
(`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`); the real build (`scripts\build-game.bat x64`) gets a smoke run. The skins folder
`D:\big-projects\tactical-force\skins` is read-only (only `build_m3\v_m3.mdl` is read). No model, sound or large screenshot is committed.

## Steps

1. **Fork branch** `tf/p15ai-m3-shotgun-named-anims` from `tf-base-161`.
2. **Pure layer:** `tf_weapon_anim` shotgun set (design section 4), `tf_shotgun_reload::Rules` + `Step( in, t, rules )` (default = today);
   self-tests `TestShotgunRoles`, `TestShotgunResolve`, `TestShotgunStepRules`. Build the test game; the existing `TestShotgunReload`
   assertions must still pass with the default rules before going on.
3. **Registry and base:** `shotgunAnims` column, "at most one set" check, `UsesNamedAnims` / `UsesShotgunAnims`, shotgun cache / pick /
   length, `FallbackShotgunAnimLength`, `OnHolsterStart` call in `StartHolster`, the `TFWANIM set` mask and `TFWANIM shotgunset` log.
4. **M3:** `m3.h` / `m3.cpp` per D1 and D4-D10 (code `m-3`, `M3_V_MODEL`, named draw / shoot / idle / holster, latched flag in `iuser3`
   bit 1, `ReloadTiming()` from the model, `m3::kReloadRules`, `OnHolsterStart`, logs); `server/weapons/weapon_m3.cpp` Precache.
5. **Existing tests (7.2)**, exactly the listed edits, nothing else; then `TestShotgunModelsComplete`, `TestM3NamedSim` and the
   `TestM3Data` additions.
6. **Test stages:** `tf_test_weaponanim` setups `m3-usp`, `m3-usp-empty`, `m3-usp-5`, `m3-noreserve`, `m3-full`, and the report's
   shotgun label, `fromEmpty=` and `phase=` (test build only).
7. **hl content and scripts:** `sprites/weapon_m3.txt` paths, `scripts/import-dev-assets.bat` (M3 destinations, `call :skin m-3 m3`
   after the MP7 line, header text), `scripts/run.bat:33`. Run the import into the worktree dist; check the M3 rows land under `m-3`, the
   skin line copies `v_m-3.mdl` and SKIPs `p_` (the download's p_ stays at `p_m-3.mdl`), the count line still reads 255.
8. **Self-tests** (test build, SP map): every `*_selftest` 0 failed; record the counts. `TestShotgunModelsComplete` passes on the human's
   model; `TestMigratedModelsComplete` and `TestNonMigratedUnchanged` unchanged and passing.
9. **Evidence SP** (`+map de_dust2_cz`) and **MP** (listen server `+maxplayers 4`, second client, a SyPB bot), each case in both:
   reload from empty; top-up from 5; from empty with a pull during insert 2 (end_reload_empty, no shot, the next press fires); a pull during
   `start_reload_empty` (start runs to its end, end_reload_empty, a dry click); reserve runs out (0 + 2); full tube and no reserve (nothing
   starts); switch to the USP mid-reload and back (holster role by the current count, no resume); drop mid-reload and pick up; death
   mid-reload. Keep log excerpts (`TFWANIM`, `TFRELOAD`, `TFWANIMTEST`) showing the same role order for `side=server` and `side=client`.
10. **Screenshots** (judged by eye against a side-by-side reference; small or cropped in `evidence/`, the rest in the git-ignored scratch):
    back weapon (right side and behind-right, standing), ground (standing view and close side view), first-person shell ejection after a
    shot, the view tilt during start / insert / end. Re-tune `weapon_m3.json` with `tf_dev_backweapon_* m-3` / `tf_dev_groundweapon_* m-3`
    only if the shots show a need.
11. **XM1014 check:** draw, fire, reload, interrupt during start (still cut short: today's rule): unchanged logs.
12. **Real build smoke**, SP and listen server with a second client: draw, fire, reload from empty and top-up; `tf_test_weaponanim` and
    `tf_weapon_anim_selftest` unknown commands; no `Host_Error`.
13. **PRs:** fork PR into `master` (merge commit), tag `tf-base-162`; hl PR `features/p15ai-m3-shotgun-named-anims` with the gitlink bump,
    content and script changes, the plan and evidence; it lists `content/tactical-force/data/weapons/weapon_m3.json` (changed or "kept,
    screenshots attached"). Merge once the tests pass.

## Developer review additions (2026-12-07)

- **hl PR also carries the uncommitted wiring change:** `CLAUDE.md` and `.claude/agents/{product-owner,architect,developer}.md` (the
  "Shotgun animation set" rule, human-approved). Only those files plus the P15ai folder and `features.md`; the P15ag folder and
  `stash@{0}` are never touched or popped.
- **Second description.txt contradiction (line 67):** "interrupted after one or more inserts plays end_reload_empty, **then the shot**"
  conflicts with Q-S2 (the pull that ends a reload never becomes a shot; the next press fires). Sent to the product owner together with
  the line 98 edge case. Implementation follows Q-S2 / Q-S3. Line 20 ("interrupted by the trigger still ends with ...") is consistent.
- **Worktree:** hl worktree `D:\big-projects\hl-p15ai` on `features/p15ai-m3-shotgun-named-anims` (from `main` a896c6a), the fork
  submodule branched inside it; its own `dist\x64` (agents-separate-dist). Step 7's import runs there with `TF_SKINS_DIR` pointing at
  the read-only skins folder.
- **Test additions beyond the design:** (a) `TestShotgunStepRules` also pins that `Rules{true}` leaves Insert / After outputs equal to the
  default rules; (b) `TestM3NamedSim` checks `fromEmpty` stays latched when the clip changes mid-reload (the end role never re-reads the
  clip); (c) a check that `OnHolsterStart` is not called on the non-gun (grenade) holster path.
- **Real-build check:** confirm by grep that nothing from `m3_test`/`tf_test_weaponanim` setups or `TF_DEV_TESTS` code leaks into the
  real build (compiles clean without the macro).
- **Human-input items:** none blocking. Informational: I-2 (p_ has no `idle_empty`), I-3 (no pump in `shoot`), and the shell-timing risk
  below are for the human to see in the evidence.

## Files

As in design section 8. No FGD change. No new environment variable.

## Risks

- **Stale install folder:** an older dist keeps `models\weapons\m3\`; nothing loads it. Evidence checks the loaded paths (`TFWANIM set`
  `model=read`, precache log), not the folder listing.
- **Shell timing:** `M3_SHELL_DELAY` 0.45 s was tuned to the old shoot animation; the new shoot is 0.5556 s. Not in scope (AC 15 only
  asks for the ejection point); note in the evidence if the shell looks early, for the human to decide.

## Result (developer, 2026-12-07)

- Fork PR redplane/PrimeXT#163 (branch `tf/p15ai-m3-shotgun-named-anims`, commit aab172ae). **Not merged, not tagged `tf-base-162`**: two existing-test edits were needed that are not on the approved list of 13 (`tf_trigger_selftest.cpp` TestLastShotInstalledModels skips `shotgunAnims` rows; `tf_weapons_selftest.cpp` TestWeightPenalty row `"m3"` -> `"m-3"`). The gitlink here points at that commit until the human confirms; after the merge the tag `tf-base-162` and a gitlink re-bump follow.
- Test build SP: every `*_selftest` 0 failed (`evidence/selftests-sp.txt`); the M3 reload cases A-H in SP (`evidence/sp-m3-reload.txt`) and on a listen server with a second client (`mp-host.txt`, `mp-client2.txt`: same role order server / client). Real build smoke SP and listen server: no Host_Error, test commands unknown.
- Import into the worktree dist: `skin m-3: v_m-3.mdl copied`, `SKIP skin m-3: p_m3.mdl` (the download's p_ stays at `p_m-3.mdl`); file count line `226 of 255` (the same sources, e.g. the AWP download, are missing on this machine as before).
- Not done: SyPB bot run (no bot-add path found in the repo; the server code is the same for bots), live XM1014 run (covered by `TestShotgunStepRules` default-rules checks), a clean close-up of the dropped M3 on the floor (only `evidence/ground-m3-lower-right.jpg`); `weapon_m3.json` is unchanged because the p_ model file is byte-identical (pinned hash).
- For the human: shell ejection delay `M3_SHELL_DELAY` 0.45 s vs the new 0.5556 s shoot (not judged); `give m3` is now `give m-3`.
