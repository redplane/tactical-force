# P11d — Drop (G), pick-up, one weapon per slot: implementation plan

- **Phase:** PLAN ONLY. No code, branches or commits until the human approves.
- **Inputs:** `description.txt` (reviewed, F11.4, criteria 1-11 plus the edge cases), `architecture-design.md` (ready; my section 12
  on `tf_weapon_staytime` is in), `../architecture.md`; the fork at `tf-base-12` (`git describe` = `tf-base-12`).
- **Existing tests touched:** none must change (section 4). **Database impact:** none. **New environment variables:** none.
  **New cvar:** `tf_weapon_staytime` (server).
- **description.txt gate:** nothing to raise.

## 0. Branch and PR plan

| Repo | Branch | Base | Result |
|---|---|---|---|
| `redplane/PrimeXT` (`game/primext`) | `tf/p11d-weapon-drop-and-slots` | tag `tf-base-12` | PR into `master` (merge commit), tag `tf-base-13`. |
| `redplane/tactical-force` (`hl`) | `features/p11d-weapon-drop-and-slots` | `main` | gitlink bump, README "Weapons" additions (G drop, slot rule, `tf_weapon_staytime`), this plan with results, text-only `evidence/`. |

Commits end with the Co-Authored-By line. No Valve, CS or add-on asset is committed (I check the staged names before each
commit). Engine untouched. I merge my own PRs once the checks pass.

## 1. Step 0 results (checked while planning, at `tf-base-12`)

1. **The HUD slot rule uses `iSlot`, not the item-list index, and the USP's position 0 does not matter.** The rule counts items
   by `CBaseWeaponContext::ItemInfoArray[ item->iWeaponID() ].iSlot`. The USP has `iSlot = 1` (key 2), `iPosition = 0` since
   P11c; the rule never reads `iPosition`. The server list index `iItemSlot()` is a different thing (the USP returns 2, like the
   Glock did; `m_rgpPlayerItems[]` uses it, `player.cpp:3608-3680`), so the rule must not use it. `ItemInfoArray` is filled by
   `UTIL_PrecacheOtherWeapon` on the server at world spawn, so it is valid when the rule runs.
2. **Design correction (section 3.5):** it says `GiveAmmo` "returns how much was taken". It returns the ammo **index** (and
   returns the index even when nothing fits, as P11c found). The box will compare `m_rgAmmo` before and after to learn how much
   was taken and keep the rest.
3. **Confirmed as the design describes:** `DropPlayerItem` (`player.cpp:4486`) returns early in SP and when `mp_weaponstay > 0`,
   drops half the reserve and uses `w_weaponbox.mdl`; `weaponbox` is precached only in deathmatch (`weapons.cpp:360`);
   `CWeaponBox::Touch` gives all ammo first and loses refused weapons; `DeadPlayerWeapons` MP returns
   `GR_PLR_DROP_GUN_ACTIVE` and the enum has no TF value; `Key_LookupBinding` exists in the client API (`cdll_int.h:220`, used in
   `client/input.cpp:149`); `kb_def.lst` / `kb_act.lst` exist under `game_dir/gfx/shell` with no `drop` entry; cvars are registered in
   `server/game.cpp:625`.
4. **A possible race to guard:** two players touching one box in the same frame. `Touch` will return at once when the box is flagged
   `FL_KILLME` or already emptied, and the box is flagged before the second touch can run (E in section 3).

## 2. Changes (fork paths relative to `game/primext/`)

### M1: pure data (builds and self-tests first)

| File | Change |
|---|---|
| `game_shared/weapons/tf_loadout.{h,cpp}` | Slot table (`Slot`, `SlotRule`; Primary 1 droppable death-order 0, Secondary 1 droppable order 1, Melee 1 not droppable, Grenade 4 not droppable, Equipment 1 droppable order 2), `GetSlotRule`, `CanCarry`, `CanDrop`, `ChooseDeathDrops`, `AssignReserveAmmo`, plus `ClampStayTime( float )` (negative or NaN to 0, above 3600 to 3600) from my section 12 note. |

### M2: server

