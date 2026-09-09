# Thin orchestration skill

Scope: simplify the skill at the user's request while retaining recovery,
worktree ownership, authority, and exact acceptance evidence. No agent dispatch,
project-ledger migration, commit, push, or release is part of this change.

The entrypoint is reduced from 501 working-tree lines to 148. The pre-existing
uncommitted guidance to use focused checks during iteration and full gates on
the final candidate is retained. Optional CLI operations live in
`docs/operations.md`; old architecture guides are not mandatory execution policy.
UI metadata and both README introductions now match the smaller scope.

The coordinator may review ordinary changes directly. Independent review follows
risk, explicit requests, and repository policy. Phase changes or compaction do
not mandate a new coordinator. Built-in subtasks and user-requested separate
App tasks have distinct routing; current queued task IDs are treated as pending.
User pause takes effect even if helper state cannot be persisted.

Docs-drift decision: update the routine checker, its spec, and routine guide so
SKILL.md can route to a catalog without repeating every routine name. Retain
catalog/spec coverage checks. Replace fixed skill wording assertions with local
reference integrity checks; the docs-drift fixture exercises a thin entrypoint.
Existing campaign, ownership, persistence, and policy behavior is unchanged.

Local/static verification:
- `go test ./...`: passed after the checker change.
- `policy check --repo . --json`: passed, including 34 policy fixtures.
- `run-routine evidence-label-auditor --repo . --json`: passed.
- `run-routine docs-drift-checker --repo . --json`: passed after catalog routing fix.
- Skill frontmatter validator and `git diff --check`: passed.

These checks validate local code and document structure. They are not a live
multi-agent trial or proof of lower latency, better task outcomes, or deployment.
