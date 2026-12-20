---
name: ci
description: >-
  Write a repository's GitHub Actions workflows: short jobs that run on every pull request, long
  jobs that wait for a ready stack on the default branch, post-merge jobs that gate no merge, and
  what every job sets. Use when writing or editing a workflow, or when CI's runners queue.
---

# CI jobs

A repository sorts its jobs into short and long ones, and gates the long ones, as CI's load
follows them. A stack of pull requests then takes the runners once, on its top, and stacks take
them in turn. A job that would hold each landing too long may be of a third kind, which runs after
the merge.

## The repository's rules

The rules below hold in every repository. Its CLAUDE.md names facts alone: its jobs, which of
them are long and which are post-merge, the checks its ruleset requires, and its known flakes.

## 1. Short, long and post-merge jobs

A job is short where its `timeout-minutes` is 15 or less, on one hosted Linux runner: lint, a
build, unit tests. A job is long where it takes more time, a matrix, or a runner that costs more,
such as macOS, Windows or a larger one. Integration and end-to-end tests are long.

A short job runs:

- on each pull request, a draft too, whatever its base;
- once per commit, on its push;
- on each push to the default branch.

A long job runs:

- on a ready pull request alone, as section 2 gates it: on its push, or as its draft goes ready;
- on each push to the default branch.

A post-merge job gates no merge, as its time would hold each landing too long. A job is post-merge
only where the repository's CLAUDE.md names it so: any other stays short or long, whatever its
time. A post-merge job runs:

- on each push to the default branch, and each night;
- on a release's call, and by hand;
- on no pull request, so no ruleset may require it.

A job that its `if:` skips passes a required check, so the ruleset may require a long job. A
workflow that never starts leaves the check pending. So gate a job by `if:`, never by `paths:` or
`branches:` on the trigger of a workflow that holds a required job.

## 2. Stacks in turn

A long job runs on a ready pull request, the top of a stack on the default branch. The event
names the stack in `pull_request.stack`, as GitHub's [stack metadata][stack] gives it:

```yaml
jobs:
  e2e:
    if: >-
      github.event_name != 'pull_request' || (
      !github.event.pull_request.draft &&
      github.event.pull_request.stack.position == github.event.pull_request.stack.size &&
      (github.event.pull_request.stack.base.ref || github.event.pull_request.base.ref) ==
      github.event.repository.default_branch)
```

- **A draft** runs the short jobs alone. A stack opens as drafts, before its link, so its
  `opened` events name no stack: `ready_for_review` is the first event that does.
- **The top** of a stack holds every change below it, so it alone runs the long jobs.
- **A pull request on an integration branch** has that branch as its base, so its long jobs
  skip, a ready one's too. They run on the branch's own pull request into the default branch,
  which `pull-requests` marks ready once its last sub-issue merges.
- **Outside a stack**, `stack` is null: null == null holds, and the pull request's own base
  stands for the stack's. On another event, such as a push or a release's call, the job runs.

Never start a draft's long jobs by hand, or mark an integration branch's pull request ready to
try them. Run them locally, or wait for its last sub-issue.

## 3. The workflows

The short jobs take one workflow, on the default types of `pull_request`:

```yaml
name: ci

on:
  pull_request:
  push:
    branches: [main]

concurrency:
  group: ci-${{ github.event.pull_request.number || github.run_id }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}

permissions: {}

jobs:
  lint:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@SHA # vX.Y.Z
        with:
          ref: ${{ github.event.pull_request.head.sha || github.sha }}
          persist-credentials: false
      - run: make lint
```

The long jobs take another, which adds `ready_for_review` to the types. Each of its jobs takes
the condition of section 2:

```yaml
name: e2e

on:
  pull_request:
    types: [opened, synchronize, reopened, ready_for_review]
  push:
    branches: [main]
  workflow_call:

concurrency:
  group: e2e-${{ github.event.pull_request.number || github.run_id }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}
```

- A newer event of a pull request cancels its runs in progress, as their head is gone. A push to
  the default branch takes a group of its own run, so nothing cancels it.
- Write the group's name out: in a called workflow, `github.workflow` names the caller.
- A release workflow calls the long jobs by `workflow_call` on its tag. The event there is the
  push, so the condition holds and they run.
