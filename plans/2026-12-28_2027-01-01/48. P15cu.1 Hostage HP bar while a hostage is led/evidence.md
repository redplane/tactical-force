# P15cu.1 Hostage HP bar while a hostage is led - evidence

Test build (`TF_EXPECT_KIND=test`), `TF_LOADOUT_DIR` in the worktree `.tools`, `run.bat` 1600x900, `TF_NO_MOUSE=1` (no mouse capture, no focus steal), own dist in the worktree `D:\big-projects\hl-p15cu1`.
Maps cs_office and cs_italy (hostage rounds), Default and Ghost (`+tf_mode ghost`), 12 slots with bots. Files are in `evidence/`.

**Receivers.** The human host is the one real client. Like the P15cq.7 radar stage, it is switched Rebel / Special Force / no team (`tf_test_hostage hpbar-team`) and the last `TFHostHP` list the server sent to it is read back; the rule lists of all three teams are also read in the very frame of each event. There is no second game instance (deviation from the design's "second human client", same checks).

## Self-tests
`tf_hostage_selftest: 569 passed, 0 failed` (includes the 5 new `TestHostageHp*` groups) and `tf_nametags_selftest: 119 passed, 0 failed` on cs_office (Default and Ghost) and cs_italy: `log-office-default.txt`, `log-italy-default.txt`, `log-office-ghost.txt`.

## The `hpbar` stage (15 rows x Rebel / Special Force / no-team receiver, plus the bots)
`TFHOSTAGETEST multiplayer hpbar: ok 0 of 60 reads wrong` on cs_office Default, cs_italy Default and cs_office Ghost (45 `hpbar-step` reads + 15 `hpbar-frame` same-frame reads + the bots read). Rows: rebel-lead, health-40, health-below-1, sf-takeover, sf-stopped, sf-recall, lost, going-home, held, rebel-lead-2, rebel-stopped, escaping-alone, zone-run-ended, rebel-lead-3, killed.

| AC | Result | Where |
|---|---|---|
| AC1 Rebel-led | Rebel client's list holds the hostage, Special Force client's list is empty, no-team receiver's holds it; `TFHOSTHP send client=1 team=rebel n=1 list=265:100 change=set` | `log-office-default.txt`; screenshots `default-office-ac1-*` (bar for the Rebel, none for Special Force) |
| AC2 Special Force-led | row sf-takeover / sf-recall: Special Force client gets it, Rebel client does not | `log-*.txt`; `default-office-ac5-sf-takeover-sf-client-bar.jpg` |
| AC3 health | row health-40: list says 40 (screenshot shows the partly filled bar); row health-below-1 (0.4 HP): list says 1 %; value change is `change=values`, at most every 0.1 s | `default-office-ac3-health-40-percent.jpg` |
| AC4 not led | stopped by the leader's second Use (`control=led-sf following=0`), Lost, Going home, Held, Escaping alone, zone run ended, killed: out of every list, in the frame of the event (`hpbar-frame` lines); the 60 reads cover all of them | `default-office-ac4-sf-stopped-no-bar.jpg` |
| AC5 take-over | sf-takeover: in the same frame the rule lists are (Rebel 0, Special Force 1, no team 1); the Rebel client's next send is `n=0`, Special Force's `n=1`. Hand-over (task 45 merged): `strict-handover brave near` with the host on Special Force: one send at the start, the hand-over `from=2 to=4`, and **no further send** (the bar never drops) | `log-office-handover.txt`; `default-office-ac5-*` |
| AC6 who | a no-team receiver sees every led hostage (`default-office-ac6-rebel-leads-spectator-bar.jpg`); a Special Force receiver (what a dead Special Force spectator keeps: `m_tfTeam`) never gets a Rebel-led one | `log-*.txt` |
| AC7 anti-wallhack | a hostage behind a wall is not in the client's packet at all (`TFHOSTHP draw drawn=0 not-in-packet=1`: the server's culling holds it back, so the bar cannot be drawn and no position leaks); HUD off (`hud_draw 0`): no bar; the draw path is the name tags' `HudAllows` / `Classify` (scope, flash white-out, 52 m, trace) shared and pinned by `tf_nametags_selftest`; the message has health only (no trait, no leader, no position) | `default-office-ac7-behind-wall-not-sent.jpg`, `default-office-ac7-hud-off-no-bar.jpg` |
| AC8 Ghost on cs_ | `TFGHOST match=on`; stage 0 of 60 wrong; the Rebel client shows the bar of the Rebel-led hostage, the Special Force client only the Special Force-led one | `log-office-ghost.txt`, `ghost-office-*.jpg` |
| AC9 logs and tests | server `TFHOSTHP send ...` per send, client `TFHOSTHP client ...` and `TFHOSTHP draw ...`; stage and self-tests above | all |

Not shown by a screenshot (covered by the shared pure rule and its self-test): sniper scope and flashbang white-out (`tf_name_tags::HudAllows`), the 60 m rule (`Classify` > 2048 u -> TooFar).
Bots: `bots: 0 TFHostHP messages sent to bots`.

## Existing hostage stages (regression, cs_office, test build of the final merged source = tf-base-460)
Pass: `radar` (0 of 17 rows wrong), `call-neutral`, `stop`, `lock`, `rebel-use`, `takeover`, `leader-dead`, `doorway`, `cull`, `real-shot`, `strict-takeover`, `strict-handover` (coward near, coward far, neutral late, brave far); `tf_hostage_selftest` 569 passed 0 failed; `tf_nametags_selftest` 119 passed 0 failed.
Known failures seen: `call-brave` (crosshair missed: `hit=func_wall`, the known cs_office crosshair flake).
**Not on the known list: `control` fails with `checks=0x1f8f (need 0x1FFF)`** (bits 4, 5, 6 missing: the Special Force take-over of a Rebel-led coward at 2.1 m is a `yield`, the call range for a coward is 2 m). It fails the same way with this task's server hook (`tf_hostage_hp_server::Frame`) compiled out (A/B build, `.tools/engine-office-reg6-off.log`), so it is not caused by this task; the stage is deterministic on cs_office (the placement helper puts the caller 2.1 m away). Reported, not fixed.

## Real build
`scriptsuild-game.bat x64` (real game) clean; `smoke-map.bat cs_office 60`: `logcheck: engine log OK (0 warnings)`; a 150 s listen-server run with 11 bots on cs_office (`+maxplayers 12`, bots lead hostages): quiet `engine.log`, no `Host_Error` / `Sys_Error` / crash, `logcheck --quiet` OK.
