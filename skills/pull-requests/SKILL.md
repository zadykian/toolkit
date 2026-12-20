---
name: "pull-requests"
description: "Use when delivering code changes as pull requests - one pull request per purpose, a stack of up to 5 independently mergeable PRs only where the change has seams, and a compact description."
---

# Pull requests

## Hard rules

1. Every PR is one purpose: the behavior its issue plans, end to end, with its tests and docs. Cut
   at a seam between purposes (section 2), never to meet a size.
2. A size asks a question, and cuts nothing by itself. A PR over 1000 counted lines may hold two
   purposes: look for the seam. Where there is none, keep it whole, and accept the finding with the
   reason (section 3). A PR's size is the sum of its commits' counts, as `commits` counts them. A
   merge commit counts none, nor does a commit whose body says `mechanical`.
3. No stack exceeds 5 PRs, and each closes only the issues that planned it. On `main`, one stack is
   open at a time. Work that takes more holds several purposes: it splits into sub-issues, as
   `issue` files them, on one integration branch, where 5 of their PRs may stand open (section 3).
4. Plan the cut before writing code. Its commits follow `commits`, which sets how a commit is cut,
   written and counted.

Under 20 changed lines in total, one PR of one commit is fine; skip the plan.

## 1. Plan

Before the first edit, write the plan with size estimates, counted as `commits` counts them:

```text
PR 1/2  refactor(payments): extract PaymentGateway interface        ~250
  c1  refactor(payments): extract PaymentGateway interface
  c2  refactor(payments): route StripeClient through the interface
PR 2/2  feat(checkout): retry failed gateway calls                  ~700
  c3  feat(payments): add RetryPolicy with exponential backoff
  c4  feat(payments): make retry limits configurable
  c5  feat(checkout): wrap gateway calls in RetryPolicy
```

- One PR an issue, unless section 2 finds a seam in it. The plan names the seam of each PR more.
- Order by dependency: whatever later commits need comes first.
- Estimates run low. Where a PR is estimated above 1000, look for a seam now. Where it has none,
  the plan says why it stays whole.
- Over 5 PRs, stop: the issue holds several purposes. Split it into sub-issues by purpose.
- If the user is present and the plan has more than one PR, show it and wait for a go-ahead.
  Otherwise follow it and include it in the final report.

## 2. Choose PR boundaries

A PR is one purpose, which its title states: a behavior that a user or a caller can name, end to
end, with its tests and docs. A reviewer reads it without the others, and it leaves `main`
building, passing, and deployable. An issue takes one PR, whatever its size.

Cut one PR more only at a seam, where each side stands alone:

1. **Preparatory refactors**: behavior-neutral restructuring that makes the feature easy to add.
2. **Vertical slices**: where the issue names several endpoints, commands, or use cases, one per
   PR, end to end, with tests.
3. **Expand–contract** for breaking changes to APIs, schemas, and config: add the new path beside
   the old one, migrate callers, remove the old path last. If the old path is public API, that final
   removal is the breaking commit (`!` plus `BREAKING CHANGE:` footer).
4. **Feature flag**, default off, when an incomplete feature would otherwise be user-visible.
   Turning it on is the last PR.

A layer is no seam: types, persistence and wiring that nothing calls yet go in the PR of the
behavior that needs them. Nor is a size: the next thousand lines of one purpose stay in its PR.

Never leave `main` with a compile error that the next PR fixes, untested dead code, or a schema
change that breaks running code.

## 3. Stack mechanics (git ≥ 2.38)

One branch per PR, each branched from the previous one:

```text
main ← feat/retry-1-gateway ← feat/retry-2-checkout
```

- Start the next PR's branch once its predecessor's commits are done: `git switch -c feat/retry-2-checkout`.
- Always edit from the top branch. To change a commit in a lower PR, make a `--fixup` commit on the
  top branch and run `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --update-refs main`; this
  rewrites the stack and moves every branch ref.
- A PR holds no merge commit, bar those of an integration branch's own PR. Catch up with `main`
  by rebasing from the top branch, never by merging it in:
  `git fetch origin && git rebase --update-refs origin/main`.
- Push and open PRs only when the user asked for it. Push one branch at a time, bottom first,
  with `git push --force-with-lease origin <branch>`. Open each PR against the branch below it, as a
  draft where the change takes two or more:
  `gh pr create --draft --base feat/retry-1-gateway --head feat/retry-2-checkout`.
- Link the open PRs as one stack, bottom first:
  `gh stack link feat/retry-1-gateway feat/retry-2-checkout`. It needs gh's
  stack extension: `gh extension install github/gh-stack`.
- Run `gh pr ready <number>` on each PR, bottom first, as only an event after the link names its
  stack. One PR alone opens ready. A stack the user holds stays a draft.
- A stack rests on `main`, never on a stack yet to land: wait for that one, then branch from where
  it landed. An umbrella's sub-issues don't wait: up to 5 of their PRs stand open on its integration
  branch, each on the one it waits for. Read [integration-branch.md](integration-branch.md) first.
- Once a lower PR lands, GitHub retargets the next one and rebases the rest. Before editing again,
  fetch them and move each local branch to its remote one, the top branch last: `git fetch origin`,
  then `git switch -C <branch> origin/<branch>` for each.
