---
name: trim
description: >-
  Trim a repository's docs, code comments, agent context files and the text its code shows to the
  writing policy: delete what the code already says, and keep a purpose, steps, limits and
  reasons. Use on files that fail Vale or the policy's caps, or that narrate the code.
argument-hint: FILE...
---

# Trim docs, comments and text in code

Trim `$ARGUMENTS` to the writing policy. Cut what the code already says, so that the text
outlives the next refactor.

## The repository's rules

The `writing` skill holds the policy: what a text holds, a page's parts, the caps and Vale's
rules. Read it first. It holds in every repository. The repository's CLAUDE.md and
`.claude/rules/` name facts alone, such as the checks to run and the files that Vale reads, as
`.vale.ini` sets them.

## Cut

For each sentence, find where its fact lives:

- **In the code, a name, a spec, a config or the help:** delete it. Never move it to a comment.
- **In a decision record:** replace it with a pointer: "see decision N".
- **In git's history alone:** delete it, except in a decision record or a changelog, which tell
  history by design.
- **Nowhere, and the code cannot show it:** keep it, in the one place the policy gives it. A
  purpose, a step, a limit and a reason are such facts.

Then delete each sentence that a refactor keeping the behaviour would force to change: a name of
an internal file, function or module, or a count. Keep one that a person's step needs, and in a
comment or an agent context file, one that a reason, a convention or a trap needs. Keep a
command's exit status where its help does not give it.

## Docs

- Reshape a guide into the policy's parts: a purpose, `## Use`, `## Limits` and `## See also`,
  each only where it has content. Drop a reference section.
- Leave the form of a decision record, a changelog and a glossary as their own formats set it.
- Turn what a person does into numbered steps, each in the imperative.
- Keep each link to what stays, and keep code spans, commands and names as they are.
- Where a heading that something links to changes or goes, change each link and comment that
  names it: a link check reads the anchors of Markdown alone.

## Comments

- Keep a doc comment's contract: what it does or returns, its errors and its side effects. Delete
  its account of the algorithm.
- Delete the doc comment of a private function, or a test's, where its name and signature say it.
- Keep an inline comment's reason, and delete the sentences that narrate the code.
- Keep a comment that explains what unclear code does, as its fix, a rename or an extraction,
  changes the code.
- Keep a doc comment in the form its language sets, and each linter directive with its reason.

## Text in code

- Cut a command's short help to one line on what it achieves, and a flag's usage to a phrase.
- Cut its long help to what to do first, what you confirm, and what is hard to undo. Move its
  examples to the framework's field for them.
- Cut an error to what is wrong and the command that fixes it. Keep a reason only where the fix
  needs it.
- Cut a prompt to what it asks and what each answer does, and a log line to what happened.
- Change no behaviour, name or flag. Where a test asserts a text you change, change the test in
  the same commit.

## Agent context files

- Delete the tour of the layout, and each list that mirrors the tree.
- Replace a rule that a check holds with the check's name.
- Keep the commands, each hard rule with its reason or a link to its record, the conventions the
  code does not show, and the traps.

## Vale

Each rule `.vale.ini` sets to `error` is one. Fix each alert by rewriting the sentence; never add
an exception, lower a level, or leave a file out of a gate or in a baseline. Where Vale reads no
comments, hold them to its rules by reading.

## Check

- Run the checks the repository names on the files changed, and its tests where a text in code
  changed. Wrap prose at the policy's width.
- Commit docs and a command's help as `docs(scope): ...`, and comments, errors, prompts and log
  lines as `refactor(scope): ...`.
- Report the files changed, the kinds of fact deleted, each fact moved and where to, and whatever
  still fails, with its reason. List each rename or extraction that a kept comment calls for.
