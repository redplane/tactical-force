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
  `plans/2026-11-23_2026-11-27/primext-investigation.md`. Never edit the engine submodule.
- **Game-code changes:** PR into `redplane/PrimeXT` (`tf/<slug>` branch from the latest `tf-base-N`
  tag), tag `tf-base-N+1`, then a PR in `hl` that bumps the `game/primext` gitlink.
- **Build/run:** `scripts\build-engine.bat x64`, `scripts\build-game.bat`,
  `scripts\run.bat x64 +map <map>`.
- **Pull requests:** GitHub, merge commits, branch `features/<slug>`. Agents may merge their own PR
  once its tests pass; deleting repos or branches needs explicit human confirmation.
- **Never commit** Valve/Counter-Strike game content (maps, WADs, models) or large screenshots.
- **Weapon assets:** models in `models/weapons/<code>/{v,p,w}_<code>.mdl` (related files such as
  `T.mdl` keep the stem); main fire sound `sound/weapons/<code>/<code>.wav`, other sounds
  `<role>_<code>.wav` (a sound shared by every weapon: `sound/weapons/<role>.wav`); HUD sprites `sprites/weapons/<code>/<role>_<code>.spr`; ammo types the same
  under `ammo/<ammo>/`. In `v_`/`p_` models, attachment 0 is the muzzle and attachment 1 the shell
  ejection. Third-party assets reach a dev install only via
  `scripts\import-dev-assets.bat` and are never committed.
- **New weapon → update the FGD:** every task that adds a weapon must also update the level-editor
  definitions in `content/tactical-force/tactical-force-cs.fgd`: the `armoury_entity` item list
  (the weapon's CS item index, labelled `weapon_<class> (CS <name>) [TF]`) and the header comment
  that lists the kept items. Keep the file's CRLF line endings.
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
