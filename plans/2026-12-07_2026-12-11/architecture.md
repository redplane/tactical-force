# Architecture — sprint 2026-12-07 to 2026-12-11

Author: architect agent, 2026-12-06. `goal.md` and `features.md` for this sprint are the product-owner's and do not exist yet.

## Stack decision

Unchanged and binding (decided 2026-11-28): C++ PrimeXT game code (fork `redplane/PrimeXT`, submodule `game/primext`) on stock Xash3D FWGS, Windows x64,
SP and MP. No re-evaluation was requested.

## Entity model / database diagram

Not applicable: no database and no persistent data.

## Module map (changes this sprint)

| Module | Where | Change |
|---|---|---|
| `tf_grenade` (pure) | `game_shared/weapons/tf_grenade.{h,cpp}` | P15af: per-type throw ranges, the landing-speed throw model, state `PinReturning` |
| `tf_weapon_anim` | `game_shared/weapons/tf_weapon_anim.{h,cpp}` | P15af: grenade role `HolsterPulledPin` (6-animation grenade set) |
| `CBaseWeaponContext` / `CGrenadeWeaponContext` | `game_shared/weapon_context.*`, `game_shared/weapons/tf_grenade_weapon.*` | P15af: the holster role hook, the pin-out switch |
| M61 | `game_shared/weapons/m61.{h,cpp}`, `server/tf_player_grenade.cpp` | P15af: 150 damage, 8 m blast, 18 m shake, 12 / 15 m throw |
| Flashbang (P15ag) | `game_shared/weapons/flashbang.{h,cpp}`, `tf_flashbang.{h,cpp}` (pure), `server/tf_flash_trace.*`, `server/tf_player_grenade.cpp`, `client/tf_flash_effect.*` | P15ag: a second grenade type; `tf_grenade::Def` gains `BlastKind` + per-type sounds + `effectTime`; blast dispatch by kind; wall-thickness path trace; `TFFlash` message; client afterimage / ring; server room-type muffle |

## Tasks

## P15af - M61: 6-animation grenade set, switch with the pin pulled, damage 150 / 8 m, throw 12 m / 15 m running (architect 2026-12-06; confirmed [human] 2026-12-06; implemented, fork tf-base-159)

| Task | Folder | Status |
|---|---|---|
| P15af: `holster_pulledpin` (grenade set 5 -> 6), a switch with the pin pulled plays it (pin back in) then draws the target, M61 150 damage / 8 m blast / 18 m shake, throw at most 12 m (15 m at a full forward run) measured on the floor | `p15af-m61-pulled-pin-holster-damage-throw/` | DONE (developer 2026-12-06): fork PR #160 merged, tag `tf-base-159`; the seven questions took the proposed defaults, the existing-test changes were approved. description.txt written by the architect, to be confirmed by the product-owner |

## P15ag - Flashbang grenade (architect 2026-12-07; awaiting the human)

| Task | Folder | Status |
|---|---|---|
| P15ag: `weapon_flashbang` (grenade slot 2): white flash + frozen-frame afterimage + tinnitus (ring + muffle), effect time property 5 s, 8 m radius, about 15 damage, linear range falloff, any non-glass wall blocks the screen effect ([human] 2026-12-07), damage and tinnitus/muffle reduced 10 % per 0.1 m of non-glass wall, glass ignored, facing away -5 % | `p15ag-flashbang-grenade/` | BLOCKED: awaiting the human's answers to Q-F1..Q-F5 and Q-F7..Q-F16 (Q-F6 answered 2026-12-07) (design section 0), confirmation of the existing-test changes (section 5.3) and the human's updated flashbang model (6 sequences + p_). description.txt written by the architect, to be confirmed by the product-owner |

## P15aq - Inventory loadouts (architect 2026-12-09; approved [human] 2026-12-09)

Goal approved 2026-12-09 (`p15aq-inventory-loadouts/goal.md`). Proposal page for the human: `p15aq-inventory-loadouts/proposal.html`.

