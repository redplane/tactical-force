# P15k — An empty weapon stays in hand and is reloaded by hand (players); NPCs and future bots keep the automatic behaviour: architecture design

- **Task:** P15k (`plans/2026-11-30_2026-12-04/p15k-empty-weapon-manual-reload/`). Feature ID **F15.11**.
- **Depends on:** nothing new. Touches P12i (reload gate and queue), P12q (scoped zoom resume), P14i (held last-shot pose), P14p (empty weapons are
  selectable), P14z (one `GetNextBestWeapon` for both rules classes), all merged. Independent of P15a to P15i (P15e's "remove the planted C4, then
  `GetNextBestWeapon`" is an item removal, not an empty-weapon switch, and is not changed). Shares `client/tf_trigger_selftest.cpp` and
  `TACTICAL_FORCE.md` with P15j: land after P15j (rebase only, no logical dependency).
- **Branches:** fork `redplane/PrimeXT` `tf/p15k-empty-weapon-manual-reload` from the latest `tf-base-N` when work starts; PR into the fork's
  `master`, tag `tf-base-N+1`; hl `features/p15k-empty-weapon-manual-reload` bumps the gitlink. No engine change.
- **Status: BLOCKED — awaiting human confirmation** of two existing self-test changes (Q-K1). Q-K2 to Q-K4 have defaults.
- **Author:** architect agent, 2026-12-03. No production code. Code read at fork tag `tf-base-112`.
- **Why one task for requests 3 and 4:** both are the same ten lines of `CBaseWeaponContext::ItemPostFrame` (the "no fire button down" branch:
  first the empty-weapon switch, else the automatic reload), the same owner hook and the same simulation tests; two PRs would edit the same branch
  twice. P15j (requests 1 and 2) is weapon data and is a separate task.

## 0. Questions for the human

| # | Question | Proposed default |
|---|---|---|
| **Q-K1** | **Existing tests that must change** (6.2): two blocks of the P12i reload-gate simulation assert that an empty weapon reloads by itself ("the automatic reload starts when the last-round animation ends", "with Fire held through the end there is no automatic reload until release"). For a player that is now wrong. | Keep both blocks unchanged in what they check, but run them with the **bot** policy (they become the proof that the bot hook keeps today's behaviour), and add twin blocks with the **player** policy asserting no reload. **Needs your yes.** |
| **Q-K2** | **Future bots and request 3.** Request 4 is explicitly player-only. Request 3's example is a player. Should a future bot still switch away from an empty weapon by itself? | **Yes for bots:** the bot policy keeps both automatic actions (switch and reload), so a bot never stands with an empty gun. Players get neither. One policy row, so changing it later is one constant. |
| **Q-K3** | **Scoped weapons (AWP, AR-10, AUG A2, Dragunov).** Today, after the last round with reserve ammo, the zoom stays down at the end of the bolt because a reload is "pending" (P12i: no zoom flash before the automatic reload). With no automatic reload, nothing follows. | **The zoom comes back** at the end of the bolt (as after any other shot); pressing R drops it and reloads (the existing `ScopedReload`). |
| **Q-K4** | **A HUD hint** ("press R") when the weapon in hand is empty? Not requested. | **None.** The ammo numbers already turn red when the weapon is fully empty; nothing new is drawn. |

## 1. Goal

A player's empty weapon stays in hand (no switch to another weapon) and is not reloaded until the player presses Reload, in single-player and
multiplayer alike; NPCs are not touched, and a future bot gets today's automatic switch and reload through one owner hook.

## 2. Findings

- **The only automatic switch and the only automatic reload are one branch** of `CBaseWeaponContext::ItemPostFrame`
  (`game_shared/weapon_context.cpp:217-249`), run when no fire button is down:
  1. server only (`#ifndef CLIENT_DLL`): if `!IsUseable()` (clip 0 and no reserve, `:278-290`) and the cycle is over, and the weapon lacks
     `ITEM_FLAG_NOAUTOSWITCHEMPTY`, call `g_pGameRules->GetNextBestWeapon( player, weapon )`. **This is the reported USP -> primary switch.**
  2. otherwise (client prediction and server): `tf_reload_gate::AutoReloadDue( clip, NOAUTORELOAD flag, cycleOver, animOver )` -> `Reload()`
     (`TFRELOADQ auto`).
  No TF weapon sets `ITEM_FLAG_NOAUTORELOAD` or `ITEM_FLAG_NOAUTOSWITCHEMPTY` (every `GetItemInfo` sets only `ITEM_FLAG_SELECTONEMPTY`).
- **Why the human now sees the switch in single-player:** before P14z, `CHalfLifeRules::GetNextBestWeapon` was the stock stub `return FALSE`,
  so single-player never switched away from an empty weapon while multiplayer did (an SP/MP difference nobody had noticed). P14z (tf-base-111)
  moved the one implementation into `CGameRules` (`server/gamerules/gamerules.cpp:363`), so both modes now switch. The fix therefore must not
  live in a rules class: it lives in the shared weapon code, before `GetNextBestWeapon` is asked.
- **Other `GetNextBestWeapon` callers are not empty-weapon switches** and stay: drop (`player.cpp:4686`, P14z), give-replace (`player.cpp:4877`),
  `UTIL_GetNextBestWeapon` (`util.cpp:507`, no TF caller). `CBasePlayerWeapon::RetireWeapon` (`weapons.cpp:1022-1032`) has no caller (dead HL code;
  left alone, noted in `TACTICAL_FORCE.md`).
- **The client never selects a weapon by itself:** `client/ammo.cpp` sends a weapon command only from `SelectSlot` (a slot key, `:413`); P14p
  removed the menu.
- **Scoped weapons:** `CScopedWeaponContext::ReloadPending` (`game_shared/weapons/tf_scoped_weapon.cpp:135-140`) counts "empty magazine with reserve
  and no NOAUTORELOAD flag" as a pending reload, which keeps the zoom down at the end of the bolt (`tf_scope::DecideZoomResume`). It mirrors the
  automatic reload and must follow the same policy.
- **P14i held pose:** `HoldsLastShotPose()` already holds the last-shot pose while the magazine is empty "until the reload, a switch or a drop";
  only the documentation says "an empty weapon with reserve reloads by itself".
- **NPCs never run this code.** `CNpcHuman` keeps its own magazine and reload (`server/npc/npc_human.cpp`, `TACTICAL_FORCE.md` "Ammunition": it
  reloads when the magazine is empty or after 3 s without an enemy below half); it only creates a weapon entity to drop on death. `CBaseNpcPlayer`
  derives from `CNpcBase`, not `CBasePlayer`. A weapon context always belongs to a `CBasePlayer`. So a player rule in the weapon context cannot change
  an NPC.
- **Bots:** none exist. An engine fake client (a future bot) has `FL_FAKECLIENT` in `pev->flags`; a future bot class would derive from `CBasePlayer`.
- **Prediction:** the client predicts only the local player, who is always a human; a bot is never predicted. So the client can use the player policy
  without asking the server, and server and client always agree.

## 3. Design

| # | Decision |
|---|---|
| D1 | **Pure policy** `game_shared/weapons/tf_empty_weapon.h` (header only, like `tf_reload_gate.h`): `enum class Owner { Player, Bot }`, `struct Policy { bool autoReload; bool autoSwitch; }`, `kPlayerPolicy = { false, false }`, `kBotPolicy = { true, true }` (Q-K2), `ForOwner( Owner )`, `OwnerName( Owner )`. A typed table, not an `if` chain: a new owner kind is one enum value and one row. |
| D2 | **Pure decision** in the same header: `Action Decide( const In & )` with `Action { Idle, Switch, Reload, HoldEmpty }`. Inputs: `serverSide`, `useable`, `cycleOver`, `animOver`, `clip`, `noAutoSwitchFlag`, `noAutoReloadFlag`, `policy`. Rule (the old order, kept): if `serverSide && !useable && cycleOver && !noAutoSwitchFlag` then `Switch` if `policy.autoSwitch`, else `HoldEmpty`; else if `AutoReloadDue( clip, noAutoReloadFlag, cycleOver, animOver )` then `Reload` if `policy.autoReload`, else `HoldEmpty`; else `Idle`. `tf_reload_gate::AutoReloadDue` is reused unchanged. `Decide` reads no rules class, so single-player and multiplayer get one answer by construction. |
| D3 | **Owner hook.** `IWeaponLayer` gains `virtual tf_empty_weapon::Policy GetOwnerEmptyWeaponPolicy() = 0;`. Server layer: `m_pWeapon->m_pPlayer ? m_pWeapon->m_pPlayer->EmptyWeaponPolicy() : tf_empty_weapon::kPlayerPolicy`. Client layer: the `PlayerState` field `emptyPolicy` (default `kPlayerPolicy`; the prediction code never sets it, the local player is a human; self-tests set `kBotPolicy`). `CBasePlayer` gains **`virtual tf_empty_weapon::Policy EmptyWeaponPolicy() const`**: `ForOwner( ( pev->flags & FL_FAKECLIENT ) ? Owner::Bot : Owner::Player )`. **This is the bot hook:** a future bot is a fake client (automatic) or a `CBasePlayer` subclass that overrides `EmptyWeaponPolicy()`. In the test build a per-player override (D9) wins. |
| D4 | **`ItemPostFrame`** "no fire button down" branch calls `Decide` once: `Switch` -> `GetNextBestWeapon` exactly as today (server only, `m_flNextPrimaryAttack` + 0.3 s on success; on failure it falls through to `WeaponIdle`); `Reload` -> `Reload()` with the existing `TFRELOADQ auto` log; `HoldEmpty` -> log once (D8) and `WeaponIdle()` (which keeps the P14i last-shot pose); `Idle` -> `WeaponIdle()`. The rest of `ItemPostFrame` (R held, the P12i queue, Semi latch, burst) is untouched, so **a manual reload works exactly as today**: R on an empty weapon with reserve reloads at once if the shoot animation is over, or is queued until it ends; R with no reserve does nothing. |
| D5 | **Scoped zoom** (Q-K3): `CScopedWeaponContext::ReloadPending()` = `m_fReloadQueued \|\| ( m_iClip == 0 && policy.autoReload && !NOAUTORELOAD && reserve > 0 )`. A player who fires the last round zoomed gets the zoom back at the end of the bolt; R then drops it (`ScopedReload`, unchanged). A bot keeps today's "zoom stays down". `tf_scope::DecideZoomResume` is unchanged. |
| D6 | **What "no auto-switch" covers:** an empty weapon in hand is never put away by the game, whether it has reserve or not, and whatever else is carried. The player changes weapon only with the slot keys, Q (`lastinv`), drop (G) or `give`. Unchanged on purpose: dropping the weapon in hand still selects the next carried weapon (P14z: the hand is empty, this is not an empty-weapon switch), give-replace, picking up never switches (P12m), an empty weapon can be selected (P14p), the P15e C4 removal after a plant. |
| D7 | **SP / MP parity (CLAUDE.md):** the rule is in shared weapon code (`game_shared/`), called the same way under `CHalfLifeRules` and `CHalfLifeMultiplay`; neither rules class gets code. `GetNextBestWeapon` stays the one `CGameRules` member (P14z `static_assert`s in `server/game.cpp` kept). The self-tests and the evidence runs cover single-player and multiplayer, with another weapon carried (6.3 cases A, B, C) and without (case D). |
| D8 | **Logs** (both builds, `at_aiconsole`, developer 2): `TFEMPTY hold w=<classname> clip=0 reserve=<n> owner=player reason=<no-auto-switch\|no-auto-reload>` once per empty spell (server; a non-networked, unsaved `m_fEmptyHoldLogged` on the context, cleared when the clip becomes > 0, on `Deploy` and on `Holster`); bot path: the existing `TFRELOADQ auto` and a new `TFEMPTY auto-switch w=<from> owner=bot`. |
| D9 | **Test build only** (`#ifdef TF_DEV_TESTS`): `CBasePlayer::m_iTfDevEmptyOwner` (-1 = automatic, 0 = player, 1 = bot; not saved, not networked) read first by `EmptyWeaponPolicy()`; server command `tf_test_emptyweapon` (7.2). In the real build `EmptyWeaponPolicy()` is the D3 rule only. |
| D10 | **NPCs:** no change (they never run a weapon context, section 2). The Black Ops keeps reloading by itself; evidence shows it (6.3 case I). No NPC death, movement, animation or grounding code is touched, so the NPC death-on-the-floor evidence rule does not apply. |
| D11 | **Documentation** (`TACTICAL_FORCE.md`): new section "Empty weapon: no automatic switch, no automatic reload for players (P15k)"; edit the P12i line "The automatic reload of an empty weapon waits for the last-round animation as well" (now bots only), the P12q / AWP zoom bullet (D5), the P14i "Held pose" bullet ("reloads by itself" -> "until the player reloads"), the P14p side-effect note ("the auto-switch after a drop or a give swap may pick an empty weapon": still true, not an empty switch), and a one-line note that `RetireWeapon` is unused. |
| D12 | **Not affected:** FGD, weapon data files, assets, HUD, network format (`delta.lst`), saves (no saved field added), the engine. |

## 4. Database / API / environment

- Database changes: none. API changes: none (no HTTP). New test-build server command only (7.2).
- Environment variables: none. Cvars: none.

## 5. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/weapons/tf_empty_weapon.h` (new) | D1, D2 (pure, header only). |
| `game_shared/weapon_layer.h` | D3: `GetOwnerEmptyWeaponPolicy()` pure virtual; include `weapons/tf_empty_weapon.h`. |
| `server/server_weapon_layer_impl.{h,cpp}` | D3 server implementation. |
| `client/client_weapon_layer_impl.{h,cpp}`, `client/weapon_predicting_context.h` | D3 client implementation; `PlayerState::emptyPolicy` (default `kPlayerPolicy`). |
| `server/player.h`, `server/player.cpp` | D3 `virtual tf_empty_weapon::Policy EmptyWeaponPolicy() const`; D9 `m_iTfDevEmptyOwner` (test build, initialised -1 in `Spawn`). |
| `game_shared/weapon_context.h`, `game_shared/weapon_context.cpp` | D4 branch through `Decide`; D8 `m_fEmptyHoldLogged`, cleared in `DefaultDeploy`, `Holster` and when the clip is > 0. |
| `game_shared/weapons/tf_scoped_weapon.cpp` | D5 `ReloadPending`. |
| `server/game.cpp` | D9 `tf_test_emptyweapon` (test build, next to `tf_test_nextweapon`). |
| `client/tf_trigger_selftest.cpp` | 6.1 new tests; 6.2 changed blocks. |
| `client/scope_selftest.cpp` | 6.1 `TestScopedZoomAfterLastRound`. |
| `TACTICAL_FORCE.md` | D11. |
| hl: `plans/.../p15k-.../implementation-plan.md`, gitlink | developer. |

## 6. Tests to define

Self-tests are test build only, run with the existing client commands `tf_trigger_selftest` and `tf_scope_selftest` (in-memory simulation on
`CClientWeaponLayerImpl`, no engine, no disk). The rules-class and server paths are proven by the server command of 7.2 in SP and MP.

### 6.1 New tests

| File | Test | Covers |
|---|---|---|
| `client/tf_trigger_selftest.cpp` | `TestEmptyWeaponPolicy` | `ForOwner( Player ) == { false, false }`, `ForOwner( Bot ) == { true, true }`, `OwnerName`; `Decide` over all 2^7 combinations of `serverSide, useable, cycleOver, animOver, clip0, noAutoSwitchFlag, noAutoReloadFlag` x both policies against a reference expression of D2; the player policy never yields `Switch` or `Reload`; the bot policy yields exactly what the tf-base-112 branch did (the old expression, written out in the test); `HoldEmpty` only where the bot would act. |
| `client/tf_trigger_selftest.cpp` | `TestEmptyNoAutoReloadSim` (inside the existing per-weapon-length loop, `wc` x 3 frame rates) | Player policy: one round left, fire it, then `Lf + 200` frames with no button -> `reloadStarts == 0`, clip 0; then R -> the reload starts in that frame (animation over) and the clip fills; R pressed during the last-round animation -> queued, starts when it ends (P12i unchanged); Fire held on empty -> one dry click per press, no reload; no reserve + R -> nothing. |
| `client/tf_trigger_selftest.cpp` | `TestEmptyRealWeapons` | On the real contexts (`CHKUSPWeaponContext`, `CGlock17...`, `CAK47...`, `CMac10...`, `CMP7...`, `CM3...`, `CXM1014...`): empty with reserve, 3 s idle -> no reload (`m_fInReload` and `m_fInSpecialReload` stay idle, clip 0); then R -> reload completes to the magazine size (USP 12, AK-47 30, M3 shells inserted one by one); the same run with `emptyPolicy = kBotPolicy` -> the reload starts by itself when the animation ends (today's behaviour). |
| `client/scope_selftest.cpp` | `TestScopedZoomAfterLastRound` | AWP and AR-10 zoomed, last round, reserve 10: player policy -> `ReloadPending()` false, the zoom resumes at the end of the bolt (FOV = the zoom FOV, `TFSCOPE resume`), then R -> FOV 0 and the reload starts; bot policy -> `ReloadPending()` true, the zoom stays down and the reload starts by itself; empty with no reserve -> resume in both policies. |

### 6.2 Existing tests that must change (Q-K1: BLOCKED until the human confirms)

| # | File / block (tf-base-112 lines) | Today | After P15k | Why |
|---|---|---|---|---|
| 1 | `client/tf_trigger_selftest.cpp:504-511`, block "the automatic reload of an empty weapon starts at the end of the last-round animation" | runs on the default (now player) layer and expects a reload | the `Sim` sets `state.emptyPolicy = kBotPolicy` first; the check and message are unchanged except the prefix "bot:" | request 4: a player no longer reloads by itself; the bot hook keeps the old rule |
| 2 | `client/tf_trigger_selftest.cpp:512-519`, block "with Fire held through the end there is no automatic reload until release" | as row 1 | as row 1 | as row 1 |

Not changed: the `AutoReloadDue` truth table (`:394-397`, the function is reused unchanged), `DecideZoomResume` tables (`scope_selftest.cpp:115-126`,
`tf_trigger_selftest.cpp:552-566`), every queue / R-held test (the manual path is unchanged), the P14z `tf_test_nextweapon` and its `static_assert`s.
If any other existing check fails, the developer stops and reports it (a further existing-test change needs the human).

### 6.3 Evidence runs (test build `TF_EXPECT_KIND=test`, worktree `dist`, never the user's `dist\x64`; `scripts\run.bat x64`, 1600x900, `developer 2`)

Every case runs in **single-player** (`+map de_dust2_cz`) and on a **listen server** (`+maxplayers 4`, a second client), on client 1 and on client 2,
through `tf_test_emptyweapon <client#> <stage>` (7.2), each followed by a 3 s wait and `report`.

| Case | Setup | Expected (SP and MP, both clients) |
|---|---|---|
| A (the human's example) | AK-47 + USP carried, USP in hand, USP clip 0, no .45 ACP reserve | after 3 s: USP still in hand, `TFEMPTY hold ... reason=no-auto-switch`, `report` PASS; screenshot (USP view model, ammo `0 / 0` red) |
| B | as A with 24 .45 ACP reserve | after 3 s: clip 0, no reload, `reason=no-auto-reload`; `+reload` -> `TFRELOAD done clip=12`; screenshot before R |
| C | AK-47 in hand, AK-47 clip 0, no reserve, USP carried | AK-47 stays in hand |
| D | USP only, clip 0, no reserve | USP stays, no error, slot key 1 does nothing (no primary) |
| E (bot hook) | `owner bot` override on that client, then A and B | A switches to the AK-47 (`TFEMPTY auto-switch ... owner=bot`); B reloads by itself (`TFRELOADQ auto`); `owner auto` restores the player rule |
| F | M3 in hand, clip 0, 8 shells reserve | no shell inserted in 3 s; R -> the shell reload runs |
| G | AWP zoomed, 1 round, 10 reserve: fire | zoom returns at the end of the bolt (screenshot); R drops it and reloads |
| H (regression) | `tf_test_nextweapon <client#>` (P14z) | PASS in SP and MP: dropping the weapon in hand still selects the next |
| I (NPCs) | `tf_dev_npc_spawn 1` (after P15a; `tf_npc_spawn 1` before it), let it fight until its magazine is empty | the NPC reloads by itself (`TFNPC` reload line, `tf_npc_info` clip refilled) |
| self-tests | `tf_trigger_selftest`, `tf_scope_selftest` and every other self-test | 0 failures |
| real build smoke | SP and listen server: fire the USP empty with and without reserve, wait, press R; Q / slot keys | no switch, no automatic reload, R reloads, slot keys switch; `tf_test_emptyweapon` is an unknown command; no `Host_Error` |

## 7. Contract

### 7.1 Code

```cpp
// game_shared/weapons/tf_empty_weapon.h (new, pure)
namespace tf_empty_weapon
{
enum class Owner { Player, Bot };
struct Policy { bool autoReload; bool autoSwitch; };
constexpr Policy kPlayerPolicy = { false, false };	// request 4 (player-only), request 3
constexpr Policy kBotPolicy = { true, true };		// the hook for future bots (Q-K2)
constexpr Policy ForOwner( Owner o ) { return o == Owner::Bot ? kBotPolicy : kPlayerPolicy; }
const char *OwnerName( Owner o );			// "player" / "bot" (inline)

enum class Action { Idle, Switch, Reload, HoldEmpty };
struct In
{
	bool serverSide;	// the switch is decided on the server only (as before)
	bool useable;		// CBaseWeaponContext::IsUseable()
	bool cycleOver;		// m_flNextPrimaryAttack < time base
	bool animOver;		// ReloadAnimOver()
	int clip;
	bool noAutoSwitchFlag;	// ITEM_FLAG_NOAUTOSWITCHEMPTY
	bool noAutoReloadFlag;	// ITEM_FLAG_NOAUTORELOAD
	Policy policy;
};
Action Decide( const In &in );				// D2 (inline)
}

// game_shared/weapon_layer.h
virtual tf_empty_weapon::Policy GetOwnerEmptyWeaponPolicy() = 0;

// server/player.h (CBasePlayer)
virtual tf_empty_weapon::Policy EmptyWeaponPolicy() const;	// FL_FAKECLIENT -> Bot, else Player; a bot class may override
#ifdef TF_DEV_TESTS
int m_iTfDevEmptyOwner;						// -1 automatic, 0 player, 1 bot (not saved)
#endif

// client/weapon_predicting_context.h (PlayerState)
tf_empty_weapon::Policy emptyPolicy = tf_empty_weapon::kPlayerPolicy;
```

### 7.2 Test-build server command (`server/game.cpp`, `TF_DEV_TESTS` only)

`tf_test_emptyweapon <client#> <stage> [arg]`, every line prefixed `TFEMPTYTEST <single-player|multiplayer>`:

| Stage | Effect |
|---|---|
| `setup <a\|b\|c\|d\|f\|g>` | strip the player and build the case of 6.3 (gives, selects, sets clip and reserve; `g` also zooms the AWP) |
| `owner <auto\|player\|bot>` | sets `m_iTfDevEmptyOwner` |
| `report <hold\|switch\|reload>` | prints the weapon in hand, clip, reserve, `inReload`, owner, and `PASS` / `FAIL` against the expected outcome |

Usage errors print `usage: tf_test_emptyweapon <client#> <setup|owner|report> <arg>`; an unknown client prints `no such client`.

## 8. Done when

Q-K1 confirmed; clean x64 real and test builds; every self-test passes; the SP and MP evidence of 6.3 logged (both clients) with the screenshots in
the task folder's `evidence/`; real-build smoke passes, no `Host_Error`; `TACTICAL_FORCE.md` updated; fork PR merged and tagged; hl PR bumps the
gitlink.
