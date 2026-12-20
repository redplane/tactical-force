# P15ca.21: Create server "Auto kick bot when real player joins": architecture design

- **Task:** P15ca.21 (`plans/2026-12-14_2026-12-18/p15ca21-bot-auto-kick/`). Feature F15ca.21 (not in `features.md`; `description.txt` by the architect from the human's request of 2026-12-20, no product-owner pass).
- **Depends on:** none. Builds on P15o (`tf_bot::QuotaInput` / `Decide`, `tf_bot_keep_slot`), P15ax.4 / P15bs.1 / P15bs.2 (the Create server form, `tf_create_server::PlanGame`), P15ca.15 (`tf_spectate_mode` is the last setting), P15ca.16 (`QuotaInput::playersRebel / playersSf`, the Team row, `kRowH` 48).
- **Branches:** fork `tf/p15ca21-bot-auto-kick` from the latest `tf-base-N` (today **`tf-base-294`**; rebase if P15ca.20 tags first); hl `features/p15ca21-bot-auto-kick` from `main`. Expected tag: the next `tf-base-N+1`.
- **Status: READY after the human approves this revision.** The human answered Q1, Q2, Q3 and Q5 on 2026-12-20 and approved the `TestPlanGame` change (7.2). Q4 was not asked: the architect's default is used and stays open to change (section 10). Revision 2 (2026-12-20) records the answers; the menu (section 4) changed from a greyed to a **hidden** box (Q2).
- **Author:** architect agent, 2026-12-20. No production code.

## The human's request (2026-12-20, verbatim)

> "For now, I fill the server with bot, when a new player (real) joins the server, bots are kicked. I want that:
> - In Create server screen, I want a checkbox under Fill server with bot (by default, it will be checked) and the text must be: Auto kick bot when real player joins.
> When a real player joins and server has bot, a bot will be kicked to let that player join."

## The human's answers (2026-12-20, through the coordinator)

- **Q1:** never kick when unchecked (the joiner takes the free slot; when the server is full the engine refuses the next human; a leaving human's slot stays free, no bot added).
- **Q2:** the box row is **hidden**, not greyed, while "Fill with bots" is off.
- **Q3:** no team balancing when unchecked.
- **Q4:** not asked; the architect's default (count connecting humans in both settings) applies and remains changeable.
- **Q5:** new cvar `tf_bot_auto_kick`; the `TestPlanGame` change from 7 to 8 settings is approved.

## Goal

A server setting `tf_bot_auto_kick` (default 1, today's behaviour) decides whether a joining human makes a bot leave; the Create server form sets it from a new checkbox "Auto kick bot when real player joins" under "Fill with bots", checked by default.

## 1. What happens today (verified in the code at `tf-base-294`)

- Create server with "Fill with bots" sets `maxplayers = Players`, `tf_bot_quota_mode fill`, `tf_bot_quota = Players` (`game_shared/tf_create_server.cpp`, `PlanGame`, lines 432-433); `tf_bot_keep_slot` stays at its default 1.
- `tf_bot::Wanted` (fill): `quota - humans`, capped at `maxPlayers - keepSlot - humans`. So the server holds `Players - 1 - humans` bots and always keeps one slot free; every human who comes in takes that free slot and, within a second, the quota loop (`tf_bot_manager::Frame`, `KickOne( pick, "quota" )`) kicks one bot, from the team with more players (P15ca.16), to free a slot again. Normal mode has the same cap, so it also kicks when the server is full.
- A human is counted only once he has spawned (`Count()` walks `UTIL_PlayerByIndex`, which is null before `ClientPutInServer`). Two side effects: the kick comes after the joiner has loaded, and after every map change (the engine drops the bots, the humans come back) the quota at +2 s adds bots for humans who have not spawned yet, then kicks them again as the humans arrive.
- No other code path kicks a bot by itself (`tf_bot_kick` is typed; the loadout kick skips bots).

**Checked = exactly this.** The new work is the unchecked case, the checkbox, and the connecting-human count (section 3.3), which the unchecked case needs.

## 2. Configuration

### 2.1 New server cvar (both builds)

| Item | Value |
|---|---|
| Name | `tf_bot_auto_kick` |
| Registered | `server/bot/tf_bot_manager.cpp`, `cvar_t tf_bot_auto_kick = { "tf_bot_auto_kick", "1", FCVAR_SERVER };`, `CVAR_REGISTER` beside `tf_bot_keep_slot` in `RegisterCvars` |
| Values | `0` off, anything else on (read as `tf_bot_auto_kick.value != 0.0f`) |
| Default | `1` (today's behaviour; a dedicated server, an old `server.cfg` and the console see no change) |
| Read by | `Input()` in the manager, every quota step (once per second); no latch, a change applies at the next step |
| Persistence | not archived (as every `tf_bot_*`); the Create server form sets it on every start (2.2) |

Why a separate cvar and not a third `tf_bot_quota_mode` value (Q5, chosen by the human): the two are orthogonal (normal mode also kicks a bot when a human takes the last kept slot), a boolean is self-describing on a dedicated server, and `tf_bot_quota_mode` keeps its two documented values.

### 2.2 Create server plan (`game_shared/tf_create_server.{h,cpp}`)

- `GameForm` gains `bool autoKickBots = true;` **appended after `spectate`** (existing aggregate initialisers stop before it and get `true`).
- `GamePlan` gains `bool autoKickBots;` appended at the end; `PlanGame` sets it to `f.autoKickBots` when `f.fillBots`, else `true`.
- `PlanGame` pushes **`{ "tf_bot_auto_kick", plan.autoKickBots ? "1" : "0" }` right after `tf_bot_quota`**, before `tf_bot_difficulty`; `tf_spectate_mode` stays last (P15ca.15). With "Fill with bots" off the value is always `1` (the default), whatever the hidden box's remembered tick: the box is not shown, quota 0 adds no bot anyway, and a server never inherits a stale `0` from an earlier start (also if the console later sets a quota).
- Default play order becomes: `tf_mode, tf_rounds_target, mp_roundtime, tf_bot_quota_mode, tf_bot_quota, tf_bot_auto_kick, tf_bot_difficulty, tf_spectate_mode` (8).

### 2.3 Menu-saved cvar

`ui_tf_cs_botkick`, registered in `_Init` beside `ui_tf_cs_bots`: `EngFuncs::CvarRegister( "ui_tf_cs_botkick", "1", FCVAR_ARCHIVE );`. Default `"1"` so a host who never saw the box gets it checked. `LoadSaved` reads it (`atoi(...) != 0`), `SaveChoices` writes `"1"` / `"0"`. The box keeps and saves its tick while hidden, so ticking "Fill with bots" again shows it with the host's last choice.

No environment variable, no database, no network message.

## 3. Quota logic

### 3.1 Pure rule (`game_shared/bot/tf_bot_quota.{h,cpp}`, engine-free)

`QuotaInput` gains **one field appended at the end**: `bool noAutoKick;` (named negatively on purpose: the zero value, which every existing aggregate initialiser and `QuotaInput in = {}` produce, is today's behaviour, so no existing test changes). `QuotaStep` gains `int held;` appended at the end (0 unless the rule withheld removals).

New function `int Kept( const QuotaInput &in );`: the most bots the quota tolerates **without counting humans**: `0` when `maxPlayers <= 1` or `!multiplayerRules`; else `clamp( quota, 0, maxPlayers - Keep( in ))` in both modes.

`Decide` change (only the `want < bots` branch):

```
want = Wanted( in )                      // unchanged
want > bots  -> add as today (FreeSlots), unchanged in both settings
want < bots:
    autoKick (noAutoKick false)  -> remove = bots - want            (today)
    noAutoKick                   -> remove = max( 0, bots - Kept( in ))
                                    held   = ( bots - want ) - remove
    removeTeam: today's rule, only when remove > 0
```

Meaning with `noAutoKick`: humans never push a bot out; a bot still goes when the quota itself asks for fewer (the operator lowers `tf_bot_quota`, sets it to 0, or `maxplayers` shrinks below the bots). Adding is unchanged, so a bot is added only while a slot is free beyond the kept one; when a human leaves, his slot becomes the kept slot and no bot is added. In fill mode a lowered quota leaves up to `humans` bots above the fill target (hysteresis: `Wanted <= bots <= Kept`); documented, not a defect.

### 3.2 Behaviour on the Create server defaults (Players 8, keep slot 1, fill)

| Situation | Checked (`tf_bot_auto_kick 1`) | Unchecked (`0`) |
|---|---|---|
| Host alone | 6 bots, 1 slot free | same |
| 2nd human joins (takes the free slot) | 1 bot kicked (5 bots), 1 slot free again | no kick: 6 bots, server full (8/8) |
| 3rd human tries to join | gets the free slot, 1 more bot kicked | refused by the engine ("Server is full") until someone leaves |
| A human leaves | 1 bot added back | no bot added: his slot becomes the free (kept) slot |
| Map change | bots re-added for the humans expected back (3.3), no add-then-kick churn | same; the server stays as full as before the change |

Team balance: unchanged rules. The joiner's team comes from P15ca.16 (Auto balances; an explicit choice may leave the teams uneven by up to the number of explicit choosers). Checked kicks from the team with more players (P15ca.16). Unchecked moves or kicks no bot to rebalance (Q3, the human's answer).

### 3.3 Count connecting humans (manager; needed by the unchecked case, applied to both; Q4 default, not yet confirmed by the human)

Problem: a human who holds an engine slot but has not spawned is not counted, so the quota can add a bot into the kept slot (after a map change, or a slow host), and unchecked then never gives that slot back: the server would stay full for the whole map.

Rule (pure helper in `tf_bot_quota.{h,cpp}`, state kept by the manager):

```cpp
namespace tf_bot
{
constexpr float kPendingHumanTimeout = 300.0f;	// a connecting human who never spawns (dropped while loading: the engine calls ClientDisconnect only for a spawned client) stops counting after this
constexpr float kReturnWindow = 60.0f;		// after a level start, the humans of the last level are expected back for this long
// the humans the quota counts: spawned + connecting (not expired); during the return window at least the humans the last level ended with
int HumansForQuota( int spawned, int connecting, int expectedBack, float sinceLevelStart );
struct PendingHumans
{
	float since[33];					// 0 = no connecting human in this slot (index = entity index 1..32)
	void Clear( void );
	void Connect( int slot, float now );		// ClientConnect of a human (also a reconnect at a map change)
	void Done( int slot );				// ClientPutInServer or ClientDisconnect
	int Count( float now ) const;		// slots with 0 < now - since <= kPendingHumanTimeout
};
}
```

`HumansForQuota = max( spawned + connecting, sinceLevelStart < kReturnWindow ? expectedBack : 0 )`.

Manager wiring (`server/bot/tf_bot_manager.{h,cpp}`, `server/client.cpp`):

- New `void tf_bot_manager::OnClientConnect( edict_t *e );`: called in `ClientConnect` of `server/client.cpp` **after** `g_pGameRules->ClientConnected` returned TRUE (a refused client is not counted); ignores an edict with `FL_FAKECLIENT` (the manager's own `ClientConnect` call for a bot); otherwise `g_pending.Connect( ENTINDEX( e ), gpGlobals->time )`.
- New `void tf_bot_manager::OnPutInServer( edict_t *e );`: called first in `ClientPutInServer`: `g_pending.Done( index )`.
- `OnDisconnect` (exists): also `g_pending.Done( index )`.
- `LevelEnd` (ServerDeactivate): `g_expectedBack = spawned humans + connecting humans` of the level ending, then `g_pending.Clear()`. Clearing at the level **end**, not the start, keeps the `ClientConnect` that the engine calls for each returning client on its `new` (engine `SV_New_f`, every server load) once the next level is up.
- `Count()` gains `pendingHumans` (not per team); `Input()` sets `in.humans = tf_bot::HumansForQuota( c.humans, c.pendingHumans, g_expectedBack, gpGlobals->time - g_levelAt )`; `playersRebel / playersSf` stay spawned-only (a connecting human has no team yet); `in.noAutoKick = tf_bot_auto_kick.value == 0.0f`.
- `SyncQuota` (fill) uses the same human count, so a `tf_bot_add` / `tf_bot_kick` during someone's connection does not shift the quota by one.
- Checked-mode effect: the bot for a joiner is kicked when he connects (while he loads), not after he spawns; after a map change no bot is added and kicked again. Same count, earlier and without churn.

Residual limit (documented): a dedicated server whose returning clients take longer than `kReturnWindow` to send `new` is counted from their `new` on; until then the counts of the last level stand in for them, so nothing changes unless the level ended with a different human count than the one that comes back.

### 3.4 Logs (both builds, `ALERT( at_console, ... )`)

- The two existing `TFBOT quota want=%d have=%d humans=%d mode=%s` lines gain ` autokick=%d` at the end (no script parses them; checked with a grep of `scripts/` and the fork).
- New, once per change of the `(humans, bots)` pair: `TFBOT quota hold bots=%d humans=%d want=%d kept=%d why=autokick-off` when `st.held > 0`.
- New: `TFBOT pending connect slot=%d` / `TFBOT pending done slot=%d why=<spawn|drop>` / `TFBOT pending expired slot=%d`, and at a level start with `g_expectedBack > 0`: `TFBOT quota expect-back humans=%d window=60`.

## 4. Menu (PrimeXT `menu/tf_create_server_menu.cpp`; no mainui_cpp edit)

The form already hides controls with `QMF_HIDDEN` (`ApplyRows`: the A/B slots), and mainui neither draws nor focuses a hidden item, so the fork `redplane/mainui_cpp` is not touched. Moving an item at run time is `SetRect` followed by the item's `VidInit()` (mainui `CMenuBaseItem::VidInit` = `CalcPosition` + `CalcSizes`, `controls/BaseItem.cpp`), which is public; no mainui change.

- Member `CMenuCheckBox botKick;`, `botKick.szName = "Auto kick bot when real player joins";` (exactly this text), `botKick.bChecked = true;`, no `onChanged` (read at Start).
- **Shown (Fill on), 12 rows:** Room 0, Game play 1, Map 2, Team 3, A 4, B 5, Spectate 6, Bots ("Fill with bots") 7, **auto-kick box 8**, Bot difficulty 9, Players 10, Password 11. The box row has no left label (it belongs to the Bots row); the box sits at `kCtlX` like the Fill box (36 x 36, its text follows).
- **Hidden (Fill off), 11 rows:** the box gets `QMF_HIDDEN` and the rows below **move up one** (Bot difficulty 8, Players 9, Password 10: today's places), so no empty gap is left where the box was. Ticking or unticking "Fill with bots" moves exactly these three rows (and their labels `lblDiff`, `lblPlayers`, `lblPassword`); the rows above never move.
- **Row height:** 12 rows at `kRowH` 48 end at 210 + 11 x 48 + 36 = 774, below the 768 virtual height, so **`kRowH` 48 -> 44 is still needed** for the shown state (210 + 11 x 44 + 36 = 730; 8 px between 36-px controls). It stays 44 in both states, so toggling Fill moves only the three rows below the box and the rest of the form keeps its place. Judged by screenshot.
- **One layout function:** new private `void ApplyBotRows( void );` sets the box visible / hidden from `bots.bChecked`, then the rects of `botDiff`, `players`, `password` and the three labels from `int below = bots.bChecked ? 9 : 8;` (rows `below`, `below + 1`, `below + 2`) and calls `VidInit()` on each moved item. `_VidInit` places rows 0-7 as today (with 44) and ends with `ApplyBotRows()`; `OnBots()` calls `ApplyBotRows()` after its Bot difficulty greying (unchanged: Bot difficulty is still greyed, not hidden, when Fill is off). If Bot difficulty's list is open when the rows move, it is closed first (`botDiff.MenuClose()`, as `OnBots` already does).
- **Draw order:** `AddItem( botKick )` right after `AddItem( bots )`, so the Spectate list (row 6, opens down over rows 7-9) draws over it.
- **Start:** `f.autoKickBots = botKick.bChecked;` (the remembered tick; `PlanGame` sends `1` anyway when Fill is off, 2.2); `SaveChoices` writes `ui_tf_cs_botkick`; `LoadSaved` reads it, then `OnBots()` (already called there) applies show / hide and the layout.
- **Log:** `TFCREATE start ...` gains ` botkick=<on|off|hidden>` after `bots=` (`hidden` when Fill is off). `TFCREATESTATE` (dev `state`) gains ` botkick=<on|off|hidden> botdiffrow=<8|9>` after `bots=`: `hidden` iff the item has `QMF_HIDDEN`, `botdiffrow` the row Bot difficulty is actually placed at (computed from its rect: `( y - kFirstY ) / kRowH`), so a log pins both the hiding and the move up.
- **Dev hook (test build, `tf_create_server_menu::Dev`):** `botkick <0|1>` (`SetBotKick( bool )`) sets the tick also while hidden (answers `ok`, the state then shows `botkick=hidden` until Fill is on, then the set value); `click botkick` in `DevClick` (centre of the box, as `bots`) answers `refused hidden` while the box is hidden (a real click cannot reach it) and clicks it otherwise; `bots <0|1>` (exists) shows / hides it through `OnBots`.
- Header comment of the file: the row list gains "Auto kick bot when real player joins (only with Fill with bots)".

## 5. Contract (signatures)

```cpp
// game_shared/bot/tf_bot_quota.h
struct QuotaInput { /* existing fields unchanged */ int playersRebel, playersSf; bool noAutoKick; };	// P15ca.21: true = a human never pushes a bot out (tf_bot_auto_kick 0)
struct QuotaStep { int add; int remove; int removeTeam; int held; };	// held: removals the auto-kick-off rule withheld (log only)
int Kept( const QuotaInput &in );	// the most bots tolerated without counting humans: clamp( quota, 0, maxPlayers - keepSlot ); 0 single-player / maxPlayers <= 1
int HumansForQuota( int spawned, int connecting, int expectedBack, float sinceLevelStart );
struct PendingHumans { float since[33]; void Clear( void ); void Connect( int slot, float now ); void Done( int slot ); int Count( float now ) const; };
constexpr float kPendingHumanTimeout = 300.0f, kReturnWindow = 60.0f;

// server/bot/tf_bot_manager.h
void OnClientConnect( edict_t *e );	// ClientConnect, after the rules accepted: a human starts counting for the quota
void OnPutInServer( edict_t *e );	// ClientPutInServer, first

// game_shared/tf_create_server.h
struct GameForm { /* existing */ Spectate spectate = kDefaultSpectate; bool autoKickBots = true; };
struct GamePlan { /* existing */ Spectate spectate; std::vector<Setting> settings; bool autoKickBots; };	// true whenever fillBots is false

// menu/tf_create_server_menu.cpp, class CTFCreateServerMenu
CMenuCheckBox botKick;			// "Auto kick bot when real player joins", hidden while bots.bChecked is false
void SetBotKick( bool on );		// test build hook and LoadSaved; works while hidden
void ApplyBotRows( void );		// private: show / hide botKick, place Bot difficulty / Players / Password at rows 9-11 (shown) or 8-10 (hidden)
```

`Decide`, `Wanted`, `FreeSlots` keep their signatures. `QuotaStep s = { 0, 0, 0 }` inside `Decide` becomes `{ 0, 0, 0, 0 }`.

## 6. Files to create / change (fork unless noted)

| File | Change |
|---|---|
| `game_shared/bot/tf_bot_quota.{h,cpp}` | 3.1, 3.3 pure parts |
| `server/bot/tf_bot_manager.{h,cpp}` | cvar, `Input`, `Count`, `SyncQuota`, `OnClientConnect`, `OnPutInServer`, `OnDisconnect`, `LevelEnd`, logs |
| `server/client.cpp` | `ClientConnect` (after the rules accepted), `ClientPutInServer` (first) |
| `game_shared/tf_create_server.{h,cpp}` | 2.2 |
| `menu/tf_create_server_menu.cpp` | section 4 |
| `client/tf_bot_selftest.cpp` | new `TestBotQuotaAutoKick`, `TestPendingHumans` (7.1), called from `BotSelfTest_f` |
| `client/tf_create_server_selftest.cpp` | new `TestAutoKickSetting` (7.1); `TestPlanGame` changed (7.2) |
| `TACTICAL_FORCE.md` | bot settings line ~1427 (`tf_bot_auto_kick`, connecting humans), Create server OK line ~1957 (setting order, `botkick=`), a short "Auto kick (P15ca.21)" paragraph |
| hl: `README.md` (Create server paragraph ~286), this folder, `implementation-plan.md`, `evidence/` | |

No CMake change (no new source file).

## 7. Tests (test build only, `#ifdef TF_DEV_TESTS` as the existing suites)

### 7.1 New

`client/tf_bot_selftest.cpp`, `TestBotQuotaAutoKick` (new helper `QK( ..., bool noAutoKick )`; `Q` untouched):
- Fill 8, keep 1: 1 human 6 bots -> nothing in both; 2 humans 6 bots -> checked remove 1 (held 0), unchecked remove 0 held 1; 1 human 5 bots -> add 1 in both (a leaving human, checked) and unchecked 2 humans 6 bots after one leaves (1 human 6 bots) -> nothing (no add into the kept slot).
- Unchecked still removes for the quota: quota 0 with 4 bots -> remove 4; quota 3 normal with 6 bots -> remove 3; `maxPlayers` 4 with 6 bots -> remove down to 3.
- Unchecked never adds beyond `FreeSlots` (full server -> add 0).
- `removeTeam` set only when `remove > 0`; the P15ca.16 team rule unchanged when it removes.
- `Kept`: clamps (negative quota 0, quota above `maxPlayers - keep`, keep clamped 0..4), 0 for single-player and `maxPlayers <= 1`.
- Single-player sweep: `noAutoKick` true and false give add 0, remove 0, held 0 for every combination (as the existing sweep).
- `HumansForQuota`: spawned + connecting; the return-window floor applies before 60 s and not at 60 s or later; the floor never lowers the count.

`TestPendingHumans`: `Connect` / `Done` / `Count`; a slot reconnecting refreshes its time; expiry at exactly `kPendingHumanTimeout` (still counted) and just after (not); slot 0 and slot 33 ignored; `Clear`.

`client/tf_create_server_selftest.cpp`, `TestAutoKickSetting`:
- Fill on, box on -> `tf_bot_auto_kick 1`; fill on, box off -> `0`; fill off with the (hidden) box off -> `1`; fill off with the box on -> `1`; `GamePlan::autoKickBots` matches.
- For all three game plays: the setting sits right after `tf_bot_quota` and before `tf_bot_difficulty`; `tf_spectate_mode` is still last.
- A `GameForm` aggregate initialised without the new field gives `autoKickBots == true`.

Server smoke (test build, in the evidence run, not a new command): the `TFBOT` lines of 3.4 are the assertions (see 8).

### 7.2 Existing tests that must change (approved by the human, 2026-12-20)

- `client/tf_create_server_selftest.cpp`, `TestPlanGame`, lines 256-258: `p.settings.size() == 7` and the 7-name order list become **8** with `"tf_bot_auto_kick"` inserted after `"tf_bot_quota"`. Why: `PlanGame` must always set the new cvar so a server never keeps a stale value. Nothing else in that test changes.

No other existing test changes: `QuotaInput` / `QuotaStep` / `GameForm` fields are appended with zero / `true` defaults that keep today's results; `TestSpectate`'s "last setting" checks still hold.

## 8. Evidence plan (test build, own worktree dist, never the human's `dist\x64`)

Environment for every run: `TF_EXPECT_KIND=test`, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR=<worktree>\.tools\loadout`, `TF_INSTANCE` for the second and third client; launched with `scripts\run.bat` (1600x900).

1. Screenshots of Create server (1600x900), each with its `TFCREATESTATE` line: Fill on with the box checked (default; box under Fill with bots, all 12 rows on screen, `botkick=on botdiffrow=9`); Fill on, box unchecked (`botkick=off`); Fill off (no box, Bot difficulty greyed directly under Fill with bots, no gap, `botkick=hidden botdiffrow=8`); Fill on again (box back with its remembered tick); the Spectate list open over the box; `click botkick` while hidden answers `refused hidden`. Then Start with Fill off and the box unticked: `TFCREATE start ... bots=off botkick=hidden` and `tf_bot_auto_kick` reads `1` on the server.
2. Checked, Default play, `de_dust2_cz`, Players 4, Fill on: host + 2 bots; second client joins -> `TFBOT pending connect`, `TFBOT kick ... why=quota` before his spawn, 2 humans + 1 bot; he leaves -> a bot is added back.
3. Unchecked, same map: host + 2 bots; second client joins -> `TFBOT quota hold ... why=autokick-off`, no kick, 2 humans + 2 bots (4/4); a third client is refused "Server is full"; the second leaves -> no bot added, the third can now join.
4. Map change (map vote or `changelevel`) in both settings: no add-then-kick churn (`expect-back` line; bot counts before and after equal).
5. Console `tf_bot_auto_kick 0` on a server started with the box checked takes effect at the next join (dedicated-style use); `tf_bot_quota 0` still removes every bot with the box unchecked.
6. TDM (`Players 8`) with the box unchecked: teams as P15ca.16 assigns, no bot moved.
7. `tf_bot_selftest` and `tf_create_server_selftest` pass (counts in `evidence/`).
8. Single-player smoke (no `TFBOT` quota activity) and a real-build smoke run (`scripts\smoke-map.bat`, quiet `engine.log`, no `Host_Error`).

## 9. Single-player / multiplayer

Bots are multiplayer only (human decision 2026-12-03, an accepted exception to SP/MP parity). Under the single-player rules `Decide` and `Kept` return nothing, the pending count is harmless (one human), and the Create server form is multiplayer only. Nothing changes in single-player; the smoke run shows it.

## 10. Questions (resolved 2026-12-20 unless marked)

- **Q1 - What "unchecked" means. RESOLVED (human: as recommended).** A joining human never makes a bot leave; he takes the free (kept) slot; once the server is full the engine refuses the next human ("Server is full") until someone leaves; a leaving human's slot stays free, no bot fills it (sections 3.1, 3.2).
- **Q2 - Box when "Fill with bots" is off. RESOLVED (human: hidden, not the recommended greyed).** The row is hidden and the rows below move up; `PlanGame` sends `1` (sections 2.2, 4).
- **Q3 - Team balance when unchecked. RESOLVED (human: no balancing).** No bot is moved or kicked to rebalance (3.2).
- **Q4 - Connecting humans counted for the quota, also when checked. DEFAULT, not asked; the human may still change it.** Applied in both settings (3.3): the joiner's bot goes while he loads and no add-then-kick churn after a map change. The alternative (count at connect only when unchecked, checked keeps counting at spawn exactly as today) would be a one-line choice in `Input()` (`HumansForQuota` used only when `noAutoKick`), with the checked evidence of 8.2 and 8.4 adjusted.
- **Q5 - Setting shape. RESOLVED (human: new cvar `tf_bot_auto_kick`).** The `TestPlanGame` change (7.2) is approved.

## Done when

`scripts\build-game.bat x64 test` and `scripts\build-game.bat` build cleanly; `tf_bot_selftest`, `tf_create_server_selftest` and every existing suite pass; the evidence of section 8 is in `evidence/`; fork PR merged into `master` and tagged; the hl PR bumps the `game/primext` gitlink and updates `README.md`.
