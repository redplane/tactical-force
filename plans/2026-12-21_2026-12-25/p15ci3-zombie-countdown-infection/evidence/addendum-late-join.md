# P15ci.3 evidence addendum: a joiner after the first zombies are picked (2026-12-24)

The case P15ci.3 did not run: Z8 "a player joining during the countdown spawns, a later one waits", with two or more real humans in the round
(the base-code branch `TFROUND late-join ... spawn=0 (waits for the next round)` in `CTeamRoundModeBase::HandleJoiners`, not the P15ce.1 restart that one human gives).

Setup: test build on `tf-base-352` (own worktree `hl-p15ci7`, own dist), `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, 1600x900, `de_dust2_cz`, `+tf_mode zombie`,
`tf_dev_zombie_countdown 14`, `tf_dev_zombie_pick 3` (the first zombie is bot 3). Three real client processes: host (player 1), j1 (player 2, joined before the selection, so a human in the round), j2 (joins after `TFZOMBIE select`).
Bots are not counted by P15ce.1 (`HumansInRound` skips `FL_FAKECLIENT`), so the rule needs j1: host + j1 = two real humans.
Scripts: `run_ci3e.sh` (several living humans: host, j1, two human bots; 1 zombie), `run_ci3f.sh` (exactly two living humans: host and j1; the zombie is a bot). Filtered logs `run-e-lines.txt`, `run-f-lines.txt`, screenshots `shots/latejoin-*.jpg`.

## The four checks

1. **The joiner does not spawn into the round: PASS.**
   - Run e: `TFZOMBIE select living=6 count=1 picked=3`, then `TFTEAM join player=7`, `TFROUND late-join player=7 into=21.0 spawn=0 (waits for the next round)`, `TFSPECTATE start player=7 setting=team target=2 view=eye why=nearest`.
   - Run f: `TFZOMBIE select living=3 count=1 picked=3`, `TFROUND late-join player=4 into=20.6 spawn=0 (waits for the next round)`, `TFSPECTATE start player=4 ...`.
   - The server's spawn step runs (the player is made, as for every joiner) and `HandleJoiners` kills him in the same frame without a death (frags and deaths unchanged), and the spectator start sets `modelindex 0`, `SOLID_NOT`, `DAMAGE_NO` (`tf_spectate.cpp`): no model, no collision, no damage, so no infection or damage interaction.
   - Round counts do not change: run e before `humans=5 zombies=1 living-humans=5 living-zombies=1`, after the join `humans=6 zombies=1 living-humans=5 living-zombies=1`; run f before `humans=2 ... living-humans=2`, after `humans=3 ... living-humans=2` (the waiting player is on the Human side of the scoreboard but not living, not counted by `DecideRound` and not in the infection pool). No zombie is added, no human is infected.
   - Screenshot `latejoin-several-spawn-spot-side.jpg`: the spot where he was spawned shows nothing (the standing view over the spot is partly inside the wall; the log shows `SOLID_NOT`, `modelindex 0` by code, not by picture alone). j2's own view: `latejoin-*-j2-waiting.jpg` ("Spectating Player (1) ... FIRE next / ALT-FIRE previous / SPACE view", clock running).
2. **The round is not restarted: PASS.** No `TFROUND void` line in either run after the join (`grep` empty); the round clock keeps running (`08:32` then `08:23` on j2's screen) and the round runs to its own end: `TFROUND end winner=sf why=time-up round=2` (`tf_dev_round_time 3`, the humans win by the clock). The P15ce.1 restart (one human only) stays as P15ci.3 showed it (`run-c-lines.txt`).
3. **He spawns as a human at the next round, with his look and a random CSDM spawn: PASS.**
   - Run e: `TFSPECTATE stop player=7 why=spawn`, `TFZOMBIE spawn player=7 side=Human file point origin=(1125 217 51)` / `TFSPAWNFILE ... line=29` (the join spawn was `line=4`, `(-2014 612 83)`: another line, so random); `TFZOMBIETEST player=7 ... side=Human look=sf model=sas spawn=tf_spawnfile_point` (look `sf` assigned `look=sf why=choice` at the join, kept).
   - Run f: `TFSPECTATE stop player=4 why=spawn`, `TFZOMBIE spawn player=4 side=Human file point origin=(-151 1589 67)` (join spawn was `-1768 980 83`, a different line), `TFLOADOUT equip player=4 why=round round=3 ... given=weapon_knife`; `TFZOMBIETEST player=4 ... side=Human look=sf model=sas spawn=tf_spawnfile_point`.
   - The next round's countdown ("Zombies appear in N") shows on j2's screen in `latejoin-*-j2-next-round.jpg`, with the knife in hand and the scoreboard header `HUM 1` (the round the humans won).
4. **Scoreboard and HUD while waiting: PASS.** `latejoin-*-j2-scoreboard.jpg`, `latejoin-*-host-scoreboard.jpg`: the joiner is listed once, under Human, `0 / 0` frags and deaths (waiting is not a suicide), with the `DEAD` tag on the host's board (j2's own board does not tag his row); the zombie side lists only the zombie; the top bar `HUM 0 | 9 | ZOM 0` and the round clock are the round's; the radar and the spectator banner work; the ammo/health block shows the spectated player's. Nothing breaks, no error line in the three logs (only the SDL sensor and the `cookie mismatch` line of the second client's connect).

## Notes
- No code change: the base-code branch behaves as Z8 says in the Zombie game play. Not added: an automatic self-test for it (the rule is `HandleJoiners` plus the existing `tf_round_rules::RestartForJoiner` tests).
- `tf_dev_setpos` into a wall for the spawn-spot shots gave a split render on the host screen in `latejoin-two-host-scoreboard.jpg` (the camera inside geometry); not a game bug.
