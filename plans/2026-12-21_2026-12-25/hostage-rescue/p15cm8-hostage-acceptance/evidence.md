# P15cm.8 evidence: hostage rescue acceptance (2026-12-28)

Authority: the human, 2026-12-28 ("Do it, I only care about the final result"); decisions **H52** (bot rescue wins stay rare, no more bot-rescue tuning) and **H53** (the stranding review stays) are new rows in `../proposal.md` section 8.
Own worktree, fork (`game/primext` at `tf-base-413`, `bd62ac6a`) and engine (`bc1b451`) cloned standalone inside it, own `dist\x64`, scratch `TF_LOADOUT_DIR` per instance (`.tools\loadout-<tag>`; a scratch profile `ev` with AK-47, HK USP, knife, M61 for the host: `evidence/loadouts.json`), `TF_NO_MOUSE=1`, no focus steal, `TF_EXPECT_KIND=test` for every run except the real-build ones. The human's `dist\x64` was never touched. **No production code was changed: no defect that belongs to hostage rescue was found, so there is no fork branch, no new tag and no gitlink bump** (tag stays `tf-base-413`). Scripts, configs, filtered logs (`extracts/`) and the screenshots that were looked at (`shots/`, 1280 px JPEG) are in `evidence/`; clips and the ffmpeg build live in the git-ignored `.tools`.

Method note: a listen match ends after `tf_rounds_target` rounds (13 here; the engine clamps other values to 9), so the staged session is cut into three scripts, one match each: **A** (HUD, call, follow, scared pose, yield, voice, coward in a gunfight), **B** (round-end texts and kill feed), **C** (last-hostage penalty, memory, H48). The host is a Special Force member (`tf_dev_team_change 1`, `jointeam 2`) in god / notarget / noclip with the bots paused, the hostage camera (`tf_dev_hostage_cam`) is a view of the hostage; the pink line is the navigation path the test build draws. Stage lines are `TFHOSTAGETEST ... ok|FAIL`.

## 1. Default on cs_office and cs_italy, Ghost on cs_office: staged sessions

| Part | cs_office Default | cs_italy Default | cs_office Ghost |
|---|---|---|---|
| HUD counts, 5:00 clock (`status`) | ok | ok | ok |
| call and follow: brave refuses a failed roll, lock 5 s, then follows (`lock`) | ok | ok | ok |
| coward yields at 10 m, follows at 1.7 m (`call-coward`) | ok | ok | ok |
| scared pose at a gun, knife does not scare (`aim`) | ok `pistol: scared; knife: yielding` | ok | ok |
| yield (SF in sight) and scared (Rebel in sight) with voice (`react`) | ok `yielding, hwavect/overhere1`; `scared, hseenbyt/whyareyou` | ok | **sf yielding ok; rebel: idle (expected: a ghost is never seen, H9; the stage expects a plain Rebel)** |
| voice gap (`voice`) | ok (1 line in 3 s) | ok | ok |
| coward in a gunfight runs to cover, cowers, called again at 1.7 m (`gunfight-coward`) | ok (moved 44 u, hidden) | **FAIL for hostage 0: no waypoint hidden from the fight within 15 m (`flee ... candidates=0`), it cowers where it stands (the designed fallback, `cover ... none`); another hostage of the same map (ent 40) found cover node 380** | ok |
| counts, kill feed, rescue end text (`hud-kill`, `hud-rescue`, `rescue`) | ok | ok | ok |
| last hostage killed by a Rebel / by Special Force / by the world / clock out | ok / ok / ok (draw) / ok | ok x4 | ok x4 |
| last-hostage killer: next round only secondary + knife (`mem-lastkill-host`, `mem-weapons-penalty`), then the full kit (`mem-weapons-full`) | ok: `hostage-penalty ... kept=weapon_hkusp,weapon_knife`, then ak47, hkusp, knife, m61 | ok | ok |
| memory: a remembered SF killer is refused by every hostage (`mem-sfkill`, `mem-call`) | ok 4 of 4 refused | ok 4 of 4 | ok 4 of 4 |
| a refusing hostage backs away (`mem-backaway`) | ok (3.8 m moved, 5.0 m away) | **FAIL: moved 2.5 m, 2.2 m from him** (four refusing hostages in a small yard; the log shows `backaway` lines repeating every 2 s; a stage timing / crowding case, not a missing behaviour) | ok |
| H48 Rebel weapon limit (`banspawn`, `banpickup`) | ok: loadout `ak47, glock18, knife, m61, flashbang` spawns `glock18, knife`; AK-47 refused at pick-up, MP5 taken | ok (same) | ok, the Ghost rule is stricter: holds only the knife, MP5 refused too (P15cf.6) |

