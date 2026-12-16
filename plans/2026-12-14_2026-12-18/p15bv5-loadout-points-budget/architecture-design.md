# P15bv.5: Loadout point budget, points bar, invalid profiles, server refusal: architecture design

- **Task:** P15bv.5 (`plans/2026-12-14_2026-12-18/p15bv5-loadout-points-budget/`). Feature: F15bv.4.
- **Depends on:** P15bv.1, P15bv.2, P15bv.4 (catalogue scroll, armour rows and wire v2, grenade counts and wire v3). P15bv.3 is independent.
- **Branches:** fork `tf/p15bv5-loadout-points-budget` from the latest `tf-base-N`, PR into `master`, tag `tf-base-N+1`; hl `features/p15bv5-loadout-points-budget` (gitlink, plan, evidence, the convention line of D12). No mainui, engine or content change (unless Q-SPNEW is answered "block New Game in the menu", see D10).
- **Status: CONFIRMED 2026-12-16** (the human answered "use the defaults": Q-KICKLATER yes, Q-PROFILE any invalid loadout, Q-SPNEW the menu does not block, `kLowPointsLeft` = 2). Formerly: BLOCKED, awaiting human confirmation of (a) the existing tests that must change (section 6.2), (b) the red threshold `kLowPointsLeft = 2` (flagged as asked), (c) open questions **Q-KICKLATER** (default: a mid-game change to an invalid loadout also disconnects), **Q-PROFILE** (default: a profile is invalid when any of its 3 loadouts is), **Q-SPNEW** (default: single-player New Game is not blocked by the menu; the server rule refuses it with the message), (d) the convention line of D12.
- **Author:** architect agent, 2026-12-16. No production code.

## 1. Goal

Each loadout costs at most 10 points; the menu enforces and shows it with a points bar, blocks starting or joining with an invalid profile, and the server refuses a client whose loadout is invalid.

## 2. Decisions

