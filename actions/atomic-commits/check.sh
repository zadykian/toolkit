#!/bin/bash
# Warns where the commits, the size, the stack or the title of pull request $PR of $GH_REPO break
# the rules of the atomic-commits skill. EXCLUDE holds the input that action.yml describes.

set -euo pipefail
# A $(...) fails as its command fails. A length counts characters, not bytes.
shopt -s inherit_errexit
export LC_ALL=C.UTF-8
# shellcheck source=actions/lib/report.sh
. "$GITHUB_ACTION_PATH/../lib/report.sh"
# shellcheck source=actions/lib/glob.sh
. "$GITHUB_ACTION_PATH/../lib/glob.sh"
# shellcheck source=actions/lib/markdown.sh
. "$GITHUB_ACTION_PATH/../lib/markdown.sh"

# changed prints the lines changed in the files that the gh api path $1 lists, as the jq filter $2
# gives them, out of the files that EXCLUDE matches.
changed() {
    local files count path sum=0
    files=$(gh api --paginate "$1" --jq "$2 | \"\\(.additions + .deletions)\\t\\(.filename)\"")
    while IFS=$'\t' read -r count path; do
        [ -z "$path" ] || excluded "$path" || sum=$((sum + count))
    done <<<"$files"
    echo "$sum"
}

# header records the findings of the header $2, which $1 names, under the rule $3, or each under
# its own rule where $3 is omitted.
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

