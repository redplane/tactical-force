# P15cq.1: Weapon rules of a hostage round: implementation plan

Status: PLAN ONLY, waiting for the human's approval. Design: `architecture-design.md` (D1.1-D1.8), decisions H54-H56, H80.
Code read at `game/primext` = `tf-base-416`.

## Branch / PR plan

- Fork `redplane/PrimeXT`: branch `tf/p15cq1-hostage-weapons` from the latest `tf-base-N` tag (now `tf-base-416`), PR into `master`, merge, tag `tf-base-417` (or the next free N; P15cq.2 may take one first, I rebase on the newest tag when I start).
- `hl`: branch `features/p15cq1-hostage-weapons` (worktree `D:\big-projects\hl-wt-p15cq1`, created from `features/p15cq-hostage-followup`), PR base `features/p15cq-hostage-followup` (stacked on the sprint plan branch; or `main` if the plan branch is merged first) bumping the `game/primext` gitlink and carrying this plan file. Ready for review, not merged by me.
- No database, no API, no new environment variable, no new cvar.

## Changes (paths relative to `game/primext/`)

1. `game_shared/tf_hostage_ban.h` (rewrite, engine-free): `enum class Team { Rebel, SpecialForce, Other }`, `enum class Use { Loadout, Pickup }`, `Allowed( Team, WeaponClass, bool explosiveGrenade, Use )`, `Banned()` (negation), `IsExplosiveGrenade( int weaponId )` declaration. Rules (D1.1):
   - Rebel + Loadout: Pistol, Shotgun, SubmachineGun, Melee, Shield, Equipment, Tool; Grenade only when explosive (flashbang stays banned); rifles, marksman, sniper, machine guns banned (allow-list: a class added later is banned until allowed).
   - Rebel + Pickup: everything.
   - Special Force (both uses): everything except an explosive Grenade.
   - Other: everything.
   - `RebelMayCarry` / `RebelBanned` removed (only users: `tf_hostage_mode.cpp`, `TestHostageBan`).
