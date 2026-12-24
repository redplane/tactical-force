# P15ck.2 evidence (test build, TF_EXPECT_KIND=test, scripts\run.bat 1600x900, TF_NO_MOUSE=1, TF_LOADOUT_DIR scratch, own worktree dist)

Builds: `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both succeed (fork branch `tf/p15ck2-weather-rules`, merged as tf-base-366).

## Self-tests
- `tf_test_weather` (server, MP map): `tf_test_weather: 93 passed, 0 failed` (chances per family over 10000 seeds within 2 points, Dark never Original / Dawn / snow, fairness invariants over 2000 seeds x every choice x both families, host choices, vote text, maps-file parser and bans, single-player, wire, the installed data/weather/maps.json).
- `tf_weather_selftest` (client): `tf_weather_selftest: 11 passed, 0 failed`.
- `tf_test_weather` in single-player: `93 passed, 0 failed` (the single-player case checks the map has no plan).

## Multiplayer map loads (listen server, +maxplayers 4, one console script)
```
EV 1 Default de_dust2 random
TFWEATHER map=de_dust2 family=open time=dusk sky=map:des precip=none fog=none storm=0 seed=12613 why=random
TFWEATHERCL family=open time=dusk precip=none fog=none storm=0 seed=12613 active=1
EV 2 Default de_inferno random
TFWEATHER map=de_inferno family=open time=dawn sky=map:green precip=none fog=light storm=0 seed=64232 why=random
EV 3 Ghost de_dust2
TFWEATHER map=de_dust2 family=dark time=dusk sky=map:des precip=rain fog=none storm=1 seed=13651 why=random
EV 4 Zombie de_inferno
TFWEATHER map=de_inferno family=dark time=dusk sky=map:green precip=none fog=light storm=0 seed=30641 why=random
EV 5 Ghost with tf_weather_time dawn and tf_weather snow (refused)
TFWEATHER refuse setting=tf_weather_time value=dawn why=family
TFWEATHER refuse setting=tf_weather value=snow why=family
TFWEATHER map=de_aztec family=dark time=dusk sky=map:doom1 precip=none fog=light storm=0 seed=45195 why=forced fix=refused-family
EV 6 Default forced storm + night
TFWEATHER map=cs_italy family=open time=night sky=map:green precip=rain fog=none storm=1 seed=57369 why=forced
EV 7 Default snow on de_dust2 (banned)
TFWEATHER ban map=de_dust2 kind=snow
TFWEATHER map=de_dust2 family=open time=dawn sky=map:des precip=none fog=none storm=0 seed=58217 why=forced fix=banned
EV 8 Default snow + original on de_inferno (fairness)
TFWEATHER map=de_inferno family=open time=dawn sky=map:green precip=snow fog=none storm=0 seed=30153 why=forced fix=snow-original-to-dawn
EV 9 unknown words
TFWEATHER refuse setting=tf_weather value=blizzard why=unknown
TFWEATHER refuse setting=tf_weather_time value=midnight why=unknown
TFWEATHER map=de_dust2 family=open time=dusk sky=map:des precip=none fog=none storm=0 seed=13808 why=random
EV 10 Off
TFWEATHER map=de_dust2 family=off time=original sky=map:des precip=none fog=none storm=0 seed=6285 why=off
EV 11 seed replay and dev commands
TFWEATHER seed next=1234
TFWEATHER map=de_inferno family=open time=night sky=map:green precip=none fog=none storm=0 seed=1234 why=random
TFWEATHER map=de_inferno family=open time=dusk sky=map:green precip=rain fog=none storm=0 seed=40395 why=forced        (tf_dev_weather dusk rain)
TFWEATHER map=de_inferno family=open time=night sky=map:green precip=none fog=light storm=0 seed=63194 why=forced fix=night-dense-to-light   (tf_dev_weather night fog dense)
EV 12 restart of the same map picks a new plan
TFWEATHER map=de_inferno family=open time=original sky=map:green precip=none fog=none storm=0 seed=1128 why=random
```
`tf_dev_weather_info` on de_dust2 prints `bans=rain:0,snow:1,fog:0,storm:0 urban=0`.

## Late joiner (second instance, TF_INSTANCE=b connecting after the host had been up for 30 s)
```
host:   TFWEATHER map=de_dust2 family=open time=original sky=map:des precip=rain fog=none storm=1 seed=47508 why=random
joiner: TFWEATHERCL family=open time=original precip=rain fog=none storm=1 seed=47508 active=1     (same seed)
host:   tf_dev_weather night storm  ->  TFWEATHER ... time=night ... seed=59618 why=forced
joiner: TFWEATHERCL family=open time=night precip=rain fog=none storm=1 seed=59618 active=1         (broadcast received)
```

## Single-player (host settings tf_weather storm, tf_weather_time night set; map de_dust2 without maxplayers)
```
TFWEATHER map=de_dust2 family=sp time=original sky=map:des precip=none fog=none storm=0 seed=16626 why=sp
TFWEATHER refuse cmd=tf_dev_weather why=singleplayer
TFWEATHER refuse cmd=tf_dev_weather_seed why=singleplayer
TFWEATHER refuse cmd=tf_dev_weather_info why=singleplayer
```
No `TFWEATHERCL` line (no message is sent in single-player).

## Real build smoke
- `scripts\smoke-map.bat de_dust2 40` (real build, single-player): `logcheck: engine log OK (0 warnings)`.
- Real build multiplayer (`run.bat x64 +maxplayers 4 +map de_dust2`, TF_NO_MOUSE=1): no Host_Error / Sys_Error / crash; `logcheck engine --quiet`: `engine log OK (0 warnings)`. The quiet log lists missing CS dev-asset sounds and models (this worktree's dev-asset import is incomplete: 398 of 430 files), unrelated to this task.
