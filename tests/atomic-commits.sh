# shellcheck shell=bash
# The cases of atomic-commits/check.sh, on the commits of pull request #1.
# Backticks quote the report's Markdown here, never a command.
# shellcheck disable=SC2016

# The check links to the skill on main, as check runs it from this checkout.
skill=https://github.com/zadykian/toolkit/blob/main/skills/atomic-commits/SKILL.md

# commits answers the commits of pull request #1, one of each message $@, in pages of 100. The
# Nth's SHA is N seven times over, as 1111111. It has one parent, and changes no file, as the pull
# request changes none.
commits() {
    local list pages
    list=$(jq -nc '[$ARGS.positional | to_entries[] |
        {sha: ("\(.key + 1)" * 7), parents: [{}], commit: {message: .value}}]' --args "$@")
    mapfile -t pages < <(jq -c 'range(0; length; 100) as $i | .[$i:$i + 100]' <<<"$list")
    answer repos/o/r/pulls/1/commits "${pages[@]}"
    for sha in $(jq -r '.[].sha' <<<"$list"); do
        answer "repos/o/r/commits/$sha" '{"files": []}'
    done
}

# atomic runs the check with two globs of the default exclude, and the VAR=VALUE arguments over
# them.
atomic() {
    check atomic-commits EXCLUDE=$'**/go.sum\n**/vendor/**' "$@"
}

setup passes-clean-commits
commits 'feat(x): add y' $'fix(a/b.c): mend z\n\nThe body says why.\n\nRefs: #1'
atomic
warnings 0
summarizes 'No findings remain'

setup warns-on-a-header-off-the-form
commits 'Add y' 'feat(X): add y' 'feat:  add y' 'feet: add y' 'feat: add z'
atomic
for subject in '1111111 Add y' '2222222 feat(X): add y' '3333333 feat:  add y' '4444444 feet'; do
    warns "Commit \`$subject"
done
warns 'Commit `1111111 Add y`: the header is not `type(scope)!: description`.'
warnings 4
summarizes "The rule: $skill#3-commit-messages-conventional-commits-100"
summarizes 'its type one of `feat fix refactor perf test docs style build ci chore revert`'
summarizes 'GIT_EDITOR="cp /tmp/msg.txt" \
    git rebase -i --update-refs main'

setup warns-on-a-header-over-72-characters
commits "feat: $(printf 'a%.0s' {1..67})" "feat: $(printf 'é%.0s' {1..66})"
atomic
warns 'Commit `1111111 feat: aaaa'
warns 'the header is 73 characters long.'
warnings 1

setup warns-on-the-description
commits 'feat: Add y' 'feat: add y.' 'feat(api): ETag the responses' 'fix: Éclair y' \
    'fix: mend Élan'
atomic
warns 'Commit `1111111 feat: Add y`: the description `Add y` starts uppercase.'
warns 'Commit `2222222 feat: add y.`: the description `add y.` ends with a period.'
warns '3333333 feat(api): ETag the responses`: the description `ETag the responses` starts'
warns '4444444 fix: Éclair y`: the description `Éclair y` starts uppercase.'
warnings 4

setup warns-on-a-body-with-no-blank-line
commits $'feat: add y\nThe body.' $'feat: add z\n\nThe body.' $'feat: add w\n \nThe body.'
atomic
warns 'Commit `1111111 feat: add y`: line 2 is `The body.`, not blank.'
warnings 1

# Trailers and URLs may run past 72 characters, but not a line of `Token: value` short of the last
# paragraph, nor the last paragraph where a line of it is no trailer.
setup warns-on-a-wide-body
wide=$(printf 'w%.0s' {1..73})
commits "feat: add y

$wide
See https://example.test/$wide

Co-Authored-By: A $wide <a@example.test>
Refs: #1
  $wide" "feat: add z

Refs: $wide

Not a trailer: $wide
Refs: #2"
atomic
warns "Commit \`1111111 feat: add y\`: line 3 is 73 characters long: \`$wide\`."
warns 'Commit `2222222 feat: add z`: line 3 is 79 characters long'
warns 'Commit `2222222 feat: add z`: line 5 is 88 characters long'
warnings 3

# BREAKING CHANGE is no token for git, so a paragraph that holds it is body, as wide as it may not be.
setup warns-on-a-wide-breaking-footer
answer repos/o/r/pulls/1 "$(pull '{"title": "feat!: drop y"}')"
commits "feat!: drop y

BREAKING CHANGE: $wide
Refs: #1"
atomic
warns "Commit \`1111111 feat!: drop y\`: line 3 is 90 characters long"
warnings 1

setup warns-on-a-breaking-change-marked-one-way
answer repos/o/r/pulls/1 "$(pull '{"title": "feat!: drop y"}')"
commits 'feat!: drop y' $'feat: drop z\n\nBREAKING CHANGE: z is gone.' \
    $'feat(x)!: drop w\n\nBREAKING-CHANGE: w is gone.' \
    $'feat!: drop v\n\nWhy.\n\nBREAKING CHANGE: v is gone.\nRefs: #1'
