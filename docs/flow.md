# flow

The way a change goes from an idea to `main`: plan it as an issue, commit it in small steps, and
land the stack of pull requests by GitHub's merge. The bundle is `flow@zadykian`, as
[the README](../README.md#install) shows.

## commits

Has Claude deliver a change as self-contained [Conventional Commits][cc], each of which builds
and passes the tests. A size cuts nothing: a commit over 300 lines asks for a seam, and stays whole
where it has none. Tests and docs count toward no size. Claude uses it as it commits in a git
repository, or as `/flow:commits`. Every rule of the skill holds in every repository: the header,
its types and scopes, and the body.

In CI, the toolkit's [`commits` action][commits-action] warns on a pull request whose commits break
the skill's rules. It only warns, and blocks no merge.

## pull-requests

Has Claude gather the commits into pull requests. A pull request is one purpose: the behavior its
issue plans, with its tests and docs. Only a change with seams becomes a stack, each pull request
of which leaves `main` green. A stack holds 5 at most and closes only the issues that planned it,
so larger work splits into sub-issues by purpose. A pull request over 1000 lines asks for a seam,
and stays whole where it has none. Claude uses it as it opens pull requests, or as
`/flow:pull-requests`. It needs `commits`. To link a stack on GitHub, it needs `gh`, logged in,
with the `github/gh-stack` extension.

A pull request's description opens with its title, word for word, in its one level-1 heading,
`# {NAME}`. Then come `## Problem`, one to three sentences, and `## Changes`, bullets by behavior,
then any views of the change's shape: a file tree, a diff of a type, a Mermaid diagram.
A `BREAKING CHANGE:` footer, among its footers, goes where the title has `!`. It runs to 200 words
at most, not counting the title, the footers and the attribution line. A repository copies
[the skill's template][pr-template] to `.github/pull_request_template.md`, and GitHub then fills
each new pull request's description with that form, where the author puts the title in place of
`{NAME}`.

In CI, the toolkit's [`pull-requests` action][prs-action] warns on a pull request whose merges,
size, stack or title break the skill's rules, and the [`pr-description` action][pd-action] on its
description. Both only warn: neither blocks the merge.

A stack's pull requests open as drafts and are linked, then marked ready, bottom first. On `main`,
one stack is open at a time: none rests on a stack yet to land. An umbrella issue's sub-issues land
on its [integration branch][integration] instead. Up to 5 of their pull requests stand open there at
once, each on the one it waits for, so that they're reviewed side by side. Claude merges each,
bottom first, once its checks pass. That branch lands on `main` by one pull request, a draft until
the last sub-issue merges. So CI runs its long jobs on one stack at a time, as [ci](#ci) gates
them.

Every rule of the skill holds in every repository: the pull request's title and description, the
size limits, the plan and the stack. The repository's CLAUDE.md names for both skills only facts,
such as its build and test commands and the paths of its tests, docs and generated code.

## issue

Plans a change, then files it as a GitHub issue in a compact house style once the maintainer
approves the plan. An issue is one purpose, which lands as one pull request, or as one stack. A
change of several purposes becomes several issues, or an umbrella issue and its sub-issues, which
land on one integration branch. No size cuts an issue. Its body holds the fields of
[the skill's issue form][issue-form], in 4000 characters at most: `### Summary`, `### Today` with
`file:line` references at `main`'s SHA, and `### Proposal`. Claude uses it when asked to file an
issue or plan one, or as `/flow:issue [topic]`. It needs `gh`, logged in.

A repository copies the form and its `config.yml` to `.github/ISSUE_TEMPLATE/`. GitHub then
offers the form for each new issue, and `config.yml` turns blank issues off.

In CI, the toolkit's [`issue` action][is-action] warns on an issue whose title or body strays from
the skill's form. It runs on `issues`, in a workflow of its own, and only warns: it blocks nothing.

The title's form, the fields and the cap hold in every repository. The repository's
CLAUDE.md names the checks that a title and a body pass before they go out, such as Vale or a
confidentiality check.

## ci

Has Claude write a repository's GitHub Actions workflows so that CI's load stays low. A short job
takes 15 minutes at most on one hosted Linux runner, and runs on every pull request, a draft too.
A long job runs on a ready pull request alone, the top of a stack on the default branch, and on
each push to that branch. So a stack takes the runners once, and so does an umbrella's work, on
its integration branch's pull request. Claude uses the skill as it writes or edits a workflow, or
as `/flow:ci`.

The skill gives:

- a workflow for the short jobs, and one for the long jobs, with their events and groups;
- the long job's condition, which reads the stack that GitHub names in the pull request's event;
- what every job sets: its permissions, its timeout, pinned actions and a checkout of the head.

The rules hold in every repository. Its CLAUDE.md names its jobs, which of them are long, and
the checks its ruleset requires.

## land

Lands a stack of approved pull requests on `main`, the bottom first, by GitHub's merge commits,
and tags a release if asked. An integration branch's own pull request lands the same way, once
each of its sub-issues has merged. It runs by hand only:

```text
/flow:land 41 42 [vX.Y.Z]
```

Each pull request's signed commits land as they are, under a merge commit that GitHub signs.
A rebase merge would not do: GitHub signs none of the commits it writes. The skill needs:

- `gh`, logged in, with the [gh-stack][gh-stack] extension: `gh extension install github/gh-stack`;
- a repository with the merge settings and the ruleset that [repo-settings](#repo-settings)
  checks.

The repository's CLAUDE.md names the facts of how its changes land, which add to the skill's
steps and change none of them:

- the checks to wait for, and a known flake that gets one rerun;
- a gate before the merge, such as a check of the pull request's text;
- the release: its workflow, and whether the skill pushes the tag.

## repo-settings

Checks a repository's settings against those that the bundle's skills rest on, reports each
difference, and applies them once the maintainer approves. It runs by hand only, from a clone,
with a token that administers the repository:

```text
/flow:repo-settings
```

The settings:

- the merge: merge commits alone, with no squash, no rebase merge and no "Update branch" button,
  and merged branches deleted, which retargets the rest of a stack;
- Actions: a token that reads by default, and approves no pull request;
- a ruleset on the default branch, [main.json][ruleset-main]. It requires signed commits, pull
  requests by the merge method alone with their conversations resolved, and the short jobs of
  [ci](#ci) as checks. It requires branches up to date too, so that a merge's tree is the tree CI
  checked. It has no "Require linear history" rule, which refuses a merge commit;
- a ruleset on the tags `v*`, [tags.json][ruleset-tags], which blocks their update and deletion,
  and immutable releases where the repository publishes release files.

The repository's CLAUDE.md names its short jobs, the reviews it asks for, and whether it
publishes release files.

[cc]: https://www.conventionalcommits.org/en/v1.0.0/
[commits-action]: ../actions/commits
[prs-action]: ../actions/pull-requests
[pd-action]: ../actions/pr-description
[is-action]: ../actions/issue
[pr-template]: ../skills/pull-requests/pull_request_template.md
[integration]: ../skills/pull-requests/integration-branch.md
[issue-form]: ../skills/issue/change.yml
[gh-stack]: https://github.com/github/gh-stack
[ruleset-main]: ../skills/repo-settings/main.json
[ruleset-tags]: ../skills/repo-settings/tags.json