| File | Change |
|---|---|
| `server/gamerules/gamerules.cpp` | `CanHavePlayerItem`: after the existing checks, count the player's items in the same HUD slot (via `ItemInfoArray[].iSlot`, over every `m_rgpPlayerItems` list, excluding the item itself); `CanCarry == DenySlotFull` returns FALSE. Covers map items, `give`, impulse 101 and the loadout. |
| `server/weapons.{h,cpp}` | `CBasePlayerItem::m_iszWorldModel` (in DATADESC) and `GetWorldModel()`; `CWeaponBox::SetModelOfContents()`, `HasAnyWeapon()`; `CWeaponBox::Touch` rewritten (on-ground, alive and not-`FL_KILLME` checks; `CanHavePlayerItem` for each packed weapon; if none can be taken return and leave the box intact; take what fits; give ammo only if a weapon was taken, measuring what was actually taken by `m_rgAmmo` before and after; keep the rest; remove the box only when it is empty). `weaponbox` precached in SP too. |
| `server/player.{h,cpp}` | `DropPlayerItem` rewritten (design 3.3: returns when dead, spectator, intermission, no item, or not droppable; cancels a reload; `GetNextBestWeapon`; throws forward; all reserve of the ammo type goes into the box; view model cleared if no weapon is left; the SP and `mp_weaponstay` early returns removed). New `TF_DropWeaponInBox( item, origin, velocity, packReserveAmmo )` shared by G and the death drop; it sets the `tf_weapon_staytime` think in MP only when the clamped value is above 0 (0 means no think at all). `PackDeadPlayerItems` rewritten for the TF path. |
| `server/gamerules/gamerules.h`, `multiplay_gamerules.cpp` | `GR_PLR_DROP_GUN_TF`; MP `DeadPlayerWeapons` returns it. Death drop: `ChooseDeathDrops`, `AssignReserveAmmo`, one box per weapon at origin plus or minus 12 units right with a small sideways velocity, `RemoveAllItems()` for the rest; unassigned ammo is lost (OQ-P11). SP unchanged (OQ-P10 default). |
| `server/game.cpp` | `tf_weapon_staytime` (`FCVAR_SERVER`, default 300), registered next to `tf_spread_log`, read only through `ClampStayTime`. |
| `server/client.cpp` | the existing `drop` command already calls `DropPlayerItem`; only checked, no change expected. |

### M3: client and content

| File | Change |
|---|---|
| `client/hud.cpp` | once per game start, after the cvars exist: if `Key_LookupBinding( "drop" )` is null or empty, `ClientCmd( "bind g drop" )` (OQ-P9). A player who bound `drop` to another key keeps it. |
| `game_dir/gfx/shell/kb_def.lst`, `kb_act.lst` | `"g" "drop"` and `"drop" "Drop weapon"`. |

### M4: dev-only dummy primary (`TF_DEV_TESTS` only)

| File | Change |
|---|---|
| `server/weapons/weapon_tf_devprimary.{h,cpp}` (+ a prediction case in `client/weapon_predicting_context.cpp`) | `weapon_tf_devprimary`, id 30, derived from the USP, `iSlot 0`, ammo `45acp`, same models; wrapped in `#ifdef TF_DEV_TESTS` so a release configure has no such class (checked in E1 with a normal configure). Used only by the two-weapon death test (E10). It has no accuracy profile (id 30 is not in the registry), so the P11c "null except 16" self-test case is unaffected. |

### M5: docs

`TACTICAL_FORCE.md` (slot rules, drop, `tf_weapon_staytime`); in `hl`: README Weapons additions and the plan results.

## 3. Test cases

### 3.1 `tf_weapons_selftest` (client, `TF_DEV_TESTS`), new cases
- `GetSlotRule`: 0 Primary max 1 droppable; 1 Secondary; 2 Melee not droppable; 3 Grenade max 4; 4 Equipment; -1, 5, 99 give nullptr.
- `CanCarry`: Primary with 0 allows, with 1 denies; Secondary the same; Grenade with 3 allows and with 4 denies; unknown slot
  with 10 allows.
- `CanDrop`: slots 0, 1, 4 true; 2, 3 false; unknown true.
- `ChooseDeathDrops`: {1} gives [0]; {0, 1} gives [0, 1]; {1, 0} gives [1, 0] (primary first); {2} and {} give none; {3, 1} gives [1];
  {0, 1, 4} gives [0, 1, 2]; `maxOut` 1 with {0, 1} gives [0].
- `AssignReserveAmmo`: {16} gives {true}; {-1, 16} gives {false, true}; {16, 16} gives {true, false}; {7, 16} gives {true, true};
  count 0 writes nothing.
- `ClampStayTime` (my section 12): -5, -0.0 and NaN give 0; 0 gives 0; 10 gives 10; 3600 gives 3600; 9999 gives 3600.

### 3.2 Smoke evidence (design 7.2 plus section 12; logs in `evidence/`, screenshots in `.tools\p11d\`; `developer 2`)
Test map: a de_crossfire copy as before; at most two game instances, each in its own install folder.

