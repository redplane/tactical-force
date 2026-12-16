# Architecture - sprint 2026-12-14 to 2026-12-18

Author: architect agent, 2026-12-13. Inputs: `p15ba-vip-assassination/goal.md` (approved 2026-12-13, 16 of 16 questions resolved), `features.md`
(F15ba.1 to F15ba.6) and the six `description.txt` files (product-owner owned, not edited). No production code here.

## Stack decision

Unchanged and binding (decided 2026-11-28): C++ PrimeXT game code (fork `redplane/PrimeXT`, submodule `game/primext`) on the stock Xash3D FWGS
engine, Windows x64, SP and MP. The menu is our `menu_amd64.dll` (fork `redplane/mainui_cpp` plus `game/primext/menu/`). No re-evaluation was requested
and none is needed: VIP assassination is game code (a game mode strategy, entities, HUD, bots) plus third-party assets reaching a dev install through
`scripts\import-dev-assets.bat`. **No engine change** and **no mainui change** (the TF loadout screen lives in `game/primext/menu/`).

## Entity model / database diagram

Not applicable: no database and no persistent data. The only new on-disk data is `content/tactical-force/data/players/vip.json` (the back-weapon
correction of the VIP player model, same schema as `sas.json`).

## Facts checked for this design (2026-12-13)

| Fact | Where checked |
|---|---|
| `as_oilrig.bsp` (BSP 30) holds `func_vip_safetyzone` (brush `*30`, bounds (1588 -492 -28) to (1656 -365 68)), one `info_vip_start` (144 104 -344), 15 `info_player_start` (Special Force), 21 `info_player_deathmatch` (Rebel), `trigger_hurt`, `func_ladder`, `func_water`, `func_door` + `func_button` (an elevator), `ambient_generic` x8, `cycler_sprite` `models/orange.mdl` (the helicopter) | entity lump of `C:\Games\Counter-Strike Condition Zero\cstrike\maps\as_oilrig.bsp` |
| Its 55 textures are all external: 27 in `halflife.wad`, 1 in `liquids.wad` (HL base, `D:\Games\valve`, read through `-rodir`), 27 in CZ `cstrike\tswad.wad`; the wad key also names `xeno.wad` (present in the HL base, no texture used); sky `blue` (`gfx\env\blue*.tga`, 6 files in CZ `cstrike`) | WAD directories parsed |
| The six ambient sounds (`ambience/wind2`, `drips`, `rocket_groan1..3`, `apache/ap_rotor4`) are NOT in `D:\Games\valve` (quarantined by P11k, groups `world` and `npcs`); copies exist in CZ `valve\sound` | `.tools\hl-quarantine` manifests |
| SyPB waypoint `Waypoints/as_oilrig.pwf` exists (99 428 bytes, PODWAY! v7, 487 nodes, 1 `kNodeGoal` node, number 82 at (1635 -490 0), inside the escape zone), SHA-256 `190e134f2fe187fd7570da33cae2832a616630e1163087c62ea9173627041b17`, repo licence Apache-2.0 | GitHub API + download to scratch |
| `models\player\vip\vip.mdl` (CZ): 111 sequences, the same names as `sas.mdl` (incl. `ref_aim_shielded`), 38 bones, **no `Bomb` bone** (like `sas.mdl`: the virtual Bomb + `data/players/<key>.json` correction applies) | studio header parsed |
| as_ maps today: `FromMapName` -> Classic + `Missing::Vip`; `func_vip_safetyzone` / `info_vip_start` have no entity class (the engine frees them at load) | `game_shared/tf_game_mode.cpp`, `server/` |
| Armour: `MAX_NORMAL_BATTERY` 100 (`server/weapons.h`), only `CBaseEntity::TakeArmor` clamps it; HL absorption (`ARMOR_RATIO` 0.2, `ARMOR_BONUS` 0.5); nothing in TF gives armour today; the HUD AC field is a placeholder 0 | `server/cbase.cpp`, `server/player.cpp`, `client/hud_panels_draw.cpp` |
| A loadout give goes through `TF_GiveNewItem` -> `DispatchTouch` -> `CanHavePlayerItem`, so a pickup refusal there would also refuse a server give | `server/player.cpp` |
| Bots never carry a shield (`BotMayCarry`, P15az.5 D12); the bot round primary strips HUD slot 1 (which holds the shield) and rolls a new one | `game_shared/weapons/tf_weapon_registry.h`, `server/bot/tf_bot_loadout_run.cpp` |
| Sniper weapons by registry class: AWP, AR-10, Dragunov, Scout = `WeaponClass::SniperRifle`; AUG A1 = `MarksmanRifle`, SG552 = `Rifle` | `tf_weapon_registry.cpp` |

