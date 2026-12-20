---
name: issue
description: >-
  Plan a change, then file it as a GitHub issue in a compact house style once the maintainer
  approves the plan. Use when asked to file, open or write up an issue, or to plan a change as
  one.
argument-hint: "[topic]"
---

# File an issue

Plan, approval, then the issue. Never branch or write code unless the maintainer asks for it.

## The repository's rules

The steps below hold in every repository. A repository's CLAUDE.md and `.claude/rules/` add
facts to them, such as the checks a text passes before it goes out. They set no title's form,
sections or lengths of their own.

## 1. Plan

Reply with a plan and ask for approval:

- the goal, in a sentence or two;
- the changes, with `file:line` references;
- what to check: the repository's gates, CI's jobs and the tests;
- open decisions, each with a recommendation;
- the pull request, or the stack where the change has seams, as `pull-requests` cuts it;
- the issues, where the change holds several purposes, as section 3 cuts it, and what each waits
  for.

"Approved, create the issue" means `gh issue create`, not code.

## 2. Read the latest main

```sh
git fetch origin
git rev-parse --short origin/main      # the SHA the issue cites
git show origin/main:PATH              # read files at that SHA
```

The local checkout may lag main by several commits: cite only lines read at `origin/main`. Cite a
pull request in flight by its number, as an issue that builds on its head does.

## 3. Write it

The title is a Conventional Commits header, as `commits` sets a commit's.

The body's fields are in [change.yml](change.yml), beside this file: the issue form that a
repository copies to `.github/ISSUE_TEMPLATE/`. Read the file before you write the body.

- The body holds the form's fields, in its order, each as GitHub renders it: `### LABEL`, then
  its text.
- Each field's rule is its `description`.
- A field is optional unless its `validations` say `required: true`. An empty optional field is
  left out. A person's form writes `_No response_` there instead.
- The whole body is 4000 characters at most, headings included, each line end counted as one.

An issue is one purpose: a behavior that a user or a caller can name. It lands as one pull
request, or as one stack where `pull-requests` finds seams in it. Cut a change into issues by
purpose, never by size:

- into issues that each stand alone, where its purposes share no goal;
- or into an umbrella issue and its sub-issues, where they share one. The umbrella gives the goal
  and the facts the parts share, and each sub-issue one purpose. GitHub lists the sub-issues on
  the umbrella, so its body lists none. They land on one integration branch, as `pull-requests`
  sets it.

A layer, a file or a step toward a behavior is no purpose, and takes no issue of its own. Nor does
the cap cut one. A body over it loses words first, then the detail that its pull request can
carry. Where it still runs over, look for a second purpose in it, and cut there.

Before you post a body near the cap, list what the draft dropped. A dropped fact stays where it
changes what the implementer does or what the maintainer decides. Such are where a fix goes, a
decision's cost, a trap and a list of sites. Where it cannot fit, cut by purpose into an
umbrella and its sub-issues, never by trimming it. Data that no field holds, such as a diagram, a
table or points not yet tested, goes in a comment on the issue. The reply says what was cut, if
anything.

Name another owner's issue in plain words, never as `OWNER/REPO#N` or its URL, as a link puts a
cross-reference on that issue. Never predict an issue's
number, as a hidden or deleted one shifts it: read it from what `gh issue create` prints.

Each issue keeps to this section, its cap included.

```markdown
### Summary

SUMMARY. Line references are to main SHA.

### Today

- `path/file:12-30` does X.

### Proposal

- Do Y.
```

In CI, the toolkit's [`issue`][is-action] action warns on an issue that strays from this section.
It only warns, and blocks nothing.

[is-action]: https://github.com/zadykian/toolkit/tree/main/actions/issue

## 4. File it

Write the body to `BODY.md` in the session's scratchpad, or another directory outside the
repository, and name it by one absolute path in each command. Run the checks the repository
names for a text on the title and the body. In a public repository nothing secret goes in:
no key, token or password, and no internal host, address or domain.

```sh
gh issue create --title 'TITLE' --body-file /ABSOLUTE/PATH/BODY.md [--label LABEL]
```

Labels: `feat` gets `enhancement`, `fix` gets `bug` and `docs` gets `documentation`. The other
types get none.

An umbrella goes first. Each sub-issue then joins it by the sub-issue's id, not its number:

```sh
id=$(gh api repos/OWNER/REPO/issues/SUB --jq .id)
gh api repos/OWNER/REPO/issues/UMBRELLA/sub_issues -F sub_issue_id="$id"
```

Reply with each issue's URL.

## 5. Close a duplicate

Close a duplicate by GitHub's duplicate reason, linked to its twin, never as not planned, even
when asked to close it as not planned. Where `gh issue close --reason` offers no duplicate, close
it by GraphQL, with both ids from `gh api repos/OWNER/REPO/issues/N --jq .node_id`:

```sh
gh api graphql -f query='mutation { closeIssue(input: {issueId: "DUP_ID",
  stateReason: DUPLICATE, duplicateIssueId: "TWIN_ID"}) { issue { stateReason } } }'
```

A comment before it names the twin and says what happened.
