# P15bi.1: armoury items on fy_ / aim_ maps are pickable and reset per round; the round test is right on every map kind: architecture design

- **Task:** `p15bi1-round-armoury-fy/`. Feature **F15bi.1** (goal `../p15bi-intermission-followups/goal.md`, Q1-Q3, decided by the main session
  2026-12-15 on the human's authorization).
- **Depends on:** none in P15bi (independent of P15bi.2). Builds on P12e / P12m (armoury entity, quantity 1), P15f (`tf_test_round`, the round reset
  `ResetForRound`), P15as.5 (knife-only spawn on fy_ / aim_), P15ba.3 / P15ba.4 (VIP pick-up refusal, as_ ban), all in **tf-base-242** (read) /
  **tf-base-243** (latest today; it only changes client self-tests, nothing this design touches).
- **Branches:** fork `tf/p15bi1-round-armoury-fy` from the latest `tf-base-N` (tf-base-243 today), tag the **next free** `tf-base-N` at merge (other
  tasks tag too); hl `features/p15bi1-round-armoury-fy`, which bumps the `game/primext` gitlink.
- **Status: READY.** One existing test changes (`tf_test_round`, section 6.3); the change is the one Q2 already decided ("the test is fixed if its
  premise does not hold on fy_ maps"), so it needs no further confirmation. The numbering clash is settled (renumbered P15bi, section 9); not a
  design decision.
- **Author:** architect agent, 2026-12-15. No production code.

## 0. Root cause

**Conclusion: the test is wrong, the game is right.** `tf_test_round` assumes player 1's **Primary slot is free** when it makes him touch an AWP
armoury. On fy_dust_c11 every spawn point stands on an armoury item, so within the first frames of his spawn player 1 picks up the Primary lying under
his feet (the knife-only spawn leaves that slot empty, so the pick-up succeeds). When the test then touches him with the AWP armoury, the armoury
correctly refuses (`refuse-slot-full`: a different weapon in the same slot, P11d / P12c), keeps the item visible and solid, and the reset correctly
does not count it as taken. Both failing cases follow from that one refusal. On de_dust2_cz no armoury lies at a spawn and the default loadout has no
Primary, so the premise happens to hold. The knife-only spawn is not the cause; it only makes the premise fail in a particular way (empty slot at
spawn, filled a frame later by the map's own armoury).

### 0.1 The chain, step by step (read at tf-base-242)

1. `Cmd_TestRound_f` (`server/gamerules/tf_mode.cpp` 393-437) creates `armoury_entity` item **10** (AWP) at player 1's origin + 8 u, spawns it, then
   calls `a->ArmouryTouch( pl )` directly and checks `EF_NODRAW` and `SOLID_NOT`. Nothing in the test clears or checks player 1's inventory.
2. `CArmoury::ArmouryTouch` (`server/entities/armoury_entity.cpp` 132-185): player alive, not a bot, not a VIP refusal; `same` = holds `weapon_awp`
   (false); `other` = items in the AWP's HUD slot (0, Primary) = **1** when he carries any Primary; `tf_armoury::Decide( 1, 0, false, 1, ... )`
   (`game_shared/weapons/tf_armoury.cpp` 94) -> `tf_loadout::CanCarry` says `DenySlotFull` -> `RefuseSlotFull`; the touch logs
   `TFARMOURY refused item=10 weapon=weapon_awp player=<host> reason=refuse-slot-full count=1` (developer 2) and returns. `m_iCount` stays 1, the
   item stays drawn and `SOLID_TRIGGER`: **FAIL "taking the armoury hides it"**.
3. `ResetForRound` (95-117): `taken` = `m_iCount <= 0 || EF_NODRAW` = false, `moved` = false -> returns false: **FAIL "the reset reports a taken
   armoury"**. The next case ("the reset shows it again") passes trivially (it was never hidden), which matches the 6 passed / 2 failed of the
   P15be.1 log (`p15be1-intermission-view-crash/evidence/p15be1_st_round.selftest.txt`).

### 0.2 Why player 1 holds a Primary on fy_dust_c11 (map data, read from the BSP entity lump)

- fy_dust_c11 has 36 spawns (`info_player_start` x 18 at x -976 / -1072 / -1168 / -1264, `info_player_deathmatch` x 18 at +976 / +1072 / +1168 /
  +1264, origin z -12) and 64 armoury items; on each side a grid of armouries sits at x -944 / -1040 / -1136 / -1232 (and the mirror), z -47 / -48,
  **at the same y as the spawns and 32 u away in x**.
- Player hull +-16 in x, armoury box +-16 (`UTIL_SetSize( -16 -16 0, 16 16 16 )`), so the boxes meet exactly; the engine grows every linked
  entity's absolute box by 1 u for trigger touching, so they overlap and the trigger fires on the first physics frame. In z the armoury (-48 to -31)
  overlaps the standing hull (feet at -48).
- The P15be.1 evidence shows it: run 7.6 (elimination, `run76_elimination.txt`) had player 1 at `1072 272 -23.7`, beside the armoury at
  `1040 272` (item 20, FAMAS G2, a Primary); run 7.7 SP at `-976 144`, beside the armoury at `-944 144` (no `item` key = item 0, a Primary).
- Rows under spawns hold Primaries (items 0, 2, 3, 4, 5, 6, 7, 11, 13, 20) and a few Secondaries (25, 29); whichever spawn the host gets, the
  selftest config waits 8 s (`w100` x 8) before the test, so he holds a Primary in almost every run. A spawn next to a Secondary-only or removed item
  (13 is unmapped, removed at load) leaves the slot empty: the test would then pass by chance, which is why the failure is map-dependent rather than
  build-dependent.

### 0.3 The other suspects

| Suspect | Finding |
|---|---|
| Knife-only spawn (P15as.5) | Not the cause. `tf_map_loadout::RuleForMap` and `tf_loadout_server::CurrentMapRule` only shape the spawn kit and bot loadout; nothing in the pick-up path (`ArmouryTouch`, `TF_GiveNewItem`, `CanHavePlayerItem*`, `tf_carry`, `tf_armoury::Decide`) reads the map rule. The P15as.5 stage `tf_test_loadout melee-map-pickup` passes because it calls `RemoveAllItems( FALSE )` and respawns the player right before its touch (`server/tf_loadout_test.cpp` 1043-1062): it owns its premise. |
| AWP = sniper rifle (as_ ban) | Not the cause on fy_ (`WeaponBanned` is false outside the VIP mode, `tf_mode.h` 50). **But it is a second latent premise fault:** on as_oilrig (VIP mode) the AWP is banned for every non-VIP (`kBannedPrimaries`, `tf_vip_rules.cpp` 106) and the VIP takes nothing (`AllowsWorldPickup`), so the unchanged test would fail on as_oilrig for **any** player 1. AC5 requires as_oilrig: the fixed test must not use a banned item for its take case. |
| Elimination / round phase | Not the cause. `CanHavePlayerItemDefault` only needs `deadflag == DEAD_NO`; no mode overrides `CanHavePlayerItem` except bomb-defuse (C4 only). |
| P15be.1 (tf-base-242) | Not the cause. `git diff tf-base-241 tf-base-242` touches only the intermission view (client view, `info_intermission`, `AddToFullPack` spot branch, `tf_intermission_server`); no armoury, loadout or pick-up file. Evidence step 7.1 runs tf-base-241 to state it with a log. |
| A game bug in the take or the reset | None found. The take, the refusal, the one-take-per-armoury rule and `ResetForRound` behave as P12m / P15f specify. The reset is called for every armoury by the shared round clean-up (`server/gamerules/tf_match_mode.cpp` 108-111), used by every round mode (bomb-defuse, elimination, VIP) and by TDM / FFA restarts, on every map kind: Q1's decided behaviour already holds. |

### 0.4 The test also depends on the player's loadout elsewhere

The same refusal happens on de_dust2_cz as soon as player 1's profile holds a Primary (the human's own profile, or a scratch profile with one), or
after a `give`. Evidence step 7.2 shows it on the unfixed build with `give weapon_m4a1` on de_dust2_cz, which isolates the cause from the map.

## 1. Decisions

| # | Point | Decision | Why |
|---|---|---|---|
| D1 | Fix the game or the test | **The test.** No gameplay change. | 0.1-0.3; AC3. Q1's rule (pickable, reset per round on every map) already holds in the game. |
| D2 | Who touches | A **taker**: player 1 when he is alive and not the VIP; else the first living player (index order, bots allowed) who is not the VIP. None -> `FAIL tf_test_round needs a living non-VIP player` and stop. | as_oilrig: player 1 may be the VIP (D5 of P15ba.3: he takes nothing). A bot taker is fine: `ArmouryTouch` only refuses bots for shields. |
| D3 | Which item the take uses | Item **4** (AK-47, Primary, not banned anywhere, mapped since P12e). The AWP stays, but only in the as_ ban case (D6). | A premise that holds on every map kind and in every mode. |
| D4 | The taker's Primary slot | The test **owns the premise**: it records the class names in the taker's Primary slot (HUD slot of the AK, `ItemInfoArray[ id ].iSlot`), removes them without a drop (`DestroyItem`, no weapon box), runs its cases, then removes what the cases left in that slot and gives the recorded classes back (`GiveNamedItem`); if the taker then has no active item it selects one (`g_pGameRules->GetNextBestWeapon( taker, nullptr )`). One `TFROUNDTEST premise` line logs it. | Map-independent; the taker leaves the test with the same weapon classes he came with (fresh ammo: test build only, logged). |
| D5 | Cover the fy_ situation itself | A **refusal case**: with a different Primary in hand (the test gives `weapon_m4a1` into the emptied slot), an AK armoury touch leaves the item drawn, `SOLID_TRIGGER`, `HasItem()` true, and `ResetForRound()` false. | The edge case of the description ("an item the player cannot take is left and not counted as taken") and the exact fy_ spawn situation, now asserted instead of tripped over. |
| D6 | VIP and as_ ban cases | Run only when the mode has them, else one `SKIP` line each (not counted): **vip-refuses** when a living VIP exists (`Mode()->IsVip`): the VIP's touch on an AK armoury leaves it and the reset does not count it; **ban** when `Mode()->WeaponBanned( taker, awp id )` is true: the taker (empty Primary) touching an AWP armoury leaves it and the reset does not count it. | Edge case "a banned weapon on as_ maps for a non-VIP" (P15ba.4) and the VIP refusal (P15ba.3), covered where they apply. |
| D7 | Several players in the same frame | **second-taker** case: after the taker has taken the AK armoury, another living player's touch (index order, not the taker) changes nothing: his item count and AK reserve are unchanged, the armoury stays hidden. No second player (SP) -> `SKIP`. | Edge case "only one gets it". |
| D8 | Logs for the in-game evidence | Game-side (both builds), `at_aiconsole` (developer 2): the take line gets ` ent=<entindex>` appended at the end (existing fields unchanged); `ResetForRound` logs `TFARMOURY reset ent=<n> item=<n> taken=<0/1> moved=<0/1>` when it resets anything. Test build: `tf_dev_armouries` lists every armoury. | AC8: "a player picks up a map armoury item, the next round starts and the item is back" shown by log lines naming the same entity. Appending keeps every existing grep working. |
| D9 | Summary line | `tf_test_round: <p> passed, <f> failed` keeps its format; a new line before it: `TFROUNDTEST map=<name> rules=<sp|mp> mode=<the tf_mode name> skipped=<n>`. | Existing evidence greps keep working. |

## 2. Database / API / network / environment variables

- **Database:** none. **API:** none. **Network messages:** none (the hidden state already reaches clients through the entity state).
- **Environment variables:** none new. Evidence runs set the existing `TF_LOADOUT_DIR`, `TF_NO_MOUSE`, `TF_EXPECT_KIND` (section 7).
- **Cvars / real-game settings:** none. **Version (`tf_version.h`):** unchanged.

## 3. Contract

### 3.1 `server/gamerules/tf_mode.cpp`: `Cmd_TestRound_f` (rewritten, `#ifdef TF_DEV_TESTS`, same command name)

Case order and names (each prints `PASS|FAIL tf_test_round <name>`; a skipped case prints `SKIP tf_test_round <name>: <why>` and is not counted):

| # | Name | Setup | Checks |
|---|---|---|---|
| 1 | `an armoury is created` | `make( "4" )` at the taker's feet (+8 u) | not NULL |
| 2 | `an untouched armoury needs no reset` | - | `!ResetForRound()` |
| 3 | `a different weapon in the slot refuses the take` | slot emptied (D4), `GiveNamedItem( "weapon_m4a1" )`, then `ArmouryTouch( taker )` | item drawn, `SOLID_TRIGGER`, `HasItem()`, taker has no `weapon_ak47` |
| 4 | `a refused take is not counted by the reset` | - | `!ResetForRound()`, origin at home |
| 5 | `taking the armoury hides it` | slot emptied, `ArmouryTouch( taker )` | `EF_NODRAW`, `SOLID_NOT`, taker has `weapon_ak47` |
| 6 | `a second player cannot take it again` (D7) | other living player, `ArmouryTouch( other )` | his item count and AK reserve unchanged, item still hidden; SKIP with no other player |
| 7 | `the reset reports a taken armoury` | - | `ResetForRound()` true |
| 8 | `the reset shows it again and makes it touchable` | - | not `EF_NODRAW`, `SOLID_TRIGGER`, `HasItem()` |
| 9 | `the reset leaves it at its place` | - | origin within 1 u of home |
| 10 | `a slid armoury goes home (not counted as taken)` | `UTIL_SetOrigin( home + 60 x )` | `!ResetForRound()` and back home; then `UTIL_Remove` |
| 11 | `the VIP takes nothing (not counted)` (D6) | a living VIP, `make( "4" )` at his feet, his touch | item drawn, `!ResetForRound()`; SKIP when no VIP |
| 12 | `a banned weapon is left (not counted)` (D6) | `WeaponBanned( taker, awp )`, slot emptied, `make( "10" )`, touch | item drawn, taker has no AWP, `!ResetForRound()`; SKIP when not banned |
| 13 | `an unknown item stays removed` | `make( "9999" )` | as today |

Then the restore (D4), the `TFROUNDTEST` line (D9) and the summary. Every armoury the test creates is removed before it returns. Contract of the
local helpers (static, in the same `#ifdef` block; names are the developer's choice):

```cpp
static CBasePlayer *RoundTestTaker( void );                                        // D2
static int  RoundTestClearSlot( CBasePlayer *pl, int hudSlot, char *out, int outSize ); // D4: removes (DestroyItem), returns the count, lists the class names
static void RoundTestRestore( CBasePlayer *pl, int hudSlot, const char *classes );  // D4: clear the slot, GiveNamedItem each name, select one if none active
```

### 3.2 `server/gamerules/tf_mode.cpp`: `tf_dev_armouries` (new, `#ifdef TF_DEV_TESTS`, registered beside `tf_dev_boxes`)

Prints one line per armoury and a summary:
`TFARMOURY state ent=<n> item=<n> shown=<0/1> count=<n> home=<x y z> at=<x y z>` and `TFARMOURY summary total=<n> shown=<n> taken=<n> t=<time>`.
Reads only `HasItem()`, `pev->effects`, origin and two new const getters on `CArmoury` (3.3).

### 3.3 `server/entities/armoury_entity.{h,cpp}` (logs only, both builds)

- `CArmoury`: `int Item( void ) const { return m_iItem; }`, `int Count( void ) const { return m_iCount; }`, `const Vector &Home( void ) const { return m_vecHome; }`.
- `ArmouryTouch` take line: append ` ent=%d` (`entindex()`); nothing else changes.
- `ResetForRound`: when it resets (taken or moved), `ALERT( at_aiconsole, "TFARMOURY reset ent=%d item=%d taken=%d moved=%d\n", ... )`. Return value
  and behaviour unchanged.
- File header comment: "a bomb-defuse round restart (P15f) brings every armoury back" -> "every round restart (every round mode and map kind, P15f;
  fy_ / aim_ too, P15bi.1)".

### 3.4 `game/primext/TACTICAL_FORCE.md` (armoury section, P12e)

Replace the stale "No respawn" bullet (it predates P15f): a taken or slid armoury comes back at every round start in every round mode, on every map
kind (fy_ and aim_ included: the knife-only spawn is about the spawn only, P15as.5); within a round there is no respawn; SP has no rounds (a map
start re-creates them). Add: on fy_dust_c11 every spawn stands on an armoury item, so a player holds that Primary a frame after spawning; the
`tf_test_round` premise (D4) and `tf_dev_armouries`; the `ent=` field and the `TFARMOURY reset` line.

## 4. Files to create / change (fork `game/primext`)

| File | Change |
|---|---|
| `server/gamerules/tf_mode.cpp` | `Cmd_TestRound_f` rewritten (3.1), `Cmd_Armouries_f` + registration (3.2); both inside `#ifdef TF_DEV_TESTS` |
| `server/entities/armoury_entity.h` | three const getters (3.3) |
| `server/entities/armoury_entity.cpp` | take line `ent=`, reset line, header comment (3.3) |
| `TACTICAL_FORCE.md` | armoury section (3.4) |

hl: `plans/2026-12-14_2026-12-18/p15bi1-round-armoury-fy/implementation-plan.md` and `evidence/`, the gitlink bump, F15bi.1 marked done in
`features.md`. No FGD, loadout catalogue, ballistics, back / ground data or asset change (no new weapon).

## 5. Behaviour details

- **Game behaviour is unchanged** on every map kind: a free slot takes the item; a different weapon in the slot refuses it and it stays; the same
  weapon takes ammo; the VIP takes nothing; a banned weapon is refused on VIP rounds; one take uses the armoury up; the round clean-up brings back
  every taken or slid armoury and leaves untouched ones as they are; a map change re-creates them from the BSP.
- **fy_ / aim_ spawns:** a player spawning on an armoury takes it on his first frame. This is CS behaviour on fy_ maps and the decided Q1 rule; the
  goal's "fight for the armoury weapons" includes it.
- **The test changes the taker's weapons only for its own duration** (D4); the classes are given back, ammo is fresh. A bot taker is restored the
  same way.
- **SP:** `tf_test_round` runs in SP (single-play rules, classic mode, no VIP, no second player: cases 6, 11, 12 SKIP). SP has no round restart;
  `ResetForRound` is the function the round clean-up calls, so the self-test is the SP proof of the reset (AC6 allows the self-test).

## 6. Tests to define

### 6.1 Live: `tf_test_round` (3.1)

Pass rule: 0 failures on every map of 7.3 and in SP (7.4); `SKIP` lines only where 3.1 allows them, each with its reason. Run it twice in a row in
one session on fy_dust_c11: the second run passes too and the `TFROUNDTEST premise` lines show the same `primary-before` both times (the restore
works).

### 6.2 Pure tests

None new: the touch rule (`tf_armoury::Decide`) is already covered by `tf_weapons_selftest` `TestArmoury`, and no pure function changes.

### 6.3 Existing tests that must change

- **`tf_test_round`** (`server/gamerules/tf_mode.cpp`): its take case switches from the AWP (item 10) to the AK-47 (item 4), it owns the taker's
  Primary slot, and it gains the refusal, second-taker, VIP and ban cases. **Why:** its premise (a free Primary slot, an unbanned AWP, a non-VIP
  player 1) does not hold on fy_ maps or as_ maps (0.1-0.3). **Confirmation:** decided by Q2 (main session, on the human's authorization,
  2026-12-15): "the test is fixed if its premise does not hold on fy_ maps". Two case names are kept verbatim (`taking the armoury hides it`, `the
  reset reports a taken armoury`) so the P15be.1 failure can be compared one to one.
- Re-run and stay green, unchanged: `tf_test_loadout` `melee-map-full`, `melee-map-respawn`, `melee-map-pickup`, `melee-map-change`,
  `melee-map-round-setup` / `-report`, `melee-map-bot`, `melee-map-off` (AC7), `tf_weapons_selftest`, `tf_mode_selftest`, `tf_test_tdm`,
  `tf_test_ffa`, `tf_bot_selftest`, `tf_test_intermission`.

## 7. Evidence plan

All runs: a worktree of hl with its own `dist` (`scripts\build-engine.bat x64`, `scripts\build-game.bat x64 test`, later `scripts\build-game.bat
x64`), never the human's `dist\x64` or game; maps from `scripts\import-dev-assets.bat` into that dist (the human's own fy_dust_c11 is hand-edited:
never copy it over); launched only with `scripts\run.bat x64 ...` (1600x900) with `TF_NO_MOUSE=1` (no mouse capture, no focus steal),
`TF_LOADOUT_DIR=<worktree>\.tools\loadout` (an empty scratch folder), `developer 2`, `sv_cheats 1`, test build `TF_EXPECT_KIND=test` unless said.
Configs in the style of `p15be1-intermission-view-crash/evidence/cfg/p15be1_st_round.cfg` (bots `tf_bot_quota 4`, `w100` x 8 before the test).
Logs and parsed summaries go to `p15bi1-round-armoury-fy/evidence/` (text, small screenshots only). Each run passes when there is no `Host_Error`
and no crash.

1. **Before P15be.1 (tf-base-241, test build, a second worktree or a detached PrimeXT checkout in the same worktree):** fy_dust_c11, `tf_mode
   elimination`, MP listen server, the P15be.1 config. Record the two FAIL lines (or a pass, if the host spawned beside a non-Primary), the host's
   `TFARMOURY take ... player=<host>` line at spawn and the `TFARMOURY refused item=10 ... reason=refuse-slot-full` line of the test. Run it 3 times
   (random spawn). Expected: the same 2 FAIL whenever the host took a Primary at spawn: **not a regression of P15be.1**. The result states it either
   way.
2. **Cause isolated (unfixed build, tf-base-243 test build):** (a) the same fy_dust_c11 run, same lines expected; (b) control on de_dust2_cz
   (bomb-defuse): `tf_test_round` passes 8/0, then `give weapon_m4a1` and `tf_test_round` again: the same 2 FAIL with `reason=refuse-slot-full`.
   This shows the cause is player 1's Primary, not the map or the mode.
3. **Fixed build, MP (`+maxplayers 4`, 4 bots), `tf_test_round` 0 failures on:** de_dust2_cz (bomb-defuse); fy_dust_c11 (elimination), twice in a
   row (6.1); as_oilrig (its VIP mode: cases 11 and 12 must run, not SKIP; if player 1 is the VIP the taker is a bot, logged); de_dust2_cz again
   after `give weapon_ak47` (the taker holds the take item's class: the premise line shows it cleared and restored, and `weapon_ak47` is held
   after). **aim_ / cs_:** no such map is installed (checked: the human's dist and `import-dev-assets.bat` hold only de_dust2_cz, fy_dust_c11,
   as_oilrig and tf_ test maps): the run is **skipped and stated**; as a labelled substitute (not counted as an aim_ run), de_dust2_cz with
   `tf_dev_melee_only 1` (the knife-only rule an aim_ map gets) passes 0 failures.
4. **Fixed build, SP (`deathmatch 0`) fy_dust_c11:** the host's spawn take line (`TFARMOURY take ... ent=<E>`), `tf_dev_armouries` showing `ent=<E>
   shown=0`, then `tf_test_round` 0 failures (cases 6, 11, 12 SKIP with reasons). AC6.
5. **In-game with bots, fy_dust_c11, elimination, 4 bots (fixed build):** the host spawns and takes the item under him (`TFARMOURY take ...
   player=<host> ... ent=<E>`); `tf_dev_armouries` shows `ent=<E> shown=0` and the summary; `tf_dev_round_restart`; at the next round start
   `TFROUND restart ... armouries=<n>` with `n` >= 1 and `TFARMOURY reset ent=<E> ... taken=1`; `tf_dev_armouries` in the freeze time shows untaken
   items `shown=1` at their `home` (an item the host or a bot takes again at the new spawn shows as a new take line, expected). Repeat for a second
   round. One small screenshot during a freeze time of the armoury rows near the spawn (items visible). AC2, AC8.
6. **Suites (fixed build):** `tf_test_loadout` melee-map-* stages with the P15as.5 configs (`plans/2026-12-07_2026-12-11/p15as5-fy-aim-melee-only/
   evidence/p15as5_func_mp.cfg`, `p15as5_func_sp.cfg`) in MP and SP (AC7), and `tf_weapons_selftest`, `tf_mode_selftest`, `tf_test_tdm`,
   `tf_test_ffa`, `tf_bot_selftest`, `tf_test_intermission`: 0 failures, the same counts as tf-base-243 except where this task adds cases.
7. **Real-build smoke** (`scripts\build-game.bat x64`, `TF_EXPECT_KIND=game`, `TFBUILD kind=game`): MP fy_dust_c11 elimination with 4 bots and a
   short `mp_roundtime`, at least two rounds ended by the bots (no dev commands in the real build): `TFARMOURY take ... ent=` and `TFROUND restart ...
   armouries=` and `TFARMOURY reset` lines present; SP fy_dust_c11 loads; no `Host_Error`, no crash.

## 8. Done when

- Fork: the changes of section 4 build in the real and the test x64 builds with no new warning; `tf_test_round` passes as in 7.3 and 7.4; the suites
  of 7.6 stay green; `tf_dev_armouries` and the test are absent from the real build.
- Evidence 7.1 to 7.7 meets its pass rules; the implementation result states: the cause (the test, 0.1-0.2), the tf-base-241 outcome (7.1), the
  skipped aim_ / cs_ run and its substitute (7.3).
- PR in `redplane/PrimeXT` (`tf/p15bi1-round-armoury-fy`) merged, tag the next free `tf-base-N`; hl PR bumps the gitlink with the plan and evidence,
  F15bi.1 marked done. No gameplay change, no version change, the engine untouched.

## 9. Size and follow-ups

- **Size: small.** About 150 lines of test-build code in `tf_mode.cpp` (the rewritten test and its helpers), 25 lines for `tf_dev_armouries`, about
  10 lines in `armoury_entity.{h,cpp}`, a doc paragraph; 4 files. Most of the effort is the evidence runs (7 runs, one on tf-base-241).
- **Numbering (settled by the main session, 2026-12-15):** `origin/main` (hl PR #280) already used P15bh / P15bh.1 for "tf_trigger_selftest no
  longer crashes the game", so this group was renumbered P15bi / F15bi.1 / F15bi.2 before the first commit.
- **Follow-ups:** none required. Noted only: the TACTICAL_FORCE.md armoury section still quotes an old per-map kept count for fy_dust_c11 (line
  401, "kept 8 of 64"); the developer refreshes it from the 7.3 log if it differs.
