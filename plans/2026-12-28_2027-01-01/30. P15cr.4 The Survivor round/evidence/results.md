# P15cr.4 evidence (test build, worktree D:\big-projects\hl-p15cr4-survivor, own dist, TF_EXPECT_KIND=test, TF_LOADOUT_DIR scratch, TF_NO_MOUSE=1, de_dust2_cz, bots)
Run on the fork branch merged with master = tf-base-435 (tasks 27 and 28 in). Files in this folder are the filtered `TF...` lines of each run (`<case>.txt`) and screenshots.

- Self-tests (`i-selftests.txt`): tf_survivor_selftest 70/0, tf_zombie_selftest 286/0, tf_weapons_selftest 1305/0, tf_hud_selftest 239/0.
- `tf_test_survivor type` (all ok): bad host value -> Classic + `type-bad`; the vote wins once and is cleared; Mix gives both kinds over 40 calls.
- Pick counts (`pick` stage): 2 players -> 1 survivor + 1 zombie (`b2-timeup.txt`), 3 -> 1 (`e-late.txt`), 9 -> 2 (sa run, `survivors=1,3 zombies=7`), 16 -> 3 (`b16-pick.txt`, `count=3 survivors=15,11,4 zombies=13`); zombies 2500 HP, `tfsv` 1 for survivors only.
- hit / death / reserve (first runs, merged build re-run of the same stages in the sa case): slash = 31 health + 1.8 armour lost on Kevlar + Helmet, never infected; killed survivor dead on the Human side, +1 frag for the zombie, kill-feed hand icon; reload fills the magazine and the reserve stays (180 -> 180); emptied reserve raised to a full load.
- Wins: survivors killed (`TFZOMBIE round-end winner=zombie why=survivors-killed kind=survivor`, natural and `d-leave.txt` = the last survivor disconnecting ends the round at once), zombies eliminated (`c-zombies-dead.txt`), time-up with a survivor alive (`b2-timeup.txt`, mp_roundtime 1: `winner=human why=time-up kind=survivor`).
- Late joiner (`e-late.txt`): a bot joining after the pick waits for the next round, is no survivor.
- Mix (`g-mix.txt`): 10 rounds, both kinds, `Survivor round` line under the countdown (`mix-line-countdown.jpg`).
- Classic (`f-classic.txt`): `kind=classic`, `select`, `infect` as before, nobody has tfsv 1, no survivor text.
- Screenshots: countdown, "You are a SURVIVOR", scoreboard "Survivor / Zombie", HUD `31 / infinity`, kill feed (the screenshot command lags one frame, so some shots show the next moment).
- Real build (`build-game.bat x64`): GAME OK; `smoke-map.bat de_dust2_cz 40`: logcheck engine log OK (0 warnings).
- Single player: unchanged (the Zombie match is multiplayer only).
Notes: the first-pass fix found by the runs: survivors are tracked by user id (a late joiner briefly looked like a survivor by side alone); `TFRELOAD done` now logs the real reserve.
