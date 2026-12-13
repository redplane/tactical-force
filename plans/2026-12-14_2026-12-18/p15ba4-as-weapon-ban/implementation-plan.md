# P15ba.4: weapon ban on as_ maps: implementation plan

Task folder: this one. Design: `architecture-design.md` (READY; every decision approved by the human 2026-12-13, plan gate delegated). No existing test changes.

## Branches / PRs
- Fork `redplane/PrimeXT`: branch `tf/p15ba4-as-weapon-ban` from tag `tf-base-215`, PR into `master`, merge, tag `tf-base-216`.
- `hl`: branch `features/p15ba4-as-weapon-ban` from `main`: gitlink `game/primext` -> `tf-base-216`, this plan + evidence, rule line D8 in `CLAUDE.md` and in the "Project wiring - hl" block of every agent under `.claude/agents/`, `features.md` row.

## Changes (fork, `game/primext/`)
- `game_shared/tf_vip_rules.{h,cpp}`: menu-safe catalogue view: `kBannedPrimaries` (shield, AWP, AR-10, Dragunov, Scout), `BannedChoice` (Slot::Explosive or a listed class), `ClearBanned( Loadout &, bool active )` (cleared slot mask), `kBanCvar` / `kBanVip`, `BanContextForMode`, `BanContextForCreate`, `BanContextIsVip`.
- `game_shared/tf_vip_ban.h` (new, header only, client + server): registry view `BannedWeapon( WeaponClass, bool fragGrenade )` (Shield, SniperRifle, Frag grenade). The split of the design (the registry header is not in the menu target).
- `server/gamerules/tf_mode.h`: `ITfGameMode::WeaponBanned( pl, weaponId )` (default false). `server/gamerules/tf_vip_mode.cpp`: `CVipMode::WeaponBanned` = not the VIP and `BannedWeapon( registry class, tf_grenade blastKind == Frag )`.
- `server/tf_vip_server.{h,cpp}`: `Banned`, `RefusesBanned` (one `TFVIP ban refused` line a second), `ApplyBan` (clears every banned slot, one `TFLOADOUT vip-ban` line per slot, one notice "Not allowed on as_ maps: <name>").
- `server/tf_loadout_server.cpp` `Equip`: `ApplyBan` after `tf_map_loadout::Apply` (human spawn, round start and the in-game change all go through `Equip`; a banned primary leaves the slot empty and the next slot by weight is in hand).
- `server/gamerules/gamerules.cpp` `CanHavePlayerItem`: the D5 refusal (loose weapon, weapon box, armoury, grenade box, `give`).
- `server/bot/tf_bot_loadout_run.cpp`: the primary pool leaves out banned classes (`TFBOT loadout pool vip-ban removed=<n>` once a round); `server/bot/tf_bot_perception.cpp`: `FindWeaponsInReach` and the ground-item rating skip a banned weapon.
- `client/tf_loadout_client.cpp` (register `tf_loadout_ban`, cleared in `VidInit`), `client/hud_msg.cpp` (`MsgFunc_TFMode` sets it from the mode).
- `menu/tf_create_server_menu.cpp` (`OpenLoadouts` sets the context from its mode and map, opens `menu_tfloadout_create`), `menu/tf_loadout_menu.{h,cpp}` (`menu_tfloadout_create`; the main menu's `menu_tfloadout` clears the context before a game; cards marked "Not on as_ maps", rows marked, `OnCard` refuses, state dump `ban=` / `[banned]`).
- Test build only: `client/tf_vip_selftest.cpp` (`TestVipBanKinds`, `TestVipBanRegistry`, `TestVipBanAgreement`, `TestVipBanContext`, `TestVipBanLoadout`), `client/tf_bot_selftest.cpp` (one case: `RollPrimary` on a pool without sniper rifles), `server/tf_vip_test.{h,cpp}` (`tf_test_vip ban | banspawn | banpickup | banbot`).
- `TACTICAL_FORCE.md`: the ban in the "VIP assassination" section.
- No FGD, back-weapon, ground row or catalogue change (no new weapon). Database / network / env: none. Cvar: `tf_loadout_ban` (context, not archived).
- Deviation from the design text: the menu does not register the cvar (the client does; the menu sets and reads it by name, the engine creates it when the menu sets it first).

## Tests
- Self-tests as listed above (both views of the ban, the catalogue agreement over every row, the contexts, the loadout clearing incl. shield-only and all-allowed, the bot pool roll).
- `tf_test_vip` stages in the running game: `ban`, `banspawn` (AWP, Glock, knife, M61, flashbang), `banpickup` (weapon, box, armoury), `banbot`.
- Existing tests touched: none.

## Evidence (test build, `TF_EXPECT_KIND=test`, `TF_LOADOUT_DIR=.tools\loadout\p15ba4`, `TF_NO_MOUSE=1`, 1600x900)
`evidence/*.cfg` and extracts; screenshots under `.tools/shots/p15ba4` (not committed). Items 1 to 6 of the design (6.4): self-tests, MP as_oilrig spawn / pickup / armoury, 5 bot rounds, three menu screenshots, regression (de_dust2_cz MP, SP as_oilrig), real-build smoke.

## Results (implemented 2026-12-13)

Fork PR `redplane/PrimeXT` #217 (merged), tag `tf-base-216`. Test and real x64 builds clean, menu DLL built with both. Evidence: `evidence/*.cfg` (the run scripts) and `evidence/extract-*.txt` (log extracts); screenshots under `.tools/shots/p15ba4` (not committed).
- Self-tests (`extract-mp.txt`): `tf_vip_selftest` 72 passed, 0 failed (14 new: kinds, registry, catalogue agreement, contexts, loadout clearing); `tf_bot_selftest` 410 passed, 0 failed (1 new: the Sniper roll on a pool without sniper rifles); `tf_loadout_selftest` 211 passed, 0 failed.
- MP as_oilrig, host a non-VIP with the AWP / Glock / knife / M61 / flashbang loadout (`extract-mp.txt`, `mp-spawn-hud.png`): two `TFLOADOUT vip-ban` lines (primary, explosive) on the spawn and on the round start, the host holds Glock, knife, flashbang with the Glock in hand (the non-trivial case: a banned primary and an allowed secondary), the notices "Not allowed on as_ maps: AWP / M61" show. `tf_test_vip ban`: AWP, shield, M61, Scout, Dragunov, AR-10 banned; AUG A1, SG552, flashbang allowed; the VIP is exempt (his AWP / M61 answer 0, his kit complete, `mp-vip-exempt.png`). `banpickup`: a loose weapon, an armoury item (AWP, shield, AR-10) and an M61 box are refused with the slot free; AUG A1 and the flashbang are taken; `give weapon_awp / weapon_m61 / weapon_ballisticshield` refused (`TFVIP ban refused`). `banspawn` equals the expectation. After a VIP kill (`extract-boxes.txt`): of the two death boxes the shield stays (`banned-taken=0`) and, with the slot freed, the Desert Eagle is taken.
- Bots (`extract-bots.txt`, `extract-bots-loadouts.txt`): `tf_bot_quota 8`, 5 rounds: `banbot` ok every round (0 banned weapons among 7 to 8 living non-VIP bots); 36 round primaries rolled, none of them AWP, Scout, Dragunov, AR-10, shield or M61; `TFBOT loadout pool vip-ban removed=4` once a round; the Sniper class rolls other primaries.
- Menu (`extract-menu.txt`, `menu-*.png`): Create server, Default mode, as_oilrig -> Loadouts: banned cards (AR-10, AWP, shield, Dragunov, Scout, M61) read "Not on as_ maps", the loadout rows read "AWP - not on as_ maps" and "M61 - not on as_", a click on a banned card is refused with "Not available on as_ maps (VIP rounds)"; another map, another mode (Team Deathmatch) and the main menu entry: `ban=none`, nothing marked; in game on as_oilrig (`menu-ingame-as-oilrig.png`): `ban=vip`, rows marked, read-only as before.
- Regression: de_dust2_cz MP (`extract-dust.txt`): AWP, M61 given, a Scout, an M61 box and an AR-10 armoury taken, `ban=none`; SP as_oilrig (`extract-sp.txt`): `mode=classic`, the whole loadout given, shield, Scout, M61 taken, `ban=none`.
- Real-build smoke (`extract-real-mp.txt`, `extract-real-sp.txt`): MP as_oilrig: `vip-ban` lines, the Glock in hand, `TFMODE client mode=5`, `tf_loadout_ban` is "vip"; SP as_oilrig: whole loadout, `tf_loadout_ban` empty; no `Host_Error` in any run.
- Deviations: (1) the menu does not register `tf_loadout_ban` (the client does; the menu sets and reads it by name). (2) `banpickup ... box` of a freshly spawned primary is not used as evidence (the stage's box is not taken even in a mode that bans nothing: a dropped item with no default ammo hits the slot rule); the boxes are proven with the M61 box and with the real death-drop boxes (`banboxes`). (3) The pure `ClearBanned` helper is tested and used by the menu rules only; the server's `ApplyBan` asks the mode per weapon (so the VIP stays exempt), `TestVipBanAgreement` keeps both equal. (4) The Create server screen's loadout button opens `menu_tfloadout_create` (a second command) so the main menu's `menu_tfloadout` can clear the context; mainui is not edited. (5) A Rebel carrying the C4 and the ban are independent: nothing else changed.