Round-end texts seen on screen (cs_office Default session B, `shots/default-cs_office-B-*.jpg`): "All hostages have been rescued", "Player killed the last hostage" (host, a Rebel), "Alpha killed the last hostage" (SF bot, Rebels win), "Every hostage is dead", "The hostages have not been rescued". Logs: `extracts/log-session-<default-cs_office|default-cs_italy|ghost-cs_office>-<A|B|C>.txt`.

Screenshots (every one was looked at):
- `shots/default-cs_office-A-0000.jpg`: Special Force host at the spawn, HUD ALIVE 4 / RESCUED 0 / DEAD 0 above the clock **04:50**, score SF 0 / 13 / REB 0, AK-47 30/180 (the SF kit is not limited).
- `shots/default-cs_office-A-0003.jpg`, `-0009.jpg`: the brave hostage with a raised arm (wave, refusal), and the hostage crouched beside the SF bot that called it at 1.7 m.
- `shots/default-cs_office-A-0013.jpg`: the aimed-at hostage with an arm held out sideways (the scared pose; the state line says `scared`), SF bot with a pistol behind it; `-0014.jpg`: the hostage with an arm up (yield wave for a Special Force bot); `-0016.jpg`: the same hostage with hands in front (scared by a Rebel).
- `shots/default-cs_office-A-0021.jpg`: the coward crouched, hunched, at its hiding spot at the end of the path line, HUD 04:50.
- `shots/default-cs_office-B-0000..0007.jpg`: the HUD counts 3 / 0 / 1 with the kill-feed row "Player [skull] a hostage" top right; 2 / 1 / 1; 0 / 3 / 1 and "All hostages have been rescued" with MISSION FAILED (the host is the Rebel in this session); 0 / 0 / 4 and "Player killed the last hostage"; "Alpha killed the last hostage" with MISSION SUCCESS; "Every hostage is dead"; MISSION SUCCESS after the clock ran out.
- `shots/default-cs_office-C-0001.jpg`: "Player killed the last hostage", MISSION FAILED, HUD 0 / 0 / 4; `-0002.jpg`: next round (penalty): HK USP 12/100 only, clock 04:50; `-0005.jpg`: the round after with AK-47 30/180 again; `-0009.jpg`: the refusing hostages (refused SF killer); `-0012.jpg`: the Rebel host after spawn: the green chat notes "Rebels may not carry this in a hostage round: AK-47 / M61 / AK-47 / M61 / Flashbang", Glock 20/90 as his only gun.
- `shots/ghost-cs_office-A-0002.jpg`, `-0014.jpg`, `-0021.jpg`: Ghost session: hostage wave, arm-up yield, two cowering hostages at the end of the path line.
- `shots/default-cs_italy-A-0018.jpg`: cs_italy street, HUD 4 / 0 / 0, 04:50; `-0020.jpg`: an orange-jumpsuit hostage with the arm up (refusal wave) next to the white-shirt one in the upstairs room; `-0035.jpg`: the wave from the other side.

## 2. Natural play, 5 v 5 bots, the product clock (`extracts/natural-table.md`, `run_rounds.sh`: ten bots, the host a Rebel killed every 12 s, no staging)

| Run | Counted rounds | Round ends | Hostage events |
|---|---|---|---|
| Default cs_office | 7 | clock out 3, Rebels win by elimination 2, SF win by elimination 2 | 10 calls (10 follow), 9 fled, 7 cowering, 14 hostages rescued, 7 of them by bots |
| Default cs_italy | 7 | clock out 1, Rebels 2, SF 4 | 37 calls, 21 fled, 19 cowering, 4 rescued (2 by bots), 27 bot escorts |
| Ghost cs_office | 7 | clock out 1, Rebels 4, SF 2 | 64 calls, 53 fled, 27 cowering, 6 rescued (3 by bots), 55 bot escorts |
| Ghost cs_italy | 6 | clock out 1, Rebels 5 | 34 calls, 32 fled, 14 cowering |