# message records the findings of the body and the footers of the commit $1, whose message has
# the lines $2...
message() {
    local lines=("${@:2}") start i bang=false footer=false refs=false
    start=$(trailers "${lines[@]}")
    if [ $# -gt 2 ] && [ -n "${lines[1]//[[:space:]]/}" ]; then
        finding body-blank "Commit $1: line 2 is \`${lines[1]}\`, not blank."
    fi
    for ((i = 1; i < start; i++)); do
        [ "${#lines[i]}" -le 72 ] || [[ ${lines[i]} == *://* ]] || finding body-width \
            "Commit $1: line $((i + 1)) is ${#lines[i]} characters long: \`${lines[i]}\`."
    done
    [[ ${lines[0]%%: *} != *! ]] || bang=true
    for ((i = 1; i < $# - 1; i++)); do
        [[ ${lines[i]} != BREAKING[\ -]CHANGE:* ]] || footer=true
        [ "$i" -lt "$start" ] || [[ ! ${lines[i],,} =~ ^refs[[:blank:]]*: ]] || refs=true
    done
    if $bang && ! $footer; then
        finding breaking "Commit $1: the header has \`!\`, but no \`BREAKING CHANGE:\` footer."
    elif $footer && ! $bang; then
        finding breaking "Commit $1: a \`BREAKING CHANGE:\` footer, but no \`!\` in the header."
    fi
    if $bang || $footer; then breaking+="${breaking:+, }$1"; fi
    if [[ ${lines[0]%%[:(!]*} == revert ]] && ! $refs; then
        finding revert "Commit $1: no \`Refs:\` footer names the reverted commit."
    fi
}

report_start atomic-commits
skill=$(file_url skills/atomic-commits/SKILL.md)
messages=$skill#3-commit-messages-conventional-commits-100
# The skill fixes these, and no input changes them: the types of a header, at $messages, and
# the changed lines past which a commit or a pull request takes a finding, and the most pull
# requests of a stack, at $skill#hard-rules.
types='feat fix refactor perf test docs style build ci chore revert'
max_commit_lines=300 max_pr_lines=1000 max_stack_prs=5
# The pull request's base, and its stack's, which is its own outside a stack.
pull=$(gh api "repos/$GH_REPO/pulls/$PR" --jq '[.base.ref, .commits // 0, .stack.size // 0,
    .stack.base.ref // .base.ref, .base.repo.default_branch, .head.ref // "-", .title] |
    map(tostring) | join(" ")')
read -r base total linked trunk default head title <<<"$pull"
header_form="^(${types// /|})(\([a-z0-9._/-]+\))?!?: [^ ]"
# How to reword a commit, as section 4 of the skill says.
reword=$(
    cat <<'FIX'
Reword the commit, then push it with `git push --force-with-lease`. The last one:
`git commit --amend -m "<header>" -m "<body>"`. An earlier one: write its whole message to
`/tmp/msg.txt`, then run this, with its sha7 for `<sha7>`:

```sh
GIT_SEQUENCE_EDITOR="perl -pi -e 's/^pick <sha7>/reword <sha7>/'" GIT_EDITOR="cp /tmp/msg.txt" \
    git rebase -i --update-refs <base>
```
FIX
)
reword=${reword//<base>/"$base"}

rule header 'The header is not Conventional Commits' "$messages" "Write the header as \
\`type(scope)!: description\`, its type one of \`$types\` and its scope lowercase. $reword"
rule header-length 'The header is over 72 characters' "$messages" \
    "Shorten the header to 72 characters at most. $reword"
rule description 'The description starts uppercase or ends with a period' "$messages" \
    "Write the description as an imperative, lowercase, with no period at its end. $reword"
rule body-blank 'Line 2 of the message is not blank' "$messages" \
    "Leave line 2 blank, between the header and the body. $reword"
rule body-width 'A line of the body is over 72 characters' "$messages" "Wrap the body at 72 \
characters. A trailer, such as \`Co-Authored-By:\`, and a line that holds a URL may be longer. \
$reword"
rule breaking 'A breaking change lacks its ! or its footer' "$messages" "Mark a breaking change \
both ways: a \`!\` before the header's colon, and a footer \`BREAKING CHANGE: <what changed and \
what callers must do>\`. Where nothing breaks, drop both. $reword"
rule revert 'A revert has no Refs footer' "$messages" \
    "End the message with a footer \`Refs: <sha>\`, the reverted commit's. $reword"
rule fixup 'A fixup or WIP commit' "$skill#2-shape-each-commit" "Fold it into the commit it \
belongs to. A \`fixup!\`, \`squash!\` or \`amend!\` commit squashes in with \
\`GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --update-refs $base\`. Reword a WIP commit \
into a \`fixup!\` of that commit first. $reword"
rule merge 'A merge commit' "$skill#6-stack-mechanics-git--238" "Rebase the branch onto \
\`$base\` instead of merging it in, which drops the merge commits: \`git fetch origin && git \
rebase --update-refs origin/$base\`. Then push it with \`git push --force-with-lease\`."
rule commit-count 'More commits than GitHub lists' "$skill#5-choose-pr-boundaries" \
    "Split the pull request into a stack of smaller ones, as sections 5 and 6 of the skill say."
rule commit-size "A commit is over $max_commit_lines changed lines" "$skill#hard-rules" "Look for \
a second logical change in it, and split it there. Where it holds one alone, keep it whole, and \
accept the finding by a footer of the description: \`Accepts: atomic-commits commit-size: REASON\`. \
A purely mechanical commit, such as a rename, a move, formatting or regenerated code, counts none \
where its body says so: \`mechanical\`. $reword"
rule pr-size "The pull request is over $max_pr_lines changed lines" "$skill#hard-rules" "Look for a \
seam between two purposes, as section 5 of the skill names them, and cut it there into a stack, as \
section 6 says. Where it holds one purpose alone, keep it whole, and accept the finding by a footer \
of the description: \`Accepts: atomic-commits pr-size: REASON\`."
integration=$(file_url skills/atomic-commits/integration-branch.md)
rule pr-stack-size "The stack holds over $max_stack_prs pull requests" "$skill#hard-rules" "A stack \
this long holds several purposes, or cuts one too thin. Join the pull requests that share a \
purpose, or split the issue into sub-issues by purpose, each landing on one integration branch. \
A chain of sub-issues there holds as many: open the next once one below it lands, as \
[integration-branch.md]($integration) says."
stack=$skill#6-stack-mechanics-git--238
rule pr-stack-base 'A pull request on a stack yet to land' "$stack" "Open one stack at a time on \
the default branch. Wait until the one below lands, then rebase this one onto the branch it landed \
on, and retarget it: \`gh pr edit $PR --base <branch>\`. An umbrella's sub-issues wait for none: \
each lands on the umbrella's integration branch, as [integration-branch.md]($integration) says."
rule pr-title 'The PR title is not a Conventional Commits header' "$stack" "Retitle it as a \
commit header, as the commit that lands the pull request carries its title: \
\`gh pr edit $PR --title '<type>(<scope>): <description>'\`."
rule pr-breaking 'A breaking commit, but no ! in the PR title' "$stack" "Put a \`!\` before the \
title's colon, and end the description with a \`BREAKING CHANGE:\` footer: \
\`gh pr edit $PR --title '<type>(<scope>)!: <description>'\`."

header "The PR title \`$title\`" "$title" pr-title

# Each commit, as its SHA, its counts of parents and lines and its first parent's SHA, then the
# lines of its message.
commits=$(gh api --paginate "repos/$GH_REPO/pulls/$PR/commits?per_page=100" --jq '.[] | {sha,
    parents: (.parents | length), first: (.parents[0].sha // "-"),
    second: (.parents[1].sha // "-"),
    lines: (.commit.message | sub("\\s+$"; "") | split("\n"))} |
    "\(.sha) \(.parents) \(.lines | length) \(.first) \(.second)", .lines[]')
[ -n "$commits" ] || cannot_check 'GitHub lists none of its commits.'
# A merge commit that landed a pull request into this one's head branch, as an integration
# branch's pull request holds, takes no finding. Nor do the commits that it brought in: its own run
# checked them, and they count toward no size. gh stack merge lands a whole stack under one merge,
# and commits/SHA/pulls lists its bottom pull request alone, so compare lists what the merge
# brought in, from its first parent.
declare -A landed=()
others=()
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
# An integration branch catches up with its base by a merge, as a rebase would rewrite the landed
# merges, which GitHub signed. So beside a landed merge, a merge of a commit that the base holds
# takes no finding either.
if [ "${#landed[@]}" -gt 0 ]; then
    for other in "${others[@]}"; do
        read -r sha second <<<"$other"
        [ "$second" != - ] || continue
        ahead=$(gh api "repos/$GH_REPO/compare/$base...$second" --jq .ahead_by)
        [ "$ahead" != 0 ] || landed[$sha]=1
    done
fi
# A commit to fold in or rebase away gets that finding alone.
temporary='^((fixup|squash|amend)!|wip([^[:alnum:]]|$))'
listed=0 breaking='' pr_lines=0
while read -r sha parents count _; do
    lines=()
    for ((i = 0; i < count; i++)); do IFS= read -r line && lines+=("$line"); done
    commit="\`${sha:0:7} ${lines[0]-}\`"
    listed=$((listed + 1))
    if [ -n "${landed[$sha]-}" ]; then
        # It takes no finding, but a breaking mark of its own asks a ! of the title.
        if [[ ${lines[0]%%: *} == *! ]] || printf '%s\n' "${lines[@]:1}" |
            grep -Eq '^BREAKING[ -]CHANGE:'; then
            breaking+="${breaking:+, }$commit"
        fi
        continue
    fi
    if [ "$parents" -gt 1 ]; then
        finding merge "Commit $commit is a merge commit, of $parents parents."
        continue
    elif [[ ${lines[0],,} =~ $temporary ]]; then
        finding fixup "Commit $commit is temporary: its header starts \`${lines[0]%% *}\`."
    else
        header "Commit $commit" "${lines[0]-}"
        message "$commit" "${lines[@]}"
    fi
    # A commit that says mechanical counts none, in its own size and in the pull request's.
    size=0 body=${lines[*]:1}
    [[ ${body,,} == *mechanical* ]] ||
        size=$(changed "repos/$GH_REPO/commits/$sha?per_page=100" '.files[]')
    pr_lines=$((pr_lines + size))
    [[ ${lines[0],,} =~ $temporary ]] || [ "$size" -le "$max_commit_lines" ] || finding commit-size \
        "Commit $commit changes $size lines, and its body does not say \`mechanical\`."
done <<<"$commits"
# GitHub lists 250 commits of a pull request at most.
[ "$total" -le "$listed" ] || finding commit-count "#$PR has $total commits, and GitHub lists the \
first $listed alone: the check skipped the other $((total - listed))."
if [ -n "$breaking" ] && [[ ${title%%: *} != *! ]]; then
    finding pr-breaking "The PR title \`$title\` has no \`!\`, but it holds breaking commits: \
$breaking."
fi
[ "$pr_lines" -le "$max_pr_lines" ] ||
    finding pr-size "#$PR changes $pr_lines lines in its commits, against \`$base\`."
# One stack is open at a time on the default branch. A stack rests on the default branch, on a
# long-lived branch, which heads no pull request, or on an integration branch, whose own pull
# request is into the default branch. Or it rests on a chain of sub-issues' pull requests yet to
# land on such a branch, each on the head branch of the one below it. The walk down the chain
# counts each one's stack, and stops at 50 steps, should two pull requests rest on each other.
open=$((linked > 0 ? linked : 1)) on=$trunk steps=0 based=false
while [ "$on" != "$default" ] && [ "$steps" -lt 50 ]; do
    steps=$((steps + 1))
    below=$(gh api -X GET "repos/$GH_REPO/pulls" -f state=open -f "head=${GH_REPO%%/*}:$on" \
        --jq '.[0] | select(.) | .number')
    [ -n "$below" ] || break
    read -r under size rests <<<"$(gh api "repos/$GH_REPO/pulls/$below" --jq '[.base.ref,
        .stack.size // 0, .stack.base.ref // .base.ref] | map(tostring) | join(" ")')"
    [ "$under" != "$default" ] || break
    if [ "$rests" = "$default" ]; then
        how=rests
        [ "$on" = "$trunk" ] || how='rests, by a chain,'
        finding pr-stack-base "#$PR $how on \`$on\`, the head branch of #$below, whose stack is \
yet to land on \`$default\`."
        based=true
        break
    fi
    open=$((open + (size > 0 ? size : 1))) on=$rests
done
# The stack holds as many pull requests as GitHub links in it, and the chain below it as many more.
# A chain of bases that nothing links counts on such a branch alone.
if $based || [ "$open" -le "$max_stack_prs" ]; then
    :
elif [ "$open" = "$linked" ]; then
    finding pr-stack-size "#$PR stands in a stack of $linked pull requests."
else
    finding pr-stack-size "#$PR stands in a chain of $open pull requests yet to land on \`$on\`."
fi
report_finish
