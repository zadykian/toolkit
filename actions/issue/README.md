# issue

Warns on an issue whose title or body strays from its form. [Section 3 of the issue skill][section]
sets the form: a Conventional Commits header as the title, and the fields of
[the issue form][form] as the body.

## Use

1. Add the check as the job of `.github/workflows/issues.yml`, at the hash that
   [Versions](../../README.md#versions) says to pin:

   ```yaml
   on:
     issues:
       types: [opened, edited]

   concurrency:
     group: ${{ github.workflow }}-${{ github.event.issue.number }}
     cancel-in-progress: true

   permissions: {}

   jobs:
     issue:
       runs-on: ubuntu-latest
       timeout-minutes: 5
       permissions:
         issues: write
       steps:
         - uses: zadykian/toolkit/actions/issue@SHA # vX.Y.Z
   ```

   `issues: write` lets the action keep its comment on the issue.

2. Set an input where its default, in [action.yml](action.yml), does not fit:

   | Input | What it sets |
   | --- | --- |
   | `token` | The token that reads the issue and comments on it |
   | `comment` | `false` leaves the report to the annotations and the job summary |

3. Read the report. It names each finding by its rule's key, and links to [section 3][section]:

   | Key | Finding when |
   | --- | --- |
   | `title` | The title is no Conventional Commits header, or is too long |
   | `empty` | The body is empty, or blank |
   | `sections` | A heading other than a field, or a field off level 3, out of order or repeated |
   | `required` | A required field is missing, or holds no prose |
   | `length` | The body is over the cap |

   A field that holds only HTML comments, code blocks or `_No response_` holds no prose.

4. Edit the issue to its form, and the check runs again.

## Limits

- No footer accepts a finding on an issue, as the check reads `Accepts:` lines on a pull request
  alone. Edit the issue to its form instead.

## See also

- [The issue skill][skill], which plans a change and files it in this form.
- [The issue form][form], which GitHub offers once `tools/pin` writes it, as
  [The templates](../../README.md#the-templates) says.

[skill]: ../../skills/issue/SKILL.md
[section]: ../../skills/issue/SKILL.md#3-write-it
[form]: ../../skills/issue/change.yml