2. `game_shared/tf_hostage_ban.cpp` (new): `IsExplosiveGrenade` = `tf_grenade::DefFor( id ) && blastKind == Frag` (D1.2). Added to the three build lists that already compile `game_shared/tf_hostage_rules.cpp`: `client/CMakeLists.txt`, `CMakeLists.txt` (menu/top level), `server/CMakeLists.txt`. I will check that `weapons/tf_grenade.cpp` is already in each list (the selftest in the client needs it); if a list lacks it I add it and say so in the PR.
3. `server/gamerules/tf_mode.h`: new virtual `PickupBanned( const CBasePlayer *pl, int weaponId ) const { return WeaponBanned( pl, weaponId ); }` (D1.3); VIP, Zombie, Ghost keep today's behaviour.
4. `server/gamerules/tf_hostage_mode.cpp`: `WeaponBanned` = Ghost rule, then `Banned( team, class, explosive, Use::Loadout )`; new `PickupBanned` override = Ghost rule (`CTeamRoundModeBase::WeaponBanned`), then `Use::Pickup`. Team from `pl->m_tfTeam` mapped to the local enum; no player or unknown weapon -> not banned.
5. `server/tf_vip_server.h/.cpp`: new `PickupBanned( pl, weaponId )` (mirror of `Banned`, calls `Mode()->PickupBanned`); `RefusesBanned` uses it (the Ghost-rule branch stays first). Hostage-round refusal log becomes `TFLOADOUT hostage-ban refused player=%d weapon=%s via=pickup team=%d`. `ApplyBan` stays on `Banned` (loadout); its hostage chat text "Rebels may not carry this in a hostage round" becomes "Not allowed in a hostage round: %s" (now also true for Special Force's frag).
6. `server/bot/tf_bot_perception.cpp`: the pick-up checks at lines ~116 and ~129 (low-ammo weapon in a slot) and ~635 / ~642 (weapon pick-up targets) switch to `PickupBanned`. The kit checks (`tf_bot_loadout_run.cpp:50`, `tf_bot_grenade_run.cpp:120-122`, `tf_bot_manager.cpp:1315,1327`) stay on `Banned` (D1.4, D1.6): no code change, behaviour follows from item 4 (Rebel bots get frags, no flashbang; Special Force bots flashbang, no frag; `meleeOnly` still only the Ghost rule).
7. `game_shared/bot/tf_bot_pickup.h/.cpp` (new, pure, in the existing bot-selftest build list): `ItemSeen`, `kHostageRebelPickupRoute = 15 * 39.37`, `PickBestItem` (D1.7): skips `routeLen < 0` or `> maxRoute`; skips an item for which `ShouldPickUp( carried, class, d, p, false )` is false; best = highest rank beating the carried class (rank taken from the same table as `ShouldPickUp`: I expose it as `PickUpRank( class, d, p )` in `tf_bot_combat.h/.cpp` and `ShouldPickUp` calls it, behaviour unchanged), tie -> shorter route.
8. `server/bot/tf_bot_perception.cpp` (D1.8): new `HostageRebelPickup( pl )` (Rebel, `Mode::HostageRescue`, not a Ghost Rebel). For such a bot the item scan collects every visible candidate (not only the nearest, same 600 u sphere, same `TFRadar_IsPointSpottedBy` visibility, classes 0-5, `PickupBanned` check), measures the route length with the bot's existing path search (at most 4 searches per perception tick, candidates beyond 600 u straight are skipped, round-robin so every candidate gets measured over a few ticks), and puts `PickBestItem`'s choice in `pc.item`. The scan is also run for it when `tf_bot_pickup_weapons` is 0. Other bots and modes: unchanged code path.
9. `server/bot/tf_bot_brain.cpp` (~line 553): for a hostage-Rebel bot the pick-up step ignores `PickupEnabled()` and `roleFree` also accepts `Role::GuardHostages` (not a hunter in a chase; the role enum may not exist yet before P15cq.9, so I use the role the Rebel bots hold at their posts today, found in `tf_bot_hostage_run.cpp`, and name it in the PR), still requires `!haveSeen`. After the pick-up the bot returns to its post by the existing task stack. One log line per choice: `TFBOTH pickup slot=%d item=%d class=%d route=%.0f`.
10. `server/tf_hostage_test.cpp` (test build): new stages `tf_test_hostage weapons` and `tf_test_hostage botpickup` (see tests). Registered in the existing command and its usage text.
11. `client/tf_hostage_selftest.cpp`: `TestHostageBan` rewritten, new `TestExplosiveGrenade`, both registered in the runner. `client/tf_bot_selftest.cpp`: new `TestPickBestItem` (+ `TestPickUpRank` pinning that `ShouldPickUp` is unchanged), registered.
12. `TACTICAL_FORCE.md`: the "Rebel weapon ban in a hostage round (P15cm.7b, H48)" paragraph (line ~2971) rewritten for H54-H56 and P15cq.1 (pure allow-list, two uses, split hook, bot pick-up).
13. hl repo: `CLAUDE.md` and the agent wiring blocks under `.claude/agents/` do not mention H48 in the lists I read (the hostage paragraph says "Rebel weapon limit (H48): ... no grenade of any kind"). I update that sentence in `CLAUDE.md` and in each agent file that carries the same paragraph (kept in sync, as the project asks): "Rebel weapon limit (H54-H56): a Rebel carries only secondaries, shotguns, sub machine guns, the knife, the ballistic shield and the frag grenade; Special Force no frag; a Rebel picks up anything". Plus the gitlink bump.
14. No weapon is added: the FGD, loadout catalogue, ballistics and data-file rules do not apply.

Not in scope (other tasks): P15cq.9's guarding role changes and the H37 reversal (Rebel bots hold fire for hostages not led by Special Force; frag care), Rebel bots throwing frags near hostages (P15cq.9); I only make sure they are given frags.

## Test cases

### `client/tf_hostage_selftest.cpp` `TestHostageBan` (rewritten, approved H80)
Loop over every registry weapon (`tf_weapon_registry`), both teams, both uses, with `explosive = IsExplosiveGrenade( id )`:
- Rebel Loadout allowed: pistols, shotguns, SMGs, melee, shield, C4 (Equipment), Tool, the M61; banned: flashbang, every rifle, marksman, sniper, machine gun. Asserted per weapon and per class.
- Rebel Pickup: allowed for every weapon (including M61, flashbang, AWP, AK-47).
- Special Force: M61 banned for Loadout and Pickup; flashbang and every gun, melee, shield, C4 allowed for both.
- Team `Other`: everything allowed, both uses.
- An unknown future class value (cast int beyond the enum, if the enum allows it) is banned for the Rebel loadout (allow-list), allowed for Pickup.
- The class count pin `(int)WC::Shield == 10` kept.

### `TestExplosiveGrenade` (new)
`IsExplosiveGrenade( WEAPON_M61 )` true; `WEAPON_FLASHBANG` false; `WEAPON_AK47` false; `WEAPON_KNIFE` false; 0, -1 and `MAX_WEAPONS` false.

### `client/tf_bot_selftest.cpp` `TestPickBestItem` (new)
- n = 0 -> -1.
- Only a pistol on the ground -> -1 (never wins).
- Carried SMG: rifle at 12 m vs AWP-class sniper at 8 m (non-Careful) -> rifle index; Careful difficulty >= 2 -> sniper ranks first (follows `ShouldPickUp`).
- A rifle beyond `maxRoute` -> skipped; `routeLen < 0` (no route) -> skipped; the only item skipped -> -1.
- Carried rifle, ground SMG / shotgun -> -1 (nothing better); carried class -1 (empty-handed) takes any rifle.
- Tie of equal rank -> the shorter route; route exactly `maxRoute` is accepted.
- `TestPickUpRank`: `ShouldPickUp` results over every (carried, ground, difficulty, personality) combination identical to the pre-change table (golden values copied from the current function).

### Server stage `tf_test_hostage weapons` (test build, `cs_office`, scratch `TF_LOADOUT_DIR`, `tf_dev_melee_only` not relevant on cs_)
- A Rebel and a Special Force bot get a scratch loadout of AK-47 + M61 + flashbang. Log: Rebel keeps the M61, loses the AK-47 and the flashbang (`TFLOADOUT hostage-ban` lines); Special Force keeps the AK-47 and the flashbang, loses the M61.
- An AK-47 and an M61 dropped in front of each: the Rebel picks up both; the Special Force player is refused the M61 (`TFLOADOUT hostage-ban refused ... via=pickup team=`) and takes the AK-47. Armoury and weaponbox variants each checked once.
- Next round (`tf_dev_round_restart`): the Rebel has no AK-47 (D1.5: `Equip` calls `Strip` first and `RespawnSurvivor` re-equips; the stage proves it, and if a survivor keeps items I add the `OnRoundBegun` strip with a `TFLOADOUT hostage-ban stripped` line).
- Run in a Default and a Ghost `cs_` match: the Ghost Rebel keeps the Ghost rule (melee, flashbang, shield only; picks up nothing banned by Ghost, refusal line is the Ghost one); also `tf_mode classic` on the same map: nothing banned (every other mode unchanged), and VIP (`as_`) still refuses through its own line.
- Single-player: hostage rescue is multiplayer only (H3), so SP is checked only as "the stage is refused / the rules do not engage"; recorded in evidence.

### Server stage `tf_test_hostage botpickup`
- Guarding Rebel bot with an MP5; an AWP and an M4A1 placed 8 m and 12 m away (route within 15 m): it takes the M4A1 (class Rifle ranks over Sniper for a non-Careful bot; `TFBOTH pickup` line), returns to its post. A second run with an item at 20 m route (behind a wall so straight < 600 u but route > 15 m): not taken. A third run with an enemy in sight: the bot does not move (`!haveSeen`). A fourth run with `tf_bot_pickup_weapons 0` (default): still picked up; a Special Force bot with the same items and the cvar 0: does not move; with the cvar 1 never targets an M61.
- Natural 5 v 5 `cs_office` round (bots only): `TFBOT` kit lines show Rebel bots with an M61 and no flashbang, Special Force bots with a flashbang and no M61; no crash, no `Host_Error`.

### Builds and smoke
x64 real build and test build clean; real-build smoke run (`scripts\smoke-map.bat`, `logcheck --quiet`) on `cs_office`; test-build self-test run (`tf_hostage_selftest`, `tf_bot_selftest`) all pass; listen server with a second client on `cs_office`.

## Existing tests touched

- `TestHostageBan` (client/tf_hostage_selftest.cpp): rewritten, approved by H80 (it reads `RebelMayCarry` / `RebelBanned`, which go away).
- None else: I grep for other readers of `RebelMayCarry`/`RebelBanned` (only the selftest and `tf_hostage_mode.cpp` today). `ShouldPickUp` keeps its behaviour (pinned by the new `TestPickUpRank`); existing bot self-tests untouched.

## Database impact / environment variables

None / none. No README table change.

## Risks and notes

- `ITfGameMode` gains a virtual: every mode compiles unchanged through the default.
- Frag and flashbang share `WeaponClass::Grenade`, so the verdict depends on `tf_grenade::DefFor`; a grenade type with no table row counts as not explosive (cannot happen: `TestGrenadeTable` pins rows).
- Route measurement cost is capped at 4 searches per perception tick per bot, only for hostage-round Rebel bots with a visible candidate.
- `tf_vip_server::ApplyBan` chat wording changes (cosmetic).

## Implementation notes (deviations found while building; approved plan otherwise followed)

- `tf_hostage_ban.cpp` is added to the client and server build lists only (the menu does not compile the header).
- **Bot grenade kit** (not in the design): `BotGrenadeCounts` got a `bannedFlash` parameter (`tf_bot_grenade.h/.cpp`, `tf_bot_grenade_run.cpp`), because the bots' kit topped up the flashbang whenever the frag was the only banned one. New `TestBotGrenadeCountsHostage`. Result in the live run: Rebel bots 2 frags and no flashbang, Special Force bots 2 flashbangs and no frag.
- **Take-over of a slot weapon**: one weapon per HUD slot, so a bot with a primary in hand drops it at the new weapon and takes the new one (the existing low-ammo flow `m_lp*`); `ItemInfo` gained `hostagePick`, `route`, `weaponId`. The primary is the HUD-slot-0 item (the server's `m_rgpPlayerItems[0]` is not indexed by HUD slot). The brain lets a hostage Rebel bot leave a walk to unseen news (`HuntEnemy`) for the weapon; an enemy in sight (`haveSeen`) still blocks it. Guarding role used: `Role::None` and `Role::GuardHostages` (the roles Rebel bots hold at their posts today).
- Route length is the bot's path cost (`CTfBot::RouteCostTo` wraps `PathCostTo`), 99999 = no route.
- Test-build stages: `tf_test_hostage weapons`, `weapons-check`, `weapons-give <client#> <classname>`, `botpickup`, `botpickup-enemy`.
