# Backport of hlsdk-portable / FWGS game-code fixes into the PrimeXT fork: gap analysis and design

- **Date:** 2026-11-28 (filed under the week 2026-11-23 to 2026-11-27, like
  `primext-investigation.md`)
- **Author:** architect agent
- **Status:** **Awaiting human confirmation.** This is analysis and design only. No code, submodule
  or fork has been changed.
- **Requirement (human, 2026-11-28):** "bring bug fixes from xash3d to PrimeXT (if any)".
- **Compared:**
  - **Source of fixes:** `FWGS/hlsdk-portable` `master` at `b5624906`, i.e. our `game/hlsdk-portable`
    submodule. It has full history and mirrors upstream; it was read with `git log` / `git show`
    only and not modified.
  - **Target:** `SNMetamorph/PrimeXT` `master` at `64fe05d5` (2026-10-16). This is the same shallow
    scratch clone used for the investigation, outside this repo.
- **Engine side:** our engine is stock FWGS (`bc1b4515`), so engine fixes come with it. The
  engine-to-game interface additions that matter here (`pfnFilteredClientCmd`, the 64-bit
  `pfnFunctionFromName` / `pfnNameForFunction` signatures) are **already in PrimeXT's `engine/`
  headers**. No engine-side gap was found.

## 1. Method and coverage (read this before the numbers)

| Step | Count |
|---|---|
| Non-merge commits on hlsdk-portable `master` | 1 012 |
| …that touch game code (`dlls`, `cl_dll`, `pm_shared`, `common`, `engine`, `game_shared`) | 763 |
| …whose subject matches fix keywords (fix, crash, overflow, bounds, null, 64, save/restore, predict, …), minus build, CI and warning commits | 332 |
| **Diffs read** (chosen by priority: security and crash first, then MP/network, 64-bit, save/restore; plus all BugfixedHL / HLEnhanced / HL25 merges by stat) | **~90** |
| **Checked against PrimeXT source** (grep plus reading the matching function) | **about 85 upstream commits**, which fold into the 37 rows of §2 and the groups in §3 |

**Not covered:**

- **About 240 keyword-matched commits were not checked.** Most of them are single-player gameplay
  and AI behaviour (monster animation, scripted sequences, weapon animation timings), HUD cosmetics,
  or code that PrimeXT does not have (VGUI, HLTV spectator, `hl_weapons` prediction).
- **Commits whose subject does not say "fix"** were only sampled through file history of the
  network-facing files (`client.cpp`, `multiplay_gamerules.cpp`, `saytext.cpp`, `text_message.cpp`,
  `death.cpp`, `menu.cpp`, `MOTD.cpp`). A fix with a vague subject in another file can be missed.
- **PrimeXT history was not available** (shallow clone), so "present" means "the code at `64fe05d5`
  already behaves correctly", whether by the same fix, a different fix or a rewrite.
- **Nothing was built or run.** Every "missing" verdict comes from reading the source. Each fix is
  re-verified when it is ported (P7).

**Large areas that do not apply (no port possible or needed):**

- **Weapons and client prediction.** PrimeXT replaced HLSDK's `hl_weapons.cpp` / `ev_hldm.cpp`
  prediction with its own "weapon layer" (`game_shared/weapons/*`, `client_weapon_layer_impl.cpp`,
  `server_weapon_layer_impl.cpp`). About 25 hlsdk weapon and prediction fixes (deploy animations,
  attack times, RPG `vuser2`, event angles `v_client_aimangles`, crowbar timings, MP5 reload) target
  code PrimeXT does not have. They are N/A as patches. The *behaviours* still need an MP check in P1
  (prediction errors, desync).
- **VGUI and the HLTV spectator / director.** PrimeXT has no VGUI viewport and only a minimal
  `StartObserver` (no spectator modes, no `DRC_CMD_*` handling, no team spectators). Those fixes are
  N/A, including the `DRC_CMD_STUFFTEXT` filtered-command fix. **This is a feature gap for MP** (no
  real spectator mode), not a missing fix. It is recorded here for the product-owner.
