---
name: "commits"
description: "Use when committing code changes in a git repo - cut self-contained Conventional Commits, each one logical change that builds and passes its tests on its own."
---

# Commits

## Hard rules

1. Every commit is one logical change, builds, and passes tests on its own.
2. Every commit message follows Conventional Commits 1.0.0 (section 2). A change that fits two types
   is two commits.
3. A size asks a question, and cuts nothing by itself. A commit over 300 counted lines may hold two
   logical changes: look for the seam. Where there is none, keep it whole, and accept the finding
   with the reason, as `pull-requests` says. A purely mechanical commit (rename, move, formatting,
   regenerated code) counts none, where its body says `mechanical`, capitalized or not.
4. Plan the cut before writing code, then commit as you go. Never write everything first and split
   afterwards: after-the-fact splits produce commits that don't build.

**Counting lines:** insertions + deletions (`git diff --numstat`). Tests and docs count none, so
neither is cut to fit: they go in the commit of the code they cover. Nor do lockfiles, generated
code or vendored dependencies (see the pathspecs under "Verify"). Never shrink a count by leaving
out other hand-written files, or by compressing formatting.

Under 20 changed lines in total, one commit is fine. `pull-requests` sets how the commits are
planned and gathered into pull requests.

## 1. Shape each commit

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

## 2. Commit messages: Conventional Commits 1.0.0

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
`Reviewed-by: Name`, `Co-authored-by: Name <email>`. A model's `Co-Authored-By:` trailer names the
model that wrote the commit, so a commit that a subagent makes names the subagent's model, and a
stack may mix them.

A message names nothing that only your own notes resolve, such as a review finding's number.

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

## 3. Work loop

For each planned commit:

1. Make the smallest edit that completes it.
2. Run the build and the relevant tests.
3. Stage only its files with `git add <paths>`, never `git add -A` or `git commit -a`. Check
   `git status --short` and `git diff --cached --stat`.
4. Commit with a Conventional Commits message.

A changed file that you did not change is another session's work, or the user's: leave it
unstaged, and report a gate it breaks. For work that runs over several commands, make a work tree
of its own, `git worktree add DIR BRANCH`, so that no other session's checkout moves it.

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

- Rewording many commits by a filter, such as `git filter-branch --msg-filter`: drop each line of
  blanks alone, which a body's rules read as neither blank nor text. Check every message after,
  and diff each tree against a backup ref, to show that the messages alone changed.

## 4. Verify

Before reporting, from the top branch, against the base `<base>`:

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

# Size of every commit
for c in $(git rev-list --reverse <base>..HEAD); do
  n=$(git show --numstat --format= "$c" -- . "${excl[@]}" | awk '{s+=$1+$2} END{print s+0}')
  echo "$n  $(git log -1 --format='%h %s' "$c")"
done

# Headers: Conventional Commits and ≤ 72 chars. Both print nothing when clean.
types='feat|fix|refactor|perf|test|docs|style|build|ci|chore|revert'
git log --format=%s <base>..HEAD | grep -vE "^($types)(\([a-z0-9._/-]+\))?!?: [^ ]"
git log --format=%s <base>..HEAD | awk 'length > 72'

# Every commit builds, passes its tests and its lint gates
git rebase --exec 'unset GIT_DIR; <build && test && lint>' <base>
```

If the suite is slow, run build plus affected tests per commit, and the full suite on the tip.
If `--exec` stops on a commit, fix that commit (`git commit --amend`), then `git rebase --continue`.

- Lint each commit, prose gates too, not the tip alone. A fix folded in can merge cleanly and
  still break a later commit. It can push a file over its cap at a middle commit alone, or leave a
  field unused until a later one. Blame picks a fold's commit by a changed line. It sees no
  deleted line and no use of a symbol, so a fix can land below the commit that defines what it
  needs.
- In a linked work tree, `--exec` exports `GIT_DIR` to its command. So a test that runs git in a
  repository of its own reaches the real one, where it can set `core.bare` or commit. Hence the
  `unset`. Give a test's git an environment of its own, and check `git config core.bare` and
  the reflog after a run.
- A rebase that changes no content, of branches already in review, needs no run per commit: push
  with leases, and let CI check the pull requests.

Fix a header that doesn't conform before reporting, and answer a size's question (hard rule 3).

In CI, the toolkit's [`commits`][commits-action] action warns on a pull request whose commits
break these rules. It never blocks the merge.

[commits-action]: https://github.com/zadykian/toolkit/tree/main/actions/commits

## 5. Report

Finish with each commit's hash, subject and counted size, plus any rule you couldn't follow and
why.

**Repository rules.** Every rule here holds in every repository. Its CLAUDE.md names only facts,
such as the build and test commands that section 4 runs, and the paths of its tests, docs and
generated code.

These rules apply unless the user explicitly asks for a single commit.
