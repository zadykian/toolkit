---
name: "atomic-commits"
description: "Use when implementing code changes in a git repo - deliver self-contained Conventional Commits and one pull request per purpose, and stack up to 5 independently mergeable PRs only where the change has seams."
---

# Atomic commits and stacked PRs

## Hard rules

1. Every commit is one logical change, builds, and passes tests on its own.
2. Every commit message follows Conventional Commits 1.0.0 (section 3). A change that fits two types
   is two commits.
3. Every PR is one purpose: the behavior its issue plans, end to end, with its tests and docs. Cut
   at a seam between purposes (section 5), never to meet a size.
4. A size asks a question, and cuts nothing by itself. A commit over 300 counted lines may hold two
   logical changes, and a PR over 1000 two purposes: look for the seam. Where there is none, keep
   it whole, and accept the finding with the reason (section 6). A PR's size is the sum of its
   commits' counts, where a merge commit counts none. Nor do purely mechanical commits (rename,
   move, formatting, regenerated code), where their body says `mechanical`, capitalized or not.
5. No stack exceeds 5 PRs, and each closes only the issues that planned it. Work that takes more
   holds several purposes: it splits into sub-issues by purpose, as `issue` files them.
6. Plan the cut before writing code, then commit as you go. Never write everything first and split
   afterwards: after-the-fact splits produce commits that don't build.

**Counting lines:** insertions + deletions (`git diff --numstat`). Tests and docs count none, so
neither is cut to fit: they go in the commit of the code they cover. Nor do lockfiles, generated
code or vendored dependencies (see the pathspecs under "Verify"). Never shrink a count by leaving
out other hand-written files, or by compressing formatting.

Under 20 changed lines in total, one commit is fine; skip the plan.

## 1. Plan

Before the first edit, write the plan with size estimates, counted as above:

```text
PR 1/2  refactor(payments): extract PaymentGateway interface        ~250
  c1  refactor(payments): extract PaymentGateway interface
  c2  refactor(payments): route StripeClient through the interface
PR 2/2  feat(checkout): retry failed gateway calls                  ~700
  c3  feat(payments): add RetryPolicy with exponential backoff
  c4  feat(payments): make retry limits configurable
  c5  feat(checkout): wrap gateway calls in RetryPolicy
```

- One PR an issue, unless section 5 finds a seam in it. The plan names the seam of each PR more.
- Order by dependency: whatever later commits need comes first.
- Estimates run low. Where a PR is estimated above 1000, look for a seam now. Where it has none,
  the plan says why it stays whole.
- Over 5 PRs, stop: the issue holds several purposes. Split it into sub-issues by purpose.
- If the user is present and the plan has more than one PR, show it and wait for a go-ahead.
  Otherwise follow it and include it in the final report.

## 2. Shape each commit

Separate commits for:

- Refactoring (no behavior change) and behavior change. Refactor first.
- Mechanical changes (rename, move, format, dependency bump, codegen) and hand-written logic.
- Moving code and editing it: move it unchanged in one commit, edit it in the next, so the diff
  shows only real changes.
- Unrelated fixes noticed along the way: their own commit, or note them and leave them.

Keep together:

- Code and the tests that prove it.
- A change and the edits needed to keep everything compiling (call sites, mocks, fixtures).

Never commit debug output, commented-out code, WIP, or a "fix previous commit" commit. Fold fixes
into the commit they belong to.

## 3. Commit messages: Conventional Commits 1.0.0

Spec: <https://www.conventionalcommits.org/en/v1.0.0/>

```text
<type>[(scope)][!]: <description>

[body]

[footer(s)]
```

**Header** (required, ≤ 72 characters in total):

- `type`, lowercase. Use `feat` for a new feature (SemVer MINOR) and `fix` for a bug fix (SemVer
  PATCH) whenever they apply. Otherwise: `refactor`, `perf`, `test`, `docs`, `style`, `build`, `ci`,
  `chore`, `revert`.
- `(scope)`, optional: a lowercase noun naming the part of the codebase, e.g. `feat(payments):`.
- `!`, optional, directly before the colon: marks a breaking change. Allowed on any type.
- A colon and one space, then the description: an imperative summary of the change, starting
  lowercase, no trailing period.

**Body** (optional): one blank line after the header; free-form paragraphs explaining why the change
was made. Wrap at 72, footers included, except the trailers and a line that holds a URL. The
trailers are a last paragraph of footers that are each `Token: value`.

