# P15j — AK-47 and MAC-10: chambered round on the MAC-10, Semi and Full-Auto on both: architecture design

- **Task:** P15j (`plans/2026-11-30_2026-12-04/p15j-ak47-mac10-chamber-and-semi/`). Feature ID **F15.10**.
- **Depends on:** nothing new. Builds on P11f (chambered round), P12i / P12o-A / P12p (trigger modes, `switch_fire_mode`, HUD indicator,
  drop and armoury mode), P14v (AK-47), P14w (MAC-10), all merged. Independent of P15a to P15i. Shares two files with P15k
  (`client/tf_trigger_selftest.cpp`, `TACTICAL_FORCE.md`): land P15j first, then P15k rebases (no logical dependency).
- **Branches:** fork `redplane/PrimeXT` `tf/p15j-ak47-mac10-chamber-and-semi` from the latest `tf-base-N` when work starts (tf-base-112 at
  design time, later if P15 tasks land first); PR into the fork's `master`, tag `tf-base-N+1`; hl `features/p15j-ak47-mac10-chamber-and-semi` bumps
  the `game/primext` gitlink. No engine change.
- **Status: BLOCKED — awaiting human confirmation** of the existing self-test changes (Q-J1). Q-J2 to Q-J4 have defaults; the design is complete
  under them.
- **Author:** architect agent, 2026-12-03. No production code. Code read at fork tag `tf-base-112`.
- **Why one task for requests 1 and 2:** both change the same two weapon headers (`mac10.h`, `ak47.h`), the same registry rows and the same
  self-test functions (`TestMac10`, `TestMac10Context`, `TestAK47Context`, `TestModeTable`); split, the second PR would rewrite the lines the first
  just changed. Requests 3 and 4 (P15k) are a separate rule in the shared weapon base and are a separate task.

## 0. Questions for the human

| # | Question | Proposed default |
|---|---|---|
| **Q-J1** | **Existing tests that must change** (section 6.2): the P14v / P14w checks that assert "MAC-10 has no chamber" and "AK-47 / MAC-10 are Full-Auto only". They encode the old decisions the human now reverses. | Change them as listed in 6.2 (no check is deleted; each asserts the new value). **Needs your yes.** |
| **Q-J2** | **A new MAC-10** (give, armoury, map): 30 or 31 rounds? Every chambered weapon today comes with the magazine size and gets the +1 only on a reload with a round left (P11f: "the chamber is not added to a new weapon, as the USP"). | **30**, the same as the other chambered weapons (the request says "the same as the other weapons"). |
| **Q-J3** | **Semi cone.** CS 1.6 has no Semi on these guns, so there is no CS value. The FAMAS fires Semi with a tighter cone (Full-Auto adds +0.01); the AUG, MP7 and P90 use one cone for both modes. | **One cone for both modes** (the AUG / MP7 / P90 rule): Semi is more accurate only because the player fires slower (the CS shot counter and the sustained-fire drop both have time to recover). |
| **Q-J4** | **Default mode** (give, spawn, map weapon, armoury). | **Full-Auto** (as the MP7 and P90: "born in Full-Auto"; the armoury gives Full-Auto by the P12p rule). |

Recorded, not asked: the MAC-10's "no chamber, open bolt" was the human's P14w Q7 answer (2026-12-02); this request replaces it.

## 1. Goal

The MAC-10 reloads to 30 + 1 with a round left (30 from empty) like every other chambered weapon, and the AK-47 and the MAC-10 both fire Semi
or Full-Auto, switched with `switch_fire_mode` (T) exactly like the FAMAS, AUG A2, MP7 and P90.

## 2. Findings (how the other weapons do it)

**Chambered round (P11f, `TACTICAL_FORCE.md` "Round in the chamber").** One read-only flag per weapon type:
- the weapon header declares `<W>_CHAMBER` (`hk_usp.h:27`, `ak47.h:43`, `mp7.h:43`, `famas_g2.h:45`, ... all `true`);
- the constructor passes it to `CBaseWeaponContext( layer, <W>_CHAMBER, <W>_EJECTS_SHELLS, <W>_TRIGGER_MODES )` (`weapon_context.cpp:50`),
  stored in `const bool m_fCanChamberRound`;