atomic
warns 'Commit `1111111 feat!: drop y`: the header has `!`, but no `BREAKING CHANGE:` footer.'
warns 'Commit `2222222 feat: drop z`: a `BREAKING CHANGE:` footer, but no `!` in the header.'
warnings 2

# The Refs footer is a trailer of the last paragraph.
setup warns-on-a-revert-with-no-refs
commits 'revert: feat: add y' $'revert: feat: add z\n\nIt broke w.\n\nRefs: 1111111' \
    $'revert: feat: add v\n\nRefs: 2222222\n\nIt broke w.'
atomic
warns 'Commit `1111111 revert: feat: add y`: no `Refs:` footer names the reverted commit.'
warns 'Commit `3333333 revert: feat: add v`: no `Refs:` footer'
warnings 2

setup warns-on-a-fixup-or-wip-commit
commits 'fixup! feat: add y' 'squash! feat: add y' 'amend! feat: add y' 'WIP' 'wip: Add y.' \
    'wipe the cache'
atomic
for sha in 1111111 2222222 3333333 4444444 5555555; do
    warns "title=atomic-commits%3A A fixup or WIP commit::Commit \`$sha"
done
warns 'Commit `1111111 fixup! feat: add y` is temporary: its header starts `fixup!`.'
warns 'Commit `6666666 wipe the cache`: the header is not'
warnings 6
summarizes 'GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --update-refs main'

setup warns-once-on-a-merge-commit
answer repos/o/r/pulls/1 "$(pull '{"draft": true, "base": {"ref": "feat/x-1"}}')"
answer repos/o/r/pulls/1/commits '[{"sha": "abcdef0123", "parents": [{}, {}],
    "commit": {"message": "Merge branch '\''main'\'' into feat"}}]'
answer repos/o/r/commits/abcdef0123/pulls '[]'
answer 'repos/o/r/pulls?state=open&head=o:feat/x-1' '[]'
atomic
warns "Commit \`abcdef0 Merge branch 'main' into feat\` is a merge commit, of 2 parents."
warnings 1
summarizes 'git fetch origin && git rebase --update-refs origin/feat/x-1'

# GitHub lists 250 commits at most, in pages of 100.
setup reads-every-page-and-notes-the-cap
answer repos/o/r/pulls/1 "$(pull '{"commits": 300}')"
mapfile -t subjects < <(seq -f 'feat: add %g' 249)
commits "${subjects[@]}" 'Add the last'
atomic
warns 'Commit `2502502 Add the last`: the header is not'
warns '#1 has 300 commits, and GitHub lists the first 250 alone: the check skipped the other 50.'
warnings 2

# The paths that EXCLUDE matches count for nothing, and a body that says mechanical exempts all.
setup warns-on-a-large-commit
commits 'feat: add y' 'feat: add z' $'refactor: rename w\n\nA Mechanical rename.' 'feat: add v'
answer repos/o/r/commits/1111111 '{"files": [{"filename": "a", "additions": 260, "deletions": 41}]}'
answer repos/o/r/commits/2222222 '{"files": [{"filename": "a", "additions": 150, "deletions": 150},
    {"filename": "go.sum", "additions": 500, "deletions": 0},
    {"filename": "x/vendor/y.go", "additions": 500, "deletions": 0}]}'
answer repos/o/r/commits/3333333 '{"files": [{"filename": "a", "additions": 900, "deletions": 0}]}'
answer repos/o/r/commits/4444444 \
    '{"files": [{"filename": "a", "additions": 300, "deletions": 0}]}' \
    '{"files": [{"filename": "b", "additions": 1, "deletions": 0}]}'
atomic
warns 'Commit `1111111 feat: add y` changes 301 lines, and its body does not say `mechanical`.'
warns 'Commit `4444444 feat: add v` changes 301 lines'
warnings 2
atomic EXCLUDE=go.sum
warns 'Commit `2222222 feat: add z` changes 800 lines'
warns "#1 changes 1402 lines in its commits"
warnings 4

# The default exclude leaves out the tests and the docs, and the code beside them counts.
setup counts-no-test-or-doc-by-default
commits 'feat: add y'
answer repos/o/r/commits/1111111 '{"files": [{"filename": "a/b.go", "additions": 100, "deletions": 0},
    {"filename": "a/b_test.go", "additions": 900, "deletions": 0},
    {"filename": "tests/b.sh", "additions": 900, "deletions": 0},
    {"filename": "web/b.test.ts", "additions": 900, "deletions": 0},
    {"filename": "a/README.md", "additions": 900, "deletions": 0}]}'
default=$(awk '/^    default: \|$/ { on = 1; next } on && !NF { exit } on { print $1 }' \
    "$ROOT/actions/atomic-commits/action.yml")
atomic EXCLUDE="$default"
warnings 0
atomic EXCLUDE='**/*.md'
warns 'Commit `1111111 feat: add y` changes 2800 lines'