**Footers** (optional): one blank line after the body (or the header, if there is no body). Each
footer is `Token: value` or `Token #value`, and tokens use `-` instead of spaces: `Refs: #412`,
`Reviewed-by: Name`, `Co-authored-by: Name <email>`.

**Breaking changes** (SemVer MAJOR): put `!` in the header and add a footer
`BREAKING CHANGE: <what changed and what callers must do>`. The token must be uppercase;
`BREAKING-CHANGE` means the same. The spec accepts either marker alone; use both so the migration
note is never lost.

**Reverts:** `revert: <header of the reverted commit>` with a footer `Refs: <sha>`.

Examples:

```text
feat(payments): add RetryPolicy with exponential backoff

Gateway calls fail transiently under load. Retrying with backoff
keeps these failures from reaching checkout.

Refs: #412
```

```text
refactor(payments)!: remove legacy ChargeClient

BREAKING CHANGE: ChargeClient is removed; call PaymentGateway.Charge
instead.
```

A commit whose header starts `fixup!`, `squash!` or `amend!` is temporary and doesn't conform:
autosquash it before pushing or reporting.

## 4. Work loop

For each planned commit:

1. Make the smallest edit that completes it.
2. Run the build and the relevant tests.
3. Stage only its files with `git add <paths>`, then check `git diff --cached --stat`.
4. Commit with a Conventional Commits message.

The shell is non-interactive. Never run `git add -p`, `git add -i`, or a bare `git rebase -i`.
Instead:

- Two commits that touch the same file: write the file's intermediate state, commit, then write its
  final state.
- Fixing an earlier commit: `git commit --fixup=<sha>`, then
  `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --update-refs <base>`.
- Rewording the last commit: `git commit --amend -m "<header>" -m "<body>"`.
- Rewording an earlier commit: write the full message to `/tmp/msg.txt`, then run the command
  below. One commit per run.

  ```sh
  GIT_SEQUENCE_EDITOR="perl -pi -e 's/^pick <sha7>/reword <sha7>/'" GIT_EDITOR="cp /tmp/msg.txt" git rebase -i --update-refs <base>
  ```

## 5. Choose PR boundaries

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

## 6. Stack mechanics (git ≥ 2.38)

One branch per PR, each branched from the previous one:

```text
main ← feat/retry-1-gateway ← feat/retry-2-checkout
```

- Start the next PR's branch once its predecessor's commits are done: `git switch -c feat/retry-2-checkout`.
- Always edit from the top branch. To change a commit in a lower PR, make a `--fixup` commit on the
  top branch and run `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --update-refs main`; this
  rewrites the stack and moves every branch ref.
- A PR holds no merge commit, bar one that landed a PR into its head branch, as an integration
  branch's PR does. That merge and the commits it brought in take no finding. Catch up with `main`
  by rebasing from the top branch, never by merging it in:
  `git fetch origin && git rebase --update-refs origin/main`.
- Push and open PRs only when the user asked for it. Push each branch with
  `git push --force-with-lease origin <branch>`. Open each PR against the branch below it, as a
  draft where the change takes two or more:
  `gh pr create --draft --base feat/retry-1-gateway --head feat/retry-2-checkout`.
- Link the open PRs as one stack, bottom first:
  `gh stack link feat/retry-1-gateway feat/retry-2-checkout`. It needs gh's
  stack extension: `gh extension install github/gh-stack`.
- Only a stack on a branch that no ready PR heads, such as `main` or an integration branch, goes
  ready. Run `gh pr ready <number>` on each PR, bottom first, as only an event after the link
  names its stack. One PR alone on such a branch opens ready. A stack the user holds stays a draft.
- A stack on another stack, on a ready PR's head branch, stays a draft: CI runs one stack's long
  jobs at a time. Once the stack below lands, rebase it onto that stack's base, and mark it ready.
- Once a lower PR lands, GitHub retargets the next one and rebases the rest. Before editing again,
  fetch them and move each local branch to its remote one, the top branch last: `git fetch origin`,
  then `git switch -C <branch> origin/<branch>` for each.

PR titles use the Conventional Commits header format too. The commit that lands a PR carries its
title: a merge commit in its body, a squash merge as its header. A breaking PR has `!` in its title
and a `BREAKING CHANGE:` footer. Only an attribution line may follow the footers, one
that starts `Generated with` or `🤖 Generated with`, and after that line paragraphs of a link alone.

