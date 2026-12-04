# P15v: the AWP keeps a round in the chamber (10 + 1): architecture design

- **Task:** P15v (`plans/2026-11-30_2026-12-04/p15v-awp-chamber/`). Feature ID: none yet (related F11.6 chambered round, F11.15 AWP).
- **Depends on:** nothing new. Builds on P11f (chambered round), P11o (AWP), P12i / P15k (zoom resume around a reload), P15t (drop keeps the
  clip), all merged. Fork at `tf-base-141` when this was written.
- **Branches:** fork `redplane/PrimeXT` `tf/p15v-awp-chamber` from the latest `tf-base-N` (141 or later). PR into the fork's `master`, tag
  `tf-base-N+1`, then hl `features/p15v-awp-chamber` bumps the `game/primext` gitlink. No engine change.
- **Status: UNBLOCKED (2026-12-04).** The human answered Q-V1 yes, Q-V2 yes, Q-V3 accepted ("do it, I care about the final result"); see the answers below.
- **Author:** architect agent, 2026-12-04. No production code.

## 0. Questions for the human

| # | Question | Proposed default |
|---|---|---|
| **Q-V1** | **Existing tests that must change** (section 5.2): `TestAWP` asserts "no chamber, never 11" (`tf_weapons_selftest.cpp:628-632`), and `TestReload` asserts that the default is no chamber (`:547-548`, only if Q-V2 is yes). They record the old OQ-W10 decision that the new rule reverses. | Change them as listed in 5.2. No check is deleted, and each one asserts the new value. **This needs your yes.** |
| **Q-V2** | **Should `tf_reload::kDefaultCanChamberRound` become `true`**, so a weapon that says nothing gets the chamber? | **Yes** (section 3, D5). It matches the new rule ("almost every weapon"). M3, XM1014 and Colt Python already pass `false` explicitly, and C4 passes a literal `false`. This reverses F11.6 / OQ-F1 ("a weapon that does not set the flag has no chamber"), so the product-owner must update F11.6 in `features.md`. |
| **Q-V3** | **R on a full AWP (10 rounds) while zoomed.** Today it does nothing and the zoom stays. With the chamber it loads 1 round, which drops the zoom and plays the 2.9 s reload (the Dragunov behaves this way today). | **Accept it.** It follows directly from the rule and matches the Dragunov. The zoom rules themselves (P12i / P15k) do not change. |

**Human answers (2026-12-04):** Q-V1 YES: change the existing self-tests that pin the old values (assert the new values, delete none). Q-V2 YES: `tf_reload::kDefaultCanChamberRound` becomes true, `TestChamberRule` pins M3, XM1014, Colt Python (and C4) as the only no-chamber weapons, and F11.6 / OQ-F1 in `features.md` is updated (done, note dated 2026-12-04, P15v). Q-V3 accepted: R on a full 10 while zoomed loads 1 round and drops the zoom, like the Dragunov.

Recorded, not asked: OQ-W10 (P11o, "the AWP reloads to 10, never 10 + 1") is replaced by the human's 2026-12-04 rule.

## 1. Goal

The AWP reloads to 10 + 1 when it still has a round loaded and to 10 from empty, the same as every other chambered weapon, in SP and MP.
Nothing else about the AWP changes.

## 2. Findings (fork `tf-base-141`)

- **The flag.** `awp.h:52` `#define AWP_CHAMBER false` (comment "never 10 + 1 ... OQ-W10"). `awp.h:3` (file header) says "no chambered round
  (P11f flag false)". `awp.cpp:31` passes the flag to `CScopedWeaponContext` -> `CBaseWeaponContext` (`m_fCanChamberRound`, const).
- **Reload path.** `CAWPWeaponContext::Reload` (`awp.cpp:236-245`) gates on `tf_reload::CanReload( AWP_MAX_CLIP, AWP_CHAMBER, clip, reserve )`, then
  calls `ScopedReload()` and `DefaultReload( AWP_MAX_CLIP, ... )`. `DefaultReload` (`weapon_context.cpp:443-447`) and the completion
  (`weapon_context.cpp:137`) use `m_fCanChamberRound`. Flipping the macro is therefore the whole behaviour change, and the gate, the start
  and the completion stay in agreement. Server and client prediction share the context, so they agree too.
- **New weapon.** `AWP_DEFAULT_GIVE == AWP_MAX_CLIP` (10) and `tf_carry::ForNewWeapon` gives 10 loaded + 30 reserve (`weapons.cpp:983-991`).
  The chamber never adds a round to a new weapon (P11f), so a new AWP still holds 10.
