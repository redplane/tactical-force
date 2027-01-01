# P15da: change the loadout profile in a game, twice per map (goal and proposal, architect)

- **Status:** **APPROVED by the human 2027-01-01** ("Approve"). 17 of 17 decisions resolved (L1-L16 and the addition L17); see
  "Decisions (final, 2027-01-01)" below, which wins over the defaults and the sketch where they differ (L7 changed, L17 added). The product
  owner added section P15da (**F71-F73**) to `features.md` and the task folders **90-92**; the architect writes the per-task designs.
  (Originally a draft written by the architect: the human sent the request straight to the architect; this batch has no separate
  product-owner goal.)
- **Sprint folder:** `plans/2026-12-28_2027-01-01/` (this goal in its own folder, like `gun-game-p15cz/`). Task id **P15da** is free (the last
  one used is P15cz, checked 2027-01-01). Task folders from **90** (the last existing folder is 89, P15cx.11). Features from **F71** (the last is
  F70).
- **Order:** an independent batch. It touches the loadout server code, the loadout client code and the in-game loadout screen, not the hostage
  (P15cx / P15cy) or Gun game code (it only reads `tf_gungame_server::MatchOn`). It may run beside them.
- **Code read:** PrimeXT `tf-base-493` (`ba095ae2`): `game_shared/tf_loadout_choice.{h,cpp}`, `game_shared/tf_loadout_profile.{h,cpp}`,
  `server/tf_loadout_server.{h,cpp}`, `client/tf_loadout_client.cpp`, `menu/tf_loadout_menu.{h,cpp}`, `server/tf_team_vote_server.cpp`
  (identity), the engine's `SV_GetClientIDString` (read only) and `TACTICAL_FORCE.md` "Loadouts (P15aq.1)", "Loadouts: the menu (P15aq.2)",
  "Loadouts: the B change (P15aq.3)", "Loadout point budget (P15bv.5)", "In-game chat: server notes (P15co.4)", "Gun game (P15cz.1)".

## Request (human, 2027-01-01, verbatim)

> "I want to support player to change the load out profile when he joins the game (or map changed). One player can change his load out
> profile twice per game. When he presses B, the load out profile name will be displayed at top and there is a button next to it named
> Change. If he changes enough time, that button will be disabled and server will not allow him to change the load out profile anymore."

## What exists today (the facts the design starts from)

1. **Profiles live only on the player's machine.** `%TF_LOADOUT_DIR%\loadouts.json`, else `%APPDATA%\TacticalForce\loadouts.json`: up to 10
   profiles (name 1-24 characters), each with 3 loadouts (tabs 1-3) and a selected tab (`tf_loadout_profile::Store`). The file is read by the
   client DLL at HUD init and by the menu DLL every time the loadout screen opens.
2. **The server never sees a profile.** It sees one loadout: the wire of the selected tab of the selected profile, in the userinfo key `_tfl`
   (`FCVAR_USERINFO`, wire v3 / v5 with `ammoPacks`, at most 79 characters). It validates it (`tf_loadout_choice::Validate`: malformed, reject,
   over 10 points) at connect (`CheckConnect` refuses) and later (`EnforceValid` kicks). It equips it at every spawn (`tf_loadout_server::Equip`).
3. **In a game the loadout screen is read-only** (human 2026-12-09): no profile buttons (`<` `>`, New, Rename, Delete are hidden), no catalogue,
   no Remove; only tabs 1-3 and **Use now**. So **today a player cannot switch profile at all once connected** (not even across a map change: the
   connection stays, the profile stays). This is what the request changes.
