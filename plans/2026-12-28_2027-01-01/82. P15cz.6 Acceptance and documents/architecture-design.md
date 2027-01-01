# 82. P15cz.6 Acceptance and documents - architecture design

- **Task:** folder 82, P15cz.6, feature F63.
- **Depends on:** 77, 78, 79, 80, 81, 84, 85 (all merged; changed 2027-01-01 with the description: 84 = P15cz.7 the spare floors in every
  game play, G23; 85 = P15cz.8 bots slash and stab in every game play, G20). Fork branch `tf/p15cz6-gungame-docs` from the `tf-base-N` that
  contains the last of them (only `TACTICAL_FORCE.md` changes in the fork); hl branch `features/p15cz6-gungame-acceptance`. Own worktree and
  dist.
- **Status:** ready after 77-81, 84 and 85. No code and no test change (a test failure found here goes back to its task).
- **Author:** architect agent, 2027-01-01. Conventions: the acceptance tasks of this sprint (folders 64, 67, 73): one evidence folder, the
  CLAUDE.md bullet mirrored in the three agent "Project wiring - hl" blocks, the fork's `TACTICAL_FORCE.md` section.

## Goal

Show Gun game working end to end in Team Deathmatch and Free For All with bots on the final merged source, and write it down so later work
keeps it.

## Evidence plan (test build, the final merged source, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900; one short match per case, no repeat batches)

| # | AC | Run | Shows |
|---|---|---|---|
| 1 | AC1 | TDM Gun game, a de_ or cs_ map, 8 bots + the host: `tf_dev_tdm_score` to limit - 3, play to the end | rolls per kill and no repeat (`TFGUNGAME roll`), the team knife stage (`knife-stage who=team`, living members stripped the same frame, screenshot), a gun kill of that team not counted (`not-knife-at-stage`), the knife kill win (`TFTDM end ... why=kill-limit`) |
| 2 | AC1 | TDM Gun game time-out: a first kill, then `tf_dev_tdm_score 60 60`, `tf_dev_round_time 3` | `why=time-first-kill`, the winner = the first-kill team |
| 3 | AC2 | FFA Gun game, 7 bots: `tf_dev_ffa_score` near the limit, then a time-out run | rolls, the player knife stage, the knife win (`why=frag-limit`), a time-out `why=time-score` or `time-first-reach` |
| 4 | AC3 | `tf_deathmatch_type random`, two map loads | `requested=random roll=`, both results over the two loads or the roll lines, the announcement screenshot |
| 5 | AC3 | Create Server | the "Sub game play" row screenshot (TDM, FFA; hidden for Default) |
| 6 | AC3 | The end-of-match vote with a second client | the kind row screenshot, "Team Deathmatch (Gun game)" on the Show stage, the voted map `why=voted`, the next `why=host` |
| 7 | AC3 | Join Server on the second client | "Team Deathmatch (Gun game)" in the list |
| 8 | AC4 | Gun game with a full scratch profile | no grenade / armour / pack, the chat note once, Drop / floor / armoury refused, no death box, an ammo box refill to the limit |
| 9 | AC5 | `tf_test_gungame botguns` | `botguns passed=N/N` with every pool gun listed; the `TFBOTGG rush` lines of run 1 / 3 |
| 10 | AC6 | Default TDM and Default FFA, one short match each; single-player one map load | the loadout given, drop and the death box as before; single-player `TFLOADOUT equip ... sp=1`, no `TFGUNGAME match=on` |
| 11 | AC10 | Gun game: `tf_test_gungame carry` (M4A1, then FAMAS, then Glock, then M3 forced) and one natural roll log; Default (`de_`) one spawn with M4A1 + Glock | the floored roll and the per-roll reset: 5.56 90, then 90 (never 180), 9x19 120, 12-gauge 56 (`TFGUNGAME carry`, `TFMAG floor`); Default `TFMAG spawn` 90 / 120 |
| 12 | AC11 | Gun game knife stage (run 1 or 3) and one Default or Team Deathmatch match with bots | a knife-stage bot's `TFBOT stab decision=stab why=kills` followed by its `TFMELEE stab ... bot=1` kill, a `why=too-healthy` slash; one bot stab outside Gun game |
| 13 | AC7 | `scripts\smoke-map.bat` on the real build (`tf_mode tdm`, `tf_deathmatch_type gungame`) | `logcheck --quiet` clean |