- **Zoom resume** (`tf_scoped_weapon.cpp:99-140`). `ScopedReload` drops the FOV and clears `m_fResumeZoom`. `ReloadPending()` is "queued, or
  clip 0 + bot policy + reserve". Neither reads the magazine size, so the zoom rules need no change. The only visible difference is Q-V3.
- **HUD.** `hud_panels.cpp:155` caps the shown clip at 999, and 31 / 51 already display. No AWP-specific HUD code reads the magazine size.
- **Bots.** `tf_bot_ammo.cpp`, `tf_bot_brain.cpp` and `tf_bot_perception.cpp` use `iMaxClip()` (10) through `MagazineLow( clip, maxClip )`
  and `clip * 3 < maxClip`. A clip of 11 is "not low". The reload itself is the shared `Reload()`, so a bot gets 11 / 10 with no bot change.
  The loadout reserve (`BotSpawnReserve`, `BotReserveRefill`) counts magazines of `iMaxClip()` and does not change.
- **NPCs.** `tf_npc_weapon.cpp:25` (AWP row, clip `AWP_MAX_CLIP`) and the NPC drop clamp (`npc_human.cpp:276`, clip <= `iMaxClip()`) already
  ignore the chamber for every weapon, the Dragunov included. They are unchanged and out of scope.
- **Drop / pickup.** The clip lives in the weapon's context and travels with the entity (P15t), as it already does for 31-round weapons.
- **Self-tests that pin the old value:** `client/tf_weapons_selftest.cpp:628` (`static_assert( !AWP_CHAMBER ... )`), `:629-630` (`AWP_CHAMBER == false`,
  message "no chamber"), `:631-632` (reload math with `false`, "never 11"). The default: `:547-548` (`static_assert( !kDefaultCanChamberRound )`
  and the matching `Check`). `scope_selftest.cpp` `TestScopedContext` / `TestScopedZoomAfterLastRound` and the `tf_accuracy_selftest` AWP tests
  do not depend on the magazine size (checked) and stay as they are.
- **Contexts that use the default today:** `server/weapons/cycler_weapon.cpp:51` (`iMaxClip = WEAPON_NOCLIP`, and `ReloadTarget` returns
  `maxClip` for `maxClip < 1`, so there is no effect) and the `Probe` in `tf_weapons_selftest.cpp:2538` (it only checks the p_ model). Every
  real weapon passes its flag explicitly; `tf_dev_primary` inherits the USP's `true`.
