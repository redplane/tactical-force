# P15t implementation plan: dropped weapons carry the reserve; bots carry 1-2 reserve magazines

Phase: PLAN (no code yet). No architecture-design.md (like P14z2/P15s2). description.txt is final (Q1-Q3 answered in it).

## Branch / PR plan
- Fork `redplane/PrimeXT`: `tf/p15t-drop-with-reserve` from `tf-base-139` (P15s2; verify it is still the latest tag), PR into `master`, merge commit, tag `tf-base-140`.
- `hl`: `features/p15t-drop-with-reserve-ammo` from `main`, worktree `D:\big-projects\hl-p15t` with its own dist (never the user's `dist\x64`, never the user's running game). The PR holds this folder (description, plan, evidence), the `game/primext` gitlink bump to `tf-base-140`, and the README/doc line if any. No engine change.
- No new weapon, no NPC: no FGD, back-weapon or ground-row change. No new environment variable. No database.
- Fork commits touching `kbd`/`config` need no `Backport-of` trailer (new work).

## Findings (verified in the code)
- Death drop: `CBasePlayer::PackDeadPlayerItems`, `GR_PLR_DROP_GUN_TF` branch (player.cpp ~421): `ChooseDeathDrops` picks primary then secondary, `TF_DropWeaponInBox` per weapon, `RemoveAllItems( TRUE )`. This branch is the one for every MP mode (classic, bomb defuse, TDM), humans and bots.
- G drop: `DropPlayerItem( name )` -> `TF_DropItem( item )` (also used by `give`-replace and the bot brain `tf_bot_brain.cpp:515`) -> `TF_DropWeaponInBox` -> `TF_PackWeaponInBox` (weapons.cpp ~1632; the one path of every drop incl. the NPC death drop `npc_human.cpp:282`). `TF_DropWeaponInBox` already reads the reserve into `iReserve` and passes it as `reserveKept`, which is only logged.
- `CWeaponBox::PackAmmo( iszName, iCount )` exists; `CWeaponBox::Touch` already hands box ammo to the picker through `GiveAmmo( n, name, MaxAmmoCarry )` (capped at the carry limit, the rest stays in the box, logged `TFDROP box ammo`). So acceptance 2 needs no pick-up change; the existing slot rules and the P14z2 / P15s2 behaviour stay untouched.
- `drop` client command: client.cpp ~625 -> `DropPlayerItem( argv1 )`. The G bind is set by the client in `client/hud_redraw.cpp` ~59 (`bind g drop` when nothing is bound to `drop`); `gfx/shell/kb_def.lst` ("g" "drop") and `kb_act.lst` ("drop" "Drop weapon") list it for the keys menu.
- Bot reserve: `CTfBot::TopUpReserve` (server/bot/tf_bot_loadout_run.cpp ~77) called every frame from tf_bot_manager.cpp:833 with `tf_bot_unlimited_ammo`; pure rule `ReserveTopUp` in game_shared/bot/tf_bot_combat.cpp ~109; self-tests client/tf_bot_selftest.cpp 1056-1060.

## Design

### 1. Pure rules (game_shared, shared by server and self-tests)
In `game_shared/weapons/tf_loadout.h/.cpp` (namespace `tf_loadout`, where `ChooseDeathDrops`, `CanDrop`, `kDropRepickDelay` already live):
- `kDropReserveHoldSeconds = 1.0f`.
- `DropReserveSplit( const int *ammoType, int n, const int *reserveOfType, int *outPacked )`: for the dropped weapons in drop order (primary first), the whole reserve of an ammo type goes to the first dropped weapon of that type; every later weapon of the same type gets 0; weapons with no ammo type (type < 0) get 0. (Q1, death drop.) If only the secondary is dropped, it takes the reserve.
- `DropKeyDecision`: small state machine `DropKey { bool down; float downAt; bool fired; }` with `OnDown( now )`, `OnUp( now )` -> `Tap | None`, `Think( now )` -> `HoldFire | None`. Rules: down starts the timer (a second down while down is ignored); `Think` returns HoldFire once when `now - downAt >= 1.0 s` and sets `fired`; `OnUp` returns Tap if released before 1.0 s and not fired, otherwise None (a release after the hold fired does nothing more). (Q2.)

In `game_shared/bot/tf_bot_combat.h/.cpp`:
- `BotReserveRefill( int reserve, int maxClip, int maxCarry, bool enabled, int magazines )`: when enabled, `maxClip > 0` and `reserve <= 0` returns `min( magazines * maxClip, maxCarry )` (`magazines` clamped to 1..2); otherwise returns `reserve` unchanged. Replaces `ReserveTopUp` (which is removed together with its five self-test lines, see "Existing tests touched").
- `BotSpawnReserve( int maxClip, int maxCarry, int magazines )` = same amount (used at spawn). Magazines are rolled `RANDOM_LONG( 1, 2 )` by the caller so the rule stays testable.

