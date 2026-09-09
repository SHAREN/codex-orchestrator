# Optional helper operations

Read this when a project already uses `.codex-orchestrator/ledger.json` or needs
persistent coordination beyond a compact state file. `SKILL.md` owns execution
policy. Older guides describe optional helper capabilities and historical
workflows; they do not require extra roles, reviewers, reports, or sessions.
Use current App tool schemas for task and automation operations.

## Reconcile existing state

Inspect the ledger and actual git/worktree/task state before writing. Do not
initialize over an existing ledger. When differences are understood:

```bash
codex-orchestrator observe --repo . --reconcile --write --json
```

The helper reconciles local facts. It does not dispatch, accept, merge, push,
schedule, or establish runtime evidence. Record real task IDs after setup;
never treat a queued client ID as an active task ID.

For task fields and schema-compatible updates, consult
[CLI usage](v2-usage.md). Preserve existing state rather than rewriting the
ledger into a new format as part of ordinary delivery.

## Multi-package campaigns

For a helper-backed run spanning packages, record the user-authorized scope:

```bash
codex-orchestrator campaign set --id CAMPAIGN --outcome "umbrella outcome" \
  --authority "select the next named campaign package" \
  --status active --exit-criterion "all named lanes closed" \
  --remaining-package PKG-A --remaining-package PKG-B
codex-orchestrator campaign pause-check --repo . --json
```

Replace placeholders with the actual scope and authority. Keep remaining packages
and current package accurate. A denied normal closure check requires reconciling
remaining work, not bypassing it. Record `completed` only with exit evidence;
record `blocked` with the concrete dependency, or `user-paused` when asked to stop.
User pause takes effect immediately even if persisting helper state fails.

## Generated views

Generate these only when useful to a user or handoff; they are derived views,
not additional sources to maintain independently:

```bash
codex-orchestrator status --repo . \
  --write-summary .codex-orchestrator/status.md
codex-orchestrator context --repo . \
  --write-file .codex-orchestrator/context.md
```

For a requested monitor, inspect existing automations and reuse the matching
coordinator monitor. Verify schedule, status, target task, and dynamic prompt
through the App after creation or update. Use a real target task ID. Avoid
fixed worker lists and notifications for unchanged state.

Consult [heartbeat/watchdog mechanics](v2-persistent-ledger-and-heartbeat.md)
only to diagnose persistence or missed wakeups, and
[routine commands](routines/README.md) only when a named routine is needed.
Routine reports remain local/static or blocked unless stronger evidence is
actually captured. Any executable gate must be trusted and in scope.
