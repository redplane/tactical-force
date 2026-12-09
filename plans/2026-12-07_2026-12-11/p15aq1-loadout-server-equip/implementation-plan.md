# P15aq.1 implementation plan: the server equips a human with their chosen loadout

- **Task:** `plans/2026-12-07_2026-12-11/p15aq1-loadout-server-equip/` (description.txt, architecture-design.md, goal `../p15aq-inventory-loadouts/goal.md`).
- **Phase:** PLAN ONLY. No code, no branch, no PR until the human approves this plan.
- **Decisions treated as approved (human, 2026-12-09, "Approve"):** NQ-1 (human spawn order: strip, `game_player_equip`, then loadout; a loadout weapon replaces a map item in the same slot, removed never dropped; an empty loadout slot keeps the map item), NQ-2 (`%APPDATA%\TacticalForce\loadouts.json`, `TF_LOADOUT_DIR` overrides), NQ-3 (no engine edit), NQ-5 (every bomb-defuse round start strips and re-gives the loadout to every human, survivors included; bots unchanged; the C4 is handed out after the loadouts), the new rule "new weapon -> loadout catalogue row" (`TestLoadoutCatalogueCoversRegistry`), and evidence runs set `TF_LOADOUT_DIR`.
- **Design reference:** every signature and rule below is the one in `architecture-design.md` sections 3 and 4; this plan does not change it.

## 1. Branch / PR plan

1. Fork `redplane/PrimeXT`: branch `tf/p15aq1-loadout-equip` from the latest `tf-base-N` tag at start (172 today; re-check). Work in a **git worktree** of `hl` with its own `dist` (never the user's `dist\x64`; never kill the user's game). PR into the fork `master` (ready for review), merge, tag `tf-base-N+1`. Game-code commits carry no `Backport-of` trailer (new work).
2. `hl`: branch `features/p15aq1-loadout-equip` from `main`; PR bumps the `game/primext` gitlink, adds `evidence/`, this plan, the `run.bat` comment and the wiring text (section 2.3). Base `main` (no unmerged dependency; the P15aq.2 / .3 task folders are untracked planning only).
3. Commit trailer `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; PR bodies end with the Claude Code line.

## 2. Changes

### 2.1 Fork `game/primext` (exact paths)

New:
- `game_shared/tf_loadout_choice.h`, `game_shared/tf_loadout_choice.cpp`: pure catalogue (19 rows: 14 primary, 3 secondary, M61 explosive, flashbang flash; no melee), `ParseWire`, `BuildWire`, `RejectName`, `MalformedName`, key `_tfl`, limits (version 1, 63 chars, 16-char token).
- `game_shared/tf_loadout_profile.h`, `game_shared/tf_loadout_profile.cpp`: profile file model (rapidjson, `std::string`): `ParseJson`, `ToJson`, `Directory` (`TF_LOADOUT_DIR` else `%APPDATA%\TacticalForce`), `LoadFile`, `SaveFile` (tmp then replace), profile and loadout operations, `PlaceWeapon`, `ClearSlot`, `LoadoutMarks`, `WireForSelected`.
- `server/tf_loadout_server.h`, `server/tf_loadout_server.cpp`: `OnUserInfo`, `PlayerSpawn`, `Equip`, `Strip`, `Give`, `TF_GiveLoadoutItem`, `OnRestore`, notices, log lines with the burst limiter (`kLogBurst` 4 per `kLogWindow` 10 s, then `suppressed=<n>`).
- `client/tf_loadout_client.h`, `client/tf_loadout_client.cpp`: registers cvar `_tfl` (`FCVAR_USERINFO`, not archived) in `HUD_Init`, loads the profile, sets `_tfl` to `WireForSelected`; console line when the file cannot be read; test-build-only (`#ifdef TF_DEV_TESTS`) commands `tf_dev_loadout_show`, `_profile <name>`, `_select <1-3>`, `_set <1-3> <slot> <classname|->`, `_wire "<raw>"`.
- `client/tf_loadout_selftest.cpp`: command `tf_loadout_selftest` (test build).