### 2. Server: the pack
- `TF_PackWeaponInBox` (weapons.cpp): the last parameter changes meaning from `reserveKept` (logged) to `reservePacked`: after `PackWeapon`, if `reservePacked > 0` and the weapon has an ammo type, `pWeaponBox->PackAmmo( ALLOC_STRING( pszAmmo1 ), reservePacked )` (PackAmmo caps at the carry limit). The log line becomes `TFDROP <class> clip=%d reserve-packed=%d reserve-left=%d staytime=...` (both the MP and the SP variant). The NPC call site passes 0 and is untouched (acceptance 6).
- `CBasePlayer::TF_DropWeaponInBox( item, origin, velocity, bool withReserve = false, int reserveOverride = -1 )`: with `withReserve` it takes `m_rgAmmo[type]` (or the override from the death split), packs it and sets `m_rgAmmo[type] = 0` for the amount that went in. Without it: exactly today's behaviour (reserve stays, logged as left).
- Death drop: `PackDeadPlayerItems` builds the per-type reserve table from `m_rgAmmo` before dropping, calls `DropReserveSplit` over the chosen drops (primary first), and passes each box its share. `RemoveAllItems( TRUE )` then discards the rest as today. The MAC-10 + USP case: the MAC-10 box holds its magazine + the whole `45acp` reserve, the USP box only its magazine. Applies to humans and bots (bots are `CBasePlayer`s on the same path).
- G drop: `TF_DropItem( item, bool withReserve = false )`; `DropPlayerItem( name, bool withReserve = false )`. A held drop takes the whole reserve of the type even if another carried weapon uses it (Q1), so after `MAC-10 hold drop` the USP keeps its magazine and the player's `45acp` reserve is 0. Callers `give`-replace (player.cpp ~5148) and the bot brain keep the tap variant (default false).

### 3. G key: tap vs hold (server decides; same in SP and MP)
- Client (`client/`): register `+tfdrop` / `-tfdrop` (`gEngfuncs.pfnAddCommand`, in `HUD_Init`/`CHud::Init`), which send `tf_dropdown` / `tf_dropup` with `pfnServerCmd`. No new IN_ bit, no engine change.
- Bind migration, in the existing first-redraw bind check (hud_redraw.cpp ~59): if no key is bound to `drop` and none to `+tfdrop`, `bind g +tfdrop` (was `bind g drop`). If a key is bound to the plain `drop` (the previous default `g` saved in the player's config.cfg, or the player's own key), rebind that key to `+tfdrop` once, logged (`TF: key X moved from drop to +tfdrop`), because a plain `drop` bind never sends a release and cannot tell tap from hold. A player who wants the old behaviour can bind `drop` again after the migration (guard: migrate only once, cvar `tf_drop_bind_rev`, archived). `kb_def.lst` ("g" "+tfdrop") and `kb_act.lst` ("+tfdrop" "Drop weapon (hold: with ammo)") updated.
- Server (`client.cpp` ClientCommand): `tf_dropdown` / `tf_dropup` handled next to `drop`; they call `CBasePlayer::TF_DropKeyDown/Up`. `CBasePlayer` owns one `DropKey` (reset at spawn, death, disconnect, intermission and when the active weapon changes: the hold is cancelled, no drop).
- `PlayerPreThink` (runs every server frame, SP and MP) calls `DropKey::Think( gpGlobals->time )`; HoldFire runs `TF_DropItem( active, withReserve = true )` at the 1 s mark; Tap (on `tf_dropup`) runs `TF_DropItem( active, false )`. Time is `gpGlobals->time`, no static clock.
- The `drop [name]` console command = the **tap variant**: it drops at once, magazine only, as today (scripts and binds that exist keep working). New `dropreserve [name]` (client command) = the hold variant at once, for scripts and tests. Both use the existing `DropPlayerItem` guards (dead, spectator, observer, game over).
- If the held weapon cannot be dropped (`CanDrop` false: the C4 etc.) or no weapon is in hand: nothing happens, tap and hold alike.

