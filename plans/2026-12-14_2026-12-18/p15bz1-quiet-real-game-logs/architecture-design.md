
## Decisions by the human (2026-12-17), recorded by the developer

The human's answer: "Approve, make sure we only log what needed, do not print redundant information on screen. Once done, capture evidence then tell me." Read as:

- OQ-1: yes (`-console` stays in the quiet level). OQ-2: yes (`-log` stays). OQ-3: yes (the test build stays verbose with plain `run.bat`).
- OQ-4: strict. The quiet real game shows no engine or stock line on screen during normal play. If the quiet MP evidence run still shows any, `+con_notifytime 0` goes into the quiet level and `+con_notifytime 3` into the verbose level (D7 stays: engine lines that remain are listed).
- Beyond the `TF...` lines: any unprompted non-TF line of our game code (client, menu, server) that shows on screen in a quiet real-game run becomes developer-only, unless it is an error the player needs to see. The logs agents need stay (verbose level, `engine.log`, crash capture).
- The human pre-approved the implementation plan and the wiring sentence in `CLAUDE.md` and the three agent blocks; no separate approval step.
- **Outcome of the evidence (developer):** OQ-1 and OQ-4 collided. With `-console` the engine draws its console over the single-player loading screen (about 30 engine lines: `execing`, `Warning: Unknown command`, `Adding directory`), which is exactly the redundant screen text the human refused. The quiet level is therefore `-log +con_notifytime 0`: no `-dev`, **no `-console`** (the `~` console does not open in single-player; `TF_DEV_LOG=1` or the test build bring it back), and the notify time 0 hides the top-left lines in multiplayer, where the engine forces its console on. `engine.log` is kept (`-log`). Multiplayer still shows a few engine lines on the loading screen (engine code, listed in `evidence/README.md`). The console copy of death notices (`client/death.cpp`) became developer-only as well.
