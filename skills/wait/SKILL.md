---
name: wait
description: >-
  Wait on work without holding the turn or the cache: run it in the background, watch for a
  change of state, and bound a foreground wait. Use when starting a build, a test run, a CI run or a
  deploy, when about to poll, or when scheduling a wake-up.
---

# Wait

A foreground poll holds the turn, and a wait past the cache's life pays a rewrite of the whole
context. The 5-minute cache covers an agent, and the 1-hour cache the main session.

## Run it in the background

- Run what takes over a few seconds with `run_in_background: true`, unless the next step needs it,
  and go on. Its notification wakes Claude.
- Watch CI and deploys with a `Monitor` that prints only on a change of state, failures and
  timeouts included. Run its command once in the foreground first, to check its output.
- Build no dashboard or poller unless the user asks for one.
- Send a background command's output to a file, and read it once the command ends. A pipe into
  `tail`, `head` or `grep` reports that stage's exit code, so a failed build ends with 0.
- Wait on a process by its notification, or on a file that it writes as it ends, never by
  `pgrep -f` or `pkill -f`. The pattern is in the caller's own command line, so it matches the
  caller.
- Start a long watch from the main checkout, or pass `gh` its `-R OWNER/REPO`. A watch keeps the
  directory it starts in, and once that worktree is removed, each later call fails with no result.
  Stop the tasks that run in a worktree before removing it.

## Poll CI

- A failed poll prints a line: never hide its command's error, as `|| echo '[]'` does.
- Where `gh pr checks` has no `--json`, as in an older `gh`, poll `gh run list --branch BRANCH
  --json databaseId,event,status,conclusion` and `gh run view ID --json conclusion,jobs`, or read
  `commits/SHA/check-runs` through `gh api`.
- `gh pr checks` exits 8 while a check is pending, so under `pipefail` a pipe from it reads as a
  failure. Take its output into a variable first.
- Judge a pull request's checks once each check that its workflows run is listed, as a required
  check can register after the others.
- Take each check's latest run, and never stop on a cancelled one. A push starts a `push` run and a
  `pull_request` run, and an edit of the body starts new runs of the checks that read it.

## Bound a foreground wait

- Bound it with `timeout 240`, inside the 5-minute cache, which leaves a minute for the call that
  reads the result. The lean plugin's hook denies a foreground poll that no such bound covers.
- Schedule a wake-up within 270 s, or after 1,200 s or more, never near 300 s. A wake-up under 270 s
  keeps the cache warm, and a later one pays the miss anyway, so it waits long enough to spread it.
- A workflow notifies as it ends: set no fallback wake-up.
- A subagent on the 5-minute cache waits 4 minutes at most, then writes a handoff and ends.

## Before and after a push

- Before a push, run the fast CI checks locally, such as linters and rule checks, with the tests
  that cover the change.
- After a failed run, tell a flake from a regression by its log, reproduce the failed target
  locally, and push once. Where the log shows a one-off failure, such as a proxy's stream error,
  `gh run rerun ID --failed` runs the failed jobs again.
- Check a token's scopes before a plan relies on them.
