# toolkit

[Claude Code](https://code.claude.com/docs/en/overview) skills and hooks for work in a GitHub
repository, and GitHub Actions that check each pull request against the same rules. The skills
plan a change as an issue, commit it in small steps, and land the stack by GitHub's merge. They keep
prose short, and the hooks lint each file as Claude edits it. The skills and hooks are the bundles
of a plugin marketplace, `zadykian`. They and the actions release at one version.

## The bundles

| Bundle | Skill           | Run as                               | What it does                                  |
| ------ | --------------- | ------------------------------------ | --------------------------------------------- |
| flow   | commits         | by Claude as it commits              | Atomic Conventional Commits                   |
| flow   | pull-requests   | by Claude as it opens a PR           | A PR for each purpose, and stacks             |
| flow   | issue           | `/flow:issue [topic]`                | Plans a change, then files the issue          |
| flow   | ci              | by Claude as it edits a workflow     | Short, long and post-merge jobs               |
| flow   | land            | `/flow:land PR... [vX.Y.Z]`, by hand | Lands a stack by merge, tags releases         |
| flow   | repo-settings   | `/flow:repo-settings`, by hand       | Checks the settings stacks land by            |
| docs   | writing         | by Claude as it edits a file         | The policy for docs, comments, help           |
| docs   | trim            | `/docs:trim FILE...`                 | Trims files to the writing policy             |
| lint   | split-file      | `/lint:split-file FILE`              | Splits a source file over its cap             |
| lint   | banned-terms    | by Claude as it writes code or prose | Keeps vague names, fillers, history words out |
| lint   | its hooks       | after each edit, and as Claude stops | Run the repository's own lint gates           |
| lean   | cost            | `/lean:cost [SESSION...]`, by hand   | Reports what sessions cost, and why           |
| lean   | delegate        | by Claude as it spawns a subagent    | When to hand off, to whom, the brief          |
| lean   | fan-out         | by Claude as it writes a workflow    | Sizes review by risk, tiers agents            |
| lean   | its hook        | before the Workflow tool             | Denies an agent with no tier                  |
| lean   | context         | by Claude in a long session          | Reads by range, checkpoints, compacts         |
| lean   | wait            | by Claude as it waits on work        | Backgrounds work, bounds a wait               |
| lean   | its hook        | before the Bash tool                 | Denies an unbounded foreground poll           |
| design | grill-me        | `/design:grill-me`, or by Claude     | Interviews you on a plan, in rounds           |
| design | grill-with-docs | `/design:grill-with-docs`, by hand   | Grills, and keeps glossary and ADRs           |
| design | domain-modeling | by Claude as it names terms          | Sharpens terms, glossary and ADRs             |
| design | codebase-design | by Claude as it designs a module     | Deep-module terms, and seam rules             |
| design | show-me         | `/design:show-me`, by hand           | Shows a topic in small views                  |
| design | tdd             | by Claude, test-first                | Red-green slices at agreed seams              |
| design | improve-codebase-architecture | `/design:improve-codebase-architecture`, by hand | Scans for deepening, then grills |

Claude Code names a bundle's skill after the bundle, as `/flow:land`. Claude also uses a skill
unasked where its description fits the task, unless it runs by hand only.

A skill's rules hold in every repository. A repository names its own facts in its CLAUDE.md or
`.claude/rules/`, such as the checks to wait for, and they add to a skill's steps. Each bundle's
page says what facts a repository names: [flow](docs/flow.md), [docs](docs/docs.md),
[lint](docs/lint.md), [lean](docs/lean.md) and [design](docs/design.md).

## Install

Each bundle, for yourself, from a shell with claude, jq and git:

```sh
curl -fsSL https://raw.githubusercontent.com/zadykian/toolkit/main/tools/install | sh
```

It installs each bundle you lack, and adds the marketplace at its last release where Claude Code
lacks it. Run it again for a bundle that a release adds. `sh -s -- --scope project` in place of
`sh` installs them for the repository of the current directory alone. In a session, one bundle, on
Claude Code 2.1.275 or later: `/plugin install flow --marketplace zadykian/toolkit`.

For everyone who works in a repository, add the marketplace to its `.claude/settings.json`. Claude
Code fetches the marketplace once the folder is trusted, but installs no bundle: each person runs
`tools/install` once, as above, and the bundles enabled there load.

```json
{
  "extraKnownMarketplaces": {
    "zadykian": {
      "source": { "source": "github", "repo": "zadykian/toolkit", "ref": "vX.Y.Z" },
      "autoUpdate": true
    }
  },
  "enabledPlugins": {
    "flow@zadykian": true,
    "docs@zadykian": true,
    "lint@zadykian": true,
    "lean@zadykian": true,
    "design@zadykian": true
  }
}
```

Claude Code updates a third party's marketplace only where `autoUpdate` is on, or when asked:
`/plugin marketplace update zadykian`. The `"ref"` holds it at a release, as `main` may hold
changes not yet released: name that release's tag in place of `vX.Y.Z`.

On Claude Code 2.1.341, a session started by hand clones the marketplace again at a moved
`"ref"`, while `claude -p` and `claude plugin marketplace update` do not. A ref to a tag not yet
released keeps the cached marketplace, and the first start after the release fetches it. A moved
ref updates no installed bundle: run `claude plugin update NAME@zadykian --scope project` for
each.

One skill alone, with [gh](https://cli.github.com/) 2.90 or later, copied into the repository's
`.claude/skills`, where it runs as `/land`:

```sh
gh skill install zadykian/toolkit land --agent claude-code --scope project
```

gh installs the latest release, or the one a `land@v1.0.0` names, and pins it with `--pin`. It
copies no hooks: the lint bundle's come with the plugin alone.

## The actions

| Action                                   | Skill         | What it does                                           |
| ---------------------------------------- | ------------- | ------------------------------------------------------ |
| [commits](actions/commits)               | commits       | Warns on a PR's commit headers, bodies and sizes       |
| [pull-requests](actions/pull-requests)   | pull-requests | Warns on a PR's merges, size, stack or title           |
| [pr-description](actions/pr-description) | pull-requests | Warns on a description off title, Problem, Changes     |
| [issue](actions/issue)                   | issue         | Warns on an issue's title or body off its form         |
| [banned-terms](actions/banned-terms)     | banned-terms  | Warns on vague names, fillers, history words a PR adds |

The checks warn and never block. A check reads the pull request or the issue through GitHub's API
alone, so it runs none of a pull request's code. No input changes a rule, and each finding links to
its rule.

Run the checks of a pull request in one workflow, `.github/workflows/rules.yml`, a step each:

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
      - uses: zadykian/toolkit/actions/pull-requests@SHA # vX.Y.Z
      - uses: zadykian/toolkit/actions/pr-description@SHA # vX.Y.Z
      - uses: zadykian/toolkit/actions/banned-terms@SHA # vX.Y.Z
```

[Pin a release](#pin-a-release) says which hash to pin. The workflow takes each event and
permission for a reason:

- `edited` checks the title and the description again once they change, and `ready_for_review`
  the stack once a draft goes ready.
- `pull-requests: write` lets each check keep its comment.
- The `concurrency` group cancels a pull request's older run once a newer event starts one, as the
  two would race to create each comment.
- Files changed shows the warnings of every run on the head, the cancelled ones too, so
  `checks: read` lets each check leave out those another run shows.

The issue check takes a workflow of its own, on `issues`, as no event of a pull request names an
issue. [Its README](actions/issue/README.md#use) shows it. Each action's README says what it
checks, and its inputs.

## The templates

| Template                                                                  | Skill         | Path in a repository                |
| ------------------------------------------------------------------------- | ------------- | ----------------------------------- |
| [pull_request_template.md](skills/pull-requests/pull_request_template.md) | pull-requests | `.github/pull_request_template.md`  |
| [change.yml](skills/issue/change.yml)                                     | issue         | `.github/ISSUE_TEMPLATE/change.yml` |
| [config.yml](skills/issue/config.yml)                                     | issue         | `.github/ISSUE_TEMPLATE/config.yml` |

`tools/pin` writes each template to its path, as [Pin a release](#pin-a-release) says, and GitHub
offers it to whoever opens a pull request or an issue. Each template overwrites the repository's
own file, and `config.yml` turns blank issues off.

## Versions

One version, `X.Y.Z`, covers every part: the skills, the hooks and the actions. The marketplace
gives it, and each bundle too, as Claude Code updates a bundle only when its version changes.
Commits land on `main` unreleased, and the last pull request of a stack raises the version. It
raises:

- the patch, for a fix, a clearer wording, or any other commit;
- the minor, for a `feat`: a new step, argument, input, skill or action;
- the major, for a break, which a commit marks by a `!` in its header or a `BREAKING CHANGE:`
  footer. A break renames a skill or action, changes or drops an argument or input, or removes a
  step a repository relies on. A make target that a repository must write is a break too.

The largest change since the last release sets the part it raises. Once a raise lands on `main`,
a GitHub Release `vX.Y.Z` publishes it. Its notes list the commits since the last release by
kind. Under each break goes its `BREAKING CHANGE:` footer, which says what a repository must
change. [CLAUDE.md](CLAUDE.md) says how a change is made and checked.

### Pin a release

Pin the skills, the actions and the templates to the same release, so that the checks hold the
rules the skills teach:

- the marketplace's `"ref"` in `.claude/settings.json` names the release's tag, as
  [Install](#install) shows;
- each action's `uses:` names the full hash of the tag's commit, with the tag in a comment, as
  `zadykian/toolkit/actions/NAME@SHA # vX.Y.Z`. `git rev-parse vX.Y.Z^{commit}` prints the hash;
- the pull request template and the issue form in `.github/` come from the same tag.

A released tag is never moved or deleted, and no major tag, such as `v1`, follows the releases.

Dependabot moves an action's hash and comment, but not the marketplace's `ref`, which it does not
read. So ignore the toolkit's actions in the `github-actions` update of `.github/dependabot.yml`,
as `ignore: [{dependency-name: "zadykian/toolkit*"}]`, and move the pins with `tools/pin`. It
writes the release's templates too. Run it in the repository's work tree, with no clone of this
one:

```sh
curl -fsSL https://raw.githubusercontent.com/zadykian/toolkit/main/tools/pin | sh -s -- .
```

It pins the last release, or the one `--version vX.Y.Z` names. With `--pr`, it pins the `main` of
the directory's `origin` instead, and opens a pull request of it with gh, leaving the work tree
unchanged. So one run pins each repository whose work tree is a directory of `~/src`:

```sh
pin=$(mktemp)
curl -fsSL https://raw.githubusercontent.com/zadykian/toolkit/main/tools/pin -o "$pin"
for dir in ~/src/*/; do
    sh "$pin" --pr "$dir"
done
```

From a clone of this repository, run `tools/pin [--version vX.Y.Z] [--pr] DIR`. Its header
comment says what it changes.

## License

[MIT](LICENSE). The design bundle's skills are a one-time fork of the MIT-licensed
[mattpocock/skills](https://github.com/mattpocock/skills) at commit 4ae2317, bar `show-me`. That one
is a one-time fork of the MIT-licensed [humanlayer/skills](https://github.com/humanlayer/skills) at
commit 4d69d20. Each of them carries a copy of its licence.