4. **B today** (`tf_loadout_menu`, P15aq.3): asks the server (`tf_loadout_status`) and opens the screen **only on an Allowed verdict** (alive, the
   mode allows it, no weapon used since the spawn, within 10 m of the spawn point); otherwise B does nothing (human 2026-12-09: "When the loadout
   cannot be changed in game, press B will do nothing"). The Esc menu's "Loadouts" entry opens the same in-game screen at any time.
5. **Use now** sends `tf_loadout_apply "<wire>" <tab>`; the server re-equips at once when the verdict is Allowed, else keeps the wire for the
   next spawn; chat notes (P15co.4): him "You now use Loadout N: ...", his teammates "<name> changed loadout: <primary and secondary>"; a refused
   one: him "Loadout N will be used at your next spawn".
6. **Nothing stops a player from sending any valid wire today** (`setinfo _tfl ...` in the console, a second game instance editing the file).
   That was harmless while any valid loadout was allowed; with a limit on profile changes it is the bypass the server must close.
7. **Identity:** the engine's auth id (`pfnGetPlayerAuthId`, used by the team vote P15cn) is `ID_<hashed cd key>` on an internet server, but
   `ID_LAN` for every player on a LAN server and `ID_LOOPBACK` for the listen host: not unique on its own.
8. **Sizes:** the userinfo string is 256 bytes in all (128 per key and value), too small for the 3 wires of a profile; a client command may be
   up to 2048 characters (engine `MAX_CMD_LINE`), so a profile (3 x 79 + overhead, about 260 characters) fits one command.
9. **Gun game** (P15cz): the loadout is never used and the B change is refused (`ModeForbids`).

## Goal

A player in a game can switch to another of his saved loadout profiles from the in-game loadout screen: the profile name is shown at the top
with a **Change** button beside it. He may do it **twice per map** (L1); after the second change the button is greyed out and the **server**
refuses any further profile change, whatever the client sends. Why: the player picks a profile before he knows the map, the teams or the game
play; a couple of changes let him adapt without turning the loadout into a free-for-all swap.

## Reading of the request

- **"Load out profile"** = one of the player's saved profiles (the thing with a name and 3 loadout tabs), not a loadout tab. Switching between
  tabs 1-3 of the profile in use stays as today (Use now, the 10 m / weapon-used rule) and is never counted (L4).
- **"when he joins the game (or map changed)"** = the count starts fresh when he joins and at every map change; read as the definition of
  "per game" (L1). The profile he connects with is not a change (L3).
- **"twice per game"** = 2 accepted changes per map (L1, L2).
- **"When he presses B ... at top ... a button next to it named Change"** = the in-game loadout screen gains, in its top bar, the profile name
  and a Change button (L6, L7).
- **"server will not allow him"** = the server is the judge: it keeps the player's profile (its 3 loadouts) and the count, refuses a change
  beyond the limit, and refuses a loadout that is not one of his profile's 3 (the bypass of fact 6) (L10).

## Questions and recommended defaults (for the human)

Each question has a recommended default (**bold**). "Approved" accepts every default.

- **L1. What is "one game"?** **One map load**: the count resets at every map change (the end-of-match vote, `changelevel`, a server restart);
  a new round of a round mode (bomb defuse, hostage, Ghost, Zombie) does not reset it. *Alternative:* one connection (never resets while he
  stays connected, even across map changes).
- **L2. How many changes?** **2 per map, a constant (`tf_loadout_lock::kChangesPerMap`), changed only by the human; no host setting.**
  *Alternative:* a host cvar `tf_loadout_profile_changes` (default 2, 0 = never, a Create Server row).
- **L3. Is the profile he joins with a change?** **No.** The profile selected when he connects (or the one his client re-sends after a map change)
  is registered for free; only a switch to a different profile in the game counts. *Alternative:* the first pick counts too (then only 1 real
  change is left).
- **L4. Do the tabs 1-3 of the profile in use count?** **No.** Use now / the 1-2-3 keys between the 3 loadouts of the registered profile stay
  free and unlimited (same 10 m / weapon-used rule as today).
- **L5. Reconnecting must not reset the count.** **The count and the registered profile are kept per player for the map, keyed by the engine
  auth id plus the IP address (port removed); a player who leaves and comes back on the same map gets them back.** On a LAN (every auth id
  `ID_LAN`) two players connected at the same time from one IP (two game instances on one PC) get separate entries (the second is keyed by slot
  too), so they never share a count. If he comes back with a different profile selected, that counts as a change when he has one left; with none
  left the server keeps his old profile and he is told so (L12).
- **L6. What does Change open?** **A list of his saved profiles** (up to 10) over the screen: the profile in use marked "In use", a profile with an
  invalid loadout greyed with its reason (the P15bv.5 rule); a click asks "Change to <name>? You have N changes left on this map." with Yes / No;
  Yes sends the profile to the server. The profiles are not editable in game (the read-only rule of 2026-12-09 stays: no New, Rename, Delete,
  catalogue). The button reads **"Change (2 left)"**, **"Change (1 left)"**, and **"Change (0 left)"** greyed with the hint "No profile changes
  left on this map".
- **L7. When can he press Change, and B?** **B keeps today's gate** (opens the screen only when the loadout change is allowed: alive, in the 10 m
  spawn area, no weapon used), so B shows the Change button while he is near his spawn; **the same screen opened from Esc -> Loadouts (any time
  in a game, dead too) also shows the Change button**, so he can change profile while dead or far from the spawn for his next spawn.
  *Alternative:* B always opens the screen in a game (reverses the human's 2026-12-09 "B does nothing when locked").
- **L8. When does the new profile take effect?** **Like Use now:** the profile's selected tab is used at once when the B verdict is Allowed (he is
  re-equipped), otherwise at his next spawn. The change is counted in both cases (the profile changed). The screen then shows the new profile's
  3 tabs; the tabs work as today.
