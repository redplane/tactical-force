# P15cs.5: Nemesis in Create Server, the vote, the server list and Mix: architecture design

- **Task:** `37. P15cs.5 Nemesis in Create Server, the vote, the server list and Mix`, feature F20 (P15cs.5).
- **Depends on:** 33 (the enum Classic, Survivor, Nemesis, Mix; `RoundKind::Nemesis`; the word `nemesis`; `kZombieKinds` = 4; the Nemesis
  round and its "Nemesis round" announce text and colour). Fork branch `tf/p15cs5-nemesis-menus` from the `tf-base-N` that contains 33; hl
  branch `features/p15cs5-nemesis-menus`. Own worktree and own dist. Runs in parallel with 34, 35, 36.
- **Status: ready after 33.** Approved under the human's standing authorisation of 2026-12-29 (goal Q1, Q2).
- **Author:** architect agent, 2026-12-29. Code read at fork `tf-base-440` (`9c6a8a25`). No production code.

## Goal

The host picks Classic, Survivor, Nemesis or Mix in Create Server (or `tf_zombie_type nemesis` in a dedicated config), the voters pick it under
the Zombie tile, the server list shows "Zombie (Nemesis)", and Mix rolls Classic, Survivor or Nemesis one third each, every round.

## What exists after task 33

- `ZombieType` Classic 0, Survivor 1, Nemesis 2, Mix 3; `Word` / `Label` / `DisplayLabel` ("Zombie (Nemesis)"); `RoundKindFor( Mix, roll )`
  still Classic / Survivor 50 / 50; `RoundAnnounce( Nemesis )` "Nemesis round".
- Create Server (`menu/tf_create_server_menu.cpp`): the "Zombie type" switch adds one segment per type in enum order (so it already shows 4);
  `ui_tf_cs_zombie_type` saves the word; `PlanGame` sends `tf_zombie_type <word>`.
- Vote: `kZombieKinds` 4, `server/tf_map_vote_server.cpp` `EnterPlay` pushes the 4 labels; `TallyZombieKind` (a Zombie voter with no kind
  counts for Mix by `ZombieType::Mix`); `menu/tf_vote_menu.cpp` parses `PlayContext` and requires `count + kZombieKinds == options.size()`;
  the kind tiles are 150 x 64 units, gap 10, centred under the Zombie tile; the hint "Zombie: pick Classic, Survivor or Mix (no pick counts for
  Mix)."
- Server list: `sv_tf_zombie_type` word, `tf_handshake::ParseAnswer` -> `zombieType` (-1 for an unknown word), `DisplayLabel`.

## Decisions

