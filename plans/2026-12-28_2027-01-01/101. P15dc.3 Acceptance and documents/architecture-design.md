# 101. P15dc.3 Acceptance and documents - architecture design

- **Task:** folder 101, P15dc.3, feature F82. Decisions O1-O16, readings R1-R9 (`gun-game-order-p15dc/goal.md`).
- **Depends on:** 99, 100 (both merged). Fork branch `tf/p15dc3-gungame-order-docs` from the `tf-base-N` that contains 100 (only
  `TACTICAL_FORCE.md` changes in the fork); hl branch `features/p15dc3-gungame-order-acceptance`. Own worktree and dist.
- **Status:** ready after 99 and 100. No code and no test change (a failure found here goes back to its task).
- **Author:** architect agent, 2027-01-02. Conventions: the acceptance tasks of this sprint (folders 64, 67, 73, 82): one evidence folder,
  the CLAUDE.md bullet mirrored in the three agent "Project wiring - hl" blocks, the fork's `TACTICAL_FORCE.md` section. Speed: the human's
  "go faster" (one short match per case, no repeat batches, one real-build smoke).

## Goal

Show the kept gun and both weapon orders working in Team Deathmatch and Free For All with bots on the final merged source, with the ways to
choose the order and the version refusal, and write it down.

## Evidence plan (test build, the final merged source, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`, `run.bat` 1600x900; one short match per case)

| # | AC | Run | Shows |
|---|---|---|---|
| 1 | AC1 | TDM Gun game, Random order, a de_ or cs_ map, 6 bots + the host | a death without a kill -> `TFGUNGAME keep player=1 weapon=<same>` (screenshot before death and after respawn, same gun); a kill -> `TFGUNGAME roll`; `tf_test_gungame posthumous` -> the kill made while dead counted (`spawn-apply`) |
| 2 | AC1 | FFA Gun game, Random order, 5 bots | the same three lines for FFA (natural `keep` lines of bots too) |
| 3 | AC2 | TDM Gun game, `tf_gungame_order sequential`, 6 bots + the host | `TFGUNGAME order=sequential`, `seq pass=1 ... list=`; the host and two bots at the same `step=` with the same `weapon=`; `tf_dev_gungame_roll 1 2` -> `step` + 2 (multi-kill); the stage `seq-pass` -> `seq pass=2 first=<a> prev-last=<b>` with a != b and one pass for everybody; `seq-late` (a bot re-added at step 0); `seq-team` (the step kept across a team change and spectator); a real restart (everybody to spectator and back: `TFGUNGAME restart`, then step 0 with the same first gun as `pass=1`) |
| 4 | AC3 | Create Server | screenshots at 1600x900 and 1024x768: Weapon order shown for TDM Gun game and FFA Random, hidden for Default; Sequential saved, reopened, the started server's `TFGUNGAME order=sequential why=host` |
| 5 | AC4 | The end-of-match vote, host + second client | the order row under the Gun game kind (screenshot), `TFVOTE gungame-order ... why=votes`, the Show stage "Team Deathmatch (Gun game, Sequential)", the voted map `why=voted`, the map after `why=host`; the tie at random from `tf_test_mapvote gg-order` (self-test, the description's edge case) |
| 6 | AC5 | Join Server on the second client | "(Gun game, Sequential)" and, after a reload with `random`, "(Gun game, Random)"; a Default TDM shows "Team Deathmatch" |
| 7 | AC6 | The second client with `tf_dev_client_version 1.0.0` | refused at connect: "Your Tactical Force 1.0.0 is too old for this server (it accepts 1.1.0 to below 2.0.0)." (screenshot or `TFHANDSHAKE refuse ... verdict=too-old`); cleared, it joins |
| 8 | AC7 | Default TDM and Default FFA, one short match each; single-player one map load; the P15cz knife stage in run 3 (`tf_dev_tdm_score` to limit - 2) | the loadout given as before, no `TFGUNGAME ... match=on`; single-player `TFLOADOUT equip ... sp=1`; the team knife stage and the knife win unchanged |
| 9 | AC8 | `scripts\smoke-map.bat` on the real build (`tf_mode ffa`, `tf_deathmatch_type gungame`, `tf_gungame_order sequential`) | `logcheck --quiet` clean |

All self-tests and stages of 99 and 100 are run once on the merged source (0 failed): `tf_gungame_selftest`, `tf_map_vote_selftest`,
`tf_create_server_selftest`, `tf_handshake_selftest`, `tf_server_list_selftest`, `tf_version_selftest`, every `tf_test_gungame` stage,
`tf_test_mapvote` (the dm and gg-order stages), `tf_handshake_test`.

Evidence folder: `101. P15dc.3 Acceptance and documents/evidence/` (log extracts and small screenshots; large screenshots stay out of git)
and `evidence.md` listing each row with its files. The report lists every existing check changed by 99 and 100 (expected: the
`tf_test_gungame notes` "a spawn shows the roll line" check of 99 (Q-DC1); the `tf_map_vote_selftest` Play stage checks, the `dm-kind` context
string, and the version checks of `tf_version_selftest`, `tf_handshake_selftest`, `tf_server_list_selftest` and `tf_handshake_test` of 100).

## Documents (AC9)

- `CLAUDE.md` and the "Project wiring - hl" block of the three agent files (`.claude/agents/product-owner.md`, `architect.md`,
  `developer.md`), kept identical, in the **Gun game (P15cz)** bullet:
  - "given at every spawn (the first one too; ...) and swapped for another one ... at every counting kill" -> **the gun is given at the
    player's first spawn of the match and kept on every respawn, freshly loaded with fresh spare rounds (P15dc, human 2027-01-01, O1); it
    changes only on his own counting kill; a kill made at the moment of his death or by his grenade after it still counts and gives the next
    gun at his respawn (O2); a team change or a spectator switch keeps it (O3); a reconnect, a map change and a match restart start over (O4)**.
  - a **weapon order** clause: host setting `tf_gungame_order` (`random` the default, `sequential`; read once per map load; unknown =
    Random, logged); Random = a random pool gun per counting kill (never the same twice in a row); Sequential = one shuffled pass of the
    whole pool per map, the same list for every human and bot of both teams, one step per own counting kill (a multi-kill moves one step per
    kill), late joiners and reconnects at the first gun, a new shared shuffle after the last gun whose first gun differs from the last;
    the centre line stays "New weapon: <name>" (no step counter; a kept respawn shows none); logs `TFGUNGAME order|seq|step|keep|restart`.
  - Create Server: the "Weapon order" row (Sequential / Random, shown for Gun game and Random); the vote: an order row under the Gun game /
    Random kind of the Team Deathmatch and Free For All tiles (up to 19 Play options; no pick = Random; tie at random; the voted map only,
    `tf_gungame_order_vote`); the server list: "Team Deathmatch (Gun game, Sequential)" / "(Gun game, Random)" (`sv_tf_gungame_order`); the
    Random announcement "Sub game play: Gun game (Sequential)".
  - "a client older than P15cz loses the Play stage" -> **a client older than P15dc is refused at connect (version 1.1.0, O14)**.
  - The Zombie types bullet's parenthesis on the Play stage and the team-vote bullet mention the new order row in one phrase each.
  - **"Tactical Force version (P15ax.1)"** bullet: "today 1.1.0 for both the build and the minimum client version (raised by the human for
    P15dc, 2027-01-02)".
  - The hl `MEMORY.md` is the human's; not touched.
