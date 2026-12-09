# P15as.5: fy_ and aim_ maps give only the melee weapon of the loadout, SP and MP, every mode: architecture design

- **Task:** P15as.5 (`plans/2026-12-07_2026-12-11/p15as5-fy-aim-melee-only/`). Feature: F15as.5 (P15as melee weapons).
  Goal: `../p15as-melee-knife/goal.md` (approved 2026-12-09; Q13 answered: map name prefix, case-insensitive, always on, no setting).
- **Depends on:** P15as.3 (the knife in every loadout, the effective loadout in `Equip`, bots carry the knife). Built after P15as.4 so the evidence
  shows bots knifing (not a code dependency).
- **Branches:** fork `tf/p15as5-melee-only-maps` from the latest `tf-base-N`; hl `features/p15as5-melee-only-maps`.
- **Status: READY** (after P15as.3). No existing test changes (the rule is new; every existing evidence map without the prefix behaves as before).
- **Author:** architect agent, 2026-12-09. No production code.

## 0. Decisions

| # | Point | Decision | Who |
|---|---|---|---|
| D1 | Which name is classified | The engine's map name (`gpGlobals->mapname`), reduced to its base name (anything after the last `/` or `\`, without a trailing `.bsp`), then the prefix `fy_` or `aim_` compared case-insensitively. | architect (the description's edge case) |
| D2 | Where the rule applies | In the one place every human gets his loadout (`tf_loadout_server::Equip`: spawn, new game, bomb-defuse round, B change) and the one place a bot gets its spawn weapons (`TF_GiveDefaultLoadout`, `GiveRolledPrimary`). A single function decides (`tf_map_loadout::RuleForMap`), so SP, MP and every mode follow it. | architect |
| D3 | A test-build way to force the rule | A test-build cvar `tf_dev_melee_only` (-1 auto from the map name, default; 0 full loadout; 1 melee only), so the bomb-defuse round re-equip is shown on a map that has bomb sites. The real game has no setting (Q13 (e)). | architect |
| D4 | Bomb-defuse survivor bots | Unchanged P15aq / P15o rule: a surviving bot keeps what it carries between rounds (a human is re-equipped every round). On a melee-only map no bot gets a new rolled primary or the USP. | architect (bots keep their own spawn rule, NQ-5) |

## 1. Goal

On a map whose name starts with `fy_` or `aim_` (any letter case), every human and every bot spawns with only the melee weapon of its loadout (today the
knife), in hand, no ammo; the floor, the armoury and the map's own items stay; every other map gives the full loadout; SP and MP, every mode, always on.

## 2. Database, API, environment

- **Database changes:** none. **API changes:** none.
- **Environment variables:** none. Test-build console variable (not an environment variable): `tf_dev_melee_only` (float, default -1, values -1 / 0 /
  1, registered only under `TF_DEV_TESTS` in the server DLL; any other value reads as -1).

## 3. Design

### 3.1 Pure rule (new, `game_shared/weapons/tf_map_loadout.{h,cpp}`; both DLLs, so the client self-test runs it)

```cpp
namespace tf_map_loadout
{
enum class MapRule : unsigned char { FullLoadout = 0, MeleeOnly };
MapRule RuleForMap( const char *mapName );		// D1; nullptr or "" -> FullLoadout
MapRule Override( MapRule fromName, int devValue );	// devValue 0 -> FullLoadout, 1 -> MeleeOnly, anything else -> fromName
bool SlotGiven( MapRule r, tf_loadout_choice::Slot s );	// MeleeOnly -> only Slot::Melee; FullLoadout -> every slot
void Apply( MapRule r, tf_loadout_choice::Loadout &l );	// clears every slot SlotGiven refuses
bool BotItemGiven( MapRule r, bool isMeleeWeapon );	// the bot default loadout: MeleeOnly -> melee only
const char *RuleName( MapRule r );			// "full", "melee-only"; "" out of range
}
```

### 3.2 Humans (`server/tf_loadout_server.cpp`)

