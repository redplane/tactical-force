# P15bv.2: implementation plan (developer, 2026-12-16)

Design: `architecture-design.md` (D1 to D11), confirmed on the human's defaults of 2026-12-16 (see "Resolved questions" in each design file).

## Branches / PRs
- Worktree `D:\big-projects\hl\.claude\worktrees\agent-a6dff1a891075b95c`; hl branch `features/p15bv2-loadout-armor` from `origin/main` (dd4143a), `game/primext` at `tf-base-258`.
- Fork `redplane/PrimeXT`: `tf/p15bv2-loadout-armor` from `tf-base-258`, PR into `master`, merge, tag `tf-base-259`.
- hl PR (base `main`): gitlink bump to `tf-base-259`, this plan, evidence, and the question-resolution edits in the p15bv2..5 description / design files. Not draft; merge after tests pass (merge authorization).
- No mainui, engine or content change. No database, no new env var or cvar.

## Changes (all under `game/primext/` unless noted)
1. `game_shared/tf_loadout_choice.{h,cpp}`: `Slot::Armor` (kSlotCount 6), `SlotName`/`SlotLabel`; two catalogue rows (`item_kevlar`/`kevlar`/"Kevlar", `item_assaultsuit`/`assaultsuit`/"Kevlar + Helmet"); `ArmorKind`, `ArmorOf`, `ArmorKindOfClassname`, `ArmorKindName`, `IsArmorChoice`, `kSpawnArmour` 100; wire v2 (`kWireVersion` 2, `kMinWireVersion` 1, `WireFieldCount`), `ParseWire` accepts v1 (6 fields) and v2 (7), armour field validated as Armor row (`WrongSlot` / `Unknown`, never `NotChoosable`); `BuildWire` writes v2; `Filter::Equipment` (kFilterCount 6), label "Equipment".
2. `game_shared/tf_loadout_profile.cpp`: verify only (generic slot loop reads/writes `"armor"`); change only if the loop turns out not to cover it.
3. `game_shared/weapons/tf_map_loadout.cpp`: `SlotGiven( MeleeOnly, s )` = Melee or Armor.
4. `server/tf_loadout_server.{h,cpp}`: `Give` skips Armor; `ApplyArmour( pl, kind )` (armorvalue = min( 100, ArmourCap() ), kind; None -> 0); `Equip` calls it (so spawn and "Use now" B behave the same); `PickInHand` weight -1 for Armor; `TFLOADOUT equip` line gains `armor=<kind> armour=<value>`. VIP `EquipKit` and bots untouched (VIP 200 armour with helmet is P15bv.3's `m_iTfArmorKind` set; bots no armour).
5. `server/player.{h,cpp}`: `int m_iTfArmorKind`, save field `FIELD_INTEGER`, reset to None in `Spawn` next to `armorvalue = 0`. (P15bv.3 uses it; the VIP kit sets KevlarHelmet there, noted for P15bv.3, not done here unless the VIP self-test needs it.)
6. `menu/tf_menu_style.h`, `menu/tf_loadout_menu.{h,cpp}`: Equipment filter tab (six buttons, `kFilterX` 428 / `kFilterW` 88 / gap 6), card kind text "Armor", Armor row in the left panel (D9 geometry; Remove pre-join), in-game lines moved down, y 504 to 528 left empty for P15bv.5. Layout judged on screenshots.
7. `TACTICAL_FORCE.md`: loadout section (Armor slot, wire v2, armour at spawn).
8. hl: `plans/2026-12-14_2026-12-18/p15bv2..5/*`: mark the open questions resolved (2026-12-16) with the confirmed defaults; the "Status: BLOCKED" lines become "confirmed 2026-12-16" for the points the human approved. `description.txt` edits are made as the confirmation gate for the product-owner, wording only (questions marked resolved, no scope change).
- No FGD change (no new weapon), no loadout-catalogue-for-weapons change, no `tf_version` change.

## Test cases
New, `client/tf_loadout_selftest.cpp` (every branch of the new code):
- `TestLoadoutArmorCatalogue`: 2 Armor rows with the exact class/token/name; not in the weapon registry; `IsArmorChoice` true/true, false for `weapon_ak47`, nullptr, ""; `ArmorKindOfClassname` and `ArmorKindName` for None/Kevlar/KevlarHelmet and out of range; `MatchesFilter( Equipment )` exactly the two rows, All matches them; labels "Equipment", "armor", "Armor".
- `TestLoadoutArmorWire`: v2 parse with `kevlar` and with `assaultsuit`; v1 6-field wire parses (None); v2 with 6 fields and v1 with 7 fields -> `Fields`; version 3 -> `Version`; `ak47` in the armour field -> `WrongSlot`; `xyz` -> `Unknown`; `kevlar` in the Primary field -> `WrongSlot`; `BuildWire` round trip for each armour; longest v2 wire length 60 <= `kMaxWireLength`.
- `TestLoadoutArmorProfile`: JSON `"armor"` reads and writes back; missing key -> empty; `PlaceWeapon( kevlar )` then `PlaceWeapon( assaultsuit )` leaves only the helmet; `ClearSlot( Armor )`; `LoadoutMarks`; `WireForSelected` ends `,assaultsuit`; armour in a weapon slot relocated by `RelocateMisplacedAll`.
- `TestMapRule` addition: `SlotGiven( MeleeOnly, Armor )` true, `Apply( MeleeOnly )` keeps armour.
- ApplyArmour logic pure part (kind -> value via `kSpawnArmour`, cap) covered by the server stages below.

New server stages, `server/tf_loadout_test.cpp` (`tf_test_loadout`), each logging `TFLOADOUT armor-test stage=<s> armour=<v> kind=<k> pass=<0|1>`: `armor-kevlar` (100, Kevlar, AK-47 in hand), `armor-helmet` (100, KevlarHelmet), `armor-none` (0, None; v1 wire too), `armor-melee-map` (`tf_dev_melee_only 1`: knife only, armour 100), `armor-use-now` (Apply Kevlar -> none -> Kevlar: 100 / 0 / 100), `armor-vip` (VIP armour stays 200). Run in SP and MP.

Existing tests changed (approved by the human 2026-12-16; list per design 6.2): `TestLoadoutCatalogue` (27 -> 29, per-slot array, token rule weapon_/item_, registry exemption, slot names), `TestLoadoutFilter` (6 filters, All 29, Equipment 2), `TestLoadoutWireRoundTrip`, `TestLoadoutProfileJson`, `TestLoadoutProfileOps`, `TestLoadoutMenuModelFlow`, `TestMeleeProfile` (expected wires `1,...` -> `2,...,`), `TestLoadoutFullCarry` (skip Armor rows), `TestPickInHand` (sixth weight -1), `TestMapRule` (Melee or Armor), the `tf_loadout_test.cpp` stages comparing a wire/equipped string, `tf_vip_test.cpp` wire literals only if they compare a built wire. Each edit is the minimal expectation change; none is weakened.

## Verify
- `scripts\build-game.bat x64 test` and real `scripts\build-game.bat x64`, both clean; own dist in the worktree; `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, launch via `run.bat`.
- Self-tests green; stages above in SP (de_ map) and MP (listen, `+maxplayers 4`, `tf_mode classic`, one bot); the non-trivial case: armour plus a weapon set; fy_dust_c11 knife + AC 100.
- Screenshots judged by eye: Equipment tab, Armor row and card mark with "Kevlar + Helmet" in loadout 1, HUD AC 100 after spawn in SP and MP, fy_ melee + AC 100.
- Real-build smoke: SP and MP spawn with armour, no `Host_Error`.

## Database impact: none. New environment variables: none.

## Update 2026-12-16 (coordinator, human): bot armour rule (replaces the Q-BOT default "bots get no armour")

- Hard and expert bots always have armour 100; **easy and normal bots with a 70 % chance per spawn** (`tf_bot::kBotEasyArmorChance` 0.70); when a bot has armour the kind is Kevlar or Kevlar + Helmet by a fair coin (`kBotHelmetChance` 0.5). Bots are multiplayer only (the bots exception to SP/MP parity).
- **The kind is rolled at each bot spawn and round start** (`GiveBotKit`, so it varies round to round) rather than once per bot: that is where the bot's kit is given anyway. The VIP bot keeps its fixed kit.
- Pure helper `tf_bot::RollBotArmor( difficulty, chanceRoll, kindRoll )` in `game_shared/bot/tf_bot_loadout.{h,cpp}`; the server side `GiveBotArmour` in `server/bot/tf_bot_manager.cpp` calls `tf_loadout_server::ApplyArmour`; log `TFBOT armor slot= difficulty= kind= armour= why=`.
- Tests: `TestBotArmorRoll` (`tf_bot_selftest`: hard / expert always, easy / normal below / above 0.70 with the boundary, both kinds reachable, clamps, NaN, out-of-range difficulty); server stage `tf_test_loadout <client#> armor-bots` (bots of the four difficulties: hard / expert always 100, easy / normal 100 or 0, and 20 re-gives each to show the share).

## Result (developer, 2026-12-16)

Fork `redplane/PrimeXT` branch `tf/p15bv2-loadout-armor` from `tf-base-258`. Notes against the plan:
- **One more existing self-test changed (not in the approved list):** `TestLoadoutWireParse` asserted `"2,ak47,,,,"` is `Malformed::Version`; version 2 is now the armour wire, so the same check uses `"3,ak47,,,,,"` (version 3). Unavoidable with the requested wire v2; no assertion was weakened. Please confirm.
- Menu: the six filter buttons are 90 wide with the small row font (the first try, 88 wide in the normal font, cut "Secondary" and "Equipment"); judged on screenshots.
- `tf_vip_test.cpp` needed no change (its wire inputs are v1 and still parse); the `tf_loadout_test.cpp` stages that send v1 wires are unchanged. A separate `armor-vip` stage was not added: the VIP path (`EquipKit`) is untouched and `GiveBotArmour` skips the VIP.
- `armor-melee-map` uses `tf_dev_melee_only 1` on de_dust2_cz (the fy_ map is not imported in this install), same rule code as the fy_ / aim_ name rule.

Evidence (`evidence/`; screenshots not committed, in `<worktree>\.tools\shots\p15bv2\`): `tf_loadout_selftest: 262 passed, 0 failed`, `tf_bot_selftest: 977 passed, 0 failed` (`extract-selftests.txt`); the menu run (`extract-menu.txt`): Equipment tab shows 2 cards, Kevlar then Kevlar + Helmet leaves one item (`Loadout 1, 2` marks), Remove empties the Armor row, All shows the items (29 cards); stages in SP and MP all `ok` (`extract-sp.txt`, `extract-mp.txt`; MP with 4 bots: hard and expert 100 always, easy / normal 91 of 120 re-gives had armour, both kinds seen); screenshots: Equipment tab (`_shot0001.png`), All tab with the Armor row, HUD AC 100 in SP and MP (`spmp1\de_dust2_cz_shot0001.png`, `mp\de_dust2_cz_shot0001.png`). Real build: `GAME x64 OK`, SP and MP smoke with a profile holding Kevlar: `armor=kevlar armour=100`, a hard and an easy bot with armour in the log, 0 `Host_Error` (`extract-real-smoke-*.txt`).

Fork release: PrimeXT master had moved (P15bu.1 = `tf-base-259`), so the branch merged master (one conflict, `TACTICAL_FORCE.md`, both sections kept), the test build and the `armor-*` stages and self-tests were re-run green on the merged tree, and PR redplane/PrimeXT#261 merged as `7cae13d2`, tagged **`tf-base-261`** (the hl gitlink). The tag `tf-base-260` was pushed by mistake on the older master commit (`9b97d662`, same commit as `tf-base-259`); it is harmless but wrong: deleting it needs the human's confirmation.