| # | Point | Decision |
|---|---|---|
| D1 | Cost in the catalogue | `Choice` gains `int cost` (points per item; per grenade for grenade rows). Values (human, 2026-12-16): ak47 5, ar10 6, auga1 5, awp 6, ballisticshield 4, dragunov 5, famasg2 4, galil 4, m3 4, m4a1 4, mac10 2, mp5navy 3, mp7 3, p90 3, scout 5, sg552 4, ump45 3, xm1014 5; hkusp 2, coltpython 5, glock17 2, deagle 4, fiveseven 3, tmp 5; knife 0; m61 2, flashbang 2; kevlar 2, assaultsuit 3. `constexpr int kBudget = 10;` |
| D2 | Loadout cost | `int LoadoutCost( const Loadout & )` = sum over filled slots of `cost x count` (count 1 for non-grenades, P15bv.4). The melee slot filled by default (knife) costs 0. |
| D3 | One validity rule | `Validity Validate( const Parsed & )` (pure, used by the server, the menu and the client): the first problem in this order: `Malformed` (any `Malformed`), `Rejected` (any reject: unknown, wrong slot, not choosable, bad count, with the slot and token), `OverBudget` (cost > 10, with the cost). An empty wire (no profile) is valid. A missing melee entry is valid (the server gives the knife, cost 0). An item banned by the as_ VIP rule is **valid** (the ban is about the map, not the loadout; the server just does not give it). `ValidityText` gives the one-line reason ("Loadout over 10 points (12)", "Grenade count must be 1 to 10 (flash: 12)", "Unknown item in the primary slot (xyz)", "Damaged loadout value"). |
| D4 | Server at connect | New `tf_loadout_server::CheckConnect( edict_t *, char reason[128] )`, called in `ClientConnect` right after `tf_handshake_server::CheckConnect` (same pattern): bots (`FL_FAKECLIENT`) pass; it reads `_tfl` from the info buffer, `ParseWire` + `Validate`; invalid -> `false` with the reason "Tactical Force: your loadout is not valid: <ValidityText>. Fix it in Multiplayer > Loadouts." (<= 127 characters) and a `TFLOADOUT refuse name="<n>" why=<kind> detail="<text>"` line; the engine disconnects the client and shows the reason. The human's "kicks him" is met at the earliest point (he never enters the game). |
| D5 | Server later (Q-KICKLATER) | Default: `OnUserInfo` with source "userinfo" (a change while connected) that is invalid disconnects him with the same reason (`SERVER_COMMAND( "kick #<userid> \"<reason>\"\n" )`; the developer confirms the FWGS `kick` argument form and falls back to a console print + plain kick), logged `TFLOADOUT kick player=<n> why=<kind>`. Without this, a changed userinfo after connect would bypass D4. A legitimate player never reaches it: the menu does not push an invalid wire (D9). Test build only: cvar `tf_dev_loadout_kick` (1 default; 0 = log `would-kick` and keep the old reject-and-skip behaviour) so the existing reject / malformed stages can still run on the host. |
| D6 | Spawn path | Unchanged apart from D4 / D5: a valid loadout is given as today. (`noticePending` notices stay for the test-build `tf_dev_loadout_kick 0` path.) |
| D7 | Menu: placing | New pure profile op `TryPlace( Store &, int loadout, const char *classname, Slot *placed, int *costAfter )` -> `PlaceResult` gains `OverBudget`: computes the loadout's cost with the item placed (replacing that slot's item, count 1 for a grenade) and refuses above 10. `StepGrenadeCount` (P15bv.4) gains `CountResult::OverBudget` for "+". `PlaceWeapon` stays the raw op (existing tests keep using it). The screen calls `TryPlace`; the refusal text: "Not enough points: <name> costs <c>, <left> left". Remove and "-" always work. |
| D8 | Menu: points bar | Pre-join and in game, in the left panel band reserved by P15bv.2 (x `kRowX`, y 504, w `kRowW`, h 24): a dark track (`Graphite()`), a fill of width `kRowW x clamp( left, 0, 10 ) / 10` from the left, colour `Good()` while `left > kLowPointsLeft`, `Warn()` (red) at or below it and when over budget; the number of points left centred over the bar ("7 points left"; over budget: "2 points over", red, bar empty). `kLowPointsLeft = 2` (`tf_loadout_choice`, flagged for the human). Each catalogue card's kind line shows the cost: "Primary - 5 pts", grenades "Explosive - 2 pts each". |
| D9 | Profile validity | `ProfileValidity( const Profile & )` -> the first invalid loadout (index) and its `Validity`, from `Validate( ParseWire( wire of that loadout ))`, so the menu applies exactly the server's rule. Q-PROFILE default: all 3 loadouts must be valid (in game the B tabs switch between them, and an invalid one would be refused by D5). An unknown stored class name is left out of the wire (today's rule) and does not make the profile invalid. In game, the screen refuses selecting an invalid tab ("Loadout 2 is not valid: ... Fix it outside a game") and never pushes its wire. |
| D10 | Blocking start / join | New menu helper `menu/tf_loadout_gate.{h,cpp}`: `bool LoadoutGateOk( char *why, int size )` reads the profile file fresh (`LoadFile`), takes the selected profile (no profile = OK: knife only), runs `ProfileValidity`. Called by: Create server's Start (`tf_create_server_menu.cpp`, before it builds the `map` command), Join server's Join and its direct-connect path (`tf_join_server_menu.cpp`, before `connect`). Refused -> the screen's status line: "Your profile <p> has an invalid loadout (Loadout <n>: <ValidityText>). Fix it in Loadouts." and `TFMENU gate refused ...`. Q-SPNEW: single-player New Game is mainui's own screen; default: not blocked in the menu, the server's D4 refuses the local client with the message. If the human wants the menu to block it too, the developer checks whether `ModHooks` can intercept New Game; otherwise it is a mainui fork PR (`tf-menu-base`). |
| D11 | Wire `_tfl` push | `CTFLoadoutMenu::PushWire` (and the client DLL's start-up push in `client/tf_loadout_client.cpp`) pushes the selected loadout's wire as today; an invalid one is still pushed pre-join (so the server's message explains a console `connect`), never by the in-game tab switch (D9). |
| D12 | Convention | Add to the "New weapon -> add a loadout catalogue row" convention (`CLAUDE.md` and the three agent wiring blocks): "the row carries its point cost, named by the human (P15bv.5); `TestLoadoutCosts` pins every cost". Applied only after the human confirms. |

## 3. Contract

`game_shared/tf_loadout_choice.h` (on top of P15bv.4):

```
struct Choice { const char *classname; const char *token; Slot slot; const char *displayName; int cost; };
constexpr int kBudget = 10;
constexpr int kLowPointsLeft = 2;		// the bar turns red at or below this many points left (flagged for the human)
int LoadoutCost( const Loadout &l );
enum class ValidityKind : unsigned char { Valid = 0, Malformed, Rejected, OverBudget };
struct Validity { ValidityKind kind; int cost; Slot slot; Reject reject; char token[kMaxTokenLength + 1]; Malformed malformed; };
Validity Validate( const Parsed &p );
int ValidityText( const Validity &v, char *out, int size );	// the one-line reason; "" for Valid
const char *ValidityKindName( ValidityKind k );		// "valid", "malformed", "rejected", "over-budget"
```

`game_shared/tf_loadout_profile.h`:

```
enum class PlaceResult { Placed, NotChoosable, NoProfile, OverBudget };
PlaceResult TryPlace( Store &s, int loadout, const char *classname, tf_loadout_choice::Slot *placed, int *costAfter );
enum class CountResult { Set, NoProfile, NotGrenadeSlot, Empty, OutOfRange, OverBudget };
int LoadoutCost( const Loadout &l );					// via the wire (unknown names cost nothing)
struct ProfileCheck { int loadout; tf_loadout_choice::Validity validity; };	// loadout -1 = every loadout valid
ProfileCheck ProfileValidity( const Profile &p );
std::string WireForLoadout( const Profile &p, int loadout );
```

`server/tf_loadout_server.h`: `bool CheckConnect( edict_t *e, char reason[128] );` and (test build) `void RegisterKickCvar( void );`.

`menu/tf_loadout_gate.h`: `bool LoadoutGateOk( char *why, int size );`.

## 4. Database / API / Environment variables

None (the profile file is unchanged in shape; `TF_LOADOUT_DIR` is still used by evidence runs). Test-build cvar `tf_dev_loadout_kick` (D5), registered only under `TF_DEV_TESTS`.

## 5. SP / MP

One rule (`Validate`) for the server in both games and for the menu. Evidence covers: SP start with a valid profile, SP start with an invalid one (refused with the message, Q-SPNEW default), MP listen host blocked by Create server, a second client refused at connect.

## 6. Tests to define

### 6.1 New tests

`client/tf_loadout_selftest.cpp`:
- `TestLoadoutCosts()`: every row's cost equals the human's table (D1, all 29 rows by token); knife 0; no negative cost; `kBudget == 10`.
- `TestLoadoutCostSum()`: AK-47 + HK USP + knife + M61 x1 = 9; + Flashbang x1 = 11; M61 x5 = 10; AWP + Desert Eagle = 10; an empty loadout 0; Kevlar + Helmet 3.
- `TestLoadoutValidate()`: valid (10 exactly), over budget (11), empty wire valid, missing melee valid, malformed (too long, fields, version) -> Malformed, unknown / wrong slot / not choosable / bad count -> Rejected with the slot, the order of D3 (a malformed and over-budget wire reports Malformed), a VIP-banned item valid; `ValidityText` for each kind fits 127 characters with the prefix of D4.
- `TestLoadoutTryPlace()`: placing within budget, a replacement that frees points (AWP 6 -> MAC-10 2 with 4 left elsewhere), a refused placement leaves the store unchanged and reports `costAfter`, `StepGrenadeCount` "+" over budget refused, "-" always works.
- `TestLoadoutProfileValidity()`: a profile with loadout 2 at 12 points -> loadout 1 (0-based), OverBudget 12; all valid -> -1; a stored count 12 -> Rejected bad-count; an unknown stored class -> still valid.
- `TestLoadoutPointsBar()` (pure helper `BarFill( int left, int width )` and `BarIsLow( int left )` in `tf_loadout_choice`): width at 10, 5, 0, -2 left; red at 2, 1, 0, -1; not red at 3.

`server/tf_loadout_test.cpp` new stages (test build): `budget-ok` (a 10-point wire equips), `budget-over-kick` (with `tf_dev_loadout_kick 1` on a second client: the client is disconnected and the `TFLOADOUT kick` line says over-budget), `budget-connect-refuse` (a scripted connect of a second client whose `_tfl` is over budget: `TFLOADOUT refuse`), `budget-bot` (a bot is never checked). Each logs `pass=<0|1>`.

Menu (`tf_dev_loadoutmenu`, test build): new actions `points` (prints the bar state: left, fill, red), `gate` (runs `LoadoutGateOk`), and the existing `place` / `count` now report `refused over-budget`; `tf_dev_createserver start` and `tf_dev_joinserver join` print `refused gate` with an invalid profile.

### 6.2 Existing tests that must change (BLOCKED until the human confirms)

| Test | Why |
|---|---|
| `client/tf_loadout_selftest.cpp` `TestLoadoutCatalogue` | the `Choice` aggregate gains `cost`; the row checks add it (counts unchanged) |
| `server/tf_loadout_test.cpp`: every stage that sends an over-budget wire to the host (for example `1,ak47,glock17,,m61,flashbang` = 11 points) | the host would be disconnected: the wires are cut to valid ones (for example the flashbang removed) where the stage tests something else; the reject / malformed / spam stages run with `tf_dev_loadout_kick 0` and keep their expectations |
| `server/tf_loadout_test.cpp` stages `reject`, `malformed`, `knife-rejected`, `knife-malformed` | they expect the player to stay and get the knife; under the real rule he is refused: they run with `tf_dev_loadout_kick 0`, and new stages check the refusal |
| `server/tf_vip_test.cpp` (2 wire literals) and any other `tf_test_*` that sets `_tfl` | the same: valid wires or `tf_dev_loadout_kick 0` |
| evidence scripts / scratch profiles used by other tasks' runs | a scratch profile over 10 points now blocks Create / Join: the developer lists the ones found |

The client self-tests that use `PlaceWeapon` (`TestLoadoutProfileOps`, `TestLoadoutMenuModelFlow`) are **not** changed: `PlaceWeapon` stays the raw operation (D7).

### 6.3 Evidence

Test build, `TF_LOADOUT_DIR` set: self-tests green; screenshots of the points bar at 10, 5 and 2 points left (red) and over budget (an old-format scratch profile with 12 points), a refused click with its status line, a card with its cost, Create server Start refused, Join refused; MP: a second client with an over-budget `_tfl` refused at connect (its disconnect message on screen); SP: a valid start, and the Q-SPNEW behaviour; a bot-filled MP game runs (bots not checked). Real build: SP and MP smoke with a valid profile, and one refused connect.

## 7. Files to change

| File | Change |
|---|---|
| `game/primext/game_shared/tf_loadout_choice.{h,cpp}` | D1 to D3, D8 helpers |
| `game/primext/game_shared/tf_loadout_profile.{h,cpp}` | D7, D9 |
| `game/primext/server/client.cpp`, `server/tf_loadout_server.{h,cpp}` | D4, D5 |
| `game/primext/menu/tf_loadout_menu.{h,cpp}`, `menu/tf_menu_style.h` | D7 to D9, D11 |
| `game/primext/menu/tf_loadout_gate.{h,cpp}` (new), `menu/tf_create_server_menu.cpp`, `menu/tf_join_server_menu.cpp`, the menu's source list | D10 |
| tests of 6.1 / 6.2 | |
| `CLAUDE.md`, `.claude/agents/*.md` (hl), `game/primext/TACTICAL_FORCE.md` | D12, the budget documentation |
| `plans/.../p15bv5-loadout-points-budget/implementation-plan.md` | the developer's plan |

## 8. Done when

Clean x64 real and test builds, new and changed tests pass, the SP / MP evidence and real-build smoke runs are in the PR, fork PR merged and tagged, hl PR bumps the gitlink and carries the convention line.

## Resolved questions (human, 2026-12-16)

- **Q-KICKLATER:** yes, a player whose loadout becomes invalid while connected is kicked too.
- **Q-PROFILE:** a profile is invalid if any of its 3 loadouts is invalid.
- **Q-SPNEW:** the menu does not block single-player New Game; the server check refuses it with a message instead.
- **Red threshold:** `kLowPointsLeft` = 2.
