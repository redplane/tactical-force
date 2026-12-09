# P15aq.3: change the loadout in a match with B (before using any weapon, within 10 m of the spawn point): architecture design

- **Task:** P15aq.3 (`plans/2026-12-07_2026-12-11/p15aq3-loadout-ingame-change/`). Feature: F15aq.3. Goal: `../p15aq-inventory-loadouts/goal.md`.
- **Depends on:** P15aq.1 (`Equip`, the spawn point and weapon-used fields, `_tfl`), P15aq.2 (`CTFLoadoutMenu`, the menu library).
- **Branches:** fork `redplane/PrimeXT` `tf/p15aq3-loadout-change` from the latest `tf-base-N`; no menu-fork change expected (the in-game variant is our
  `menu/` code); hl `features/p15aq3-loadout-change` bumps the gitlink.
- **Status: READY** (after P15aq.1 and P15aq.2). Approved by the human 2026-12-09: NQ-3 = Option B, NQ-6 takes the default. OQ-B, OQ-C, OQ-G are used as the goal states them; NQ-6 below has a default.
- **Author:** architect agent, 2026-12-09. No production code.
- **Human decision 2026-12-09, replaces OQ-C:** "As long as the weapon is triggered like reload, mid-throw, ..., the load out cannot be changed
  anymore." So the lock is a **weapon-used latch**, set by **any weapon action** since the last spawn: a shot or a dry-fire click (attack), the
  secondary action (scope / zoom, attack2), starting a reload (R), the fire-mode key (T), pulling a pin and throwing (both start with attack), a C4 plant
  attempt (attack with the C4). Switching weapons, moving, looking, using (E) and dropping (G) do not set it. Once set it stays until the next spawn; the
  separate "no pin pulled" check is folded into it (a pin can only be pulled by an attack press).
- **Human decision 2026-12-09 (relayed by the coordinator):** "In the in-game menu, there will be no Remove button, player can only remove the inventory
  when he is in the game launcher, when he joins the game, he cannot change anything in the selected loadout." So **in game the screen is read-only for
  contents**: no Remove, no catalogue (hidden), no profile switching or editing. B only lets the player choose **which of the 3 loadouts** to use; the
  server rules of 3.1 decide whether it applies now or at the next spawn. Editing contents and profiles happens only in the menu before joining.

## 0. Decisions (all decided by the human 2026-12-09)

**Approved by the human 2026-12-09 ("Approve" to the proposal): every default below is decided.**

| # | Question | Default used | Alternatives |
|---|---|---|---|
| **NQ-6** (decided: default approved [human] 2026-12-09) | After an SP level change or a loaded save there is no fresh spawn point. | B still opens; an immediate change is refused ("Locked: no spawn point since the level change") until the next spawn; edits are saved for it. | Use the player's position at the level change as a new spawn point. |

Goal assumptions used: **OQ-B** every mode allows the change; **OQ-C** replaced by the human's weapon-used rule above; **OQ-G** B is the default key (rebindable), a refused change still opens the screen and
saves the **chosen tab** for the next spawn (no content edits in game, human 2026-12-09), a change does not reset the spawn point or the weapon-used latch, after a change the primary (else secondary, else grenade) is in hand.

## 1. Goal

B opens a read-only loadout screen over the game where the player chooses one of the 3 saved loadouts; "Use now" makes the server strip and give it at once when, and only when, the server's rule allows
it; otherwise the screen says why and the edit waits for the next spawn.

## 2. Findings

- `CL_IsInGame` (`engine/client/cl_main.c:121`): in single-player the world runs only while the key destination is the game, so a menu window (key
  destination menu) pauses SP and not MP: exactly "SP behaves like other in-game menus, MP keeps running", with no code.
- A mainui `CMenuFramework` shown while connected draws over the game and takes keys and mouse (`KEY_SetDest( KEY_MENU )`): the player cannot move,
  turn or fire through it. Esc in a root menu while in game returns to the game.
