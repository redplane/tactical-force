# P15cn.3: Moved-player message: evidence

Test build (`scripts\build-game.bat x64 test`, `TF_EXPECT_KIND=test`), `scripts\run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` = a scratch folder, own worktree and own dist (`.claude/worktrees/p15cn1`),
multiplayer listen server (`+maxplayers 8`) with a second human client (instance `c2`) and bots from `tf_bot_quota 2` where a run says so (`tf_dev_bot_pause 1`, `tf_weather off`: no Weather stage).
The match is ended with `tf_test_mapvote on_connect` (or `start`); both humans vote through the real client path (`tf_dev_mapvote_script`). After the level change the server drives itself with
`tf_test_teamvote at <seconds> ...` (`client <slot> screenshot`, `status`, `check`, `notified <slot> <0|1>`). Screenshots are 1200x675 JPEG copies of the 1600x900 PNGs in `evidence/`; the log lines of every
run are in `evidence/log-*.txt` (only the `TFVOTE` / `TFTEAMVOTE` / `TFCHAT note` / `TFTEAM` / `TFROUND late-join` lines).

## Final wording shown

- Centre text and chat line (identical): **`Teams were uneven: you were moved to Special Force`** (Rebel: `... moved to Rebel`; Ghost match, the Rebel side: **`Teams were uneven: you were moved to Ghosts (Rebel)`**).
- Centre text: channel 2, centred horizontally, y = 30 % of the screen height, colour 255 180 60 (the engine draws it a pale amber), fade in 0.2 s, hold 5 s, fade out 0.5 s, the engine's small HUD message font.
  Chat: a grey-green server note at the bottom left (to him only, 12 s like every chat line).
- Position, colour and wording are constants (`tf_team_vote::MovedText`, `kNotifySeconds`, `kMovedTextChannel` and the `hudtextparms_t` in `NotifyMoved`) the human can change after looking at the screenshots below.

## Self-tests
| Command | Result |
|---|---|
| `tf_team_vote_selftest` | **61 passed, 0 failed** (47 before; 14 new: `TestShouldNotify` 8, `TestMovedText` 6), multiplayer (`log-N7-selftests-mp.txt`) and single-player (`log-N6-singleplayer.txt`) |
| `tf_map_vote_selftest` | **169 passed, 0 failed** (unchanged), multiplayer and single-player |
| `tf_test_teamvote notified <slot> <0|1>` | `ok` in every run below |