**Engine question (NQ-3): decided [human] 2026-12-09, Option B, no engine edit.** the stock engine loads a mod's own menu library from
`tactical-force/bin/menu_amd64.dll` before its own `menu.dll` (`engine/common/lib_common.c:213-220`). Option B: fork only `FWGS/mainui_cpp` to
`redplane/mainui_cpp` (one "Loadouts" button), build it in PrimeXT with our screens in `game/primext/menu/`. Option A (fork the engine and the menu) is
described in the P15aq.2 design for comparison.

Module map additions:

| Module | Where | Change |
|---|---|---|
| `tf_loadout_choice` (pure) | `game_shared/tf_loadout_choice.{h,cpp}` | the catalogue of choosable weapons (19), the wire format `_tfl` (parse, build), the filters, the B change rule |
| `tf_loadout_profile` | `game_shared/tf_loadout_profile.{h,cpp}` (client + menu) | the profile file `%APPDATA%\TacticalForce\loadouts.json` (or `%TF_LOADOUT_DIR%`): load, save, operations, marks, wire |
| `tf_loadout_server` | `server/tf_loadout_server.{h,cpp}` | userinfo intake, strip (keep the C4), give a full carry, select, notices, `TFLOADOUT` logs; P15aq.3: weapon-used latch (one hook in `CBasePlayer::ItemPostFrame`), status, `tf_loadout_apply` |
| `tf_loadout_client` | `client/tf_loadout_client.{h,cpp}` | registers `_tfl`, sets it from the file; dev commands; P15aq.3: B command, `TFLoadout` message -> `tf_loadout_state` |
| TF menu (Option B) | `game/primext/menu/`, submodule `external/mainui_cpp` (fork `redplane/mainui_cpp`) | the Loadouts screen (pre-join and in-game), profile dialogs; built into `tactical-force/bin/menu_amd64.dll` |

Protocol: userinfo key `_tfl` = `1,<primary>,<secondary>,<melee>,<explosive>,<flash>` (tokens = class name without `weapon_`, at most 63 chars, private
to the server); command `tf_loadout_apply <wire>` and `tf_loadout_status`; user message `TFLoadout` (verdict, event). No database; environment variable
`TF_LOADOUT_DIR` (optional).

| Task | Folder | Status |
|---|---|---|
| P15aq.1: the server equips the chosen loadout (strip, full carry), every mode, SP and MP; profile file + `_tfl` + dev commands | `p15aq1-loadout-server-equip/` | READY: approved [human] 2026-12-09 (NQ-1, NQ-2 defaults; NQ-5: every bomb-defuse round start re-equips every human, bots unchanged; wiring rules approved) |
| P15aq.2: profiles and the two-panel Loadouts screen in the menu | `p15aq2-loadout-profiles-menu/` | READY after P15aq.1: approved [human] 2026-12-09 (NQ-3 Option B, NQ-4, NQ-7 defaults; menu-fork wiring text approved) |
| P15aq.3: change with B (no weapon used since spawn: attack, attack2, reload, fire-mode, pin, throw, C4 plant ([human] 2026-12-09, replaces OQ-C), within 10 m, alive); in game the screen is read-only: choose one of the 3 loadouts only, no Remove, no catalogue ([human] 2026-12-09) | `p15aq3-loadout-ingame-change/` | READY after P15aq.1 and P15aq.2: approved [human] 2026-12-09 (NQ-6 default; read-only in-game screen) |

## P15as - Melee weapons, starting with the knife (architect 2026-12-09; design approval delegated by the human)

