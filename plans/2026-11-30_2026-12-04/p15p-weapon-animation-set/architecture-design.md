# P15p — Weapon animation set and right-handed view models, HK USP first: architecture design

- **Task:** P15p (`plans/2026-11-30_2026-12-04/p15p-weapon-animation-set/`). Feature IDs **F15.14** (first person: no mirror, the 11-animation set,
  draw_initial, holster before a switch, timings from the model, the USP model import) and **F15.15** (the p_ model empty pose in hand, on the back
  and on the ground).
- **Depends on:** P14i (last-shot animation), P15k (empty weapon stays in hand), P12i (animation lengths read from the model; reload gate), P14z
  (shared next-weapon choice), all merged. Touches P11g (mirror, replaced), P13e/P13m (back weapon), P13p (ground weapon), P13q (anti-wallhack: no code
  change, see D19), P14p (slot keys), P15o (bots call `SelectItem`).
- **Branches (two phases, one PR pair each):** phase A = F15.14: fork `redplane/PrimeXT` `tf/p15p-a-weapon-animation-set` from the latest `tf-base-N`
  (tf-base-132 today), PR into the fork's `master`, tag `tf-base-N+1`; hl `features/p15p-a-weapon-animation-set` bumps the gitlink and carries the import
  script, `CLAUDE.md`, the agent wiring blocks, `README.md` and the evidence. Phase B = F15.15: fork `tf/p15p-b-weapon-model-pose` from phase A's tag,
  tag `tf-base-N+2`; hl `features/p15p-b-weapon-model-pose` (gitlink, `weapon_hkusp.json` if the ground row is re-tuned, evidence). No engine change.