- **Save/restore core.** PrimeXT rewrote `CSave`/`CRestore` around `datamap.h` with per-type
  `FIELD_SIZE` / `FIELD_INPUT_SIZE` (`sizeof(EHANDLE)`, pointer-size `FIELD_FUNCTION`,
  `void **` `WriteFunction`). The LP64 and EHANDLE-array fixes (`3bce17e3`, `9ebfc981`, `f1c430ae`,
  `19f3e919`, `f58544a1`) are **present by design**.
- **64-bit strings and the node graph.** PrimeXT uses `HAVE_STRINGPOOL` (`MAKE_STRING` →
  `pfnAllocString`, `STRING` → `pfnSzFromIndex`), so there is no 32-bit pointer-difference truncation
  on x64. The node graph stores a platform hash and rejects mismatching `.nod` files (they are
  rebuilt). hlsdk's `CLink_Retail` / legacy-graph 64-bit fixes (`2b613801`, `c16e1ecf`, `f9da6d72`)
  are N/A.
- **String helpers.** PrimeXT's `Q_strncpy` / `Q_strncat` are `strlcpy`/`strlcat`-style (size =
  whole destination), so call sites that pass a real buffer size are safe, e.g. `death.cpp`
  `killedwith` and `menu.cpp`. **The `Q_strcpy` / `Q_strcat` macros pass `99999`, so they are
  unbounded.** Several of the missing fixes below are exactly these macros used on network input.

## 2. Candidate fixes: missing or partial in PrimeXT

Priority: **P0** = security (memory corruption reachable from the network) or an easy remote crash.
**P1** = crash or undefined behaviour, or a multiplayer correctness bug we will hit in Tactical Force
MP. **P2** = robustness or behaviour fixes that are cheap or nice to have.
Effort: **XS** < 30 min, **S** < 2 h, **M** < 1 day (port plus verification, both arches).
"Upstream" means the fix is generic and should be offered to `SNMetamorph/PrimeXT`.

### 2.1 P0: security and remote crash (client fed by a malicious or buggy server, or server fed by a client)

| # | Upstream commit | PrimeXT file / function | What it fixes | In PrimeXT | Effort | Upstream |
|---|---|---|---|---|---|---|
| 1 | `cea09036`, `79873646`, `dd6995ec` | `client/motd.cpp` `MsgFunc_MOTD`, `Draw` | `Q_strcat(m_szMOTD, READ_STRING())` is unbounded (99999), so the server can overflow `m_szMOTD` over several MOTD chunks. `Draw` indexes `charWidths[*next_line]` with a **signed** `char`, giving an out-of-bounds read on x86 for non-ASCII text. | **No** | S | Yes |
| 2 | `3dc0939b` | `client/text_message.cpp` `MsgFunc_TextMsg` | `strcpy` of five server strings (after `LookupString`) into `static char szBuf[6][128]`: stack/global overflow. PrimeXT already bounds the final `Q_snprintf`, but not the copies. | **Partial** | S | Yes |
| 3 | `c4616246`, `79873646` | `client/ammo.cpp` `MsgFunc_WeaponList`; `client/ammohistory.h` `AddWeapon` | `Q_strcpy(Weapon.szName, READ_STRING())` is unbounded, and `iId`, `iSlot`, `iSlotPos`, `iAmmoType`, `iAmmo2Type` are not range-checked before `rgWeapons[wp->iId]` and the slot tables are indexed: out-of-bounds write from a server message. | **No** | S | Yes |
| 4 | `ea6fa67c` | `client/message.cpp` `MessageDrawScan` | `line[80]` is filled without a length check. A `game_text` / `HudMessage` line longer than 79 chars overflows the stack buffer. Map- or server-controlled. | **No** | XS | Yes |
| 5 | *(found during this review; not fixed upstream either)* | `client/saytext.cpp` `SayTextPrint` (also hlsdk `cl_dll/saytext.cpp:205`) | Copies with `Q_max(iBufSize - 1, MAX_CHARS_PER_LINE - 1)` where `Q_min` is meant. FWGS allows user messages up to `MAX_USERMSG_LENGTH 2048`, so a `SayText` longer than 256 bytes overflows `g_szLineBuffer[i]`. *(verify when porting)* | **No** (both) | XS | Yes, to **both** PrimeXT and hlsdk-portable |
| 6 | `9212d510` (client.cpp part) | `server/client.cpp` `ClientCommand` (unknown-command branch) | The client-supplied command is echoed back through `ClientPrint` → `TextMsg`, and the client uses that text as a **printf format string**. A `%s%n…` command can crash the sending client. HL25 replaces `%` with a space. Self-targeted, but trivially triggered. | **No** | XS | Yes |
| 7 | `b16001bc` | `server/gamerules/multiplay_gamerules.cpp` `DeathNotice` | `STRING(pevInflictor->classname)` in the non-client-killer branch with `pevInflictor == NULL` (world or trigger kills): **server crash in MP**. | **No** | XS | Yes |
| 8 | `35f1388b` | `server/entities/game_score.cpp` `Use` | `pActivator->IsPlayer()` without a null check: server crash when `game_score` is fired with no activator (map logic, `multi_manager`). *(`game_text`, fix `06a3cae8`, is already guarded in PrimeXT.)* | **No** | XS | Yes |

