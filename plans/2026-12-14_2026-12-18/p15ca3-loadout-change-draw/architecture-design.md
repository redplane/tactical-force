# P15ca.3: a loadout change during a draw shows the new weapon's draw: architecture design

- **Task:** P15ca.3 (`plans/2026-12-14_2026-12-18/p15ca3-loadout-change-draw/`). Feature: F15ca.3.
- **Depends on:** **P15ca.2** (`CTfServerSwitchScope`, `TF_AnimToOwner`, `s_weaponAnimsToOwner`, the `TFVMANIM` client log). The developer may investigate and write the stages in parallel, but the code change is rebased on the P15ca.2 fork branch (see `../p15ca-execution.md`).
- **Branches:** fork `tf/p15ca3-loadout-change-draw`, hl `features/p15ca3-loadout-change-draw`. Stack position 2nd (`tf-base-272`).
- **Status: READY.** No existing test changes.
- **Author:** architect agent, 2026-12-17. No production code.

## 1. Goal

When an allowed in-game loadout change puts a new weapon in hand, the owner sees that weapon's draw from the first frame, whatever the old weapon was doing, in SP and MP.

## 2. Root cause (read from the code, 2026-12-17)

The same as P15ca.2, section 2, through a different server path:

1. `tf_loadout_server::Apply` (`server/tf_loadout_server.cpp:621-665`, the `tf_loadout_apply` client command) calls `Equip( pl, "change" )` (447-511): `Strip` holsters and removes every weapon (`m_pActiveItem = nullptr`), `Give` gives the new items, and the first deployable one is deployed by `CBasePlayer::AddPlayerItem` -> `FShouldSwitchWeapon` (empty hand) -> `SwitchWeapon` (`server/player.cpp:4085-4088`, `5544`); if none was deployed, `Equip` selects one with `SelectItem( name, How::Instant )` (line 481). All of it is server-made: the client never predicts a loadout change.
2. The server's `SendWeaponAnim` does not send `SVC_WEAPONANIM` to a predicting owner (`weapon_context.cpp:479`).
3. The client's desync corrector (`weapon_predicting_context.cpp:139`) replays the server's animation only if its **index** differs from the one the client last played.
4. A change "while a weapon is playing its draw" is exactly the colliding case: right after a spawn the old gun plays `draw_initial` (index 3 in every gun model) and the new loadout's gun is a new entity whose first deploy is also `draw_initial` (3); a gun drawn before plays `draw` (2) and the knife's draw is 2 too. Equal index -> nothing is replayed -> the new model shows up frozen at the old animation's timing. A change made while idle (index 0) differs and works, which is why the bug only shows during a draw. Keeping the same primary class (same model, same index) fails even more surely.

**Proof to capture before the fix (E0, on the base build without P15ca.2):** spawn, open the loadout menu at once and apply a different loadout while `draw_initial` runs: server `TFWANIM draw ... role=draw_initial seq=3`, no client `TFANIMSYNC`; with `cl_lw 0` the draw plays.

## 3. Design

| # | Decision |
|---|---|
| D1 | `tf_loadout_server::Apply` opens `CTfServerSwitchScope scope( pl, "loadout-change" );` around `Equip( pl, "change" )` only (not around the spawn or round `Equip` calls: the spawn has its own client deploy, see P15ca.2 D4). With P15ca.2 in place, the `SwitchWeapon` inside `AddPlayerItem` already opens a scope for an alive player; the explicit scope makes the change independent of which call deploys (the `SelectItem( Instant )` branch of `Equip` and a future reorder). Nested scopes are counted (P15ca.2 D2). |
| D2 | `Strip` stays as it is (its `Holster()` plays nothing). The cooldown, the verdict, the "same" path and the notices are unchanged: a refused or unchanged loadout opens no scope and replays nothing. |
| D3 | Log: `Apply` already prints `TFLOADOUT change ... applied=1`; the scope's `TFWANIM to-owner` line (P15ca.2 D3) follows it. |

## 4. Contract

No new type. One scope object in `tf_loadout_server::Apply` (`server/tf_loadout_server.cpp`), `#include "tf_server_switch.h"`.

## 5. Database / API / Environment variables

None.

## 6. Files to create / change

Fork: `server/tf_loadout_server.cpp`, `server/tf_loadout_test.cpp` (stages 7.1), `TACTICAL_FORCE.md` (one line under the P15ca.2 paragraph: the loadout change is a server-made switch).
hl: gitlink, this folder, `evidence/`.

## 7. Tests

### 7.1 New (`server/tf_loadout_test.cpp`, SP and MP)
| Stage | Checks |
|---|---|
| `change-during-draw` | `Fresh( pl, "1,ak47,hkusp,knife,," )`; the AK just deployed (`pev->weaponanim` == its draw_initial seq, `m_flNextAttack > 0`); reset the apply cooldown (`m_flTfLastApply`) and the weapon-used flag as the existing change stages do; counter before; `Apply( pl, "1,m4a1,hkusp,knife,,", &v )`: `ApplyResult::Applied`, the M4A1 is in hand, `pev->weaponanim` == the M4A1's draw_initial seq, `s_weaponAnimsToOwner` >= before + 1, `m_iTfServerSwitch == 0` after. |
| `change-same-primary` | the same with the new loadout keeping `ak47` and changing the secondary: the (new) AK is in hand, its draw_initial sent to the owner (counter + 1). |
| `change-to-knife-only` | new loadout `"1,,,knife,,"`: the knife in hand, its melee draw sent (counter + 1). |
| `change-refused` / `change-same` | a refused verdict (use the existing refused stage set-up) and an identical wire: counter unchanged, the weapon in hand unchanged. |

### 7.2 Existing tests that must change
None.

### 7.3 Evidence (test build, own worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout` with two scratch profiles, `TF_EXPECT_KIND=test`)
- E0 (base build, before P15ca.2 / P15ca.3): the root-cause logs of section 2 and the `cl_lw 0` contrast.
- After, **SP** and **MP** (`+maxplayers 4`, a second client via `TF_INSTANCE`, a mode and position where the change is allowed): spawn, apply the other loadout during `draw_initial`; apply during `draw` (after a switch); apply while idle; apply keeping the same primary; each: `TFLOADOUT change ... applied=1`, `TFWANIM to-owner`, client `TFVMANIM` start of the new draw within 0.1 s, one start; screenshots at about 0.15 s and 0.5 s after the apply.
- A refused change (outside the allowed area or after firing): no `to-owner` line, the weapon in hand keeps animating.
- Stages of 7.1 green in SP and MP; existing suites green. Real-build smoke (SP and MP): change loadout in game, no `Host_Error`.

## 8. Done when

The new loadout's weapon plays its draw after a change made during any animation, in SP and MP on host and client; refused and unchanged loadouts replay nothing; stages pass; both builds succeed; evidence in `evidence/`.
