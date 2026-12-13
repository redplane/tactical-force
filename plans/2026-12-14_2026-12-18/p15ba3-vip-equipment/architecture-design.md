# P15ba.3: VIP equipment and restrictions: architecture design

- **Task:** `p15ba3-vip-equipment/` (task 3 of 6). Feature **F15ba.3**.
- **Depends on:** `p15ba2-vip-rounds` (`IsVip`, the pick before the respawns, `KeepsCarried`). Builds on P15aq.1 / P15aq.3 loadout server and the B change,
  P15as.3 knife, P15az.5 / P15az.6 ballistic shield, P15ay.1 Desert Eagle, P15ac / P15ag grenades, P11d / P15t drop.
- **Branches:** fork `tf/p15ba3-vip-equipment`; hl `features/p15ba3-vip-equipment` (the `vip.json` data file).
- **Status: READY.** OQ-3.1 to OQ-3.4 resolved by the human on 2026-12-13 (every proposed default approved: separate shield and Desert Eagle; a bot VIP
  gets the shield but never selects it, an exception to P15az.5 D12 for the VIP kit only; Half-Life armour rule kept; HUD AC unchanged). No existing test changes.
- **Author:** architect agent, 2026-12-13. No production code.

## 0. Open questions (all resolved 2026-12-13: defaults approved)