- Before a base moves, by a reorder, a rebase or a branch deleted, read [restack.md](restack.md):
  GitHub can merge or close a PR under it, and a merged PR never reopens.

PR titles use the Conventional Commits header format too, as `commits` sets it. The commit that
lands a PR carries its title: a merge commit in its body, a squash merge as its header. A breaking
PR has `!` in its title and a `BREAKING CHANGE:` footer. Only an attribution line may follow the
footers, one that starts `Generated with` or `🤖 Generated with`, and after that line paragraphs
of a link alone.

A finding that no change can fix warns until its PR lands. Its author accepts it with a footer,
beside any `BREAKING CHANGE:` one: `Accepts: ACTION RULE [GLOB]: REASON`. RULE is a key that the
action declares, and GLOB narrows the line to some files. The report lists the finding with the
reason, and it warns no more. A line that names no rule, gives no reason or matches nothing is a
finding.

## 4. Description

A PR's description has a skeleton, [the template](pull_request_template.md) beside this file.
GitHub offers it for a new pull request where a repository copies it to
`.github/pull_request_template.md`. Filled in, a description reads:

```markdown
# {NAME}

## Problem

What is wrong or missing today, and why it matters: one to three sentences. Closes #12.

## Changes

- One bullet per high-level change, said by behavior, not by file. Views may follow.

BREAKING CHANGE: what changed, and what callers must do.
```

- `# {NAME}` comes first: the pull request's title, word for word, and the description's one
  level-1 heading.
- `## Problem` follows it: one to three sentences, and the issue it closes, if any. A PR that
  closes none, such as a sub-issue's onto its integration branch, names its issue there:
  `Part of #13.`
- GitHub closes each issue that a closing keyword names anywhere in the body, `Closes #12`,
  `fixes #12` or `resolves #12`, once the PR lands on the default branch. So a keyword goes in
  `## Problem` alone, before the PR's own issue. Elsewhere write `for #12` or `Part of #12`, and
  grep the body for the keywords before you post it.
- `## Changes` holds bullets by behavior, not by file. Views of the change's shape may follow
  them, as many as help a reviewer. Each is a code block after a line of text: a `diff` of a shape
  that exists, a plain block of a new one, or a Mermaid diagram.
- No other sections or headings, at any level. GitHub shows a PR's place in its stack, so the
  description doesn't. 200 words at most, not counting code blocks, HTML comments, the title,
  the footers (the last paragraph of `Token: value` lines) or the attribution line.

### Views

A view shows what the bullets say, in the smallest form that makes it plain. The files that
change, and what each owns, as a file tree:

```diff
 internal/payments/
 ├── gateway.go        # PaymentGateway, the interface
+├── retry.go          # RetryPolicy, with exponential backoff
 └── stripe.go         # StripeClient, behind the gateway
```

A type or a contract that changes, as a diff of its code:

```diff
 type RetryPolicy struct {
 	MaxAttempts int
+	BaseDelay   time.Duration
 }
```

A flow between parts, in Mermaid, which GitHub renders:

```mermaid
sequenceDiagram
    participant Checkout
    participant RetryPolicy
    participant Gateway
    Checkout->>RetryPolicy: Charge(order)
    RetryPolicy->>Gateway: Charge(order)
    Gateway-->>RetryPolicy: timeout
    RetryPolicy->>Gateway: Charge(order), after backoff
    Gateway-->>Checkout: receipt
```

A call tree or pseudocode suits a change of control flow. A small fix needs no view.

## 5. Verify

Before reporting, check each commit as section 4 of `commits` says, against `main`. Then, from the
top branch, with `excl` as `commits` sets it:

```sh
# Size of each PR: its commits' counts, none for a merge or one whose body says mechanical
size() { for c in $(git rev-list --no-merges "$1".."$2"); do git log -1 --format=%b "$c" | grep -qi mechanical || git show --numstat --format= "$c" -- . "${excl[@]}"; done | awk '{s+=$1+$2} END{print s+0}'; }
size main feat/retry-1-gateway && size feat/retry-1-gateway feat/retry-2-checkout
```

Answer a size's question (hard rule 2) before reporting.

In CI, the toolkit's [`pull-requests`][prs-action] and [`pr-description`][pd-action] actions warn
on a PR that breaks these rules. Neither blocks the merge.

[prs-action]: https://github.com/zadykian/toolkit/tree/main/actions/pull-requests
[pd-action]: https://github.com/zadykian/toolkit/tree/main/actions/pr-description

## 6. Report

Finish with each PR's branch, title, counted size, and commits (hash and subject), plus any rule you
couldn't follow and why.

The user merges. Stop at "ready to merge", and give the command that lands it, as `land` runs it.
Merge only where the user asks for it in that turn, and only the PRs they name. Where their merge
command fails, give the command that fixes it, and run none. Merging into an integration branch
that your own build cut is the one exception, as [integration-branch.md](integration-branch.md)
says.

**Repository rules.** Every rule here holds in every repository. Its CLAUDE.md names only facts,
such as the build and test commands that section 5 runs, and the paths of its tests, docs and
generated code.

These rules apply unless the user explicitly asks for a single PR.
