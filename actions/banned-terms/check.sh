#!/bin/bash
# Warns on the terms of the banned-terms skill in what pull request $PR of $GH_REPO adds: the
# paths and lines of its files, its title, its description and its commit messages. It never fails
# the job.
# shellcheck disable=SC2016 # The jq programs' $ variables are jq's, in single quotes.

set -euo pipefail

# shellcheck source=actions/lib/report.sh
. "$GITHUB_ACTION_PATH/../lib/report.sh"
# shellcheck source=actions/lib/glob.sh
. "$GITHUB_ACTION_PATH/../lib/glob.sh"
report_start banned-terms
skill=$(file_url skills/banned-terms/SKILL.md)

# The skill reads the list too, and no input changes it. The runner downloads the whole
# repository at the action's ref, skills/ included. A group's key, which an Accepts line names, is
# its first term, a phrase's spaces as -.
list=skills/banned-terms/terms.json
json=$GITHUB_ACTION_PATH/../../$list
[ -f "$json" ] || cannot_check "$list, which lists the terms, is missing."
jq empty "$json" 2>/dev/null || cannot_check "$list is not valid JSON."
config=$(jq -sr 'def group: type == "object" and (.hint | type == "string" and test("\\S"))
        and (.terms | type == "array" and length > 0
            and all(.[]; type == "string" and test("[A-Za-z0-9]")))
        and (.except // [] | type == "array" and all(.[]; type == "string" and length > 0
            and (contains("\n") | not) and (. as $re | try ("" | test($re) | true) catch false)))
        and (.only // "files" | . == "files")
        and (.skip // [] | type == "array"
            and all(.[]; type == "string" and test("\\S") and (contains("\n") | not)));
    select(length == 1 and (.[0] | type == "array" and all(.[]; group))) | .[0]
    | ([.[] | .except // [] | .[] | "(?:\(.))"] | join("|")) as $except
    | map({terms: [.terms[] | ascii_downcase | [splits("[^a-z0-9]+") | select(. != "")] | join(" ")],
        hint: (.hint | gsub("\n"; " ")), only: (.only // "all"), skip: (.skip // [])}
        | .key = (.terms[0] | gsub(" "; "-")))
    | (reduce .[] as $group ({}; .[$group.terms[]] = $group.key)) as $index
    | ($index | tojson), ($except | tojson),
        (map({key, value: {only, skip}}) | from_entries | tojson),
        (.[] | [.key, (.terms | join(", ")), .hint] | join("\t"))' "$json")
[ -n "$config" ] || cannot_check "$list holds no array of groups, each of its terms and a hint."
{
    read -r index
    read -r except
    read -r scopes
    [ "$index" != '{}' ] || cannot_check "$list lists no term."
    while IFS=$'\t' read -r key title hint; do rule "$key" "$title" "$skill" "$hint"; done
} <<<"$config"
readme=$(file_url actions/banned-terms/README.md)
rule unread 'Files with no patch' "$readme#limits" "GitHub gives no patch of a binary file, nor of \
a large one, so the check reads its path alone. Check the text that it adds by hand, or skip it \
with \`exclude\`."

# find matches as the skill's section "How a term matches" says. It tests the text for each term's
# first word before it splits the text, as the test skips most lines at the cost of one regex.
# pull skips the description's `Accepts:` lines, which quote the term that they accept.
defs='($index | keys | map(split(" ")[0]) | unique | join("|")) as $any
| ($index | keys | map(select(contains(" ")) | {term: ., words: split(" ")})) as $phrases
| def tokens: [ascii_downcase | scan("[a-z0-9]+|[.,;:!?|]")];
  def spaced: gsub("(?<![A-Za-z0-9._~/}-])(?<![A-Za-z0-9._~/}-][\"'"'"'`])/[A-Za-z0-9._-]+(/[A-Za-z0-9._-]*)*"; " ")
    | gsub("(?<a>[a-z0-9])(?<b>[A-Z])"; "\(.a) \(.b)")
    | gsub("(?<a>[A-Z])(?=[A-Z][a-z])"; "\(.a) ");
  def read: (if $except == "" then . else gsub($except; " ") end) as $text
    | if $text | test("\\\\[nrt]") then
        {words: ($text | gsub("\\\\(?<c>[nrt])(?<w>[A-Za-z0-9]*)"; " \(.c)\(.w) \(.w)")
                | spaced | tokens),
            plain: ($text | gsub("\\\\[nrt]"; " ") | spaced | tokens)}
    else $text | spaced | tokens | {words: ., plain: .} end;
  def within($plain): .words as $p | ($p | length) as $n
    | any(range(($plain | length) - $n + 1); $plain[.:. + $n] == $p);
  def opens($last): .words as $p
    | any(range(1; [($p | length), ($last | length) + 1] | min); $last[-.:] == $p[:.]);
  def across($last; $first): .words as $p | ($p | length) as $n
    | any(range(1; [$n, ($last | length) + 1] | min);
        $last[-.:] == $p[:.] and $first[:$n - .] == $p[.:]);
  def code: gsub("\\s+"; " ") | sub("^ "; "") | sub(" $"; "")
    | if length > 120 then .[:119] + "…" else . end
    | ("`" * ([scan("`+") | length] + [0] | max + 1)) as $fence
    | if test("`") then "\($fence) \(.) \($fence)" else "\($fence)\(.)\($fence)" end;
  def record: map(tostring | gsub("[\t\n]"; " ")) | join("\t");
  def find($where; $file; $line; $next): . as $text | select(test($any; "i"))
    | read as {$words, $plain}
    | [($words[] | select($index[.])), ($phrases[] | select(within($plain)) | .term)] | unique
    | . as $found
    | (.[] | [$index[.], "\($where) says `\(.)`: \($text | code)", $file, $line] | record),
      ([$phrases[] | select(.term as $term | any($found[]; . == $term) | not)
            | select(opens($plain))]
        | select(. != [] and $next != null) | ($next | read | .plain) as $first
        | .[] | select(across($plain; $first)) | .term
        | [$index[.], "\($where) and the next say `\(.)`: \("\($text) \($next)" | code)",
            $file, $line]
        | record);
  def file: .filename as $path | .status as $status
    | ($path | select($status == "added" or $status == "renamed")
        | find("The path of the \($status) file"; $path; ""; null)),
    (select((.patch // "") == "" and $status != "removed"
        and ($status != "renamed" or .changes > 0))
        | ["unread", "GitHub gives no patch of the file, so its lines go unread.", $path, ""]
        | record),
    ([foreach (.patch // "" | split("\n")[]) as $row ({n: 0};
        if $row | startswith("@@") then
            {n: ($row | capture("^@@ -[0-9,]+ \\+(?<n>[0-9]+)").n | tonumber)}
        elif $row | startswith("+") then {n: (.n + 1), line: .n, text: $row[1:]}
        elif $row | startswith(" ") then {n: (.n + 1)}
        else {n} end)
        | select(.text) | {line, text}] as $added
    | range($added | length) as $i | $added[$i] as {$line, $text}
    | $text | find("The added line"; $path; $line;
        $added[$i + 1] | if . != null and .line == $line + 1 then .text else null end));
  def pull: (.title | find("The title"; ""; ""; null)),
    ((.body // "" | split("\n")) as $lines | range($lines | length) as $i | $lines[$i]
        | select(test("^Accepts:") | not)
        | find("Line \($i + 1) of the description"; ""; ""; $lines[$i + 1]));
  def commit: .sha[:7] as $sha | (.commit.message | split("\n")) as $lines
    | range($lines | length) as $i | $lines[$i]
    | find(if $i == 0 then "The subject of commit `\($sha)`"
        else "Line \($i + 1) of commit \("\($sha) \($lines[0])" | code)" end; ""; ""; $lines[$i + 1]);'

scan() {
    jq -r --argjson index "$index" --argjson except "$except" "$defs $1"
}

found=$(gh api --paginate "repos/$GH_REPO/pulls/$PR/files?per_page=100" | scan '.[] | file')$'\n'
found+=$(gh api "repos/$GH_REPO/pulls/$PR" | scan pull)$'\n'
found+=$(gh api --paginate "repos/$GH_REPO/pulls/$PR/commits?per_page=100" |
    scan '.[] | commit')$'\n'
declare -A only skip
while IFS=$'\t' read -r key scope glob; do
    only[$key]=$scope
    [ -z "$glob" ] || skip[$key]+=$glob$'\n'
done < <(jq -r 'to_entries[] | .key as $key | .value.only as $only
    | (.value.skip[] // "") | [$key, $only, .] | join("\t")' <<<"$scopes")
# A finding with no file is one of the title, the description or a commit.
while IFS=$'\t' read -r key message file line; do
    [ -n "$key" ] || continue
    [ -z "$file" ] || ! excluded "$file" || continue
    [ -n "$file" ] || [ "${only[$key]-all}" = all ] || continue
    [ -z "$file" ] || [ -z "${skip[$key]-}" ] || ! EXCLUDE=${skip[$key]} excluded "$file" || continue
    finding "$key" "$message" "$file" "$line"
done <<<"$found"
report_finish
