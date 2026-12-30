# P15ct.4b evidence (test build, isolated: `tf_dev_hunt_blind 1`, `tf_dev_bot_pause 1 sf`, `arm-god`, `arm-god-sf`; 5 Rebel + 3 Special Force expert bots)

`tf_test_bot_hostage hunt-ambush 150` (every living hunter at its ambush point within 150 s of the round going live), final code, two rounds per map where the run lasted:

| Map | Result (arrival times) |
|---|---|
| cs_office | ok: 26.9 s / 23.5 s, and 61.3 s / 48.6 s (`followup-F_off.txt`) |
| cs_italy | ok: 95.6 s / 58.4 s (a 150 m walk; second round pending when the run ended) (`followup-F_ita.txt`) |
| cs_siege | ok: 55.6 s / 39.2 s (`followup-F_sie.txt`) |
| cs_assault | ok: 43.7 s / 37.2 s, and 45.9 s / 37.4 s in an earlier final-code run (`followup-G_ass.txt`) |

Earlier final-code runs of the same stage passed on every map too (office 63.5 / 17.7 s, siege 43.1 / 41.3 s, italy 54.4 / 54.2 s, assault 41.7 / 27.5 s); a run that fails shows the cause (see TACTICAL_FORCE.md): before the fixes cs_office and cs_italy failed 5 of 6 runs.

`stray-check` (a hunter set out while the hostage was Lost, it stopped being Lost with that hunter within 15 m, no holder went): ok on cs_office (hostage 4.4 m from the hunter when it went home; another run: hunter led it, `control=led-rebel`, `led-by-hunter=1`), cs_italy (9.0 m), cs_siege (led by the hunter, `led-by-hunter=1`), cs_assault (9.6 m). Honest failures seen while tuning: the hostage went home by itself before any hunter set out (the stage now hides it from every non-hunter Rebel and places it behind the hunter's own view), the setup found no open floor on cs_assault in one run (it needs 7.6 m or more; other runs found it).

Other stages on cs_office (`followup-stages-cs_office.txt`): `guard`, `hunt-ambush`, `leash-far` (`walk-back frames=255 fire-frames=247`), `leash-near`, `hunt-check` (all hunters chase, none after `hunt-end`), `holdfire`, `holdfire-rebel-check` ok. One earlier run's `leash-far` counted 0 frames (the holder was not in a fight within the stage's 2.5 s); the repeat passed.

`tf_bot_selftest`: 2238 passed, 0 failed (`followup-selftest.txt`). Real build clean, `smoke-map cs_italy 60`: `logcheck: engine log OK (0 warnings)`.
