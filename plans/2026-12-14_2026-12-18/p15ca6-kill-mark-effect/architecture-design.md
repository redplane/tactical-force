# P15ca.6: kill mark effect: architecture design

- **Task:** P15ca.6 (`plans/2026-12-14_2026-12-18/p15ca6-kill-mark-effect/`). Feature: F15ca.6.
- **Depends on:** none open (P15h's HUD image path is the template).
- **Branches:** fork `tf/p15ca6-kill-mark-effect`, hl `features/p15ca6-kill-mark-effect`. Stack position 4th (`tf-base-274`), right after P15ca.1 (both edit `scripts\import-dev-assets.bat` and `README.md`), see `../p15ca-execution.md`.
- **Status: READY.** Open points O1-O4 have defaults; none blocks.
- **Author:** architect agent, 2026-12-17. No production code. The `.sma` and the image folder were **read as data only**; nothing in them was run.

## 1. Goal

The server decides, per kill (and per bomb plant / defuse), which kill mark the acting human sees; the client draws that TGA image with the plugin's timing, in SP and MP.

## 2. The reference, read (`...\cstrike\addons\amxmodx\scripting\examples\TFM_EffectKiller.sma`, 644 lines, 2013)

| Plugin element | What it does | TF decision |
|---|---|---|
| `KILL_MARK_EXPIRE_TIME 8.0` (l.39, 293-296) | a kill 8 s or more after the killer's previous kill resets his level to -1 before the increment | **kept**: `kStreakWindow 8.0f` |
| level++ per kill, `KILL_1..KILL_8` (l.43, 301-308) | the image of level L is `KILL_<L+1>`; above level 7 the stored level wraps to 0 (but the same call indexes `[8]`, out of range, and shows nothing: a bug) | **kept with the bug fixed**: the 9th kill shows `KILL_1` and restarts the streak |
| `csred_PlayerSpawnPost` (l.255) | the player's level -1 at his spawn | **kept**; also at his death (the dead player's streak ends) |
| suicide (l.271) | level -1, no mark | **kept** |
| team kill (l.279-311) | no mark (but the level was already raised: a bug); in FFA a "team kill" counts as a normal kill | **no mark and no streak count**; FFA has no teams in TF, so every FFA kill is a normal kill |
| FFA first kill (l.320-328) | the first kill of the live match -> `FIRST_KILL` (once) | **extended (O1)**: the first enemy kill of the round (team rounds, bomb defuse, VIP) or of the match (TDM, FFA, classic) -> `FIRST_KILL` |
| FFA / TDM last kill (l.329-372) | the kill that reaches the FFA max score, or the team's round score in TDM -> `LAST_KILL` (once) | **kept**: the kill that ends the TDM match at the kill limit or the FFA match at the frag limit |
| `SECTION_ENEMY` revenge (l.299, 434-444) | meant: killing the player who last killed you -> `REVENGE`; the plugin stores the killer's own index, so it never fires (a bug) | **implemented as meant (O2)**: each player remembers who last killed him; killing that player shows `REVENGE` and clears the memory |
| headshot (l.447-457) | `HIT_HEAD` -> `HEADSHOT`, at any level | **kept** (the victim's last hit group is the head) |
| knife (l.460-473) / HE grenade (l.474-487) | at level 0: `KNIFE_KILL` / `GRENADE_KILL`; at a higher level: the streak image | **kept** (knife = a melee weapon, WeaponClass::Melee; grenade = a frag grenade explosion, `CPlayerGrenade` with `BlastKind::Frag`) |
| `bomb_planted` / `bomb_defused` (l.229-251) | `SET_C4` to the planter, `DEFUSED_C4` to the defuser | **kept** (they do not touch the streak) |
| `HostageRescue`, `ESCAPE`, zombie infection, ranks | other TFM modes; rank folders `ASSASIN`, `MASTER`, `TANKER`, `NORMAL` | **out of scope**; only `NORMAL` (the human's preference) |
| `play_sound` (radio lines) | spoken lines per mark | **not ported** (image only) |
| `MMCL_DrawTGA( id, path, 255,255,255,255, x, y, 1, 0, 2.5, 2.5, 0.0, CHANNEL_KILL_MARK_TGA )` (l.520) | white, opaque, centred, one channel (a new mark replaces the old), `HUD_DISPLAY_TIME / 2` = 2.5 s twice | **interpreted (O3)**: opaque 2.5 s, then a linear fade to 0 over 2.5 s; a new mark replaces the current one at once |
| `is_user_bot` checks | bots never get marks | **kept**: the message goes only to humans |

Precedence for one kill (plugin order): FIRST_KILL -> LAST_KILL -> REVENGE -> HEADSHOT -> KNIFE (level 0) -> GRENADE (level 0) -> `KILL_<level+1>`. The streak level is updated for every counted kill, whatever image wins.

## 3. The images (`...\cstrike\TFM_TGA\KILL_MARK\NORMAL`, read 2026-12-17)

All are 512 x 256, 32-bit uncompressed TGA with alpha (type 2, bottom-up), like the P15h mission images. The art sits in the left part of the canvas (alpha bounding boxes between x 0 and 370, y 23 and 256), so a centred canvas puts the art left of the screen centre: placement is tuned on screenshots (D7).

| Mark | Source (NORMAL\) | Install as (`gfx\icons\killmarks\`) | SHA-256 |
|---|---|---|---|
| Kill1..Kill8 | `KILL_1.tga` .. `KILL_8.tga` | `kill_1.tga` .. `kill_8.tga` | 1 `24466953c600757c55e13360bf260a9874aa2065e155436fa734d0acff665b58`, 2 `4a7b907c7d7aa36e631edc163b3e7e5850727d5807a632d48c32f414b0c4582f`, 3 `6af56d78dad6fde2ff83c57c81f7cc6c6990e5b57149038a9661d49e57436632`, 4 `d275663ee299754bec71d3e39083970d205038840aa01a2a867d2d030df02da6`, 5 `210cfa8db51b7ea007bf537beddf3543ed32d644c3069559087ec258abe839dd`, 6 `c4d4b6e3d8084d21ab49b068877cc9d1b9709faf7a1545a71b5a77655f856d6f`, 7 `ff489d0775144623388862b3289ecc0c679b8abad36c4f75be9e366535b84495`, 8 `5dc7fce5f4757a20ebe694eb0466c5c13454990cfbe211c7876d590ffec8fde4` |
| Headshot | `HEADSHOT.tga` | `headshot.tga` | `e6c273532fec1b8e036a205302ffa23bee0d64e64614bca9ae6ab26c045572d1` |
| Knife | `KNIFE_KILL.tga` | `knife_kill.tga` | `777fdb2c325dc8f36165de0f22aa40ed73e1aa2ebed094a0f4120583ec215e8b` |
| Grenade | `GRENADE_KILL.tga` (the plugin's name; `GRENADE_KILL1.tga` is an unused variant) | `grenade_kill.tga` | `c34226db48520a93770c6a4a668f4c05b5f54c8c9ff3a1cdde49c4b8926c9ad5` |
| FirstKill | `FIRST_KILL.tga` | `first_kill.tga` | `dc1aa2705ea839d8a2c3bb783a8f930ac347e4de577b2004b1c7a47958dbd6f5` |
| LastKill | `LAST_KILL.tga` | `last_kill.tga` | `872edf9b5892a063b9873f7d530e9e76ab255232bb22a2fc99dedab413a712ba` |
| Revenge | `REVENGE.tga` | `revenge.tga` | `9547b5bd6c4c61dc66d1dcade26e0c1bb065c56077d63a069f11967076e27706` |
| BombPlanted | `SET_C4.tga` | `set_c4.tga` | `7d9f946b57d1c84751344dd8d859c9354301327239cd79513401f16b8f045310` |
| BombDefused | `DEFUSED_C4.tga` | `defused_c4.tga` | `06b79acfae935b09516600c2706bb8b3f514dff12101f801ff64981eb0839a07` |

Asset path convention: HUD TGA images live under `gfx/icons/` (`gfx/icons/bomb_notification.tga` P15g, `gfx/icons/missions/` P15h); kill marks get `gfx/icons/killmarks/`, lower-case names (16 files, all < 64 chars).

## 4. Design

| # | Decision |
|---|---|
| D1 | **Pure rules** `game_shared/tf_kill_mark.{h,cpp}` (no engine calls; compiled into server and client like `tf_mission_result`): the mark enum, the streak state and its update, the precedence, the image paths, the visibility / alpha curve and the placement. Every branch is unit-tested in the client self-test. |
| D2 | **Server glue** `server/tf_kill_mark_server.{h,cpp}`: per player state `tf_kill_mark::PlayerState m_tfKillMark` on `CBasePlayer` (streak level, last kill time, last killer index); a match-level "first kill done" flag; `Send( CBasePlayer *to, Mark m )` writes `TFKillMark` (1 byte) `MSG_ONE` to a **human** (skip `FL_FAKECLIENT`) and logs `TFKILLMARK player=%d mark=%s level=%d why=%s` (`at_console`, both builds). |
| D3 | **Hooks** (one shared rule for SP and MP): (a) `CHalfLifeMultiplay::PlayerKilled` (`multiplay_gamerules.cpp:446`), at the **end** (after the frag and mode updates, so "last kill" sees the new scores): `tf_kill_mark_server::OnPlayerKilled( victim, killerPev, inflictorPev )`; (b) `CBaseMonster::Killed` (`server/combat.cpp:627`) for a non-player victim killed by a player: `OnNpcKilled( victim, attackerPev )` (SP and MP NPCs); the inflictor of an NPC's fatal damage is recorded in `TakeDamage` (`EHANDLE m_hTfLastInflictor` on `CBaseMonster`, set where `m_LastHitGroup` is consumed) so grenade kills are known; (c) `ITfGameMode::OnBombPlanted` / `OnBombDefused` callers (or `tf_planted_c4.cpp:61` / `:177`): `OnBombPlanted( planter )`, `OnBombDefused( defuser )`; (d) player spawn and death: `OnPlayerSpawn( pl )` (level -1, from `CBasePlayer::Spawn` or `tf_loadout_server::PlayerSpawn`), and the victim's own streak ends in (a); (e) round / match start: `OnRoundStart()` clears the first-kill flag (from the match mode's round start, where `TFROUND` live begins; and `OnLevelStart`). The single-player rules class reaches only (b) and (d): no change to `CHalfLifeRules`. |
| D4 | **Kill facts**: headshot = victim `m_LastHitGroup == HITGROUP_HEAD`; knife = the inflictor is the killer and his active item's registry row is `WeaponClass::Melee`; grenade = the inflictor is a `CPlayerGrenade` whose `Def()->blastKind == Frag`; team kill = `tf_teams::SameTeam` of the two players (players only; an NPC kill is never a team kill); revenge = victim index == killer's `lastKilledBy`; first kill = flag not set (MP only; set by the first counted player or NPC kill of the round / match); last kill = a new `ITfGameMode` virtual `bool IsMatchWinningKill( CBasePlayer *killer ) const { return false; }` overridden by TDM (killer's team score >= kill limit) and FFA (killer's frags >= frag limit). |
| D5 | **Client** `client/hud_kill_mark.cpp`, class `CHudKillMark` in `client/hud.h` (member `m_KillMark` next to `m_MissionResult`), registered in `client/hud.cpp` like `CHudMissionResult`: hooks `TFKillMark`; `VidInit` loads the 16 textures with `LOAD_TEXTURE( path, NULL, 0, TF_NOMIPMAP | TF_CLAMP )` and clears the mark; `Draw` uses `tf_kill_mark::Alpha( since )` and `Place( ScreenWidth, ScreenHeight )` and the P15h quad code (alpha-test off, `kRenderTransTexture`, `Color4f( 1, 1, 1, alpha )`); a missing texture logs `TFKILLMARK missing <path>` once and draws nothing; `Con_DPrintf( "TFKILLMARK client mark=%s\n" )` on receipt. Drawn while alive and dead (as the mission image); hidden while the Tab scoreboard is held. |
| D6 | **Dev command** (test build only): `tf_dev_killmark <name|off>` shows a mark locally (for the placement screenshots), and `tf_dev_killmark_shot <seconds>` takes a screenshot that long after a mark appears (the P15h `tf_dev_mission_shot` pattern). |
| D7 | **Placement** (tuned by eye, approved by the human): the canvas is scaled by `screenH / 1080` (as P15h); default anchor: the canvas point x 180 (the middle of the art) on the screen's horizontal centre, the canvas centre at `kCentreY 0.70` of the screen height (below the crosshair, above the HUD bars, clear of the mission image at 0.38). Constants `kAnchorX`, `kCentreY` in `tf_kill_mark.h`. |
| D8 | **Import**: a new all-or-nothing block in `scripts\import-dev-assets.bat` after the mission-result block: 16 `:check` then 16 `:row` from `%TF_TFM_TGA_DIR%\KILL_MARK\NORMAL\<NAME>.tga` to `gfx\icons\killmarks\<name>.tga` (hashes of section 3); skip line `kill-mark images skipped: a source is missing or differs; no kill mark installed`; block comment: the human's TFM_EffectKiller images (Counter Strike RED, personal use, dev install only, never committed), NORMAL set only. Header exit-code total +16 and the block named in the all-or-nothing list. No new env var (`TF_TFM_TGA_DIR` exists, line 99). |

## 5. Contract

```cpp
// game_shared/tf_kill_mark.h
namespace tf_kill_mark
{
enum class Mark : unsigned char { None = 0, Kill1, Kill2, Kill3, Kill4, Kill5, Kill6, Kill7, Kill8, Headshot, Knife, Grenade, FirstKill, LastKill, Revenge, BombPlanted, BombDefused, Count };	// the wire value of TFKillMark
constexpr int   kStreakLevels = 8;
constexpr float kStreakWindow = 8.0f;	// [sma] KILL_MARK_EXPIRE_TIME
constexpr float kHoldSeconds = 2.5f, kFadeSeconds = 2.5f;	// [sma] HUD_DISPLAY_TIME / 2, twice (O3)
constexpr int   kCanvasW = 512, kCanvasH = 256, kRefScreenH = 1080;
constexpr float kAnchorX = 180.0f, kCentreY = 0.70f;	// D7, tuned on screenshots

struct PlayerState { int level = -1; float lastKillTime = -1000.0f; int lastKilledBy = 0; };
struct KillFacts { float now; bool suicide; bool teamKill; bool headshot; bool knife; bool grenade; bool firstKill; bool lastKill; int victimIndex; };	// victimIndex 0 for an NPC

void  OnSpawn( PlayerState &s );					// level -1 (lastKilledBy kept: revenge survives a respawn)
void  OnKilledBy( PlayerState &victim, int killerIndex );		// the victim's streak ends (level -1), lastKilledBy = killer (0 = world / NPC / self)
Mark  OnKill( PlayerState &killer, const KillFacts &k );		// updates the streak (none for suicide / team kill) and returns the winning mark (None for suicide / team kill)
const char *ImagePath( Mark m );					// "gfx/icons/killmarks/kill_1.tga" ...; "" for None / out of range
const char *Name( Mark m );						// "kill_1" ... "defused_c4"; "none"
float Alpha( float secondsSinceShown );				// 1 in [0, 2.5), linear to 0 at 5.0, 0 after; negative / NaN -> 0
struct Rect { int x, y, w, h; };
Rect  Place( int screenW, int screenH );
}

// server/tf_kill_mark_server.h
namespace tf_kill_mark_server
{
void OnPlayerKilled( CBasePlayer *victim, entvars_t *killer, entvars_t *inflictor );
void OnNpcKilled( CBaseMonster *victim, entvars_t *attacker );
void OnBombPlanted( CBasePlayer *planter );
void OnBombDefused( CBasePlayer *defuser );
void OnPlayerSpawn( CBasePlayer *pl );
void OnRoundStart( void );
void Send( CBasePlayer *to, tf_kill_mark::Mark m, const char *why );
}

// server/gamerules/tf_mode.h (ITfGameMode)
virtual bool IsMatchWinningKill( CBasePlayer *killer ) const { return false; }	// P15ca.6: TDM kill limit / FFA frag limit reached by this kill

// server/user_messages.cpp
gmsgTFKillMark = REG_USER_MSG( "TFKillMark", 1 );	// P15ca.6: byte tf_kill_mark::Mark
```

## 6. Database / API / Environment variables

None new (`TF_TFM_TGA_DIR` is reused). The user message `TFKillMark` (1 byte) is new.

## 7. Files to create / change

Fork: new `game_shared/tf_kill_mark.{h,cpp}`, `server/tf_kill_mark_server.{h,cpp}`, `client/hud_kill_mark.cpp`; change `client/hud.h`, `client/hud.cpp`, `server/user_messages.cpp` (+ its header), `server/player.h` (`m_tfKillMark`), `server/player.cpp` (spawn hook), `server/basemonster.h` + `server/combat.cpp` (`m_hTfLastInflictor`, `Killed` hook), `server/gamerules/multiplay_gamerules.cpp` (`PlayerKilled` hook), `server/gamerules/tf_mode.h`, `tf_tdm_mode.cpp`, `tf_ffa_mode.cpp` (`IsMatchWinningKill`), the round-start site in `server/gamerules/tf_match_mode.cpp` (or the mode that starts a live round), `server/entities/tf_planted_c4.cpp` (or the mode's bomb callbacks), a client self-test (7.1), `TACTICAL_FORCE.md` (a "Kill marks (P15ca.6)" section: rules, precedence, plugin bugs not copied, assets). CMake globs new files; check.
hl: gitlink, `scripts/import-dev-assets.bat` (D8), `README.md` (the kill-mark images in the dev-asset list), this folder, `evidence/`.

## 8. Tests

### 8.1 New
- **`client/tf_kill_mark_selftest.cpp`** (or inside the suite that tests `tf_mission_result`, `client/tf_bomb_selftest.cpp`), pure `tf_kill_mark`: streak 1..8 (Kill1..Kill8), the 9th is Kill1 and level 0; a kill at exactly 8.0 s after the previous resets (Kill1), at 7.99 s continues; `OnSpawn` and `OnKilledBy` reset; suicide and team kill return None and leave the level; precedence: firstKill beats lastKill beats revenge beats headshot beats knife / grenade; knife at level 0 -> Knife, knife at level 2 -> Kill3; grenade the same; headshot at level 5 -> Headshot (and the level is 5 after); revenge only when `victimIndex == lastKilledBy` and it clears `lastKilledBy`; NPC victim (`victimIndex 0`) never revenge; `ImagePath` / `Name` for every mark and `""` / `"none"` out of range; `Alpha` at -1, 0, 2.49, 2.5, 3.75 (0.5), 5.0, 6, NaN; `Place` at 1920x1080 (scale 1, `x = 960 - 180`), 1600x900 and 1280x1024 (integer pixels, inside the screen).
- **`client/tf_kill_mark_selftest.cpp`, installed-asset check** (skips with a `SKIP` line when not imported, failing the evidence run only): every `ImagePath` loads as a 512 x 256 texture.
- **Server stages** (a new `tf_test_killmark <client#> <stage>` in `server/tf_kill_mark_server.cpp` under `TF_DEV_TESTS`, following the `server/tf_loadout_test.cpp` pattern but not inside that file, so it never conflicts with P15ca.2 / P15ca.3): `streak` (three kills on bots in one window -> marks kill_1, kill_2, kill_3 in the `TFKILLMARK` log / a test-build counter of sent marks), `headshot` (set the victim's `m_LastHitGroup` head before the kill), `knife`, `grenade`, `revenge`, `teamkill-none`, `bot-killer-none` (a bot killer gets no message), `npc-kill` (SP and MP: an NPC killed by the player raises the streak), `bomb` (dev plant and defuse send set_c4 / defused_c4). Each prints `TFKILLMARKTEST <single-player|multiplayer> <stage>: ok|FAIL <why>`.

### 8.2 Existing tests that must change
None.

### 8.3 Evidence (test build, own worktree dist, `run.bat` 1600x900, `TF_NO_MOUSE=1`, `TF_LOADOUT_DIR` scratch, `TF_EXPECT_KIND=test`)
- Import into the worktree dist: the 16 kill-mark rows copied, hashes listed.
- Placement screenshots with `tf_dev_killmark` (kill_1, kill_8, headshot, grenade_kill, revenge, set_c4) at 1600x900 and one other size (`TF_WINDOW_SIZE=1280x1024`), and one mid-fade (about 3.75 s); for the human's approval.
- **SP** (`de_dust2_cz` with NPCs, or a test map with `npc_blackops`): three quick NPC kills (kill_1..3 in the log and on screen), a headshot, a knife kill, a grenade kill.
- **MP**: bomb defuse or team rounds with bots (`+maxplayers 6`): first kill of a round, a revenge, a planted and a defused bomb (dev commands allowed), host and a second client each see only their own marks; `tf_mode tdm` with a low kill limit and `tf_mode ffa` with a low frag limit: last kill. The kill feed, the score display and the mission image still show.
- Stages of 8.1 green in SP and MP; existing suites green. Real-build smoke (SP and MP): marks show, no `Host_Error`, quiet `engine.log` clean.

## 9. Done when

Every rule of section 2 behaves as decided in SP and MP, only the acting human sees his mark, the images come from the import (nothing committed), placement approved on screenshots, self-tests and stages green, both builds succeed, evidence in `evidence/`.

## 10. Open points (defaults applied, none blocking)

| # | Question | Default |
|---|---|---|
| O1 | FIRST KILL: the plugin shows it only in free-for-all (once per match). Show it for the first kill of every round (round modes) and of every match (TDM, FFA, classic)? | **Yes, every mode** |
| O2 | REVENGE never fires in the plugin (it stores the wrong index). Implement it as meant (kill the player who last killed you)? | **Yes** |
| O3 | Timing: the plugin's `MMCL_DrawTGA( ..., 2.5, 2.5, ... )` read as opaque 2.5 s + fade-out 2.5 s. | **As read** |
| O4 | Placement: lower middle (canvas centre at 70 % of the screen height, the art centred). Your plugin let each player move it; TF has no setting. | **Lower middle, tuned on screenshots** |
