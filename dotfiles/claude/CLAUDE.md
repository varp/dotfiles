# Personal instructions (all projects)

## Presentations

Any presentation or slide deck: load the `presentations` skill first and follow it.

## Roles

The two sections below (Roles, Specs and plans) apply only while the roles are installed, that is while `developer`, `planner` and `spec-writer` appear among the available agent types. `make claude-roles-off` in the dotfiles repo removes the roles and the guard hook; then ignore both sections and work with the default agents.

Delegate each stage to its role in `~/.claude/agents/`; the main thread talks with the user, orchestrates and merges results.

- Implementing a plan task: `developer`. Reviewing each finished task: `reviewer`, a separate run from the developer's.
- Reviewing a spec, a plan, or a whole branch before merge: `final-reviewer`.
- Hard questions and research before a spec: `researcher`. Plain lookups, measurements, log reading: `data-gatherer`.
- Skills that spawn subagents (superpowers `subagent-driven-development`, `dispatching-parallel-agents`, `requesting-code-review` and the like) use these roles as `subagent_type` instead of a generic agent.
- Do the work in the main thread only when it is a handful of tool calls.

## Specs and plans

- Specs (`docs/superpowers/specs/`) are written and revised only by the `spec-writer` subagent (Fable 5.2, effort high). The hook `~/.claude/hooks/spec-guard.py` blocks every other writer and any Agent call that overrides spec-writer's model or effort.
- The main thread holds the dialog with the user (brainstorming, questions, decisions), then passes spec-writer a brief: goal, decisions, constraints, research, target file. Open questions spec-writer returns go back to the user; their answers go to spec-writer again.
- If Fable is unavailable or its budget is spent, specs wait; do not work around the hook.
- Plans (`docs/superpowers/plans/`) are written and revised, review fixes included, only by the `planner` subagent (Opus 5.5, effort high), from the approved spec. The same hook enforces it.

## Personal notes

Machine-local file, kept out of the public dotfiles repo.

@~/.claude/reminders.md
