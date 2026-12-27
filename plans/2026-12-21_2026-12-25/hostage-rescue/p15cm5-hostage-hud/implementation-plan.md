# P15cm.5: Hostage HUD and round-end texts: implementation plan

- **Task:** `p15cm5-hostage-hud` (feature F15cm.5). **Authority:** the human approved the whole hostage rescue design (`../proposal.md` section 8, H1 to H44), `../features.md`, `description.txt` and `architecture-design.md` and said "Do it, I only care about the final result": this plan is pre-approved as long as it stays inside them.
- **Branches:** fork `redplane/PrimeXT` `tf/p15cm5-hostage-hud` from `tf-base-397`, then tag `tf-base-398`; `hl` `features/p15cm5-hostage-hud` with the `game/primext` gitlink bump, this plan and the evidence.
- **Hard rules:** no hostage markers on the minimap; the hostage characteristic never on the HUD, the name tag or the wire.

## Changes (fork `game/primext`)

| File | Change |
|---|---|
| `game_shared/tf_hostage_rules.{h,cpp}` | `HudCounts`, `EncodeCounts`, `EncodeKilled`, `DecodeHostageMsg`, `RoundEndText`, `ShowsHostageCounts`, `kKillFeedVictim`, the message constants |
| `server/user_messages.{h,cpp}` | `gmsgTFHostage` = `REG_USER_MSG( "TFHostage", -1 )` |
| `server/tf_hostage_server.{h,cpp}` | `SendCounts( to )`, `SendKilled( idx )`, `LastKillerName()`; `ResetRound`, `OnKilled`, `OnRescued` send; test build: `DevLastSent` |
| `server/gamerules/tf_hostage_mode.cpp` | `SendModeState` (late joiner), `EndText` in `OnRoundEnded` (`TFHOSTAGE end-text why=`); test build: stages `hud-kill`, `hud-rescue`, `hud` |
| `client/hud_hostage.cpp` (new), `client/hud.h`, `client/hud.cpp`, `client/CMakeLists.txt` | `CHudHostage` (the message hook, `Draw`) |
| `client/hud_panels.{h,cpp}`, `client/hud_panels_draw.cpp` | `LayoutHostage` (pure) and `HUD_DrawHostageCounts` (three frames above the bottom clock) |
| `client/death.cpp`, `client/hud.h` | `CHudDeathNotice::AddHostageKill` |
| `client/tf_hostage_selftest.cpp` | `TestHostageMsg`, `TestHostageEndText`, `TestShowsHostageCounts`, `TestHostageLayout` |
| `TACTICAL_FORCE.md` | the message, the HUD, the texts, the kill feed |

`hl`: the gitlink bump, this folder (plan, `evidence.md`, `evidence/`). No FGD, weapon, data file, database, environment variable or `tf_version.h` change; no existing test edited.

## Wire

`TFHostage`, variable size, at most 4 bytes: kind 0 = counts (alive, rescued, dead, each clamped 0..255), kind 1 = a hostage killed by a player (killer index 1..32). Kind 0 to everybody at every change and to one player in `SendModeState`; kind 1 to everybody at a kill by a player (never for the world). The characteristic is not on the wire.

## Test cases

`client/tf_hostage_selftest.cpp` (`tf_hostage_selftest`, test build):
- `TestHostageMsg`: encode / decode round trip 4/0/0, 255/255/255, 2/1/1; 300, 1000, 256 clamp to 255; negatives to 0; `EncodeKilled` 5, clamps of 0 and 99; kind 1 decode; a counts message of 3, 1, 0 bytes and a negative size, a kill message of 1 byte, kinds 2 and 255, `nullptr`: false; a failed decode leaves the outputs untouched; the constants.
- `TestHostageEndText`: the four texts exactly; `nullptr` for every other reason `None` .. `ZombiesEliminated` and past the end; the last-hostage text holds exactly one `%s`, the others no `%`; the kill-feed victim.
- `TestShowsHostageCounts`: mode 7 with Freeze, Live, Ended true; Idle, -1, 4 false; modes 0..6, 8, -1 never.
- `TestHostageLayout`: 1600x900, 1920x1080, 1024x768: the three frames equal, ordered, centred, above the clock, label and digits inside each frame.
- Server stages (one `TFHOSTAGETEST` line each, compared with the last `TFHostage` send): `hud-kill`, `hud-rescue`, `hud`.
- Branch notes: `SendCounts` / `SendKilled` / `EndText` are engine-bound server code (no unit harness exists for them, as for the rest of `tf_hostage_server`); they are exercised by the stages and the evidence run. The client draw and the message hook are shown by screenshots.

**Existing tests touched:** none (`tf_vip_rules::RoundEndText` still returns `nullptr` for the new reasons).

## Evidence (test build, `TF_EXPECT_KIND=test`, `cs_office`, bots, scratch `TF_LOADOUT_DIR`, own `dist\x64`)

Counts at the start (4 / 0 / 0) and after a kill and a rescue (3 / 0 / 1, 2 / 1 / 1), the kill-feed row, each round-end text (forced with the P15cm.1 stages `rescue`, `lastkill-rebel`, `lastkill-sf`, `lastkill-world`, `timeout`), a late-joining second client (counts at once), a client of `tf-base-397` joining a hostage server (no drop), the self-tests and a real-build smoke run.

## Deviations (recorded in the PR)

1. **Where the counts sit.** The description says "under the round clock" and the design "under the top-centre clock", but the round clock is at the bottom centre since P15y (human: "do not change the round time position"), under it is only the screen margin. The three frames sit centred just above the bottom clock (`LayoutHostage`); the top centre holds the team score frames and the player marks.
2. **Labels.** Text labels ALIVE / RESCUED / DEAD in the HUD code font (the design allowed "a hostage icon or the text"); two digit cells each (0 to 99; the wire carries up to 255).
3. **Stage names.** The design's one `hud` stage is three: `hud-kill`, `hud-rescue` (two shots in time) and `hud` (both).
