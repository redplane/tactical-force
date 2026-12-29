# P15cs.6 acceptance evidence

Run 2026-12-29 in the worktree `D:\big-projects\hl-p15cs6` (own `game/primext` clone, own dist, own `TF_INSTANCE` port 27216 / 27016 / 27017; the human's game was not touched), on `game/primext` = `tf-base-445`, hl `main` f4bb90b.
Test build (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_NO_MOUSE=1`, `scripts\run.bat`, 1600x900), map `de_dust2_cz` (SyPB waypoints), bots, the host as the human client of a listen server.
`evidence\run-<x>.txt` are the filtered `TF...` / test lines of each run (full logs in the git-ignored `.tools\ev`), `evidence\*.jpg` are 960 px copies of the key screenshots; the full-size screenshots and the clip are in `D:\big-projects\hl-evidence\p15cs6\` (never committed).
Clip (for the phone): `D:\big-projects\hl-evidence\p15cs6\p15cs6-nemesis-sprint-leap.mp4` (10.4 s, `scripts\make-clip.py` from per-frame screenshots at `sys_timescale 0.15`, ffmpeg from the `imageio-ffmpeg` wheel in `.tools\ffpy`): the host as the nemesis sprints at a human bot, sprint streaks, health 10000 -> 9704, the minimap with the humans as red markers.

## 1. Self-tests and server stages (`run-A.txt`, `run-A2/A3/B/D/E1/E2.txt`)

All 0 failed (client commands run in a live Nemesis match): `tf_nemesis_selftest` 91, `tf_zombie_selftest` 286, `tf_survivor_selftest` 71, `tf_bot_selftest` 2132, `tf_minimap_selftest` 225, `tf_create_server_selftest` 166, `tf_map_vote_selftest` 209, `tf_handshake_selftest` 39, `tf_server_list_selftest` 43, `tf_hud_selftest` 239.
Server stages `tf_test_nemesis`: `type`, `pick`, `wire`, `radar`, `radar-guard`, `radar-gun`, `radar-human`, `radar-dead`, `stand`, `heal`, `hit`, `shove`, `shove blast`, `gravity jump`, `gravity air`, `death`, `kill`, `kill nemeses`, `god`, `classic`, `survivor`: all passed in their own runs (details below). Harness notes (not product faults): a stage that checks a state is wrong when the harness sets it up badly: my first cfg had no `w120` alias (the stage ran at once), a cfg `sed` broke `w1800` (two runs ended at once and were repeated), `tf_test_nemesis shove` fails when a bot's natural hit shoved the nemesis in the last 0.75 s (`TFZOMBIE shove victim=1 ...` lines in `run-A3.txt`: a bot's Dragunov hit gives `push=88.6 scale=0.50 stagger=0`, the same numbers) or when the nemesis stands on a climb ledge (`shove-skip why=ledge`, the P15cp.3 rule); the stage passes with the nemesis placed on open ground and spaced shots (`run-D.txt`).

## 2. Nemesis, 1 nemesis (host = nemesis, 5 bots; `run-A.txt`, `run-A2.txt`, `run-D.txt`, jpg `a-*`)

- Pick: `nemesis-select living=5 count=1`, nemesis health=10000 max=10000 armour=0 key `tfzm` 2, Zombie side; humans keep weapons, no `tfsv`. HUD: `a-nemesis-sprint-hp9704-minimap.jpg` (health `9704`, five cells), "You are the NEMESIS" in `a-nemesis-minimap-5-humans-through-walls.jpg`; the countdown text "Nemesis appears in 5" and the second line "Nemesis round" in a Mix match in `mix-round-countdown.jpg`.
- Heal cap: 7300 -> `TFZOMBIE heal +200 health=7500 cap=7500`; 7400 -> `+100 ... cap=7500`; a further 3 s step: no heal (heals=1, health stays 7500).
- Hand: slash 70 / stab 160 (knife 35 / 80); a slash on a 100 HP human with Kevlar + Helmet: `health-lost=63.0 armour-lost=3.5 infected=0`; a full stab killed him, no zombie, no nemesis.
- Shove: `push=88.6 scale=0.50 stagger=0` (bullet 30), explosion 100: `push=118.1`, stage `shove blast` `speed=118.1 ... staggered=0`, `tfzk` never 1.
- Gravity during the sprint (`run-A2.txt`): apex 45.0 u normal, 56.2 u in the sprint, ratio 1.250 / 1.252 (key `2s`), the human beside him 45.0; `gravity air`: sprint starts and ends in the air with `maxstep=0.0` frames of gravity (no jolt); `TFZOMBIE gravity player=1 factor=0.80 why=sprint` and `factor=1.00` after.
- Wins (one nemesis, A and A2): `winner=zombie why=humans-killed`, `winner=human why=zombies-eliminated`, `winner=human why=time-up` (the clock out with humans alive; `tf_test_nemesis god`), each `kind=nemesis`; a killed human: icon hand, stays Human, spectates / kill cam (`b-human-killed-killcam` in the evidence folder).
- Minimap, host = nemesis: `TFRADARNEMESIS client=1 tracked=4 ids=2,3,4,5`, stage `radar`: 4 live entries, SPOTTED only, `blocked-by-wall=4 farthest=41.8m max-position-error=0.0u`, then 2 and 1 tracked as humans die and `tracked=0` at the round end; screenshot `a-nemesis-minimap-5-humans-through-walls.jpg` (red markers). `radar-gun`: the nemesis fires 12 shots, `heard-by-humans=0`, 0 entries of him in any human message.
- Host as a human (bot nemesis, `run-B.txt`, a second run `runB2` for the picture): stage `radar-human`: `nemesis-entries=0 live-enemy=0` also with the nemesis 4.1 m away (`b-human-minimap-nemesis-4m-no-marker.jpg`: a nemesis bot stands in front of him, the minimap holds only blue teammate dots); `radar-guard`: for every non-nemesis client the teammate, tracked and heard entries of the nemesis were each dropped by the guard in the probe (`probe-leak` lines are the probe, the real leak counter 0); a dead host: `radar-dead` 0 player entries. His magazines: `pick human=... no tfzm 2 and no unlimited reserve (tfsv)` (normal reserve, not unlimited).

## 3. Two nemeses (11 bot slots, 10 alive at the pick + host spectator, `tf_dev_nemesis_hostout 1`, 1:00 rounds, 10 rounds; `run-C.txt`)

`nemesis-select living=10 count=2` x10 (the host sits out as a spectator, one bot short), 155 `TFBOTZ nemesis-target` lines. Round ends in this run: Humans 7 (`time-up`), Nemeses 2 (`humans-killed`), one round still running at the quit. With run A: both sides win rounds (nemeses `humans-killed` x3, humans `time-up` x8 and `zombies-eliminated` x1 across the two runs; P15cs.4's evidence has the 20-round table 6 / 14 and 5 / 5).

## 4. Mix (Create Server form, 13 rounds per map, 2 maps; `run-Mix.txt`, jpg `create-server-*`, `mix-round-countdown`)

Server created from the form (Zombie, Mix, 1:00, Rounds 13, bots fill, 8 players): `TFZOMBIE type=mix why=host`, `TFROUND target=13`. 22 `round-kind` lines: **classic 6, survivor 10, nemesis 6**; each round announced under the countdown ("Nemesis appears in 5" / "Nemesis round"). Round ends of the three kinds: `humans-infected` and `time-up` (classic), `survivors-killed` (survivor), `humans-killed` and `time-up` (nemesis). The Create Server row shows Classic / Survivor / Nemesis / Mix (`create-server-zombie-nemesis.jpg`, Mix clicked and Nemesis clicked: `TFCREATESTATE ... zombietype=mix`, `nemesis`, `mix`).

## 5. The vote and the server list (`run-V.txt`, `run-L.txt`, `run-Lc.txt`)

- Vote (`tf_dev_mapvote_script` in one run, `tf_vote 5` then `8`): the Play stage lists 5 game plays + Classic, Survivor, Nemesis, Mix (`TFVOTE stage=play options=...Classic,Survivor,Nemesis,Mix`, `vote-play-4-kind-tiles.jpg` with the hint line), `TFVOTE zombie-type type=nemesis counts=0,0,1,0 why=votes`, the Map stage reads "Zombie (Nemesis)" (screenshot `vote-map-zombie-nemesis` in the evidence folder), `TFVOTE zombie tf_zombie_type_vote="nemesis"` and the voted map loads `TFZOMBIE type=nemesis why=voted match=on`. The next map back on the host's type is pinned by `tf_test_mapvote zombie-kind` of P15cs.5 and was not repeated.
- Server list: a second client instance (`TF_INSTANCE=cli`, port 27017) against the Nemesis server (port 27016): `TFJOINROW addr=127.0.0.1:27016 ... mode="Zombie (Nemesis)"`, Zombie filter keeps it (`server-list-zombie-nemesis.jpg`). The row came through "Add server" (Favorites): the LAN scan of the Servers tab found nothing on loopback in my runs (`rows=0`); the label comes from the real `sv_tf_zombie_type` query.

## 6. Classic and Survivor unchanged (`run-E1.txt`, `run-E2.txt`, and the Mix run)

Classic (`tf_zombie_type classic`): `tf_test_nemesis classic` (nobody is a nemesis, no `tfzm` 2), heal cap `armed health=1100 cap=1250 ... check health=1250`, free sprint (`skill armed ... health=2500->2500`, `during the 10 s: Active, 275 u/s, key 1s`), infection 8 / 0. Survivor: `pick living=5 survivors=1 zombies=4`, zombies 2500 HP, survivor `key=1`, `reserve gun=xm-1014 reserve 40->40`, hand `health-lost=31.0 armour-lost=1.8 infected=0`, death (stays Human, +1 frag) all passed (13 / 4 / 4 / 6 / 9). The Mix run played all three kinds with the same rules. (The old `tf_test_survivor type` summary line counts a Mix nemesis round in its "classic" column: `classic=19 survivor=21`: cosmetic, its check is `both > 0`.)

## 7. Anti-wallhack and the minimap exception

`TFRADARNEMESIS leak`: **0 lines in every run** (`grep` over all full logs). `TFRADARNEMESIS client=<c> tracked=...` lines only for the host while he is a living nemesis (client=1 in A, A2, A3, D; none at all in B, where the host is human, and in the bot-only runs C and Mix). The 4 tracked humans of stage `radar` were all behind walls (`blocked-by-wall=4`) and only on the minimap: `AddToFullPack` and `tf_occlusion` are untouched by P15cs (P15cs.3 diff). Not repeated here: a second human client behind a wall as a model test (P15cs.3 and the guard probe cover bot and human receivers).

## 8. Real build

`scripts\build-game.bat x64` GAME OK (kind `game`). `scripts\smoke-map.bat de_dust2_cz 40` (single-player): `logcheck: engine log OK (0 warnings)` (`real-smoke-sp.txt`). Two multiplayer real-build runs of about 100 s each, `run.bat` quiet log, 7 bots, `tf_mode zombie` with `tf_zombie_type nemesis` and then `mix`: no Host_Error / Sys_Error / crash line, `logcheck engine --quiet --map de_dust2_cz`: engine log OK (0 warnings) for both. Then the test build was installed again for the last picture.

## 9. Documents

`CLAUDE.md`, `.claude/agents/architect.md`, `developer.md`, `product-owner.md`: the Zombie types bullet (Nemesis, Mix thirds, 4 kind tiles, "Zombie (Nemesis)"), the new bullet "Nemesis round (P15cs)" (10000 HP, heal to 75 %, Classic zombie speeds and free sprint, gravity 0.8 only while the sprint runs, hand never infects and double knife damage, half shove no stagger, normal magazines, win rules, bots, the minimap exception and the one-way rule with the human's verbatim quote, multiplayer only, 15-bit health), the nemesis shove clause in the Hit knockback bullet, the nemesis speeds clause in the Real-life movement speed bullet; identical text in the four files. Fork `TACTICAL_FORCE.md`: Zombie type line names `nemesis`, Mix "thirds", the anti-wallhack section names the exception, and the closing section "P15cs in one place". The sprint `architecture.md` P15cs table: all done.

## Gaps and known issues

1. No second human client joined a Nemesis match (the host is the human client; the second instance only queried the list). The guard probe and the audits cover human receivers.
2. The LAN scan of the server list did not find the loopback server (an "Add server" favourite was used); not changed by P15cs.
3. The next-map-reverts-to-host-type step of the vote was not repeated (P15cs.5 evidence).
