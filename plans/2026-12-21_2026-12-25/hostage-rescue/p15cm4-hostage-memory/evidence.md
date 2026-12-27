# P15cm.4 evidence (2026-12-26)

Own worktree and `dist\x64` (engine `bc1b451`, fork branch `tf/p15cm4-hostage-memory` from `tf-base-395`), scratch `TF_LOADOUT_DIR` (`.tools\loadout`, one profile `ev`: AK-47, HK USP, knife, one M61), `TF_NO_MOUSE=1`, `cs_office` (waypoints win: it has a `.pwf`), listen server (`+maxplayers 12`),
6 bots, `+tf_rounds_target 13` (the default best of 9 ended the first try after 9 rounds), `mp_freezetime 1`, `mp_round_restart_delay 1`. The host is a human player on team 1 (Rebel; `jointeam 2` in the script is the second menu choice), in `god` (and `noclip` in the stage runs).
Configs, logs and screenshots are in `evidence/` (`run_evidence.sh <cfg> <log> [engine args] +map cs_office`). Every screenshot named below was looked at; the log lines back up what each shows.

## 1. Self-tests (`evidence/extract-selftests.txt`, `log-selftests.txt`, test build)

`tf_hostage_selftest` **179 passed, 0 failed, 0 skipped** (38 new: `TestHostageKeys`, `TestHostageMemory`, `TestObeyDrop`, `TestRolls`, `TestPenaltyLoadout`; `extract-selftests-new.txt`); `tf_occlusion_selftest` 56; `tf_nav_selftest` 327; `tf_navmesh_selftest` 233 (it holds `TestNavSourcePriority`, waypoints win);
`tf_mode_selftest` 270; `tf_npc_selftest` 372; `tf_ghost_selftest` 125; `tf_zombie_selftest` 263; `tf_bomb_selftest` 339; `tf_create_server_selftest` 135: all 0 failed. No existing test was edited (`TestObeyChance` of P15cm.3 passes through the forwarding `ObeyChance`).

## 2. A killer refused in the next round (`extract-stages-memory.txt`, from `log-stages.txt`)

- Round A: an SF bot kills a hostage: `TFHOSTAGE memory killer=Quebec sf=1 following=0 followingDeaths=0 killers=1 frag=-1`, `mem-sfkill: ok ... killers 0->1 frags 1->0`; the same bot again: `killers 1->1 frags 0->-1` (no duplicate); a Rebel bot: `mem-rebelkill: ok ... killers 1->1 frags 0->-1` (not remembered, still -1 frag).
- Round B, every roll forced to 0.00: `TFHOSTAGE refuse ent=69 / 70 / 100 / 289 killer=Quebec roll=0.00`, `round-rolls ... killers=1 refusals=4`; the killer calls each hostage at 1.7 m (inside the 2 m rule): `mem-call: ok ... 4 of 4 hostages refused him [ent69:refused ...]`, the call lines read `refuses=1 ... result=refused`;
  `TFHOSTAGE backaway ent=... from=2 dist=1.9m to=(...)` when he comes near; `mem-backaway: ok the refused SF bot stood 3.0 m away: the hostage moved 3.5 m, now 5.3 m from him`.
- Three rounds with the real random rolls: `refusals=1` (roll 0.49), `1` (0.29), `3` (0.36 0.14 0.33): `mem-call` refused exactly those hostages, the others followed. The roll below 0.50 refuses (`refuse ... roll=0.49`).
- Screenshots (`evidence/shots/`, 1280 px): `refuse-01.jpg` the SF killer stands at 1.7 m beside the hostages he just called (`result=refused`), one hostage already walks away from him; `refuse-02.jpg` / `refuse-04.jpg` / `refuse-06.jpg` the back-away: a hostage walks away across the room from the SF bot (`backaway ent=19 from=4 dist=3.1m to=(1708 644 -160)`), the bot ever smaller at the window.

## 3. The braveness drop, stacking and the floor (same log)

Two hostages die while following in each round (the stage makes a bot their leader, the world kills them): `TFHOSTAGE memory killer=world sf=0 following=1 followingDeaths=1 ... =2`. `mem-obey` rolls just under and just over the chance of a neutral, a brave and a coward at 10 m
(`call ... chance=` and the result):

| round | followingDeaths | neutral | brave | coward |
|---|---|---|---|---|
| 5 | 0 | 50 | 80 | 0 |
| 6 | 2 | 30 | 60 | 0 |
| 7 | 4 | 10 (floor) | 40 | 0 |
| 8 | 6 | 10 | 30 (floor) | 0 |
| 9 | 8 | 10 | 30 | 0 |

Each row is a `TFHOSTAGETEST mem-obey: ok followingDeaths=<n>: neutral chance=<c> (roll just under: follow, just over: roll-failed); brave ...; coward chance=0 (... yield, ... yield)` line: the chance really in use decides the call. The drop is for every caller (the bot has no refusal in the stage), the round-start line carries `obey(neutral)=... obey(brave)=...`.
Not a visual feature: log only.