Changed:
- `server/player.h`, `server/player.cpp`: new members (`m_vecTfSpawnPoint`, `m_fTfHasSpawnPoint` in DATADESC; `m_fTfAttacked` in DATADESC per design; raw string, parsed loadout, notice and log-limiter fields not saved); restore hook calls `OnRestore` (clears `m_fTfHasSpawnPoint`); comment on `TF_GiveDefaultLoadout`: bots only.
- `server/gamerules/singleplay_gamerules.cpp` (`CHalfLifeRules::PlayerSpawn`) and `server/gamerules/multiplay_gamerules.cpp` (`CHalfLifeMultiplay::PlayerSpawn`): both call the one `tf_loadout_server::PlayerSpawn` in place of `TF_GiveDefaultLoadout` (bots keep today's path inside it, MP keeps `OnBotSpawn`). SP/MP parity: one function, not two copies.
- `server/gamerules/tf_mode.cpp` (`CBombDefuseMode`): `SkipSpawnLoadout` true only for a bot survivor; `RespawnSurvivor` ammo copy-back and re-deploy only for a bot (a human survivor takes the plain respawn and is re-equipped by `PlayerSpawn`); `StartRound` order kept (StripC4, respawns, C4 to one random Rebel after every `Equip`, `OnRoundStart`).
- `server/client.cpp`: `ClientUserInfoChanged` calls `OnUserInfo( pl, value, "userinfo" )` (first value is also read from the info buffer at spawn, `pfnGetInfoKeyBuffer`).
- `server/game.cpp`: `tf_test_loadout <client#> <stage>` (test build).
- `server/CMakeLists.txt`, `client/CMakeLists.txt`: new sources; `client/hud.cpp`: init call and `tf_loadout_selftest` registration (like `tf_grenade_selftest`).
- `TACTICAL_FORCE.md`: new "Loadouts (P15aq)" section (wire, catalogue, equip order, logs, `TF_LOADOUT_DIR`, the new-weapon rule); lines 113, 252, 1297, 1481 (every spawn gives the USP) now say "bots".

Not changed: engine, `tf_loadout::DefaultLoadout` data (stays as the bot loadout), `tf_weapon_registry`, ammo table, FGD (no weapon is added, so no FGD change), the menu (P15aq.2), the B change (P15aq.3).

### 2.2 Equip behaviour summary (what the code must do)

- Human spawn: record spawn point, clear `m_fTfAttacked`, refresh cached loadout from the info buffer, then `Equip`: Strip (cancel pending switch and drop key, abort C4 plant, holster active item so a pulled pin becomes safe, never `TF_ReleaseLiveGrenade`; remove every item but the C4 with `RemovePlayerItem` + `Kill`; zero ammo except the C4's; send `CurWeapon 0`) -> `game_player_equip` -> Give (Primary, Secondary, Explosive, Flash; replace a map item in that slot; top up the ammo type to `maxCarry`; shared `45acp` not doubled) -> select (primary, secondary, M61, flashbang, kept C4, nothing; first draw `draw_initial`) -> `TFLOADOUT` lines and pending notices.
- Bots: unchanged path, no `TFLOADOUT equip` line.
- Empty loadout or no profile: nothing given, no USP for humans.
- SP level change / loaded save: no `Spawn`, nothing stripped (OQ-E).

### 2.3 `hl` repo

- `scripts\run.bat`: header comment documents `TF_LOADOUT_DIR` (variable passes through the environment; no logic change).
- Wiring text, kept identical in `CLAUDE.md` and the three agent files under `.claude/agents/` (product-owner, architect, developer): new rule "New weapon -> add a loadout catalogue row in `tf_loadout_choice` (`TestLoadoutCatalogueCoversRegistry` fails without it)" and "evidence runs set `TF_LOADOUT_DIR` to a scratch folder". Authorised by the human's approval of the design; applied in the hl PR.
- `plans/.../evidence/` (logs, screenshots), this plan.

## 3. Test cases

### 3.1 Client suite `tf_loadout_selftest` (test build; run in the SP and MP client alike, it is pure)

| Test | Cases |
|---|---|
| `TestLoadoutCatalogue` | 19 rows; per slot 14 / 3 / 0 / 1 / 1; class names in registry; slot equals `ItemInfo.iSlot` (0, 1) and grenade slot (M61 1 = Explosive, flashbang 2 = Flash); token = class minus `weapon_`; display names unique and non-empty; no Equipment/Tool or dev class |
| `TestLoadoutCatalogueCoversRegistry` | every non-dev registry row of class Pistol, Shotgun, Rifle, MarksmanRifle, SniperRifle, SubmachineGun, Grenade has a row; the C4 has none |
| `TestLoadoutWireParse` | valid full; partial; `""` and nullptr (empty, malformed None); `1,,,,,`; wrong slot (glock17 primary, m61 in flash, flashbang in explosive); unknown (`xyz`, `AK47`, 17-char token); not-choosable (`c4`, test build `devgrenade1`, `meter`); melee non-empty (melee-locked, rest kept); malformed too-long (64 chars), 5 fields, 7 fields, version 2; token sanitising |
| `TestLoadoutWireRoundTrip` | `BuildWire` then `ParseWire` for every row; longest real combination <= 63; too-small buffer returns -1 |
| `TestLoadoutUserInfoKey` | key starts with `_`; key + longest value fits `MAX_KV_SIZE` 128 |
| `TestLoadoutFullCarry` | every row: ammo type resolves, `maxCarry > 0`; M61 and flashbang 2; MAC-10 and USP same type |
| `TestLoadoutProfileJson` | valid; Missing; garbage Unreadable; format 2 NewerFormat; 11 profiles -> 10 kept, dropped 1; duplicate name dropped; `selectedLoadout` 0 / 4 -> 1; unknown selected profile -> first; unknown class kept in store, absent from wire; `ToJson`/`ParseJson` round trip |
| `TestLoadoutProfileOps` | create: empty, 25 chars, duplicate in other case, bad char, 11th (right `NameCheck` each); rename own name other case allowed; delete selected (next, previous, none); `PlaceWeapon` each row into its slot and replacing; `weapon_c4` NotChoosable; no profile NoProfile; `ClearSlot`; `LoadoutMarks` bits (same weapon in loadouts 1 and 3); `WireForSelected` |

### 3.2 Server test `tf_test_loadout <client#> <stage>` (test build; line `TFLOADOUTTEST <single-player|multiplayer> <stage>: ok|FAIL <why>`), each stage run in **SP and MP** (the bomb-defuse stages MP only, as there are no SP rounds)

`full` (AK-47 / Glock 17 / M61 / flashbang: 4 items, AK in hand, reserves at `maxCarry`, 2 + 2 grenades); `partial` (empty secondary); `empty` (nothing carried, no USP); `strip` (picked-up M4A1 and Colt Python gone, no weapon box counted); `shared` (MAC-10 + USP: `45acp` = `maxCarry`); `pin` (pulled M61 pin, respawn: no live `CPlayerGrenade`, `TF_LiveGrenadeCount` unchanged); `c4` (C4 kept through `Equip`); `reject` (`1,glock17,ak47,,flashbang,m61`: nothing for the 4, 4 notices); `malformed` (64 chars: empty, one line); `spam` (100 alternating `OnUserInfo`: no crash, at most `kLogBurst` lines plus a `suppressed=` line, last value kept); `bot` (MP: today's weapons, no equip line); `round` (bomb defuse, `tf_dev_round_restart`, rounds 1 and 2: surviving human with a picked-up M4A1 and spent ammo re-equipped: M4A1 gone, no weapon box, loadout with full reserves; dead human same; a human who changed `_tfl` mid-round gets the new loadout); `round-c4` (the new Rebel carrier holds exactly one C4 plus his loadout; previous carrier none); `round-bot` (surviving bot keeps weapons, rolled primary as today, no equip line). Additional stages I will add beyond the design, to meet the description's edge cases: `mid-action` (mid-reload / drop key held at round start: cancelled, nothing dropped), `nomap-equip` vs `map-equip` (NQ-1: a map `game_player_equip` item in the same slot is replaced, an empty slot keeps the map item), `spectator` (a dead or spectating human is not equipped until spawn), `restore` (SP save load / level change keeps what is carried).

### 3.3 Existing tests touched

None to change (design 5.3). `tf_loadout::DefaultLoadout` stays, so the checks at `client/tf_weapons_selftest.cpp` lines ~252 and ~1791 keep passing. I will grep the self-tests and scripted runs for any that rely on a human spawning with the USP; if one is found, I stop and report it (task goes BLOCKED awaiting the human) before changing it.

### 3.4 Verification runs

- `scripts\build-game.bat x64 test` and `scripts\build-game.bat x64` both clean, in the worktree dist.
- Test-build evidence (`TF_EXPECT_KIND=test`, `run.bat` 1600x900, `TF_NO_MOUSE=1`, no focus steal, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`): SP map and MP listen server (`+maxplayers 4`) with a second client: full, partial, empty, strip, shared, reject with their `TFLOADOUT` lines; a game restart showing the same loadout sent; TDM and FFA match restarts; a bomb-defuse round restart re-equipping a surviving human who picked up a weapon (screenshots before / after, no weapon box) and a dead one; the C4 carrier; a surviving bot; HUD screenshots with a full and an empty loadout; userinfo length logged once; an SP first spawn that already has the loadout. Screenshots checked against the log before they are relayed.
- Real-build smoke run: SP spawn with a profile, the `TFLOADOUT recv` and `equip` lines, listen server with a second client, no `Host_Error`. Evidence goes into `p15aq1-loadout-server-equip/evidence/` (small files only, no large screenshots committed).
- No automated suite, no lint step; coverage is by the self-tests above (every branch of `ParseWire`, `ParseJson`, `Equip` stages listed).

## 4. Database / environment / API

- Database diagram: not applicable.
- New environment variable `TF_LOADOUT_DIR` (optional; default `%APPDATA%\TacticalForce`; example `D:\big-projects\hl\.tools\loadout`; not a secret). Documented in `TACTICAL_FORCE.md` and the `run.bat` header; this repo has no `.env.example`/README env table to extend, so I will add a row to the README build/run section if one exists.
- Game protocol: userinfo key `_tfl` (no HTTP API).

## 5. Risks to watch (from the design)

- Userinfo size (256 bytes): evidence logs the length; if the engine refuses the key, I stop and report (fallback would be a client command, not built).
- SP first-spawn timing: evidence must show the loadout on the first spawn.
- Map `game_player_equip`: NQ-1 rules above.

## 6. Needs the human's decision

Nothing blocks the plan. Two small items for confirmation:
1. I propose the four extra server-test stages (`mid-action`, `map-equip`, `spectator`, `restore`) beyond the design's list, because the description's edge cases need them; say if you want them dropped.
2. The wiring edit to `CLAUDE.md` and the three agent files (new-weapon -> catalogue row; evidence sets `TF_LOADOUT_DIR`) is planned inside the hl PR; confirm it goes in this PR and not a separate one.

## 7. Implementation notes (added when the plan was carried out, 2026-12-09)

Approved by the human 2026-12-09 ("approve"; the four extra stages stay; the wiring rules go in this task's hl PR). Design update followed: `m_fTfAttacked` is `m_fTfWeaponUsed` (stored and reset at spawn only).

Deviations from the plan, none changing behaviour or the design:
- **Server tests live in `server/tf_loadout_test.cpp`** (test build only), registered from `game.cpp`, not inside `game.cpp`.
- **`TestLoadoutFullCarry` is split:** the ammo-table half (M61 and flashbang carry 2, `45acp` has a reserve) is in the client suite; the half that needs `ItemInfo` (every catalogue row's HUD slot, ammo type and `maxCarry`; MAC-10 and USP share a type) is the server stage `carry`, because the client's `ItemInfoArray` is not filled at the main menu. The client's catalogue check uses the registry `WeaponClass` (pistol = secondary, grenade = grenade slot) instead of `ItemInfo.iSlot`.
- **A real client's userinfo wins over a test's `SetWire`:** a spawn re-reads the info buffer (design 3.4), and the second human client re-sends its own `_tfl`. The stages that override the loadout therefore run on the host (client 1); the second client is checked with a new stage `own` (it carries exactly what its own profile file sent: AWP / HK USP / flashbang, while the host carries AK-47 / Glock 17 / M61 / flashbang).
- **Bots are ignored by `OnUserInfo`** (a bot has no loadout; its empty userinfo would only add a log line). The `c4` stage skips (not fails) a player who is not a Rebel.
- **Extra test stages as approved:** `mid-action`, `map-equip`, `spectator`, `restore`, plus `own`.
- **Dev-install setup for the evidence worktree** (`D:\big-projects\hl-p15aq1`, its own `dist\x64`, scratch `TF_LOADOUT_DIR` folders under `.tools\`): engine built with `build-engine.bat x64`; game content copied read-only from the main `dist\x64\tactical-force`; the main dist and the human's game were never touched.

Results: see `evidence/` (`log-sp.txt`, `log-mp.txt`, `log-mpbomb.txt`, `log-selftests.txt`, `real-build-sp-smoke.txt`, `real-build-mp-smoke.txt`, the `.cfg` scripts that drove them, four small screenshots).