### 4. Bots (acceptance 5)
- `CTfBot`: `TopUpReserve( bool )` is replaced by `RefillReserve( bool enabled )`, same call site (tf_bot_manager.cpp:833, after `pfnRunPlayerMove`, `enabled = tf_bot_unlimited_ammo != 0`). Per carried weapon with an ammo type (not the C4): if the type's `m_rgAmmo` is 0 -> `BotReserveRefill( 0, iMaxClip, iMaxAmmo1, enabled, RANDOM_LONG( 1, 2 ) )`, logged once per refill: `TFBOT reserve refill slot=%d weapon=%s magazines=%d reserve=%d`. A shared type (45acp) is refilled once per type (the first weapon visited, primary first, sizes the magazine); the second weapon then sees a non-zero reserve.
- Spawn reserve: a per-life mask `m_reserveInit` (reset in `ResetLife`, which runs on death). On the first alive frame, for each ammo type of the carried weapons not yet initialised, `m_rgAmmo[type] = BotSpawnReserve( clip, carry, RANDOM_LONG( 1, 2 ) )` (primary first for a shared type), logged `TFBOT reserve spawn ...`. `GiveRolledPrimary` clears the bit of the new weapon's type so a re-rolled primary gets its 1-2 magazines. Ammo picked up from a box is not reset (the init happens once per type per life).
- `tf_bot_unlimited_ammo 0`: both functions return the reserve unchanged: normal reserve, no refill, no spawn override (acceptance 5, last sentence).
- Never above the carry limit: `min( magazines * clip, maxCarry )` (a weapon whose carry limit is under 2 magazines is capped).
- Result: a bot killed holding an SG 552 (clip 30, 556nato) drops its magazine + 0..60 reserve through the same death-drop path (0 when it died right after the reserve ran out, before the refill frame).

### 5. Docs
- `game/primext/TACTICAL_FORCE.md`: the weapon-drop section (P12m rule reversed for the death drop and the held G drop), the key table (G tap / hold, `drop`, `dropreserve`, `+tfdrop`), the bot ammo section (replaces the P15o "at least one magazine" text), the new self-tests and TFDROP/TFBOT log lines. The CLAUDE.md files / agents blocks need no change.

## Changes (files)
Fork `game/primext/`:
- `game_shared/weapons/tf_loadout.h`, `tf_loadout.cpp`: `kDropReserveHoldSeconds`, `DropReserveSplit`, `DropKey`.
- `game_shared/bot/tf_bot_combat.h`, `tf_bot_combat.cpp`: `BotReserveRefill`, `BotSpawnReserve`; remove `ReserveTopUp`.
- `server/weapons.h`, `server/weapons.cpp`: `TF_PackWeaponInBox` packs the reserve, new log fields.
- `server/player.h`, `server/player.cpp`: `PackDeadPlayerItems` (split), `DropPlayerItem` / `TF_DropItem` / `TF_DropWeaponInBox` (`withReserve`), `DropKey` member + down/up/think, `PlayerPreThink` hook, resets.
- `server/client.cpp`: `tf_dropdown`, `tf_dropup`, `dropreserve`.
- `server/bot/tf_bot.h`, `tf_bot_loadout_run.cpp`, `tf_bot_manager.cpp` (call site), `tf_bot.cpp` if the reset needs it: `RefillReserve`, spawn reserve.
- `client/` (`hud_redraw.cpp` bind migration, the HUD init file for `+tfdrop`/`-tfdrop`), `game_dir/gfx/shell/kb_def.lst`, `kb_act.lst`.
- Test build only (`#ifdef TF_DEV_TESTS`): `server/game.cpp` new `tf_test_dropreserve`; `client/tf_weapons_selftest.cpp`, `client/tf_bot_selftest.cpp` additions.
- `TACTICAL_FORCE.md`.
`hl`: this folder (`implementation-plan.md`, evidence), gitlink bump. `scripts/` unchanged unless the run script needs a bot-evidence cfg.

