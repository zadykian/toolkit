---
name: banned-terms
description: >-
  Keep vague names, fillers and history words, such as helper, utils, simply and no longer, out
  of new code and prose. Use when naming a file, type, function or variable, and when writing a
  comment, a doc, a commit message, or a pull request's title and body.
paths:
  - "**/*.md"
  - "**/*.go"
  - "**/*.py"
  - "**/*.sh"
  - "**/*.js"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.tsx"
  - "**/*.java"
  - "**/*.kt"
  - "**/*.cs"
  - "**/*.rs"
  - "**/*.c"
  - "**/*.h"
  - "**/*.cpp"
  - "**/*.rb"
  - "**/*.swift"
  - "**/*.php"
  - "**/*.yml"
  - "**/*.yaml"
  - "**/*.toml"
  - "**/Makefile"
  - "**/Dockerfile"
---

# Banned terms

A name says what its code does, and a sentence says something. The terms below do neither. Keep
them out of the names of files, types, functions and variables, and out of comments, docs, commit
messages and pull requests. Keep the history words, such as `no longer`, out of files alone,
decision records and changelogs aside. A file says what holds now, as the `writing` skill sets,
while commit messages, pull requests, decision records and changelogs tell history.

## The repository's rules

The list below holds in every repository, and so do its well-known names. A repository adds no
term or name of its own, and allows no term of the list.

A name that you cannot rename and the list does not know, such as a package's, warns on its pull
request. Its author accepts the finding with an `Accepts` footer of the description, as section 3
of the pull-requests skill says. The rule is the first term of the term's group in
[terms.json](terms.json), as `util`, and the report gives it in the rule's section. So
`Accepts: banned-terms util packages.txt: Debian's xz-utils package` accepts a `utils` in
`packages.txt`. The check reads no `Accepts` line of the description as text.

## The terms

The terms are in [terms.json](terms.json), beside this file: an array of groups, each of its
`terms` and a `hint` on what to write instead. A group's `only`, set to `files`, keeps it to the
files, and its `skip` lists the globs of the files it skips. Read the file before you name
something or write prose. [The action](#the-action) reads the same file.

The history words skip decision records and changelogs under the usual names that the group's
`skip` lists, such as `docs/adr/`, `docs/decisions/`, `CHANGELOG.md` and `NEWS.md`. A record or a
changelog of another name warns, and its author accepts the finding with an `Accepts` footer, as
[the repository's rules](#the-repositorys-rules) say.

The history words match in code too: in a name, such as `previouslyFocused`, and in a message,
such as "the link is no longer valid". Name the state that holds now, as the table under
[What to write instead](#what-to-write-instead) shows.

## How a term matches

A term matches a whole word, in any case. A text splits into words at each character other than an
ASCII letter or digit, and again at each hump of camelCase and PascalCase. So `HTTPHelper` gives
`http` and `helper`, and `使用helper函数` gives `helper`. A `\n`, `\r` or `\t` reads as a space
too, so `\thelper` gives `helper` and `thelper`.

A term of several words, a phrase, matches its words in a row, so `noLonger` matches `no longer`.

- A phrase keeps within a run of text, which each `.`, `,`, `;`, `:`, `!`, `?` and `|` ends. So
  "Answer no. Longer runs fail." and a table's `| no | longer |` match none.
- An escape between its words reads as a space alone, so `no\tlonger` matches `no longer`.
- A line's end splits no phrase, as wrapped prose breaks lines anywhere. The finding names the
  first line and quotes both. In a file, it needs both lines added, one after the other.

A path from the root names the system's files, not yours, so no term matches in it. It starts at
a `/` with no letter, digit, `.`, `_`, `-`, `~`, `/` or `}` before it, nor a quote that closes a
word. So `${ws}/misc` and `"$ws/root"/misc` read as `$ws/root/misc` does.

A well-known name that holds a term matches none either. A group's `except` in terms.json lists
them as regexes, and the action drops their matches before it reads the words:

- Go's `t.Helper()`, and that of `b`, `f`, `tb` and `s.T()`.
- Git's credential helper: `credential.helper`, a URL's `credential.https://example.com.helper`,
  the words "credential helper", and a gitconfig's `helper =` line, with no value or a `!` command.
- A directory `etc/`, a path that ends in `/etc`, and a time zone of `Etc/`, as `Etc/UTC`.

So:

- `StringHelper`, `str_utils.py` and `MiscStuff` match.
- `utilize`, `helpful` and `etcd` don't, as none of their words is a term.
- `/etc/hosts` and `/usr/share/misc` don't, as each is a path from the root. `./misc` and `~/misc`
  match.
- `t.Helper()`, `cd "$ws"/etc` and `TZ=Etc/UTC` don't, as each is a well-known name.
  `x.Helper()` and `docs/etc.` match.

## What to write instead

Name the code by what it does, split a grab-bag module by purpose, and name a state by what holds
now:

| Instead of                         | Write                                   |
| ---------------------------------- | --------------------------------------- |
| `StringHelper`                     | `slugify`, or `escapeHtml`              |
| `utils.py`, of dates and paths     | `dates.py` and `paths.py`               |
| `processStuff(items)`              | `chargeOrders(orders)`                  |
| "Add tests, docs, etc."            | "Add tests and docs."                   |
| "Simply run `make lint`."          | "Run `make lint`."                      |
| "It no longer retries."            | "It fails on the first error."          |
| `previouslyFocused`                | `returnFocusTo`                         |
| "The link is no longer valid."     | "The link has expired."                 |

## Agent nouns

In any language, name a new type for what it holds or gives, not for an agent that does the work:
`Description`, `Classification` and `Scan`, not `Describer`, `Classifier` and `Scanner`, nor
`Descriptor`. Such a name says that something acts, and leaves out what comes of it. A
single-method interface named for its method stays, as Go's `io.Writer` and `fmt.Stringer` do,
and so does an existing name, as [Scope](#scope) says. The action
holds no word of this rule, as a list of words would match those interfaces too.

## Scope

New text alone: the names, lines and messages you write. Leave an existing name unchanged unless
the user asks for a rename, which then takes a commit of its own. The action reads only what a
pull request adds. So a line you change may keep an old name, as an import of `utils` does,
though the action warns on it.

## The action

The toolkit's [`banned-terms` action][action] warns on these terms in what a pull request adds. It
reads the lines, the paths of the files added or renamed, the title and body, and the commit
messages. A group whose `only` is `files` reads the files alone. It never blocks the merge.

[action]: https://github.com/zadykian/toolkit/tree/main/actions/banned-terms
