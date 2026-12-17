# P15ca.2: the weapon selected after the last grenade plays its draw: architecture design

- **Task:** P15ca.2 (`plans/2026-12-14_2026-12-18/p15ca2-grenade-last-throw-draw/`). Feature: F15ca.2.
- **Depends on:** none open. **P15ca.3 builds on the mechanism defined here** (same root cause).
- **Branches:** fork `tf/p15ca2-grenade-last-throw-draw`, hl `features/p15ca2-grenade-last-throw-draw`. Stack position 1st (`tf-base-271`), see `../p15ca-execution.md`.
- **Status: READY.** No existing test changes.
- **Author:** architect agent, 2026-12-17. No production code.

## 1. Goal

A switch the server makes on its own (the last grenade retired, a drop's auto-select, a pick-up into an empty hand) shows the next weapon's draw animation on the owner's screen, in SP and MP.

## 2. Root cause (read from the code, 2026-12-17)

1. The last throw is retired **on the server only**: `CGrenadeWeaponContext::ItemPostFrameBegin` (`game_shared/weapons/tf_grenade_weapon.cpp:139-175`) gets `Action::Retire` / `SwitchNow` from `tf_grenade::Step` and calls `ServerRetire` -> `TF_RetireGrenadeWeapon` (`server/tf_player_grenade.cpp:439`), which deploys the pending target or calls `g_pGameRules->GetNextBestWeapon` -> `CBasePlayer::SwitchWeapon` (`server/player.cpp:5544`) -> `Deploy` -> `DefaultDeploy` -> `SendWeaponAnim( draw seq )`. On the client `ServerRetire` is a no-op: the client never predicts this switch.
2. `CBaseWeaponContext::SendWeaponAnim` (`game_shared/weapon_context.cpp:470-489`), server side, sets `pev->weaponanim` and then **returns without sending `SVC_WEAPONANIM`** when `UsePredicting() && ENGINE_CANSKIP( player )` (cl_lw 1, the default, SP host and MP clients alike), because a predicting client is expected to play the animation itself.
3. The client plays it only if its prediction notices. `CWeaponPredictingContext::PostThink` (`client/weapon_predicting_context.cpp:87-145`) deploys locally only for its own switches (`HandleWeaponSwitch`, `CompletePendingSwitch`) and on respawn (`HandlePlayerSpawnDeath`). For a server-made switch the only safety net is the desync corrector (lines 139-144): it replays the server's `weaponanim` **only if the sequence index differs** from the one the client last played (`activeWeaponanim`).
4. The indices collide. Installed models (read 2026-12-17): grenade set `throw` = **2** (m-61, flashbang); gun set `draw` = **2** (draw_initial 3, draw_empty 4: hk-usp, ak-47, aug-a1, m-3 ...); melee `draw` = **2** (knife). After the throw the client's last animation is 2 and the server's new animation is 2 -> the corrector sees no difference -> nothing is played: the new view model appears frozen at the end of the old throw timing and goes to idle. (A weapon whose first draw is `draw_initial` (3) would be corrected one network round trip late, by luck.)

The same gap exists for **every server-made switch** (drop auto-select, pick-up into an empty hand, the bot loadout run) whenever the new draw index equals the index the client last played; and for the loadout change (P15ca.3), where the old weapon is often itself in `draw` / `draw_initial`.

**Proof to capture before the fix (evidence E0):** with `cl_lw 1` the bug shows; with `cl_lw 0` (the server sends every animation) the draw plays. The server log shows `TFWANIM draw ... seq=2` (or `TFMELEE draw ... seq=2`) and the client log has **no** `TFANIMSYNC` line.

## 3. Design

A server-made switch tells the owner about the draw itself. While a **server-switch scope** is open for a player, `SendWeaponAnim` sends `SVC_WEAPONANIM` to that player even when he predicts. The client then plays it through the engine (`CL_WeaponAnim`, `engine/client/parse/cl_parse.c:2465`), whatever index it last played. A switch the client asked for never opens the scope, so it is never played twice.

| # | Decision |
|---|---|
| D1 | `CBasePlayer` gets `int m_iTfServerSwitch = 0;` (not saved, reset in `Spawn`) and `bool TF_AnimToOwner() const { return m_iTfServerSwitch > 0; }`. |
| D2 | New header `server/tf_server_switch.h`: RAII `class CTfServerSwitchScope { public: CTfServerSwitchScope( CBasePlayer *pl, const char *why ); ~CTfServerSwitchScope(); }` (increments / decrements; null player is a no-op; logs nothing itself). |
| D3 | `CBaseWeaponContext::SendWeaponAnim` server branch: `if( UsePredicting() && ENGINE_CANSKIP( player->edict()) && !player->TF_AnimToOwner()) return;` When it sends because of the scope it prints `TFWANIM to-owner player=%d seq=%d` (`at_aiconsole`, both builds) and, in the test build, increments `CBaseWeaponContext::s_weaponAnimsToOwner` (next to the existing `s_weaponAnimsSent`). Bots: the engine drops `MSG_ONE` to a fake client; nothing changes for them. |
| D4 | Scope sites (this task): `CBasePlayer::SwitchWeapon` (all of `GetNextBestWeapon`'s switches: the drop auto-select, the last grenade, the bot loadout run; and `AddPlayerItem`'s pick-up into an empty hand, `player.cpp:4087`) with why `"switch-weapon"`; `TF_RetireGrenadeWeapon` (whole body, covers the pending-target branch that calls `target->Deploy()` directly) with why `"grenade-retire"`. **Not** `SelectItem` in general: its `Instant` calls also run inside `Spawn` (P15aq.3b warns that messages there are too early) and the client already deploys on respawn (`HandlePlayerSpawnDeath`). P15ca.3 adds the loadout-change site. **Spawn guard:** `SwitchWeapon` is also reached inside `Spawn` (the spawn loadout's `GiveNamedItem` -> `AddPlayerItem` -> empty hand -> `SwitchWeapon`); there the scope must stay closed (the client's `HandlePlayerSpawnDeath` already deploys, and P15aq.3b forbids early messages). `CBasePlayer` gets `bool m_fTfInSpawn` set for the body of `CBasePlayer::Spawn` (RAII or set / clear; reuse an existing flag if one already marks the spawn), and the `SwitchWeapon` scope opens only when `IsAlive() && !m_fTfInSpawn`. A stage checks that a respawn sends no to-owner animation. |
| D5 | Client: no behaviour change. For evidence only, a **test-build** client log `TFVMANIM seq=%d model=%s t=%.3f` (developer >= 1, `Con_DPrintf`) printed once whenever the view entity's sequence or animation start time changes (read `gEngfuncs.GetViewModel()` -> `curstate.sequence`, `curstate.animtime`, model name, in `HUD_Redraw` or the view-model draw path). It lets a log show "the draw started at t after the throw". P15ca.3 reuses it. |
| D6 | Double play: when the index differs (for example draw_initial 3 after a throw 2), both the forced message and the client corrector play the same sequence within the same frame or the next; the restart is invisible. Accepted; the evidence shows a single visible draw. |

Rejected alternative: key the client corrector on (view model, sequence). It misses a loadout change that re-gives the same weapon class (same model, same `draw_initial` index) and needs no less evidence. The server-side scope covers every case with one rule.

## 4. Contract

```cpp
// server/player.h (CBasePlayer)
int  m_iTfServerSwitch = 0;                        // P15ca.2: > 0 while the server deploys a weapon the client did not ask for
bool TF_AnimToOwner() const { return m_iTfServerSwitch > 0; }
bool m_fTfInSpawn = false;                         // P15ca.2: true during CBasePlayer::Spawn (SwitchWeapon opens no scope then)

// server/tf_server_switch.h
class CTfServerSwitchScope
{
public:
	CTfServerSwitchScope( CBasePlayer *pl, const char *why );
	~CTfServerSwitchScope();
	CTfServerSwitchScope( const CTfServerSwitchScope & ) = delete;
	CTfServerSwitchScope &operator=( const CTfServerSwitchScope & ) = delete;
private:
	CBasePlayer *m_pl;
};

// game_shared/weapon_context.h (test build)
#ifdef TF_DEV_TESTS
static int s_weaponAnimsToOwner;   // P15ca.2: animations sent to a predicting owner because of a server switch
#endif
```

## 5. Database / API / Environment variables

None.

## 6. Files to create / change

Fork: `server/player.h`, `server/player.cpp` (`SwitchWeapon`, `Spawn` reset), `server/tf_server_switch.h` (new; `.cpp` only if needed), `server/tf_player_grenade.cpp` (`TF_RetireGrenadeWeapon`), `game_shared/weapon_context.{h,cpp}` (`SendWeaponAnim`, counter), `server/tf_loadout_test.cpp` (stages, 7.1), the client file that hosts the `TFVMANIM` log (D5: `client/view.cpp` or `client/hud_redraw.cpp`, the developer picks the one that runs every frame with the view entity), `TACTICAL_FORCE.md` (a "server-made switches show their draw (P15ca.2)" paragraph with the root cause).
hl: gitlink, this folder, `../p15ca-execution.md` (first PR of the stack commits it), `evidence/`.

## 7. Tests

### 7.1 New (`server/tf_loadout_test.cpp`, `tf_test_loadout <client#> <stage>`, runs in SP and MP like the existing stages)
| Stage | Checks |
|---|---|
| `draw-after-last-grenade` | `Fresh( pl, "1,,hkusp,knife,m61," )`, M61 in hand with count 1; counter before; `TF_RetireGrenadeWeapon( pl, g, false )`; then: the USP is in hand, `pl->pev->weaponanim` == the USP's draw or draw_initial sequence (resolve by name from its model), `s_weaponAnimsToOwner` == before + 1, `pl->m_iTfServerSwitch == 0` after the call (scope closed). Repeat with `"1,,,knife,m61,"` (the knife's melee draw). |
| `draw-after-retire-pending` | the same with a pending target (`selectPending true`, `m_pTfPendingItem` set to the knife): the knife is deployed, counter + 1. |
| `draw-after-drop` | `Fresh( pl, "1,ak47,hkusp,knife,," )`, AK in hand; `DropPlayerItem( nullptr )`: USP in hand, counter + 1. |
| `no-force-own-switch` | a player-made switch (`SelectItem( "weapon_hkusp", How::Holster )` then let `TF_CompletePendingSwitch` run, or call `TF_CompletePendingSwitch` directly): counter unchanged. |
| `no-force-spawn` | respawn the player (the same path `knife-respawn` uses): counter unchanged, the loadout's weapon is in hand. |
| `scope-nesting` | two nested `CTfServerSwitchScope` objects: depth 2 then 1 then 0; a null player: no crash, no change. |