A finding that no change can fix warns until its PR lands. Its author accepts it with a footer,
beside any `BREAKING CHANGE:` one: `Accepts: ACTION RULE [GLOB]: REASON`. RULE is a key that the
action declares, and GLOB narrows the line to some files. The report lists the finding with the
reason, and it warns no more. A line that names no rule, gives no reason or matches nothing is a
finding.

PR description, whose skeleton is [the template](pull_request_template.md) beside this file.
GitHub offers it for a new pull request where a repository copies it to
`.github/pull_request_template.md`. Filled in, a description reads:

```markdown
# {NAME}

## Problem

What is wrong or missing today, and why it matters: one to three sentences. Closes #12.

## Changes

- One bullet per high-level change, said by behavior, not by file.

BREAKING CHANGE: what changed, and what callers must do.
```

- `# {NAME}` comes first: the pull request's title, word for word, and the description's one
  level-1 heading.
- `## Problem` follows it: one to three sentences, and the issue it closes, if any.
- `## Changes` holds bullets by behavior, not by file.
- No other sections or headings, at any level. GitHub shows a PR's place in its stack, so the
  description doesn't. 200 words at most, not counting code blocks, HTML comments, the title,
  the footers (the last paragraph of `Token: value` lines) or the attribution line.

## 7. Verify

From the top branch, before reporting:

```sh
excl=(
  ':(exclude,glob)**/go.sum' ':(exclude,glob)**/*.pb.go' ':(exclude,glob)**/*_gen.go'
  ':(exclude,glob)**/*.g.cs' ':(exclude,glob)**/*.Designer.cs' ':(exclude,glob)**/*ModelSnapshot.cs'
  ':(exclude,glob)**/package-lock.json' ':(exclude,glob)**/packages.lock.json'
  ':(exclude,glob)**/vendor/**' ':(exclude,glob)**/*.md' ':(exclude,glob)**/*_test.go'
  ':(exclude,glob)**/*_test.py' ':(exclude,glob)**/*.test.*' ':(exclude,glob)**/*.spec.*'
  ':(exclude,glob)**/*Tests.cs' ':(exclude,glob)**/*.Tests/**' ':(exclude,glob)**/test/**'
  ':(exclude,glob)**/tests/**' ':(exclude,glob)**/testdata/**' ':(exclude,glob)**/__tests__/**'
)

# Size of every commit in the stack
for c in $(git rev-list --reverse main..HEAD); do
  n=$(git show --numstat --format= "$c" -- . "${excl[@]}" | awk '{s+=$1+$2} END{print s+0}')
  echo "$n  $(git log -1 --format='%h %s' "$c")"
done

# Size of each PR: its commits' counts, none for a merge or one whose body says mechanical
size() { for c in $(git rev-list --no-merges "$1".."$2"); do git log -1 --format=%b "$c" | grep -qi mechanical || git show --numstat --format= "$c" -- . "${excl[@]}"; done | awk '{s+=$1+$2} END{print s+0}'; }
size main feat/retry-1-gateway && size feat/retry-1-gateway feat/retry-2-checkout

# Headers: Conventional Commits and ≤ 72 chars. Both print nothing when clean.
types='feat|fix|refactor|perf|test|docs|style|build|ci|chore|revert'
git log --format=%s main..HEAD | grep -vE "^($types)(\([a-z0-9._/-]+\))?!?: [^ ]"
git log --format=%s main..HEAD | awk 'length > 72'

# Every commit builds and passes tests
git rebase --exec '<build && test>' main
```

If the suite is slow, run build plus affected tests per commit, and the full suite on each PR's tip.
If `--exec` stops on a commit, fix that commit (`git commit --amend`), then `git rebase --continue`.
If a header doesn't conform, fix it before reporting. If a size is over its mark, answer its
question, as hard rule 4 says.

In CI, the toolkit's [`atomic-commits`][ac-action] and [`pr-description`][pd-action] actions warn
on a PR that breaks these rules. Neither blocks the merge.

[ac-action]: https://github.com/zadykian/toolkit/tree/main/actions/atomic-commits
[pd-action]: https://github.com/zadykian/toolkit/tree/main/actions/pr-description

## 8. Report

Finish with each PR's branch, title, counted size, and commits (hash and subject), plus any rule you
couldn't follow and why.

**Repository rules.** Every rule here holds in every repository. Its CLAUDE.md names only facts,
such as the build and test commands that section 7 runs, and the paths of its tests, docs and
generated code.

These rules apply unless the user explicitly asks for a single commit or a single PR.
