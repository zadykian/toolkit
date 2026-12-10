# shellcheck shell=bash
# The cases of tools/sizecheck, on files in $FAKE. It runs from a directory that holds it, as it
# must: the root, or $FAKE with a link to it.

# lines writes the file $1 of $2 lines, and the directories it needs.
lines() {
    mkdir -p "$(dirname -- "$1")"
    seq "$2" >"$1"
}

# spares checks that the last step's output names no file $1.
spares() {
    ! grep -qF "$1:" "$FAKE/out" || fail "it capped $1: $(cat "$FAKE/out")"
}

setup caps-a-file-at-300-lines
lines "$FAKE/docs/README.md" 300
lines "$FAKE/long/README.md" 301
cd "$ROOT" || return
step tools/sizecheck "$FAKE/docs/README.md" "$FAKE/long/README.md"
exits 1
prints "long/README.md: 301 lines, over the cap of 300"
spares "$FAKE/docs/README.md"

setup caps-an-agent-context-file-at-200-lines
lines "$FAKE/CLAUDE.md" 201
lines "$FAKE/a/AGENTS.md" 201
lines "$FAKE/b/.claude/rules/go.md" 201
lines "$FAKE/c/CLAUDE.md" 200
lines "$FAKE/notes.md" 201
cd "$ROOT" || return
step tools/sizecheck "$FAKE/CLAUDE.md" "$FAKE/a/AGENTS.md" "$FAKE/b/.claude/rules/go.md" \
    "$FAKE/c/CLAUDE.md" "$FAKE/notes.md"
exits 1
prints "$FAKE/CLAUDE.md: 201 lines, over the cap of 200"
prints "$FAKE/a/AGENTS.md: 201 lines, over the cap of 200"
prints "$FAKE/b/.claude/rules/go.md: 201 lines, over the cap of 200"
spares "$FAKE/c/CLAUDE.md"
spares "$FAKE/notes.md"

# make lint checks the paths that git lists, relative to the root. The case calls the root's script,
# so that tools/run finds the tools that the root has downloaded.
setup caps-the-agent-context-files-of-the-root
mkdir tools
ln -s "$ROOT/tools/sizecheck" tools/sizecheck
lines CLAUDE.md 201
lines AGENTS.md 201
lines .claude/rules/go.md 201
lines notes.md 201
step "$ROOT/tools/sizecheck" CLAUDE.md AGENTS.md .claude/rules/go.md notes.md
exits 1
prints "CLAUDE.md: 201 lines, over the cap of 200"
prints "AGENTS.md: 201 lines, over the cap of 200"
prints ".claude/rules/go.md: 201 lines, over the cap of 200"
spares notes.md