## Test cases
Self-tests (test build, `TF_DEV_TESTS`), no new existing-test file:
1. `client/tf_weapons_selftest.cpp`, `DropReserveSplit`: MAC-10 + USP (both 45acp, reserve 90) -> {90, 0}; AK-47 + USP (different types) -> each its own; primary only; secondary only (takes it); reserve 0 -> {0, 0}; weapon with no ammo type -> 0; order matters (primary first); n = 0.
2. Same file, `DropKey`: tap at 0.2 s -> Tap on up, no HoldFire; down 1.0 s exactly -> HoldFire at the mark (once), later up -> None; hold 0.99 s then up -> Tap; double down ignored; up without down -> None; reset clears; Think without down -> None; two consecutive presses are independent.
3. `client/tf_bot_selftest.cpp`, `BotReserveRefill` / `BotSpawnReserve`: reserve 0, clip 30, carry 90: 1 mag -> 30, 2 mags -> 60; carry 40, 2 mags -> 40 (never above the limit); reserve 10 -> unchanged; disabled -> unchanged; clip <= 0 -> unchanged; magazines clamped (0 -> 1, 5 -> 2); SG 552 range 30..60.
4. `tf_test_dropreserve <client#> [death|hold|tap|shared|report]` (server, active rules class: run in SP and on a listen server): gives the carried set, sets reserves with `m_rgAmmo`, runs the path through the real functions and logs the box contents (`TFDROP` lines) plus one PASS/FAIL line:
   - `hold`: AK-47 + USP, reserve 90; hold-drop the AK -> box clip + 90, player reserve 0 for that type, USP untouched; `tap`: reserve stays; `shared`: MAC-10 + USP: hold-drop the MAC-10 -> box has the whole 45acp reserve, the USP keeps its magazine only (acceptance 7); hold drop of the USP while the MAC-10 is carried takes the whole reserve too (Q1); the non-trivial multi-weapon case selects the next weapon (P14z) in both.
   - `death` (MP only): kills the player holding MAC-10 + USP with reserve -> two boxes (primary 45acp reserve, secondary magazine only); pick-up by a second player gives the weapon + reserve capped at the carry limit; a player already carrying that slot: existing rules (`TestDropRepick`-style check unchanged).
   - Timing: the real key path through `tf_dropdown`/`tf_dropup` with a simulated clock is not possible server-side, so the test drives `DropKey` through the player's `TF_DropKeyDown/Up/Think` with explicit times (`tf_test_dropreserve key <client#> <downAt> <upAt>`), covering tap, hold at the 1 s mark, release after hold, weapon switch during hold (cancel), death during hold (cancel).
5. Bot checks in the existing bot evidence flow: `tf_bot_*` test commands (`TFBOT ammo set` already exists) set a bot's reserve to 0 and the log shows `TFBOT reserve refill ... magazines=1|2`; a spawned bot logs `TFBOT reserve spawn`; kill a bot (SG 552): the box log shows clip + reserve in 0..60; `tf_bot_unlimited_ammo 0`: no refill, no spawn override.
6. Branch coverage: each branch of the pure rules is in 1-3; the server paths (withReserve true/false, ammo type missing, reserve 0, cap on PackAmmo, key cancelled, `CanDrop` false, no active weapon) in 4.

## Existing tests touched (need approval)
- `client/tf_bot_selftest.cpp` lines 1056-1060 test `ReserveTopUp`, which the description replaces ("replaces the P15o at-least-one-magazine top-up"). They are removed/replaced by the cases in 3 above together with `ReserveTopUp`. This is a required, human-decided behaviour change; I ask for your approval to edit these 5 lines (no other existing test changes).
- Any evidence/test script or self-test that greps `reserve-kept=` or `TFBOT ammo unlimited` is updated to `reserve-packed=`/`reserve-left=` / the new TFBOT lines (will be listed when found; the P12m self-tests that assert "the reserve stays" use the tap variant and keep passing unchanged).

## Evidence runs (test build, `TF_EXPECT_KIND=test`, separate worktree dist, no mouse capture / focus steal)
1. SP (`scripts\run.bat x64 +map <sp map>`, no mouse grab): `tf_test_dropreserve hold|tap|shared`, TFDROP lines, screenshots of the box on the floor; MAC-10 hold drop with the USP carried.
2. MP listen server `+maxplayers 4` with a second client: death drop for a human (MAC-10 + USP, AK + USP), pick-up by the second client with the reserve (log `TFDROP box ammo`), in classic, bomb defuse and TDM (`tf_mode` switch); hold/tap through the real `tf_dropdown`/`tf_dropup` commands (timing from the log timestamps); bots: spawn reserve, refill at 0, SG 552 bot kill drop box contents, `tf_bot_unlimited_ammo 0`.
3. Real-build smoke run (`build-game.bat x64`): SP map and listen server with a second client, no `Host_Error`, `+tfdrop` bind present, `drop` still works. Evidence under `evidence/` (log excerpts, small screenshots only).

## Not changed
NPC death drops (SP NPCs, pass 0), armoury_entity, the C4 (`CanDrop`), P14z2 re-pickup delay, P15s2 box stay time (TF_PackWeaponInBox timing code untouched), engine, weapons, models, FGD.