- `MapRule CurrentMapRule()` (server): `RuleForMap( STRING( gpGlobals->mapname ))`, then `Override( ..., tf_dev_melee_only )` in the test build.
- `Equip`: after the P15as.3 effective loadout (`FillDefaultMelee`), `tf_map_loadout::Apply( CurrentMapRule(), loadout )`, then give and select as
  today; with only the melee slot left, the knife is given and put in hand, no `TopUpAmmo` runs, and the strip already cleared every ammo count. The
  `TFLOADOUT equip` line gains `map-rule=<full|melee-only>`. The map's `game_player_equip` is still touched (Q13 (b): map-placed items work as on any
  map); a map item in the Melee slot is replaced by the loadout's melee weapon (P15as.3).
- Every path already goes through `Equip`: first spawn and respawn (`PlayerSpawn`, both rules classes), a new game / map / match restart (they respawn),
  the bomb-defuse round re-equip (`SetSpawnReason( "round" )` then the respawn), the B change (`Apply` -> `Equip( "change" )`, under P15aq.3's rules).
  A level change or a loaded save is not a spawn (`OnRestore`): the player keeps what he carries (P15aq).
- The bomb-defuse C4 is handed out by the mode after `Equip` and survives the strip (unchanged).
- Once per map, at the first `Equip` (or at map start), the server logs `TFLOADOUT map-rule map=<name> rule=<rule> source=<name|dev>` (both builds).

### 3.3 Bots

- `TF_GiveDefaultLoadout` (`server/player.cpp`): an item is given only when `BotItemGiven( CurrentMapRule(), registry class == Melee )`, so on a
  melee-only map a bot gets the knife and no USP.
- `CTfBot::GiveRolledPrimary` (`server/bot/tf_bot_loadout_run.cpp`, the one function the bot spawn, the bot add and the round start call): on a
  melee-only map it gives nothing and logs `TFBOT loadout slot=<n> skipped why=melee-only-map`.
- Bots pick up weapons from the floor and the armoury with their existing rules; P15as.4 makes them fight with the knife until then.

### 3.4 What stays available

Weapons on the floor, `armoury_entity` items (the map filter keeps TF items) and map-placed weapons are not touched by this rule: it only changes what
the spawn gives.

## 4. Files to create / change

Fork: `game_shared/weapons/tf_map_loadout.{h,cpp}` (new), `server/tf_loadout_server.{h,cpp}` (`CurrentMapRule`, `Equip`, the log, the dev cvar
registration under `TF_DEV_TESTS`), `server/player.cpp` (`TF_GiveDefaultLoadout`), `server/bot/tf_bot_loadout_run.cpp`, `client/tf_loadout_selftest.cpp`,
`server/tf_loadout_test.cpp`, `TACTICAL_FORCE.md`. hl: `CLAUDE.md` + the three wiring blocks (section 6), plan, evidence.

## 5. Tests to define

### 5.1 New (test build only)

**`client/tf_loadout_selftest.cpp`, `TestMapRule`:**
- `RuleForMap`: `fy_dust_c11`, `FY_x`, `Fy_X`, `aim_map`, `Aim_map`, `AIM_AWP`, `fy_` -> MeleeOnly; `de_dust2_cz`, `cs_office`, `dust`, `fy`, `aim`,
  `fyx_map`, `aimx`, `de_fy_x`, `x_aim_y`, `afy_x` -> FullLoadout; `maps/fy_x.bsp`, `maps\aim_x.bsp`, `fy_x.BSP` -> MeleeOnly;
  `c:/game/maps/de_x.bsp` -> FullLoadout; `""` and nullptr -> FullLoadout.
- `Override`: -1 / 2 / -5 keep the name's rule; 0 -> FullLoadout; 1 -> MeleeOnly.
- `SlotGiven` and `Apply`: a full loadout under MeleeOnly keeps only the knife; under FullLoadout unchanged; an empty loadout stays empty (the server's
  `FillDefaultMelee` runs before, P15as.3).
- `BotItemGiven`: MeleeOnly gives the knife and not the USP; FullLoadout gives both. `RuleName` for both and out of range.

**`server/tf_loadout_test.cpp`, new stages of `tf_test_loadout`** (SP and MP; `TFLOADOUTTEST ... ok|FAIL`):
- `melee-map-full`: on `fy_dust_c11` with the wire `1,ak47,glock17,knife,m61,flashbang`: only the knife, in hand, every ammo count 0,
  `map-rule=melee-only` in the equip line.
- `melee-map-respawn`: carrying picked-up weapons (give an AWP and an M61), respawn: stripped (no weapon box appears), only the knife.
- `melee-map-pickup`: after the spawn, a weapon on the floor (a dropped AK-47) and the map's armoury item can be picked up (carried afterwards).
- `melee-map-change`: B change to another loadout: only its melee weapon is given (P15aq.3 rules: allowed only before a weapon action and near the
  spawn point).
- `melee-map-round` (MP, bomb defuse): with `tf_dev_melee_only 1` on a bomb-defuse map (`de_dust2_cz`): at a round start every human gets only the
  knife; the Rebel carrying the C4 keeps it.
- `melee-map-bot` (MP): a bot spawning on `fy_dust_c11` has only the knife (no USP, no rolled primary; the `skipped why=melee-only-map` line).
- `melee-map-off`: `tf_dev_melee_only 0` on `fy_dust_c11`: the full loadout.
- `full-map`: on `de_dust2_cz` (auto): the full loadout plus the knife (the rule is limited to the prefixes).

### 5.2 Existing tests that change

None. Existing evidence maps (`de_dust2_cz` and the other non-prefixed maps) keep the full loadout. If an existing P15aq evidence script happens to run
on `fy_dust_c11`, it must move to a non-prefixed map or set `tf_dev_melee_only 0`; the developer checks the P15aq evidence scripts before merging.

### 5.3 Evidence (test build, `TF_LOADOUT_DIR` scratch with a full loadout, `run.bat` 1600x900, no mouse capture)

- SP: `+map fy_dust_c11`: the knife only in hand (screenshot and the equip line), pick up an armoury weapon; then a new game with `map de_dust2_cz`
  in the same session: the full loadout plus the knife.
- MP (listen server `+maxplayers 4`, bots): `fy_dust_c11`: the human and the bots spawn knife-only, a bot knifes the human (P15as.4), a respawn while
  carrying a picked-up weapon gives the knife only, a B change gives only the melee weapon; the bomb-defuse round re-equip with `tf_dev_melee_only 1`;
  then `de_dust2_cz` in the same run: the full loadout.
- Real-build smoke run: a knife-only spawn on `fy_dust_c11` and a full spawn on `de_dust2_cz`, the `TFLOADOUT map-rule` and `equip` lines, no
  `Host_Error`. (`fy_dust_c11` in `dist` is hand-edited by the human: an import hash mismatch is expected and the map is never overwritten.)

## 6. Wiring text to add (CLAUDE.md and the three agent wiring blocks, identical)

Append to the loadout rule: "On a map whose name starts with `fy_` or `aim_` (any letter case; P15as.5) every human and bot spawns with only the melee
weapon of the loadout (no primary, secondary, grenades or ammo); always on, no server setting. An evidence run that needs the full loadout on such a map
sets the test-build cvar `tf_dev_melee_only 0`."

## 7. Done when

Fork PR merged and tagged, hl gitlink bumped; both builds compile; `TestMapRule` and the new `tf_test_loadout` stages pass in SP and MP; the evidence of
5.3 is attached (a full loadout reduced to the knife, a respawn while carrying picked-up weapons, a pick-up after the spawn, a B change, a round
re-equip, a bot spawning knife-only, the full loadout on `de_dust2_cz` in the same run); the real-build smoke run is clean; `TACTICAL_FORCE.md`,
CLAUDE.md and the wiring blocks updated.
