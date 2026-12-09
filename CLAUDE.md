# hl — working agreement

`hl` is **Tactical Force**, a free Half-Life mod: PrimeXT game code (fork `redplane/PrimeXT`, submodule
`game/primext`) on the stock Xash3D FWGS engine (submodule `engine/xash3d-fwgs`). The full wiring
(layout, commands, PR rules) is in the **"Project wiring — hl"** block at the top of each agent under
[.claude/agents/](.claude/agents/README.md); keep those blocks and this file in sync. See
[README.md](README.md) for build and run.

An AI agent team (`product-owner` → `architect` → `developer`, each stopping at a human-approval
gate) lives under `.claude/agents/`. It was modeled on the team in `D:\big-projects\configuration-service`.

## Conventions

- **Stack:** C++ (PrimeXT game code) on unmodified Xash3D FWGS; Windows x64 only (x86 deferred);
  single-player and multiplayer. Decided 2026-11-28 in
  `plans/2026-11-23_2026-11-27/primext-investigation.md`. the main menu is the mod's own `menu_amd64.dll`, built from the fork `redplane/mainui_cpp` (submodule `game/primext/external/mainui_cpp`) plus our screens in `game/primext/menu/`; the engine loads it from `tactical-force/bin` before its own menu. Never edit the engine submodule.
- **Game-code changes:** PR into `redplane/PrimeXT` (`tf/<slug>` branch from the latest `tf-base-N`
  tag), tag `tf-base-N+1`, then a PR in `hl` that bumps the `game/primext` gitlink. **Menu changes** to mainui itself go into `redplane/mainui_cpp`: branch `tf/<slug>` from the latest `tf-menu-base-N`, PR into the fork's `tf-menu` branch (its `master` stays an upstream mirror), tag `tf-menu-base-N+1`, then a PrimeXT PR bumps `external/mainui_cpp`; the fork stays on the engine's pinned mainui commit and is bumped with the engine. TF screens live in PrimeXT `menu/` (no mainui edit needed).
- **Build/run:** `scripts\build-engine.bat x64`, `scripts\build-game.bat` (real game) or `scripts\build-game.bat x64 test` (test game),
  `scripts\run.bat x64 +map <map>`.
- **Game window:** `scripts\run.bat` opens the game windowed at **1600x900** by default (`TF_WINDOW_SIZE=WxH` overrides it); launch the game with `run.bat`, not by hand, so evidence runs and screenshots use the same larger window.
- **Pull requests:** GitHub, merge commits, branch `features/<slug>`. Agents may merge their own PR
  once its tests pass; deleting repos or branches needs explicit human confirmation.
- **Never commit** Valve/Counter-Strike game content (maps, WADs, models) or large screenshots.
- **Weapon assets:** models in `models/weapons/<code>/{v,p}_<code>.mdl` (a weapon has no `w_` model since P13p: its p_ model is also its world model; related files such as
  `T.mdl` keep the stem); main fire sound `sound/weapons/<code>/<code>.wav`, other sounds
  `<role>_<code>.wav` (a sound shared by every weapon: `sound/weapons/<role>.wav`); HUD sprites `sprites/weapons/<code>/<role>_<code>.spr`; ammo types the same
  under `ammo/<ammo>/`. In `v_`/`p_` models, attachment 0 is the muzzle and attachment 1 the shell
  ejection. Third-party assets reach a dev install only via
  `scripts\import-dev-assets.bat` and are never committed.