- Where one workflow must hold short and long jobs, each short job takes
  `if: github.event.action != 'ready_for_review'`, since that event repeats the head's commit.
  The group then ends in `-${{ github.event.action == 'ready_for_review' }}`, so that the run of
  that event cancels no short job of the run before it.

### Post-merge jobs

The post-merge jobs, where a repository has any, take a workflow with no `pull_request` trigger.
So none of them takes the condition of section 2:

```yaml
name: post-merge

on:
  push:
    branches: [main]
  schedule:
    - cron: '17 2 * * *'
  workflow_dispatch:
  workflow_call:

concurrency:
  group: >-
    post-merge-${{ github.event_name == 'workflow_dispatch' && github.workflow == 'post-merge' &&
    github.ref || github.run_id }}
  cancel-in-progress: true
```

- A push, a night and a release's call each take a group of their own run, so nothing cancels them.
  A newer run by hand on a branch cancels the older.
- A release started by hand is a `workflow_dispatch` too. There `github.workflow` is the release's
  name, so the group compares it with this workflow's `name`.
- A night runs the default branch's file, on its head. A run by hand takes the file of its
  `--ref`, but GitHub finds the workflow only once its file is on the default branch.
- In a release's call, `github.event_name` is the caller's, such as the tag's push. The calling
  job grants each scope that the called jobs name, as they can take none past its own. The job that
  publishes `needs` the call, so a red run stops the release.
- **By hand is the maintainer's call.** Never start a run unasked, and ask for none before a
  landing. Merges go on while the default branch's run is red.
- **A red run needs a reader.** Report each one of a push or a night, by an issue or another record
  that an agent can find. Any conclusion but `success` is red, as nothing cancels these runs.

The report takes a workflow of its own, since as a job of this one it would need its write scope
from the release's call too:

```yaml
name: post-merge-report

on:
  workflow_run:
    workflows: [post-merge]
    types: [completed]
    branches: [main]
```

Its job takes `if: github.event.workflow_run.event != 'workflow_dispatch'`, which leaves out a run
by hand. It holds a write scope, so it checks out no code: give zizmor that reason where it flags
the trigger. `workflow_run` runs the default branch's file alone, so the report first runs once it
has landed.

## 4. Every workflow and job

- `permissions: {}` at the top, and each job names the scopes it needs.
- Each job sets `timeout-minutes`, so that a hung step frees its runner.
- Each `uses:` pins an action by its full commit SHA, with the version in a comment.
- A checkout sets `persist-credentials: false`. On a pull request it takes the head's SHA, not
  GitHub's test merge, where the ruleset requires branches up to date: the head's tree lands.
- A value of the event reaches a step through `env:`, never as `${{ }}` in `run:`.
- The trigger is `pull_request`, never `pull_request_target`, which runs a stranger's code with
  the repository's secrets. A job that reads a secret skips a fork's pull request:
  `if: github.event.pull_request.head.repo.full_name == github.repository`.
- A check that only warns takes a workflow of its own, which no ruleset requires.

## 5. Verify

Run the repository's gates on each workflow changed, such as actionlint and zizmor. Then read
the checks of a draft and of a ready pull request: `gh pr checks N`. The draft shows the long jobs
skipped, and the top of a ready stack shows them run.

No pull request runs a post-merge job. Its first run is the push that lands it, so follow that run
to its end: `gh run list --workflow FILE --event push --commit SHA` names it, SHA being the landed
merge commit's, in full. It prints nothing until GitHub has made the run. Where the maintainer asks
for a run before the landing:

- **A workflow on the default branch** runs a branch's change by
  `gh workflow run FILE --ref BRANCH`.
- **A new workflow** is not found by that command yet. Push a throwaway branch whose copy of the
  file names that branch under `push`, as a push runs the file of its own commit.
- **A repository's first workflow** runs on no pull request while the default branch holds no
  workflow at all: its checks never start. Have the maintainer land that pull request without
  them, then require its checks in the ruleset, as `repo-settings` sets it.

[stack]: https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/optimizing-ci-for-stacked-pull-requests
