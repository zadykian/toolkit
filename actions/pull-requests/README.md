# pull-requests

Warns on a pull request whose size, stack or title break the rules of the [pull-requests][skill]
skill.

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
         - uses: zadykian/toolkit/actions/pull-requests@SHA # vX.Y.Z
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
   | `pr-size` | The pull request is over the size cap, in the paths that `exclude` does not match |
   | `pr-stack-size` | Its stack holds more pull requests than the cap |
   | `commit-count` | It holds more commits than GitHub lists |
   | `merge` | A commit merges a branch in, other than one that landed a pull request into the head. Beside such a merge, one of a commit the base holds passes too, as an integration branch catches up |
   | `pr-stack-base` | It rests on a stack yet to land |
   | `pr-title` | The title is no Conventional Commits header |
   | `pr-breaking` | A commit is breaking, but the title has no `!` |

4. Fix each finding, or accept it: add a footer to the description,
   `Accepts: pull-requests RULE [GLOB]: REASON`, where RULE is its key, such as `pr-size`.
   [Section 3][s3] of the skill sets the footer.

## Limits

- It cannot tell one purpose from two, so `pr-size` warns on a large pull request that is whole
  too. Accept that finding with its reason.
- GitHub lists the first 250 commits of a pull request alone. Past them, `pr-size` sums the listed
  commits, and `commit-count` says how many the check skipped.

## See also

- [The pull-requests skill][skill], which holds each rule and its fix.
- [Catch up with main][catch-up], which merges the base into an integration branch.
- [The commits action](../commits/README.md), which checks each commit's message and size.

[skill]: ../../skills/pull-requests/SKILL.md
[s3]: ../../skills/pull-requests/SKILL.md#3-stack-mechanics-git--238
[catch-up]: ../../skills/pull-requests/integration-branch.md#catch-up-with-main
