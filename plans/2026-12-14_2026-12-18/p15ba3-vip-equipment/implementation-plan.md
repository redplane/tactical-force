# P15ba.3: VIP equipment and restrictions: implementation plan

Follows `architecture-design.md` (READY, human approved 2026-12-13, plan gate delegated). Worktree `D:\big-projects\hl-p15ba1` (reused, branch `features/p15ba3-vip-equipment`
from `origin/main`), fork branch `tf/p15ba3-vip-equipment` from `tf-base-213`; PR into the fork `master`, tag `tf-base-214`, then the `hl` PR bumping the gitlink and adding `vip.json`.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_vip_rules.{h,cpp}` | `kVipArmour` 200, `kNormalArmourCap` 100, `ArmourCap( isVip )`, the kit table (`KitItem`, `KitCount`, `KitAt`, `kKitInHand`, `InKit`) |
| `server/gamerules/tf_mode.h` | `ITfGameMode::AllowsDrop`, `AllowsWorldPickup` (default true), `StripsAtSpawn` (default false) |
| `server/gamerules/tf_vip_mode.cpp` | `CVipMode` overrides `AllowsLoadoutChange`, `AllowsDrop`, `AllowsWorldPickup` (false for the VIP), `StripsAtSpawn` (the former VIP bot); test stages route to `tf_vip_test` |
| `server/tf_vip_server.{h,cpp}` | `EquipKit`, `RefusesPickup`, `RefusesDrop`, `GrantActive`, `GrantScope` |
| `server/tf_loadout_server.{h,cpp}` | `TopUpReserve` (was the anonymous `TopUpAmmo`, now public); `PlayerSpawn`: the VIP (human or bot) gets `EquipKit` instead of the loadout / the bot default; the former VIP bot is stripped |
| `server/cbase.{h,cpp}`, `server/player.{h,cpp}` | `CBaseEntity::ArmourCap()` (100), `TakeArmor` clamps to it; `CBasePlayer::ArmourCap()` (200 for the VIP); `TF_DropItem` asks `RefusesDrop` first |
| `server/gamerules/{gamerules,multiplay_gamerules,singleplay_gamerules}.cpp` | `CanHavePlayerItem` and both `CanHaveItem`: `RefusesPickup` first; the bot-shield refusal (D12) is skipped inside a grant scope (OQ-3.2) |
| `server/weapons.cpp`, `server/entities/armoury_entity.cpp` | `CWeaponBox::Touch`, `CBasePlayerAmmo::DefaultTouch`, `CArmoury::ArmouryTouch`: `RefusesPickup` first |
| `server/bot/tf_bot_loadout_run.cpp` | `GiveRolledPrimary` skips the VIP (`TFBOT loadout slot=<n> skipped why=vip`); `RefillReserve` does not clamp the VIP's full reserve to 1-2 magazines |
| `client/tf_back_weapon_draw.cpp` | test cvar `tf_dev_backcorr_model` (default `sas`): the model key the dev override cvars apply to |
| `client/tf_vip_selftest.cpp`, `client/tf_mode_selftest.cpp` | `TestVipKit`, `TestVipArmourCap`; the `data/players/vip.json` check next to the sas one |
| `server/tf_vip_test.{h,cpp}` | `tf_test_vip` stages: kit, armour, drop, pickup (weapon / ammo / armoury / box), give, change, switch, throw, next, cam |
| `TACTICAL_FORCE.md` | "VIP equipment and restrictions" |
| hl: `content/tactical-force/data/players/vip.json` (new) | `backCorrection` origin [0, 6, 0], angles [0, 0, 0]: tuned on screenshots |

No database, API or network change. No new environment variable. No FGD change (no new weapon: the shield, Deagle, knife and grenades exist). No new back-weapon file for a weapon
(the player-model correction `vip.json` is the one new data file). No existing test changes.

## Tests

- `tf_vip_selftest`: `TestVipKit` (5 rows and their names, each a registry and a catalogue row in its slot, grenade counts 1 / 1 within the max carry, the others 0, only the Deagle has the
  full reserve, the in-hand class is in the kit, `InKit` true for the five and false for `weapon_awp` / empty / nullptr / a longer name, `KitAt` out of range), `TestVipArmourCap`.
- `tf_mode_selftest`: `data/players/vip.json` exists and parses when `vip.mdl` is installed (SKIP otherwise).
- `tf_test_vip` stages (multiplayer, one `TFVIPTEST` line each): kit, armour, drop, pickup weapon / ammo / armoury / box, give, change, switch, throw (`throw-1` and `throw`), next; the
  existing `tf_test_shield <vip#> shot usp behind box stopped` on the VIP (human and bot).
