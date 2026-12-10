# pr-description

Warns on a pull request whose description strays from its compact form.
[Section 4 of the pull-requests skill][section] sets the form: the title, the problem the pull
request solves, then its high-level changes.

## Use

1. Add the check as a step of `.github/workflows/rules.yml`, or as a job of its own, at the hash
   that [Versions](../../README.md#versions) says to pin:

   ```yaml
   on:
     pull_request:
       types: [opened, edited, reopened, synchronize]

   concurrency:
     group: ${{ github.workflow }}-${{ github.event.pull_request.number }}
     cancel-in-progress: true

   permissions: {}

   jobs:
     pr-description:
       runs-on: ubuntu-latest
       timeout-minutes: 5
       permissions:
         checks: read
         pull-requests: write
       steps:
         - uses: zadykian/toolkit/actions/pr-description@SHA # vX.Y.Z
   ```

   [The actions](../../README.md#the-actions) says why the workflow takes each event and
   permission.

2. Set an input where its default, in [action.yml](action.yml), does not fit:

   | Input | What it sets |
   | --- | --- |
   | `token` | The token that reads the pull request and comments on it |
   | `comment` | `false` leaves the report to the annotations and the job summary |

3. Read the report. It names each finding by its rule's key, and links to [section 4][section]:

   | Key | Finding when |
   | --- | --- |
   | `empty` | The description is empty, or blank |
   | `title` | The first line is no level-1 heading of the title, word for word |
   | `problem` | `## Problem` is missing, does not follow the title, or holds no prose |
   | `changes` | `## Changes` is missing, comes before Problem, or holds no bullet |
   | `sections` | A heading other than the title's and the two, or one out of order or repeated |
   | `breaking` | The title's `!` and the `BREAKING CHANGE:` footer do not match |
   | `length` | The description is over the word cap |

   HTML comments and code blocks hold no prose. So a template whose comments you leave alone
   fails `problem` and `changes`, and the shipped one fails `title` too.

4. Fix each finding, or accept it: add a footer to the description,
   `Accepts: pr-description RULE [GLOB]: REASON`, where RULE is its key, such as `length`.
   [Section 3][accepts] of the pull-requests skill sets the footer.

## Limits

- It reads the title and the description alone. So it cannot tell whether the changes they name
  match the commits: review that.

## See also

- [The pull-requests skill][skill], which holds the form and its fixes.
- [The template](../../skills/pull-requests/pull_request_template.md), which `tools/pin` writes,
  as [The templates](../../README.md#the-templates) says.

[skill]: ../../skills/pull-requests/SKILL.md
[section]: ../../skills/pull-requests/SKILL.md#4-description
[accepts]: ../../skills/pull-requests/SKILL.md#3-stack-mechanics-git--238
