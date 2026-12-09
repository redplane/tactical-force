# P15aq: inventory loadouts (profiles of 3 loadouts, set up in the menu, chosen in game with B, given by the server at spawn) (goal)

Status: **APPROVED** by the human 2026-12-09 (answers relayed by the coordinator; every assumption not overridden by an
answer was approved). All 14 open questions resolved (Q1-Q14). Remaining questions that came out of the answers are
listed at the end ("Still open after the answers"); none blocks the architect, each has a stated assumption.
OQ-A answered by the human 2026-12-09: every bomb-defuse round start re-equips every human player with their loadout.
Feature entry: `features.md` (P15aq, F15aq.1-F15aq.3). Tasks: `p15aq1-loadout-server-equip/`,
`p15aq2-loadout-profiles-menu/`, `p15aq3-loadout-ingame-change/`.

(This goal sits in its own folder, not at the sprint root, because the sprint has no shared `goal.md` and other
tasks of the week are in flight. P15aq is the next free ID after P15ap, the Scout.)

## The human's requirement (2026-12-09, lightly cleaned up)

> In the game launcher, I want a UI for building my inventory.
> I can have 3 inventory slots, where:
> - In each slot I can carry 1 primary weapon, 1 secondary weapon, 1 explosive grenade and 1 flashbang.
> - When I join a server, I can submit that inventory to the server. When I join the game, the server gives me the
>   weapons I chose before, depending on the game mode.
> - Refer to the image: I want 2 sections, 1 for the inventory slots and 1 for the weapons in the game that I can
>   choose to put into an inventory slot. The selection must be remembered, so when I join the game in future I
>   receive what I chose before.

Reference image: a CrossFire inventory screen, **for layout only** (never copy its art, names or branding).
Left panel: the loadout, with numbered loadout tabs (the human wants 3) and one row per slot (primary, secondary,
melee, then a row of small grenade slots), each row with the weapon's picture, name and a "remove" button. Right
panel: the catalogue, with category/filter buttons (All, Primary, Secondary, Melee, Grenade) and a grid of weapon
cards (picture, name, class badge such as RIFLE, a details button); a card shows a "Loadout N" badge when that
weapon is already in loadout N.

## Goal

A player keeps one or more **profiles** on their machine; each profile holds **3 loadouts** (each: one primary, one
secondary, one explosive grenade, one flashbang, plus a melee slot that is shown but cannot be filled yet). The
player sets them up in the game's menu, selects a profile before joining a game, and the selected loadout is sent to
the server. The server strips whatever the player carries and gives exactly that loadout, with a full carry of
ammo, at spawn and when a new game starts, in every game mode, in single-player and multiplayer alike. Shortly after
spawning (before using any weapon and within 10 m of the spawn point) the player can press **B** to change the loadout and
receive the new one at once. The outcome: a player starts every match with the weapons they chose, remembered
between sessions, instead of today's fixed HK USP.

Why: today every player (single-player and multiplayer) spawns with only the HK USP and 100 spare rounds; bots roll a
random primary; there is no buy menu and no money. The 14 primaries, 3 secondaries and 2 grenades the mod now has
can only be reached by map pick-ups or console `give`.

## What the code already answers (facts, not questions)

- **There is no game launcher today.** The mod is started with the engine's stock `xash3d.exe`
  (`scripts\run.bat`; PrimeXT's own launcher is built with `BUILD_GAME_LAUNCHER=OFF`, and it is only a tiny exe that
  loads the engine, with no UI). The main menu is the engine's stock menu library (`menu.dll`, built from the engine
  submodule's `3rdparty/mainui`). The mod's client has VGUI support enabled (`internal_vgui_support 1` in
  `gameinfo.txt`) and draws its own HUD screens. The B key is not bound by the mod today.
- **Weapons that exist** (what the catalogue offers):
  - Primary (14): AK-47, AR-10, AUG A1, AWP, Dragunov, FAMAS G2, M3, M4A1, MAC-10, MP7, P90, Scout, SG 552, XM1014.
  - Secondary (3): HK USP, Colt Python, Glock 17.
  - Grenades (2): M61 (explosive, grenade slot 1, carry up to 2) and the flashbang (grenade slot 2, carry up to 2).
  - Melee: the game has a Melee slot rule but **no melee weapon**.
  - Equipment: the C4, which the bomb-defuse mode hands to one Rebel; it is not a player choice.
  - Test-build-only dev weapons exist and never appear in the real game's catalogue.
