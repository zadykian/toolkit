# atomic-commits

Warns on a pull request whose commits, size, stack or title break the rules of the
[atomic-commits][skill] skill. It never blocks the merge: it annotates the pull request, writes a
job summary and keeps one comment of its report up to date, and its job passes.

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
      - uses: zadykian/toolkit/actions/atomic-commits@SHA # vX.Y.Z
```

Pin it by the full hash of a version tag's commit, as the repository's
[README](../../README.md#versions) says. `pull-requests: write` lets it comment, `checks: read` lets
it leave out the warnings that another run on the head shows. The `edited` type checks the title
again once it changes, and `ready_for_review` the stack once a draft goes ready. It reads
the pull request through GitHub's API alone and checks out nothing, so it runs none of the pull
request's code.

## What it checks

Each finding names the commit, or the pull request, and quotes what is wrong. It links to the
rule's section of the skill, and says how to fix it, with the skill's commands for rewording a
commit.

Each commit's message, as [section 3][s3] sets it:

- `header`: the header is `type(scope)!: description`, its type one of the eleven that section 3
  lists, and its scope lowercase.
- `header-length`: the header is 72 characters at most.
- `description`: the description starts lowercase, and ends without a period.
- `body-blank`: line 2, between the header and the body, is blank.
- `body-width`: each line of the body is 72 characters at most. A trailer and a line that holds a
  URL may be longer. The trailers are the message's last paragraph of `Token: value` lines, as git
  reads them, such as `Co-Authored-By:` and `Refs:`.
- `breaking`: a breaking change has both of its marks, or neither: a `!` before the header's colon,
  and a `BREAKING CHANGE:` or `BREAKING-CHANGE:` footer.
- `revert`: a `revert:` commit has a `Refs:` trailer, which names the reverted commit.

Each commit's place in the branch:

- `fixup`: no commit is temporary, as [section 2][s2] says: its header starts neither `fixup!`,
  `squash!` nor `amend!`, nor the word WIP.
- `merge`: no commit merges another branch in, as [section 6][s6] keeps a stack by rebase. A merge
  that landed a pull request into the head branch, as `commits/SHA/pulls` lists it, is no finding.
  Nor are the commits that merge brought in, a whole stack's under `gh stack merge`. Their lines
  count toward no size, as their own runs checked them. Only their `!` asks one of the title.
  Beside such a merge, one of a commit that the base holds is no finding either. An integration
  branch catches up by it, as a rebase would rewrite its landed merges.

Either finding is the commit's only one, as its fix folds the commit in or drops it.

The sizes, as [the hard rules][rules] set them. A size asks whether a commit holds one logical
change, or a pull request one purpose. One that does stays whole, and
[accepts](#accepting-a-finding) the finding with its reason:

- `commit-size`: a commit changes over 300 lines, its insertions and deletions in the paths that
  `exclude` does not match. A purely mechanical commit, such as a rename, counts none where its
  body says `mechanical`.
- `pr-size`: the pull request changes over 1000 lines, as the sum of its commits' counts, in the
  paths that `exclude` does not match. A commit that says `mechanical` counts none, and a merge
  commit none. A temporary commit counts its lines, as folding it in keeps them. Past the 250
  commits that GitHub lists, the sum reads the listed commits alone, and `commit-count` says so.
- `pr-stack-size`: the pull request's stack holds 5 pull requests at most. It counts those that
  GitHub links in it, and those of the chain below it, as `pr-stack-base` reads one.

The pull request's stack, as [section 6][s6] sets it:

- `pr-stack-base`: one stack is open at a time on the default branch, so a pull request, a draft
  too, rests on no stack yet to land there. It rests on its stack's base, or on its own base
  outside a stack. That is the default branch, a branch that heads no open pull request, or an
  integration branch, whose own pull request is into the default branch. Or it rests on a chain of
  sub-issues' pull requests yet to land on such a branch, each on the head branch of the one
  below it.

The pull request's title, as [section 6][s6] sets it:

- `pr-title`: the title is a Conventional Commits header, as `header`, `header-length` and
  `description` check one, since the commit that lands the pull request carries it.
- `pr-breaking`: where a commit is breaking, the title has a `!` too.

GitHub lists the first 250 commits of a pull request alone. Past them, the `commit-count` finding
says how many commits the check skipped.

## Accepting a finding

A footer of the description, `Accepts: atomic-commits RULE [GLOB]: REASON`, accepts the
findings of RULE, a key such as `pr-size` or `header`. The report lists each with the reason, and it
warns no more. See [the skill](../../skills/atomic-commits/SKILL.md#6-stack-mechanics-git--238).

## Inputs

- `token`, `${{ github.token }}` by default: reads the pull request, and comments on it.
- `comment`, `true` by default: `false` leaves the report to the annotations and the job summary.
- `exclude`: globs of the paths that no count of changed lines takes in, one a line, as git's
  `:(glob)` pathspecs match them. Its default is the list of [section 7][s7]: lockfiles, generated
  code, vendored dependencies, docs and tests. A list of a repository's own takes its place: one
  that names its tests on other paths, or leaves Markdown in where Markdown is what it ships.

## What it cannot check

It reads what GitHub's API says of the commits, and runs none of their code. So it cannot check
that each commit builds and passes the tests on its own, or that it holds one logical change, as
[the hard rules][rules] say. The review of each commit checks those. Nor can it tell one purpose
from two, so `pr-size` warns on a large pull request that is whole too.

[skill]: ../../skills/atomic-commits/SKILL.md
[rules]: ../../skills/atomic-commits/SKILL.md#hard-rules
[s2]: ../../skills/atomic-commits/SKILL.md#2-shape-each-commit
[s3]: ../../skills/atomic-commits/SKILL.md#3-commit-messages-conventional-commits-100
[s6]: ../../skills/atomic-commits/SKILL.md#6-stack-mechanics-git--238
[s7]: ../../skills/atomic-commits/SKILL.md#7-verify
