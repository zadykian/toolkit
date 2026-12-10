# shellcheck shell=bash
# The cases of banned-terms/check.sh. Their fixtures hold the terms of
# skills/banned-terms/terms.json.

# The check links to main, as check runs it from this checkout.
main=https://github.com/zadykian/toolkit/blob/main
skill=$main/skills/banned-terms/SKILL.md

# start starts the case $1, of a pull request with no commit and no file.
start() {
    setup "$1"
    answer repos/o/r/pulls/1/commits '[]'
    answer repos/o/r/pulls/1/files '[]'
}

# titled answers the pull request with the title $1.
titled() {
    answer repos/o/r/pulls/1 "$(pull "$(jq -n --arg title "$1" '{title: $title}')")"
}

# commits answers the commits of the pull request, a message an argument and a page each. Their
# hashes repeat their number: 1111111, then 2222222.
commits() {
    local pages
    mapfile -t pages < <(jq -nc '$ARGS.positional | to_entries[]
        | [{sha: ("\(.key + 1)" * 40), commit: {message: .value}}]' --args "$@")
    answer repos/o/r/pulls/1/commits "${pages[@]}"
}

# files answers the files of the pull request, the JSON of one an argument and a page each.
files() {
    local file pages=()
    for file in "$@"; do pages+=("[$file]"); done
    answer repos/o/r/pulls/1/files "${pages[@]}"
}

# changed prints the JSON of a file of the path $1 and the patch $2, of the status $3, modified
# where omitted.
changed() {
    jq -nc --arg path "$1" --arg patch "$2" --arg status "${3:-modified}" \
        '{filename: $path, status: $status, changes: 1, patch: $patch}'
}

# matches checks that the title $1 gives a finding of each term after it, and no other.
matches() {
    local term
    start "matches-$1"
    titled "$1"
    check banned-terms
    for term in "${@:2}"; do warns "::The title says \`$term\`: \`$1\`"; done
    warnings $(($# - 1))
}

matches StringHelper helper
matches str_utils.py utils
matches MiscStuff misc stuff
matches HTTPHelper helper
matches 'getHTTPResponse, XMLHttpHelpers and HTTP2Util' helpers util
matches 'Etc. and SIMPLY' etc simply
matches 'utilize, helpful and etcd'
matches 'utils2, Thingy and miscount'
# A path from the root is the system's, as the files that /etc holds.
matches 'cp /etc/hosts "/usr/share/misc" PATH=/opt/misc:/etc/utils'
matches 'Read /etc/hosts, etc.' etc
matches 'run \thelper = and \nmisc' helper misc
matches '\rmisc' misc
matches "\${ws}/misc" misc
matches "\"\$ws/root\"/misc" misc
matches "'\$ws'/misc" misc
start matches-a-command-substitution-then-a-path
titled "run \`pwd\`/misc"
check banned-terms
warns "::The title says \`misc\`"
warnings 1
matches "cp '/etc/misc' \`/usr/misc\`"
matches 'cp ./stuff/x ~/misc https://example.test/utils' stuff misc utils
# The list's well-known names hold a term, and give no finding.
matches 't.Helper() and s.T().Helper(), for credential.https://x.test.helper'
matches $'git config --get-regexp \'^credential\\..*helper$\', the credential helpers'
matches '\thelper = \n\thelper = !gh auth git-credential, and helper ='
matches "cp \$ws/root/etc/hosts \"\$ws\"/etc in etc/netplan, TZ=Etc/UTC"
matches 'x.Helper()' helper
matches 'helper = x' helper
matches credentials_helper helper
matches 'Add docs/etc.' etc

# A description accepts a finding with a footer, which quotes the term it accepts, and so makes no
# finding of its own.
start accepts-a-finding-of-a-file
answer repos/o/r/pulls/1 "$(pull "$(jq -n --arg body $'# T\n\nAccepts: banned-terms helper src/git.sh: git\'s credential.helper key' \
    '{title: "feat: add it", body: $body}')")"
files "$(changed src/git.sh $'@@ -0,0 +1 @@\n+\thelper = x' added)"
check banned-terms
warnings 0
summarizes "Reason: git's credential.helper key"

start skips-a-path-from-the-root-in-a-line
files "$(changed mac.yml $'@@ -1 +1 @@\n+  ~/Library/LaunchAgents/a.plist /etc/ws-tunnel \\')"
check banned-terms
warnings 0

start reports-a-group-as-its-rule
titled 'feat: add a string helper and its helper test'
check banned-terms
warns "::warning title=banned-terms%3A helper%2C helpers::The title says \`helper\`"
warnings 1
summarizes "#### helper, helpers

The rule: $skill
Its key: \`helper\`

- The title says \`helper\`: \`feat: add a string helper and its helper test\`

How to fix it:

Names no responsibility: name what it does"

# The groups of the skill's terms.json, which jq reads apart from check.sh: TERMS, a tab and HINT
# a line. The first term of each warns on a file's line, which every group reads, with its
# group's rule.
groups=$(jq -r '.[] | [(.terms | join(", ")), .hint] | join("\t")' \
    "$ROOT/skills/banned-terms/terms.json") || true
start warns-on-each-group-of-the-skills-terms
[ -n "$groups" ] || fail "skills/banned-terms/terms.json lists no group"
text=$(cut -f1 <<<"$groups" | sed 's/,.*//' | paste -sd ' ' -)
files "$(changed a.md "@@ -0,0 +1 @@
+$text" added)"
check banned-terms
while IFS=$'\t' read -r terms hint; do
    summarizes "#### $terms

The rule: $skill
Its key: \`${terms%%,*}\`

- \`a.md:1\`: The added line says \`${terms%%,*}\`: \`$text\`

How to fix it:

$hint"
done <<<"$groups"

# The history words keep to files, and skip decision records and changelogs.
start keeps-the-history-words-to-files
titled 'fix: it no longer hangs'
commits $'fix: stop the hang\n\nIt previously hung.'
files "$(changed README.md $'@@ -1 +1 @@\n+It no longer hangs, as the cache was formerly cold.')" \
    "$(changed docs/adr/0002-cache.md $'@@ -0,0 +1 @@\n+We previously kept no cache.' added)" \
    "$(changed CHANGELOG.md $'@@ -1 +1 @@\n+- The cache no longer drops keys.')"
check banned-terms
warns "file=README.md,line=1::The added line says \`no longer\`"
warns "file=README.md,line=1::The added line says \`formerly\`"
warnings 2

# The usual names of a decision record or a changelog, in either case where one is common. A code
# file named alike still warns.
start skips-the-history-words-in-records-and-changelogs
pages=()
for path in docs/decisions/0001-cache.md docs/architecture/decisions/0001-cache.md \
    doc/ADR/0001-cache.md docs/adrs/0001-cache.md CHANGES.md HISTORY.md NEWS.md changelog.md \
    Changelog.md debian/changelog docs/changelog.rst .changeset/cool-cats.md \
    changelog.d/1.fixed.md CHANGELOG/v1.29.md src/changes.go src/news.go; do
    pages+=("$(changed "$path" $'@@ -1 +1 @@\n+- The cache no longer drops keys.')")
done
files "${pages[@]}"
check banned-terms
warns "file=src/changes.go,line=1::The added line says \`no longer\`"
warns "file=src/news.go,line=1::The added line says \`no longer\`"
warnings 2

# A phrase that a line's end splits matches at its first line, where the next line adds the rest.
start matches-a-phrase-across-a-line-end
files "$(changed a.md '@@ -1,2 +1,6 @@
+It no
+longer hangs, and it no
-old
+longer waits. It is no.
+Longer runs fail.
 Answer no
+longer.')"
check banned-terms
at="The added line and the next say \`no longer\`"
warns "file=a.md,line=1::$at: \`It no longer hangs, and it no\`"
warns "file=a.md,line=2::$at: \`longer hangs, and it no longer waits. It is no.\`"
warnings 2

# An escape reads as a plain space between a phrase's words.
start matches-a-phrase-across-an-escape
files "$(changed a.go '@@ -0,0 +1,3 @@
+msg := "It is no\tlonger here"
+msg := "\tno longer here"
+msg := "It is no\nlonger\there"' added)"
check banned-terms
warns "file=a.go,line=1::The added line says \`no longer\`"
warns "file=a.go,line=2::The added line says \`no longer\`"
warns "file=a.go,line=3::The added line says \`no longer\`"
warnings 3

start quotes-a-backtick
titled $'fix: drop  the `utils`\tmodule'
check banned-terms
summarizes "- The title says \`utils\`: \`\` fix: drop the \`utils\` module \`\`"

start cuts-a-long-quote
titled "feat: add a helper $(printf '%0130d' 0)"
check banned-terms
summarizes "\`feat: add a helper $(printf '%0100d' 0)…\`"

start reads-the-description
# A description that GitHub's editor saved, its lines ending in CR LF.
body='Parse it.\r\n\r\nAdd tests, docs, etc.\r\nIt basically works.'
answer repos/o/r/pulls/1 "$(pull "{\"body\": \"$body\"}")"
check banned-terms
warns "::Line 3 of the description says \`etc\`: \`Add tests, docs, etc.\`"
warns "::Line 4 of the description says \`basically\`: \`It basically works.\`"
warnings 2

start reads-each-commit-message
commits 'feat: add a parser helper' $'feat: add a lexer\n\nIt simply splits.\n\nRefs: #12'
check banned-terms
warns "::The subject of commit \`1111111\` says \`helper\`: \`feat: add a parser helper\`"
warns "::Line 3 of commit \`2222222 feat: add a lexer\` says \`simply\`: \`It simply splits.\`"
warnings 2

start numbers-the-lines-of-each-hunk
files "$(changed src/a.go '@@ -1,3 +1,4 @@ package a
 import "os"
-import "a/misc"
+import "a/helpers"
+helper := helpers.NewHelper()
 func a() {}
\ No newline at end of file
@@ -20,2 +21,3 @@ func b() {
 	b()
+	c := thing()
 }')" "$(changed README.md $'@@ -0,0 +1 @@\n+Simply run it.' added)"
check banned-terms
warns "file=src/a.go,line=2::The added line says \`helpers\`: \`import \"a/helpers\"\`"
warns "file=src/a.go,line=3::The added line says \`helper\`: \`helper := helpers.NewHelper()\`"
warns "file=src/a.go,line=3::The added line says \`helpers\`"
warns "file=src/a.go,line=22::The added line says \`thing\`: \`c := thing()\`"
warns "file=README.md,line=1::The added line says \`simply\`"
warnings 5
summarizes "- \`src/a.go:22\`: The added line says \`thing\`: \`c := thing()\`"

start reads-the-paths-added-or-renamed
files "$(changed src/str_utils.py $'@@ -0,0 +1 @@\n+x = 1' added)" \
    '{"filename": "lib/misc/a.go", "status": "renamed", "changes": 0}' \
    "$(changed src/helpers.go $'@@ -1 +1 @@\n-a\n+b')"
check banned-terms
at='title=banned-terms%3A util%2C utils%2C utility%2C utilities,file=src/str_utils.py'
warns "::warning $at::The path of the added file says \`utils\`: \`src/str_utils.py\`"
warns "file=lib/misc/a.go::The path of the renamed file says \`misc\`"
warnings 2

start skips-the-files-excluded
files "$(changed vendor/x/utils.go $'@@ -0,0 +1 @@\n+package utils' added)" \
    "$(changed a.go $'@@ -1 +1 @@\n+// A helper.')"
check banned-terms EXCLUDE=$'**/vendor/**\n*.md'
warns "file=a.go,line=1::The added line says \`helper\`"
warnings 1

start notes-each-file-without-a-patch
files '{"filename": "logo.png", "status": "added", "changes": 0}' \
    '{"filename": "data.json", "status": "modified", "changes": 9000}' \
    '{"filename": "old.png", "status": "removed", "changes": 0}'
check banned-terms
warns '::warning title=banned-terms%3A Files with no patch,file=logo.png::GitHub gives no patch'
warns 'file=data.json::GitHub gives no patch of the file, so its lines go unread.'
warnings 2
summarizes '#### Files with no patch'
summarizes "The rule: $main/actions/banned-terms/README.md#limits"

# The check, where the runner downloads zadykian/toolkit/actions/banned-terms@v1.2.0, links to it.
start links-at-the-ref-of-uses
mkdir -p _actions/zadykian/toolkit
ln -s "$ROOT" _actions/zadykian/toolkit/v1.2.0
titled 'feat: add a string helper'
files '{"filename": "logo.png", "status": "added", "changes": 0}'
check banned-terms GITHUB_ACTION_PATH="$FAKE/_actions/zadykian/toolkit/v1.2.0/actions/banned-terms"
tag=https://github.com/zadykian/toolkit/blob/v1.2.0
summarizes "The rule: $tag/skills/banned-terms/SKILL.md
"
summarizes "The rule: $tag/actions/banned-terms/README.md#limits"

# setup answers no commits: gh api fails, as on GitHub's 404.
setup warns-where-it-cannot-read
check banned-terms
warns '::warning::banned-terms could not check #1: check.sh:'
warnings 1

start passes-a-clean-pull-request
check banned-terms
warnings 0
summarizes "No findings remain as of \`0123456\`."
writes 0