| ID | Run | Pass condition |
|---|---|---|
| E1 | release and `TF_DEV_TESTS` builds; all self-tests; a normal (non-dev) configure has no `weapon_tf_devprimary` | clean; PASS counts reported |
| E2 | fresh `config.cfg` and an existing one without a drop bind; `bind` listing; an existing `bind x drop` kept | `g` = `drop` in the first two; the existing bind kept |
| E3 | SP: fire 5 of 12, press G | the USP flies forward and lands as `w_hk-usp`; HUD shows no weapon, crosshair hidden, no error |
| E4 | walk over it | picked up with 7 in the clip and the full reserve (24) |
| E5 | `give weapon_hkusp` while holding one; drop one USP and walk a second onto it | the second is refused, the box stays, ammo untaken |
| E6 | `drop` while dead, as a spectator, at intermission, with no weapon | nothing happens, no error |
| E7 | SP save with a USP on the floor, load | still there; pick-up works |
| E8 | listen server + second client: B drops with `cl_lw 1`, A picks up; B dies holding a USP with `tf_weapon_staytime 10` | A sees and takes B's USP; the death box shows `w_hk-usp` with B's clip and all of B's `45acp`; the box vanishes at 10 s; no ghost shots in B's log |
| E9 | drop during a reload | reload cancelled, the box keeps the pre-reload rounds |
| E10 | MP death with the dev primary and the USP | two separate boxes side by side; the primary box holds all `45acp`, the USP box only its clip; a player with only a free secondary slot takes only the USP box; both slots free takes both |
| E11 | SP death | nothing dropped, death screen unchanged |
| E12 | pick up a USP box holding 80 `45acp` while carrying 50 | 50 taken (to 100); the box keeps the rest and stays |
| E13 (section 12) | `tf_weapon_staytime -1` and `0`, drop a weapon in MP | still on the floor after 60 s, no error, no crash |
| E14 (edge case) | two players on the same box in one frame (both positioned on it) | exactly one gets it, no duplicate; if it cannot be staged on two clients I report it as not verified and rely on the `FL_KILLME` guard |

Anything not verifiable here (no HL maps; no second-client aiming) goes in `evidence/NOT-VERIFIED.txt`.

## 4. Existing tests that must change

None. `tf_weapons_selftest` and `tf_accuracy_selftest` keep every existing expected value. In particular the P11c case
"`GetProfile` null except 16" is untouched because the dev primary (id 30) is not added to the accuracy registry, and
`DefaultLoadout` still returns one item. The dev primary class is not on the P11a filter list.

## 5. Risks and open points
- R1-R5 of the design stand. R2 (G binding overwritten if the player never bound `drop`) is accepted by OQ-P9.
- A box keeps weapons the player cannot take, so it can be touched repeatedly; the check is cheap and correct.
- `GiveAmmo` returns the index, so box-ammo accounting uses before and after counts (section 1.2).
- The `m_iszWorldModel` member is new and in DATADESC: old save games from before P11d would lack it; no public release,
  accepted like the earlier tasks.
- Dev logs for the checks (for example `TFDROP ...` lines at `developer 2`) will be added the same way P11c added `TFSHOT` lines.

## 6. Approval needed
Nothing beyond the plan itself; the one design correction (section 1.2) is a clarification, not a behaviour change.

## 7. Result (phase 2, 2026-11-28)

- Fork PR redplane/PrimeXT#13 merged, tag `tf-base-13`. This hl PR bumps the gitlink and adds the README text and evidence.
- Self-tests (dev build): `tf_weapons_selftest` 75/0 (44 before), `tf_accuracy_selftest` 86/0, `tf_crosshair_selftest` 72/0,
  `tf_minimap_selftest` 48/0. Release and dev builds clean; the release DLLs contain no dev primary or `tf_test_*` strings.
- **Bug fix added during the task (human report): the ammo HUD stayed after a drop.** Root cause: `CBasePlayer::RemovePlayerItem`
  sets `m_pActiveItem` to NULL when the active weapon is dropped, but the server sends the client no update. `CurWeapon 0 0 0` is
  sent only by `RemoveAllItems` and the death path, and `CBasePlayerWeapon::UpdateClientData` sends data only for an active item.
  The client (`CHudAmmo::MsgFunc_CurWeapon`) clears its weapon and the crosshair weapon only on `iId < 1`, so it kept the last
  weapon's ammo counter and crosshair. On main (P11c) it was visible only with the console `drop` in multiplayer with
  `mp_weaponstay 0`; the single-player `drop` returned early, and the P11d change makes it reachable in SP. Fix: `DropPlayerItem`
  sends `CurWeapon 0 0 0` when no active item is left. Smoke case E15 (SP screenshots): after the drop the ammo counter and
  crosshair are hidden; after the pick-up `7 | 24` and the crosshair are back. Switching to another weapon needs no extra
  code: the normal active-item update shows its ammo (`GetNextBestWeapon` switches first).
- Deviations from the plan: (1) the G bind runs on the first `CHud::Redraw`, not in `CHud::Init` (a command queued during the
  level load does not survive); (2) dev-only server commands `tf_test_tp`, `tf_test_give`, `tf_test_ammo`, `tf_test_kill`,
  `tf_test_drop` were added to script two-player tests; (3) `TFDROP` developer 2 log lines; (4) `CWeaponBox::Touch` plays the
  pick-up sound only when something was taken; (5) E12 used 100 reserve in the box and 48 carried (52 taken, 48 stay) instead
  of 80 and 50; (6) the `GiveAmmo` before/after clarification was applied.
- E14 and parts of E6, E8, E10 are not fully verified (see `evidence/NOT-VERIFIED.txt`).