- `game/primext/TACTICAL_FORCE.md` (fork): the "Gun game" section gains "The kept gun and the weapon order (P15dc)": the rules above, the
  Sequential list (the pass, the seed, the new pass, `kMaxSequence`), the memory per slot and when it is cleared, the Create Server row, the
  vote's order row and its tally, the server list key, the logs, the test stages (`kept`, `posthumous`, `posthumous-knife`, `order`,
  `seq-steps`, `seq-pass`, `seq-late`, `seq-team`, `restart`, `order-vote`, `order-bad`, the `tf_test_mapvote gg-order*` stages) and the
  decisions D1.1-D1.10, D2.1-D2.14.
- `plans/2026-12-28_2027-01-01/features.md` section P15dc marked done: **requested from the product-owner** (the architect and the developer
  do not edit product-owner files; the developer asks for it in the PR).

## Database changes / API changes / Environment variables

None.

## Tests to define

None new. Existing tests that must change: none (the changes belong to 99 and 100).

## Files to create / change

hl: `CLAUDE.md`, `.claude/agents/product-owner.md`, `.claude/agents/architect.md`, `.claude/agents/developer.md` (wiring blocks in sync),
`plans/2026-12-28_2027-01-01/101. P15dc.3 Acceptance and documents/evidence.md` and `evidence/`, the gitlink. Fork: `TACTICAL_FORCE.md`.

## Done when

Every row of the evidence plan is shown; the documents are updated and the three wiring blocks match CLAUDE.md; the real-build smoke is clean;
the PRs are merged; the report lists the changed checks and the evidence folders.