# A pull request's size is the sum of its commits' counts: a mechanical commit counts none, and a
# merge commit none. A temporary commit counts, as folding it in keeps its lines. The size reads the
# commits that GitHub lists alone.
setup warns-on-a-large-pull-request
commits 'feat: add y' 'feat: add z' $'refactor: rename w\n\nA mechanical rename.' 'fixup! feat: add y'
answer repos/o/r/commits/1111111 '{"files": [{"filename": "a", "additions": 300, "deletions": 0}]}'
answer repos/o/r/commits/2222222 '{"files": [{"filename": "b", "additions": 151, "deletions": 149},
    {"filename": "go.sum", "additions": 900, "deletions": 0}]}'
answer repos/o/r/commits/3333333 '{"files": [{"filename": "a", "additions": 976, "deletions": 0}]}'
answer repos/o/r/commits/4444444 '{"files": [{"filename": "c", "additions": 400, "deletions": 0}]}'
atomic
warnings 1
answer repos/o/r/commits/4444444 '{"files": [{"filename": "c", "additions": 401, "deletions": 0}]}'
atomic
warns '#1 changes 1001 lines in its commits, against `main`.'
warns 'title=atomic-commits%3A The pull request is over 1000 changed lines::'
warnings 2

setup counts-no-lines-of-a-merge-commit
answer repos/o/r/pulls/1/commits '[{"sha": "abcdef0", "parents": [{}, {}],
    "commit": {"message": "Merge branch '\''main'\'' into feat"}}]'
answer repos/o/r/commits/abcdef0 '{"files": [{"filename": "a", "additions": 1600, "deletions": 0}]}'
answer repos/o/r/commits/abcdef0/pulls '[]'
atomic
warnings 1

# A stack holds as many pull requests as GitHub links in it.
setup warns-on-a-stack-over-the-cap
commits 'feat: add y'
answer repos/o/r/pulls/1 "$(pull '{"stack": {"size": 5}}')"
atomic
warnings 0
answer repos/o/r/pulls/1 "$(pull '{"stack": {"size": 6}}')"
atomic
warns 'title=atomic-commits%3A The stack holds over 5 pull requests::'
warns '#1 stands in a stack of 6 pull requests.'
warnings 1

# One stack is open at a time, a draft or not: none rests on the head branch of a pull request
# that is yet to land off the default branch. Outside a stack, the pull request's own base stands
# for the stack's.
setup warns-on-a-pull-request-on-a-stack-yet-to-land
commits 'feat: add y'
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "feat/x-1"},
    "stack": {"size": 2, "position": 2, "base": {"ref": "main"}}}')"
atomic
warnings 0
answer repos/o/r/pulls/1 "$(pull '{"draft": true,
    "stack": {"size": 2, "position": 1, "base": {"ref": "feat/x-5"}}}')"
answer 'repos/o/r/pulls?state=open&head=o:feat/x-5' '[{"number": 5, "base": {"ref": "feat/x-4"}}]'
atomic
warns 'title=atomic-commits%3A A pull request on a stack yet to land::'
warns '#1 rests on `feat/x-5`, the head branch of #5, which is yet to land on `feat/x-4`.'
warnings 1
summarizes 'gh pr edit 1 --base <branch>'
summarizes '/skills/atomic-commits/integration-branch.md'
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "feat/x-1"}}')"
answer 'repos/o/r/pulls?state=open&head=o:feat/x-1' '[{"number": 4, "base": {"ref": "feat/x-0"}}]'
atomic
warns '#1 rests on `feat/x-1`, the head branch of #4, which is yet to land on `feat/x-0`.'
warnings 1
# An integration branch heads no pull request, or its own into the default branch.
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "feature/x"},
    "stack": {"size": 2, "position": 1, "base": {"ref": "feature/x"}}}')"
answer 'repos/o/r/pulls?state=open&head=o:feature/x' '[]'
atomic
warnings 0
answer 'repos/o/r/pulls?state=open&head=o:feature/x' '[{"number": 3, "base": {"ref": "main"}}]'
atomic
warnings 0
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "dev", "repo": {"default_branch": "dev"}}}')"
atomic
warnings 0

setup warns-on-the-title
commits 'feat: add y'
answer repos/o/r/pulls/1 "$(pull '{"title": "Add a check."}')"
atomic
warns 'The PR title is not a Conventional Commits header::The PR title `Add a check.`: the header'
warnings 1
answer repos/o/r/pulls/1 "$(pull '{"title": "feat: Add a check."}')"
atomic
warns 'The PR title `feat: Add a check.`: the description `Add a check.` starts uppercase.'
warns 'The PR title `feat: Add a check.`: the description `Add a check.` ends with a period.'
warnings 2
summarizes "gh pr edit 1 --title '<type>(<scope>): <description>'"

setup warns-on-a-breaking-commit-under-a-title-with-no-bang
commits $'feat!: drop y\n\nBREAKING CHANGE: y is gone.' 'feat: add z' \
    $'refactor(x)!: move w\n\nBREAKING-CHANGE: w moved.'
atomic
warns 'The PR title `feat: add a check` has no `!`, but it holds breaking commits:'
warns 'commits: `1111111 feat!: drop y`, `3333333 refactor(x)!: move w`.'
warnings 1
answer repos/o/r/pulls/1 "$(pull '{"title": "feat!: drop y"}')"
atomic
warnings 0