Evidence folder: `82. P15cz.6 Acceptance and documents/evidence/` (the log extracts and small screenshots; large screenshots stay out of git
per CLAUDE.md), and `evidence.md` listing each row with its files. AC9: the report lists every existing self-test changed by 77-81, 84 and 85
(expected: the four `tf_map_vote_selftest` checks of task 79 (G22); task 84's `TestZombieSpareRounds` -> `TestSpareRoundFloors`, the
`tf_test_zombie ammo` outside-Zombie values and the `tf_test_loadout` `packs-*` / `mags-*` / `full` / `serbu` / `ninemm-shared` / `beretta` /
`round-report` / `change` values; task 85's `TestBotMelee` comment and assert message and the `tf_test_melee botreport` stab condition) and
the evidence folder of each task.

## Documents (AC8)

- `CLAUDE.md` and the "Project wiring - hl" block of the three agent files (`.claude/agents/product-owner.md`, `architect.md`,
  `developer.md`), identical: one new bullet **"Gun game (P15cz, human 2027-01-01)"** with G1-G19 and R1-R4 in the style of the other
  bullets: the setting `tf_deathmatch_type` (default / gungame / random, Random per map load), the pool (every Primary / Secondary catalogue gun,
  no shield), no repeat, the roll per counting kill (which kills count), the knife stage at limit - 1 (FFA per player, TDM per team), only a
  knife kill ends the match, the time-out results, the spare magazines and the carry limit reset per roll (bots included), no loadout extras,
  no pick-up / drop / death drop / `give` (real game), bots (the same rules, the rush; the attack is the every-game-play slash-and-stab rule
  below), the notes, the vote / Create Server / server list (an older client loses the vote's Play stage, G21), multiplayer only. And one
  clause in each bullet it narrows:
  - "New weapon -> add a loadout catalogue row": "... a new Primary or Secondary gun also joins the Gun game pool through this row (P15cz)".
  - "New weapon -> its magazine kind and its ammo pack": "in a Gun game match the carry limit is the current gun's spare only (floored as
    below), reset at every roll, bots included; bought packs are not given (P15cz)". **Its "Zombie match spare floors (P15cw.2)" part is
    rewritten for every game play (task 84, G23, R6-R8, R12 as approved 2027-01-01):** in every game play and in single-player a human's
    spare rounds at spawn are at least 90 for 5.56 NATO, 7.62x39 and 7.62 NATO, 120 for 9x19 and 56 for 12-gauge (max of the normal sum of
    his guns of that type and the floor, `tf_magazines::TypeSpareAfter`, no context); packs on top; a picked-up gun of a type the loadout did
    not give raises the limit to at least the floor; a gun removed by a spawn rule (hostage, Ghost, as_, fy_ / aim_) gets no floor, its packs
    still come; bots keep the full reserve outside Gun game; the loadout screen shows "N spare rounds" (marked shared when the Primary and
    Secondary share the type) when the floor raises the amount, else "N spare magazines".
  - "A human spawns with his chosen loadout" (same bullet): "except in a Gun game match (P15cz)".
  - The vote bullets (Zombie types, the team vote): "the Play stage also has a kind row under Team Deathmatch and Free For All (P15cz)".
  - **The 2026-12-09 "a bot never stabs" rule (P15as.4) is replaced wherever the documents state it (task 85, G20, R9-R11 as approved):** a
    new clause in the "New melee weapon (P15as)" bullet (or a short bullet of its own) "Bots slash and stab (P15cz.8, human 2027-01-01): in
    every game play a bot with a melee weapon slashes, and stabs when one stab would kill its current target (its real health and armour,
    the x 1.2 bot bonus, the ghost's x 1.5 from behind, the nemesis x 2, the shield, armour 90 % through); a Classic zombie's infecting hit
    stays a slash; `tf_bot_melee`, log `TFBOT stab`". The `TACTICAL_FORCE.md` knife section was already changed by task 85; this task checks it.
- `game/primext/TACTICAL_FORCE.md` (fork): a **"Gun game (P15cz)"** section: the rules, the tables (pool, verdict), the logs
  (`TFGUNGAME`, `TFBOTGG`, `TFVOTE deathmatch-type`), the test tools (`tf_dev_gungame_force`, `tf_dev_gungame_roll`, `tf_dev_gungame_hold`,
  `tf_test_gungame <stages>`, `tf_gungame_selftest`), the design decisions D-GG1 to D-GG7, and links to the P15cz.7 floors and the P15cz.8
  bot stab sections (written by tasks 84 and 85).
- `plans/2026-12-28_2027-01-01/features.md` section P15cz marked done: **requested from the product-owner** (the architect and developer do
  not edit product-owner files; the developer asks for it in the PR).

## Database changes / API changes / Environment variables

None.

## Tests to define

None new (this task runs the self-tests and stages of 77-81, 84 and 85 on the merged source: `tf_gungame_selftest`,
`tf_map_vote_selftest`, `tf_create_server_selftest`, `tf_handshake_selftest`, `tf_server_list_selftest`, `tf_bot_selftest`,
`tf_loadout_selftest`, `tf_test_gungame` every stage, `tf_test_mapvote` the dm stages, `tf_handshake_test`, `tf_test_loadout floors`,
`tf_test_botstab` every stage, `tf_test_melee botduel` / `botreport`; each 0 failed). Existing tests that must change: none.

## Files to create / change

hl: `CLAUDE.md`, `.claude/agents/product-owner.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md` (wiring blocks in sync),
`plans/2026-12-28_2027-01-01/82. P15cz.6 Acceptance and documents/evidence.md` and `evidence/`, the gitlink. Fork: `TACTICAL_FORCE.md`.

## Done when

Every row of the evidence plan is shown; the documents are updated and the three wiring blocks match CLAUDE.md; the real-build smoke is clean;
the PRs are merged; the report lists the changed self-tests and the evidence folders.
