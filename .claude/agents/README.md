# hl — AI agent team

An adversarial, human-gated **Claude Code subagent team** that takes a feature from a raw requirement
to a pull request ready for human review. It is modeled on the team in
`D:\big-projects\configuration-service\.claude\agents`, which was adapted from the shared templates
`guidelines/basics/agents/templates` **v1.1.0**.

## The team

| Agent | Model | Responsibility |
| --- | --- | --- |
| [`product-owner`](product-owner.md) | opus | Turns a requirement into `goal.md` with every open question resolved, then a prioritized feature list, then dependency-ordered task folders. Defines WHAT and WHY. |
| [`architect`](architect.md) | opus | Turns the frozen tasks into a technical design: data model, indexes, API contracts, module layout, tests and an ER diagram. Defines HOW. Writes no production code. While the stack is undecided, it proposes options and asks the human to choose. |
| [`developer`](developer.md) | sonnet | Delivers **one** task: writes a plan, waits for approval, implements to the conventions, runs the tests and opens one pull request ready for human review. |
| [`designer`](designer.md) | opus | Outside the pipeline: creates and edits weapon v_ / p_ models in the human's live Blender (Blender MCP) on the project's named animation sets, adds mount bones, builds p_ models and compiles MDLs in `D:\big-projects\tactical-force\skins\build_<code>\`. Commits nothing to hl; ends with a hand-off list for the developer (import line, registry flags, data-file rows). Modeled on `D:\big-projects\tactical-force\blender\.claude\agents\designer.md`. |

The `reviewer`, `qa` and `ai-workflow-scribe` templates are not installed, so the developer opens
PRs that are ready for review, not drafts. To add those agents later, copy them from
`guidelines/basics/agents/templates/`, add the same wiring block, and switch the developer back to
draft PRs that are marked ready only after review and QA.

## Project wiring

Each agent file starts with a **"Project wiring — hl"** section. It was filled in on 2026-11-28 (task
P6) for the PrimeXT + Xash3D FWGS stack. Keep the three wiring blocks consistent with each other and
with the Conventions section of `CLAUDE.md`. The `designer` has a shorter wiring block limited to the
model and asset conventions (asset names, the animation sets, mounts, the skins folder); keep it in
step with the weapon-model bullets of `CLAUDE.md`.

```
Use the designer agent. Edit <weapon> in Blender: <what to change>.
```

## Running the pipeline

Ask for an agent by name. Each stage stops at a human-approval gate.

```
Use the product-owner agent. The requirement is <inline spec or doc path>. Create the goal,
feature list and dependency-ordered tasks in plans/. Stop at each approval gate.

Use the architect agent. Design each task in dependency order; stop for my approval.

Use the developer agent for task <N>. Plan first, stop for approval, then implement and open a
pull request.
```

## Artifacts (repo-file convention)

```
plans/<Monday>_<Friday>/
├── goal.md                    # product-owner
├── features.md                # product-owner
├── architecture.md            # architect (system design + Mermaid ER diagram)
└── <N>. <Task title>/
    ├── description.txt        # product-owner only (the WHAT)
    ├── architecture-design.md # architect (the HOW)
    └── implementation-plan.md # developer
```

Only the product-owner edits `description.txt`. Other agents send proposed changes through the
developer, who confirms them, and the product-owner makes the edit.