Each stage prints `TFLOADOUTTEST <single-player|multiplayer> <stage>: ok|FAIL <why>`. The stages fail before the fix (counter unchanged).

### 7.2 Existing tests that must change
None. The existing `knife-dropchain` stage keeps passing.

### 7.3 Evidence (test build, own worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_EXPECT_KIND=test`)
- **E0 (before the fix, on the base build):** SP, scratch profile `knife` + `m61` x1 (or `tf_test_give`), throw: server log `TFWANIM`/`TFMELEE draw ... seq=2`, no client `TFANIMSYNC`, no `TFVMANIM` start for the knife; repeat with `cl_lw 0`: the draw plays. This records the root cause.
- **After:** SP and MP (`+maxplayers 4`, `tf_mode classic`, a second client via `TF_INSTANCE`): throw the last M61 with (a) the knife, (b) the USP drawn before, (c) a never-drawn primary, (d) the shield as the next weapon; each: server `TFWANIM to-owner`, client `TFVMANIM` shows the draw sequence starting within 0.1 s of the retire, one start only; screenshots at about 0.15 s and 0.5 s after the throw (the draw in motion). The second client's view shows the same.
- Drop (G) of a primary during its own `draw` (index 2) -> the secondary's draw starts (SP and MP).
- A player-made switch (key 2 then 1): exactly one `TFVMANIM` start per switch, no `TFWANIM to-owner` line.
- `tf_test_loadout` stages of 7.1 green in SP and MP; all existing self-test suites green.
- Real-build smoke (SP and MP): throw the last grenade, no `Host_Error`, quiet `engine.log` clean.

## 8. Done when

The root cause is recorded (E0), the next weapon's draw plays after the last grenade and after the other server-made switches in SP and MP on host and client, player-made switches are unchanged, the new stages pass, both builds succeed, evidence in `evidence/`.