- **L9. Which profile shows at the top, and what is saved?** **The profile in use** (the one the server registered). An accepted change also
  selects that profile in his file (saved), so his next game starts with it; a refused change changes nothing locally.
- **L10. What does the server refuse?** **A change when 0 are left** (`TFLOADOUT profile refuse why=no-changes-left`); a profile with an invalid
  loadout (the P15bv.5 rule on each of the 3 wires; refused with the reason, no kick, no count); **any loadout (`_tfl` or `tf_loadout_apply`)
  that is not one of the 3 loadouts of his registered profile: ignored, his current loadout kept** (`why=not-in-profile`; no kick: it is a valid
  loadout, just not his). The same profile again is not a change (no count). A change is a different set of loadouts, whatever the name: a
  renamed copy of the profile in use is not a change, the same name with other contents is.
- **L11. What does the server know of the profile?** **Only its 3 loadout wires and the selected tab** (client command
  `tf_loadout_profile`); **the profile name stays on his machine** (never sent, never logged, never shown to other players). The screen finds the
  name by matching the server's tag of the registered loadouts against his local profiles.
- **L12. Reconnect with 0 left and another profile selected (or the file edited outside the game).** **The server keeps the registered profile
  and equips it; the screen shows the in-use profile's name when a local profile still matches, else "Previous profile (locked on this map)",
  and Change (0 left) greyed.**
- **L13. Single-player.** **Same rule in single-player (the SP/MP parity rule): 2 changes per map load; an SP level change (a transition) and a
  loaded save are a new map load and reset it.** *Alternative:* no limit in single-player (no opponent to exploit it).
- **L14. Gun game (the loadout is not used).** **The Change button is greyed with "Loadouts are not used in Gun game"; no change, no count.** The
  count resets at the next map anyway. Every other game play (Default with every mission, Team Deathmatch, Free For All, Ghost, Zombie including
  a zombie player, classic) allows it; the per-mode weapon rules (hostage Rebel ban, Ghost bans, as_ VIP ban, fy_ / aim_ melee only) still apply
  to the new profile's loadout at equip as today.
- **L15. Chat notes (P15co.4).** **A change applied at once sends today's "applied" notes** (him "You now use Loadout N: ...", his teammates
  "<name> changed loadout: <primary and secondary>"); **a change kept for the next spawn tells only him "Profile changed (N changes left on this
  map). Its Loadout N will be used at your next spawn"**; a refused change only him, with the reason. The profile name is never in a note.
  Enemies get nothing (as today).
- **L16. Old clients (built before P15da).** **An old client never registers a profile: the server keeps today's behaviour for it (any valid
  `_tfl`, no limit) and logs `TFLOADOUT profile legacy player=`** (`tf_version.h` is not changed; the human updates every client). A current
  client always registers, so the lock applies to it. *Alternative:* the server locks a non-registering client to the first loadout it used (an
  old client could then never change tab).

