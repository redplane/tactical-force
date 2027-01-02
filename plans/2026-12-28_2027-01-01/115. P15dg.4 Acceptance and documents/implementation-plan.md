# Implementation plan - 115. P15dg.4 Acceptance and documents

Pre-approved by the human (2027-01-03, "Start working, I only care about the final result"); implemented as designed in `architecture-design.md`, no approval stop.

## Changes (PrimeXT branch `tf/p15dg4-accuracy-docs` from `tf-base-523`, tag `tf-base-524`; hl branch `features/p15dg4-accuracy-docs`)
- `CLAUDE.md` and the wiring blocks of `.claude/agents/architect.md`, `developer.md`, `product-owner.md` (identical text; `designer.md` carries none of these bullets):
  - the bullet "Sustained-fire accuracy" replaced by "Weapon accuracy (every gun, always; P15dg)" (table by reference: the requirement's item 8 and `tf_accuracy::AccuracyFor`);
  - "exempt from the sustained-accuracy ... rules" (melee, shield) -> "has no accuracy row and is exempt from the rate-of-fire and chamber rules";
  - P15db AWP sentence (75 % / 85 %) -> the P15dg row 98 / 55 / 10 plus the optic bonus; P15db "accuracy rule" of the ACOG scope -> the optic bonus; P15de "pick the accuracy tier by the zoom"
    and "keeps its firing-mode accuracy" removed (the bolt-action zoom drop stays); P15df "the zoom still picks its accuracy tier (`kZoomTierMounts`)" removed;
  - the attachment convention names the accuracy bonus and drop cut (human-named); the speed bullet loses the "sniper move blend (10 -> 80 u/s)" clause (the blend is deleted).
  - The shotgun damage is not stated in CLAUDE.md (nothing to fix). Version 1.2.0 was already in the text (task 113).
- `game/primext/TACTICAL_FORCE.md` (PrimeXT): the "Sustained-fire accuracy (P12u)" section replaced by "Weapon accuracy (P15dg)" (rule, table, optics, shotguns, NPCs, network, crosshair,
  logs, tests); 22 older per-weapon Accuracy / Spread / Sustained bullets marked superseded; the statements that claimed the old rule as current (speed blend, AUG, Dragunov, NPC
  paragraphs, bot accuracy, AWP / Scout / AR-10 / Dragunov tier text, C4 and knife exemptions) corrected.
- hl: gitlink bump, this folder.

## Tests
No code, no new test. The acceptance run executes the self-tests of the game (accuracy, scope, trigger, crosshair, npc, weapons, melee, bot, loadout, attach) and the evidence below.
No existing test changes.

## Database / env vars / FGD
None.

## Evidence (2027-01-03; test build of tf-base-523 + this docs commit, own scratch dist, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, de_dust2)
- **Self-tests** (38 commands in one run): every one passes, 0 failures, except the known `tf_attach_selftest` line (141 passed, 1 failed: `P15db.7 seat` for the MP7 p_ model, also failing on main).
  Counts: accuracy 90, armour 60, bot 2778, climb 116, crosshair 140, damage kind 19, gungame 84, handshake 60, hitbox 68, hostage 626, killcam 339, loadout 659, melee 168, meter 61,
  npc 379, scope 185, server list 49, shield 79, trigger 991, version 34, viewmodel style 92, weapon anim 199, weapons 1318, zombie 304, ghost 157, grenade 184, nemesis 91, survivor 71,
  create server 186, map vote 290, team vote 61, player anim 195 (2 skipped), studio blend 46, hud 239, locked rules 37, weather 92.
- **Single-player** (client and server `TFSPREAD` lines equal): HK USP still 94 -> 93.85, crouched idle 1.3 s 98.05 (cap 99), walking `pen=5` (89 from 94), running `pen=20` (74 from 94), the stored
  deficit 5 -> 6 each click; MP5 spray 83 ... 76 floor; M4A1 running `pen=20`, standing spray 85, 83.0, 81.1, 80.1 (min 80); M4A1 + ACOG zoomed `cap=100 cur=95`, drop 1.60 (`def=5.00->6.60`);
  AWP bare 93 then 83.8, 75.9 (drop 10, bolt 1.45 s + restore); AWP + 8x zoomed `cap=100`, drop 7 (`def=5->12`), back at 95 after the bolt and 1.3 s; AWP + ACOG drop 8; AR-10 + 16x zoomed `cap=100`,
  drop 3 (FOV 40 and FOV 20 alike); FAMAS Burst crouched 84.61, 80.61, 76.61 (4 per round); M3 `cone=0.0675 aim=0.0250` standing, `aim=0.0375` at a walk (`pen=5`).
  NPC (`tf_npc_debug 1`): MP7 `TFNPC shot ... wacc=88.00 def=8.00`, 85.17, 82.34 ... floor `def=17.00`; the AWP NPC fires through the same row.
  Screenshots (`.tools`, not committed): the dynamic crosshair rested, and open (60 px radius) when running after a burst (`acc=60 cur=80 pen=20`).
- **Multiplayer** (listen server `+maxplayers 6`, `tf_mode classic`, 3 bots, de_dust2, about 60 s of play): the host with an M4A1 (30 shots logged), bots with FAMAS / Scout / AR-10 + 16x / M3 / USP
  (`TFSPREAD server p=2..4`, 100+ lines each), `TFBOT burst ... accuracy=0|1 resume=96`; no `Host_Error`, no `Sys_Error`, no prediction warnings. A second client instance (`cl_lw 0`) connected and
  played; it did not get a gun (no team pick), so its predicted-versus-server lines were not re-shown here: task 113 recorded them (`def=` client = server on `cl_lw 0`).
- **Real build:** clean x64 build (`scripts\build-game.bat x64`, kind game), `scripts\smoke-map.bat de_dust2 45`: `logcheck: engine log OK (0 warnings)`.

## Findings
- The asset import (`build-game.bat`) installs the MP7 p_ model as the plain CS p_mp5 (no `scope_mount` bone) in a fresh worktree because the bone model is built by
  `scripts\assets\p15db4_mount_bones.py` into `.tools\p15db4-models` (git-ignored, absent in a new checkout); the human's skins folder holds no `p_mp7.mdl` at all (only `v_mp7`), so nothing there "lacks the bone".
  A scratch dist copies the bone model from a previous dist; the repository is fine.
- Evidence tooling notes: an `exec`ed cfg over about 1000 lines overflows the command buffer (chain `exec`s of 400 lines); the carry rule refuses a second primary, so a scratch run strips with
  `tf_test_weaponanim 1 setup none` before each `tf_test_give`.
