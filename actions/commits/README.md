# commits

Warns on a pull request whose commits break the rules of the [commits][skill] skill. It never
blocks the merge: it annotates the pull request, writes a job summary and keeps one comment of its
report up to date, and its job passes.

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
      - uses: zadykian/toolkit/actions/commits@SHA # vX.Y.Z
```

Pin it by the full hash of a version tag's commit, as the repository's
[README](../../README.md#versions) says. `pull-requests: write` lets it comment, `checks: read` lets
it leave out the warnings that another run on the head shows. It reads
the pull request through GitHub's API alone and checks out nothing, so it runs none of the pull
request's code.

## What it checks

Each finding names the commit and quotes what is wrong. It links to the rule's section of the
skill, and says how to fix it, with the skill's commands for rewording a commit.

Each commit's message, as [section 2][s2] sets it:

- `header`: the header is `type(scope)!: description`, its type one of the eleven that section 2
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

A temporary commit:

- `fixup`: no commit is temporary, as [section 1][s1] says: its header starts neither `fixup!`,
  `squash!` nor `amend!`, nor the word WIP.

A temporary commit gets that finding alone, as its fix folds it in. The check skips a merge
commit, which the `pull-requests` action reports. It skips the commits that a landed merge brought
in too, as an integration branch holds, or a whole stack under `gh stack merge`. Their own runs
checked them.

The size, as [the hard rules][rules] set it:

- `commit-size`: a commit changes over 300 lines, its insertions and deletions in the paths that
  `exclude` does not match. A purely mechanical commit, such as a rename, counts none where its
  body says `mechanical`. A commit that holds one logical change stays whole, and
  [accepts](#accepting-a-finding) the finding with its reason.

GitHub lists the first 250 commits of a pull request alone, and the check reads those. The
`pull-requests` action says how many it skipped.

## Accepting a finding

A footer of the description, `Accepts: commits RULE [GLOB]: REASON`, accepts the findings of
RULE, a key such as `commit-size` or `header`. The report lists each with the reason, and it warns
no more. See [the pull-requests skill][accepts].

## Inputs

- `token`, `${{ github.token }}` by default: reads the pull request, and comments on it.
- `comment`, `true` by default: `false` leaves the report to the annotations and the job summary.
- `exclude`: globs of the paths that no count of changed lines takes in, one a line, as git's
  `:(glob)` pathspecs match them. Its default is the list of [section 4][s4]: lockfiles, generated
  code, vendored dependencies, docs and tests. A list of a repository's own takes its place: one
  that names its tests on other paths, or leaves Markdown in where Markdown is what it ships.

## What it cannot check

It reads what GitHub's API says of the commits, and runs none of their code. So it cannot check
that each commit builds and passes the tests on its own, or that it holds one logical change, as
[the hard rules][rules] say. The review of each commit checks those. Nor can it tell one logical
change from two, so `commit-size` warns on a large commit that is whole too.

[skill]: ../../skills/commits/SKILL.md
[rules]: ../../skills/commits/SKILL.md#hard-rules
[s1]: ../../skills/commits/SKILL.md#1-shape-each-commit
[s2]: ../../skills/commits/SKILL.md#2-commit-messages-conventional-commits-100
[s4]: ../../skills/commits/SKILL.md#4-verify
[accepts]: ../../skills/pull-requests/SKILL.md#3-stack-mechanics-git--238
