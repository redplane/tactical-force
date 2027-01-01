# 100. P15dc.2 Choosing the weapon order - implementation plan

Written by the developer agent on 2027-01-02. The human asked for the P15dc tasks to run to the end, so this plan is not held for approval.
Design: `architecture-design.md` (D2.1 - D2.14). Decisions O10-O14, readings R2-R7 of `gun-game-order-p15dc/goal.md`, approved.

## Branches

- Fork `redplane/PrimeXT`: `tf/p15dc2-gungame-order-choice` from `tf-base-499` (task 99), PR into `master`, merge, tag `tf-base-503` (PrimeXT PR #504; tf-base-500 to 502 went to the P15db tasks meanwhile, origin/master was merged into the branch).
- `hl`: `features/p15dc2-gungame-order-choice` from `origin/main`, bumps the `game/primext` gitlink, carries this folder (plan and evidence).
- Own worktree `D:\big-projects\hl-p15dc1` with its own `dist`; test build for evidence (`TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` a scratch folder, `TF_NO_MOUSE=1`).

## Changes (fork, paths under `game/primext/`)

| File | Change |
|---|---|
| `game_shared/tf_create_server.{h,cpp}` | `GameForm::gungameOrder`, `GamePlan::gungameOrder` (always filled, `random` while hidden), `GunGameOrderRowShown( play, kind )` (D2.1) |
| `menu/tf_create_server_menu.cpp` | Weapon order row (`CMenuSwitch`, saved `ui_tf_cs_gungame_order`), `m_subRows` 0/1/2, pitch 34 and control height 32 with two rows (D2.2), test automation `gungameorder` / `click gungameorder:`, `TFCREATESTATE order= orderrow=`, `TFCREATE start gungameorder=` |
| `game_shared/tf_map_vote.{h,cpp}` | order rows (`PlayRows::orderN/order`), four-part context, `TotalKinds`, `KindInRowOf`, `OrderRowOfPlay/Pos`, `OrderRowShown`, `PackPlayVote/UnpackPlayVote`, `PlayVoterDone` (order overload), `TallyOrderRow`, `PlayKindOrderLabel`, `SplitPlayLabel`, `kMaxPlayStageOptions` 19, `kMaxMessageBytes` 256 (D2.3 - D2.9) |
| `server/tf_map_vote_server.{h,cpp}` | `orderVotes`, order tiles in `EnterPlay`, `Counts`, `CountHumans`, `Close` (tally + log `TFVOTE gungame-order`), `TryVote` (`no-order-row`), `SendTo` (`PackPlayVote`, 256-byte buffer), `Outcome::gungameOrderVote`, test stages `gg-order`, `check order`, `dm-worst` |
| `server/gamerules/gamerules.h`, `multiplay_gamerules.cpp` | `ChangeLevel( ..., gungameOrderVote )` sets `tf_gungame_order_vote` for a voted map |
| `menu/tf_vote_menu.cpp` | order tiles (2 x 150 x 52 at y 670), visible with a Gun game or Random kind, new hint, `PlayPicks` with `UnpackPlayVote` |
| `game_shared/tf_handshake.{h,cpp}`, `server/tf_handshake_server.cpp` | optional key `sv_tf_gungame_order`, `Answer::gungameOrder`, `DisplayLabel` "(Gun game, Sequential)" (D2.11); default cvar texts 1.1.0 |
| `server/tf_gungame_server.cpp` | announcement "Sub game play: Gun game (Sequential)" (D2.13) |
| `game_shared/tf_version.h` | `kVersion` and `kMinClient` 1.1.0 (D2.12) |
| `TACTICAL_FORCE.md` | Create Server, vote, server list and version lines |

## Tests (test build)

New: `tf_create_server_selftest` `TestGunGameOrderRow`; `tf_map_vote_selftest` `TestOrderRows`, `TestPackPlayVote`, `TestPlayVoterDoneOrder`,
`TestTallyOrderRow`, `TestKindOrderLabel`, `TestPlayStageWorstCase19`, `TestMapStageLongLabel`; `tf_handshake_selftest` `TestGunGameOrderKey`;
`tf_server_list_selftest` `TestGunGameOrderFilter` and the 1.0.0 refusal; `tf_version_selftest` 1.0.0 too old; `tf_handshake_test` 2d and the 1.0.0 refusal;
`tf_test_mapvote gg-order`, `check order`.

## Existing tests touched (listed in the design, approved with R5 and R7)

`tf_map_vote_selftest`: option limits 15 -> 19 (wire, state text, `MaxOptionsFor`, `kMaxPlayStageOptions`), the context string, the Play stage `myVote` packing, the worst case
(replaced by `TestPlayStageWorstCase19`); `tf_test_mapvote dm-kind` (context, 19 options) and `dm-worst` (256 bytes); `tf_version_selftest` constants, range and texts 1.0.0 -> 1.1.0;
`tf_handshake_selftest` `TestCheckClient` texts; `tf_server_list_selftest` `VersionReason` texts and the `Ans` helper's `gungameOrder = -1` (the memset 0 would read Sequential);
`tf_handshake_test` published version texts. No other check is weakened.

## Database, environment variables

None. New cvars: `sv_tf_gungame_order` (server, published), `ui_tf_cs_gungame_order` (menu, archived). `tf_gungame_order_vote` (task 99) is now written by `ChangeLevel`.

## Evidence (short, test build)

Self-tests; Create Server screenshots (1600x900 and 1024x768, the row shown and hidden, 17 rows); the vote Play stage with the kind and order rows open; the Show stage label;
the server list label; a 1.0.0 client refused; a real-build smoke run. See `evidence.md`.