- **How weapons are handed out today:** every spawn (SP and MP) gives the default loadout (HK USP + 100 rounds);
  bomb-defuse round survivors keep what they carry (no top-up; P15aq changes this for human players, see OQ-A); bots get a random primary at spawn and at each round;
  maps place weapons as pick-ups (`armoury_entity`); there is no buy menu and no money (P15f).
- **Game modes:** Classic (the only mode in single-player; also in MP), Bomb defuse (rounds, teams), Team deathmatch,
  Free-for-all (MP only).
- **Binding project rules:** SP/MP parity (every gameplay rule the same in both, tested in both, including the
  non-trivial case); bots are multiplayer only (exception to parity); test build vs real game; no Valve/CS content
  committed; the server is the authority on what a player carries.

## Scope (approved)

In scope:

- **Profiles and loadouts on the player's machine.** The player creates profiles; each profile has 3 loadouts and
  remembers which of the 3 is selected. Everything survives a restart of the game. One set of profiles per Windows
  user, used for every server (Q10).
- **A two-panel loadout screen in the game's menu** (Q1): left, the 3 loadouts of the current profile (tabs 1-3)
  with the slots of the selected loadout (primary, secondary, melee (locked), explosive grenade, flashbang) and a
  remove button per filled slot; right, the catalogue of real-game weapons with filter buttons by slot and a mark on
  each weapon already in a loadout. A weapon goes only into a slot of its own kind. The player selects a profile
  before joining a game.
- **Delivery to the server:** on joining, the selected loadout of the selected profile is sent to the server, which
  checks it (only real-game weapons, each in its own slot, at most one per slot; anything else is dropped from the
  loadout, not trusted).
- **Equipping:** at spawn and when a new game starts, in every game mode, the server strips everything the player
  carries (removed, never dropped on the ground) and gives the loadout with a full carry of ammo. An empty loadout
  or an empty slot is allowed and gives nothing (no USP default). A player with no profile gets nothing.
- **In-game change with B** (Q1, Q6): pressing B opens the loadout change screen; a change is accepted only when the
  game mode allows it, the player has not used a weapon since spawning (OQ-C), and the player is no more than 10 m (393.7 u)
  from their spawn point. An accepted change strips and gives the new loadout at once. In game the screen only
  chooses which of the 3 loadouts to use: the loadout contents and the profiles are read-only there (no Remove,
  no placing weapons); they are edited only in the menu before joining (Q6, 2026-12-09).
- Single-player and multiplayer behave the same (Q5). Bots are not affected (Q9). NPCs are unchanged.

Out of scope:

- Choosing a melee weapon (the slot is shown, locked); a knife or any melee weapon (a separate future task).
- Buying, money, prices, unlocks, weapon levels or durability (the "repair" button and the "+6" counts in the
  image), skins, characters/models tab, VIP, shop.
- More than 3 loadouts per profile; profiles stored on a server or shared between machines.
- A server option to turn loadouts off or to limit them (Q4: every mode applies the loadout).
- Weapon pictures, class badges and a details view on the catalogue cards (Q11: the approved assumption is name,
  filters and the in-loadout mark; pictures may be a later task).
- Changes to bots and NPCs.

## Human decision: the engine may be edited for this feature (2026-12-09)

The human chose (Q1) to **edit Xash3D** so the game has an option to set up the loadout. This overrides, for this
feature only, the project rule "Never edit the engine submodule" (CLAUDE.md and the "Project wiring" blocks of the
agents). Notes for the architect:

