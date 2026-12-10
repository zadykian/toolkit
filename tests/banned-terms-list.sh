# shellcheck shell=bash
# The cases of banned-terms/check.sh that run on a terms.json of their own: how it reads the list,
# and how it warns where the list is missing or malformed.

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

# listed leaves a tree of the action in $FAKE whose skill's terms.json holds the text $1, or which
# has no terms.json where $1 is omitted. Pass "$tree" to check, which then runs on that tree.
listed() {
    mkdir -p "$FAKE/actions/banned-terms" "$FAKE/skills/banned-terms"
    ln -s "$ROOT/actions/lib" "$FAKE/actions/lib"
    [ $# = 0 ] || printf '%s\n' "$1" >"$FAKE/skills/banned-terms/terms.json"
    tree=GITHUB_ACTION_PATH=$FAKE/actions/banned-terms
}

# An escape reads both ways: as a space, and as the letters of a word, as in a Windows path.
start reads-a-word-after-an-escape-both-ways
listed '[{"terms": ["things", "thing"], "hint": "Say it"}]'
titled 'feat: C:\things and \thing'
check banned-terms "$tree"
warns "::The title says \`things\`"
warns "::The title says \`thing\`"
warnings 2

# A term is lowercased, and a term of several words is a phrase, which matches its words in a row.
# A phrase's key joins its words by -. A hint's line ends become spaces.
start matches-a-phrase-of-the-list
listed '[{"terms": ["Bar-baz", "foo"], "hint": "Say it"}, {"terms": ["QUX"], "hint": "Drop\nit"}]'
titled 'feat: foo, barBaz and qux quux'
check banned-terms "$tree"
warns "::warning title=banned-terms%3A bar baz%2C foo::The title says \`foo\`"
warns "::warning title=banned-terms%3A bar baz%2C foo::The title says \`bar baz\`"
warns "::warning title=banned-terms%3A qux::The title says \`qux\`"
warnings 3
summarizes "Its key: \`bar-baz\`"
summarizes $'How to fix it:\n\nSay it'
summarizes $'How to fix it:\n\nDrop it'

# Each of . , ; : ! ? and | ends a run of the text, which a phrase keeps within.
start matches-no-phrase-out-of-its-row
listed '[{"terms": ["bar baz"], "hint": "Say it"}]'
titled 'feat: baz bar or baz, bar. Baz, bar, baz; bar; baz: bar: baz! bar! baz? bar? baz | bar|baz'
check banned-terms "$tree"
warnings 0

# The description and a commit message wrap their lines too, so a phrase matches across a line's
# end in each, at its first line.
start matches-a-phrase-across-a-line-end-of-a-message
listed '[{"terms": ["bar baz"], "hint": "Say it"}]'
answer repos/o/r/pulls/1 "$(pull '{"body": "It is a bar\r\nbaz.\r\nA bar.\r\nBaz."}')"
answer repos/o/r/pulls/1/commits \
    "$(jq -nc '[{sha: ("1" * 40), commit: {message: "feat: add a bar\nbaz\n\nA bar\nbaz."}}]')"
check banned-terms "$tree"
warns "::Line 1 of the description and the next say \`bar baz\`: \`It is a bar baz.\`"
warns "::The subject of commit \`1111111\` and the next say \`bar baz\`: \`feat: add a bar baz\`"
warns "::Line 4 of commit \`1111111 feat: add a bar\` and the next say \`bar baz\`: \`A bar baz.\`"
warnings 3

# A group's except drops each match of its regexes, as they are written, before the check reads
# the words.
start drops-the-matches-of-a-groups-except
listed '[{"terms": ["foo"], "hint": "Say it", "except": ["\\.Foo\\(\\)", "foo-bar"]}]'
titled 'feat: t.Foo() and foo-bar, then FOO'
check banned-terms "$tree"
warns "::The title says \`foo\`"
warnings 1

start warns-without-the-list
listed
check banned-terms "$tree"
warns '::warning::banned-terms could not check #1: skills/banned-terms/terms.json, which lists'
warnings 1

start warns-where-the-list-is-no-json
listed '[{"terms": ["foo"], "hint": "Say it"}'
check banned-terms "$tree"
warns '::warning::banned-terms could not check #1: skills/banned-terms/terms.json is not valid JSON'
warnings 1

# Each of these is no array of groups: no value, two, no array, a group of no object, terms of no
# array, no term, a term with no letter or digit, no hint, a blank one, an except of no array, an
# empty regex, one that does not compile, an only of no files, a skip of no array, and a blank
# glob.
for json in '' '[] []' '{}' '["foo"]' '[{"terms": "foo", "hint": "Say it"}]' \
    '[{"terms": [], "hint": "Say it"}]' '[{"terms": ["--"], "hint": "Say it"}]' \
    '[{"terms": ["foo"]}]' '[{"terms": ["foo"], "hint": " "}]' \
    '[{"terms": ["foo"], "hint": "Say it", "except": "x"}]' \
    '[{"terms": ["foo"], "hint": "Say it", "except": [""]}]' \
    '[{"terms": ["foo"], "hint": "Say it", "except": ["("]}]' \
    '[{"terms": ["foo"], "hint": "Say it", "only": "title"}]' \
    '[{"terms": ["foo"], "hint": "Say it", "skip": "x"}]' \
    '[{"terms": ["foo"], "hint": "Say it", "skip": [" "]}]'; do
    start "warns-where-the-list-is-malformed: $json"
    listed "$json"
    check banned-terms "$tree"
    warns '::warning::banned-terms could not check #1: skills/banned-terms/terms.json holds no'
    warnings 1
done

start warns-where-the-list-is-empty
listed '[]'
check banned-terms "$tree"
warns '::warning::banned-terms could not check #1: skills/banned-terms/terms.json lists no term.'
warnings 1