## 4. The memory cleared on a map change (same log)

Before: `TFHOSTAGE memory killers=1 followingDeaths=8 penaltyPending=0 penalised=none`. `changelevel cs_office`: `TFHOSTAGE memory clear killers=1 followingDeaths=8 penaltyPending=0` (the memory dies when the next map's hostage mode is created), then `round-rolls round=1 hostages=4 killers=0 refusals=0 followingDeaths=0 obey(neutral)=50 obey(brave)=80` and
`mem-status-empty: ok killers=0 followingDeaths=0 penaltyPending=0`. A map change in the middle of the stage list is the only way to see it; no screenshot (it is state, not a picture).

## 5. The last-hostage killer's next spawn (`extract-stages-penalty.txt`, from `log-penalty.txt`; one run, rounds 1 to 6)

```
TFHOSTAGE memory last-hostage-killer=India penalty-pending=1                 (SF bot kills the last hostage; TFROUND end winner=rebel why=last-hostage-killed)
TFLOADOUT hostage-penalty player=4 name=India bot=1 team=2 roll=0.00 applied=1 removed=3 kept=weapon_hkusp,weapon_knife
mem-weapons-penalty: ok player=India (bot) items=[weapon_hkusp,weapon_knife] primary=0 secondary=1 melee=1 grenades=0
TFLOADOUT hostage-penalty player=1 name=Player bot=0 team=1 roll=0.99 applied=0 removed=0 kept=all                  (the 20 % case)
mem-weapons-full: ok player=Player (human) items=[weapon_ak47,weapon_hkusp,weapon_knife,weapon_m61] primary=1 secondary=1 melee=1 grenades=1
TFLOADOUT hostage-penalty player=1 name=Player bot=0 team=1 roll=0.00 applied=1 removed=2 kept=weapon_hkusp,weapon_knife   (the human host, a Rebel)
mem-weapons-penalty: ok player=Player (human) items=[weapon_hkusp,weapon_knife] primary=0 secondary=1 melee=1 grenades=0
TFLOADOUT hostage-penalty player=3 name=November bot=1 team=1 roll=0.00 applied=1 removed=3 kept=weapon_hkusp,weapon_knife (a Rebel bot kills the last hostage; Special Force wins)
mem-weapons-full (the round after): ok player=November (bot) items=[weapon_ak47,weapon_hkusp,weapon_knife,weapon_flashbang,weapon_m61] ...
```
Each killer lost 1 frag per hostage (`frags 0->-4`). The bot's pre-penalty kit was a rifle and two grenades, the human's the profile (AK-47, HK USP, knife, M61). The penalty is one round only (the next round `penaltyPending=0`, full kit).
Screenshots (`shots/`, the host, a human): `penalty-00.jpg` the host's normal round: AK-47 in hand, 30/180, two weapon icons on the ammo box; `penalty-01.jpg` the same kit, `slot2` selects the HK USP (12/100);
**`penalty-02.jpg` and `penalty-03.jpg` the host after killing the last hostage, next round, roll 0.00: the HK USP in hand (12/100), one weapon icon, no rifle, and a pressed `slot1` changes nothing (no primary); the hostages are the new round's**;
`penalty-06.jpg` the round after: the AK-47 is back (30/180). The weapon lists themselves are the `TFHOSTAGETEST mem-weapons-*` lines above.

## 6. Real-build smoke (`scripts\build-game.bat x64`, kind game)

`scripts\smoke-map.bat cs_office 45` (single-player): `logcheck: engine log OK (0 warnings)` (`smoke-real-sp.txt`); a listen server on `cs_office` (`+maxplayers 8`, 4 bots, the profile host, about 35 s; `log-real-mp-engine.txt`, `run-real-mp.out`):
`python scripts\maps\logcheck.py --map cs_office --quiet engine ...` OK (`logcheck-real-mp.txt`), no `Host_Error` / `Sys_Error` / crash line. The real game is quiet, so its log holds no `TFHOSTAGE` lines (0 counted); the behaviour is shown by the test build above (the memory code is in both builds, the stages and commands only in the test build).

## Deviations

See `implementation-plan.md` (`OnRoundBegun` instead of `OnRoundSpawned`, the engine's `ID_*` placeholders, `PenaltyLoadout` applied to the carried loadout, the stage names). Also found by the evidence run: the default round target 9 ends a long evidence run, so the runs set `tf_rounds_target 13` and split the memory run from the penalty run.
The host human in these runs was a Rebel (the script's `jointeam 2`); a Special Force human killer is the same code path as the SF bot (his key is `name` plus a real auth id, or `name` for a LAN / loopback host) and was not run separately.