| # | Question | Proposed default (approved by the human 2026-12-13) |
|---|---|---|
| **OQ-3.1** (resolved) | Q10 / F15ba.3 say the VIP switches "between shield + Desert Eagle (held together)". In Tactical Force the ballistic shield is its own Primary weapon with no gun (P15az.5); nothing can hold a shield and a pistol together. | **Separate weapons.** The VIP holds the Desert Eagle (spawns with it in hand) or the shield, and switches with the normal keys; with the Deagle in hand the shield hangs on his back and still stops hits from behind (P15az.6). A one-hand shield + pistol hold (CS style) is a separate feature: new v_ / p_ models with both, new animations, a shooting rule; it would get its own goal. |
| **OQ-3.2** (resolved) | P15az.5 D12 (human, 2026-12-11): a bot never gets or picks up a shield. Q8 / F15ba.6: a bot VIP gets the VIP kit (with the shield). | **A bot VIP gets the full kit, shield included**; it never selects the shield (task 6 makes `WeaponUsable` false for a shield), so the shield stays on his back and protects it. D12 stays for every other bot and every pickup. |
| OQ-3.3 (resolved) | Armour uses the Half-Life absorption (80 % of a hit taken by armour at 2 armour points per health point). With 200 armour the VIP takes about 500 damage to die from full health (CS's 50 % rule: about 200). | Keep the Half-Life rule unchanged (nobody else has armour today); a balance change is its own task. |
| OQ-3.4 (resolved) | The HUD AC field is a placeholder (P12f: always 0): the VIP does not see his 200. | Leave it (out of scope); follow-up "AC shows the real armour". |

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | The kit | A pure table `tf_vip_rules::Kit()`: `weapon_ballisticshield`, `weapon_deagle` (+ full reserve), `weapon_knife`, `weapon_m61` (count **1**), `weapon_flashbang` (count **1**); in hand: `weapon_deagle`; armour **200**. | Q12 / F15ba.3. Not `tf_loadout_server::Give`: it tops every ammo type up to its max carry, i.e. 2 grenades. |
| D2 | Where the kit is given | `tf_loadout_server::PlayerSpawn` asks the mode first: `IsVip( pl )` -> `tf_vip_server::EquipKit( pl, why )` for humans **and** bots, instead of the loadout / the bot default. `EquipKit` = `Strip` (everything, ammo zeroed) -> give each kit row with `TF_GiveNewItem( classname, false, count )` inside a **grant scope** -> `TopUpReserve( pl, "weapon_deagle" )` -> select the Deagle -> `pev->armorvalue = 200` -> log. The VIP's own `_tfl` profile is parsed but not used (logged `ignored=1`). | One spawn path (task 2 D1 picks before the respawns). The grant scope (D5) lets the kit through the VIP's no-pickup rule; nothing else is ever granted. |
| D3 | Bots | The bot round primary (`tf_bot_manager::OnRoundStart` -> `GiveRolledPrimary`) skips the VIP (log `TFBOT loadout slot=<n> skipped why=vip`); `KeepsCarried` (task 2) is false for the VIP and the former VIP; the reserve refill gives the Deagle magazines like any pistol and never grenades (`maxClip <= 0` already gives nothing). With OQ-3.2's default the kit's shield bypasses `BotMayCarry` only inside the grant scope. | A bot VIP gets the same kit (Q8); the former VIP is a normal bot next round. |
| D4 | Armour cap | `CBaseEntity` gains `virtual int ArmourCap( void ) const { return MAX_NORMAL_BATTERY; }`, `CBaseEntity::TakeArmor` uses it; `CBasePlayer::ArmourCap` = `tf_vip_rules::ArmourCap( mode->IsVip( this ))` (200 for the VIP, 100 otherwise). Spawn already sets armour 0 for everyone, so the former VIP starts the next round with 0 and the cap 100. | F15ba.3: "200 for the VIP only; every other player keeps the 100 cap". One rule for every armour source (items in SP included). |
| D5 | No pickup | `ITfGameMode::AllowsWorldPickup( pl )` (VIP mode: false for the VIP). Checked through one helper **`tf_vip_server::RefusesPickup( pl, what )`** (= the mode says no and no grant scope is open; logs once a second `TFVIP pickup refused player=<n> what=<classname>`) at: `CGameRules::CanHavePlayerItem` (loose weapons, weapon boxes, the armoury give, grenade boxes, `give`), the top of `CWeaponBox::Touch` (the ammo of a box), `CArmoury::ArmouryTouch`, `CItem` touch (`CanHaveItem` of both rules classes) and `CBasePlayerAmmo` touch. | F15ba.3: "cannot pick up any weapon or item from the ground or an armoury". `CanHavePlayerItem` alone misses ammo and items; the grant scope keeps the server's own give working (a give goes through the same touch). |
| D6 | No drop | `ITfGameMode::AllowsDrop( pl )` (VIP mode: false for the VIP), checked first in `CBasePlayer::TF_DropItem` (the G tap, the G hold, `drop`, `dropreserve`, the pickup swaps, the bot drop all go through it): refused -> nothing happens, `TFVIP drop refused player=<n> weapon=<classname>` (once a second). The death drop is not a player's drop: unchanged (the round ends at once anyway; the restart clears the boxes). | F15ba.3. |
| D7 | No loadout change | `CVipMode::AllowsLoadoutChange( pl )` false for the VIP -> the existing verdict `ModeForbids` ("Locked: not allowed in this mode"): `tf_loadout_apply` and the quick keys are refused (P15aq.3, P15az.3), and B does not open the screen (`ShouldOpenOnB` needs Allowed). | Q10. Reuses the existing verdict; a new verdict value would change `kVerdictCount` and its tests. |
| D8 | Switching in hand | Unchanged: the VIP switches freely between the Deagle, the shield, the knife and the grenades (slot keys, mouse wheel, last weapon). | Q10. |
| D9 | No more grenades | Follows from D5 (no pickup), D7 (no loadout change) and the bot refill rule; the thrown grenade is not replaced. | F15ba.3 criterion 5. |
| D10 | The VIP model's back correction | New hl data file `content/tactical-force/data/players/vip.json` (`backCorrection`, same schema as `sas.json`): `vip.mdl` has no `Bomb` bone (the virtual Bomb applies). Tuned by screenshots with the shield on the VIP's back (right side and behind-right, standing); the dev override cvars `tf_dev_backcorr_ofs` / `_ang`, today hard-wired to the key `sas`, apply to the key in the new test cvar **`tf_dev_backcorr_model`** (default `sas`). The server's shield box (P15az.6) reads the same file. | The shield on the VIP's back must sit on his back and protect where it is drawn. |

## 2. Database / API / network / environment

Database: none. HTTP API: none. Network: none new (the loadout verdict is the existing `TFLoadout`). Environment variables: none. Cvars: test build only
`tf_dev_backcorr_model` (client).

## 3. Contract

### 3.1 `game_shared/tf_vip_rules.{h,cpp}` (additions)

```cpp
constexpr int kVipArmour = 200;
constexpr int kNormalArmourCap = 100;	// == MAX_NORMAL_BATTERY (static_assert in the server)
int ArmourCap( bool isVip );		// 200 / 100
struct KitItem { const char *classname; int grenadeCount; bool fullReserve; };	// grenadeCount 0 = not a grenade
int KitCount( void );			// 5
const KitItem &KitAt( int i );
constexpr const char *kKitInHand = "weapon_deagle";
bool InKit( const char *classname );
```

### 3.2 `server/gamerules/tf_mode.h` (`ITfGameMode` additions)

```cpp
virtual bool AllowsDrop( const CBasePlayer *pl ) const { return true; }
virtual bool AllowsWorldPickup( const CBasePlayer *pl ) const { return true; }
```
`CVipMode` overrides both and `AllowsLoadoutChange` (false for the VIP).

### 3.3 `server/tf_vip_server.{h,cpp}` (additions)

```cpp
void EquipKit( CBasePlayer *pl, const char *why );		// D2; logs TFVIP kit
bool RefusesPickup( CBasePlayer *pl, const char *what );	// D5
bool GrantActive( void );
class GrantScope { public: GrantScope(); ~GrantScope(); };	// nested scopes allowed (a depth counter)
```

### 3.4 `server/tf_loadout_server.{h,cpp}`

```cpp
void TopUpReserve( CBasePlayer *pl, const char *classname );	// was the anonymous TopUpAmmo: the reserve of the weapon's ammo type up to its max carry
// PlayerSpawn: if( g_pGameRules->Mode()->IsVip( pl )) { the human spawn-point fields as today; tf_vip_server::EquipKit( pl, g_reason ); return; }
```

### 3.5 Other server changes

- `server/cbase.h` / `cbase.cpp`: `virtual int ArmourCap( void ) const`; `TakeArmor` clamps to it. `server/player.h` / `player.cpp`: `CBasePlayer::ArmourCap`.
- `server/gamerules/gamerules.cpp`: `CanHavePlayerItemDefault`: the bot-shield refusal is skipped while `tf_vip_server::GrantActive()` (OQ-3.2); `CanHavePlayerItem`:
  `RefusesPickup` first.
- `server/gamerules/multiplay_gamerules.cpp`, `singleplay_gamerules.cpp`: `CanHaveItem` -> `RefusesPickup` first (one helper, both classes).
- `server/weapons.cpp` (`CWeaponBox::Touch`, `CBasePlayerAmmo` touch), `server/entities/armoury_entity.cpp` (`ArmouryTouch`): `RefusesPickup` first.
- `server/player.cpp` `TF_DropItem`: `AllowsDrop` first (D6).
- `server/bot/tf_bot_loadout_run.cpp` `GiveRolledPrimary`: skip the VIP (D3).
- `client/tf_back_weapon_draw.cpp`: the dev override follows `tf_dev_backcorr_model` (test build).

### 3.6 Logs (both builds)

`TFVIP kit player=<n> why=<spawn|round> given=weapon_ballisticshield,weapon_deagle,weapon_knife,weapon_m61,weapon_flashbang deagle-reserve=<n> m61=1 flashbang=1 armour=200 active=weapon_deagle profile-ignored=<0|1>`;
`TFVIP pickup refused ...`, `TFVIP drop refused ...`; the existing `TFLOADOUT apply ... verdict=mode` line for a refused change.

## 4. Files to create / change

| Repo | File | Change |
|---|---|---|
| fork | `game_shared/tf_vip_rules.{h,cpp}` | 3.1 |
| fork | `server/gamerules/tf_mode.h`, `server/gamerules/tf_vip_mode.{h,cpp}` | 3.2, D7 |
| fork | `server/tf_vip_server.{h,cpp}` | 3.3 |
| fork | `server/tf_loadout_server.{h,cpp}` | 3.4 |
| fork | `server/cbase.{h,cpp}`, `server/player.{h,cpp}`, `server/weapons.cpp`, `server/entities/armoury_entity.cpp`, `server/gamerules/{gamerules,multiplay_gamerules,singleplay_gamerules}.cpp`, `server/bot/tf_bot_loadout_run.cpp` | 3.5 |
| fork | `client/tf_back_weapon_draw.cpp` | `tf_dev_backcorr_model` |
| fork | `client/tf_vip_selftest.cpp`, `client/tf_mode_selftest.cpp` (the `vip.json` check next to the sas one), `server/tf_vip_test.cpp` | section 6 |
| fork | `TACTICAL_FORCE.md` | "VIP assassination": the kit, the armour cap, the restrictions, the grant scope |
| hl | `content/tactical-force/data/players/vip.json` (new) | D10 |

## 5. Edge cases

- The VIP's profile is empty, invalid or holds an AWP: ignored (the kit is fixed).
- The VIP throws his M61: the grenade slot empties; he gets nothing more this round (no pickup, no change, no refill).
- The VIP touches an armoury, a dropped AWP, a weapon box with ammo, a game_player_equip: nothing (one log line per second).
- `give weapon_ak47` / `tf_test_give` on the VIP (test build): refused like a pickup (no grant scope); the test stage expects the refusal.
- The VIP dies: the normal death drop (a Desert Eagle box; the shield box cannot be picked by others after task 4); the restart clears them.
- A Special Force bot was the VIP and survived (escaped): next round `KeepsCarried` is false, it is stripped and respawns with USP + knife + a rolled primary, armour 0.
- A human survived as the VIP: next round his own loadout (the normal human round re-equip).
- Single-player: `IsVip` false for everyone: every path unchanged.

## 6. Tests

### 6.1 Self-test (test build) `client/tf_vip_selftest.cpp`

- `TestVipKit`: 5 rows; each class name is a registry row and a loadout catalogue row in its slot (Primary shield, Secondary deagle, Melee knife, Explosive m61,
  Flash flashbang); grenade counts 1 and 1, non-grenades 0; only the Deagle has `fullReserve`; `kKitInHand` is in the kit; `InKit` true for the five, false
  for `weapon_awp`, `""`, nullptr; each grenade count is <= that grenade's max carry.
- `TestVipArmourCap`: `ArmourCap( true )` 200, `ArmourCap( false )` 100, `kNormalArmourCap` == 100.
- `tf_mode_selftest`: `data/players/vip.json` exists and parses when `vip.mdl` is installed (SKIP line otherwise).

### 6.2 `tf_test_vip` stages (test build; each prints `TFVIPTEST ...: ok|FAIL`)

`kit` (the VIP holds exactly the five, Deagle in hand, reserve = max carry, M61 1, flashbang 1, armour 200, no other item); `armour` (`TakeArmor( 300 )` on the
VIP -> 200; on a Special Force non-VIP -> 100); `drop` (G tap, G hold, `drop weapon_deagle`, `dropreserve`: the VIP keeps everything, no weapon box appears);
`pickup <weapon|ammo|armoury>` (spawns a weapon / a box with ammo / uses the nearest armoury at the VIP's feet: nothing is taken); `give` (`tf_test_give weapon_ak47`
refused); `change` (`tf_loadout_apply <a valid wire>` -> Refused, verdict mode, nothing changed); `switch` (selects each of the five in turn: each becomes active);
`throw` (the VIP throws the M61: the grenade slot is empty and stays empty for 5 s with an M61 box at his feet); `next` (forces another VIP and restarts: the former
VIP has his own loadout, armour 0, cap 100).

### 6.3 Existing tests that must change

None (the D12 registry check `BotMayCarry( Shield ) == false` is unchanged; only the grant scope bypasses it).

### 6.4 Evidence (test build, worktree dist, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR` scratch with a profile holding an AK-47, 1600x900, no mouse capture)

1. Self-tests green.
2. MP as_oilrig, the host forced as the VIP (`tf_test_vip pick 1`): every 6.2 stage ok; screenshots of the HUD weapon list (five items), the Deagle in hand and the
   shield in hand.
3. A bot VIP (`tf_test_vip pick <bot#>`): `TFVIP kit` line with the five, `TFBOT loadout ... skipped why=vip`, it shoots with the Deagle and never holds the shield
   (watch 60 s, `TFBOT` weapon lines).
4. The shield on the VIP's back: screenshots right side and behind-right, standing, after the `vip.json` tuning; `tf_test_shield <vip#> shot usp behind box stopped`
   passes on the VIP (the box is where the shield is drawn).
5. B on the VIP: the screen does not open; the quick keys print the locked status.
6. Next round with another VIP: the former VIP's `TFLOADOUT equip` line shows his own loadout.
7. SP as_oilrig: `drop`, pickups and armour behave as on any SP map (no VIP lines).
8. Real-build smoke: SP and MP as_oilrig, no `Host_Error`.

## 7. Done when

OQ-3.1 and OQ-3.2 answered (done 2026-12-13, defaults); all self-tests pass; x64 test and real builds succeed; evidence
6.4 in the plan; fork PR merged and tagged; hl PR (`vip.json`, gitlink) merged; TACTICAL_FORCE.md updated.