Goal approved 2026-12-09 (`p15as-melee-knife/goal.md`, Q1-Q16). Class layout (the human's fixed names placed in the existing two-layer weapon design):
`CBaseWeaponContext` <- `CPlayerBaseMelee` (shared melee behaviour: slash, stab state machine, the **droppable** property, switch lock, net state)
<- `CPlayerMeleeKnife` (constants, models). The server entity `CKnife : CBasePlayerWeapon` (`weapon_knife`) only spawns and precaches; the server swing
(traces, damage, sounds) is `tf_player_melee`. The slot rule of `tf_loadout` follows the weapon's own droppable property (`DropOverride`).

Module map additions:

| Module | Where | Change |
|---|---|---|
| `tf_melee` (pure) | `game_shared/weapons/tf_melee.{h,cpp}` | one row per melee weapon, slash / stab rules, `Step`, `BusyLeft`, stab damage, bot bonus, `kAutoSelectWeight`, `kSlashSwitchLock` |
| `CPlayerBaseMelee`, `CPlayerMeleeKnife` | `game_shared/weapons/tf_melee_weapon.{h,cpp}`, `knife.{h,cpp}` | the melee contexts (server and predicting client) |
| `tf_weapon_anim`, `CBaseWeaponContext` | `game_shared/weapons/tf_weapon_anim.*`, `game_shared/weapon_context.*` | the 6-sequence melee set (`idle slash draw stab_start stab_release holster`), deploy / holster branches, `DropOverride`, `ViewFrameOverride` (the reversed wind-up) |
| `tf_weapon_registry` | `game_shared/weapons/tf_weapon_registry.*` | `WeaponClass::Melee` (9), column `meleeAnims`, `weapon_knife` (id 38), test-build `weapon_devmelee` (id 59, droppable) |
| `tf_loadout` | `game_shared/weapons/tf_loadout.*` | `DropOverride`, `CanDropItem`, override-aware `ChooseDeathDrops` / `DecideGive`; the bot default gains the knife |
| `tf_player_melee` | `server/tf_player_melee.{h,cpp}`, `server/weapons/weapon_knife.*` | line + hull trace (CS), `TakeDamage( DMG_SLASH )` with no hit-group multiplier, sounds, decals, `TFMELEE` log |
| loadout (P15aq) | `tf_loadout_choice`, `tf_loadout_profile`, `tf_loadout_server`, `menu/tf_loadout_menu.cpp` | the knife row, melee unlocked, every loadout always has a melee weapon, spawn select by weight |
| `tf_map_loadout` (pure) | `game_shared/weapons/tf_map_loadout.{h,cpp}` | `fy_` / `aim_` prefix -> melee-only spawn |
| bots | `game_shared/bot/tf_bot_combat.*`, `server/bot/tf_bot_brain.cpp`, `tf_bot_loadout_run.cpp` | the melee fight branch (slash only), usable-weapon rule, no rolled primary on melee-only maps |
| client view | `client/tf_view_frame.{h,cpp}`, `client/r_view.cpp`, `client/tf_view_tilt.h` | the reversed `stab_start` frame; `stab` tilts |

Open with the human (non-blocking, each one constant): **O1** the switch lock after a slash (assumed: the whole 1.2 s animation,
`tf_melee::kSlashSwitchLock`); **O2** the knife's auto-select rank (assumed primary > secondary > knife > grenades, `tf_melee::kAutoSelectWeight = 4`;
the knife also ranks above the C4). Low: O3 (the slash is not tilted), O4 (the stab's minimum blade reach 16 u). Decided by the architect: a switch
refused during a slash or stab animation is **queued and carried out when it ends** (the grenade's D16 deferred switch), and no new attack starts while
it waits.

| Task | Folder | Status |
|---|---|---|
| P15as.1: the melee base, the knife, draw / holster / slash 35, not droppable, exemptions, the 6-sequence set | `p15as1-melee-base-knife-slash/` | READY |
| P15as.2: the stab (hold, release up to 80, cancel by the reversed wind-up) | `p15as2-knife-stab/` | READY after P15as.1 (parallel with P15as.3) |
| P15as.3: the knife in every loadout and at spawn, melee unlocked | `p15as3-knife-loadout-spawn/` | READY after P15as.1 (parallel with P15as.2) |
| P15as.4: bots slash with the knife (49 vs a human, 35 otherwise), MP | `p15as4-bot-knife-slash/` | READY after P15as.1 and P15as.3 |
| P15as.5: fy_ / aim_ maps give only the melee weapon, SP and MP | `p15as5-fy-aim-melee-only/` | READY after P15as.3 (after P15as.4 for the bot evidence) |

## P15au - MP5 and the gun base class (architect 2026-12-10; requested by the human directly; Q1-Q3 answered and P15au.3 approved by the human 2026-12-10)

Requested 2026-12-10 without a product-owner round; the two `description.txt` files were written by the architect and the F15au entry in
`features.md` is still to be added by the product-owner. Class layout: `CBaseWeaponContext` <- **`CBasePlayerGun`** (new, `game_shared/weapons/tf_gun_weapon.h`:
every gun; read-only `BurstRounds()`, default 3 through `tf_trigger::MakeBurst`; `AsGun()` on the base) <- every gun context (12 direct guns and
`CScopedWeaponContext`); `CPlayerBaseMelee`, `CGrenadeWeaponContext`, the C4 and the cycler stay on `CBaseWeaponContext`. The rounds per burst stay in
the type's `tf_trigger::BurstDef` (one source of truth with the burst timing); `BurstDef{}` keeps `rounds = 0` ("no burst"). Migration in two steps:
P15au.1 re-parents every gun with no data move and no behaviour change; the data move (chamber, sustained accuracy, rate of fire, burst state, accuracy
state, shoot-animation gate, kick direction) is a proposed follow-up P15au.3.

The MP5 is `weapon_mp5navy` (code `mp5`, id 39, HUD position 16 with `MAX_WEAPON_POSITIONS` 16 -> 32), the CS MP5 Navy numbers, 9 mm (shared with the
Glock 17), Full-Auto + 2-round Burst, chamber 30 + 1, sustained-accuracy defaults, armoury item 0 (the MP7 moves to its own Tactical Force armoury item 100, labelled `weapon_mp7 [TF]`; human 2026-12-10).
`weapon_mp5` is not used: it is Half-Life's MP5, tombstoned since P11a.

Module map additions:

| Module | Where | Change |
|---|---|---|
| `CBasePlayerGun` | `game_shared/weapons/tf_gun_weapon.{h,cpp}`, `game_shared/weapon_context.h` | the gun base, `AsGun()` / `IsGun()` |
| `tf_trigger` (pure) | `game_shared/weapons/tf_trigger_mode.h` | `kDefaultBurstRounds` 3, `MakeBurst`, `BurstRoundsOf`, `SameBurst` |
| MP5 | `game_shared/weapons/mp5.{h,cpp}`, `server/weapons/weapon_mp5navy.*`, `client/events/mp5_fire_event.*` | the weapon |
| tables | `tf_weapon_registry`, `tf_loadout_choice`, `tf_armoury`, `tf_accuracy`, `tf_ballistics`, `tf_carry`, `tf_bot_loadout`, `tf_occlusion`, `item_info.h` | the MP5 rows; the MP7's armoury item 0 -> 100 (`tf_armoury::kTfItemBase`, a Tactical Force item) |
| HUD | `client/ammohistory.h` | `MAX_WEAPON_POSITIONS` 32 |

| Task | Folder | Status |
|---|---|---|
| P15au.1: `CBasePlayerGun`, every gun re-parented, the burst-rounds property (default 3), no behaviour change | `p15au1-gun-base-burst-rounds/` | READY once the human confirms the design (no existing test changes) |
| P15au.2: the MP5 (CS MP5 Navy, Full-Auto + 2-round Burst), loadout row, armoury item 0 (MP7 on TF item 100), FGD | `p15au2-mp5/` | READY after P15au.1 (updated 2026-12-10: the human answered Q1 (his own `build_mp5\p_mp5.mdl`), Q2 (v_ model recompiled, sounds under `sound/weapons/mp5/mp5_<role>.wav`) and Q3; Q4-Q7 defaults kept; the existing-test changes of design 8.2 not objected to, re-listed at the plan gate). Non-blocking: the draw / retract sound sources (design D12) and the reading of Q3 (D11) |
| P15au.3: move the gun state from `CBaseWeaponContext` into `CBasePlayerGun` | `p15au3-gun-state-move/` | approved by the human 2026-12-10; description.txt written by the product-owner (from the P15au.1 design section 7). **Architecture design pending: written after P15au.2 is done**; it changes four self-test probes (confirmation at its own design gate) |

## P15av / P15aw - the Colt Python on the human's models, and the TMP (architect 2026-12-10; requested by the human directly, approved with the request)

Requested 2026-12-10 without a product-owner round (as P15au.2); the `description.txt` files were written by the architect and the `features.md`
entries are still to be added by the product-owner. The human: "I only care about the final result" (requirement and design approved with the request).

- **P15av** moves the Colt Python (`weapon_coltpython`, id 26, Secondary) to the named 11-animation set on the human's right-handed `build_colt-python`
  v_ and p_ models (`call :skin colt-python`), retunes its ground row for the new p_ model, and keeps every revolver rule (no chamber, 6 rounds, no shells).
  It removes the last P14i last-shot index from the registry; the P14i code path stays, unused, and its removal is proposed as a follow-up.
- **P15aw** adds the TMP: `weapon_tmp` (code `tmp`, id 40, Primary position 17), the CS TMP numbers (9 mm shared with the Glock 17 and the MP5, damage
  20 / 0.85, 0.07 s), Semi + Full-Auto (born Full-Auto), chamber 30 + 1, sustained-accuracy defaults, not suppressed, CS armoury item 1 (the old "item 1
  unmapped" self-test probe moves to item 16), the human's `build_tmp` models, fire sound = CS `mp5-1.wav` renamed, the model's baked `tmp_*` reload sounds
  from the CS MP5 clicks. The suppressor in `build_tmp` is out of scope.

| Module | Where | Change |
|---|---|---|
| Colt Python | `game_shared/weapons/colt_python.{h,cpp}`, registry row | named set, no index enum |
| TMP | `game_shared/weapons/tmp.{h,cpp}`, `server/weapons/weapon_tmp.*`, `client/events/tmp_fire_event.*` | the weapon |
| tables | `tf_weapon_registry`, `tf_loadout_choice`, `tf_armoury`, `tf_accuracy`, `tf_ballistics`, `tf_carry`, `tf_bot_loadout`, `tf_occlusion`, `item_info.h` | the TMP rows (armoury item 1, `BULLET_PLAYER_9MM_TMP`) |

| Task | Folder | Status |
|---|---|---|
| P15av: the Colt Python on the human's v_ / p_ models and the named set | `p15av-colt-python-named-anims/` | READY (approved with the request; the self-test changes of design 6.2 are re-listed at the plan) |
| P15aw: the TMP (CS TMP, Semi + Full-Auto, chamber), loadout, armoury item 1, FGD | `p15aw-tmp/` | READY (approved with the request; the self-test changes of design 8.2 are re-listed at the plan) |

Order: P15av, then P15aw (both touch `TestNonMigratedUnchanged`, the registry and the skin lines; serialised to avoid conflicts), then P15au.3 so its gun-state
move covers both. Any order works; whichever merges later rebases.

## P15az - Default-map score display and round end, loadout keys, the gun state, shields (architect 2026-12-11; requested by the human directly, no product-owner round)

The human's six items of 2026-12-11, split into six tasks. Each folder has `description.txt` (the human's words for that task plus acceptance criteria)
and `architecture-design.md`.

- **P15az.1** (item 2): `tf_round_rules::Decide` ends a bomb-defuse round when every player of a team is dead also when the other team has nobody (a lone
  Rebel dead with no bomb -> Special Force win; a lone Special Force dead -> Rebel win; a lone Rebel dead with the bomb planted -> the bomb decides). The
  "(for now, round is not ended)" of the request is today's behaviour, pinned by two self-test checks that change.
- **P15az.2** (item 1): a pure rule `tf_score_panel::PanelFor` picks the top-centre display: bomb defuse = the team frames (SF wins | best-of target | REB
  wins); a Default deathmatch in MP (fy_, aim_, cs_, other maps) = YOU | empty | TOP; team deathmatch and free-for-all unchanged; SP none.
- **P15az.3** (item 3): the in-game loadout screen sets the engine cvar `ui_renderworld 1` while open (restored on close) and uses translucent colours;
  1 / 2 / 3 select a tab and apply it (close on "Applied", stay open on a refusal). No engine or mainui change.
- **P15az.4** (item 4, absorbs P15au.3): `CBasePlayerGun` (a weapon context, not the server entity `CBasePlayerWeapon`, see its D1) owns every gun-only
  member and offers `Clip` / `SetClip` / `MagazineSize` / `FullLoad` and `ReserveAmmo` / `SetReserveAmmo` / `MaxReserveAmmo` / `RoundsToReload`; the clip
  storage stays the generic item field and the reserve stays in the player (shared per ammo type).
- **P15az.5** (items 5 and 6): `CBasePlayerShield` (context; `DamageReduction()`, `IsBashable()`), `weapon_ballisticshield` (code `ballistic-shield`, id 43,
  Primary position 19, `WeaponClass::Shield`, 8.0 kg, hold `shielded`), the new 4-role **shield animation set** (idle, draw, holster, bash; bash required
  only for a bashable shield), back and ground rows, loadout row, armoury item 19, FGD, `call :skin ballistic-shield`.
- **P15az.6** (item 5, damage): `tf_shield` (pure: reduction, oriented box, segment test) and `tf_shield_server`: bullets stop at the first shield box on
  their path (falloff at the shield, then `max( 0, d - 80 )` to the holder as a generic hit); melee and blasts test the line source -> holder against the
  holder's own box. The box is the p_ model's `shield` bone hitbox posed as drawn (held: `Bip01 L Hand`; back: `Bomb` x the back row). **No hitbox is
  added to the player models** (the answer to the human's question, section 0 of that design). The pure JSON parsers move to `game_shared` so the server
  reads the back row.

| Module | Where | Change |
|---|---|---|
| round rules (pure) | `game_shared/tf_round_rules.cpp` | P15az.1: rows 4-6 of `Decide` |
| score panel (pure) | `game_shared/tf_score_panel.{h,cpp}` (new) | P15az.2 |
| HUD | `client/hud_round_clock.cpp`, `client/hud_panels_draw.cpp` | P15az.2 |
| loadout screen | `menu/tf_loadout_menu.*`, `menu/tf_menu_style.h`, `game_shared/tf_loadout_choice.*` | P15az.3 |
| weapon base / gun base | `game_shared/weapon_context.*`, `game_shared/weapons/tf_gun_weapon.*`, every gun context, `server/client.cpp`, `server/weapons.cpp`, `client/weapon_predicting_context.cpp` | P15az.4 |
| shield base / ballistic shield | `game_shared/weapons/tf_shield_weapon.*`, `ballistic_shield.*`, `tf_weapon_anim.*`, `tf_weapon_registry.*`, `server/weapons/weapon_ballisticshield.*` | P15az.5 |
| shield protection | `game_shared/weapons/tf_shield.*`, `server/tf_shield_server.*`, `server/tf_bullets.cpp`, `server/player.cpp`, `game_shared/tf_weapon_data_parse.*` | P15az.6 |

| Task | Folder | Status |
|---|---|---|
| P15az.1: a team round ends when a team is wiped out, even alone (every team-round map; shared `Eliminated`) | `p15az1-round-end-team-wiped/` | READY (test changes approved 2026-12-11) |
| P15az.2: top-centre score display on the default maps (team display keyed on `PlaysTeamRounds`) | `p15az2-top-scoreboard/` | READY, in development |
| P15az.3: see-through in-game loadout screen, keys 1 / 2 / 3 | `p15az3-loadout-quick-keys/` | READY |
| P15az.4: the gun state and the clip / reserve properties in `CBasePlayerGun` (absorbs P15au.3) | `p15az4-gun-state-clip-ammo/` | READY (test changes approved 2026-12-11) |
| P15az.5: `CBasePlayerShield` and the ballistic shield | `p15az5-ballistic-shield/` | READY (test changes and the shield-set convention approved 2026-12-11) |
| P15az.6: shield damage reduction, front held / back carried | `p15az6-shield-protection/` | READY after P15az.5 |
| P15az.7: fy_, aim_, cs_ play team rounds (new mode `Elimination`, shared `CTeamRoundModeBase`, SP stays classic) | `p15az7-team-rounds-default-maps/` | READY after P15az.1 (its test changes are the consequence of the human's answer, design 8.2) |

Order (updated 2026-12-11 after the human's answers): P15az.2 (in development) and P15az.3 independent; P15az.1 -> P15az.7; P15az.4 -> P15az.5 -> P15az.6.
The human chose team rounds on fy_ / aim_ / cs_ ("Default game play is team round"): P15az.7. `features.md` entries
for F15az.1-6 and the "P15au.3 absorbed by P15az.4" note are the product-owner's to add.