- **Docs:** `TACTICAL_FORCE.md:182-185` (the default is false, and "the HK USP ... deliberate deviation"), `:321` (AWP "always fills to 10
  (`AWP_CHAMBER` false, P11f)").

## 3. Design

| # | Decision |
|---|---|
| D1 | **Flip the flag.** `awp.h:52`: `#define AWP_CHAMBER true	// [human] 2026-12-04 (P15v): a reload with a round loaded gives 10 + 1, from empty 10 (P11f flag); replaces OQ-W10`. Update the `awp.h:3` header ("10 rounds plus a chambered round (a tactical reload gives 10 + 1)", the Dragunov wording). |
| D2 | **No code-path change.** `CAWPWeaponContext::Reload` keeps `tf_reload::CanReload( AWP_MAX_CLIP, AWP_CHAMBER, ... )`; with the flag true it allows a reload at 10 and refuses one at 11. Update its comment (`awp.cpp:238`) to: "a reload that would add nothing (11 loaded, or no reserve) does nothing, and the zoom stays". `AWP_MAX_CLIP`, `iMaxClip()`, `AWP_DEFAULT_GIVE`, `AWP_DEFAULT_CARRY`, the reload time and the animation stay as they are. |
| D3 | **Zoom:** no change to `CScopedWeaponContext`, `tf_scope::DecideZoomResume` or `ReloadPending`. R at 10 now reloads and drops the zoom (Q-V3). |
| D4 | **Bots, HUD, NPCs, network, save:** no change (section 2). `m_iClip` 11 already travels in `weapon_data_t` and in the save data. |
| D5 | **Default flip (Q-V2, recommended).** `tf_reload.h:17` becomes `constexpr bool kDefaultCanChamberRound = true;	// [human] 2026-12-04 (P15v): almost every weapon keeps a round in the chamber; M3, XM1014 and Colt Python pass false`. The safety argument: every registry weapon passes its own `<W>_CHAMBER` (or a literal), so no shipped weapon changes; the only default users are the cycler (no clip) and a test probe. A future weapon that forgets the flag then gets the rule's answer instead of the exception's answer. The three exceptions stay explicit `false` macros with a comment naming the rule. Add a new self-test (5.1, `TestChamberRule`) that lists every registry weapon's `CanChamberRound()`, so the exceptions are pinned by name. If Q-V2 is no, D5 is dropped and only the docs say "set the flag true". |
| D6 | **SP / MP parity:** the change is in shared weapon code (`game_shared/weapons/`), which both rules classes and the client prediction run. No rules-class code. Evidence covers both (section 5.3). |
| D7 | **Builds:** the behaviour is in both builds. Only the self-tests are test-build only (`TF_DEV_TESTS`). No new cvar, command or log line; the existing developer-2 `TFRELOAD start/done` lines show the counts. |
| D8 | **Docs (`game/primext/TACTICAL_FORCE.md`):** "Round in the chamber (P11f)": state the rule ("almost every weapon chambers a round; the exceptions are the M3, the XM1014 and the Colt Python; a TF deviation from CS 1.6"), the default (true if D5), and the AWP example 5 + 30 -> 11 + 24. AWP section `:321`: drop the "always fills to 10 (`AWP_CHAMBER` false)" deviation and write "a tactical reload gives 10 + 1, an empty one 10 (`AWP_CHAMBER` true, P15v)", and add the R-at-10 zoom note to the Zoom bullet. |
| D9 | **Not affected:** FGD (no new weapon), `weapon_awp.json` (back / ground rows), assets, the import script, sustained-fire accuracy (no row change; the AWP's explicit sniper values stay), the AWP's animation set (still the CS index model; moving it to the named set is a separate task). |

## 4. Database / API / environment variables

None (no database, no endpoint, no new config key).

## 5. Tests

### 5.1 New self-tests (test build)

- `client/tf_weapons_selftest.cpp`, in `TestAWP` (replacing the lines in 5.2): `static_assert( AWP_CHAMBER && AWP_EJECTS_SHELLS && AWP_MAX_CLIP == 10, "the AWP chambers a round, ejects shells and has 10 rounds" )`;
  reload math with `AWP_CHAMBER`: `ReloadTarget` 5 -> 11, 0 -> 10, 11 -> 11; `RoundsToLoad` 5 + 30 -> 6, 0 + 30 -> 10, 10 + 30 -> 1, 5 + 3 -> 3, 11 + 30 -> 0;
  `CanReload` false at 11, true at 10 with reserve, false with no reserve; `ForNewWeapon( 10, 30, 0, 60 )` -> 10 loaded + 30 (no chamber round on a new weapon).
  Follow the Dragunov block (`:1230-1240`).
- `client/tf_weapons_selftest.cpp`, new `TestChamberRule` (called from the suite's runner): build one context per registry weapon, reusing the
  `all[]` list pattern of `TestBackModelSingleSource` with the same count check against `tf_weapon_registry::Count()`. Check that `CanChamberRound()` is
  false exactly for `WEAPON_M3`, `WEAPON_XM1014`, `WEAPON_COLTPYTHON` and `WEAPON_C4` (no magazine reload), and true for every other weapon.
  Message: "P15v chamber rule: every weapon chambers a round except M3, XM1014, Colt Python (and the C4)". If D5 is accepted, also check that
  a `Probe` built with the defaults has `CanChamberRound() == true`.
- `client/scope_selftest.cpp`, new `TestAWPChamberReload` (a live context, using the `AwpEmptySim` pattern with the player policy, zoomed at start):
  1. clip 5, reserve 30, zoomed: R -> `m_fInReload`, FOV 0, resume 0. Run past `AWP_RELOAD_TIME` -> clip 11, reserve 24, FOV still 0 (the zoom does not come back by itself).
  2. clip 0, reserve 30: R -> after the reload clip 10, reserve 20.
  3. clip 10, reserve 30, zoomed: R -> reload starts, FOV 0. After it: clip 11, reserve 29 (Q-V3).
  4. clip 11, reserve 30, zoomed: R -> no reload, FOV stays 40, clip 11.
  5. clip 5, reserve 3: R -> clip 8, reserve 0.
  6. bot policy, clip 1, reserve 10, zoomed: fire the last round -> `ReloadPending` true, zoom stays down, the reload starts by itself and ends at clip 10.
  This is the P15k bot case extended to the end of the reload.
  Branches covered: `CanReload` true / false at 10 / 11 / no reserve; `DefaultReload` start + `ItemPostFrame` completion with and without a chambered target; `ScopedReload` zoomed / not zoomed.

### 5.2 Existing tests that must change (BLOCKED: Q-V1)

| Test | Change | Why |
|---|---|---|
| `tf_weapons_selftest.cpp:628` `static_assert( !AWP_CHAMBER ... )` | -> `AWP_CHAMBER` (see 5.1) | It pins OQ-W10, which the rule reverses |
| `tf_weapons_selftest.cpp:629-630` `AWP_CHAMBER == false`, message "no chamber" | -> `AWP_CHAMBER == true`, message "chamber" | same |
| `tf_weapons_selftest.cpp:631-632` reload math with `false`, "never 11" | -> the 5.1 math with `AWP_CHAMBER` | same |
| `tf_weapons_selftest.cpp:547-548` `static_assert( !kDefaultCanChamberRound )` and its `Check` (only if Q-V2 yes) | -> `kDefaultCanChamberRound` true, message "a weapon that says nothing chambers a round; M3, XM1014, Colt Python opt out" | It pins OQ-F1, which D5 reverses |

`TestScopedContext`, `TestScopedZoomAfterLastRound` and the `tf_accuracy_selftest` AWP tests stay unchanged and must still pass. That they
pass is the proof that the zoom behaviour is unchanged (criterion 6).

### 5.3 Evidence runs (`evidence/`)

Test build (`TF_EXPECT_KIND=test`), the agent's own dist / worktree, `scripts\run.bat x64 ...` (1600x900, no mouse capture, no focus steal), `developer 2`:
- **Self-tests:** every suite passes (`log-selftests.txt`).
- **SP** (`+map fy_dust_c11`, `give weapon_awp`): the log shows a fresh AWP at 10 / 30; fire 5 -> R -> `TFRELOAD start clip=5 reserve=25 target=11 load=6`,
  `done clip=11`; R at 11 -> no `TFRELOAD`; empty it -> R -> `target=10`; R at a full 10 while zoomed -> reload, `zoom=0 (reload)`. Also check
  that the zoom does not come back after the reload, and that after the last round it resumes at the end of the bolt (`TFSCOPE resume`). Add one
  first-person screenshot of the HUD showing 11.
- **SP drop:** drop an AWP holding 11 while the USP is carried. The USP is selected, picking the AWP back up shows 11, and `TFRELOAD` is absent.
- **MP** (`+maxplayers 4`, listen server + a second client): the same sequence on the client (prediction and server agree: no clip flicker
  11 -> 10 in the HUD; the `TFRELOAD done clip=11` server line), the drop / pickup between the two players, and one SyPB bot holding an AWP that
  reaches 11 after a tactical reload and 10 from empty (`TFRELOAD` lines with the bot's name).
- **Real build** (`scripts\build-game.bat x64`) smoke: SP and MP load `fy_dust_c11`, the AWP reloads to 11, no `Host_Error` (`log-real-sp.txt`, `log-real-mp.txt`).

## 6. Files to create / change

Fork (`game/primext`):
- `game_shared/weapons/awp.h`: `AWP_CHAMBER true` + header comment (D1).
- `game_shared/weapons/awp.cpp`: the `Reload` comment only (D2).
- `game_shared/weapons/tf_reload.h`: `kDefaultCanChamberRound = true` (D5, only if Q-V2 is yes).
- `game_shared/weapons/m3.h`, `xm1014.h`, `colt_python.h`: comments only ("one of the three exceptions to the chamber rule, 2026-12-04"), values unchanged.
- `client/tf_weapons_selftest.cpp`: 5.1 + 5.2.
- `client/scope_selftest.cpp`: `TestAWPChamberReload` (5.1) and its call in the runner.
- `TACTICAL_FORCE.md`: D8.

hl:
- `game/primext` gitlink bump; `plans/2026-11-30_2026-12-04/p15v-awp-chamber/{implementation-plan.md, evidence/}`.
- Product-owner (not the architect): `features.md` F11.6 wording if Q-V2 is yes, F11.15 if it records OQ-W10.

## 7. Contract

There are no new types or signatures. The values change:
- `#define AWP_CHAMBER true` (`awp.h`)
- `constexpr bool tf_reload::kDefaultCanChamberRound = true;` (`tf_reload.h`, Q-V2)
- New test-only functions: `static void TestChamberRule( void )` (`tf_weapons_selftest.cpp`) and `static void TestAWPChamberReload( void )` (`scope_selftest.cpp`).

## 8. Done when

The x64 real and test builds are clean. Every self-test suite passes, including the new and the changed checks. The SP and MP evidence in 5.3
is logged, and the real-build smoke runs in SP and MP have no `Host_Error`. `TACTICAL_FORCE.md` is updated. The fork PR is merged and tagged
`tf-base-N+1`, and the hl PR bumping the gitlink is merged. Conventions are met (fork branch `tf/p15v-awp-chamber`, hl branch `features/p15v-awp-chamber`).