- `DefaultReload` (start) and `CBaseWeaponContext::ItemPostFrame` (completion, `weapon_context.cpp:131-145`) both call the pure
  `tf_reload::RoundsToLoad( iMaxClip(), m_fCanChamberRound, clip, reserve )` (`game_shared/weapons/tf_reload.h`): with a chamber and at least
  1 round loaded the target is magazine + 1, from empty the magazine size. A new weapon has the magazine size.
- The MAC-10 sets `MAC10_CHAMBER false` (`mac10.h:44`, P14w Q7 "open bolt"); its `Reload()` already calls `DefaultReload( MAC10_MAX_CLIP, ... )`,
  so flipping the flag is the whole behaviour change. Nothing else in the code reads `MAC10_CHAMBER` (only `mac10.cpp:44` and two self-tests).

**Firing modes (P12i, P12o-A, P12p).** One `tf_trigger::ModeDef` per weapon type:
- the header declares `<W>_TRIGGER_MODES` with a `static_assert( tf_trigger::IsValidDef( ... ))`; the constructor passes it to the base; the
  registry row copies it (`tf_weapon_registry.cpp:43-44` use `AK47_TRIGGER_MODES` / `MAC10_TRIGGER_MODES`).
- MP7 and P90 (Semi + Full-Auto, born in Full-Auto): `tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }`
  (`mp7.h:46`, `p90.h:46`). AK-47 and MAC-10 use `tf_trigger::kFullAutoOnly` (`ak47.h:46`, `mac10.h:47`).
- Everything else is in the shared base and needs no per-weapon code: Semi latch after every attack (`ItemPostFrame`, `LatchAfterAttack`),
  `switch_fire_mode` / `TriggerSwitchFrame` with the idle rule and the cycle Semi -> Full-Auto -> Burst (`NextSupported`), the
  `events/firemode.sc` sound, the HUD indicator (`hud_firemode`: 1 bullet = Semi, 2 = Full-Auto), the `TFTrigger` message, the network field
  (`m_iWeaponState`, 6 bits), the save field (`m_iTriggerMode`), drop keeps the mode, armoury NEW gives Full-Auto (`tf_trigger::ArmouryMode`).
  The MP7's and P90's `PrimaryAttack` do not branch on the mode; neither do the AK-47's and MAC-10's.
- **Spread by mode:** `tf_accuracy::ModeForTrigger` maps a Rifle profile in Full-Auto to the Secondary tier, everything else to Primary
  (`tf_accuracy.cpp:550-553`); the HUD crosshair already uses it for every Rifle profile (`weapon_predicting_context.cpp:519-521`). `kAK47` and
  `kMac10` (`tf_accuracy.cpp:209-235`) have equal Primary and Secondary tiers and offsets, so both modes give the same cone. The AK-47 and the
  MAC-10 call `ConsumeShotSpread( FireMode::Primary )` (`ak47.cpp:128`, `mac10.cpp:127`), while the AUG and the FAMAS call
  `ConsumeShotSpread( ModeForTrigger( *AccuracyProfile(), GetTriggerMode()))` (`aug_a2.cpp:121`).
- **Sustained fire** (P12u): `ConsumeShotSpread` applies the drop once per round whatever the mode; recovery runs only standing still and only
  `kRecoveryHold` 0.3 s after the last shot (`tf_accuracy.h:121-129`, `AdvanceSustained`).

## 3. Design

