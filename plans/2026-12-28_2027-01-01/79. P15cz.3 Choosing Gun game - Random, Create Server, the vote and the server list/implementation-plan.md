# 79. P15cz.3 Choosing Gun game - Random, Create Server, the vote and the server list - implementation plan

- **Task:** folder 79, feature F60 (P15cz.3); decisions G1 (Random, Create Server row), G2, G3, G4, R4; G21 (older clients update), G22 / R5 (the vote
  self-test limits 9 -> 15). Design: `architecture-design.md` (D3.1 - D3.14).
- **Approval:** the human pre-approved this plan on 2027-01-01 ("Do it, i care about the final result"), accepted G21 and confirmed the existing-test
  change G22 (the four checks of `client/tf_map_vote_selftest.cpp`), so this plan is implemented without a stop.
- **Branches:** fork `redplane/PrimeXT` `tf/p15cz3-gungame-choice` from `tf-base-488` (PR into `master`, tag the next free `tf-base-N`); hl
  `features/p15cz3-gungame-choice` from `origin/main` (gitlink bump PR). Worktree `d:\big-projects\hl-p15cz1` with its own dist (never the human's `dist\x64`).
- **Database / environment variables:** none. New cvars: `tf_deathmatch_type_vote` (internal one-shot), `sv_tf_deathmatch_type` (published, locked),
  `ui_tf_cs_deathmatch_type` (menu, archived); `tf_deathmatch_type` now accepts `random`.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_deathmatch_type.{h,cpp}` | `DeathmatchType::Random` (word `random`, label "Random"); `Resolve( t, roll )`; `DisplayLabel( play, t, out, size )` |
| `server/tf_gungame_server.{h,cpp}` | `BeginMap` reads the one-shot `tf_deathmatch_type_vote` (`why=voted`), else the host setting; draws a Random once per map load; log `type= requested= why= roll= match= mode=`; `RequestedType()`; announcement at the first `OnMatchStart` (centre text + chat note to every human) and `AnnounceToLateJoiner` from `EquipSpawn`; `kVoteCvar`; test stage `tf_test_gungame random` |
| `game_shared/tf_create_server.{h,cpp}` | `GameForm::deathmatchType`, `GamePlan::deathmatchType` (`tf_deathmatch_type`, always filled), `DeathmatchTypeRowShown` |
| `menu/tf_create_server_menu.cpp` | the "Sub game play" row (Default / Gun game / Random) in the Zombie type row's slot (`m_zombieRow` -> `m_subRow`), saved in `ui_tf_cs_deathmatch_type`, executed with the plan, test-build `deathmatchtype <word>` and `click deathmatchtype:<n>`, state fields `subplay= subplayrow=` |
| `game_shared/tf_map_vote.{h,cpp}` | kind rows (`PlayRow`, `PlayRows`, `MakePlayRows`, the three-part `PlayContext`, `ParsePlayRows` that also reads the P15cr.5 two-part context, `RowOfPlay`, `RowOfKind`, `PlayVoterDone( rows )`, `TallyKindRow`, `PlayKindName`, `PlayKindLabel`); `kMaxPlayStageOptions` 15, `kMaxStageOptions` 15 for every fixed counts array; `SplitPlayLabel` knows the new labels |
| `server/tf_map_vote_server.{h,cpp}` | the Play stage builds the rows, counts, early close and tally per row (Zombie unchanged: its row is first); `Outcome::deathmatchTypeVote`; `TryVote` refuses a kind outside the voter's row (`no-kind-row`, Zombie keeps `no-zombie`); labels "Team Deathmatch (Gun game)"; test stages `dm-kind`, `dm-zombie-both`, `dm-worst`, `check deathmatch` |
| `server/gamerules/gamerules.h`, `multiplay_gamerules.cpp` | `ChangeLevel( ..., deathmatchTypeVote )` sets `tf_deathmatch_type_vote` for a voted map only |
| `menu/tf_vote_menu.cpp` | kind tiles per row under the TDM / FFA / Zombie tile (150 x 64, clamped inside 1024), hint per play, `kSlots` 15 |
| `game_shared/tf_handshake.{h,cpp}`, `server/tf_handshake_server.cpp` | key `sv_tf_deathmatch_type` (published, locked), `Answer::deathmatchType`, `DisplayLabel` "Team Deathmatch (Gun game)" / "Free for all (Gun game)" |
| `server/tf_handshake_test.cpp` | check 2c |
| `TACTICAL_FORCE.md` | Create Server, the vote, the server list, Random |

## Tests

New: `tf_gungame_selftest` `TestDeathmatchTypeRandom`; `tf_map_vote_selftest` `TestPlayRows`, `TestPlayVoterDoneRows`, `TestTallyKindRow`,
`TestPlayKindLabel`, `TestPlayStageWorstCase` (177 bytes <= 192); `tf_create_server_selftest` `TestDeathmatchTypeRow`; `tf_handshake_selftest`
`TestDeathmatchTypeKey`; `tf_server_list_selftest` `TestDeathmatchTypeFilter`; server `tf_test_mapvote dm-kind / dm-zombie-both / dm-worst / check deathmatch`,
`tf_test_gungame random`, `tf_test_handshake` 2c.

## Existing tests touched (approved G22 / R5)

`client/tf_map_vote_selftest.cpp`: the four checks pinning the 9-option Play stage become 15 options (`MaxOptionsFor( Play ) == 15`, `kMaxPlayStageOptions == 15`,
16 options refused at the two encode checks). **Two more checks of the same limit were found that the design missed** (same intent, reported to the human):
`client/tf_map_vote_selftest.cpp` "state text: more than 9 counts in the Play stage" (now 15 parse, 16 refused) and `client/tf_nemesis_selftest.cpp`
`kMaxPlayStageOptions == kMaxPlayOptions + 4` (now `+ 4 + 2 * kDeathmatchKinds`: one kind tile per Zombie type).

## Deviations from the design (found while building the evidence)

- **Centre text (D3.3):** `UTIL_HudMessage` (a TE text message) does not draw in this client (a screenshot showed only the chat note), so the centre text is the engine's centre
  print, `ClientPrint( HUD_PRINTCENTER )`, the path the C4 notes use (it holds the engine's centre-print time, not 5 s). A human is told when his HUD runs (the first
  `OnMatchStart` opens the announcement, `PollAnnounce` from `Frame` tells whoever is ready, because at the match start of a new map the client is still loading and a
  message sent then is lost); each human gets both the centre text and the chat note to him only (the design said a note to everyone at the start).
- **Context rows order (D3.5):** the rows of the context are in kind order (Zombie, Team Deathmatch, Free For All), e.g. `Default|5|4:4,1:3,2:3`, not sorted by play option.
- **Vote screen:** the kind tiles show no play description (a kind tile named "Default" matched the Default play's description); the context line is wider (1000 units, 128 characters)
  so "Team Deathmatch (Gun game)   Time of day: Random   Weather: Random   Your team: Special Force" is not cut.
- **Server list (D3.12):** "Team Deathmatch (Gun game)" did not fit the Mode column (it read "Team Deathmatch (Gun ga..."): the list draws its rows in a font a fifth smaller than the
  menu's small font (`table.font`) and the columns are Name 0.22, Mode 0.50, Map 0.18 (were 0.29, 0.385, 0.22).

## Evidence

Test build: self-tests 0 failed; Create Server row screenshots; Random per map load (`roll=`, announcement); the vote rows for Team Deathmatch and Free For All with
the Zombie row still working; the server-list label; one real-build smoke after the final merge. `TF_LOADOUT_DIR` scratch folder, `TF_NO_MOUSE=1`.