Other behaviour recorded as following from the defaults (no question): bots are unaffected (they never register, never change); the P15bv.5
connect check and kick for an invalid `_tfl` stay; the menu's pre-join profile editing (main menu) is unchanged and unlimited; a profile change
never drops, refunds or moves an ammo pack beyond what the new loadout says (packs belong to the loadout).

## Decisions (final, 2027-01-01, approved by the human)

The human answered "Approve" to the set below. Status: **17 of 17 resolved.** Where a decision differs from the question's default or from
the architecture sketch below, the decision wins.

- [x] **L1. One game** = one map load (the count resets at every map change: the vote, `changelevel`, a server restart; a new round does not
  reset it). Default, approved.
- [x] **L2. How many:** 2 per map, a constant changed only by the human; no host setting. Default, approved.
- [x] **L3. The profile he joins with** (or re-sends after a map change) is registered free; only a switch to a different profile counts.
  Default, approved.
- [x] **L4. Tabs 1-3** of the profile in use are never counted (Use now / the 1-2-3 keys keep today's gate). Default, approved.
- [x] **L5. Reconnecting** on the same map keeps the count and the registered profile (engine auth id + IP without port; two players from one IP
  at the same time kept apart); coming back with another profile selected counts as a change when one is left, else L12. Default, approved.
- [x] **L6. Change opens** a list of his saved profiles (the one in use marked "In use", an invalid one greyed with its reason); a pick asks for
  confirmation (Yes / No, see L17); profiles are not editable in game; the button reads "Change (2 left)", "Change (1 left)", "Change (0 left)"
  greyed with "No profile changes left on this map". Default, approved.
- [x] **L7. B and the Change button - CHANGED from the default.** **B always opens the loadout screen in a game** (alive or dead, anywhere, any
  game play). This **REPLACES the human's 2026-12-09 rule** that B does nothing when the loadout cannot be changed. Editing / re-equipping with
  the current profile's loadouts (Use now, tabs) still follows today's gate (alive, within 10 m of the spawn point, no weapon used since the
  spawn; otherwise kept for the next spawn as today). The Change button is usable any time he has changes left (dead too); the change applies
  at once when that gate allows it, otherwise at his next spawn (L8). Esc -> Loadouts shows the same screen.
- [x] **L8. Taking effect:** like Use now: the new profile's selected loadout is equipped at once when the gate allows, else at his next spawn;
  the change is counted in both cases. Default, approved.
- [x] **L9. Shown and saved:** the top bar shows the profile in use (the one the server registered); an accepted change also selects that
  profile in his saved file; a refused change changes nothing locally. Default, approved.
- [x] **L10. Server refusals:** a change with 0 left; a profile with an invalid loadout (reason shown, no kick, not counted); any loadout that is
  not one of the 3 of his registered profile (ignored, current loadout kept, no kick). The same profile again is not a change; a change is a
  different set of loadouts, whatever the name. Default, approved.
- [x] **L11. What the server knows:** only the 3 loadouts and the selected tab; the profile name never leaves his machine (never sent, logged or
  shown to others). Default, approved.
- [x] **L12. Reconnect with 0 left and another profile** (or the file edited outside the game): the server keeps and equips the registered
  profile; the screen shows its name when a local profile still matches, else "Previous profile (locked on this map)", and Change (0 left)
  greyed. Default, approved.
- [x] **L13. Single-player:** the same rule (SP/MP parity): 2 changes per map load; a level transition and a loaded save are a new map load and
  reset it. Default, approved.
- [x] **L14. Gun game:** Change greyed with "Loadouts are not used in Gun game"; no change, no count. Every other game play allows it; the
  per-mode weapon rules still apply to the new loadout at equip. Default, approved.
- [x] **L15. Chat notes:** a change applied at once sends today's "applied" notes (him and his teammates); a change kept for the next spawn tells
  only him "Profile changed (N changes left on this map). Its Loadout N will be used at your next spawn"; a refusal only him, with the reason;
  never the profile name; enemies nothing. Default, approved.
- [x] **L16. Old clients:** never register; the server keeps today's behaviour for them (no limit) and logs it; `tf_version.h` unchanged.
  Default, approved.
- [x] **L17. ADDITION (human 2027-01-01): the confirm box previews the target profile.** The Change confirm box reads "Change to <name>? N
  changes left on this map" and lists the target profile's 3 loadouts (Loadout 1 / 2 / 3, each with its primary and secondary, and so on), so
  he does not spend a change on the wrong profile. Yes / No as in L6.

**Clarifications confirmed by the human 2027-01-01 ("yes to both"), found by the architect in the task descriptions and applied to them:**

- C1 (task 90 AC17): the server also sends the 3 registered loadouts to the client (message `TFLoadSet`), not only the changes left and the
  result, so the screen can show "Previous profile (locked on this map)" after a game restart.
- C2 (task 90 AC14): the legacy-client line `TFLOADOUT profile legacy` is logged once, 10 s after the player's first spawn with no
  registration.
- C3 (task 90 AC1): the first (joining) registration is stored as sent, even if a loadout is invalid; an invalid loadout still goes through
  today's connect refusal / kick when it is used.
- C4 (task 91 edge case): the client registers once per map, so a reconnect with 0 changes left is refused once, not at every respawn.
- C5 (task 91 AC9): "Same profile" is not a server refusal; it is a separate outcome that counts nothing (task 90 AC3).
- C6 (task 92 AC11): only `TACTICAL_FORCE.md` states the 2026-12-09 B rule (CLAUDE.md and the agent wiring blocks do not), so it is rewritten
  there only.
- Test change (task 91): `TestLoadoutBKey` is deleted and replaced by `TestBOpensScreen` (`ShouldOpenOnB` -> `BOpensScreen(inGame)`), as L7
  requires.

Other behaviour following from the defaults (no question, unchanged): bots are unaffected; the P15bv.5 connect check and kick for an invalid
`_tfl` stay; the main-menu profile editing before joining is unchanged and unlimited; a profile change never drops, refunds or moves an ammo
pack beyond what the new loadout says.

## Architecture sketch (for judging; the per-task designs come after the answers)

> Note 2027-01-01 (product owner): written before the answers. L7 is now "B always opens the screen"; the menu section below must read it that
> way, and the confirm box carries the L17 preview.

### Pure rule (shared: client, server, menu) - `game_shared/tf_loadout_lock.{h,cpp}` (new)

- `kChangesPerMap = 2`; `struct ProfileSet { char wires[3][80]; int selected; }`; `unsigned SetTag( const ProfileSet & )` (FNV-1a of the 3
  wires, folded to 16 bits, never 0, like `WireTag`); `bool InSet( const ProfileSet &, const char *wire )`.
- `enum class ChangeVerdict { Registered, Same, Changed, NoChangesLeft, Invalid, ModeForbids, Malformed }` and
  `ChangeVerdict DecideProfile( const Entry &e, const ProfileSet &req, bool modeAllows, const Validity v[3] )`: first registration ->
  Registered (free); equal set -> Same; mode forbids (Gun game) -> ModeForbids; any invalid wire -> Invalid; 0 left -> NoChangesLeft; else
  Changed (count + 1).
- `int ChangesLeft( const Entry & )`; `IdentityKey( authId, address, slot, bool keyInUse )` (auth id + IP without port; slot added on a clash).
- The screen texts: `ChangeButtonLabel( left, modeForbids )`, `ProfileStatusText( verdict )`.

### Server - `server/tf_loadout_lock_server.{h,cpp}` (new) and `server/tf_loadout_server.cpp` (changed)

- A per-map table `identity -> Entry { ProfileSet registered; bool hasSet; int changes; }`, cleared at map load (`ServerActivate`; a single-player
  level change and a loaded save are map loads); a player's `PlayerState` points at his entry (found at `ClientPutInServer`).
- Client command **`tf_loadout_profile <v> "<wire1>" "<wire2>" "<wire3>" <selected 1-3>`** (handled in `tf_loadout_server::ClientCommand`):
  parse, validate each wire (`Validate`), `DecideProfile`; Registered / Changed -> store the set, make the selected wire the player's loadout
  and, when the B verdict is Allowed, re-equip (`Equip( pl, "profile" )`), else keep it for the next spawn; the chat notes of L15; reply.
- **The lock:** `OnUserInfo` and `Apply` ignore a wire that is not `InSet` of a registered entry (keep the current one; `why=not-in-profile`);
  a client with no registration keeps today's path (legacy, L16).
- **New user message `TFLoadProf`** (4 bytes: changes left, event Status / Registered / Changed / Refused, reason, and a short set tag) sent
  after every `tf_loadout_profile` and at the first spawn of each map; never sent to a client that did not register (an old client does not
  know the message).
- Logs (both builds): `TFLOADOUT profile register|change|same|refuse player= id= left= tag= why= applied=now|next-spawn`,
  `TFLOADOUT profile lock player= src=userinfo|apply why=not-in-profile`, `TFLOADOUT profile legacy player=`, `TFLOADOUT profile reset map=`.

### Client - `client/tf_loadout_client.cpp` (changed)

- After the profile file is read (HUD init) and at every new map (VidInit, after the server's first `TFLoadout`), send `tf_loadout_profile` with
  the selected profile's 3 wires (built by `tf_loadout_profile::WireForLoadout`).
- Hook `TFLoadProf` into a cvar `tf_loadout_profile_state = "<left> <event> <sequence> <reason> <tag>"` (the menu DLL reads cvars, as it does
  `tf_loadout_state`). On an accepted change, select that profile in the store and save the file (the menu asks through a client command
  `tf_loadout_profile_change <profile index>`, so one DLL owns the send).

### Menu - `menu/tf_loadout_menu.{h,cpp}` (changed)

- In game: the top bar shows the in-use profile's name (found by the set tag, L12) and the **Change (N left)** button; the picker list of L6
  with the confirm box; greyed states (0 left, Gun game, waiting for the server); the in-use profile's tabs below as today.
- `tf_dev_loadoutmenu change-open | change-pick <n> | change-confirm | change-state` (test build) call the same handlers and log
  `TFMENU profile-change ...` and the `TFMENUSTATE` line gains `profile=<in-use index> left=<n> change=<enabled|disabled why>`.

### Tests and evidence (test build; short, "go faster")

- Client `tf_loadout_selftest`: `TestProfileLockDecide` (every verdict and the order), `TestProfileSetTag`, `TestProfileInSet`,
  `TestProfileIdentityKey` (LAN clash, loopback, reconnect), `TestProfileChangeLabel`; existing tests: **none changed** (to be confirmed in the
  per-task designs).
- Server `tf_test_loadout <client#> profile-register | profile-change | profile-same | profile-limit | profile-invalid | profile-lock-userinfo |
  profile-lock-apply | profile-now | profile-next-spawn | profile-reconnect | profile-mapchange | profile-gungame | profile-legacy | profile-bot`,
  each in **single-player and multiplayer** where it applies.
- Evidence: an MP listen server with a second game instance (`TF_INSTANCE`, scratch `TF_LOADOUT_DIR` for both): two changes, the third refused,
  the button greyed (screenshot), `setinfo _tfl` to another profile's loadout ignored, reconnect keeps 0 left, a map change resets to 2; a
  single-player run (two changes, the third refused, a level change resets); Gun game greyed; one real-build smoke.

## Proposed task split (after the human's answers)

| # | Id | Task | Depends on |
|---|---|---|---|
| 90 | F71 (P15da.1) | The server keeps the profile: the pure rule `tf_loadout_lock`, the per-map identity table, `tf_loadout_profile` registration and change with the count of 2, the lock on `_tfl` / apply, `TFLoadProf`, the chat notes of L15, legacy clients, logs, self-tests and `tf_test_loadout profile-*` stages (SP and MP) | none |
| 91 | F72 (P15da.2) | The Change button on the in-game loadout screen: the client sends the profile at join / map change and on Change, the state cvar, the top-bar name and "Change (N left)", the profile picker and confirm, the greyed states, saving the accepted profile, `tf_dev_loadoutmenu change-*` | 90 |
| 92 | F73 (P15da.3) | Acceptance (MP two instances, reconnect, map change, single-player, Gun game, one real-build smoke) and documents (CLAUDE.md and the three agent wiring blocks: a loadout bullet; `TACTICAL_FORCE.md` "Loadouts: changing the profile in a game (P15da)") | 90, 91 |

PrimeXT only (no mainui fork change: the screen is ours in `menu/`); one hl PR per task bumps `game/primext`.
