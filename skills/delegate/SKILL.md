---
name: delegate
description: >-
  Decide whether to hand work to a subagent, which agent takes it, how to write its brief, and
  how to read what it returns. Use before each spawn of an agent, and before a batch of them.
---

# Delegate

A spawn costs a prefix of about 40k tokens on its first call, and every later call of this
session carries each word that the agent hands back. So hand off work that earns that cost, and
keep the hand-back short.

## When

- Delegate a read too large for this context, work that is independent and runs in parallel, and
  a side quest whose steps this session does not need.
- Do a lookup of 3 calls or fewer inline, as the spawn costs more than the calls.

## To whom

Pick the `lean` agent of the role:

- `lean:scout` finds code and facts, and changes nothing.
- `lean:runner` runs builds, tests and CI waits, and returns the failures.
- `lean:checker` verifies a batch of 5–10 findings.
- `lean:implementer` carries out a change whose spec is written, and commits each step.
- `lean:expert` takes work that needs judgment: an analysis, an open design, research. Say in the
  brief why the work needs it. A spec'd change goes to `lean:implementer` instead.

A built-in agent takes `model` and `effort` on the call. Set both to the role's, as it runs on the
session's top model otherwise.

## The brief

Write the brief so that the agent needs nothing else. It gives:

- the goal, and what is ruled out, such as a path, an approach or a finding already known;
- the paths to read, and never their contents, as the agent reads them itself;
- the scope: what it may change, and what it leaves, such as the plan, which it reads alone;
- the exact test targets, as paths checked to exist. An empty path can widen a test run to the
  whole suite;
- the stop condition;
- the form of the report and its cap, 300 words, what is left undone, and the file for any detail.

Give a fixer 2 or 3 findings, with their tests and gates, as one of 4 to 6 runs past its turns.
Ask it for a handoff after each finding, and for batched commands.

## The bans

The `lean` agents' own files hold these. A brief for any other agent gives them:

- No `git config` write. Without `extensions.worktreeConfig`, a linked worktree writes the shared
  `.git/config`, and every checkout then commits under it. A throwaway identity goes by
  `git -c user.name=NAME -c user.email=EMAIL` on each command.
- No `git stash` beside other worktrees: one stack serves them all, so two agents swap their
  uncommitted work. Copy files aside instead.
- No kill by name or pattern, such as `pkill -f`, and no cleanup of the machine. An agent stops a
  process it started alone, by its id.
- No push. The session merges the work and pushes it.
- No change to a test environment that other agents share.

Where a session commits as someone else, `git config --show-origin --get-regexp '^user\.'` shows
which file set the identity.

## Worktrees

- Inside a worktree, prefix no command with a `cd` to the main checkout. The command then runs
  there, while Edit and Write still change the worktree.
- `EnterWorktree` branches from the default branch, so reset the worktree to the work's base once
  it exists.
- `ExitWorktree` counts the commits it would discard against the default branch. Before a discard,
  check `git log BRANCH --not origin/BASE`.
- A background session refuses a write to the shared checkout, the plan's file too, so enter the
  worktree before the first write.

## Slices of one branch

- Keep the core whose design is hard, and hand off the independent slices, such as docs, test
  matrices and small steps. A new task with an open investigation goes to an agent whole.
- Each agent adds its own worktree from a WIP commit of the branch, as
  `git worktree add DIR -b wt/SLICE SHA`, and commits there.
- An agent that writes tests changes no production code, and reports a bug it suspects with its
  fixture.
- Take each slice by `git cherry-pick`, and fold it into the plan's order with
  `git commit --fixup` and `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash`. Check that the
  folded tree equals the tip before the fold, then remove the slices' worktrees.

## Results

- Spot-check one claim of the result against the source. Do not redo the work.
- After a build by several agents, audit each item of the plan against the code, not against the
  reports, which call work complete that is not.
- Judge an agent's work by what is on disk: its commits, `git status` and its files.
- Read a long result from its file with `jq` or `grep`, never `cat`.
- A guess of an agent's, such as "a flake", is no fact. Check it against the run's branch and its
  next commit before it goes into a question to the user.
- Where an agent stops at its turn limit, read its worktree first. Then resume it by `SendMessage`
  with a narrow ask, or finish by hand, as a third resume costs more than the work.
- A workflow's agent takes no `SendMessage`. An agent that you may resume goes by the Agent tool.

## Merging parallel work

- Run a large task as stages in sequence in one worktree, rather than as one large agent.
- Merge every agent's tip in a detached scratch checkout, and build and test it before a push. A
  merge without a conflict can still fail to build.
- Merge branches that touch the same files in stages, and build and test after each. Read each
  conflict for what it means, as a textual merge can undo a fix.

## At once

- Run no more agents at once than `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS` allows, or half the
  machine's cores where the variable is unset. The total has no cap.
- The Agent tool refuses a spawn past that cap, and queues none. Keep the queue yourself: start
  the next agent as one ends.