| # | Decision |
|---|---|
| D5.1 | **Mix thirds:** `RoundKindFor( Mix, roll )`: roll < 1/3 -> Classic, < 2/3 -> Survivor, else Nemesis (roll in [0, 1)); NaN -> Classic; `tf_zombie_type_server::NextRoundKind` unchanged (one `RANDOM_FLOAT` per round, logged). The countdown's Mix line names "Nemesis round" (the text and its red colour come from 33). |
| D5.2 | **Create Server:** the "Zombie type" row shows Classic / Survivor / Nemesis / Mix (default Classic). The switch is checked to fit its row width at the menu's smallest window (the developer shortens nothing; if 4 segments do not fit, the row uses `CMenuSpinControl` like Bot chat). A saved word from before (`classic`, `survivor`, `mix`) loads as itself; a missing or unknown one is Classic. |
| D5.3 | **Vote row:** 4 kind tiles (Classic, Survivor, Nemesis, Mix) of 150 x 64, gap 10 (630 units wide), centred under the Zombie tile and kept inside the 1024-unit screen (the existing clamp). Hint text: "Zombie: pick Classic, Survivor, Nemesis or Mix (no pick counts for Mix)." The result label "Zombie (Nemesis)" (`PlayLabel`, unchanged code). Tally rules unchanged (P15cr.5: most votes, a tie at random, no kind = Mix, applies to the voted map only through `tf_zombie_type_vote`). |
| D5.4 | **Tolerant parse (an older or newer server):** the vote menu accepts a Play stage with `count + k == options.size()` for any `1 <= k <= kZombieKinds` and draws the k kind labels the server sent (the server's labels are the truth; the pick index is the server's index). A context whose kind count is outside that range shows no kind row (the voter's Zombie pick counts for Mix, as with an old menu). |
| D5.5 | **Server list:** `sv_tf_zombie_type nemesis` -> "Zombie (Nemesis)" in the Mode column (no code change expected, a test pins it); an older client does not know the word and shows "Zombie" (its `FromWord` fails; checked by reading the P15cr.5 code path, nothing to change). The Mode filter "Zombie" matches it. |
| D5.6 | Bots never vote; single-player has no Create Server row and no vote (unchanged). |

## Database / API / Environment variables

None. No new cvar (`tf_zombie_type`, `tf_zombie_type_vote`, `ui_tf_cs_zombie_type`, `sv_tf_zombie_type` take the word `nemesis`).
`tf_version.h` untouched.

## Contract

```cpp
// game_shared/tf_zombie_type.cpp (changed)
RoundKind RoundKindFor( ZombieType t, float roll );	// Mix: [0, 1/3) Classic, [1/3, 2/3) Survivor, [2/3, 1) Nemesis; NaN Classic; Count Classic

// game_shared/tf_map_vote.h (addition)
int PlayKindCount( int playCount, int optionCount );	// D5.4: optionCount - playCount when 1..kZombieKinds, else 0 (no kind row)

// menu/tf_vote_menu.cpp: KindStart / the kind row use PlayKindCount instead of kZombieKinds
```

## Files to create / change

Fork: `game_shared/tf_zombie_type.cpp`, `game_shared/tf_map_vote.{h,cpp}`, `menu/tf_vote_menu.cpp` (hint, tolerant parse, the row of k tiles),
`menu/tf_create_server_menu.cpp` (only if the 4 segments need the spin control), `client/tf_survivor_selftest.cpp` (`TestRoundKindFor`),
`client/tf_map_vote_selftest.cpp`, `client/tf_create_server_selftest.cpp`, `client/tf_handshake_selftest.cpp`,
`client/tf_server_list_selftest.cpp`, `server/tf_map_vote_server.cpp` (test stages), `TACTICAL_FORCE.md` (the Zombie types paragraph: 4 types,
Mix thirds). hl: the gitlink only.

**Shared:** `tf_zombie_type.cpp` with 33 (merged before; this task changes only `RoundKindFor`). No file shared with 34, 35, 36 except
`TACTICAL_FORCE.md` (own paragraph).

## Tests to define

Client self-tests:
- `tf_survivor_selftest` `TestRoundKindFor` (changed): Mix 0.0 / 0.33 Classic, 0.34 / 0.66 Survivor, 0.67 / 0.99 Nemesis; NaN Classic; 3000
  rolls of a fixed sequence give each kind 30-37 %; Nemesis fixed -> Nemesis.
- `tf_map_vote_selftest` (new / changed): `PlayKindCount` (3 and 4 kinds accepted, 0 and 5 not); `TallyZombieKind` with a Nemesis pick
  (index 2) -> Nemesis, a Zombie voter with no kind -> Mix (index 3), a Nemesis / Mix tie broken by the roll; `PlayLabel` "Zombie (Nemesis)";
  the Play stage with 5 plays + 4 kinds encodes within the message (`MaxOptionsFor( Play )` 9).
- `tf_create_server_selftest` `TestZombieTypeRow` (changed): a Zombie form with Nemesis sends `tf_zombie_type nemesis`; `FromSaved( "mix" )` is
  Mix (3).
- `tf_handshake_selftest` `TestZombieTypeKey` (changed): `sv_tf_zombie_type\nemesis` -> "Zombie (Nemesis)".
- `tf_server_list_selftest`: the Mode filter "Zombie" matches "Zombie (Nemesis)".

Server `tf_test_mapvote` (new stages): `zombie-nemesis` (two scripted voters Zombie + Nemesis -> `TFVOTE zombie-type type=nemesis`, the outcome
`zombieTypeVote` "nemesis", after the load `TFZOMBIE type=nemesis why=voted`, the next map `why=host`); `zombie-mix-thirds`
(`tf_zombie_type mix`, 60 calls of `NextRoundKind` give all three kinds).

**Existing tests that change (authorised):** `TestRoundKindFor` (Mix 0.5 / 0.99 were Survivor: now Survivor / Nemesis), the `zombie-kind`
reports of `tf_test_mapvote` that tie Survivor and Mix with fixed rolls (the tied set is unchanged, but the kind indexes move: listed in the
PR), `TestZombieTypeRow`'s Mix index.

## Evidence (test build, own dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch, `TF_NO_MOUSE=1`)

1. Self-tests 0 failed; the new stages ok.
2. Create Server screenshots: the row with 4 choices at 1600x900 and at 1024x768; a Nemesis server started from it (`TFZOMBIE type=nemesis
   why=host`); the saved choice back after a restart.
3. A match with `tf_zombie_type mix` of at least 12 rounds with bots: all three kinds (`round-kind` lines) and the "Nemesis round" line under the
   countdown (screenshot).
4. The end-of-match vote with the host and a second client: the 4 kind tiles under Zombie (screenshot at 1600x900 and 1024x768), Nemesis wins,
   "Zombie (Nemesis)" on the Show stage, the voted map plays Nemesis, the map after it uses the host's type.
5. The server list (a second client's Join Server screen) showing "Zombie (Nemesis)".
6. Single-player: no change. Real-build smoke (Zombie, `tf_zombie_type mix`).

## Done when

The tests pass; the evidence shows every acceptance item; fork PR merged and tagged; hl PR merged.
