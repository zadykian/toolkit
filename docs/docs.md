# docs

The `docs` bundle keeps a repository's docs, comments and help to what the code cannot say.
[`writing`][writing] holds the policy, and [`trim`][trim] brings files to it. Install the bundle
`docs@zadykian` as the [README](../README.md#install) shows.

To copy the skills into a repository one by one, copy `writing` with `trim`, as `trim` reads it:

```sh
gh skill install zadykian/toolkit writing --agent claude-code --scope project
gh skill install zadykian/toolkit trim --agent claude-code --scope project
```

## writing

The writing policy. A text says what the code cannot: a purpose, the steps a person takes, the
limits that surprise, and the reasons. It covers docs, code comments, agent context files such as
CLAUDE.md, and the help, errors and prompts a program shows. Claude loads it as it works on a file
of a kind its `paths` lists, or you load it by `/docs:writing`.

Put the repository's facts for the policy in `.claude/rules/writing.md`, with `paths` of its own,
so that it loads with the files it covers. It names:

- where its pages and its decision records live;
- the names that its confidentiality checks keep out, by a list kept outside the repository;
- the gates that check prose, the files each reads, and the checks of its help and error text.

## trim

Trims docs, comments, agent context files and the text in code to the policy, and rewrites each
sentence Vale flags. It changes text, never behaviour, but changes a test that asserts a text it
changes. Claude uses it on files that fail Vale or the policy's caps, or you run
`/docs:trim FILE...`.

The repository's CLAUDE.md or `.claude/rules/` names:

- the texts that something besides Markdown reads, such as a heading a script links to, or
  commands a test runs;
- the checks to run on the files changed, and which of them take a list of files.

[writing]: ../skills/writing/SKILL.md
[trim]: ../skills/trim/SKILL.md
