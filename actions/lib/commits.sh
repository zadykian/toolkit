# shellcheck shell=bash
# What the commits and the pull-requests check share: the commits of a pull request, the merges
# that landed, a commit's size and a header's form. A check.sh sources it, after report.sh and
# glob.sh:
#
#   pull_read             sets base, total, linked, trunk, default, head and title: the pull
#                         request's base, commit count, stack size and stack base, the default
#                         branch, and its head branch and title. Outside a stack, trunk is base
#   commits_list          sets commits: the SHA, parent count, message line count, first and
#                         second parent of each commit, and after each the lines of its message.
#                         It sets landed, the SHAs that take no finding, and needs head and base
#   commit_size SHA BODY  prints the lines SHA changes out of the paths that EXCLUDE leaves in,
#                         none where BODY says mechanical
#   changed PATH FILTER   prints the lines that the files of the gh api PATH change, as the jq
#                         FILTER selects them, out of the paths that EXCLUDE leaves in
#   breaking_mark LINE... succeeds where the message's LINEs mark a breaking change: a ! in the
#                         header, or a BREAKING CHANGE footer
#   header NAME TEXT [RULE]  records the findings of the header TEXT, which NAME names, under
#                         RULE, or each under its own rule: header, header-length, description
#
# It also sets types, header_form, which a header must match, and the caps max_commit_lines,
# max_pr_lines and max_stack_prs. temporary matches the header of a commit to fold in or rebase
# away. Sourcing it runs nothing.

# The skill fixes these, and no input changes them.
types='feat fix refactor perf test docs style build ci chore revert'
max_commit_lines=300 max_pr_lines=1000 max_stack_prs=5
export max_commit_lines max_pr_lines max_stack_prs
header_form="^(${types// /|})(\([a-z0-9._/-]+\))?!?: [^ ]"
temporary='^((fixup|squash|amend)!|wip([^[:alnum:]]|$))'
export temporary
commits='' base='' total='' linked='' trunk='' default='' head='' title=''
export total linked trunk default title
declare -A landed=()

pull_read() {
    local pull
    pull=$(gh api "repos/$GH_REPO/pulls/$PR" --jq '[.base.ref, .commits // 0, .stack.size // 0,
        .stack.base.ref // .base.ref, .base.repo.default_branch, .head.ref // "-", .title] |
        map(tostring) | join(" ")')
    read -r base total linked trunk default head title <<<"$pull"
}

changed() {
    local files count path sum=0
    files=$(gh api --paginate "$1" --jq "$2 | \"\\(.additions + .deletions)\\t\\(.filename)\"")
    while IFS=$'\t' read -r count path; do
        [ -z "$path" ] || excluded "$path" || sum=$((sum + count))
    done <<<"$files"
    echo "$sum"
}

commit_size() {
    if [[ ${2,,} == *mechanical* ]]; then
        echo 0
    else
        changed "repos/$GH_REPO/commits/$1?per_page=100" '.files[]'
    fi
}

breaking_mark() {
    [[ ${1%%: *} == *! ]] || printf '%s\n' "${@:2}" | grep -Eq '^BREAKING[ -]CHANGE:'
}

header() {
    local description=${2#*: }
    [[ $2 =~ $header_form ]] ||
        finding "${3:-header}" "$1: the header is not \`type(scope)!: description\`."
    [ "${#2}" -le 72 ] || finding "${3:-header-length}" "$1: the header is ${#2} characters long."
    [[ $2 == *': '* ]] || return 0
    if [[ $description =~ ^[[:upper:]] ]]; then
        finding "${3:-description}" "$1: the description \`$description\` starts uppercase."
    fi
    if [[ $description == *. ]]; then
        finding "${3:-description}" "$1: the description \`$description\` ends with a period."
    fi
}

commits_list() {
    local sha parents count first second i pulls brought inner other ahead others=()
    commits=$(gh api --paginate "repos/$GH_REPO/pulls/$PR/commits?per_page=100" --jq '.[] | {sha,
        parents: (.parents | length), first: (.parents[0].sha // "-"),
        second: (.parents[1].sha // "-"),
        lines: (.commit.message | sub("\\s+$"; "") | split("\n"))} |
        "\(.sha) \(.parents) \(.lines | length) \(.first) \(.second)", .lines[]')
    [ -n "$commits" ] || cannot_check 'GitHub lists none of its commits.'
    # A merge commit that landed a pull request into this one's head branch, as an integration
    # branch's pull request holds, takes no finding. Nor do the commits that it brought in: its
    # own run checked them, and they count toward no size. gh stack merge lands a whole stack
    # under one merge, and commits/SHA/pulls lists its bottom pull request alone, so compare
    # lists what the merge brought in, from its first parent.
    landed=()
    while read -r sha parents count first second; do
        for ((i = 0; i < count; i++)); do IFS= read -r _; done
        [ "$parents" -gt 1 ] || continue
        pulls=$(gh api "repos/$GH_REPO/commits/$sha/pulls")
        if ! jq -e --arg head "$head" 'any(.[]; .merged_at != null and .base.ref == $head)' \
            <<<"$pulls" >/dev/null; then
            others+=("$sha $second")
            continue
        fi
        brought=$(gh api --paginate "repos/$GH_REPO/compare/$first...$sha?per_page=100" \
            --jq '.commits[].sha')
        while read -r inner; do landed[$inner]=1; done <<<"$brought"
        landed[$sha]=1
    done <<<"$commits"
    # An integration branch catches up with its base by a merge, as a rebase would rewrite the
    # landed merges, which GitHub signed. So beside a landed merge, a merge of a commit that the
    # base holds takes no finding either.
    if [ "${#landed[@]}" -gt 0 ]; then
        for other in "${others[@]}"; do
            read -r sha second <<<"$other"
            [ "$second" != - ] || continue
            ahead=$(gh api "repos/$GH_REPO/compare/$base...$second" --jq .ahead_by)
            [ "$ahead" != 0 ] || landed[$sha]=1
        done
    fi
}
