# P15cd.1: TDM / FFA maps are de_, cs_, as_; the map vote offers the current map first: architecture design

- **Task:** P15cd.1 (`plans/2026-12-21_2026-12-25/p15cd1-map-vote-current-map/`). Derived from the human's requirement 1 (2026-12-22). Multiplayer only.
- **Depends on:** none. Independent of P15cd.2 to P15cd.4 (no shared file).
- **Branches:** fork `tf/p15cd1-map-vote-current-map` from the latest `tf-base-N` (tf-base-314 at writing); hl `features/p15cd1-map-vote-current-map`.
- **Status: BLOCKED — awaiting human confirmation** of the existing self-test changes listed below. They follow directly from the human's words
  (the old tests pin "TDM / FFA fit every map" and "the current map is left out"); nothing else is open.
- **Author:** architect agent, 2026-12-22. Code read at fork `8bfaca53` (tf-base-314). No production code.

## Goal

`tf_create_server::MapFits` lets Team Deathmatch and Free For All fit only de_, cs_, as_ maps, and `tf_map_vote::PickMaps` puts the current map first
whenever it fits the game play that won stage 1.

## Findings (code)

- One pure rule decides which map suits which game play: `tf_create_server::MapFits` (`game_shared/tf_create_server.cpp:263`). Today
  `TeamDeathmatch` and `FreeForAll` return `true` for every map. It is used by the Create Server form (`menu/tf_create_server_menu.cpp:314`), the vote's
  stage 1 (`tf_map_vote::PlayOptions`, `game_shared/tf_map_vote.cpp:100`) and stage 2 (`tf_map_vote::PickMaps`, line 117). Changing it once changes all
  three: no second list.
- `PickMaps` (`tf_map_vote.cpp:117-150`) drops the current map unless nothing else fits, shuffles, keeps 6, sorts by name. The server calls it in
  `EnterMap` (`server/tf_map_vote_server.cpp:214`) with `gpGlobals->mapname`; the menu (`menu/tf_vote_menu.cpp:268`) shows the options in the order
  received, so "first" on the wire is "first" on screen.
- The prefix test already exists: `tf_create_server::DefaultPlayFor` (de_ -> BombDefuse, as_ -> VipRounds, cs_ -> TeamRounds, fy_/aim_ ->
  MeleeTeamRounds, else Deathmatch).
- The next map with the vote off (`CHalfLifeMultiplay::ChangeLevel`, `tf_next_map::Choose`) keeps the current map's prefix, so a TDM / FFA match on a
  de_ / cs_ / as_ map stays on a suitable map: no change needed.

## Decisions

| # | Decision |
|---|---|
| D1.1 | `MapFits( TeamDeathmatch | FreeForAll, map )` = the map's `DefaultPlayFor` is `BombDefuse`, `VipRounds` or `TeamRounds` (the de_, as_, cs_ prefixes, letter case ignored). `Default` unchanged. Pure, both DLLs and the menu. |
| D1.2 | `PickMaps` keeps its signature. New order of the result: the current map (installed spelling) first when it fits `g`; then up to `kMaxMapOptions - 1` others chosen as today (seeded partial shuffle, sorted by name, letter case ignored). When the current map does not fit (or is not installed, or is longer than `kMaxNameChars` so not in `installedMaps`), up to `kMaxMapOptions` others as today. No duplicates (the current map is matched case-insensitively). |
| D1.3 | The tally is unchanged: a map-stage tie or "no votes" stays random among the options (`currentOption = -1` in `Close`). Making the current map win a tie was not asked. |
| D1.4 | The server is not made to refuse `+tf_mode ffa +map fy_x` from the console: evidence and dev runs use it. The form and the vote are where a player chooses, and both use `MapFits`. |
| D1.5 | No wire or menu change: the order travels in the existing TFVote option list. The `TFVOTE stage=map options=...` log line already shows the order. One extra field on that line: `current=<shown|absent>` (both builds). |

## Database changes / API changes / Environment variables

None (no database, no HTTP API, no new cvar or environment variable).

## Contract

```cpp
// game_shared/tf_create_server.h (comment updated)
bool MapFits( GamePlay g, const char *map );	// Default: de_ as_ cs_ fy_ aim_; TDM / FFA: de_ cs_ as_ (letter case of the prefix ignored); nullptr and "" fit nothing

// game_shared/tf_map_vote.h (comment updated, signature unchanged)
// up to kMaxMapOptions maps that fit g: the current map first when it fits (installed spelling), then others at random (seed) sorted by name (letter case ignored); no duplicates
std::vector<std::string> PickMaps( tf_create_server::GamePlay g, const std::vector<std::string> &installedMaps, const char *currentMap, unsigned seed );
```

