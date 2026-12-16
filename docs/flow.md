# flow

The way a change goes from an idea to `main`: plan it as an issue, commit it in small steps, and
land the stack of pull requests by GitHub's merge. Install the bundle `flow@zadykian` as
[the README](../README.md#install) shows.

## commits

[`commits`][commits] has Claude deliver a change as self-contained [Conventional Commits][cc],
each of which builds and passes its tests. Claude uses it as it commits, or you run
`/flow:commits`. In CI, the [`commits` action][commits-action] warns on a pull request whose
commits break the skill's rules.

The repository's CLAUDE.md names its build and test commands, and the paths of its tests, docs and
generated code.

## pull-requests

[`pull-requests`][prs] has Claude gather the commits into pull requests, one for each purpose,
and into a stack only where the change has seams. Work too large for a stack lands on an
[integration branch][integration]. Claude uses it as it opens pull requests, or you run
`/flow:pull-requests`. It needs `commits`, and `gh`, logged in, with the [gh-stack][gh-stack]
extension to link a stack.

GitHub fills each new pull request's description from [the skill's template][pr-template], once
[`tools/pin`](../README.md#pin-a-release) writes it to the repository. In CI, the
[`pull-requests` action][prs-action] warns on a pull request whose merges, size, stack or title
break the skill's rules, and the [`pr-description` action][pd-action] on its description.

The repository's CLAUDE.md names the same facts as for `commits`.

## issue

[`issue`][issue] plans a change, then files it as a GitHub issue once the maintainer approves the
plan. Claude uses it when you ask it to file or plan an issue, or you run `/flow:issue [topic]`.
It needs `gh`, logged in.

GitHub offers [the skill's issue form][issue-form] for each new issue, once `tools/pin` writes it
to the repository. In CI, the [`issue` action][is-action] warns on an issue whose title or body
strays from the form. It runs on `issues`, in a workflow of its own.

The repository's CLAUDE.md names the checks that a title and a body pass before they go out, such
as Vale or a confidentiality check.

## ci

[`ci`][ci] has Claude write a repository's GitHub Actions workflows so that CI's load stays low.
Short jobs run on every pull request, and long jobs on the top of a ready stack, so that a stack
takes the runners once. Post-merge jobs, which would hold each landing too long, run on no pull
request: they run on `main`, each night, for a release and by hand. Claude uses it as it writes or
edits a workflow, or you run `/flow:ci`.

The repository's CLAUDE.md names its jobs, which of them are long and which are post-merge, the
checks its ruleset requires, and its known flakes.

## land

[`land`][land] lands a stack of approved pull requests on `main`, bottom first, by GitHub's merge
commits, and tags a release if asked. Run it by hand:

```text
/flow:land 41 42 [vX.Y.Z]
```

It needs:

- `gh`, logged in, with the [gh-stack][gh-stack] extension: `gh extension install github/gh-stack`;
- the merge settings and the rulesets that [repo-settings](#repo-settings) checks.

The repository's CLAUDE.md names:

- the checks to wait for, and its known flakes;
- the gates to run before the merge, such as a check of the pull request's text;
- the release: its workflow, and whether the skill pushes the tag.

## repo-settings

[`repo-settings`][repo-settings] checks a repository's settings against those that the bundle's
skills rest on, reports each difference, and applies them once the maintainer approves. The
settings allow merge commits alone, and add rulesets on the default branch and the release tags.
Run it by hand, from a clone, with a token that administers the repository:

```text
/flow:repo-settings
```

The repository's CLAUDE.md names its short jobs, the reviews it asks for, and whether it publishes
release files.

[cc]: https://www.conventionalcommits.org/en/v1.0.0/
[commits]: ../skills/commits/SKILL.md
[prs]: ../skills/pull-requests/SKILL.md
[issue]: ../skills/issue/SKILL.md
[ci]: ../skills/ci/SKILL.md
[land]: ../skills/land/SKILL.md
[repo-settings]: ../skills/repo-settings/SKILL.md
[commits-action]: ../actions/commits
[prs-action]: ../actions/pull-requests
[pd-action]: ../actions/pr-description
[is-action]: ../actions/issue
[pr-template]: ../skills/pull-requests/pull_request_template.md
[integration]: ../skills/pull-requests/integration-branch.md
[issue-form]: ../skills/issue/change.yml
[gh-stack]: https://github.com/github/gh-stack
