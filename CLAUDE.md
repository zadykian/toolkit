# toolkit

Claude Code skills and hooks, and GitHub Actions that check each pull request against the same
rules, shipped at one version. The skills and hooks are the bundles of the plugin marketplace
`zadykian`. [README.md](README.md) is the user's guide: what each part does, and how to install and
pin it.

## Commands

```sh
make lint                          # every gate, as CI's lint job runs them
make vale FILES='PATHS'            # one gate, on some files
make versions                      # the bundles, the version against the last release, the pin
make hooks                         # the hooks, against throwaway repositories
make test                          # every case, as CI's test job runs them
tests/run NAME...                  # the cases of tests/NAME.sh alone
claude --plugin-dir .              # a session with the work tree's skills
```

`make lint` needs `jq` and `claude` on the `PATH`, and curl the first time. It runs zizmor's
online audits where `GH_TOKEN` is set. `make test` needs `git` and `jq`, and `claude` for
`tests/layoutcheck.sh`. `make plugins` validates the marketplace and the skills, with warnings
counted as errors.

## Where a new part goes

- **A skill:** `skills/NAME/`, with the files it reads and the templates it writes, as
  `gh skill install` copies the whole directory. List it in its bundle's `skills` in
  `.claude-plugin/marketplace.json`, and give it a row in the README's table and a section in
  `docs/BUNDLE.md`. The toolkit's own copy of a template goes in `.github/`.
- **An action:** `actions/NAME/`, with its `action.yml`, its `check.sh` and a README of its inputs,
  and its cases in `tests/NAME.sh`. Give it a row in the README's table, and a step in
  `.github/workflows/rules.yml`, or in `issues.yml` where it checks an issue.
- **A bundle's agents:** under the bundle's own path, as `BUNDLE/agents/`, listed in its entry.
  Its hooks sit inline in the entry, their scripts in `hooks/`. Never put `agents/`, `commands/`,
  `output-styles/`, `workflows/`, `monitors/`, `bin/` or `hooks/hooks.json` at the root: Claude
  Code gives what they hold to every bundle. `tools/layoutcheck` fails where a bundle loads
  another's parts.
- **A case:** in `tests/NAME.sh`, against the fake gh. The header of `tests/run` says how to write
  one.

## Rules for a change

- A rule that a check holds changes in its skill and its check in the same pull request, so that
  the two never ship apart. `tests/rules.sh` fails where they differ.
- A skill is generic, and reads no notes of a repository's. It names no repository's paths, jobs,
  terms, people or languages: those go in the repository's CLAUDE.md or `.claude/rules/`. A skill
  names another by its bare name, as the two install paths name them differently.
- The last pull request of a stack raises the version, as [Versions](README.md#versions) says: in
  the catalog's `metadata.version`, in each bundle, and in the marketplace's `"ref"` in
  `.claude/settings.json`. The `"ref"` names the tag that the release makes. `make versions`
  checks the raise. A break says what a repository must change in its commit's
  `BREAKING CHANGE:` footer, which the release's notes give.
- The repository is public: no secret, employer's name, internal host or address goes in.
- A file the toolkit ships, such as a template that `tools/pin` writes, passes every lint rule of
  the repositories that copy it. Where it fails one, change the file, and the skill's rule and its
  check with it where they must. Never ship it with an exclusion or a disable directive: those
  repositories refuse both, and rumdl reads the words after a directive as rule names. Test the
  file against their gates before you propose an exception.
- Prose keeps to the [writing](skills/writing/SKILL.md#the-caps-and-vale) skill, as Vale, rumdl and
  `tools/sizecheck` check it.

## Actions

- An action passes zizmor's template-injection audit, which `make lint` runs.
- A check never blocks: `report_finish` exits 0 on findings, and `report_start` traps the check's
  own errors into one warning. The header comment of `actions/lib/report.sh` is its API.
- A check reads the pull request or the issue through `gh api` alone, and checks out nothing, so
  it runs none of their code.
- Every check takes the inputs `token` and `comment`, and none that changes a rule. `check.sh`
  holds its skill's values, or reads the skill's own file of them.
- `check.sh` reaches `actions/lib/` as `$GITHUB_ACTION_PATH/../lib`, as the runner downloads the
  whole repository at the action's ref.
- A finding says where, quotes what is wrong, and links to the rule's section of the skill. The
  link comes from `file_url`, at the action's own ref, never from a URL written out. The rule says
  how to fix it, with a command where one exists.

## Commits and pull requests

- The [commits](skills/commits/SKILL.md) and [pull-requests](skills/pull-requests/SKILL.md)
  skills set how commits and pull requests are cut and written. `.github/workflows/rules.yml`
  warns on a pull request that breaks them.
- A commit's scope is the skill or the action it changes, as `feat(land):`. A skill and an action
  of one name share it. The lint bundle's hooks take `lint`, and a lean hook the skill whose rule it
  holds, as `feat(wait):`. `actions/lib/` takes `lib`. A change across them takes none.
- A size counts a skill's Markdown, as the toolkit ships it: `rules.yml` leaves out `tests/`
  alone.
- Sign each commit, as `main`'s ruleset requires.

## How changes land

- CI's `lint` and `test` run on each pull request, a draft too, and `main`'s ruleset requires
  both.
- Pull requests land by GitHub's merge commits, as the [land](skills/land/SKILL.md) skill sets.
- `.github/workflows/release.yml` releases a raised version once it lands on `main`, with the
  notes that `tools/releasenotes` writes.