## Runs
| Run | What | Result in the log | Screenshot |
|---|---|---|---|
| N1 Team Deathmatch, **a real move** | no bots, both humans vote Rebel, the host picks last | `decide humans=2 bots=0 moved=1`; new map `apply player=1 team=sf why=moved`, then **one** `TFCHAT note audience=one to=1 slots=1 text="Teams were uneven: you were moved to Special Force"` and one `TFTEAMVOTE notify player=1 ...`; the second human (`why=voted`) has no notify; `notified 1 1 ok times=1`, `notified 2 0 ok times=0`; the host then dies (`client 1 kill`) and respawns: still `times=1` at 26 s | host at 4 s: `N1_..._centre_text_and_chat_t4` (text under the score bar, no overlap with the minimap, scores, kill/notice text at top right, ammo or clock); at 6 s fading: `..._text_fading_t6`; at 7 s centre text gone, chat line kept: `..._text_gone_chat_kept_t7`; the second human (kept vote) at the same time: `N1_..._second_human_sees_nothing_t6` |
| N2 **Ghost wording** | `tf_bot_join_team sf`, 2 bots, host votes Special Force, second human Rebel | `decide force=sf rebels=2 sf=2 moved=1`; host `team=rebel why=moved`, text `... moved to Ghosts (Rebel)`; the second human (`voted`), both bots: `notified ... 0` ok | `N2_ghost_moved_host_centre_text_Ghosts_Rebel`, `N2_ghost_voter_kept_second_human_sees_nothing` |
| N5 moved human **dies first** (TDM) | `tf_dev_kill 1` at 0.0 to 0.4 s of the new map: he dies at 0.1 s, before the text | no `notify` while he is dead (about 7 s of respawn countdown, `Respawning in N` on screen); `TFTEAMVOTE notify` only after the respawn, 0.5 s later; `times=1` | dead, no text: `N5_..._dead_first_no_text`; respawned, centre text and chat line: `N5_..._after_respawn_text_and_chat` |
| N3a **late joiner into a running round** (Default, `de_dust2_cz`) | the moved human (slot 2) leaves cleanly, `plan_fake` (`1:rebel:voted 2:sf:moved`), `changelevel` to the same map; he reconnects 12 s later (no bots: his slot is free) | `TFROUND late-join player=2 into=15.2 spawn=1`, `apply player=2 ... why=moved`, `TFTEAM spawn player=2`, then `notify` (0.5 s alive); the host (`voted`) never; `notified 2 1 ok`, `notified 1 0 ok` | the chat line at his first spawn: `N3_late_joiner_chat_line_on_first_spawn` (his centre text was already over when the first screenshot was taken) |
| N3b the same, he joins 45 s into the round | | the stock round logic voids the round for a joiner (`TFROUND void why=joiner into=46.8`), he spawns at once, `notify` after 0.5 s alive, the next round respawn (`TFTEAM spawn player=2` again) sends nothing: `notified 2 1 ok times=1` | |
| N4 **Free For All** and **Zombie** win | host + second human + 2 bots vote the game play | `TFVOTE stage=team skipped why=no-teams mode=free-for-all` / `mode=zombie`; no plan; `notified 1..4 0 ok`; zero `notify` lines | |
| N6 **single-player** | `plan_fake` then `map de_dust2_cz` with `maxplayers 1` | `TFTEAMVOTE plan dropped why=singleplayer`, `status: active=0`, `notified 1 0 ok`, no notify, no centre text, no chat note; the self-tests pass | |

Not run as a live case (no way to start it with the test tools): none of the acceptance cases is missing. A moved voter who does not come back is covered by P15cn.2 run K5a (his entry is never applied, so `NotifyMoved` skips it: `!e.applied`).

## Notes found while testing
- The notify arrives about 0.5 s after the spawn and the centre text holds 5 s; a screenshot at 4 s shows it, at 6 s it fades, at 7 s it is gone (N1). The chat line stays for the 12 s of every chat line.
- A late joiner who is not in the round at all (a non-voter, a stranger in a vacated slot) has no entry and gets nothing (P15cn.2 K5b, K8).
- The engine draws the centre text with its own small, pale HUD font; it is readable on a bright sky and a dark corridor, and sits under the SF / clock / REB bar and above the weapon, so it covers no HUD element. A bigger or boxed text would need a client HUD element (not in the design).
- The one-shot `at` steps of `tf_test_teamvote` are counted from the start of the next level; a late client's screenshots therefore come from his own console loop (N3).

## Real build
`scripts\build-game.bat x64` (kind `game`): see "Real build" below, filled in after the smoke run.

## After merging master (tag `tf-base-410`)
The fork branch was merged with master (P15co.2, P15co.3, P15co.5 chat, escort fix; no conflict) before the PR; the test build was rebuilt, `tf_team_vote_selftest` (61) and `tf_map_vote_selftest` (169) pass again, and run N1
(Team Deathmatch, host moved, second human kept) was repeated with the same result (`log-N1-tdm.txt` and `log-N7-selftests-mp.txt` are the post-merge logs; the screenshots are from the first N1 run). P15co.4 (the join, leave and loadout notes)
is not in master yet; the line uses the P15co.1 note path `tf_chat_server::Note( Audience::One( slot ), text )`, which P15co.4 builds on.

## Wording approval

Approved by the human on 2026-12-28 ("Approve wording") from the screenshots C1, K2 and N1: the Team-stage title "Vote: your team", the context line, the tile sub-lines ("Placed on the smaller team"; Ghost "Invisible, hunted" / "Hunts the ghosts"), the "Your team: <label>" line and the moved-player message "Teams were uneven: you were moved to <label>" (engine centre text, y 0.30, colour 255 180 60, 5 s, plus one chat note). They are final.