| # | Decision |
|---|---|
| D1 | **MAC-10 chamber.** `MAC10_CHAMBER true` (comment: `[human] 2026-12-03 (P15j): a reload with a round loaded gives 30 + 1, from empty 30 (P11f flag); replaces P14w Q7`). Update the comments that say "no chambered round / open bolt" in `mac10.h` (file header), `mac10.cpp` (`GetItemInfo` `iMaxClip` comment, `Reload` comment). No code path changes: `DefaultReload` and the completion already follow the flag. `iMaxClip()` stays 30; the clip may be 31 (the P11f rule). |
| D2 | **New MAC-10 = 30** (Q-J2). `MAC10_DEFAULT_GIVE` stays 30, `MAC10_DEFAULT_CARRY` 90, the .45 ACP row (max 100, shared with the USP) unchanged. |
| D3 | **Modes.** `AK47_TRIGGER_MODES` and `MAC10_TRIGGER_MODES` become `tf_trigger::ModeDef{ tf_trigger::kSemi \| tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }` (the MP7 literal; comment `[human] 2026-12-03 (P15j): Semi and Full-Auto, born in Full-Auto`). The `static_assert`s stay. The registry rows follow through the macros. `tf_trigger::kFullAutoOnly` stays defined (no weapon uses it after P15j; `TestTriggerFullAutoOnly` keeps testing the constant). Header comments "Full-Auto only, no mode switch" are updated. |
| D4 | **Switching** is the existing T / `switch_fire_mode` path with no change: cycle Full-Auto -> Semi -> Full-Auto (no Burst), refused while not idle (`IdleBlock`), the select-fire sound, the HUD indicator, `TFTRIGGER switch w=weapon_ak47 from=full-auto to=semi` (developer 2). |
| D5 | **Semi behaviour:** one round per fresh click; the cycle time stays the minimum gap between clicks (AK-47 0.0955 s, MAC-10 0.07 s; the MP7 / P90 precedent, no separate Semi cycle); the dry click is one per press; the CS KickBack, shoot animations, events and shells are unchanged (the kick counts rounds as before; slower Semi fire lets the shot counter decay as in CS). |
| D6 | **Spread call.** Both `PrimaryAttack`s call `ConsumeShotSpread( tf_accuracy::ModeForTrigger( *AccuracyProfile(), GetTriggerMode()))` (the AUG / FAMAS form), so the shot and the HUD crosshair read the cone through the same rule. With Q-J3's default the two tiers are equal, so the spread value does not change in either mode (a self-test proves it). If the human picks a tighter Semi cone, it is a profile-value change only. |
| D7 | **Sustained-fire accuracy (CLAUDE.md rule).** No new value and no row change. Every round fired in Semi is one shot and one drop, exactly as in Full-Auto: **AK-47 2 percentage points per round** (its existing named override and `SustainedFor` row, `burstDrop` = `drop` because it has no Burst), **MAC-10 1 point per round** (the defaults, no row, no `SetSustainedAccuracy`); both floor at 70 % and recover the whole range in 1.5 s standing (1.2 s crouched), only after 0.3 s without a shot and never while moving. Consequence, stated so nobody reads Semi as an exemption: Semi clicks closer than 0.3 s apart lose accuracy exactly like Full-Auto (e.g. AK-47, 10 clicks 0.2 s apart standing: 100 -> 80 %; MAC-10, 30 clicks 0.1 s apart: 100 -> 70 %); slower clicks partly recover between shots, which is the same rule every Semi weapon (USP, Glock, Colt) already follows. |
| D8 | **Drop, armoury, save, network:** unchanged machinery. A weapon dropped in Semi is picked up in Semi (P12p, same entity); an armoury NEW take gives Full-Auto (`ArmouryMode`); `give`, spawn and map weapons start in Full-Auto (Q-J4); a save made before P15j stores Full-Auto (2), which is still valid, so it loads in Full-Auto; `m_iWeaponState` already carries mode bits 0-2. |
| D9 | **SP / MP parity:** every change is in shared weapon code (`game_shared/weapons/`), run by both rules classes and by client prediction; no rules-class code. Evidence covers both (section 6.3). |
| D10 | **NPCs:** neither weapon has a `tf_npc_weapon` row; no NPC change. |
| D11 | **Builds:** the behaviour is in both builds; only the self-tests (existing `tf_weapons_selftest`, `tf_trigger_selftest`, `tf_accuracy_selftest`) are test-build only. No new cvar or command. |
| D12 | **Not affected:** FGD (no new weapon), the weapon data files (`weapon_ak47.json`, `weapon_mac10.json`: back and ground rows), assets, the import script, HUD layout, the third-person holds. |

Log lines (existing, both builds where they exist): `TFSHOT fire clip=<n> mode=<semi|full-auto>`, `TFTRIGGER switch|refused|drop|pickup|armoury-default`,
`TFRELOAD start ... target=31` / `done clip=31` for a MAC-10 tactical reload.