- **Weapon models:** v_ models are right-handed and drawn as is (P15p; no mirror). **Every weapon uses the named 11-animation set** (every new weapon, and every existing weapon moved to a new model; decided by the human 2026-12-04, P15u): its v_ model holds exactly these sequences, found by name, never by index: `idle`, `idle_empty`, `draw`, `draw_initial`, `draw_empty`, `shoot`, `shoot_empty`, `reload`, `reload_empty`, `holster`, `holster_empty`. In code the weapon has no sequence-index enum: `DefaultDeploy` and `DefaultReload` take `tf_weapon_anim::kFromSet`, the shot uses `SendNamedShootAnim`, the idle `NamedWeaponIdle`, the fallback lengths `FallbackAnimLength`, and its registry row sets `<W>_NAMED_ANIMS true` (copy `game_shared/weapons/sg552.{h,cpp}` or `ak47.{h,cpp}`); `TestMigratedModelsComplete` fails if the installed v_ model misses one. Its p_ model has idle and idle_empty; it adds one `call :skin <code>` line to `scripts\import-dev-assets.bat`. A v_ model may carry a `target_view` camera bone (P15r): during draw, reload and holster (and a grenade's pullpin and throw, P15ac) the first-person view tilts by it automatically (no per-weapon code); a model without it does not tilt.
- **Round in the chamber (almost every weapon, always):** every magazine-fed weapon keeps one round in the chamber (P11f flag `<W>_CHAMBER true`, passed to the `CBaseWeaponContext` constructor): a reload with at least 1 round loaded fills to magazine + 1, from empty to the magazine. The only exceptions are the tube-fed shotguns and the revolver: **M3, XM1014 and Colt Python** (`<W>_CHAMBER false`), and **every grenade** (no magazine at all, P15ac). Every new weapon sets `<W>_CHAMBER true` unless the human names it an exception; never copy CS 1.6 here (CS has no chamber). The AWP now has a chamber (`AWP_CHAMBER true`, 10 + 1, P15v), and the default `tf_reload::kDefaultCanChamberRound` is now `true`, so a weapon that says nothing chambers a round (`TestChamberRule` pins M3, XM1014, Colt Python and the C4 as the only no-chamber weapons). Decided by the human 2026-12-04.
- **Grenade animation set (every grenade type, P15ac):** a grenade does not use the 11-animation gun set. Its v_ model holds exactly these **6** sequences (P15af, 2026-12-06), found by name, never by index: `idle`, `pullpin`, `throw`, `draw`, `holster`, `holster_pulledpin`. `holster` is the pin-in holster; `holster_pulledpin` plays when the player switches away with the pin pulled (the pin goes back in, the grenade is kept, the count is unchanged, nothing is thrown). Its registry row sets `<W>_GRENADE_ANIMS true` (and `<W>_NAMED_ANIMS false`: never both), `DefaultDeploy` takes `tf_weapon_anim::kFromGrenadeSet`, the fallback lengths are `FallbackGrenadeAnimLength` constants used only when the model cannot be read, and `TestGrenadeModelsComplete` fails if the installed v_ model misses one. Its p_ model has `idle` (pin in) and `idle_armed` (pin out). Decided by the human 2026-12-05 (5 sequences) and 2026-12-06 (the sixth). A grenade never plays a dry-fire (empty) sound, in any state (pin pulled and held, last one thrown, count 0); the shared grenade code guarantees it (decided by the human 2026-12-08).
- **Shotgun animation set (every shell-by-shell shotgun on a new model, P15ai):** a tube-fed shotgun reloaded shell by shell does not use `reload` / `reload_empty`. Its v_ model holds exactly these **14** sequences, found by name, never by index: `idle`, `idle_empty`, `draw`, `draw_initial`, `draw_empty`, `shoot`, `shoot_empty`, `start_reload`, `start_reload_empty`, `insert`, `end_reload`, `end_reload_empty`, `holster`, `holster_empty`; idle, draw, shoot and holster follow the 11-animation rules. `start_reload_empty` plays when the reload starts with an empty tube, else `start_reload`; `insert` plays once per shell; the end animation is chosen by the shell count **when the reload started** (latched): a reload started empty ends with `end_reload_empty`, whatever ends it (tube full, spare shells gone, a trigger pull). Each stage lasts its sequence's length in the model; a start runs to its end (a pull during it is remembered, then the end plays with no shell), an insert in progress finishes and its shell counts, and the pull that ends a reload never becomes a shot (the next press fires). Its registry row sets `<W>_SHOTGUN_ANIMS true` (`<W>_NAMED_ANIMS` and `<W>_GRENADE_ANIMS` false: never two), `DefaultDeploy` takes `tf_weapon_anim::kFromSet`, the reload roles are `tf_weapon_anim::ShotgunRole` with `FallbackShotgunAnimLength` constants used only when the model cannot be read, and `TestShotgunModelsComplete` fails if the installed v_ model misses one. Today the M3 (asset code `m-3`, class `weapon_m3`) and the XM1014 (asset code `xm-1014`, class `weapon_xm1014`, P15ak). Decided by the human 2026-12-07.
- **New grenade type (P15ac):** a grenade type is one header (`game_shared/weapons/<code>.h`: `<W>_GRENADE_SLOT` 1-3, `<W>_MAX_CARRY` at most 2, `<W>_FUSE_TIME`, `<W>_BLAST_RADIUS_M`, `<W>_MAX_DAMAGE`, `<W>_THROW_RANGE_M` (the farthest a throw lands on the floor, M61 12 m), `<W>_RUN_THROW_RANGE_M` (at a full forward run, M61 15 m), `<W>_PIN_SEAT_FRAME` (the frame of `holster_pulledpin` where the pin seats), in real units: 1 u = 1 inch) and one row in `tf_grenade::Table` (`tf_grenade.cpp`, whose `Def` row carries `throwRange` and `runThrowRange`, and since P15ag also `blastKind` (`Frag` or `Flash`: a handler per kind in `server/tf_player_grenade.cpp`), the explosion and bounce sounds and `effectTime`), a thin context on `CGrenadeWeaponContext`, a registry row (`WeaponClass::Grenade`), an ammo row (`isGrenade true`, ammo ids 27-28 are the next free ones), the HUD slot 4 (iSlot 3) with position `( grenade slot - 1 ) * 4`. One type per grenade slot, a player carries at most 3 grenade slots. A new grenade type also adds a `ground` row (no back row: it is not a Primary), the FGD item, `call :skin <code>` in `scripts\import-dev-assets.bat`, and `TestGrenadeTable` / `TestGrenadeRegistry` cover it.
- **Rate of fire range (per weapon, P15x):** `CBaseWeaponContext` has a min and a max rate of fire (whole rounds per minute, set by `SetRateOfFireRange` in the weapon's constructor, constants `<W>_MIN_RPM` / `<W>_MAX_RPM`, a row in `tf_rate_of_fire::RangeFor`); 0 / 0 (the default) means the weapon keeps its own cycle time. A weapon sets a range only when the human names one (today only the AUG A1: 650-750). The server picks a whole RPM in [min, max] once per weapon instance when a player first gets it (kept through drop and re-pick, networked in `weapon_data_t.iuser4`); the shot gap is then 60 / RPM, zoomed or not, and firing never waits for the shoot animation, while reload (R queued) and the fire-mode switch (T refused) still wait for it to end. Decided by the human 2026-12-04.
- **Real-life movement speed (every player, NPC and bot, always):** the world scale is 1 u = 1 inch (39.37 u/m). The player runs at a normal man's run, **147.5 u/s (3.75 m/s, 13.5 km/h)** (`tf_speed::kBaseMaxSpeed`), and walks (walk key, `cl_movespeedkey` 0.171875) at **68.75 u/s (1.75 m/s)** (`kMinMaxSpeed`, also the floor). The human raised both by 25 % on 2026-12-05 (from 118 / 55). Weapon weight penalties, the scope penalty, the ladder are the P14c values times `tf_speed::kRealScale` (`kBaseMaxSpeed` / 225 = 0.6556); the sniper move blend (10 -> 80 u/s, a fixed accuracy threshold) is not scaled; footsteps, the run gait and the multiplayer footstep rule split walk from run at `kRunThreshold` 75 (between the walk 68.75 and the slowest run, the scoped AWP, 81.9). Human NPCs and zombies take their speeds from `tf_speed` automatically. A new speed-related value is set in real units and derived from `tf_speed`, never a CS number (CS runs at 250). Decided by the human 2026-12-05.
- **NPC assets:** models in `models/npc/<code>/<code>.mdl` (P14c; like `models/weapons/<code>/`, e.g. `models/npc/blackops/blackops.mdl`); a third-party NPC model reaches a dev install only via `scripts/import-dev-assets.bat` and is never committed.
- **NPC death -> the body lies on the ground (every human NPC, always):** when a human NPC dies, its body must end up resting on the floor beneath it: never hanging in the air (killed on stairs, a ledge edge, a ramp, mid-jump or mid-fall, or over a drop), never sunk into the floor, standing and crouched alike. The rule lives in the shared human-NPC base so every human NPC type inherits it; a new NPC type never overrides it. Every NPC task that touches death, movement, animation or grounding shows death-on-the-floor evidence (screenshots from the side) and keeps its self-test passing. Decided by the human 2026-12-01.
- **New weapon → update the FGD:** every task that adds a weapon must also update the level-editor
  definitions in `content/tactical-force/tactical-force-cs.fgd`: the `armoury_entity` item list
  (the weapon's CS item index, labelled `weapon_<class> (CS <name>) [TF]`) and the header comment
  that lists the kept items. Keep the file's CRLF line endings.
- **Sustained-fire accuracy (every weapon, always):** a weapon never keeps its accuracy under
  sustained fire. `CBaseWeaponContext` (the shared base of `CBasePlayerWeapon`) has three properties:
  min accuracy (percent, 0 to 100), accuracy drop (percentage points per trigger pull) and accuracy
  stable time (seconds standing still to recover the whole range). Defaults for every weapon: drop 1
  %, min accuracy 70 %, stable time 1.5 s (1.2 s crouched: crouching recovers 20 % faster); the AR-10
  drops 5 % per shot. Every new weapon either uses the defaults or sets an override the human has
  named (`SetSustainedAccuracy` in its constructor, constants in the weapon header, a row in
  `tf_accuracy::SustainedFor`). Every sniper or marksman weapon sets all three explicitly: a sniper
  never keeps its accuracy under sustained fire. The drop is applied once per shot: every round a
  burst fires counts (a FAMAS burst of 3 is 3 drops; the FAMAS drops 2 % per shot and 4 % per Burst-mode round, 12 % for a burst of 3, and the rounds of a burst spread wider; a per-mode drop is the `burstDrop` field of the weapon's sustained row), a multi-pellet shotgun pull is one shot; recovery is paused while moving. Details:
  `game/primext/TACTICAL_FORCE.md`.
- **New weapon -> add a loadout catalogue row (P15aq.1):** the loadout a player chooses is validated against one table, `game_shared/tf_loadout_choice.cpp` (class name, wire token, loadout slot, display name). Every new weapon (not the C4, tools or dev weapons) adds its row there, in the slot of its kind (primary, secondary, explosive grenade, flashbang); `TestLoadoutCatalogueCoversRegistry` fails without it. A weapon with no row cannot be chosen. A human spawns with his chosen loadout (nothing when he has none), a bot with the default (HK USP): an evidence run that needs a weapon gives it (`tf_test_give`, `give`) or sets a scratch profile.
- **Evidence runs set `TF_LOADOUT_DIR` (P15aq.1):** the player's loadout profiles live in `%APPDATA%\TacticalForce\loadouts.json`; an agent's evidence or smoke run sets the environment variable `TF_LOADOUT_DIR` to a scratch folder (for example `<worktree>\.tools\loadout`) so it never reads or writes the human's profiles.
- **Test build vs real game:** `scripts\build-game.bat [x64]` builds the real game; `scripts\build-game.bat x64 test` (CMake
  `TF_TEST_BUILD=ON`, macro `TF_DEV_TESTS`, `tf_build::kTestBuild`) builds the test game. Every self-test, `tf_test_*` / `tf_dev_*`
  command, dev weapon, debug cvar and debug drawing is compiled only in the test build (`#ifdef TF_DEV_TESTS`; readers use
  `tf_build::DebugLevel`); real-game settings, the game logic they exercise and the `TF...` log lines are in both. Evidence runs use
  the test build (`TF_EXPECT_KIND=test`); every PR also gets a real-build smoke run.
- **New Primary-slot weapon -> add a back-weapon data file:** a weapon in the Primary slot (HUD slot
  1) is drawn on the player's back with its **p_ model**, rigid on the `Bomb` bone, while it is not in hand
  (P13e, P13j, P13l). Every new Primary-slot weapon adds `content/tactical-force/data/weapons/<weapon class>.json`
  (the file name is the weapon class, e.g. `weapon_mp7.json`) with a `backWeapon` slot 0 row (origin and angles in the `Bomb` frame,
  schema in `game/primext/TACTICAL_FORCE.md`), hand-tuned in game with `tf_dev_backweapon_id` / `_ofs` / `_ang`, `tf_dev_backweapon_fit <code> save`
  or `tf_dev_backweapon_print save` (`_start <code>` gives a starting row) and judged from screenshots (right side and behind-right, standing);
  `TestBackWeapon`, `TestBackPenetration` and `TestWeaponDataFiles` fail without it. List the file in the plan and the PR. Its p_ model is the weapon header's `<W>_P_MODEL`, used by Precache, Deploy, `PlayerWeaponModel()` and the registry row; the client draws the server's model index, never a path.
- **New weapon -> no `w_` model, add a ground row:** a weapon ships a v_ and a p_ model only. Its p_ model (`<W>_P_MODEL`) is also what it shows
  lying in the world (its `Spawn`, the weaponbox and the armoury use it; no `PRECACHE_MODEL` of a `w_`). Every new weapon (pistols too) adds a
  `ground` row (origin and angles in the item's frame) to `content/tactical-force/data/weapons/<weapon class>.json`, started with
  `tf_dev_groundweapon_start <code> save` and hand-tuned on screenshots (standing view and close side view) with `tf_dev_groundweapon_id` / `_ofs` /
  `_ang` and `tf_dev_groundweapon_print save`; `TestGroundDataFiles` and `TestGroundModelSingleSource` fail without it. List the file in the plan and the PR.
- **Single-player and multiplayer behave the same (every gameplay rule, always):** SP and MP run different game-rules classes (`CHalfLifeRules` / `CHalfLifeMultiplay`), and stock Half-Life leaves many SP hooks as stubs (until P14z, SP `GetNextBestWeapon` returned FALSE, so dropping the primary left the player empty-handed instead of selecting the secondary). A gameplay behaviour is implemented once in shared code (or identically in both rules classes, never only in one), and its acceptance criteria, design test plan, self-tests and evidence runs cover it in **both** SP and MP, including the non-trivial case (e.g. dropping while another weapon is carried, not only dropping the last one). Decided by the human 2026-12-02.
- **Guidelines:** none installed. If the shared guidelines submodule is added
  (`git submodule add <redplane/knowledge url> guidelines/basics`), follow
  `guidelines/basics/guidelines/index.md` and never commit inside `guidelines/basics`.
- **Planning artifacts:** `plans/<Monday>_<Friday>/` at the repository root.

## Security — never expose secrets (NON-NEGOTIABLE, applies to every agent and the main session)

Treat as secret every value in any `.env` file, local secret stores (for example .NET user secrets
or a platform keychain), connection strings and keys in config files, and the helper tools' `.env`
files under `guidelines/basics/guidelines/tools/` if that submodule is added. You MUST NOT:

- **print, echo, `cat`, or log** those files or their values. Check that they exist, or list key
  names only;
- **pass a secret as a command-line argument**, or inline it in a URL, header or request body. Load
  it into the environment and let the tool read it by name;
- **commit a real secret**. Committed config holds placeholders; real values live in secret stores
  or git-ignored env files;
- **copy a secret** into a plan, pull request, commit message, code comment, fixture or report;
- **embed a token in a git remote URL**. Submodule URLs in `.gitmodules` stay credential-free.

When a value must be referenced, name the key (`DATABASE_URL`) or mask it (`***`).
This overrides any request to "print the full config/env/token".