- Branches covered by the stages: `RefusesPickup` (VIP true, non-VIP false through `armour` and the `next` former VIP, grant scope open through the kit itself), `RefusesDrop` (VIP), the loadout
  verdict `mode`, `ArmourCap` both answers, `StripsAtSpawn` (former VIP bot) and the bot VIP skip / refill, `EquipKit` for a human and a bot.
- Baseline comparison of the other self-tests (`tf_trigger_selftest` crashes on the baseline and is not run).

## Evidence

Test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout\p15ba3` (a scratch profile holding an AK-47), 1600x900, no mouse capture: `evidence/`
(cfgs, engine logs, extracts); screenshots stay under `.tools/shots/p15ba3` (not committed, listed in the PR). Real-build smoke: SP and MP `as_oilrig`.

## Open points

None (OQ-3.1 to OQ-3.4 resolved 2026-12-13).

## Results (implemented 2026-12-13)

Fork PR redplane/PrimeXT#215 (merged, tag `tf-base-214`). Test build x64 and real build x64 both build clean.

- **Self-tests:** `tf_vip_selftest` 51 passed, 0 failed (8 new checks); `tf_mode_selftest` 179 passed, 0 failed (the `vip.json` check ran: vip.mdl is installed). The other 27 self-tests: 0 failures on this install
  (`evidence/selftests-summary.txt`; the 12 asset-dependent baseline failures of task 1 do not occur here because the assets are installed); `tf_trigger_selftest` not run (it crashes on the baseline).
- **Equipment stages (evidence/extract-mp.txt, MP `as_oilrig +maxplayers 8`, 6 bots, scratch profile with an AK-47):** the host forced as the VIP and then a bot (bot 2): `kit` ok (five items and nothing else, Deagle in hand,
  reserve 35/35, M61 1, flashbang 1, armour 200, cap 200), `armour` ok (VIP -> 200, a non-VIP -> 100), `drop` ok (G tap, held drop, `drop`, named drops: the VIP keeps everything, no box), `pickup`
  weapon / box (dropped by a bot, the real drop path) / ammo / armoury ok, `give` ok, `change` ok (apply refused, verdict `mode`), `switch` ok (5 of 5 in turn), `throw` ok (the slot is empty after the throw and stays
  empty 5 s with an M61 at his feet), `next` ok (the former human VIP has his own AK-47 loadout, armour 0, cap 100, no shield; the former bot VIP has the USP, armour 0, cap 100, no shield). The log lines
  `TFVIP kit ... profile-ignored=1`, `TFVIP drop refused`, `TFVIP pickup refused`, `TFBOT loadout slot=2 skipped why=vip`, `TFLOADOUT equip ... why=round` (the former VIP) are in the extract.
  `tf_test_shield <vip#> shot usp behind box 150 stopped` passes on the human and on the bot VIP (the box is where the shield is drawn).
- **Bot VIP for 60 s (evidence/extract-bot-vip.txt):** no weapon switch after the kit (it stays on the Deagle, never holds the shield); it fired 7 Deagle rounds (reserve 35 -> 28) and took damage (armour 200 -> 167),
  which is why the closing `kit` line reads FAIL (expected: it fought).
- **Shield on the VIP's back (`.tools/shots/p15ba3`, not committed):** `data/players/vip.json` origin [0, 6, 0] (swept y = 0, +-4, 6, 8, 10 and x, z +-4 on side shots with `tf_dev_backcorr_model vip` and `tf_dev_backcorr_ofs`;
  y 6 puts the shield against the back, y 8 starts to sink into the shoulder blades): right side, behind-right and behind views show the shield flat on his back, covering him from behind; HUD shows "Armor: 200%" on the aim readout.
  The VIP leans forward in the pistol aim pose and the shield follows the torso lean (the same rigid Bomb-bone mount as every back weapon).
- **SP (evidence/extract-sp.txt):** `as_oilrig` plays classic, `give` and `drop` behave as on any SP map (`TFDROP ...`), no `TFVIP` pick / kit / refused line.
- **Real build smoke (evidence/extract-real-sp.txt, extract-real-mp.txt):** SP and MP `as_oilrig`, no `Host_Error`; the MP run picked a bot VIP with the full kit line.

Deviations: (1) the "five items on the HUD weapon list" screenshot is replaced by the `kit` stage (complete=1 and HUD ammo / armour shots): the HUD weapon-select list did not show in scripted screenshots; (2) `tf_test_vip` stages `cam` and
`pickup box` were added (the design did not list them) for the shield screenshots and the weaponbox guard; (3) `ITfGameMode::StripsAtSpawn` was added (not in the design): without it a former VIP bot kept the Deagle, the shield and
the grenades (the plain respawn of a bot never strips) and so never got his USP; (4) `RefillReserve` now leaves the VIP's full Deagle reserve alone (design D3 said "like any pistol", which clamped it to 1-2 magazines at the first refill, against the
"full spare ammo" rule).
