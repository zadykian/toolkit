---
name: writing
description: >-
  The writing policy for docs, code comments, agent context files and the text a program shows:
  say what the code cannot, as a purpose, steps, limits and reasons, and nothing it already says.
  Use when writing or editing comments, Markdown, CLAUDE.md, or a command's help and messages.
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

# Writing

Write what the code cannot say: why a part exists, what a person does with it, what would
surprise them, and the reasons behind its design. Leave out what the code, a name, a spec or the
help already says. A text that holds only this survives a refactor unchanged.

## The repository's rules

The policy below holds in every repository, with no cap, term or exception of a repository's
own. The repository's CLAUDE.md and `.claude/rules/` name facts alone:

- the gates to run on the files changed, and the checks of its help and error text;
- which files Vale reads, such as the comments that the repository passes to it;
- where its pages and its decision records live;
- the lists of names that its confidentiality checks keep out.

## What a text holds

- **Keep what the code cannot show:** a purpose and the value it gives, the steps a person takes,
  a limit that would surprise, and a reason. A reason names the finding behind it: a probe, a
  source, an issue.
- **Delete what the code already gives:** paths, modes, defaults, the exit codes that the help
  gives or an internal part returns, lists that mirror files or modules, and counts. The code, a
  name, a spec, a config and the help are each the home of their facts. Delete such a fact; never
  move it to a comment.
- **Name the stable interface alone in docs and help:** the commands a person runs, the flags and
  config keys they set, a command's exit status, and the public API. Before you keep a sentence,
  ask whether a refactor that keeps the behaviour would force an edit to it. Where it would, cut
  it. A comment or an agent context file may name an internal file or function where a reason, a
  convention or a trap needs it.
- **Describe the present.** History lives in git. A decision's reasons live in its record, and the
  text points there: "see decision N". A short reason with no record sits in a comment beside the
  code it constrains. Decision records, changelogs, commit messages, pull requests and issues
  tell history by design.
- **Give each fact one place.** Other places link to it.

## Docs

A page sits beside the code it covers, or where the repository's CLAUDE.md puts it. It takes
these parts, in this order, each only where it has something to say:

1. A purpose under the title: one to three sentences on what the part is for and what it gives.
2. `## Use`: numbered steps for each task a person does, each step a command or an action.
3. `## Limits`: what would surprise a reader, such as a cost, a risk or a case it leaves out.
4. `## See also`: links to the decision records, the help and the pages next to it.

A page holds no reference: the code, the help and generated docs are the reference. These parts
fit a guide: a decision record, a changelog and a glossary keep the form that their own formats
set. A root README says what the project is, why it exists, how to start, and where to go next.

- A heading that something links to keeps its name, or each link and comment that names it
  changes with it.
- In a public repository nothing secret goes in: no key, token or password, and no internal host,
  address or domain. Examples make values up, as documentation ranges and `example.test` do.

## Comments

- A doc comment gives the caller's contract, in the form its language sets: what it does or
  returns, its errors and its side effects. It never describes the algorithm.
- A private function, or a test's, takes a doc comment only where its name and signature leave a
  question.
- An inline comment gives a reason the code cannot show. It never narrates the code.
- Where a comment would explain what unclear code does, rename or extract the code instead.
- A linter directive keeps its reason beside it.

## Agent context files

CLAUDE.md, AGENTS.md and the files of `.claude/rules/` hold what an agent cannot learn by reading
the code:

- the commands that build, test and check a change;
- the hard rules, each with its reason, or a link to the record that holds it;
- the conventions the code does not show, such as where a new file goes;
- the traps: code that misleads, and mistakes made twice.

They hold no tour of the layout, and no list that mirrors the tree. A rule that a check or a hook
holds is named by that check, not spelled out. They keep to a cap of their own, below. A skill
is instructions, not context: it keeps to the voice and the cap of every file.

## Text in code

The help, errors, prompts and log lines that a program shows a person keep to this policy too.

- A command's short help is one line on what it achieves, in the form its framework sets.
- Its long help gives what to do or have first, what you confirm or provide, and what is hard to
  undo. It never lists the steps the command takes.
- Examples go in the framework's field for them, where it has one. A flag's usage is one phrase.
- An error says what is wrong, and the command that fixes it where one exists. It gives a reason
  only where the fix needs it. A wrapped error keeps its cause, as its language sets.
- A prompt says what it asks and what each answer does. A log line says what happened, not how.

## Voice

- Write a step in the imperative: "Run `make lint`."
- Address the reader as "you" where a person acts.
- Keep plain word order: subject, verb, object. Avoid a chain of possessives, such as "the
  module's config's comment".
- Lists beat long sentences. Split a long one at its semicolons, dashes and colons.

## The caps and Vale

- Sentences of 30 words or fewer, counted outside code spans (`Microsoft.SentenceLength`).
- Files of 300 lines or fewer, and prose wrapped at 100 columns, in Markdown and comments alike.
- An agent context file of 200 lines or fewer.
- A page near its cap splits by subject, into pages that each stand alone with a purpose of their
  own, and each link to a part that moves follows it. Never cut a `NAME-2.md` or a page continued
  in another: it passes the cap and leaves one text across two files.
- A command's long help of 3 sentences or fewer, and an error of one, its fix aside.
- No wordy phrase (`write-good.TooWordy`), such as `it is`, `however`, `multiple`, `in order to`,
  `additional`, `minimum` or `type of`.
- No needless variant (`proselint.Needless`), such as `administrate` for `administer`.
- No vague name or filler, as the `banned-terms` skill lists them.

Vale reads the Markdown, and the comments where the repository passes them to it, each rule an
error. A comment it does not read keeps to its rules all the same. Fix an alert by rewriting the
sentence. Never add an exception, lower a level, leave a file out of a gate or keep a baseline.