## Module map (changes this sprint)

| Module | Where | Task | Change |
|---|---|---|---|
| `tf_game_mode` (pure) | `game_shared/tf_game_mode.{h,cpp}` | 1 | `Mode::VipAssassination = 5` ("vip-assassination"); as_ -> it; setting words `vip` / `as` / `assassination`; SP downgrade to Classic; `HasTeams`, `PlaysTeamRounds` true |
| `tf_round_rules` (pure) | `game_shared/tf_round_rules.{h,cpp}` | 2 | `Why::VipEscaped`, `VipAssassinated`, `VipNotEscaped` (appended); `enum class VipState`; `DecideVip` |
| `tf_vip_rules` (pure, new) | `game_shared/tf_vip_rules.{h,cpp}` | 1-4 | as_ map test, VIP pick, the kit table, the armour cap, the weapon ban (registry view and catalogue view) |
| `CVipMode` (new) | `server/gamerules/tf_vip_mode.{h,cpp}` | 1-5 | a `CTeamRoundModeBase` mode: elimination rounds (task 1), the VIP (task 2), restrictions (3), ban (4), messages (5), bot facts (6) |
| `CTeamRoundModeBase` | `server/gamerules/tf_team_round_mode.{h,cpp}` | 2 | two hooks: `OnRoundPrepare()` (before the respawns), `KeepsCarried( p )` (a bot survivor keeps his weapons) |
| `ITfGameMode` | `server/gamerules/tf_mode.h` | 2-4 | `IsVip`, `OnVipZoneTouch`, `AllowsDrop`, `AllowsWorldPickup`, `WeaponBanned` (defaults: no VIP, everything allowed) |
| VIP entities (new) | `server/entities/tf_vip_zone.cpp` | 1 | `func_vip_safetyzone` (trigger brush), `info_vip_start` (point) |
| `tf_vip_server` (new) | `server/tf_vip_server.{h,cpp}` | 2-4 | VIP model precache/apply, kit give under a grant scope, pickup refusal, ban filter of a spawn loadout |
| Loadout server | `server/tf_loadout_server.{h,cpp}` | 3, 4 | the VIP spawns with the kit; the ban clears banned slots of a non-VIP loadout; `TopUpReserve` made public |
| Player / items | `server/player.cpp`, `server/cbase.{h,cpp}`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `server/items.cpp`, gamerules | 3, 4 | armour cap per player; no drop and no pickup for the VIP; the ban refusal |
| Client HUD | `client/hud_msg.cpp`, `client/scoreboard.cpp`, `game_shared/tf_score_panel.cpp`, `client/hud.{h,cpp}` | 1, 5 | the team frames for mode 5; `TFVip` message; the scoreboard VIP marker |
| Loadout menu | `game/primext/menu/tf_loadout_menu.cpp`, `menu/tf_create_server_menu.cpp`, `client/tf_loadout_client.cpp` | 4 | banned weapons shown as unavailable in an as_ context (cvar `tf_loadout_ban`) |
| Create server | `game_shared/tf_create_server.{h,cpp}` | 1 | `DefaultPlay::VipRounds` "VIP assassination"; Rounds rows active on as_ |
| Bots | `game_shared/bot/tf_bot_vip.{h,cpp}` (new, pure), `game_shared/bot/tf_bot_types.h`, `game_shared/bot/tf_bot_combat.{h,cpp}`, `server/bot/tf_bot_mission_run.cpp`, `server/bot/tf_bot_map.{h,cpp}`, `server/bot/tf_bot_loadout_run.cpp`, `server/bot/tf_bot_perception.cpp`, `server/bot/tf_bot_brain.cpp` | 4, 6 | ban-aware round primary and pickups (4); the VIP mission: escape route, escort, VIP preferred as a target (6) |
| Self-tests (test build) | `client/tf_vip_selftest.cpp` (new) + existing selftests | 1-6 | see each design |
| Server test command (test build) | `server/tf_vip_test.cpp` (new) | 1-6 | `tf_test_vip <stage>`, `tf_dev_vip_draw` |
| Assets | hl `scripts\import-dev-assets.bat` | 1 | the as_oilrig unit, the VIP model row, the waypoint row (never committed) |
| Data | hl `content/tactical-force/data/players/vip.json` | 3 | the VIP model's back-weapon correction |