## Open questions for the human
1. The G bind change: a held key needs `+tfdrop`/`-tfdrop`; a plain `bind g drop` (or the player's own key bound to `drop`) cannot see the release. The plan migrates an existing `drop` bind once to `+tfdrop` (cvar-guarded) and keeps the `drop` command as the tap variant. Acceptable, or should an existing user bind be left alone (the key then keeps the immediate tap behaviour and never reserve-drops)?
2. If the player switches weapon during the 1 s hold the plan cancels the drop (nothing drops). Alternative: drop the weapon that was in hand at key-down. Plan default: cancel.
3. A shared 45acp bot spawn reserve is sized once from the primary's magazine (MAC-10, 1-2 mags), not per weapon. OK?
4. The spawn reserve applies on the first alive frame (after the standard loadout), not at the exact spawn call; there can be one frame with the normal reserve. Acceptable (invisible to players)?

## Human answers to the open questions (2026-12-04, plan approved)
1. An existing `drop` bind is migrated once to `+tfdrop` (archived-cvar guard `tf_binds_version` 2; a later re-bind by the player is kept).
2. Switching weapon during the 1 s hold cancels the drop.
3. A shared 45acp bot reserve is refilled once per type, sized from the primary's magazine: OK.
4. The bot spawn reserve is applied on the first alive frame: OK.
Also approved: replacing `client/tf_bot_selftest.cpp` lines 1056-1060 (the `ReserveTopUp` checks) with the new refill-rule checks.

## Result
- Fork PR redplane/PrimeXT#141 merged (merge commit b3615445), tag `tf-base-140`; hl branch `features/p15t-drop-with-reserve-ammo` bumps `game/primext` to it.
- Deviations from the plan: the `tf_test_dropreserve` command has `setupmac|setupak` (the death-drop setup, then `tf_test_kill`) and `keydown|keyup` (the real key path, timed with `wait` in a cfg) instead of the simulated-clock `key` case; the explicit-time key checks are the `DropKey` unit checks in `tf_weapons_selftest`. After the hold fires the key state is reset (the release later does nothing).
- Test build self-tests (SP run): `tf_weapons_selftest` 937 passed, 1 failed: `P13p sg-552` ground placement. It fails the same on the base commit (`tf-base-139`, 921 passed, 1 failed) in this dist (dev asset difference), so it is not caused by P15t. `tf_bot_selftest` 379 passed, 0 failed.
- `tf_test_dropreserve`: hold, tap, shared (MAC-10 held drop with the USP carried: box `45acp=90`, the USP keeps its magazine, HUD `12/0`), sharedusp: PASS in single-player and in multiplayer (classic `fy_dust_c11`, bomb defuse `de_dust2_cz`, team deathmatch `+tf_mode tdm`).
- Real key path (`tf_dropdown`/`tf_dropup`): tap at 0.16 s drops the magazine only (`reserve-packed=0 reserve-left=90`); hold drops at exactly 1.0 s after the key down with `reserve-packed=90`, SP and MP.
- Death drop (MP): human MAC-10 + USP, reserve 90: `weapon_mac10 reserve-packed=90`, `weapon_hkusp reserve-packed=0` (bomb defuse, TDM, classic); AK-47 + USP in different types pack each their own; a pick-up gives the weapon and the ammo (`TFDROP box ammo: 46x30 30 of 30 taken`).
- Bots: `TFBOT reserve spawn ... magazines=1|2` (M3, USP, MP7, XM1014, Dragunov, AWP, AUG A2 rows in the logs), `TFBOT reserve refill ... (was 0)` with 1 or 2 magazines, a killed bot drops magazine + reserve (`weapon_dragunov reserve-packed=20`, `weapon_mp7 reserve-packed=30`). `tf_bot_unlimited_ammo 0` is the pure-rule branch (`BotReserveRefill`/`BotSpawnReserve` return the reserve unchanged: self-test), not a separate run.
- Real build (`build-game.bat x64`) smoke run, single-player and listen server with 3 bots: no `Host_Error`, `+tfdrop` tap and hold work, `TF: nothing was bound to drop, binding G to +tfdrop`.
- Not verified in the agent runs: the queued `bind g +tfdrop` / bind migration does not take effect in `-nowriteconfig` evidence runs (the pre-existing `bind t switch_fire_mode` migration behaves the same there: the log shows the intent, `bind t` still reports the old key), so G itself was not proven by the logs. `+tfdrop` typed in the console and `bind g +tfdrop` accepted by the engine are proven. Please check G once in your own game.
- Evidence: `evidence/log-*.txt` (filtered logs: sp, mp_classic, mp_bomb, mp_tdm, real_sp, real_mp). Screenshot of the shared-type held drop (not committed, 1.7 MB): `D:\big-projects\hl-p15s\.tools\runs\p15t_sp_shared_mac10_hold_usp_keeps_magazine.png`. Full logs: `D:\big-projects\hl-p15s\.tools\runs\p15t_*.log`.
- Files: see the fork PR; no FGD / back-weapon / ground-row change.