**No natural round was decided by a rescue** (H52: the human accepts this; no more bot-rescue tuning). Hostages were called, followed, fled, cowered and were rescued in every map; the rows that natural play cannot reach (every rescue / last-killed / world / clock row, the penalty, the memory) are the staged sessions of section 1, one run of each row. Killed hostages and the memory rows need a hostage kill, which the bots rarely do (the Rebels hold fire rule H37 changed, the SF hold fire), so they are staged.

## 3. Create Server (`st_create.cfg`, `st_create_clicks.cfg`, `extracts/log-create-*.txt`)

Real widget path (`tf_dev_createserver opendrop map` + `click mapitemN`): Default, `cs_office` -> **roundtime=5:00**; the as_ map -> **2:30**; a cs_ map again 5:00; after typing 3:30 a map change keeps **3:30**; Ghost on `cs_italy` 5:00. Started servers: `TFCREATE start ... map=cs_office roundtime=5:00` and the first round shows **04:47** (`shots/create-start-cs_office.jpg`: HUD ALIVE 4, clock 04:47); Default on `de_dust2` shows **02:17** (`shots/create-start-de_dust2.jpg`, the bomb defuse 2:30 clock). Note for the human: the test driver action `tf_dev_createserver map <name>` (`SetMap`) does not run the round-time default (the widget callback `CbMap` does), so a script that sets the map by that action shows 2:30; the real widget path above is right. Not changed.

## 4. Navigation: mesh and waypoints

- `cs_militia` with its `.pwf` moved aside (`.tools\pwf-aside`): `TFNAV source=mesh-generate map=cs_militia pwf=missing`, then `mesh-cache`; 934 nodes, 2386 links. Stages: `link-crouch` ok (681 -> 194, ducked, 2.8 s), `link-drop` ok (480 -> 178, airborne), `link-jump 5` ok (629 -> 409, airborne): hostages follow over crouch, drop and jump links on the mesh. The `lead` stage reports FAIL there (`zone-node=-1`): the zone is a 128 u `info_hostage_rescue` box with no mesh node inside, which the stage needs (the product walks to an approach node, P15cm.7d; the stage was not updated).
- **Finding, not fixed (navigation, not hostage code):** natural play on the `cs_militia` mesh, 5 rounds: every Special Force bot reported `TFBOTH unreachable ... (no path)` (1104 lines), never called a hostage, no fights, 5 clock run-outs. With the `.pwf` the same bots made tasks and no unreachable report in the minute before that run stalled (see section 9). On the mesh of `cs_office` (`tf_dev_navmesh_ignore_pwf 1`, `TFNAV source=mesh-generate ... pwf=ignored`) natural play works: 9 calls, bot escorts, 1 hostage rescued by a bot, SF win by elimination 3 of 5 rounds (`log-natural-mesh-cs_office.txt`). So bot-led rescue on a mesh works; the `cs_militia` mesh seems to have no route from the Special Force side to its hostages. Decision for the human: a navigation-mesh task for `cs_militia` (the mesh graph, not the hostages).
- Waypoints win: `cs_office` normally `TFNAV source=waypoints pwf=valid cache=not-read`, with the test cvar `source=mesh-generate pwf=ignored`; `cs_militia` with the `.pwf` put back `TFNAV source=waypoints map=cs_militia pwf=valid cache=not-read` although the saved `.tfnav` exists. `tf_navmesh_selftest` (with `TestNavSourcePriority`) 233 passed.

## 5. Single-player and other modes on a cs_ map

- Single-player `cs_office` (`SP=1`, no `+maxplayers`): `TFMODE singleplayer: hostage-rescue is multiplayer only, using classic`, `TFGAMERULES rules=singleplay mode=classic`, four `TF map filter: removed hostage class hostage_entity ... mode=classic` lines, `tf_test_hostage` answers "not a hostage rescue round (mode=classic)", `tf_dev_hostage_info`: "no living hostage"; no `Host_Error`; the only errors are the missing dev-asset files every dist without all models prints.
- `+tf_mode tdm`, `ffa`, `zombie` on `cs_office` (`log-mode-*.txt`): each prints the four `removed hostage class hostage_entity` lines and, for tdm and ffa, the two `func_hostage_rescue` lines; `tf_test_hostage status` answers "not a hostage rescue round (mode=<name>)", `tf_dev_hostage_info` "no living hostage".

## 6. Real build

`scripts\build-game.bat x64` (kind `game`); `scripts\smoke-map.bat cs_office 90` and `cs_italy 90`: `logcheck: engine log OK (0 warnings)` (`smoke-real-*.txt`); a real listen server on `cs_italy` with 8 bots, 130 s (`st_real.cfg`): `logcheck --quiet` OK, no `Host_Error` / `Sys_Error` (`logcheck-real` result above, `log-real-listen-italy-engine.txt`).

