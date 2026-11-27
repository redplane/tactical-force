# hl — working agreement

The tech stack for `hl` is **not decided yet**. Until it is, the source layout, build/test commands
and code-hosting platform are placeholders in the **"Project wiring — hl"** block at the top of each
agent under [.claude/agents/](.claude/agents/README.md). When the stack is chosen, fill in that block
in all three agent files and the **Conventions** section below.

An AI agent team (`product-owner` → `architect` → `developer`, each stopping at a human-approval
gate) lives under `.claude/agents/`. It was modeled on the team in `D:\big-projects\configuration-service`.

## Conventions

- **Stack:** _TBD_. Until it is decided, the architect raises the choice as an open question and
  never picks one silently.
- **Guidelines:** _TBD_. If the shared guidelines submodule is added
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