- **Status: APPROVED, unblocked** (human, 2026-12-04, verbatim: "defaults"). Q-P1 to Q-P5 answered with the proposed defaults (section 0, Answers).
- **Author:** architect agent, 2026-12-04. No production code. Code read at fork tag `tf-base-132`; the new models read (headers only) from
  `D:\big-projects\tactical-force\skins\build_hk-usp\` (read-only; nothing written there).

## 0. Questions for the human

| # | Question | Proposed default |
|---|---|---|
| **Q-P1** | **Existing tests that must change** (6.2, eight blocks): the mirror self-test, the USP sequence-order guard, the USP rows of the P14i last-shot tests and the P12i USP shoot-length rows all pin the old USP model's sequence numbers or the mirror. | Change them as listed in 6.2 (each replaced by a named-animation check of the same intent, the Colt, Glock and other rows untouched). **Needs your yes.** |
| **Q-P2** | **Which selections holster first?** The goal says "a `give` that replaces the weapon in hand: no holster". The `give` command (any slot), the bots' round loadout, the round reset and the test commands also call `SelectItem`. | **Only a player's own switch (slot keys, Q / `lastinv`, a typed `weapon_x` command) and a bot's own weapon choice play the holster.** Every system selection (`give`, spawn and round loadout, round reset, the auto-select after a drop, the P15e C4 removal, test commands) is instant. |
| **Q-P3** | **Q (`lastinv`) is not predicted by the client today** (only slot keys are: they set `usercmd.weaponselect`). With a holster, the owner sees the holster start one round trip late after Q (the existing `TFANIMSYNC` animation corrector plays it), as Q's draw already is today. | **Accept for now** (a delay, not a restart or a snap); predicting Q is a small follow-up (the HUD would remember the last weapon id and set `g_weaponselect`). Slot keys are fully predicted. |
| **Q-P4** | **A rule for the agents.** The goal says the project rules follow "v_ models are right-handed, drawn as is". `CLAUDE.md` has no handedness line today (the rule was only in `TACTICAL_FORCE.md`), and the three agent wiring blocks have no asset bullet. | Add one bullet to `CLAUDE.md` Conventions and the same bullet to the three wiring blocks (kept identical): **"Weapon models: v_ models are right-handed and drawn as is (P15p; no mirror). A weapon moved to a new model uses the 11-animation set by name (idle, idle_empty, draw, draw_initial, draw_empty, shoot, shoot_empty, reload, reload_empty, holster, holster_empty); its p_ model has idle and idle_empty; it adds one `call :skin <code>` line to `scripts\import-dev-assets.bat`."** |
| **Q-P5** | **USP timings change with the model** (Q7, answered "From the animation"): first draw 1.033 s (`draw_initial`), later draws 0.567 s (was 0.75 s), reload with a round 1.875 s and from empty 2.667 s (were both 2.7 s), holster 0.433 s, shot animation 0.367 s (unchanged). | **Accept** (this is what "from the animation" gives). Listed so the change is seen; no action unless you want a different value. |

**Answers (human, 2026-12-04, verbatim: "defaults"):**

- **Q-P1:** yes: change the eight self-test blocks exactly as listed in 6.2.
- **Q-P2:** default: only a player's own switch (slot keys, Q / `lastinv`, a typed `weapon_x` command) and a bot's own weapon choice holster; every system selection (`give`, spawn and round loadout, round reset, the auto-select after a drop, the P15e C4 removal, test commands) is instant.
- **Q-P3:** accept: Q (`lastinv`) is not predicted; predicting it is a follow-up.
- **Q-P4:** add the bullet to `CLAUDE.md` Conventions and to the three agent wiring blocks (kept identical).
- **Q-P5:** accept the USP timings from the model (first draw 1.033 s, draw 0.567 s, reload 1.875 s / 2.667 s from empty, holster 0.433 s).

## 1. Goal

One shared animation rule in the weapon base class (animations found by name, `_empty` variants, a drawn-before flag, a holster before a player's
switch, every wait read from the model), the HK USP moved onto it with its new right-handed v_ and p_ models, no view model mirrored any more, and the
USP's p_ model showing its empty pose in a hand, on a back and on the ground, identical in single-player and multiplayer, on the predicting client and
the server.

## 2. Findings

- **Mirror (P11g):** one constant `tf_viewmodel::kMirrored = true` (`client/render/tf_viewmodel_hand.h`) drives the three renderer branches
  (`client/render/gl_studio_draw.cpp:508` right-vector flip, `:3082` and `:3118` front-face flip) and `static_assert( kMirrored )` in
  `client/tf_weapons_selftest.cpp:428` (`TestViewModelHand`). Shells do not depend on it: every fire event places the shell at a fixed offset to the
  true right (`-cameraMatrix.GetRight()`, e.g. `client/events/hkusp_fire_event.cpp:35`). The first-person flash is at the drawn barrel tip
  (`StudioViewModelTip`, P13t) and the tracer at attachment 0 (P11e); both follow the bones, so they follow an unmirrored model by themselves.
- **New USP v_ model** (`build_hk-usp/v_hk-usp.mdl`, measured from the file): 11 sequences in the requested order: idle 0 (1 frame, loop), idle_empty 1,
  draw 2 (0.5667 s), draw_initial 3 (1.0333 s), draw_empty 4 (0.5667 s), shoot 5 (0.3667 s), shoot_empty 6 (0.3667 s), reload 7 (1.8750 s at 24 fps),
  reload_empty 8 (2.6667 s), holster 9 (0.4333 s), holster_empty 10 (0.4333 s). Attachment 0 `v_weapon.flash`, 1 `v_weapon.shelleject`. Its sound
  events use the five `weapons/CustomOffensive/usp_compact/*.wav` files the old addon already installs and `CHKUSP::Precache` already precaches.
  **New p_ model:** idle 0, idle_empty 1 (1 frame each), the old p_ skeleton plus `slide` and `silencer_mount` bones (the bone merge onto the player's
  hand matches by name as before). The **installed old** v_ model has idle, shoot1-3, shoot_empty, reload, draw, inspect.
- **Sequence lookup by name exists:** `tf_shoot_anim::FindSequenceByLabel` (case-insensitive, P14i) and `tf_shoot_anim::SequenceLength` (P12i). The
  layers read the **current** view model's header (`IWeaponLayer::GetViewModelSequenceLength`: server `pev->viewmodel`, client
  `PlayerState::viewmodel`), so both sides see the same file.
- **Switching today is instant everywhere:** server `CBasePlayer::SelectItem` / `SelectLastItem` (`server/player.cpp:3297`, `:3347`) call `Holster`
  then `Deploy` in the same frame; prediction `CWeaponPredictingContext::HandleWeaponSwitch` (`client/weapon_predicting_context.cpp:313`) does the same
  when `usercmd.weaponselect` is set (slot keys only: `client/ammo.cpp:413`; Q is a server command only). Both use `tf_weapon_select::AllowSwitch`.
  Bots call `SelectItem` directly (`server/bot/tf_bot_brain.cpp:254`, `:489`, `tf_bot_ammo.cpp:211`, `tf_bot_mission_run.cpp:68`, loadout
  `tf_bot_loadout_run.cpp:73`); `give` calls it after `GiveNamedItem` (`player.cpp:4985`); test commands in `server/game.cpp`.
- **The player next-attack timer already blocks the weapon:** `ItemPostFrame` is skipped while `m_flNextAttack > 0` on the server
  (`player.cpp:4024`) and `nextAttack > 0` in prediction, so fire, reload and zoom are refused during any wait that sets it; it is networked
  (`clientdata_t.m_flNextAttack`, x1000). After a save load it is reset to 0 (`player.cpp:3244`).
- **The p_ model in a hand always shows sequence 0:** `StudioMergeBones` forces `sequence = 0` for the weapon model ("FIXME: how to specify custom
  sequence for p_model?", `gl_studio_draw.cpp:1454`). The back weapon is a client entity whose `curstate.sequence = 0` (`client/tf_back_weapon_draw.cpp:491`).
  A weapon on the ground is its own entity (weaponbox `SetModelOfContents` `server/weapons.cpp:1348`, a spawned weapon's `Spawn`, the armoury
  `server/entities/armoury_entity.cpp:71`) drawn with its own networked `entity_state_t.sequence` (16 bits).
- **Network room:** `weapon_data_t.m_iWeaponState` is 6 bits (mode, switch latch, burst left; `tf_trigger::PackNetState`); `clientdata_t.vuser3.x/y`
  are in the delta (16 bits) and unused (`vuser3.z` and `vuser4` carry ammo types and counts); `entity_state_player_t` does not send `iuser4`
  (`playerclass` 5 bits = back weapon id, `weaponanim` 12 bits = back p_ model index). A player's `iuser4` is not free: `HUD_TxferLocalOverrides` (`client/entity.cpp:121`) copies `clientdata.iuser4` over the local player's every frame (found by the developer, 2026-12-04; see D22).
- **Fresh weapon instance vs. a moved one** (matters for the drawn-before flag, D5): a **new** `CBasePlayerWeapon` (its context constructed with the flag
  false) is created by spawn and round loadout and `give` (`GiveNamedItem` / `TF_GiveNewItem`), the armoury (`CArmoury::ArmouryTouch` ->
  `TF_GiveNewItem`), a map-placed `weapon_*` entity and an NPC's death drop. An **existing** instance is moved by a drop: the player's weapon entity is
  packed into a weaponbox and the same entity goes to whoever picks the box up (`CBasePlayer::AddPlayerItem` -> `CBasePlayerWeapon::AddToPlayer`), so its
  context and flag travel with it. A duplicate pick-up only extracts ammo (`AddDuplicate`); the box's weapon is not added.
- **Weapon context fields are saved** through `DEFINE_BASEPLAYERWEAPON_FIELD` (`weapons.cpp:446`).
- **P14i registry column:** `WeaponEntry::lastShotAnim` = USP 4 (`HKUSP_SHOOT_EMPTY` of the old model); `TestLastShotInstalledModels` compares it with
  the installed model (the new model's shoot_empty is 6).

## 3. Design

### 3.1 Phase A (F15.14)

| # | Decision |
|---|---|
| D1 | **No mirror.** `tf_viewmodel::kMirrored = false` (the constant and its three renderer branches stay, dead, so the rule is one place; the header comment says "P15p: v_ models are right-handed and drawn as is"). The self-test pins `static_assert( !tf_viewmodel::kMirrored )`. Shell offsets, `EyeFallbackMuzzle` and every other weapon's event code are untouched (Q11 trade-off). |
| D2 | **Pure animation-set header** `game_shared/weapons/tf_weapon_anim.h` (+ `.cpp` for the tables): `enum class Role { Idle, IdleEmpty, Draw, DrawInitial, DrawEmpty, Shoot, ShootEmpty, Reload, ReloadEmpty, Holster, HolsterEmpty, Count }`; `RoleLabel( Role )` = the exact names; **aliases** for the base roles so an older model still resolves (`Shoot`: "shoot", "shoot1"; `ShootEmpty` also tries `tf_shoot_anim::FindLastShotSequence`'s names); **fallback** `Fallback( Role )`: IdleEmpty->Idle, DrawInitial->Draw, DrawEmpty->Draw, ShootEmpty->Shoot, ReloadEmpty->Reload, HolsterEmpty->Holster, base roles -> none (Q1). `struct AnimSet { int16_t seq[Count]; }` (-1 = missing); `AnimSet Resolve( const studiohdr_t * )` (null header -> all -1); `int Pick( const AnimSet &, Role )` (the role, else its fallback, else -1); `uint32_t MissingMask( const AnimSet & )`; role choosers `DrawRole( bool empty, bool drawnBefore )` (empty -> DrawEmpty, also at the first draw; else !drawnBefore -> DrawInitial; else Draw), `ShootRole( bool lastRound )`, `ReloadRole( bool startsEmpty )`, `HolsterRole( bool empty )`, and `IdleAction IdleFor( bool empty, const AnimSet & )` = `Play(Idle)` / `Play(IdleEmpty)` / `Hold` (**Hold** only when empty, the set has no idle_empty and has a shoot_empty: the P14i held pose; empty with neither -> idle by the Q1 fallback). Sentinel `constexpr int kFromSet = -2` for the `DefaultDeploy` / `DefaultReload` animation argument. A table, not `if` chains: a later role is one enum value and one row. |
| D3 | **Which weapons use it:** a trailing `bool namedAnims` in `tf_weapon_registry::WeaponEntry`, filled from `<W>_NAMED_ANIMS` in the weapon header (USP `true`; every other row omits it: `false`). `CBaseWeaponContext::UsesNamedAnims()` reads the row. The USP's `HKUSP_LAST_SHOT_ANIM` becomes `-1` (the named set owns its last shot; P14i's index rule stays for the Colt and the Glock). |
| D4 | **The set is resolved from the current view model**, on both sides, through a new `IWeaponLayer::GetViewModelHeader()` (server: the code of today's `GetViewModelSequenceLength` returning the header; client: `TF_ClientStudioHeader( PlayerState::viewmodel )`); `GetViewModelSequenceLength` is rewritten on top of it. The context caches the set keyed by `GetPlayerViewmodel()` (`m_animSetKey`; not saved, not networked) and re-resolves when the key changes. A migrated weapon's animations are only played while its own view model is current (deploy sets it first; shoot, reload, idle and holster run while it is in hand). |
| D5 | **Drawn-before flag (the human's request):** `int m_fDrawnBefore` in `CBaseWeaponContext`, 0 on construction; **never cleared** after that (**human change 2026-12-04**, replaces Q8's "cleared whenever a player gets it", verbatim: "As I inspect, the state of draw must be preserved in the dropped weapon, that means if the weapon already played draw initial and it is dropped, when it is picked up again, do not play draw initial"): a fresh instance (spawn and round loadout, `give`, armoury, a map weapon, an NPC drop; section 2) starts false and plays `draw_initial` at its first draw; a dropped weapon keeps its flag through drop -> weaponbox -> pick-up by any player (the same player or another), so a weapon that already played `draw_initial` plays `draw` / `draw_empty`. `CBasePlayerWeapon::AddToPlayer` does not touch it; **set** by `DefaultDeploy` after it chose the draw role. Saved (`DEFINE_BASEPLAYERWEAPON_FIELD`); networked as **bit 6 of `weapon_data_t.m_iWeaponState`** (delta 6 -> 7 bits) through `tf_weapon_anim::PackDrawn( raw, drawn )` / `DrawnOf( raw )` OR-ed on top of `tf_trigger::PackNetState` (which is unchanged and keeps its 6-bit output). Kept for every weapon (it costs nothing); only named weapons read it. |
| D6 | **"Empty"** (Q5): `CBaseWeaponContext::IsAnimEmpty()` = the weapon has a magazine (`ItemInfoArray[ m_iId ].iMaxClip != WEAPON_NOCLIP`) and `m_iClip <= 0`. The USP's chambered round is inside `m_iClip` (P11f), so "magazine 0 and no round chambered" is `m_iClip == 0`. Reserve ammo is ignored. |
| D7 | **Draw** (`DefaultDeploy`): `iAnim == kFromSet` -> after `SetPlayerViewmodel`, role = `DrawRole( IsAnimEmpty(), m_fDrawnBefore )`, seq = `Pick`, length = the model length of seq, else `FallbackAnimLength( Draw )` (USP: `HKUSP_DEPLOY_DELAY` 0.75); player next attack = length (Q7: the wait before the drawn weapon can fire), idle due at the same time; then `m_fDrawnBefore = 1`. A non-named weapon passes its index as today (unchanged). The USP's `Deploy` no longer overrides the next attack with 0.75 s. |
| D8 | **Shoot:** `SendNamedShootAnim( bool lastRound )` = role `ShootRole`, seq = `Pick`, length = model or `FallbackAnimLength( Shoot )` (USP `HKUSP_SHOOT_ANIM_TIME` 0.3667), then exactly what `SendShootAnim` does (reload block `m_flShootAnimEnd`, `TFANIM shoot` log, queue move). One shoot animation, no random pick (Q3). The fire event's `iparam1` carries the same seq. A named weapon's idle is due at the end of the shot animation (so `idle_empty` follows `shoot_empty` at once, Q6; after a normal shot the USP's shoot ends in the idle pose). |
| D9 | **Reload** (Q5, Q7): `DefaultReload( clip, kFromSet, fallback )` -> role `ReloadRole( m_iClip == 0 )` at the start, `fDelay` = the model length of that sequence, else `fallback` (USP `HKUSP_RELOAD_TIME` 2.7). Everything after it uses `fDelay` as today (completion time, P13g third-person reload pose scaled to it, idle due). The chamber arithmetic (P11f) is unchanged. |
| D10 | **Idle:** `CBaseWeaponContext::NamedWeaponIdle()` runs `IdleFor` when the idle is due: `Play` sends the sequence (then +60 s), `Hold` sends nothing. `HoldsLastShotPose()` returns false for a named weapon (D2's `Hold` replaces it); for every other weapon it is unchanged. P15k (empty weapon stays in hand, reload by hand) is untouched: the USP's empty state is now `idle_empty` instead of a held frame. |
| D11 | **Holster length:** `float HolsterLength()` = 0 for a non-named weapon (instant switch, as today, Q9a), else the model length of `Pick( HolsterRole( IsAnimEmpty()))`, 0 when the model has no holster (Q1: instant). `bool StartHolster()`: if `HolsterLength() <= 0` returns false; else sends the holster sequence, ends a burst, cancels a queued reload and a running reload (`m_fInReload = 0`, `EndReloadPose( "holster" )`, Q9e "as today"), and logs `TFWANIM holster`; the view model and `pev->weaponmodel` stay until the switch completes. |
| D12 | **Pure switch state machine** `game_shared/weapons/tf_weapon_switch.h`: `enum class How { Holster, Instant }`; `enum class Request { Ignore, SwitchNow, StartHolster, Retarget, CancelHolster }`; `Request OnRequest( const RequestIn & )` with `RequestIn { bool hasActive; bool activeCanHolster; int activeId; int requestedId; int pendingId; float holsterLen; How how; }`. Rules in order: `how == Instant` -> SwitchNow (and any pending is dropped); `pendingId != 0`: requested == active -> CancelHolster (Q9d, plays `draw`), requested == pending -> Ignore, else Retarget (last request wins); no pending: `!AllowSwitch( hasActive, activeCanHolster, requested == active )` -> Ignore; `holsterLen > 0` -> StartHolster; else SwitchNow. `bool CompleteDue( int pendingId, float playerNextAttack )` = pending && next attack <= 0. `RequestName`. `tf_weapon_select::AllowSwitch` is reused unchanged. |
| D13 | **Server:** `CBasePlayer::SelectItem( const char *, tf_weapon_switch::How how = How::Holster )` and `SelectLastItem()` (Holster) go through `OnRequest`. New members `CBasePlayerItem *m_pTfPendingItem` (saved `FIELD_CLASSPTR`) and helpers `TF_StartPendingSwitch( item, len )` (sets `m_flNextAttack = len`), `TF_CompletePendingSwitch()` (the target must still be carried, else the switch is cancelled and the weapon in hand redeploys: `draw`; then `Holster()` of the old weapon, `m_pLastItem` = old, `Deploy()` + `UpdateItemInfo()` of the target, exactly today's instant path), `TF_CancelPendingSwitch( const char *why )`, `int TF_PendingSwitchId()`. `CBasePlayer::ItemPostFrame` calls `TF_CompletePendingSwitch()` first (after `ImpulseCommands`, before `TriggerSwitchFrame` and the next-attack gate) when `CompleteDue`. **Cancelled without a holster** (Q9b, D15) by `Killed`, `RemoveAllItems`, `Spawn`, `DropPlayerItem` / `TF_DropItem`, `SwitchWeapon` (the drop auto-select, P14z, and the pick-up into an empty hand), `RemovePlayerItem` of the active or pending item, `HideWeapons( TRUE )`, and any `How::Instant` select. Q-P2 callers pass `How::Instant`: `give` (`player.cpp:4985`), `tf_bot_loadout_run.cpp:73`, every `server/game.cpp` test command; bots' own choices (`tf_bot_brain`, `tf_bot_ammo`, `tf_bot_mission_run`) and `ClientCommand` (`weapon_x`, `lastinv`) keep the default Holster. Nothing is put in either rules class: `CHalfLifeRules` and `CHalfLifeMultiplay` run the same `CBasePlayer` code (SP/MP parity by construction). |
| D14 | **Prediction:** `PlayerState` gains `int32_t pendingSwitch`, read from `from->client.vuser3.x` and written to `to->client.vuser3.x` (server: `UpdateClientData` writes `cd->vuser3.x = TF_PendingSwitchId()`; no delta change, the field is already sent). In `PostThink`, first in the alive block: if `CompleteDue` -> the same completion as the server (old `Holster()`, target `Deploy()`, `to->client.m_iId = target`, pending 0; target not in `from->weapondata` -> cancel and redeploy). `HandleWeaponSwitch` uses `OnRequest` (StartHolster -> `StartHolster()` + `nextAttack = len` + pending; Retarget; CancelHolster -> `Deploy()` of the weapon in hand; SwitchNow -> today's code). `ReadWeaponSpecificData` / `WriteWeaponSpecificData` carry `m_fDrawnBefore` (D5). Server and client run the same pure functions on the same networked inputs, so the owner's predicted animation and the server agree. |
| D15 | **What never holsters** (Q9b/c): drop (G), death, round reset, `give`, loadout, the auto-select after a drop, a pick-up into an empty hand (`SwitchWeapon`), the P15e C4 removal, nothing in hand (OnRequest: `!hasActive` -> SwitchNow). NPCs never run a weapon context switch (they have no `CBasePlayer`): no holster, no wait (Q13). |
| D16 | **HUD slot keys during a holster:** `WeaponsResource::SelectSlot` (`client/ammo.cpp`) passes `activeId = pending ? pending : active` to `tf_weapon_select::DecideSlotPress`, so pressing the USP's slot during a holster selects the USP (the server and prediction then cancel the switch, Q9d) and pressing the target's slot again cycles or is ignored. The pending id comes from `TF_PendingWeaponSwitch()` (`client/weapon_predicting_context.cpp`: the predicted value while fresh with `cl_lw 1`, else the last `clientdata.vuser3.x` noted in `HUD_TxferLocalOverrides`). `DecideSlotPress` itself is unchanged. |
| D17 | **The HK USP** (`game_shared/weapons/hk_usp.h/.cpp`): the `hkusp_e` index enum, `HKUSP_LAST_SHOT_ANIM` index and `FallbackShootAnimLength` go; `HKUSP_NAMED_ANIMS true`; `Deploy` = `DefaultDeploy( v, HKUSP_P_MODEL, kFromSet, HKUSP_HOLD_EXT )`; `PrimaryAttack` uses `SendNamedShootAnim( m_iClip == 0 )`; `Reload` = `DefaultReload( HKUSP_MAX_CLIP, kFromSet, HKUSP_RELOAD_TIME )`; `WeaponIdle` = `ResetEmptySound(); NamedWeaponIdle();`; `FallbackAnimLength( Role )` returns `HKUSP_DEPLOY_DELAY` (draw roles), `HKUSP_SHOOT_ANIM_TIME` (shoot roles), `HKUSP_RELOAD_TIME` (reload roles), 0 (holster roles: instant when the model cannot be read). Shell offset constants move to the header (`HKUSP_SHELL_UP/FORWARD/RIGHT`, today -12 / 20 / 4) and are re-tuned by eye on screenshots with the new model (Q12); the first-person flash (barrel tip) and the tracer (attachment 0) are checked, not re-coded. Fire rate, damage, accuracy, chamber, sounds unchanged. |
| D18 | **Model import** (Q14, `scripts\import-dev-assets.bat`, hl repo): new setting `TF_SKINS_DIR` (default `D:\big-projects\tactical-force\skins`) and a routine `:skin <code>` that copies exactly `%TF_SKINS_DIR%\build_<code>\v_<code>.mdl` and `p_<code>.mdl` to `models\weapons\<code>\` in the install, **without a hash pin** (the human updates these files; a re-run picks up the new one), printing `skin <code>: v_ copied (sha256 <first 16>)`. It runs **after** the pinned USP addon rows, so it replaces the old USP models. A missing folder or file prints `SKIP skin <code>: <file> not found, the old model stays` and does not change the exit code (the game falls back by name, D2). Only these two names are ever read: never `.bak`, `raw\`, `output\`. A later weapon is one `call :skin <code>` line. The script only writes under `dist\<arch>\tactical-force\` of the checkout it runs in (agents: their worktree). |
| D19 | **Logs** (both builds, developer 2): `TFWANIM <draw\|shoot\|reload\|idle\|holster> w=<code> role=<label> seq=<n> len=<s> src=<model\|fallback> side=<client\|server> [p=<n>]`; `TFWANIM set w=<code> missing=<labels\|none>` once per resolve; `TFSWITCH <holster-start\|retarget\|cancel\|complete\|instant> from=<code> to=<code> len=<s> why=<...> side=... p=`. Phase B adds `TFWPOSE p=<n> hand=<0\|1> back=<0\|1>` on change and `seq=` in the existing `TFGROUND box` line. |
| D20 | **Documentation:** `TACTICAL_FORCE.md`: replace "View model always mirrored (P11g)" by "View models drawn as authored (P15p, replaces P11g)" and the P11e line "Asset convention (P11g)"; new section "Weapon animation set (P15p)" (roles, fallbacks, aliases, drawn-before flag, empty rule, timings from the model, holster switch, network fields, "migrating a weapon" checklist); edit P11c (USP animations and timings), P11f ("reload time 2.7 s for every reload" -> USP from the model), P12i A6 (USP fallback constants), P13g (USP reload pose length), P13t (no mirror), P14i (named weapons: idle_empty instead of a held frame). hl: `CLAUDE.md` + three wiring blocks (Q-P4), `README.md` (USP paragraph, asset convention line, `TF_SKINS_DIR`), import script header comment (files and exit codes). |

### 3.2 Phase B (F15.15)

| # | Decision |
|---|---|
| D21 | **Pure pose header** `game_shared/weapons/tf_weapon_pose.h`: `int PoseSequence( const studiohdr_t *, bool empty )` = empty ? ( "idle_empty" by name, else 0 ) : ( "idle" by name, else 0 ); a model without `idle_empty` therefore always shows sequence 0 (Q13 of the addition, AC13). Carried in the player's `playerclass` (D22): `kBackIdMask = 31` (bits 0-4, the P13e back weapon id, unchanged), `kHandEmpty = 1 << 5`, `kBackEmpty = 1 << 6` (bit 7 reserved for back slot 1); `int PackPlayerClass( int backId, bool hand, bool back )`, `int BackIdOf( int playerclass )` (`& 31`), `bool HandEmpty( int )`, `bool BackEmpty( int )`. |
| D22 | **In a hand** (third person, other players, bots). **Human-approved change 2026-12-04** (found by the developer): `entity_state_t.iuser4` cannot carry the bits, because `HUD_TxferLocalOverrides` (`client/entity.cpp:121`) overwrites the local player's `iuser4` with `clientdata.iuser4` every frame, so the local player in third person would never see his own pose. **Carrier: the player delta's `playerclass`, widened from 5 to 8 bits** in `game_dir/delta.lst` (`entity_state_player_t`): bits 0-4 stay the back weapon id, bit 5 = hand empty, bit 6 = back empty. `AddToFullPack`'s player branch writes `state->playerclass = tf_weapon_pose::PackPlayerClass( iBackId, hand, back )` from `CBasePlayer::TF_WeaponPoseBits()` (hand = the active weapon's `IsAnimEmpty()`, back = the back weapon's); the raw reader `client/tf_back_weapon_draw.cpp:445` masks with 31 (`BackIdOf`), so the back weapon id is unchanged for every reader. Non-players keep their own `playerclass` (breakable glass) untouched. The renderer's `StudioMergeBones` uses `sequence = TF_HandWeaponSequence( entity, weaponHeader )` instead of 0 when `RI->currententity->player`; NPCs (not players) keep 0 (AC17). The pose changes on the frame the clip changes (last shot, completed reload). |
| D23 | **On a back** (AC13): `TF_BackWeapon_CreateEntities` sets the back entity's `curstate.sequence = PoseSequence( p_ header, BackEmpty( player bits ))` instead of 0. No USP case (a pistol), proven by the self-test with a synthetic header. |
| D24 | **On the ground:** server helper `CBasePlayerItem::TF_SetGroundPose()` sets `pev->sequence = PoseSequence( server header of the world model, weapon IsAnimEmpty())` (header from `MODEL_INDEX` + `MODEL_HANDLE`, the same path as D4's server layer, shared as `TF_ServerStudioHeader( const char *model )`). Called by the weaponbox `SetModelOfContents` (for the shown weapon), `CBasePlayerItem::FallInit` (a spawned weapon) and the armoury `Spawn`. `pev->frame = 0`, `framerate = 0`. A weapon's clip cannot change on the ground, so the pose is set once; a pick-up and a new drop set it again from the weapon's real clip (AC12). |
| D25 | **Every client, anti-wallhack** (AC14): both values are ordinary entity state (`playerclass` of a player, `sequence` of an item); an entity hidden by P13q and shown again is sent from its baseline delta with the current values, so no P13q code changes. Evidence covers it (6.4 case P). |
| D26 | **Not affected:** NPC weapons (sequence 0), the v_ model path, the C4, the dev primary, the FGD, back-weapon rows, saves (the pose is derived; `pev->sequence` of an item is saved by the engine). |

## 4. Database / API / environment

- Database changes: none. API changes: none (no HTTP). Network format: D5 (`weapon_data_t.m_iWeaponState` 7 bits), D14 (`clientdata_t.vuser3.x`
  used, no delta change), D22 (`entity_state_player_t.playerclass` 5 -> 8 bits). All in `game_dir/delta.lst` (game data, not the engine).
- **Environment variable (phase A, hl script only):**

| Name | Purpose | Required | Default | Example | Read by | Binding / validation |
|---|---|---|---|---|---|---|
| `TF_SKINS_DIR` | the human's re-authored weapon models (`build_<code>\v_<code>.mdl`, `p_<code>.mdl`) | optional | `D:\big-projects\tactical-force\skins` | `D:\big-projects\tactical-force\skins` | `scripts\import-dev-assets.bat` | `if "%TF_SKINS_DIR%"==""` default; a missing folder or file -> `SKIP skin` line, old model kept, exit code unchanged |

- Cvars: none.

## 5. Files to create / change (fork unless noted)

| Phase | File | Change |
|---|---|---|
| A | `client/render/tf_viewmodel_hand.h` | D1 (`kMirrored = false`, comment) |
| A | `game_shared/weapons/tf_weapon_anim.h`, `.cpp` (new) | D2, D5 pack helpers |
| A | `game_shared/weapons/tf_weapon_switch.h`, `.cpp` (new) | D12 |
| A | `game_shared/weapons/tf_weapon_registry.h/.cpp` | D3 trailing `namedAnims`; USP row |
| A | `game_shared/weapon_layer.h`; `server/server_weapon_layer_impl.{h,cpp}`; `client/client_weapon_layer_impl.{h,cpp}` | D4 `GetViewModelHeader` |
| A | `game_shared/weapon_context.{h,cpp}` | D4-D11 (`m_fDrawnBefore`, `IsAnimEmpty`, `UsesNamedAnims`, `NamedAnims`, `NamedAnim`, `SendNamedShootAnim`, `NamedWeaponIdle`, `HolsterLength`, `StartHolster`, `FallbackAnimLength`; `DefaultDeploy` / `DefaultReload` `kFromSet`; `HoldsLastShotPose`) |
| A | `game_shared/weapons/hk_usp.{h,cpp}`; `client/events/hkusp_fire_event.cpp` | D17 |
| A | `server/weapons.cpp` | D5 save field (no clear in `AddToPlayer`: the flag travels with the weapon) |
| A | `server/player.{h,cpp}` | D13 |
| A | `server/client.cpp` | D5 `GetWeaponData` bit 6; D14 `UpdateClientData` `vuser3.x` |
| A | `client/weapon_predicting_context.{h,cpp}`; `client/entity.cpp`; `client/ammo.cpp` | D14, D16 |
| A | `server/bot/tf_bot_loadout_run.cpp`; `server/game.cpp` | D13 `How::Instant` callers; 7.2 test command |
| A | `game_dir/delta.lst` | `m_iWeaponState` 7 bits |
| A | `client/tf_weapon_anim_selftest.cpp` (new) + `client/CMakeLists.txt` | 6.1 (command `tf_weapon_anim_selftest`, test build only) |
| A | `client/tf_weapons_selftest.cpp`, `client/tf_trigger_selftest.cpp` | 6.2 changes (Q-P1) |
| A | `TACTICAL_FORCE.md` | D20 |
| A (hl) | `scripts/import-dev-assets.bat`; `CLAUDE.md`; `.claude/agents/{product-owner,architect,developer}.md` (wiring block bullet, identical); `README.md`; gitlink; `implementation-plan.md`, `evidence/` | D18, D20, Q-P4 |
| B | `game_shared/weapons/tf_weapon_pose.h` (new) | D21 |
| B | `server/client.cpp` (`AddToFullPack`), `server/player.{h,cpp}` (`TF_WeaponPoseBits`), `server/weapons.{h,cpp}` (`TF_SetGroundPose`, `TF_ServerStudioHeader`), `server/entities/armoury_entity.cpp` | D22, D24 |
| B | `client/render/gl_studio_draw.cpp` (`StudioMergeBones`), `client/tf_back_weapon_draw.cpp` (`:445` masks with 31; D23) | D22, D23 |
| B | `game_dir/delta.lst` | player `playerclass` 5 -> 8 bits |
| B | `client/tf_weapon_anim_selftest.cpp`; `server/game.cpp` | 6.1 pose tests; 7.2 `ground` stages |
| B | `TACTICAL_FORCE.md` | "p_ model pose (P15p)" section; P13p, P13e notes |
| B (hl) | `content/tactical-force/data/weapons/weapon_hkusp.json` (only if the ground row is re-tuned, CRLF kept); gitlink; evidence | AC15 |

No FGD change (no new weapon), no back-weapon row (the USP is a pistol), no new sound.

## 6. Tests to define

Self-tests are test build only. The client command **`tf_weapon_anim_selftest`** runs in-memory checks (synthetic studio headers, contexts on
`CClientWeaponLayerImpl`) and installed-model checks (SKIP with a line when a model is not installed). Server and rules-class paths are proven by
`tf_test_weaponanim` (7.2) in SP and MP.

### 6.1 New tests (`client/tf_weapon_anim_selftest.cpp` unless noted)

| Test | Covers |
|---|---|
| `TestViewModelNotMirrored` (phase A, in `tf_weapons_selftest.cpp`, replaces `TestViewModelHand`) | `static_assert( !tf_viewmodel::kMirrored )`; `cl_righthand` still not registered |
| `TestAnimRoles` | 11 labels exact and in order; `Fallback` for all 11 (6 rows + 5 none); `DrawRole` 4 combinations (empty first draw -> DrawEmpty); `ShootRole`, `ReloadRole`, `HolsterRole` both branches; `IdleFor` all 8 combinations of (empty, has idle_empty, has shoot_empty) including Hold only for (empty, no idle_empty, shoot_empty) |
| `TestAnimSetResolve` | synthetic headers: all 11 (each found, mixed case "IDLE_Empty" found, `MissingMask` 0); none; the old USP labels (idle, shoot1-3, shoot_empty, reload, draw, inspect) -> Shoot via alias "shoot1", holster missing, `Pick( HolsterEmpty )` -1; a subset per fallback row; null header -> all -1 |
| `TestDrawnFlagPack` | `PackDrawn` / `DrawnOf` round trip for all 64 `PackNetState` values x 2; `UnpackNetState` ignores bit 6; every packed value < 128 (7 bits); delta file: `m_iWeaponState` is 7 bits |
| `TestSwitchStateMachine` | `OnRequest` every branch: Instant with and without pending; pending + same as active (Cancel), + same as pending (Ignore), + other (Retarget); no pending + no active (SwitchNow), + same item (Ignore), + cannot holster (Ignore), + holsterLen 0 (SwitchNow), + > 0 (StartHolster); `CompleteDue` 4 cases (pending 0/1 x next attack -0.001/0.2) |
| `TestNamedUspSim` (installed v_ model; SKIP if missing; the context's `state.viewmodel` = the installed index) | fresh USP: deploy -> seq 3 `draw_initial`, next attack 1.0333 +-1 ms, `m_fDrawnBefore` 1; redeploy -> seq 2 (0.5667); 12 pulls: seq 5 x 11 then seq 6; after 0.3667 s idle seq 1 (`idle_empty`), never a held frame; R with reserve from empty -> seq 8, clip 12 after 2.6667 s; with 5 rounds -> seq 7, clip 13 after 1.875 s; empty redeploy -> seq 4; a fresh (never drawn) empty USP -> seq 4 (not 3); a drawn USP passed through `AddToPlayer` (pick-up) keeps `m_fDrawnBefore` 1 and redeploys with seq 2 (not 3); `HolsterLength` 0.4333 loaded and empty, `StartHolster` sends 9 / 10 and cancels a running reload (`m_fInReload` 0) and a queued one |
| `TestNamedUspFallback` | the same context with `state.viewmodel = 0` (no header): no animation sent, next attack 0.75, reload 2.7, `HolsterLength` 0 (instant switch), no crash |
| `TestMigratedModelsComplete` (installed) | every registry row with `namedAnims`: load its v_ model, `MissingMask == 0`, else FAIL naming the weapon and the missing labels; with the old USP model installed it fails naming idle_empty, draw_initial, draw_empty, shoot, reload_empty, holster, holster_empty (the AC9 report) |
| `TestNonMigratedUnchanged` | every other registry row: `namedAnims` false, `HolsterLength() == 0`, `HoldsLastShotPose` as before for the Colt and the Glock (`LastShotPistolChecks` keep running for them) |
| `TestPredictedHolsterSim` | two client contexts (USP + AK-47) driven like `CWeaponPredictingContext` through the pure functions: select AK -> USP holster seq 9, next attack 0.4333, pending AK; fire held through it -> no shot; complete at the first command with next attack <= 0 -> AK deploys (its own draw, index), USP `Holster` ran; second request during the holster -> retarget; USP request -> cancel, seq 2; the same with an empty USP -> seq 10; AK in hand -> USP: instant |
| `TestPoseSequence` (phase B) | synthetic p_ headers: (idle, idle_empty) -> 0/1; idle_empty only at index 3 -> 3 when empty; no idle_empty -> 0 both; null -> 0; installed USP p_ -> 0 / 1; installed AK-47 p_ -> 0 / 0; `PackPlayerClass` / `BackIdOf` / `HandEmpty` / `BackEmpty` round trip for back ids 0-31 x 4 bit combinations (the id is never changed by the pose bits); delta: player `playerclass` is 8 bits |
| `TestPoseRenderRules` (phase B) | `TF_HandWeaponSequence` on fake entities: player + empty bit -> idle_empty; player + loaded -> idle; non-player (NPC) + bit set -> 0 |

### 6.2 Existing tests that must change (Q-P1: confirmed by the human 2026-12-04)

| # | File / block (tf-base-132) | Today | After P15p | Why |
|---|---|---|---|---|
| 1 | `client/tf_weapons_selftest.cpp:425-431` `TestViewModelHand` | `static_assert( kMirrored )`, "view model is mirrored" | `static_assert( !kMirrored )`, "view model is not mirrored" (`TestViewModelNotMirrored`) | Q11 / AC1, AC18 |
| 2 | `client/tf_weapons_selftest.cpp:254` "hkusp_e order guards the addon model sequences" | `HKUSP_DRAW == 6 && HKUSP_INSPECT == 7 && HKUSP_SHOOT_EMPTY == 4` | `WEAPON_HKUSP == 16` and the USP registry row has `namedAnims` | the index enum is removed (Q2: found by name) |
| 3 | `client/tf_trigger_selftest.cpp:2188` `TestLastShotRegistry` USP row | USP expects 4 | USP expects -1 (the named set owns its last shot) | D3 |
| 4 | `client/tf_trigger_selftest.cpp:2201` same test | `HKUSP_LAST_SHOT_ANIM == HKUSP_SHOOT_EMPTY && COLTPYTHON_...` | the Colt half only | `HKUSP_SHOOT_EMPTY` is gone |
| 5 | `client/tf_trigger_selftest.cpp:2228-2247` `TestLastShotInstalledModels` | every row: found == declared | rows with `namedAnims` skipped with a note (covered by `TestMigratedModelsComplete`) | the new model's shoot_empty is 6, the USP declares -1 |
| 6 | `client/tf_trigger_selftest.cpp:2858` `LastShotPistolChecks<CHKUSPWeaponContext>` | the USP holds the last-shot frame | removed for the USP (Colt and Glock calls stay); `TestNamedUspSim` asserts `idle_empty` | Q6 replaces P14i's hold for the USP |
| 7 | `client/tf_trigger_selftest.cpp:603-604` installed-model length rows "USP shoot1-3" / "USP shoot_empty" | index ranges `HKUSP_SHOOT1..3`, `HKUSP_SHOOT_EMPTY` | one row each for the sequences named `shoot` and `shoot_empty` (looked up by name); the 0.3667 constants and line 596 unchanged | indices removed; the new model's lengths still equal 0.3667 |
| 8 | `client/tf_trigger_selftest.cpp:2196-2197` message text | "USP 4 (shoot_empty)" | "USP -1 (named set)" | text of row 3 |
| 9 (phase B) | `client/tf_weapons_selftest.cpp:2496` "P13m delta: playerclass is still 5 bits" (and the 5-bit wording of the C4 notes at `:2854`, `:2886`) | `bitsOf( "playerclass" ) == 5` | `== 8`, message "playerclass is 8 bits: back id (0-4) + pose bits (5, 6)"; the back id stays 5 bits (the C4, id 32, is still never a back weapon) | the D22 carrier change, human-approved 2026-12-04 |

Not changed: `PackNetState` tests (`:712-725`, its output stays 6 bits), `TestAllowSwitch` (`AllowSwitch` unchanged), P15k `EmptyRealWeaponChecks<CHKUSPWeaponContext>`
(runs with no model: fallback 2.7 s, still fills), `TestReloadRateLive` (`HKUSP_RELOAD_TIME` stays the fallback constant), the P14z `tf_test_nextweapon` and P15k `tf_test_emptyweapon` commands. If any other existing check
fails, the developer stops and reports it (a further change needs the human).

### 6.3 Server test command (7.2) and evidence runs

Test build (`TF_EXPECT_KIND=test`), the agent's own worktree and `dist`, never the human's `dist\x64`; `scripts\run.bat x64` (1600x900, `TF_NO_MOUSE=1`,
no focus), `developer 2`; models imported with `scripts\import-dev-assets.bat` into that worktree. Every case in **single-player** (`+map de_dust2_cz`)
and on a **listen server** (`+maxplayers 4`, a second client watching, plus a SyPB bot for O), each with `TFWANIM` / `TFSWITCH` lines and a screenshot.

| Case | Setup | Expected (SP and MP) |
|---|---|---|
| A | spawn / `setup usp-ak` | first USP draw `draw_initial` (seq 3), fire refused for 1.03 s; screenshot: USP right-handed |
| B | switch away and back | `holster` then AK draw (instant AK holster coming back), USP `draw` (seq 2) |
| C | fire 12 rounds | `shoot` x11, `shoot_empty`, then `idle_empty` (slide back, screenshot); stays in hand (P15k) |
| D | empty USP -> select AK | `holster_empty`, then the AK draws; back -> `draw_empty` |
| E | during the holster press 2 (USP) | cancel, `draw`; next attack = draw length |
| F | during the holster press 1 twice / select another | last request wins; fire held through the holster fires nothing |
| G | R then switch during the reload | reload cancelled (`TFRELOAD` no done line), `holster` |
| H | R from empty / with 5 rounds | `reload_empty` 2.667 s -> 12; `reload` 1.875 s -> 13 |
| I | drop (G) the USP mid-holster; death; `give ak47` | no holster, `TFSWITCH cancel why=drop/death/instant` |
| J | drop a drawn USP, pick it up again (same player, and in MP a second client) with nothing in hand; also an empty one; and a fresh `give hk-usp` after stripping | draws at once: loaded -> `draw` (seq 2, **not** `draw_initial`: the flag travelled with the weapon), empty -> `draw_empty`; the fresh `give` -> `draw_initial` |
| K | `tf_test_weaponanim <#> select ak47` on a bot (MP) | the bot holsters, then draws; its own brain switches and drops (`TFBOT` lines) behave the same |
| L | `setup usp-only`, switch request | no target: nothing happens |
| M | SP: save mid-holster, load; save before the first draw, load, draw | the switch completes on the first frame after load; `draw_initial` still plays |
| N | old model only (no `TF_SKINS_DIR`) in a scratch install | `SKIP skin` line; USP animates by alias, `TFWANIM set missing=...`, holster instant, no crash |
| O (B) | second client watches the holder: loaded / after the last shot / after a reload | p_ `idle` / `idle_empty` / `idle` (screenshots); a bot holding an empty USP too |
| P (B) | drop an empty USP, a loaded USP, an armoury USP; walk behind a wall and back (P13q) | ground pose correct for each, before and after the cull; ground row screenshots (standing, close side) in both poses |
| Q | NPC (`tf_dev_npc_spawn 1`) | no change (no holster, p_ sequence 0) |
| self-tests | `tf_weapon_anim_selftest`, `tf_trigger_selftest`, `tf_weapons_selftest` and every other self-test | 0 failures (SKIPs only for missing third-party assets) |
| real build smoke | SP and listen server: draw, fire empty, reload, switch, drop | the same animations; `tf_test_weaponanim` and `tf_weapon_anim_selftest` unknown; no `Host_Error` |

No NPC death, movement, animation or grounding code is touched, so the NPC death-on-the-floor evidence rule does not apply (case Q only shows NPCs unchanged).

## 7. Contract

### 7.1 Code

```cpp
// game_shared/weapons/tf_weapon_anim.h (new, pure)
namespace tf_weapon_anim
{
enum class Role : uint8_t { Idle, IdleEmpty, Draw, DrawInitial, DrawEmpty, Shoot, ShootEmpty, Reload, ReloadEmpty, Holster, HolsterEmpty, Count };
constexpr int kRoleCount = (int)Role::Count;
constexpr int kFromSet = -2;			// DefaultDeploy / DefaultReload: pick the role from the named set
const char *RoleLabel( Role r );		// "idle" ... "holster_empty"; "" out of range
Role Fallback( Role r );			// Q1; a base role returns itself (= none)
bool HasFallback( Role r );
struct AnimSet { int16_t seq[kRoleCount]; };
AnimSet Resolve( const studiohdr_t *hdr );	// by label, case-insensitive, base-role aliases; null -> all -1
int Pick( const AnimSet &s, Role r );		// role, else fallback, else -1
uint32_t MissingMask( const AnimSet &s );	// bit per role missing (no fallback applied)
Role DrawRole( bool empty, bool drawnBefore );
Role ShootRole( bool lastRound );
Role ReloadRole( bool startsEmpty );
Role HolsterRole( bool empty );
enum class IdleKind { Play, Hold };
struct IdleAction { IdleKind kind; Role role; };
IdleAction IdleFor( bool empty, const AnimSet &s );
constexpr int kDrawnBit = 1 << 6;		// weapon_data_t.m_iWeaponState bit 6 (delta 7 bits)
constexpr int PackDrawn( int raw6, bool drawn ) { return ( raw6 & 63 ) | ( drawn ? kDrawnBit : 0 ); }
constexpr bool DrawnOf( int raw ) { return ( raw & kDrawnBit ) != 0; }
}

// game_shared/weapons/tf_weapon_switch.h (new, pure)
namespace tf_weapon_switch
{
enum class How { Holster, Instant };
enum class Request { Ignore, SwitchNow, StartHolster, Retarget, CancelHolster };
struct RequestIn { bool hasActive; bool activeCanHolster; int activeId; int requestedId; int pendingId; float holsterLen; How how; };
Request OnRequest( const RequestIn &in );
constexpr bool CompleteDue( int pendingId, float playerNextAttack ) { return pendingId != 0 && playerNextAttack <= 0.0f; }
const char *RequestName( Request r );
}

// game_shared/weapon_layer.h
virtual const studiohdr_t *GetViewModelHeader() = 0;	// the current view model, nullptr when unknown

// game_shared/weapon_context.h (CBaseWeaponContext)
int m_fDrawnBefore = 0;				// false on construction (fresh instance), never cleared; saved; travels with a dropped weapon; networked m_iWeaponState bit 6
bool UsesNamedAnims() const;			// registry row namedAnims
bool IsAnimEmpty() const;			// a magazine weapon with m_iClip <= 0
const tf_weapon_anim::AnimSet &NamedAnims();	// cached by GetPlayerViewmodel()
int NamedAnim( tf_weapon_anim::Role r );	// Pick on NamedAnims()
float NamedAnimLength( tf_weapon_anim::Role r, int *seqOut = nullptr );	// model length, else FallbackAnimLength
virtual float FallbackAnimLength( tf_weapon_anim::Role r ) const { return 0.0f; }
void SendNamedShootAnim( bool lastRound );
void NamedWeaponIdle();
float HolsterLength();				// 0 = instant switch
bool StartHolster();				// false = instant
// DefaultDeploy( ..., int iAnim, ... ) / DefaultReload( int iClipSize, int iAnim, float fDelay, ... ): iAnim may be tf_weapon_anim::kFromSet

// game_shared/weapons/tf_weapon_registry.h (WeaponEntry, trailing)
bool namedAnims;				// P15p: <W>_NAMED_ANIMS

// server/player.h (CBasePlayer)
void SelectItem( const char *pstr, tf_weapon_switch::How how = tf_weapon_switch::How::Holster );
CBasePlayerItem *m_pTfPendingItem;		// saved FIELD_CLASSPTR
int TF_PendingSwitchId();
void TF_StartPendingSwitch( CBasePlayerItem *target, float holsterLen );
void TF_CompletePendingSwitch();
void TF_CancelPendingSwitch( const char *why );
int TF_WeaponPoseBits();			// phase B

// client/weapon_predicting_context.h
int32_t pendingSwitch;				// PlayerState; clientdata vuser3.x
int TF_PendingWeaponSwitch();			// for the HUD slot keys (D16)

// game_shared/weapons/tf_weapon_pose.h (new, phase B, pure)
namespace tf_weapon_pose
{
constexpr int kBackIdMask = 31, kHandEmpty = 1 << 5, kBackEmpty = 1 << 6;	// a player's entity_state_t.playerclass (8 bits; human-approved 2026-12-04)
constexpr int PackPlayerClass( int backId, bool hand, bool back ) { return ( backId & kBackIdMask ) | ( hand ? kHandEmpty : 0 ) | ( back ? kBackEmpty : 0 ); }
constexpr int BackIdOf( int playerclass ) { return playerclass & kBackIdMask; }
constexpr bool HandEmpty( int bits ) { return ( bits & kHandEmpty ) != 0; }
constexpr bool BackEmpty( int bits ) { return ( bits & kBackEmpty ) != 0; }
int PoseSequence( const studiohdr_t *hdr, bool empty );	// idle_empty / idle by name, else 0
}
```

### 7.2 Test-build server command (`server/game.cpp`, `TF_DEV_TESTS` only)

`tf_test_weaponanim <client#> <stage> [arg]`, every line prefixed `TFWANIMTEST <single-player|multiplayer>` (works on a bot's client number):

| Stage | Effect |
|---|---|
| `setup <usp-ak\|usp-only\|usp-empty\|usp-5>` | strip the player, give fresh weapons (the drawn flag starts false), set clip and reserve, select the USP with `How::Instant` |
| `select <code>` | `SelectItem( classname )` with the default Holster (exactly a key press on the server side) |
| `report` | weapon in hand, pending id, player next attack, `pev->weaponanim` and its label, `m_fDrawnBefore`, clip, reserve, in-reload, pose bits (phase B) |
| `ground <empty\|loaded>` (phase B) | drops a USP with that clip in front of the player and reports the box's `pev->sequence` |

Usage errors print `usage: tf_test_weaponanim <client#> <setup|select|report|ground> [arg]`; an unknown client prints `no such client`.

## 8. Done when

Per phase: clean x64 real and test builds; every self-test passes; the SP and MP evidence of 6.3
for that phase logged with screenshots in `evidence/` (USP right-handed, each animation, holster cases, bot, pose in hand and on the ground); real-build
smoke passes, no `Host_Error`; `TACTICAL_FORCE.md`, `README.md`, `CLAUDE.md` and the three wiring blocks updated (phase A); fork PR merged and tagged;
hl PR bumps the gitlink.