## 7. Self-tests (test build, one session on `cs_office`, `extracts/selftests.txt`)

All 60 `tf_*_selftest` commands of the repo ran: **58 with 0 failed**, including `tf_bot_selftest` 1945, `tf_bomb_selftest` 341, `tf_hostage_selftest` 319, `tf_nav_selftest` 350, `tf_navmesh_selftest` 233 (`TestNavSourcePriority`), `tf_mode_selftest` 270, `tf_npc_selftest` 372, `tf_ghost_selftest` 125, `tf_zombie_selftest` 263, `tf_killmark_selftest` 84, `tf_create_server_selftest` 156, `tf_occlusion_selftest` 56, `tf_hud_selftest` 239, `tf_vip_selftest` 72, `tf_weapons_selftest` 1305. **Two suites fail, neither touches hostage code:** `tf_hud_texture_selftest` 17 passed / 2 failed (`P15ca.19 after the HUD redraw path every HUD handle names its own texture`, 24 stale HUD handles after the forced map change; fails on `de_dust2` too) and `tf_player_anim_selftest` 190 / 1 failed (`P13j2 player m4a1: standing idle, the nearest gap to the torso`, an installed-model check). Not investigated further and not changed (a bisect against an older tag was not made); listed for the human.

## 8. Clips for the human's phone (`.tools\clips`, never committed; made by `scripts\make-clip.py` from per-frame screenshots at `sys_timescale` 0.15: the desktop of this session cannot be captured; no sound; 1280x720 H.264)

1. `01-call-follow-rescue.mp4` (34 s): the Special Force leader calls the first hostage, it runs behind him through rooms and doors to the garage zone, the round ends "All hostages have been rescued" with MISSION SUCCESS (HUD 4 -> 0 alive, rescued 4); then the next round starts.
2. `02-coward-flees-to-cover.mp4` (28 s): a coward in a gunfight 8 m away drops into the cowering pose at its cover; a Special Force bot calls it at 1.7 m and it stands up and follows. **The flight is short on this map: 44 u (a step behind a pillar); the stage placed the fight the same way in every one of 12 tries.**
3. `03-scared-pose-and-voice.mp4` (22 s): a pistol aimed at a hostage (scared pose, then the knife only yields), then an SF bot in sight (yield: it turns and waves) and a Rebel in sight (scared). The clip has no sound; the voice lines are in the log (`hwavect/overhere1.wav`, `hseenbyt/dontkill.wav`).
4. `04-round-end-with-hud.mp4` (33 s): HUD ALIVE 3 / RESCUED 0 / DEAD 1 with the kill-feed row, 2 / 1 / 1, then 0 / 3 / 1 and "All hostages have been rescued" MISSION SUCCESS (the scene is the dark SF spawn corridor).
5. `05-rebel-weapon-limit.mp4` (41 s): a Rebel whose loadout holds an AK-47 and an M61 spawns with the HK USP only and the notes "Rebels may not carry this in a hostage round: AK-47" and "...: M61" in the chat area.
Paths are in the report; frames of every clip were looked at (contact sheets).

## 9. Failed, skipped, found

- Listen-server **stall**: two natural runs on `cs_militia` with its `.pwf` stopped writing their log about two minutes into round 1 with a process at 100 % CPU (about 45 minutes of user CPU); both were killed. The known stall of earlier tasks ("at a round change / in the minimap of a listen server") is the same kind; the `cs_militia` pwf comparison rounds could not be counted. Not investigated here.
- cs_italy `gunfight-coward` and `mem-backaway`, Ghost `react`: stage FAILs explained in section 1; `lead` on the `cs_militia` mesh: section 4.
- Natural rescue wins: none (H52). The bomb retake and de_ rounds were not part of this acceptance.
- The two failing non-hostage self-tests (section 7).
- tf_ maps and the CZ asset import were not rebuilt; the dist was copied from a finished agent worktree.

## 10. Decisions for the human

1. A navigation task for the `cs_militia` mesh (no Special Force route to the hostages)?
2. The two failing client suites (`tf_hud_texture_selftest`, `tf_player_anim_selftest`): a separate small task?
3. The CLAUDE.md / agent wiring entry is a separate PR, not merged, for approval after the clips.