- Keep the engine change as small as possible (for example only the engine's menu side or its VGUI side); the game
  code (PrimeXT) does everything it can.
- The engine submodule points at upstream FWGS today. Editing it likely needs a fork with the same flow as PrimeXT
  (fork repo, `tf/<slug>` branch, PR, tag, then a gitlink bump in `hl`); the architect decides and documents it.
- When the work lands, `CLAUDE.md` ("Never edit the engine submodule", the stack line) and the "Project wiring —
  hl" block of every agent under `.claude/agents/` must be updated to describe the engine exception and its fork
  flow. The product-owner does not edit those files; the task that lands the engine change does it.

## Open questions (all resolved)

- [x] **Q1. Where is "the launcher"?**
  - **Answer (human, 2026-12-09):** edit Xash3D so the game has an option (in its menu) to set up the loadout. In
    game, pressing **B** opens the loadout change screen. A change is allowed only if the game mode allows it, the
    player has not attacked since spawning, and the player is no more than 10 m (393.7 u) from their spawn point.
    Engine edit approved for this feature (see the section above).
- [x] **Q2. Melee.**
  - **Answer:** add a melee slot to the loadout UI, but the player cannot choose a melee weapon for now (the slot is
    shown, locked and empty).
- [x] **Q3. Grenade slots.**
  - **Answer:** 2 fixed slots for now: explosive = M61, flash = flashbang. (How many: see Q8, a full carry: 2 each.)
- [x] **Q4. Game modes.**
  - **Answer:** every game mode applies the loadout. The player's weapons are reset to the chosen loadout when a new
    game starts. An empty loadout is allowed: a player who selected nothing spawns with nothing. No server option to
    turn loadouts off or limit them. (What "a new game" means in bomb defuse: answered under OQ-A: every round.)
- [x] **Q5. Single-player.**
  - **Answer:** yes, the loadout applies in single-player too (SP/MP parity).
- [x] **Q6. Choosing the active loadout during a match.**
  - **Answer:** allowed with B as long as the player has not attacked and has not moved more than 10 m from where
    they spawned (the same rule as Q1). Assumption approved: the change applies at once.
  - **Answer (human, 2026-12-09), the in-game screen is read-only for loadout contents:** "In the in-game menu,
    there will be no Remove button, player can only remove the inventory when he is in the game launcher, when he
    joins the game, he cannot change anything in the selected loadout." Meaning: in game (B) the player only
    chooses **which** of the 3 loadouts of their selected profile to use. There is no Remove button and weapons
    cannot be placed from the catalogue (the catalogue is hidden or disabled in game). Adding and removing weapons
    and managing profiles happen only in the menu before joining (P15aq.2). The choice applies at once when the
    change rules hold (mode allows it, no weapon used since the spawn (OQ-C), within 10 m of the spawn point, alive);
    otherwise it waits for the next spawn. This replaces any earlier text saying edits made in game are saved.
- [x] **Q7. Empty loadout and empty slots.**
  - **Answer:** an empty slot is allowed and gives nothing. By default the game gives the player nothing: this
    replaces the HK USP default for every human player. A brand-new player with no profile spawns with nothing.
- [x] **Q8. Ammo.**
  - **Answer:** a full carry for every weapon (a full magazine and the full reserve the weapon's ammo type allows;
    each grenade type at its carry limit, 2 M61 and 2 flashbangs).
- [x] **Q9. Bots and NPCs.**
  - **Answer:** the loadout does not apply to bots; they keep receiving weapons as today. NPCs unchanged (assumption
    approved).
- [x] **Q10. Storage scope.**
  - **Answer:** the player creates **profiles**; each profile has 3 loadouts; the player selects a profile before
    joining a server. Profiles are kept per Windows user on the player's machine and used for every server
    (assumption approved).
- [x] **Q11. Catalogue look.**
  - **Answer:** approved as assumed: the weapon name, filter buttons by slot (All, Primary, Secondary, Melee,
    Grenade) and a mark on a weapon that is already in loadout N. Pictures, class badges and a details view are not
    required now. How a weapon is put into a slot (click a card, click then a slot, or drag and drop) was not
    specified; any of them is acceptable as long as it works with the mouse alone.
- [x] **Q12. Same weapon in several loadouts.**
  - **Answer:** approved as assumed: yes.
- [x] **Q13. Joining a server that does not know a weapon.**
  - **Answer:** approved as assumed: that slot is empty, and the player is told which weapon was not given.
- [x] **Q14. Pick-ups and drops.**
  - **Answer:** approved as assumed: nothing changes (drop, pick-up, death drop work as today).
- [x] **Extra rule (human, 2026-12-09):** when the player receives a loadout (at spawn, at a new game, or after a
  change with B), their current weapons are **stripped** (removed), never dropped on the ground.

## Still open after the answers (non-blocking; each has an assumption the tasks use until the human says otherwise)

- [x] **OQ-A. Bomb defuse: "new game" = each round, or only a new match/map?** (The earlier assumption, "a new
  match/map; survivors keep what they carry between rounds", is withdrawn.)
  - **Answer (human, 2026-12-09):** "No, player will not keep the weapon they picked up, the weapon will be given
    based on the inventory he selects." Meaning, consistent with answer Q4 (weapons are reset to the chosen loadout):
    at **every** bomb-defuse round start (round 1 and every later round), every human player, survivor or not, is
    stripped (removed, never dropped) and given exactly their selected loadout with a full carry. Weapons picked up
    during a round are gone at the next round. This replaces today's survivor-keeps rule (P15f) for human players;
    bots keep today's behaviour; the mode still hands out the C4 (OQ-D unchanged). Single-player has no rounds, so
    this rule exists in multiplayer bomb defuse only (it is the same per-spawn / per-new-game rule SP already gets;
    not a parity gap).
- [ ] **OQ-B. Which modes allow the B change?** Assumption: every mode allows it (the 10 m and weapon-use rules
  still apply). The human may name a mode that forbids it, or a time limit (for example only in the first seconds
  of a bomb-defuse round).
- [x] **OQ-C. What counts as "attacked"?** (The earlier assumption, "only a shot, a throw or a C4 plant; a pin,
  a reload or a weapon switch do not count", is withdrawn.)
  - **Answer (human, 2026-12-09):** "As long as the weapon is triggered like reload, mid-throw, ..., the load out
    cannot be changed anymore." Meaning: the lock is any weapon use, not only an attack. Once the player has made
    any weapon act since their last spawn, the in-game loadout change (B) is locked until the next spawn. Acts that
    lock: a shot or a dry-fire click, a reload (started, even if not finished or cancelled), pulling a grenade pin,
    a throw, a C4 plant attempt, scoping / zooming, a fire-mode switch. The lock is a latch: it stays on after the
    act ends (a finished reload, a pin put back) until the next spawn; the old "refused while a pin is pulled"
    condition is now part of this latch. The screen's status reads, for example, "Locked: you have used a weapon".
    The round-start re-equip (P15aq.1) is unaffected: a round start strips and re-equips even mid-reload or
    mid-throw.
  - **Assumption the human may correct:** switching weapons (draw / holster, including the first draw after the
    spawn), moving, looking, jumping, crouching and taking damage do **not** lock; scoping / zooming and the
    fire-mode switch **do** lock.
- [ ] **OQ-D. The C4 when stripping.** Assumption: the C4 the bomb-defuse mode gave the player is mode equipment,
  not part of the loadout: it is kept through a strip.
- [ ] **OQ-E. Single-player level change and saved games.** Assumption: a level change inside a campaign and loading
  a saved game are not "a new game": the player keeps what they carry. Starting a new game or a new map from the
  menu (or the console `map`) gives the loadout.
- [ ] **OQ-F. Profiles.** Assumption: up to 10 profiles, each with a name the player types (1-24 characters,
  unique), create / rename / delete; the last selected profile is preselected next time; the profile cannot be
  switched in a match (B only chooses among the 3 loadouts of the profile selected at join; it edits nothing, Q6).
- [ ] **OQ-G. Smaller B-screen details** (written into P15aq.1 / P15aq.3 as assumptions): B is the default key and
  can be rebound; the screen is read-only for loadout contents (human, 2026-12-09, see Q6: no Remove, no placing
  weapons, only the choice of loadout 1-3); when an immediate change is refused the screen still opens and the
  chosen loadout number is kept for the next spawn and saved as the profile's selected loadout (assumption); a change
  does not reset the spawn point or the weapon-use lock (a second change is allowed under the same rule); after any
  equip the primary is in hand, else the secondary, else a grenade.
