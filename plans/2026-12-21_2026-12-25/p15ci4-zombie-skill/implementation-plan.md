# P15ci.4: The Classic zombie's skill (sprint 275 u/s): implementation plan

Developer, 2026-12-24. Follows `architecture-design.md` (D4.1 to D4.6). The human approved the whole P15ci design ("I only care about the final result"), so the plan was written and then implemented without a stop for approval.

## Branches and PRs

- Fork `redplane/PrimeXT`: `tf/p15ci4-zombie-skill` from `tf-base-352`; PR into `master`, merge, tag the next free `tf-base-N` (tags fetched again before tagging).
- `hl`: `features/p15ci4-zombie-skill` from `main`: the `game/primext` gitlink bump, `scripts/import-dev-assets.bat` (1 row, total 429), this plan, the evidence.
- Work in the worktree `D:\big-projects\hl-p15cg6` (own `dist`); the user's `dist\x64` is never used.

## Changes (fork, `game/primext/`)

- `game_shared/tf_zombie_class.{h,cpp}`: `SkillState`, `SkillClock`, `SkillResult`, `SkillTry`, `SkillTick`, `SkillReset`, `SkillTimeLeft`, `SkillActiveAt`, `SkillText`, `SkillCueText`; the class row gets `skillSound` (`zombie/classic/skill.wav`).
- `server/tf_zombie_server.{h,cpp}`: a clock per player, `TryUseSkill`, `SkillActive`, `SkillReady`, `OnButtons` (the IN_ALT1 edge latch), the cost (500 HP, never below 1, counts as hurt for the healing), the sprint sound (precached only when installed), the physics key "1s" in `SyncPhysKey`, the 275 factor in `SpeedFactor`, the reset on death / Humanize / zombify / new map, the `TFZombie` skill bytes (state, tenths), a cue message (kind 1), the `TFZOMBIE skill` log lines.
- `server/player.cpp`: one line in `PostThink`, `tf_zombie_server::OnButtons( this )`, before `ItemPostFrame` (a human is untouched: `OnButtons` only acts on a living zombie, the fire-mode code is not changed).
- Client: `tf_zombie_hud.{h,cpp}` (skill state, countdown on the client's clock, `DrawSkillBar`, the refusal cue text and click), `hud_panels_draw.cpp` (one call under the health panel draw).
- Tests (test build): `client/tf_zombie_selftest.cpp` (`TestSkillClock`, `TestSkillText`), `server/tf_zombie_test.cpp` (`tf_test_zombie skill arm|check|low`, `tf_dev_zombie_skill`, `speed` accepts 275 / "1s" while Active). No existing test is weakened.
- **Extra fix (asked by the human):** `tf_test_zombie look` (`TestLook`) skips zombies (counted as `zombies-skipped`) and keeps every check for each human, so it passes before and after the first-zombie selection.
- `TACTICAL_FORCE.md`: section "The Classic zombie's skill".
- hl: `scripts/import-dev-assets.bat`: one plain row, `speed_up_skill.wav` from the CS RED folder as `sound\zombie\classic\skill.wav` (dev install only, never committed).

No weapon is added (no FGD, catalogue, ballistics, back or ground row). No database, no environment variable, `tf_version.h` untouched. The bot use of the skill is P15ci.6.

## Test cases

- `tf_zombie_selftest` (client): Ready -> Started at 501 HP (until +10), a press while Active NotReady, Active -> Cooldown at +10 (until +30), a press in the cooldown NotReady, Cooldown -> Ready at +30, a late tick walks both states with the cooldown counted from the sprint's end, a press after the whole cooldown on a never-ticked clock starts, NoHealth at 500 / 10 / 0 / negative, NotReady before NoHealth, NaN time keeps the state (Ready, Active, Cooldown), Reset from Active / Cooldown / Ready, `SkillKind::None` -> NoSkill, `SkillText` for Active / Cooldown (rounded up) / Ready / negative / no buffer / small buffer, `SkillCueText`, the skill sound path, the `1s` -> 275 factor (existing rows).
- `tf_test_zombie skill arm|check|low` (server): Ready before, Started, 500 HP paid, key "1s" and maxspeed 275 during the 10 s, a second press NotReady, 250 / key "1" / press refused in the cooldown, Ready after 30 s, NoHealth at 500 and 10 HP (nothing paid). `tf_test_zombie speed`: 275 / "1s" while Active. `tf_test_zombie look`: passes after the selection.
- Evidence runs: a listen server with bots, the real T key (`switch_fire_mode`), a speed log, HUD screenshots, a refused press, a human's T, a real-build smoke run, single-player smoke.

## Existing tests touched

None changed. `TestSpeed` (a P15ci.2 server check, test build) is extended to accept the 275 / "1s" state of a running sprint; its 250 / "1" checks stay for every zombie not sprinting. `TestLook` is made robust (above).

## Database / environment

No schema, no new environment variable.

## Design decisions beyond the architect's text (deviations)

- The skill press outside a Live round (countdown, waiting, ended) is `NotReady` and pays nothing ("a press during the round end or before the selection").
- The bar is drawn just above the health panel (not under it): the panel sits at the bottom edge of the screen.
- The not-ready cue is a text on the zombie's screen (1.5 s) plus the stock `common/wpn_denyselect.wav` click, sent as `TFZombie` kind 1 (at most twice a second).
- Client count-down: the server sends the state and the tenths left on a state change (and every 3 s), the client counts down on its own clock.

## Results (2026-12-24)

Fork PR `redplane/PrimeXT#353`, merged, tag `tf-base-353` (merge commit `bd5904a0`). Test build (`TF_EXPECT_KIND=test`), own dist in `D:\big-projects\hl-p15cg6`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, `de_dust2_cz`, `+tf_mode zombie`. Scripts `run_ci4a.sh` to `run_ci4d.sh`, filtered logs and screenshots are in `evidence/`.

- **Self-tests** (`evidence/selftests.txt`): `tf_zombie_selftest` 176 passed 0 failed (142 + 34 new); the other 35 suites 0 failed, the same counts as P15ci.3 (`tf_weapons_selftest` 1305, `tf_bomb_selftest` 325, `tf_bot_selftest` 1300 ...). Run with the host a human (a zombie host makes the existing HUD test "a client that is told nothing shows the stock health" report the zombie's health: run those suites before the host is a zombie, as in P15ci.3).
- **tf_test_zombie look fix** (`run-a-look-speed.txt`): with a zombie in the match, `look` gives `humans=4 ... zombies-skipped=1`, 20 passed 0 failed (before the fix 3 failed).
- **Speed** (`run-b-skill.txt`): the host zombie with the real T key (`switch_fire_mode`), teleported back to a long corridor every 2.5 s: `TFSPEEDLOG` `v=250.0 max=250` before, `v=275.0 max=275` throughout the 10 s (`speedkey value=1s`, `skill ... result=started health=7000` from 7500), `v=250.0 max=250` after (`skill end why=time`, `speedkey value=1`).
- **Bot zombie** (same rules through `TryUseSkill`): `result=started health=2000` from 2500 (it paid), `tf_test_zombie skill check`: Active 275 u/s key 1s at +2.4 s; 250 u/s, key 1, not Ready, a press `not-ready` and nothing paid at +11.4 s and +19.0 s; Ready at +33.8 s. `skill arm` 6 passed, `check` 2 + 3 + 3 + 2 passed.
- **Refusals**: a press at +15 s `result=not-ready health=7000` (the cue "SKILL NOT READY" on screen, `shots/skill-not-ready-cue.jpg`); at 500 HP and at 10 HP `result=no-health`, health unchanged, still Ready ("NOT ENOUGH HEALTH", `shots/skill-no-health-cue.jpg`); a press in the countdown (a dev-made zombie before the selection) `not-ready`.
- **HUD** (`shots/`): `skill-active-bar.jpg` ("SPRINT 8.7", the orange bar draining, health 7000), `skill-cooldown-bar.jpg` ("READY IN 16"), `skill-ready-bar.jpg` ("READY").
- **Human's T** (`run-c-human-t-reset.txt`): a human with an AK-47 pressing T: `TFTRIGGER switch w=ak-47 from=full-auto to=semi`, then back, no `TFZOMBIE skill` line.
- **Reset**: Humanize of a zombie in his sprint: `skill end why=humanize`, made a zombie again he starts at once (cooldown gone); a zombie killed in his sprint: `skill end why=gone`, a press by the dead one is `no-skill`.
- **Real build** (`BUILD_KIND game`): a Zombie match with 5 bots and the host pressing T every 4 s for 110 s: no Host_Error / Sys_Error / crash (`smoke-real-zombie-engine.log`, the quiet log shows no TF lines); single-player `scripts\smoke-map.bat de_dust2_cz 40`: `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`). Single-player never reaches the skill code (`MatchOn()` is false: `OnButtons`, `TryUseSkill`, `SpeedFactor` and the key all return at once).

## Notes

- A zombie's T still reaches the knife's fire-mode code, which logs `TFTRIGGER switch-refused w=knife reason=single-mode` (the knife has one mode): harmless, the skill is decided in `PostThink` before it.
- `build-game.bat` loops on this machine while importing the skins (the import script restarts after its summary, also with the unchanged script): the builds were completed with the import step stubbed out (the dev assets were already installed in `dist`); the script itself is only changed by the one new row.
- The held-key edge (a held T presses once) is the `g_altDown` latch in `OnButtons`; the client sends IN_ALT1 once per press, so a held key could not be driven in an evidence run.
