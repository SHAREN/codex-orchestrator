---
name: codex-orchestrator
description: >-
  Supervise explicitly delegated engineering work across isolated worktrees and
  resumable tasks, preserving ownership, acceptance evidence, and the overall
  outcome. Use for requests to coordinate multiple workers or supervise an
  ongoing delivery queue. Ordinary coding, status questions, worktree operations,
  and reminders alone do not need this skill.
---

# Codex Orchestrator

Use the smallest coordination loop that delivers the user's outcome. This skill
adds recovery and ownership conventions; it does not require a particular team
size, independent reviewer, helper installation, or new conversation.
User instructions and current tool contracts take precedence over this guide.

## Choose the execution surface

- Handle bounded work in the current task. Use delegation only when authorized
  and when an independent subtask would benefit from it.
- Use built-in subagents for subtasks of the current request. Assign disjoint
  write ownership; do not assume subagents automatically have isolated files.
- Use `create_thread` only when the user explicitly requests a separate task.
  A request for delegation alone does not authorize sidebar task creation.
- Use a heartbeat for requested recurring or later work; do not add one merely
  because a worker is active. Use available wait tools for foreground supervision.
- Keep the current coordinator across phases and compaction. Handoff only for
  a concrete recovery or ownership need, using an authorized execution surface.

## Establish scope and ownership

Read the affected repository's rules, git/worktree state, relevant source, and
existing task state. Inspect current worker status before dispatching anything
that might duplicate existing work. Read roadmap and review documents only as
needed to resolve scope or acceptance.

Define the outcome, allowed paths, acceptance checks, dependencies, and stop
condition. For work spanning packages, retain the umbrella outcome and remaining
scope; completion of one package is not completion of the user's request.

Give mutable workers isolated worktrees when changes need independent commits
or integration. Record each worker's worktree, base, branch, and write ownership.
Serialize overlapping files, migrations, and shared contract changes unless a
specific coordination plan makes concurrent work safe. Preserve unrelated dirty
or unpushed work. Choose concurrency from independent work, not available slots.

A worker contract needs only:

- The concrete outcome, scope, non-goals, and owned paths.
- Reachable source-of-truth files and relevant base/worktree details.
- Acceptance checks, evidence needed, and any actual authority limits.
- Dependencies, stopping conditions, and where to return results.

Ignored or untracked files in the coordinator checkout may be absent in a new
worktree. Embed the needed content or provide a verified absolute read-only path.
Workers are not alone in the codebase: preserve others' changes and report
conflicting ownership. Do not start nested agents unless explicitly authorized.

## Dispatch and resume

Use the current tools' schemas rather than copying historical tool payloads.
For separate Codex tasks, call `list_projects` before `create_thread`; select
worktree execution for a Git project unless the user requested its saved checkout.
Omit model, reasoning, and starting-state overrides unless requested.
Pass a plain task contract without manually adding provenance XML.

A queued `create_thread` result may contain `clientThreadId`; it is not a usable
`threadId`. Record the returned identity and pending setup state, then resolve the
real task before sending messages or reporting that a worker is running. Do not
dispatch a duplicate to bypass setup failure. Legacy ledgers may retain older
pending-ID fields; preserve them as historical state, not current API arguments.

For built-in agents, use their returned agent IDs and collaboration tools.
For separate tasks, use `wait_threads` with returned cursors for compact progress;
use `read_thread` when a specific message or blocker needs inspection. Check the
worktree and commit before accepting a completion claim. An active label alone
is not evidence of progress, and silence alone is not evidence of failure.

## Durable state and recovery

Keep one authoritative record of the outcome, remaining work, owners, execution
IDs, worktrees, accepted SHAs, checks, authority, blockers, and next action.
Reuse an existing project ledger. For a new lightweight run, a compact state file
is sufficient; do not require a ledger plus multiple manually maintained reports.
Generate status/context views only for a handoff, material change, or user request.

If the project already uses the helper, preserve its schema and campaign state.
Use [helper operations](docs/operations.md) for reconciliation, campaign checks,
and optional generated reports. Helper output establishes local/static facts;
it cannot prove runtime behavior or grant permission for external actions.

When resuming, reconcile the record with current git/worktree and task evidence.
Continue the existing owner when useful work remains. Take over only if the owner
is unavailable, abandoned, demonstrably stalled after a targeted follow-up, or
explicitly replaced by the user. Record ownership transfer and preserve the old
worktree's useful changes. Restarting must not silently discard work or scope.

## Verification and integration

Match verification to the change and repository requirements. Iterate on the
fastest scoped signal; run the required full gate on the final candidate rather
than after every edit. Repeat checks when changes or failures justify them.

The coordinator can review ordinary changes directly. Use independent review
when requested, required by project policy, or justified by money paths,
migrations, concurrency, security boundaries, or shared contracts. Do not add
external-model review by default. Record required-but-unavailable review as
blocked/not-run; never report it as passed.

Review the exact base and final SHA, scope, diff, and relevant check results.
Return findings to the current owner when available. Recheck the changed paths
and their affected behavior; do not restart every gate mechanically.

Integrate only accepted changes within existing authorization. Verify the actual
integration branch and merged result before push or cleanup. Preserve unmerged,
unpushed, dirty, or otherwise unaccounted-for work. Record the final SHA and
merge/push/worktree disposition; reviewed, merged, pushed, and deployed are
separate facts. A reviewer may fix code only when explicitly assigned ownership.

Use evidence labels when they clarify acceptance:

- `local/static`: inspected source, local tests, builds, or repository state.
- `proxy/advisory`: indirect observations or external-model advice.
- `direct`: observation of the exact authorized runtime, device, or provider action.
- `blocked`: required evidence or authority is unavailable.

Never promote local or proxy evidence into production, provider, or device proof.
Reuse the user's existing authorization; ask only for genuinely missing scope,
decisions, or authority. Review success does not itself authorize deployment,
production writes, payment/provider actions, or destructive cleanup.

## Monitoring and stopping

For requested continuous work, reuse one monitor for the coordinator and outcome.
Read dynamic state on wakeup rather than embedding a stale worker list. Verify
persisted automation settings after changes. Stay quiet while nothing actionable
changes; notify on completion, failure, material change, or required user action.

Continue remaining authorized work until the overall acceptance criteria are met,
a concrete dependency blocks progress, or the user pauses. Do not invent new
roadmap scope to keep workers busy. On user pause, stop dispatching immediately
and pause the monitor; persist that decision without letting a broken helper
prevent the stop. Distinguish paused or blocked from completed.

For helper-backed campaigns, run `campaign pause-check` before claiming normal
campaign closure. A denied check means reconcile the remaining scope or record
the actual blocker/user pause, not declare completion from an empty worker queue.