### 2.2 P1: crash, undefined behaviour and multiplayer correctness

| # | Upstream commit | PrimeXT file / function | What it fixes | In PrimeXT | Effort | Upstream |
|---|---|---|---|---|---|---|
| 9 | `63e3769c` | `server/animation.cpp` `GetSequenceInfo`, `GetSequenceFlags`, `GetAnimationEvent`, `SetBlending` | No `sequence < 0` check, and none at all in `SetBlending`: invalid `mstudioseqdesc_t` access (ValveSoftware/halflife#3308). `CalcGaitFrame` is already guarded. | **Partial** | XS | Yes |
| 10 | `1394637c` | `server/base_tank.cpp` `AdjustAnglesForBarrel` | `sqrt(d2 - r2)` with `d2 < r2` → NaN angles. These are networked and break the tank, and also show on clients in MP. | **No** | XS | Yes |
| 11 | `13a691bd` | `server/client.cpp` `GetHullBounds` | Assigns to the local `float *mins/maxs` instead of copying, so the server never gets the hull sizes and keeps the engine defaults (`sv_pmove.c`). The client side is already fixed in PrimeXT, so **server and client hulls can disagree** as soon as hulls are customised: prediction errors in MP. | **Partial** (client yes, server no) | XS | Yes |
| 12 | `74b5543c` | `server/entities/beam.cpp` `SetStartEntity`, `SetEndEntity` | `(seq & 0xF000) << 12` throws away the attachment bits. Beams lose their attachment point after restore and when re-sent. | **No** | XS | Yes |
| 13 | `73a99df8` (BugfixedHL) | `server/ehandle.cpp` `EHANDLE::Set` | Setting a handle to NULL keeps the old serial number. A stale handle can then validate against a reused edict slot (frequent in MP with respawns). | **No** | XS | Yes |
| 14 | `2d0ef991` | `server/monsters/talkmonster.cpp` `CanFollow` | `m_pCine->CanInterrupt()` in `MONSTERSTATE_SCRIPT` without a null check: crash on +USE during a script. | **No** | XS | Yes |
| 15 | `9f93606b` | `server/monsters/bullsquid.cpp` `HandleAnimEvent` (`BSQUID_AE_SPIT`) | `m_hEnemy->EyePosition()` with a null enemy: crash. | **No** | XS | Yes |
| 16 | `18668728` | `server/entities/func_break.cpp` `Precache`; `server/soundent.cpp` `Initialize` | Uninitialised `pGibName` (unknown material → `PRECACHE_MODEL(garbage)`). The statement `m_cLastActiveSounds;` has no effect (the member is never initialised). | **No** | XS | Yes |
| 17 | `9212d510`, `a4f1f1a3` | `server/util.cpp` `UTIL_StringToVector`, `UTIL_StringToIntArray`, `UTIL_StripToken` (+5 callers); `server/gamerules/multiplay_gamerules.cpp` `ReloadMapCycleFile` | `strcpy` / unbounded copy of key values and `mapcycle.txt` tokens into fixed buffers. Inputs come from maps and server config, so this is a stack overflow on a malformed BSP or config. | **No** | S | Yes |
| 18 | `cb51d2aa` | `server/sound.cpp` `SENTENCEG_Init` | `gcallsentences > CVOXFILESENTENCEMAX` is off by one: writes one past the sentence table. | **No** | XS | Yes |
| 19 | `fb274f12` | `server/nodes.h` `Node()`, `Link()` | `i > m_cNodes` should be `>=` (debug-only check, but it hides real out-of-bounds accesses). | **No** | XS | Yes |
| 20 | `7c785489` | `server/ggrenade.cpp` `Explode`, `Smoke` | `WRITE_BYTE((dmg - 50) * 0.6)` overflows or goes negative for `dmg < 50` or `dmg > 475`: wrong explosion and smoke scale on every client. | **No** | XS | Yes |
| 21 | `25ba2b4e` | `server/client.cpp` `ServerActivate` | `i < clientMax` skips the wrong edicts. The world (edict 0) is never activated, and the client in the last slot (edict `clientMax`) *is* activated before `ClientPutInServer`. It should be `i > 0 && i <= clientMax`. | **No** | XS | Yes |
| 22 | `7a5c29cb`, `523ee2ad`, `4800c0d5` | `server/client.cpp` `ClientDisconnect` | Does not clear `effects` (a disconnected player's flashlight or dlight stays on) or `flags` (the next client in that slot inherits them, because the engine does not clear them before `ClientConnect`), and does not `DeactivateSatchels` for the leaving player. | **No** | S | Yes |
| 23 | `b3223d93` | `server/gamerules/multiplay_gamerules.cpp` `InitHUD` | Sends the joining player's `ScoreInfo` (zeros) with `MSG_ONE`, so other clients keep a departed player's score on that slot. | **No** | XS | Yes |
| 24 | `c2bd17f9` | `multiplay_gamerules.cpp` `PlayerKilled` | `DeathNotice` and `m_iDeaths` are sent before the killer is resolved, so the death notice can be wrong. | **No** | XS | Yes |
| 25 | `325c61f4` | `server/player.cpp` `PlayerDeathThink`, `Killed` | The respawn delay counts usercmds (`m_iRespawnFrames < 120`), so it depends on client fps. The MP death animation is cut (no body-queue copy). | **No** | S | Yes |
| 26 | `f13adcfb` | `game_shared/playermove.cpp` `PM_Move` | Friction is reset after each move only in SP, so `func_friction` causes an **infinite slide in MP**. This is shared code, so client and server both need it (prediction-safe). | **No** | XS | Yes |
| 27 | `deee0dcb` | `server/triggers.cpp` `HurtTouch` | A negative-damage `trigger_hurt` heals **dead** players in MP (they "revive" with health > 0). | **No** | XS | Yes |
| 28 | `8d844a17` | `game_shared/weapons/gauss.cpp` (fire event) | The Gauss fire/stop event is not `Global`, so players outside the PAS keep hearing the spin sound (ValveSoftware/halflife#3233). Port as `WeaponEventFlags::Global` (the flag exists). | **No** (adapt) | XS | Yes |
| 29 | `e4dd9192` | `client/input.cpp`, `client/scoreboard.cpp` | `+showscores` is hooked by the scoreboard instead of input, so `IN_SCORE` is never set in the usercmd (the server cannot know a player has the scoreboard open). Minor in MP. | **No** | XS | Yes |

### 2.3 P2: robustness and behaviour

| # | Upstream commit | PrimeXT file / function | What it fixes | In PrimeXT | Effort | Upstream |
|---|---|---|---|---|---|---|
| 30 | `a07acb3d` | `server/dll_int.cpp` `DispatchSave`, `DispatchRestore` | `gpGlobals->time` is not set to `pSaveData->time`, so `FIELD_TIME` is re-based wrongly on save/load (ValveSoftware/halflife#3065). | **No** | XS | Yes |
| 31 | `b2161d18` | `server/player.cpp` `Restore` | `m_flFlashLightTime == 0` after load means the flashlight battery never updates. | **No** | XS | Yes |
| 32 | `c7b141d6` | `server/monsters/islave.cpp` `ArmBeam`, `WackBeam`, `ZapBeam` | Vortigaunt beams are not `SF_BEAM_TEMPORARY`, so they stay forever after a level change or save. | **No** | XS | Yes |
| 33 | `5a2dccb9` (BugfixedHL) | `server/player.cpp` `RemoveAllItems` | Clear `m_rgpPlayerItems[i]` *before* walking and killing the list (re-entrancy during `Drop`/`Kill`). | **No** | XS | Yes |
| 34 | `aaf81c77` (BugfixedHL) | `game_shared/mathlib.cpp` `AngleBetweenVectors` | `acos(dot) / (l1*l2)` should be `acos(dot / (l1*l2))`: wrong result for non-unit vectors. Check the callers first. | **No** | XS | Yes |
| 35 | `feb2aefd` | `server/gamerules/teamplay_gamerules.cpp` `ChangePlayerTeam` | `strncpy` onto itself (overlapping copy, UB) when called with `m_szTeamName`. | **No** | XS | Yes |
| 36 | `aaedd794` (BugfixedHL) | `server/player.cpp` `PostThink` | Corpses rotate with the dead player's mouse in MP (keep the last alive angles). | **No** | XS | Optional |
| 37 | `5bb27621` (HL25) | `game_shared/playermove.cpp` `PM_FlyMove`, `PM_CheckParamters`, `PM_PlayerMove` | HL25 unstuck code: duck-to-unstick, reflect only on the first plane, +USE slow-down moved to maxspeed. **Changes movement feel, so it needs a design decision.** | **No** | S | Optional |

**Totals:** **37 missing or partial** (rows 1–37, from about 45 upstream commits): **P0: 8**, **P1: 21**, **P2: 8**. Item 5 is
also missing upstream in hlsdk-portable. About 40 more checked commits are present, N/A by design,
or not relevant (§3).

## 3. Checked and already present or N/A (for the record)

| Upstream commit | Topic | PrimeXT verdict |
|---|---|---|
| `3bce17e3`, `9ebfc981`, `617d7554` | LP64 save/restore field sizes, function pointers, unaligned access | Present (datamap rewrite, `void **` `WriteFunction`, per-type sizes) |
| `f1c430ae`, `19f3e919`, `f58544a1` | EHANDLE size and EHANDLE arrays in restore | Present (`FIELD_SIZE(FIELD_EHANDLE)=sizeof(EHANDLE)`, input/output strides separated) |
| `18adf097`, 64-bit `MAKE_STRING` | `string_t` offsets on x64 | Present by design (`HAVE_STRINGPOOL`) |
| `2b613801`, `c16e1ecf`, `f9da6d72` | Node graph on 64-bit / version mismatch | N/A (platform-hashed graph, rebuilt on mismatch) |
| `06a3cae8` | `game_text` null activator | Present |
| `13086d3b` | Infinite loop in HL25 spawn randomisation | N/A (PrimeXT has the classic spawn loop, not the HL25 one) |
| `808be944` | `pfnFilteredClientCmd` for server-sent commands | Header present. N/A in code (no director / VGUI paths execute server strings). Recheck if a spectator HUD is added. |
| `2facf77f`, `cea09036` (death part), `85edea07`, `58f78b4f` (menu / death / hud sprite names) | Bounded copies | Present (`Q_strncpy` / `Q_strncat` with real sizes) |
| `63ce6eda` | Uninitialised `camAngles` in view | Present (`r_view.cpp` uses `pparams->viewangles`) |
| `4e7d6418` | `PM_TraceModel` trace initialisation (ladder) | Not confirmed. PrimeXT calls `pmove->PM_TraceModel` directly, and FWGS's engine initialises the trace itself. **Verify in P7**; if the engine guarantees it, N/A. |
| `797a6627`, `1ac2c2c5`, `9b76bc45`, `9de0f8a7`, `eaf14167`, `5dd184da`, `c506f2a5`, `f2d55908`, `0c16995c` | Spectator, director, VGUI, GoldSource-only paths | N/A (no such code in PrimeXT) |
| `3674e3f1`, `d3dba792`, `00861b55`, `acc38487`, `ed676a54`, `4053dca7`, `0e251e6f`, `06f04643` | hl_weapons prediction / ev_hldm | N/A as patches (weapon layer rewrite). Check the *behaviour* in the P1 MP spike. |
| `cf5b2f9e` (bhopcap), `51c682c1` (`mp_selfgauss`), `c9ac2c6d` (`mp_satchelfix`), HL25 weapon changes (`d020f6d4`, `938a6e23`, `41ee8a87`) | Gameplay options / balance | Not fixes. Out of scope; the product-owner may request them as features. |

## 4. Upstream contribution (PrimeXT and hlsdk-portable)

- **Every P0 and P1 item is generic HLSDK-lineage code** that PrimeXT has not changed in a
  significant way. They should be offered upstream to `SNMetamorph/PrimeXT` as **small topical PRs**
  (one for client network-message hardening, items 1–5; one for server null/bounds fixes, 6–10 and
  14–21; one for MP gamerules and disconnect, 22–29; one for save/restore, 30–32). This keeps our
  fork's diff small and makes PrimeXT pin bumps cheaper (risk R2 in the investigation).
- **Item 5 (SayText `Q_max`)** is also wrong in `FWGS/hlsdk-portable`
  (`cl_dll/saytext.cpp:205`). It should be reported or PR'd there too.
- Item 37 (HL25 movement) and item 36 are behaviour changes. Offer them only if upstream wants
  them; keep them behind a cvar in our fork if we take them.
- **Licence note (Q3 still open):** these fixes come from files under the Valve HLSDK licence and go
  into PrimeXT files under the same licence. They add no new licence. Upstream PRs need the human's
  OK to publish under the `redplane` account.

## 5. Task design: P7 — Backport hlsdk-portable / FWGS game-code fixes into the PrimeXT fork

> Proposal for the product-owner to formalise (folder name and number are theirs). When the folder
> exists, this section becomes its `architecture-design.md`.

- **Task:** P7 (proposed folder `7. Backport hlsdk-portable fixes into PrimeXT fork/`), feature:
  PrimeXT adoption, requirement "bring bug fixes from xash3d to PrimeXT".
- **Depends on:** **P2** (the `redplane/PrimeXT` fork exists and is the `game/primext` submodule). It
  can run in parallel with P3–P5. **It must land before any MP playtest with people outside the
  team** (the P0 items are remote memory corruption).
- **Goal:** the pinned PrimeXT fork contains every P0 and P1 fix in §2, plus the P2 fixes the human
  accepts. Each fix is traceable to its upstream commit and verified on x86 and x64.

### Database changes

None (no database in this project).

### API changes

None (no HTTP API). **Network protocol:** no user message or delta change. All fixes are receiver-side
validation or server logic. Items 23 and 24 change *when* and *to whom* `ScoreInfo` / `DeathMsg` are
sent, with the same message format, so old and new clients stay compatible.

### Environment variables

None.

### Work breakdown and branch convention (in the fork `redplane/PrimeXT`)

- Branch `tf/backport-hlsdk-fixes` from the commit pinned in P2. **One commit per table row** (or
  per upstream commit where one row lists several), subject `Backport: <upstream subject>`, with
  trailers:
  - `Backport-of: FWGS/hlsdk-portable@<full sha>`
  - `Priority: P0|P1|P2`
- Order: P0 (items 1–8) → P1 server crash (9–21) → P1 MP (22–29) → P2 (30–37, only those the human
  accepts).
- Re-check every "missing" verdict against the code before patching (the analysis is source-only).
  If a fix is already present, record it as "present" in §2 instead of patching.
- Adapt rather than copy: use PrimeXT idioms (`Q_strncpy(dst, src, sizeof(dst))`, `Vector`, the
  `WeaponEventFlags` enum). **Never** use the unbounded `Q_strcpy` / `Q_strcat` macros on network
  data in new code.
- **Not in scope:** removing `Q_strcpy` / `Q_strcat` everywhere. That is a wider audit, proposed as a
  follow-up task.
- After merge to the fork's `master`: bump the `game/primext` gitlink in `hl` (human-approved, like
  any submodule change). Open the upstream PRs from §4 if the human approves.

### Files to change (in the fork; exact paths at PrimeXT `64fe05d5`)

- **Client:** `client/motd.cpp`, `client/text_message.cpp`, `client/ammo.cpp`,
  `client/ammohistory.h`, `client/message.cpp`, `client/saytext.cpp`, `client/input.cpp`,
  `client/scoreboard.cpp`
- **Server:** `server/client.cpp`, `server/gamerules/multiplay_gamerules.cpp`,
  `server/gamerules/teamplay_gamerules.cpp`, `server/entities/game_score.cpp`,
  `server/animation.cpp`, `server/base_tank.cpp`, `server/entities/beam.cpp`,
  `server/ehandle.cpp`, `server/monsters/talkmonster.cpp`, `server/monsters/bullsquid.cpp`,
  `server/monsters/islave.cpp`, `server/entities/func_break.cpp`, `server/soundent.cpp`,
  `server/util.cpp`, `server/util.h`, `server/entities/{func_tankcontrols,game_player_equip,multi_manager,multi_switcher,multi_watcher}.cpp`
  (`UTIL_StripToken` callers), `server/sound.cpp`, `server/nodes.h`, `server/ggrenade.cpp`,
  `server/player.cpp`, `server/player.h` (respawn timer, last view angles), `server/triggers.cpp`,
  `server/dll_int.cpp`
- **Shared:** `game_shared/playermove.cpp`, `game_shared/weapons/gauss.cpp`,
  `game_shared/mathlib.cpp`
- **In `hl`:** `game/primext` (gitlink bump only), and this document (§2 "In PrimeXT" column updated
  to "ported in `<sha>`").

### Contract (signatures that change)

- `void UTIL_StripToken( const char *pKey, char *pDest, int nLen );` in `server/util.h` (adds a
  length; all 5 callers pass `sizeof(tmp)`).
- `CBasePlayer`: replace `int m_iRespawnFrames` with `float m_flRespawnTimer` (not saved; MP only).
  Add `Vector m_vecLastViewAngles` (item 36, only if accepted).
- `int GetHullBounds( int hullnumber, float *mins, float *maxs )`: same signature, copies through
  `Vector::CopyToArray`.
- `CHudAmmo::MsgFunc_WeaponList` returns `0` (message rejected) when an index is out of range.
  Constants: `MAX_WEAPONS`, `MAX_WEAPON_SLOTS`, `MAX_WEAPON_POSITIONS`, `MAX_AMMO_TYPES` from
  PrimeXT's headers.
- No new cvars, except item 37 if accepted: `pm_hl25_unstuck` (server, `FCVAR_SERVER`, default `0`,
  sent to the client through movevars or physinfo so prediction matches). This needs a human
  decision before it is designed further.

### Tests to define

There is no automated test harness in this project (see the investigation, §7). Verification is
build checks plus scripted manual reproductions on **x86 and x64 Release** (`RelWithDebInfo`), using
the P1/P3 layout.

1. **Build:** `scripts\build-game.bat x86` and `x64` succeed with no new warnings in touched files
   (MSVC `/W3`). The PE machine types are unchanged.
2. **Malformed network input (P0, items 1–5):** add a **debug-only** server console command in the
   fork, compiled only when `TF_DEV_TESTS` is defined (never in release builds), e.g.
   `tf_test_usermsg <motd|textmsg|weaponlist|hudmsg|saytext> <client#>`. It sends each oversized or
   out-of-range message to one client: a 4 KB MOTD in chunks, a 1 KB `TextMsg` argument, a
   `WeaponList` with `iId = 200` and a 300-char name, a 200-char `game_text` line, a 1 500-byte
   `SayText`. **Expected:** the client stays alive, text is truncated, and the bad `WeaponList` is
   rejected. **Before** the fix, the same command must reproduce the fault (debug CRT heap or stack
   check), which proves the test works.
3. **Item 6:** from a client console, type `%s%s%s%s%n` as a command on a listen server and on the
   dedicated server: no crash; the console prints `Unknown command:` with spaces.
4. **Items 7, 8, 13, 22–29 (MP):** listen server + second client (the P1 MP setup), and a dedicated
   server if P1 shows PrimeXT builds one:
   - a kill by `trigger_hurt` and one by world fall damage → correct death notice, no server crash;
   - a map with a `game_score` fired by a `multi_manager` (null activator) → no crash;
   - client 2 disconnects with flashlight on and satchels deployed → the light goes off and the
     satchels are deactivated, and a third client in the same slot has no stale flags;
   - a player leaves and another joins → the scoreboard shows 0 for the new player on all clients;
   - `func_friction` area → no endless slide on either client (with prediction on);
   - `trigger_hurt` with negative damage on a corpse → no revive;
   - Gauss spin while client 2 is far away (outside the PAS) → the sound stops for client 2;
   - death animation plays fully at 30 and at 300 fps clients before respawn.
5. **Items 9–21 (server crash):** a test map `tf_fixtest` (P5 pipeline) with: a `func_tank` with a
   barrel offset larger than the target distance; a `func_breakable` with an invalid material; a
   `monster_scientist` in a `scripted_sequence` that the player +USEs; a bullsquid whose enemy is
   removed mid-attack (`killtarget`); a `multi_manager` with a 200-character key; a grenade with
   `dmg 10` and one with `dmg 600`. **Expected:** no crash, no NaN angles (`developer 2` log), and
   sensible explosion sizes.
6. **Save/restore (items 12, 30–32):** save next to an attached beam and a firing vortigaunt, then
   load → the beam stays attached, no orphan beams remain, the flashlight drains, and time-based
   fields fire on time. Cross-arch: a save made on x64 loads on x64 (x86↔x64 saves are not
   supported; document this).
7. **Regression:** play `c1a0` → `c1a1` (level change + save/load) on both arches, as in P1.
- **Branch coverage ≥ 80 %:** not measurable without a harness. If the human wants automated
  tests, a follow-up task can add a doctest/GoogleTest target in the fork for the pure functions
  (`UTIL_StripToken`, `UTIL_StringToVector`, the `WeaponList` validation, `AngleBetweenVectors`,
  explosion-scale clamping).
- **Existing tests that must change:** none (no tests exist).

### Done when

Every P0 and P1 row is ported (or re-verified as present) with traceable commits. The accepted P2
rows are ported. Both arches build. Checks 1–7 pass on a listen server and, if available, a
dedicated server. §2 is updated. The `game/primext` pin bump is approved by the human. The upstream
PRs are opened or explicitly declined by the human.

### Estimate

P0: about 0.5 day. P1: about 1.5 days. P2: about 0.5 day. Test map, debug command and MP runs:
about 1.5 days. **Total about 4 developer-days.** Add about 1 day if the remaining ~240 unchecked
candidates are triaged as part of P7 (recommended: one pass over the subjects only, then porting
only MP- or crash-relevant hits).

## 6. Open questions raised by this analysis

- **Q9 — P2 scope:** port all P2 rows (30–37), or only 30–35? Items 36 and 37 change player-facing
  behaviour.
- **Q10 — Upstream PRs:** may we open the PRs in §4 against `SNMetamorph/PrimeXT` (and the SayText
  report against `FWGS/hlsdk-portable`) from the `redplane` account? This depends on Q3.
- **Q11 — Spectator mode:** PrimeXT has no real MP spectator / observer mode. Is one required for
  Tactical Force MP? If so, the product-owner should add it as a feature task (it is not a backport).
- **Q12 — Exhaustive triage:** is the sampled coverage (§1) enough, or should P7 include a full pass
  over the remaining ~240 candidates?
