# shellcheck shell=bash
# The cases of pull-requests/check.sh, on the commits, the size and the title of pull request #1.
# Backticks quote the report's Markdown here, never a command.
# shellcheck disable=SC2016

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

# verify runs the check with two globs of the default exclude, and the VAR=VALUE arguments over
# them.
verify() {
    check pull-requests EXCLUDE=$'**/go.sum\n**/vendor/**' "$@"
}

setup warns-once-on-a-merge-commit
answer repos/o/r/pulls/1 "$(pull '{"draft": true, "base": {"ref": "feat/x-1"}}')"
answer repos/o/r/pulls/1/commits '[{"sha": "abcdef0123", "parents": [{}, {}],
    "commit": {"message": "Merge branch '\''main'\'' into feat"}}]'
answer repos/o/r/commits/abcdef0123/pulls '[]'
answer 'repos/o/r/pulls?state=open&head=o:feat/x-1' '[]'
verify
warns "Commit \`abcdef0 Merge branch 'main' into feat\` is a merge commit, of 2 parents."
warnings 1
summarizes 'git fetch origin && git rebase --update-refs origin/feat/x-1'

# GitHub lists 250 commits at most, in pages of 100.
setup reads-every-page-and-notes-the-cap
answer repos/o/r/pulls/1 "$(pull '{"commits": 300}')"
mapfile -t subjects < <(seq -f 'feat: add %g' 250)
commits "${subjects[@]}"
verify
warns '#1 has 300 commits, and GitHub lists the first 250 alone: the check skipped the other 50.'
warnings 1

# The paths that EXCLUDE matches count for nothing, and a body that says mechanical exempts all.
setup warns-on-the-lines-of-the-commits
commits 'feat: add y' 'feat: add z' $'refactor: rename w\n\nA Mechanical rename.' 'feat: add v'
answer repos/o/r/commits/1111111 '{"files": [{"filename": "a", "additions": 260, "deletions": 41}]}'
answer repos/o/r/commits/2222222 '{"files": [{"filename": "a", "additions": 150, "deletions": 150},
    {"filename": "go.sum", "additions": 500, "deletions": 0},
    {"filename": "x/vendor/y.go", "additions": 500, "deletions": 0}]}'
answer repos/o/r/commits/3333333 '{"files": [{"filename": "a", "additions": 900, "deletions": 0}]}'
answer repos/o/r/commits/4444444 \
    '{"files": [{"filename": "a", "additions": 300, "deletions": 0}]}' \
    '{"files": [{"filename": "b", "additions": 1, "deletions": 0}]}'
verify
warnings 0
verify EXCLUDE=go.sum
warns "#1 changes 1402 lines in its commits"
warnings 1

# The default exclude leaves out the tests and the docs, and the code beside them counts.
setup counts-no-test-or-doc-by-default
commits 'feat: add y'
answer repos/o/r/commits/1111111 '{"files": [{"filename": "a/b.go", "additions": 100, "deletions": 0},
    {"filename": "a/b_test.go", "additions": 900, "deletions": 0},
    {"filename": "tests/b.sh", "additions": 900, "deletions": 0},
    {"filename": "web/b.test.ts", "additions": 900, "deletions": 0},
    {"filename": "a/README.md", "additions": 900, "deletions": 0}]}'
default=$(awk '/^    default: \|$/ { on = 1; next } on && !NF { exit } on { print $1 }' \
    "$ROOT/actions/pull-requests/action.yml")
verify EXCLUDE="$default"
warnings 0
verify EXCLUDE='**/*.md'
warns '#1 changes 2800 lines in its commits'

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
verify
warnings 0
answer repos/o/r/commits/4444444 '{"files": [{"filename": "c", "additions": 401, "deletions": 0}]}'
verify
warns '#1 changes 1001 lines in its commits, against `main`.'
warns 'title=pull-requests%3A The pull request is over 1000 changed lines::'
warnings 1

setup counts-no-lines-of-a-merge-commit
answer repos/o/r/pulls/1/commits '[{"sha": "abcdef0", "parents": [{}, {}],
    "commit": {"message": "Merge branch '\''main'\'' into feat"}}]'
answer repos/o/r/commits/abcdef0 '{"files": [{"filename": "a", "additions": 1600, "deletions": 0}]}'
answer repos/o/r/commits/abcdef0/pulls '[]'
verify
warnings 1

setup warns-on-the-title
commits 'feat: add y'
answer repos/o/r/pulls/1 "$(pull '{"title": "Add a check."}')"
verify
warns 'The PR title is not a Conventional Commits header::The PR title `Add a check.`: the header'
warnings 1
answer repos/o/r/pulls/1 "$(pull '{"title": "feat: Add a check."}')"
verify
warns 'The PR title `feat: Add a check.`: the description `Add a check.` starts uppercase.'
warns 'The PR title `feat: Add a check.`: the description `Add a check.` ends with a period.'
warnings 2
summarizes "gh pr edit 1 --title '<type>(<scope>): <description>'"

setup warns-on-a-breaking-commit-under-a-title-with-no-bang
commits $'feat!: drop y\n\nBREAKING CHANGE: y is gone.' 'feat: add z' \
    $'refactor(x)!: move w\n\nBREAKING-CHANGE: w moved.'
verify
warns 'The PR title `feat: add a check` has no `!`, but it holds breaking commits:'
warns 'commits: `1111111 feat!: drop y`, `3333333 refactor(x)!: move w`.'
warnings 1
answer repos/o/r/pulls/1 "$(pull '{"title": "feat!: drop y"}')"
verify
warnings 0
