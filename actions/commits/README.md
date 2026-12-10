# commits

Warns on a pull request whose commits break the rules of the [commits][skill] skill: a message off
Conventional Commits, a temporary commit, or a commit over the size cap.

## Use

1. Add the check as a step of `.github/workflows/rules.yml`, at the hash that
   [Versions](../../README.md#versions) says to pin:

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

   [The actions](../../README.md#the-actions) says why the workflow takes each event and
   permission.

2. Set an input where its default, in [action.yml](action.yml), does not fit:

   | Input | What it sets |
   | --- | --- |
   | `token` | The token that reads the pull request and comments on it |
   | `comment` | `false` leaves the report to the annotations and the job summary |
   | `exclude` | The paths that no line count takes in, a glob a line, as git's `:(glob)` matches |

   The default `exclude` leaves out lockfiles, generated and vendored code, docs and tests. A list
   of your own replaces it: write one where your tests sit on other paths, or where Markdown is
   what you ship.

3. Read the report. It names each finding by its rule's key, and links to the rule in the skill:

   | Key | Finding when |
   | --- | --- |
   | `header` | The header is no Conventional Commits header |
   | `header-length` | The header is too long |
   | `description` | The description starts uppercase or ends with a period |
   | `body-blank` | Line 2 of the message is not blank |
   | `body-width` | A line of the body is too long |
   | `breaking` | A breaking change has its `!` or its `BREAKING CHANGE:` footer, but not both |
   | `revert` | A `revert:` commit has no `Refs:` footer |
   | `fixup` | A commit is temporary, as a `fixup!`, `squash!`, `amend!` or WIP one |
   | `commit-size` | A commit is over the size cap, in the paths that `exclude` does not match |

4. Fix each finding, or accept it: add a footer to the description,
   `Accepts: commits RULE [GLOB]: REASON`, where RULE is its key, such as `commit-size`.
   [Section 3][accepts] of the pull-requests skill sets the footer.

## Limits

- It skips merge commits, which the `pull-requests` action reports. It skips the commits that a
  landed pull request's merge brought in too, as on an integration branch: their own runs checked
  them.
- It runs none of the commits' code. So it cannot check that each commit builds and passes the
  tests on its own, as [the hard rules][rules] ask: review each commit for that.
- It cannot tell one logical change from two, so `commit-size` warns on a large commit that is
  whole too. Accept that finding with its reason.
- GitHub lists the first 250 commits of a pull request alone, and the check reads those. The
  `pull-requests` action says how many it skipped.

## See also

- [The commits skill][skill], which holds each rule and its fix.
- [The pull-requests action](../pull-requests/README.md), which checks the merges, the pull
  request's size and its title.

[skill]: ../../skills/commits/SKILL.md
[rules]: ../../skills/commits/SKILL.md#hard-rules
[accepts]: ../../skills/pull-requests/SKILL.md#3-stack-mechanics-git--238
