# banned-terms

Warns on vague names, fillers and history words, such as `helper`, `utils`, `simply` and
`no longer`, in what a pull request adds. It reads the lines that the pull request adds, the paths
of the files it adds or renames, its title and description, and its commit messages.

## Use

1. Add the check as a step of `.github/workflows/rules.yml`, at the hash that
   [Versions](../../README.md#versions) says to pin:

   ```yaml
   name: rules

   on:
     pull_request:
       types: [opened, edited, reopened, synchronize]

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
         - uses: zadykian/toolkit/actions/banned-terms@SHA # vX.Y.Z
   ```

   [The actions](../../README.md#the-actions) says why the workflow takes each event and
   permission.

2. Set an input where its default, in [action.yml](action.yml), does not fit:

   | Input | What it sets |
   | --- | --- |
   | `token` | The token that reads the pull request and comments on it |
   | `comment` | `false` leaves the report to the annotations and the job summary |
   | `exclude` | The files to skip, a glob a line, as git's `:(glob)` matches |

   The default `exclude` skips lockfiles, and generated and vendored code. A list of your own
   replaces it.

3. Fix each finding, or accept it: add a footer to the description,
   `Accepts: banned-terms RULE [GLOB]: REASON`. RULE is the key that the report gives in the
   rule's section, such as `helper`. [Section 3][accepts] of the pull-requests skill sets the
   footer.

## Limits

- It reads only what the pull request adds, and a changed line counts as added. So an old name on
  it, such as an import of `utils`, gives a finding. A removed line gives none.
- GitHub gives no patch of a binary file, nor of a large diff. The report notes each such file, and
  the check reads its path alone. Check its text by hand, or skip the file with `exclude`.
- A phrase matches within a run of text, which `.`, `,`, `;`, `:`, `!`, `?` and `|` end. It may
  span the end of a line, where both lines are added one after the other.
- The history words skip decision records and changelogs under their usual names. Accept a
  finding in a record kept elsewhere with an `Accepts` footer.
- GitHub lists 3000 files and 250 commits of a pull request at most.

## See also

- [The banned-terms skill][skill], which lists the terms, says how one matches, and teaches the
  agent to keep them out.

[skill]: ../../skills/banned-terms/SKILL.md
[accepts]: ../../skills/pull-requests/SKILL.md#3-stack-mechanics-git--238
