# P15cs.5 implementation plan

Approved by the human under the standing authorisation ("Do it, I only care about the final result"); implemented per `architecture-design.md`.

## Changes (fork `tf/p15cs5-nemesis-menus` from `tf-base-444`)
- `game_shared/tf_zombie_type.cpp`: `RoundKindFor( Mix )` one third each (Classic < 1/3, Survivor < 2/3, else Nemesis; NaN Classic).
- `game_shared/tf_map_vote.{h,cpp}`: `PlayKindCount( playCount, optionCount )` (1..kZombieKinds kinds, else 0).
- `menu/tf_vote_menu.cpp`: `KindStart` uses `PlayKindCount`; the kind row is as wide as the kinds the server sent; hint names Nemesis.
- `server/tf_map_vote_server.cpp`: test stages `zombie-kind` (Nemesis pick, PlayKindCount, label), `zombie-mix-thirds`.
- Create Server: no code change (the switch lists every `ZombieType`; 4 segments fit the 500-unit control, checked by screenshot).
- `TACTICAL_FORCE.md`: Mix thirds, the P15cs.5 paragraph. hl: the gitlink only.

## Tests
`TestRoundKindFor` (changed, authorised), `tf_nemesis_selftest` Mix line (changed), `tf_map_vote_selftest` (Nemesis tally, tie, PlayKindCount, label), `TestZombieTypeRow` (Nemesis), `TestZombieTypeKey` (nemesis), `TestZombieTypeFilter` (Nemesis server), `tf_test_mapvote zombie-kind` / `zombie-mix-thirds`.

## DB / env vars / FGD
None. No weapon added.

## Additions made while implementing
- `menu/tf_create_server_menu.cpp`: the dev `click zombietype:<n>` helper handles 4 segments.
- `menu/tf_join_server_menu.cpp`: Mode column 0.24 -> 0.385, Name 0.29, Map 0.22, table x 290 -> 270 and width 720 -> 730 (the Mode text was cut to "Zombie (Ne...").
Fork PR #446, tag tf-base-445.
