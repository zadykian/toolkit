# pull-requests

Warns on a pull request whose size, stack or title break the rules of the [pull-requests][skill]
skill. It never blocks the merge: it annotates the pull request, writes a job summary and keeps one
comment of its report up to date, and its job passes.

## Usage

`.github/workflows/rules.yml`:

```yaml
name: rules

on:
  pull_request:
    types: [opened, edited, reopened, synchronize, ready_for_review]

concurrency:
  group: ${{ github.workflow }}-${{ github.event.pull_request.number }}
  cancel-in-progress: true

permissions: {}

jobs:
  rules:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    permissions:
      checks: read
      contents: read
      pull-requests: write
    steps:
      - uses: zadykian/toolkit/actions/pull-requests@SHA # vX.Y.Z
```

Pin it by the full hash of a version tag's commit, as the repository's
[README](../../README.md#versions) says. `pull-requests: write` lets it comment, `checks: read` lets
it leave out the warnings that another run on the head shows. The `edited` type checks the title
again once it changes, and `ready_for_review` the stack once a draft goes ready. It reads
the pull request through GitHub's API alone and checks out nothing, so it runs none of the pull
request's code.

## What it checks

Each finding names the commit or the pull request, and quotes what is wrong. It links to the
rule's section of the skill, and says how to fix it.

The size, as [the hard rules][rules] set it. A size asks whether a pull request holds one purpose.
One that does stays whole, and [accepts](#accepting-a-finding) the finding with its reason:

- `pr-size`: the pull request changes over 1000 lines, as the sum of its commits' counts, in the
  paths that `exclude` does not match. A commit that says `mechanical` counts none, and a merge
  commit none. A temporary commit counts its lines, as folding it in keeps them. Past the 250
  commits that GitHub lists, the sum reads the listed commits alone, and `commit-count` says so.
- `pr-stack-size`: the pull request's stack holds 5 pull requests at most. It counts those that
  GitHub links in it, and those of the chain below it, as `pr-stack-base` reads one.
- `commit-count`: GitHub lists the first 250 commits of a pull request alone. Past them, the
  finding says how many commits the check skipped.

The pull request's stack, as [section 3][s3] sets it:

- `merge`: no commit merges another branch in, as the skill keeps a stack by rebase. A merge
  that landed a pull request into the head branch, as `commits/SHA/pulls` lists it, is no finding.
  Nor are the commits that merge brought in, a whole stack's under `gh stack merge`. Their lines
  count toward no size, as their own runs checked them. Only their `!` asks one of the title.
  Beside such a merge, one of a commit that the base holds is no finding either. An integration
  branch catches up by it, as a rebase would rewrite its landed merges.
- `pr-stack-base`: one stack is open at a time on the default branch, so a pull request, a draft
  too, rests on no stack yet to land there. It rests on its stack's base, or on its own base
  outside a stack. That is the default branch, a branch that heads no open pull request, or an
  integration branch, whose own pull request is into the default branch. Or it rests on a chain of
  sub-issues' pull requests yet to land on such a branch, each on the head branch of the one
  below it.

The pull request's title, as [section 3][s3] sets it:

- `pr-title`: the title is a Conventional Commits header, as the `commits` action's `header`,
  `header-length` and `description` check one, since the commit that lands the pull request
  carries it.
- `pr-breaking`: where a commit is breaking, the title has a `!` too.

## Accepting a finding

A footer of the description, `Accepts: pull-requests RULE [GLOB]: REASON`, accepts the
findings of RULE, a key such as `pr-size`. The report lists each with the reason, and it warns no
more. See [the skill][s3].

## Inputs

- `token`, `${{ github.token }}` by default: reads the pull request, and comments on it.
- `comment`, `true` by default: `false` leaves the report to the annotations and the job summary.
- `exclude`: globs of the paths that no count of changed lines takes in, one a line, as git's
  `:(glob)` pathspecs match them. Its default is the list of the `commits` skill's
  [section 4][s4]: lockfiles, generated code, vendored dependencies, docs and tests. A list of a
  repository's own takes its place: one that names its tests on other paths, or leaves Markdown in
  where Markdown is what it ships.

## What it cannot check

It reads what GitHub's API says of the pull request, and runs none of its code. Nor can it tell
one purpose from two, so `pr-size` warns on a large pull request that is whole too.

[skill]: ../../skills/pull-requests/SKILL.md
[rules]: ../../skills/pull-requests/SKILL.md#hard-rules
[s3]: ../../skills/pull-requests/SKILL.md#3-stack-mechanics-git--238
[s4]: ../../skills/commits/SKILL.md#4-verify
