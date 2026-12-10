# docs

The `docs` bundle keeps a repository's docs, comments and help to what the code cannot say.
[`writing`][writing] holds the policy, and [`trim`][trim] brings files to it. Install the plugin
`docs` as the [README](../README.md#install) shows, and its skills run as `/docs:writing` and
`/docs:trim`. Or copy a skill into a repository, where it runs as `/writing` or `/trim`:

```sh
gh skill install zadykian/toolkit writing --agent claude-code --scope project
gh skill install zadykian/toolkit trim --agent claude-code --scope project
```

`trim` reads `writing` for the policy, so a repository that installs `trim` installs `writing` too.

Each skill runs as the marketplace ships it, and its rules hold in every repository. The
repository's CLAUDE.md and `.claude/rules/` add facts to its steps, and change none of them.

## writing

The writing policy. A text says what the code cannot: a purpose, the steps a person takes, the
limits that surprise, and the reasons. It deletes what the code, a name, a spec or the help
already gives, so that a refactor leaves it unchanged. It covers docs, code comments, agent
context files such as CLAUDE.md, and the help, errors and prompts a program shows. Its caps are
the gates': Vale's three rules, and the cap of 300 lines a file, 200 for an agent context file.

Claude loads it unasked as it works on Markdown or on a common kind of source or config file, as
the skill's `paths` lists them. `/docs:writing` loads it by hand.

A repository's facts for the policy go in `.claude/rules/writing.md`, with `paths` of its own, so
that it loads with the files it covers. It says that the policy comes from the `writing` skill,
and sets no cap, term or exception of its own. It may hold:

- where its decision records live;
- the names that its confidentiality checks keep out, by a list kept outside the repository;
- the gates that check prose, the files each reads, and the checks of its help and error text.

## trim

Trims docs, comments, agent context files and the text in code to the policy. It deletes what
the code, a name or the help already says, reshapes a page into the policy's parts, and rewrites
each sentence Vale flags. It changes text, never behaviour, and changes a test that asserts a text
it changes. Claude uses it on files that fail Vale or the policy's caps, or as
`/docs:trim FILE...`.

The policy holds in every repository. The repository's CLAUDE.md or `.claude/rules/` names facts
alone:

- the texts that something besides Markdown reads, such as a heading a script links to, or
  commands a test runs;
- the checks to run on the files changed, and which of them take a list of files.

[writing]: ../skills/writing/SKILL.md
[trim]: ../skills/trim/SKILL.md