## 4. Database / API / environment

- Database changes: none (no database). API changes: none (no HTTP; the console command `switch_fire_mode` is unchanged).
- Environment variables: none. Cvars: none new.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/weapons/mac10.h` | D1 `MAC10_CHAMBER true`; D3 `MAC10_TRIGGER_MODES`; header comment (chamber, Semi + Full-Auto); `SecondaryAttack` comment ("none; Full-Auto only" -> "none"). |
| `game_shared/weapons/mac10.cpp` | D6 spread call; comments in the file header, `GetItemInfo`, `Reload`. |
| `game_shared/weapons/ak47.h` | D3 `AK47_TRIGGER_MODES`; header comment; `SecondaryAttack` comment. |
| `game_shared/weapons/ak47.cpp` | D6 spread call; file header comment. |
| `client/tf_weapons_selftest.cpp` | 6.2 rows 1-2; new `TestMac10ChamberP15j` (6.1). |
| `client/tf_trigger_selftest.cpp` | 6.2 rows 3-5; new `TestAK47SemiMode`, `TestMac10SemiMode`, `TestMac10ChamberReload` (6.1), called from the run list next to `TestAK47Context` / `TestMac10Context`. |
| `client/tf_accuracy_selftest.cpp` | new `TestAK47Mac10ModeCone` (6.1). |
| `TACTICAL_FORCE.md` | AK-47 and MAC-10 sections: Mode bullet (Semi + Full-Auto, born in Full-Auto, T cycle), MAC-10 Values bullet (chambered round 30 + 1, a new weapon 30), Tests bullets (new test names); Firing-modes section: the list of weapons with Semi + Full-Auto. |
| hl: `plans/.../p15j-.../implementation-plan.md` | developer. |
| hl: `game/primext` gitlink | bumped to the new tag. |

## 6. Tests to define

All self-tests are test build only (`TF_DEV_TESTS`), run through the existing client commands `tf_weapons_selftest`, `tf_trigger_selftest`,
`tf_accuracy_selftest` (in a map). They use the existing in-memory simulation harness (`AK47Sim`, `Mac10Sim`, `CClientWeaponLayerImpl` on a
`PlayerState`), no engine, no disk.

### 6.1 New tests

| File | Test | Covers |
|---|---|---|
| `client/tf_weapons_selftest.cpp` | `TestMac10ChamberP15j` | `MAC10_CHAMBER` is true; `ReloadTarget( 30, MAC10_CHAMBER, 10 ) == 31`, `( .., 0 ) == 30`, `( .., 30 ) == 31`, `( .., 31 ) == 31`; `RoundsToLoad( .., 10, 90 ) == 21`, `( .., 0, 90 ) == 30`, `( .., 30, 90 ) == 1`, `( .., 31, 90 ) == 0`, `( .., 10, 3 ) == 3`, `( .., 10, 0 ) == 0`; a context built on the client layer reports `CanChamberRound()` and `m_iDefaultAmmo == 30` (Q-J2); `ForNewWeapon( 30, 90, 0, 100 )` still loads 30. |
| `client/tf_trigger_selftest.cpp` | `TestMac10ChamberReload` | Simulation: clip 10 + R -> 31, reserve 90 -> 69; clip 30 + R -> 31, reserve 89; clip 31 + R -> no reload; clip 0 + R -> 30, reserve 60; clip 10, reserve 0 -> no reload; clip 10, reserve 1 -> 11; the HUD clip `DisplayClip( 31 )` fits its 3 cells. |
| `client/tf_trigger_selftest.cpp` | `TestAK47SemiMode`, `TestMac10SemiMode` (one template over the two Sims) | (a) a new context: mode Full-Auto, supported mask 3, default Full-Auto, matches its registry row; (b) `SetMode( kSemi )` and `SetMode( kFullAuto )` accepted, `kBurst`, 0 and 3 refused, mode unchanged after a refusal; (c) `NextSupported`: Full-Auto -> Semi -> Full-Auto; (d) `switch_fire_mode` through `TriggerSwitchFrame` with `IN_ALT1` for one frame while idle switches, while firing / reloading / during the deploy delay is refused (one row per `SwitchBlock` reason); (e) Semi, Fire held 1 s -> exactly 1 round; (f) Semi, 10 clicks (1 frame down, 1 up) every 0.02 s -> rounds never closer than the cycle (0.0955 / 0.07 s, +-1 frame); (g) Semi, empty clip, Fire held -> one dry click, latched; (h) Semi sustained drop: AK-47 10 clicks 0.2 s apart standing -> sustained 80 +- 0.5 (2 per round, no recovery inside 0.3 s); MAC-10 30 clicks 0.1 s apart -> 70 (floor); then 2.0 s still with no shot -> 100; (i) Semi clicks 0.6 s apart standing: the value after each click is >= the value before the previous click minus the drop (recovery runs between clicks), and moving (`speed2D` 200) between the same clicks -> no recovery (the drop accumulates); (j) Full-Auto rows unchanged (the existing Context tests still pass); (k) `ApplyTriggerModeState( kSemi )` keeps Semi, `ApplyTriggerModeState( 4 )` -> Full-Auto (default) with `replaced`; (l) `ArmouryMode( def ) == kFullAuto`. |
| `client/tf_accuracy_selftest.cpp` | `TestAK47Mac10ModeCone` | For `kAK47` and `kMac10`: `ModeForTrigger( p, kSemi ) == Primary`, `( p, kFullAuto ) == Secondary`; `NextSpread( p, Primary, st, mv ) == NextSpread( p, Secondary, st, mv )` for shots 0, 1, 5, 15, 30 and the four movement tiers (air, moving 200 u/s, ducking, standing), so Semi and Full-Auto share one cone (Q-J3); `SustainedFor( WEAPON_AK47 ).drop == 2`, `burstDrop == 2`; `SustainedFor( WEAPON_MAC10 )` equals the defaults (1, 70, 1.5). |

### 6.2 Existing tests that must change (Q-J1: BLOCKED until the human confirms)

| # | File / test (tf-base-112 lines) | Today | After P15j | Why |
|---|---|---|---|---|
| 1 | `client/tf_weapons_selftest.cpp` `TestMac10` `:1965-1967` (constants) and `:2013-2015` (reload targets) | `!MAC10_CHAMBER`; "a reload with 10 left gives 30 (never 31)", `RoundsToLoad( .., 10, 90 ) == 20` | `MAC10_CHAMBER`; 10 left -> 31, `RoundsToLoad( .., 10, 90 ) == 21`; message text "chambered round" | request 1 |
| 2 | `client/tf_weapons_selftest.cpp` `TestAK47` `:1886-1889` and `TestMac10` registry check (`:1980-1983`) | `e->triggerModes.supported == kFullAuto`, "Full-Auto only" | `supported == ( kSemi \| kFullAuto )`, default `kFullAuto`, "Semi and Full-Auto" | request 2 |
| 3 | `client/tf_trigger_selftest.cpp` `TestModeTable` `:211-221` | AK-47 and MAC-10 counted as `autoRows` (Full-Auto only), `autoRows == 2`, `mp7Rows == 2` | AK-47 and MAC-10 join the Semi + Full-Auto group (`mp7Rows == 4`), `autoRows` removed; message text updated | request 2 |
| 4 | `client/tf_trigger_selftest.cpp` `TestAK47Context` `:2444-2445` and `:2465-2466` | "modes 2 (Full-Auto only)"; `!SetMode( kSemi )`; "the T cycle stays on Full-Auto" | modes 3; `SetMode( kSemi )` accepted, Burst / 0 / 3 refused; T cycle Full-Auto -> Semi -> Full-Auto | request 2 |
| 5 | `client/tf_trigger_selftest.cpp` `TestMac10Context` `:2601-2602`, `:2622-2623`, `:2642-2658` | as row 4, plus the "no chamber" block: 10 left -> 30 (reserve 70), "no reload at 30 (full)" | as row 4; the block asserts 10 left -> 31 (reserve 69), a reload at 30 loads 1 (31, reserve 89), no reload at 31 | requests 1 and 2 |

Not changed: `TestTriggerFullAutoOnly` (tests the constant, which stays), the `ArmouryMode` check at `tf_trigger_selftest.cpp:690-694` (both still give
Full-Auto), every crosshair, HUD, back-weapon and ground test. If any other existing check fails after D1-D6, the developer stops and reports it
(it is a further existing-test change that needs the human).

### 6.3 Evidence runs (test build `TF_EXPECT_KIND=test`, worktree `dist`, never the user's `dist\x64`; `scripts\run.bat x64`, 1600x900)

| Run | Steps | Expected |
|---|---|---|
| SP, `de_dust2_cz` (or `fy_dust_c11`), `developer 2` | `give mac10`; fire 5 rounds; R | `TFRELOAD start clip=25 ... target=31`, `done clip=31`; HUD ammo `31 / <n>` (screenshot) |
| SP | empty the MAC-10 (Fire held), release, press R | `done clip=30` (from empty: 30) |
| SP | `give ak47`; T | select-fire sound, HUD 1 bullet (screenshot), `TFTRIGGER switch w=weapon_ak47 from=full-auto to=semi` |
| SP | Semi: hold Fire 2 s | exactly one `TFSHOT fire ... mode=semi` |
| SP | Semi: click 10 times quickly standing, then wait 2 s | `tf_spread_debug` / the crosshair widens per click and recovers after the wait (screenshots before / after) |
| SP | T again on the AK-47; same steps on the MAC-10 | back to Full-Auto (2 bullets); MAC-10 Semi / Full-Auto as the AK-47 |
| SP | AK-47 in Semi: G (drop), pick it up; save, load | still Semi after the pick-up (`TFTRIGGER drop`, `pickup ... source=box`) and after the load |
| MP, listen server `+maxplayers 4` + second client | the SP steps on client 1 (host) and client 2 | the same lines and HUD on both clients; client 2 shows no mode or clip mismatch (`TFTRIGGER state` replaced lines absent, no `TFANIMSYNC` beyond the known Full-Auto ones); client 2's ammo shows 31 after a MAC-10 tactical reload |
| MP | client 2 holds the MAC-10 in Semi; client 1 watches in third person | client 2's shots are single (sound and muzzle flash once per click) |
| all | full self-test pass | `tf_weapons_selftest`, `tf_trigger_selftest`, `tf_accuracy_selftest` 0 failures; the other self-tests as before |
| real build, SP + listen server | `give ak47`, `give mac10`, T, fire, reload | modes switch, MAC-10 31 after a tactical reload, no `tf_test_*` / `tf_*_selftest` command, no `Host_Error` |

## 7. Contract

```cpp
// game_shared/weapons/mac10.h (after P15j)
#define MAC10_CHAMBER		true	// [human] 2026-12-03 (P15j): 30 + 1 after a reload with a round left, 30 from empty (P11f); replaces P14w Q7
#define MAC10_TRIGGER_MODES	tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }	// [human] P15j: born in Full-Auto
static_assert( tf_trigger::IsValidDef( MAC10_TRIGGER_MODES ), "P15j: the MAC-10 mode table is valid" );

// game_shared/weapons/ak47.h (after P15j)
#define AK47_TRIGGER_MODES	tf_trigger::ModeDef{ tf_trigger::kSemi | tf_trigger::kFullAuto, tf_trigger::kFullAuto, tf_trigger::BurstDef{} }	// [human] P15j: born in Full-Auto
static_assert( tf_trigger::IsValidDef( AK47_TRIGGER_MODES ), "P15j: the AK-47 mode table is valid" );

// CAK47WeaponContext::PrimaryAttack / CMac10WeaponContext::PrimaryAttack
const float flSpread = ConsumeShotSpread( tf_accuracy::ModeForTrigger( *AccuracyProfile(), GetTriggerMode()));
// no new class, member, message, cvar or command; tf_trigger::kFullAutoOnly stays defined
```

## 8. Done when

Q-J1 confirmed; clean x64 real and test builds; every self-test passes (new ones included); the SP and MP evidence runs of 6.3 logged with the
screenshots in the task folder's `evidence/`; real-build smoke passes with no `Host_Error`; `TACTICAL_FORCE.md` updated; fork PR merged and tagged;
hl PR bumps the gitlink.