## Files to change (fork `redplane/PrimeXT`)

- `game_shared/tf_create_server.cpp`, `.h`: `MapFits` (D1.1).
- `game_shared/tf_map_vote.cpp`, `.h`: `PickMaps` (D1.2).
- `server/tf_map_vote_server.cpp`: the `current=` field on the `TFVOTE stage=map` line (D1.5).
- `client/tf_create_server_selftest.cpp`, `client/tf_map_vote_selftest.cpp`: tests below.
- `game/primext/TACTICAL_FORCE.md`: one line in the Create Server / map vote section.
- hl: `game/primext` gitlink bump; this plan's `implementation-plan.md` and evidence.

## Tests to define

Client self-tests (test build, `tf_create_server_selftest` and `tf_map_vote_selftest` commands, pure, no engine):

- `TestMapFits` (`client/tf_create_server_selftest.cpp`): rows de_dust2_cz, DE_Nuke, cs_office, as_oilrig fit all three plays; fy_dust_c11, AIM_map fit
  Default only; crossfire, es_x, tf_arena fit nothing; "" and nullptr nothing; `GamePlay::Count` nothing.
- `TestPlayOptions` (`client/tf_map_vote_selftest.cpp`): the full list -> Default, TDM, FFA; `{ "fy_x", "aim_y" }` -> Default only; `{ "crossfire",
  "tf_arena" }` -> none; `{ "as_oilrig" }` -> all three; `{}` -> none.
- `TestPickMaps`: (a) TDM, current `de_dust2` installed, more than 6 fit -> 6 options, `[0] == "de_dust2"`, the other 5 sorted, de_dust2 not repeated;
  (b) current `DE_Dust2` (letter case) -> `[0]` is the installed spelling; (c) TDM, current `fy_iceworld` -> 6 options, none is fy_iceworld, all fit TDM;
  (d) Default, current `fy_iceworld` -> first; (e) only the current map fits -> exactly it; (f) current not installed -> 6 others; (g) nullptr / ""
  current -> 6 others; (h) fewer than 6 fit -> all of them, current first; (i) same seed same list, another seed another list (the 5 others); (j) no
  duplicates for `{ "a", "A", ... }`; (k) no maps -> none.

Existing tests that must change (the reason the task is BLOCKED):

| Test | Today | Change | Why |
|---|---|---|---|
| `TestMapFits` rows `fy_dust_c11`, `AIM_map`, `crossfire`, `es_x` and its message | TDM / FFA fit every map | TDM / FFA false for these rows; message "TDM and FFA de_ cs_ as_ only" | Requirement 1, first sentence |
| `TestPlayOptions` "no round map -> TDM, FFA" | crossfire / tf_arena give TDM and FFA | gives none | same |
| `TestPickMaps` "the current map is left out" | current excluded | current first | Requirement 1, second sentence |
| `TestPickMaps` "sorted by name" | the whole list sorted | the list after the first entry sorted | same |
| `TestPickMaps` "the current map alone is kept" | Default, `{de_dust2, crossfire}` | unchanged result, message reworded | wording only |

In-game evidence (test build, `scripts\run.bat`, `TF_LOADOUT_DIR` scratch):
1. Create Server: switch the game play Default / TDM / FFA; screenshots of the map list (TDM and FFA show only de_, cs_, as_ maps).
2. `+tf_mode tdm +map de_dust2_cz +maxplayers 4`, bots, end the match (`tf_test_mapvote start`), vote TDM: the map stage shows de_dust2_cz first
   (screenshot, `TFVOTE stage=map options=de_dust2_cz,... current=shown`).
3. `+tf_mode classic +map fy_iceworld` (or any fy_ map), end the match, vote TDM: fy_iceworld absent (`current=absent`); vote Default in a second run:
   fy_iceworld first.
4. Real-build smoke run of de_dust2_cz (quiet engine.log, no Host_Error).

## Done when

The self-tests above pass in the test build; the evidence shows both vote cases and the three form lists; x64 real and test builds are clean; the
real-build smoke run is clean; `TACTICAL_FORCE.md` names the TDM / FFA map rule.


## Resolved by the human (2026-12-22, "Approve all")

All questions of this design are resolved as proposed (the designed defaults stand), and the existing-test changes it lists are approved. Decided by the human 2026-12-22.