- **One place sees every weapon action:** `CBasePlayer::ItemPostFrame` (`server/player.cpp:4215`) runs every server frame for the player before any
  weapon logic: the fire-mode key `switch_fire_mode` is the button `IN_ALT1` (P12o, decided there at :4256), and the active weapon's
  `CBaseWeaponContext::ItemPostFrame` (`game_shared/weapon_context.cpp:150-200`) dispatches `IN_ATTACK` (shots, dry clicks, pin pull, throw, C4 plant),
  `IN_ATTACK2` (scope / zoom) and `IN_RELOAD`. `m_afButtonPressed` (set in `PreThink`) holds the buttons **newly pressed** this frame, so a button held
  through the respawn (MP respawns on an attack press) is not an action until it is released and pressed again. The weapon context is shared with the
  client's prediction, so the latch is set on the **server** only, in the player, not in the weapon code.
- Client to server commands go through `ClientCommand` (`server/client.cpp:385`); mode commands through `ITfGameMode::ClientCommand`.

## 3. Design

### 3.1 The rule (pure, `tf_loadout_choice`)

```
Verdict DecideChange( facts ):
  not playing (dead, observer / spectator, not on a team in a team mode, intermission)  -> NotPlaying
  mode does not allow it (ITfGameMode::AllowsLoadoutChange; every mode: true, OQ-B)      -> ModeForbids
  a weapon was used since the last spawn (the latch, human 2026-12-09)                    -> WeaponUsed
  no spawn point (SP level change / save load, NQ-6)                                      -> NoSpawnPoint
  straight-line 3D distance to the spawn point > 393.7 u (10 m x 39.37)                   -> TooFar   (393.7 allowed, just above refused)
  otherwise                                                                               -> Allowed
```

The first failing condition is the reason shown. Distance is measured from the spawn point however the player moved (walked, pushed, fell, a lift).

### 3.2 Server (`server/tf_loadout_server.cpp`)

- **The latch, one hook:** at the top of `CBasePlayer::ItemPostFrame` (before the switch completion and every gate), for a human with an active item:
  `what = tf_loadout_choice::WeaponActionFromButtons( m_afButtonPressed )`; if it is not `None` and `m_fTfWeaponUsed` is false, set it and log
  `TFLOADOUT weapon-used player=<i> action=<attack|attack2|reload|firemode> weapon=<class> t=<s since spawn>` (once per life). A press counts even when the
  weapon refuses it (a reload with a full magazine, a shot during the draw): "triggered" is the press. No other hook (no bullet, grenade or C4 hook).
  The latch and the spawn point are reset only by a spawn (P15aq.1 stores and resets them), never by a change. Bots: never set (`FL_FAKECLIENT`).
- **Status push:** in `CBasePlayer::PostThink`, humans only, every `kStatusInterval` 0.25 s: compute the verdict; when it differs from the last one sent,
  send `TFLoadout` (event `Status`). Also sent at spawn, at death and in reply to `tf_loadout_status`.
