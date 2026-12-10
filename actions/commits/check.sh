#!/bin/bash
# Warns where the commits of pull request $PR of $GH_REPO break the rules of the commits skill:
# the form of their messages, a temporary commit and a commit's size. EXCLUDE
# holds the input that action.yml describes. actions/lib/commits.sh lists the commits.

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
# shellcheck source=actions/lib/commits.sh
. "$GITHUB_ACTION_PATH/../lib/commits.sh"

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
    if [[ ${lines[0]%%[:(!]*} == revert ]] && ! $refs; then
        finding revert "Commit $1: no \`Refs:\` footer names the reverted commit."
    fi
}

report_start commits
skill=$(file_url skills/commits/SKILL.md)
messages=$skill#2-commit-messages-conventional-commits-100
# How to reword a commit, as section 3 of the skill says.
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
pull_read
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
rule fixup 'A fixup or WIP commit' "$skill#1-shape-each-commit" "Fold it into the commit it \
belongs to. A \`fixup!\`, \`squash!\` or \`amend!\` commit squashes in with \
\`GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --update-refs $base\`. Reword a WIP commit \
into a \`fixup!\` of that commit first. $reword"
rule commit-size "A commit is over $max_commit_lines changed lines" "$skill#hard-rules" "Look for \
a second logical change in it, and split it there. Where it holds one alone, keep it whole, and \
accept the finding by a footer of the description: \`Accepts: commits commit-size: REASON\`. \
A purely mechanical commit, such as a rename, a move, formatting or regenerated code, counts none \
where its body says so: \`mechanical\`. $reword"

commits_list
while read -r sha parents count _; do
    lines=()
    for ((i = 0; i < count; i++)); do IFS= read -r line && lines+=("$line"); done
    commit="\`${sha:0:7} ${lines[0]-}\`"
    [ -z "${landed[$sha]-}" ] || continue
    # The pull-requests check reports a merge commit.
    if [ "$parents" -gt 1 ]; then
        continue
    elif [[ ${lines[0],,} =~ $temporary ]]; then
        finding fixup "Commit $commit is temporary: its header starts \`${lines[0]%% *}\`."
    else
        header "Commit $commit" "${lines[0]-}"
        message "$commit" "${lines[@]}"
        size=$(commit_size "$sha" "${lines[*]:1}")
        [ "$size" -le "$max_commit_lines" ] || finding commit-size \
            "Commit $commit changes $size lines, and its body does not say \`mechanical\`."
    fi
done <<<"$commits"
report_finish