Protocol (network) additions: `TFMode` byte value 5 (task 1); user message **`TFVip`** (1 byte: the VIP's player index, 0 = none; task 5). The handshake
requires the same build on both sides (P15ax.5), so no compatibility branch.

Cvars: none new in the real game. Test build: `tf_dev_vip_draw` (server), `tf_dev_backcorr_model` (client). Client/menu cvar `tf_loadout_ban` (task 4,
not archived, both builds: it carries the map context to the menu, not a setting).

Environment variables: one new optional import variable, `TF_CZ_ROOT` (task 1). No secret.

## Cross-cutting rules applied

- **SP / MP parity.** VIP rounds are multiplayer only (goal Q11, the same recorded exception as bomb defuse 2026-12-03 and team rounds P15az.7):
  `Resolve` turns VipAssassination into Classic in single-player, so in SP an as_ map has no VIP, no ban and no escape; the entities stay inert. Every
  rule inside a round (weapons, damage, armour, the shield) stays the shared code. Each design's evidence includes the SP as_oilrig run.
- **Bots** are multiplayer only (human 2026-12-03).
- **Test build vs real game.** `tf_test_vip`, `tf_dev_vip_draw`, `tf_dev_backcorr_model` and `tf_vip_selftest` are `#ifdef TF_DEV_TESTS` only; the rules,
  the `TFVIP` / `TFROUND` log lines and the messages are in both builds.
- **Evidence runs:** test build in a worktree dist (never the human's `dist\x64`), `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`,
  `scripts\run.bat` (1600x900), the no-mouse-capture switch; every PR also gets a real-build smoke run (SP and MP as_oilrig, no `Host_Error`).
- **Assets:** CZ map, CZ VIP model, SyPB waypoint reach a dev install only through `scripts\import-dev-assets.bat`; nothing third-party is committed.
- **Anti-wallhack (P13q):** unchanged. `TFVip` carries a player index, never a position; no radar marker.
- **Engine submodule:** untouched.

## Tasks (dependency order)

| # | Task | Folder | Fork branch / hl branch | Status |
|---|---|---|---|---|
| 1 | F15ba.1 as_oilrig import, VIP mode resolution, zone entities | `p15ba1-as-oilrig-import/` | `tf/p15ba1-as-oilrig` / `features/p15ba1-as-oilrig` | READY: the 4 self-test changes (design 8.2) approved by the human 2026-12-13; OQ-1.1 resolved (default) |
| 2 | F15ba.2 VIP pick, escape, win rules | `p15ba2-vip-rounds/` | `tf/p15ba2-vip-rounds` / `features/p15ba2-vip-rounds` | READY (after 1) |
| 3 | F15ba.3 VIP kit and restrictions | `p15ba3-vip-equipment/` | `tf/p15ba3-vip-equipment` / `features/p15ba3-vip-equipment` | READY: OQ-3.1 to OQ-3.4 resolved by the human 2026-12-13 (defaults) |
| 4 | F15ba.4 weapon ban | `p15ba4-as-weapon-ban/` | `tf/p15ba4-as-weapon-ban` / `features/p15ba4-as-weapon-ban` | READY (after 2, 3); the D8 wiring line approved by the human 2026-12-13 |
| 5 | F15ba.5 HUD and scoreboard | `p15ba5-vip-hud/` | `tf/p15ba5-vip-hud` / `features/p15ba5-vip-hud` | READY (after 2; parallel to 3) |
| 6 | F15ba.6 bots play VIP rounds | `p15ba6-vip-bots/` | `tf/p15ba6-vip-bots` / `features/p15ba6-vip-bots` | READY (after 1-4) |

Each fork PR goes into `redplane/PrimeXT` `master`, is tagged `tf-base-N+1` (the latest today is `tf-base-211`), then an hl PR bumps the gitlink.

## Open questions for the human (all resolved 2026-12-13: the human approved every default, the four task-1 self-test changes, the task-4 D8 wiring line and the order 1 -> 2 -> 3 + 5 -> 4 -> 6)

| # | Task | Question | Proposed default | Resolution |
|---|---|---|---|---|
| OQ-1.1 | 1 | The six as_oilrig ambient sounds are HL sounds the P11k clean-up quarantined (groups `world`, `npcs`). Bring them back how? | Leave them out now (the map plays silent there, the engine logs the missing files) and make a follow-up task; restoring the whole `world` / `npcs` groups would undo the minimal valve folder, and importing the CZ copies goes against "restore, never re-import". The helicopter model `orange.mdl` (a CZ file, not HL) IS imported with the map. | RESOLVED 2026-12-13: default approved |
| OQ-3.1 | 3 | Tactical Force has no "shield + pistol held together" (the ballistic shield is its own Primary weapon with no gun, P15az.5). Q10 says "shield + Desert Eagle (held together)". | The VIP carries both as separate weapons and switches between them (shield in hand = no shooting; Deagle in hand = the shield on his back still stops hits from behind, P15az.6). He spawns with the Deagle in hand. A real one-hand shield + pistol hold is a separate feature (new models and animations). | RESOLVED 2026-12-13: default approved |
| OQ-3.2 | 3, 6 | P15az.5 D12 (human): a bot never carries a shield. Q8 / F15ba.6: a bot VIP gets the VIP kit. | A bot VIP gets the full kit including the shield; he never selects it (it stays on his back and protects it), so D12's reason ("it would not fight with only a shield") still holds. Every other bot keeps D12. | RESOLVED 2026-12-13: default approved |
| OQ-3.3 | 3 | Armour absorbs damage with the Half-Life rule (80 % of a hit goes to armour, 2 armour points per health point): a 200-armour VIP takes about 500 damage to kill (CS's rule, 50 %, would be about 200). | Keep the Half-Life rule (no change for anyone; nothing else has armour today). A balance change is its own task. | RESOLVED 2026-12-13: default approved |
| OQ-3.4 | 3, 5 | The HUD AC field is a placeholder (always 0). The VIP will not see his 200 armour. | Leave it (out of scope); a follow-up wires AC to the real armour. | RESOLVED 2026-12-13: default approved |
| OQ-4.1 | 4 | "Banned weapons are shown as unavailable and cannot be chosen for this map": loadouts are global profiles, edited only before joining. | In a game on an as_ map (and in the Loadouts screen opened from Create server with an as_ map) a banned weapon is marked "Not on as_ maps" and the server never gives it; before joining with an as_ map chosen, clicking a banned card is refused. From the main menu (no map) nothing is marked. | RESOLVED 2026-12-13: default approved |
| OQ-5.1 | 5 | A round lost on time (VIP alive, not escaped): extra text? | No extra text: the Rebels' mission images show it, as for every other non-VIP round end (F15ba.5 says "existing ... time-out message"). | RESOLVED 2026-12-13: default approved |

Assumption check (requested by the product-owner): **the VIP disconnecting or changing team mid-round ends the round as a Rebel win** does not conflict
with any answer (Q4 time-out and Q6 "no early end" both keep the VIP's fate deciding the round); it is implemented as "the VIP is gone = dead" (task 2, D4).

## Addendum 2026-12-17: P15by.1 (CZ maps with SyPB waypoints, de_crossfire retired, tf_ maps test-build only)

hl-only task (scripts and data, no fork, mainui or engine change). Design: `p15by1-cz-waypoint-maps/architecture-design.md`.
Module changes: `scripts/assets/cz_maps.py` + committed manifest `scripts/assets/cz-maps.tsv` (names and SHA-256 only) called by
`import-dev-assets.bat`; the P11k tool gains a `retire` scope directive and `--only-group`; new `scripts/install-test-maps.bat` with a test-map
store `.tools\testmaps\<arch>\maps` used by `build-game.bat` and `build-maps.bat`. Status: READY; the human approved OQ-1 to OQ-7 (defaults) on 2026-12-17.