- **Commands** (handled in `ClientCommand` before the mode commands; a bot's command is ignored):
  - `tf_loadout_status`: reply `TFLoadout` (Status).
  - `tf_loadout_apply <wire>`: if `now - m_flTfLastApply < kApplyCooldown` (0.5 s) -> ignored, logged once (a double confirm gives one change).
    Else: `OnUserInfo( pl, wire, "apply" )` (the server keeps it as the latest, so the next spawn uses it even when refused); `DecideChange`;
    Allowed -> `Equip( pl, "change" )`, reply `TFLoadout` (Applied), center print "Loadout changed"; else reply `TFLoadout` (Refused, verdict),
    center print the reason + "It will be used at your next spawn". Log
    `TFLOADOUT change player=<i> verdict=<name> dist=<u> weapon-used=<0|1> mode=<mode> sp=<0|1>`.
- `Equip` (P15aq.1) cancels a reload or a draw in progress by the strip (the items are removed) and gives a full carry, so no ammo is lost; the C4 is kept.
- `ITfGameMode::AllowsLoadoutChange( const CBasePlayer * ) const` new hook, default `true` (OQ-B): a later decision ("not in bomb defuse after the
  freeze time") is one override.

### 3.3 Client (`client/tf_loadout_client.cpp`)

- Command **`tf_loadout_menu`** (bound to B): when connected and in game, sends `tf_loadout_status` and runs `menu_tfloadout_ingame`; otherwise nothing.
- Command **`tf_loadout_apply`** (run by the menu's "Use now"): `ServerCmd( "tf_loadout_apply <value of _tfl>" )`. `_tfl` already holds the chosen
  tab's loadout (the menu sets it when a tab is chosen). **Why the wire and not just an index 1-3:** the server only ever receives the selected
  loadout (the userinfo has no room for all three, about 110 chars), so an index alone would mean nothing to it; the wire keeps the server's one
  validation path. A modified client could send any valid loadout here; it gains nothing it could not pick in the menu before joining (accepted, as
  every client-side UI rule).
- User message **`TFLoadout`** (2 bytes: verdict, event) -> client cvar `tf_loadout_state` = `"<verdict> <event> <sequence>"` (the sequence grows on every
  message, so the menu sees a new reply even when the text is the same). Cleared to `"-1 0 0"` at `VidInit` / disconnect ("Waiting for the server").
- `gfx/shell/kb_def.lst`: `"b" "tf_loadout_menu"`; `kb_act.lst`: `"tf_loadout_menu" "Loadout (change before you fight)"` (rebind in Controls). Existing
  configs keep their binds; "Use defaults" or a fresh install gets B.

### 3.4 Menu (`menu/tf_loadout_menu.cpp`, the in-game variant of P15aq.2)

- Command `menu_tfloadout_ingame` (and the main-menu "Loadouts" button while `ClientInGame()`) shows `CTFLoadoutMenu` in `Mode::InGame`: the profile
  picker is read-only (the profile selected at join; New / Rename / Delete hidden). **Read-only contents (human 2026-12-09):** the slot rows show the
  weapon names with **no Remove button**, the **catalogue panel is hidden** (the left panel is centred and wider), and `OnCard` / `OnRemove` /
  profile handlers refuse in `Mode::InGame` (`TFMENU ... refused in-game`). Only the **tabs 1-3** work: choosing a tab calls `SelectLoadout`, saves the
  file and sets `_tfl` (so the next spawn uses it even without Use now). The Esc menu's "Loadouts" button while connected also opens this read-only
  mode: contents can never be edited while connected.
- A status line under the left panel, from `tf_loadout_state`: "Change allowed" (green), "Locked: you have used a weapon", "Locked: more than 10 m from your
  spawn point", "Locked: not allowed in this mode", "Locked: you are not playing", "Locked: no spawn point since the
  level change", "Waiting for the server". A refused state adds "The chosen loadout will be used at your next spawn".
- **Use now** is enabled only when the state is Allowed; it runs `tf_loadout_apply`; the reply (Applied / Refused) shows in the status line. The server
  decides; a stale "allowed" on the client only leads to a refusal.
- Esc, or the key bound to `tf_loadout_menu` (`EngFuncs::KEY_LookupBinding`), closes the screen.
- The selected profile was deleted on disk during the match: the screen says "Your profile was deleted. Your weapons are kept." and Use now is disabled.

## 4. Contract (signatures only)

```cpp
// game_shared/tf_loadout_choice.h (pure), added by this task
constexpr float kChangeRadius = 10.0f * 39.37f;		// 393.7 u
constexpr float kApplyCooldown = 0.5f;
constexpr float kStatusInterval = 0.25f;
enum class Verdict : unsigned char { Allowed = 0, NotPlaying, ModeForbids, WeaponUsed, NoSpawnPoint, TooFar };	// wire value of TFLoadout byte 0
enum class Event : unsigned char { Status = 0, Applied, Refused };								// TFLoadout byte 1
struct ChangeFacts { bool playing; bool modeAllows; bool weaponUsed; bool hasSpawnPoint; float distance; };
enum class WeaponAction : unsigned char { None = 0, Attack, Attack2, Reload, FireMode };
WeaponAction WeaponActionFromButtons( int pressed );	// IN_ATTACK > IN_ATTACK2 > IN_RELOAD > IN_ALT1; IN_USE, movement, IN_JUMP, IN_DUCK -> None
const char *WeaponActionName( WeaponAction a );		// "none", "attack", "attack2", "reload", "firemode"
Verdict DecideChange( const ChangeFacts &f );			// distance NaN or < 0 -> TooFar
bool ApplyCooldownOver( float now, float lastApply );
const char *VerdictName( Verdict v );				// "allowed", "not-playing", "mode", "weapon-used", "no-spawn-point", "too-far"
const char *VerdictText( Verdict v );				// the status-line text of 3.4

// server/tf_loadout_server.h, added
void NoteWeaponAction( CBasePlayer *pl, int pressedButtons );	// called first in CBasePlayer::ItemPostFrame; humans with an active item only
tf_loadout_choice::Verdict CurrentVerdict( CBasePlayer *pl );
void ThinkStatus( CBasePlayer *pl );				// PostThink, humans, every kStatusInterval
bool ClientCommand( CBasePlayer *pl, const char *cmd );	// tf_loadout_apply / tf_loadout_status; true = handled
void SendStatus( CBasePlayer *pl, tf_loadout_choice::Event e );
// server/player.h, added: float m_flTfLastApply; float m_flTfNextStatus; int m_iTfVerdictSent;
// server/gamerules/tf_mode.h, added: virtual bool AllowsLoadoutChange( const CBasePlayer *pl ) const { return true; }	// OQ-B
// server/user_messages.cpp: gmsgTFLoadout = REG_USER_MSG( "TFLoadout", 2 );
// client: HOOK_MESSAGE( TFLoadout ); commands tf_loadout_menu, tf_loadout_apply; cvar tf_loadout_state (client, not archived)
// menu: ADD_COMMAND( menu_tfloadout_ingame, UI_TFLoadout_InGame ); CTFLoadoutMenu::Mode::InGame (read-only contents, catalogue hidden); OnUseNow();
//       OnCard / OnRemove / OnProfile* return without change in Mode::InGame (human 2026-12-09)
```

## 5. Tests to define

### 5.1 Client suite (`client/tf_loadout_selftest.cpp`)

| Test | Covers |
|---|---|
| `TestLoadoutWeaponAction` | each of `IN_ATTACK`, `IN_ATTACK2`, `IN_RELOAD`, `IN_ALT1` alone -> its action; several -> the priority; 0, `IN_USE`, `IN_JUMP`, `IN_DUCK`, `IN_FORWARD`, `IN_MOVELEFT` -> None; names. |
| `TestLoadoutChangeRule` | all good -> Allowed; each condition alone -> its verdict; the order when several fail (NotPlaying first ... TooFar last); distance 0, 393.7 (allowed), 393.71 and 394 (TooFar), NaN and -1 (TooFar). |
| `TestLoadoutChangeCooldown` | 0.49 s refused, 0.5 s allowed, the first apply (last = -inf) allowed. |
| `TestLoadoutVerdictText` | every verdict has a name and a text; out of range -> "". |

### 5.2 Server test `tf_test_loadout <client#> <stage>` (added stages; SP **and** MP)

`change` (right after spawn, carrying a picked-up M4A1, choose tab 2 and apply: stripped, no weaponbox, loadout 2, primary in hand), `change-empty` (to a tab whose loadout is empty:
nothing carried), `refuse-shot` (fire one round, then apply: WeaponUsed, weapons unchanged, the new value kept for the next spawn); **one stage per action, each sets the
latch and refuses**: `used-dryfire` (empty magazine, click), `used-reload` (R with a partial magazine, and R with a full one), `used-scope` (attack2 with
the AWP), `used-firemode` (T with the FAMAS), `used-pin` (pull the M61 pin and hold it), `used-throw`, `used-c4` (MP bomb defuse: start a plant and let go);
**and the ones that must not**: `free-switch` (slot keys and `lastinv` between primary and secondary), `free-move` (walk, jump, duck, turn), `free-use`
(E), `free-drop` (G): after each the change is still allowed; `held-at-spawn` (attack held while respawning in MP, not released: no latch);
`refuse-far` (teleport 394 u: TooFar), `edge` (teleport exactly 393.7 u: Allowed), `twice` (two applies 0.1 s apart:
one change, item count right), `again` (a second change after the first: allowed), `respawn` (after a refusal and a respawn: weapon-used latch reset, 10 m from
the new spawn, the saved loadout given), `reload` (apply during a reload: full carry afterwards), `bot` (MP: a bot's `tf_loadout_apply` is ignored),
`levelchange` (SP: after a save load, NoSpawnPoint). `round` (MP bomb defuse, NQ-5: a human who used a weapon in round 1 is re-equipped at the round start, survivor or not; the latch and the spawn point are those of the new round, so B is allowed again; the screen left open across the restart shows the new status). Prints `TFLOADOUTTEST <sp|mp> <stage>: ok|FAIL`.

Menu check (test build, `tf_dev_loadoutmenu` while connected): `place`, `remove`, `profile-new`, `profile-select` are refused (`TFMENU ... refused
in-game`), the file is unchanged; `tab 2` is accepted and `_tfl` becomes loadout 2.

### 5.3 Existing tests that must change

None.

### 5.4 Evidence (test build; SP and an MP listen server with a second client)

Screenshots of the in-game screen (tabs 1-3, read-only rows, no Remove, no catalogue): "Change allowed", "Locked: you have used a weapon", "Locked: more than 10 m from your spawn point", after "Use now" (the new
weapon in hand); the log lines for one accepted change and one refusal in SP and in MP; MP shows the game running behind the screen (the other client moves).
**Real-build smoke run:** one accepted change and one refusal with the `TFLOADOUT change` lines.

## 6. Files to create / change

Fork `game/primext`: `game_shared/tf_loadout_choice.{h,cpp}` (rule); `server/tf_loadout_server.{h,cpp}`; `server/player.{h,cpp}` (members, PostThink
call); `server/client.cpp` (`ClientCommand`); `server/player.cpp` `ItemPostFrame` (`NoteWeaponAction`, the one hook); `server/gamerules/tf_mode.h` (`AllowsLoadoutChange`); `server/user_messages.cpp` (+ its header); `server/game.cpp` (stages);
`client/tf_loadout_client.{h,cpp}`, `client/hud_msg.cpp` (hook), `client/tf_loadout_selftest.cpp`; `menu/tf_loadout_menu.{h,cpp}` (in-game mode, Use now);
`game_dir/gfx/shell/kb_def.lst`, `kb_act.lst`; `TACTICAL_FORCE.md` ("Loadouts: the B change").

## 7. Database, API, environment variables

None (game protocol: command `tf_loadout_apply <wire>`, `tf_loadout_status`; message `TFLoadout`).

## 8. Risks

- The client's state can be up to 0.25 s old: the server re-checks on apply (the client never decides).
- A player already holding B in an old config: no default bind until "Use defaults"; documented in the PR.

## 9. Done when

Self-tests and all `tf_test_loadout` stages pass in SP and MP; evidence and the real-build smoke run are in `evidence/`; fork PR merged and tagged; hl PR
bumps the gitlink; `TACTICAL_FORCE.md` updated.
