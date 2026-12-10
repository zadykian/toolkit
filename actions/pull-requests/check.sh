#!/bin/bash
# Warns where the commits, the size, the stack or the title of pull request $PR of $GH_REPO break
# the rules of the pull-requests skill. EXCLUDE holds the input that action.yml describes.
# actions/lib/commits.sh lists the commits, and reads the form of a header.

set -euo pipefail
# A $(...) fails as its command fails. A length counts characters, not bytes.
shopt -s inherit_errexit
export LC_ALL=C.UTF-8
# shellcheck source=actions/lib/report.sh
. "$GITHUB_ACTION_PATH/../lib/report.sh"
# shellcheck source=actions/lib/glob.sh
. "$GITHUB_ACTION_PATH/../lib/glob.sh"
# shellcheck source=actions/lib/commits.sh
. "$GITHUB_ACTION_PATH/../lib/commits.sh"

report_start pull-requests
skill=$(file_url skills/pull-requests/SKILL.md)
stack=$skill#3-stack-mechanics-git--238
# The skill fixes the caps, which actions/lib/commits.sh holds with the types of a header: the
# changed lines past which a pull request takes a finding, and the most pull requests of a stack,
# at $skill#hard-rules.
pull_read

rule merge 'A merge commit' "$stack" "Rebase the branch onto \
\`$base\` instead of merging it in, which drops the merge commits: \`git fetch origin && git \
rebase --update-refs origin/$base\`. Then push it with \`git push --force-with-lease\`."
rule commit-count 'More commits than GitHub lists' "$skill#2-choose-pr-boundaries" \
    "Split the pull request into a stack of smaller ones, as sections 2 and 3 of the skill say."
rule pr-size "The pull request is over $max_pr_lines changed lines" "$skill#hard-rules" "Look for a \
seam between two purposes, as section 2 of the skill names them, and cut it there into a stack, as \
section 3 says. Where it holds one purpose alone, keep it whole, and accept the finding by a footer \
of the description: \`Accepts: pull-requests pr-size: REASON\`."
integration=$(file_url skills/pull-requests/integration-branch.md)
rule pr-stack-size "The stack holds over $max_stack_prs pull requests" "$skill#hard-rules" "A stack \
this long holds several purposes, or cuts one too thin. Join the pull requests that share a \
purpose, or split the issue into sub-issues by purpose, each landing on one integration branch. \
A chain of sub-issues there holds as many: open the next once one below it lands, as \
[integration-branch.md]($integration) says."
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

commits_list
listed=0 breaking='' pr_lines=0
while read -r sha parents count _; do
    lines=()
    for ((i = 0; i < count; i++)); do IFS= read -r line && lines+=("$line"); done
    commit="\`${sha:0:7} ${lines[0]-}\`"
    listed=$((listed + 1))
    # A landed commit takes no finding, but a breaking mark of its own asks a ! of the title.
    if [ -n "${landed[$sha]-}" ]; then
        if breaking_mark "${lines[@]}"; then breaking+="${breaking:+, }$commit"; fi
        continue
    fi
    if [ "$parents" -gt 1 ]; then
        finding merge "Commit $commit is a merge commit, of $parents parents."
        continue
    elif [[ ! ${lines[0],,} =~ $temporary ]]; then
        if breaking_mark "${lines[@]}"; then breaking+="${breaking:+, }$commit"; fi
    fi
    # A temporary commit counts its lines, as folding it in keeps them.
    pr_lines=$((pr_lines + $(commit_size "$sha" "${lines[*]:1}")))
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
