# lint

The `lint` plugin runs a repository's own lint gates while Claude Code works in it: on each file
Claude edits, and on the work tree as Claude ends its turn. You write the gates as two make
targets, `lint-file` and `lint-tree`. In a repository without them the hooks do nothing, so the
plugin is safe to enable anywhere.

## The hooks

After each edit, the hooks run `make -k -C TREE lint-file FILES=PATH` on the file, `PATH` being its
path from the tree's root. As Claude ends its turn, they run
`make -k -C TREE lint-tree BASE=refs/remotes/origin/main` in each tree the session changed, a
change made through Bash included. Claude gets the failures and fixes them. The Stop hook then
lets Claude stop unlinted, so each failure is reported once. What the fix wrote is linted as the
next turn ends. No gate runs in a tree that fails [the vouch rule](#the-vouch-rule).

The hooks lint the project's repository alone: the work tree of `CLAUDE_PROJECT_DIR`, and its
linked work trees. They need `git` and GNU make. They pass over:

- a file outside that repository, a file gone or one that git ignores;
- a path with a character outside `[A-Za-z0-9._/@+-]`, or a part starting with `-`, as make pastes
  a path into its recipes unquoted;
- a tree whose makefiles have no explicit rule for the target;
- a tree whose `HEAD` is `origin/main`, with nothing staged, modified or untracked.

### The targets

`lint-file` takes `FILES`, paths from the tree's root. The hook passes one file, and you may pass
several by hand. Run the gates of each file's kind on that file alone, so that it takes seconds.
A file of a kind no gate checks passes.

`lint-tree` takes `BASE`, the ref the branch starts from. The hooks pass the remote's own ref,
which no tag or branch named `origin/main` shadows. Run the gates whose findings depend on the
tree alone, such as the secrets in the commits since `BASE`. Leave out gates that read the network
or the date, such as an audit of advisories.

Both run in the tree's root, with `-k` and no stdin. Give each target an explicit rule: the hooks
read make's database, and a pattern rule is not one. Claude Code stops `lint-file` after 5
minutes, and `lint-tree` after 15. Claude sees the end of a long failure's output, with make's
lines that name a failed target first.

Where each gate takes `FILES` and passes over the files not of its kind, `lint-file` may list
them alone:

```make
.PHONY: lint-file lint-tree

# The gates of each file of FILES, by its kind, which the lint plugin runs after an edit.
lint-file: vale rumdl shell sizecheck

# Every gate, as the lint plugin runs it at a turn's end.
lint-tree: lint
```

### Traps in a gate

A gate must not pass having checked nothing, nor fail on what the branch did not cause:

- In POSIX sh, a pipe keeps the status of its last command alone. So `git ls-files | while read`
  reads nothing and passes where git fails. Write the list to a file, `git ls-files >"$list" || die`,
  then read the file. A gate given no file fails, or says that it checked none.
- On a push to the default branch, the checkout is the branch's head, so `BASE..HEAD` is empty and
  a gate of commit messages reads none. Take the push's `before` SHA, and handle the zeros of a new
  branch.
- A scan of secrets over `--all` reads stashes and other branches, where the branch can fix
  nothing. Keep `lint-tree`'s scan to the commits since `BASE`, and the full scan to CI.
- A finding that predates the branch, such as one already on `main`, sends Claude to fix what it
  did not cause. Scope the gate to the branch, or fix `main` first.
- An EditorConfig section whose glob holds a `/` matches from the file's own directory alone. So
  `[{*.plist,src/*.json}]` checks the root's plists alone: give `[*.plist]` a section of its own.
- gitleaks' `private-key` rule fires where one commit adds two `BEGIN ... PRIVATE KEY` lines to a
  file, a test's fake keys too. Add one a commit, or build the fake key as the test runs.

### The vouch rule

The gates run the tree's own code, such as its makefiles and `tools/`, and the hooks run them
without asking. So a hook runs no gate in a tree unless the maintainer vouches for it, where all
of these hold:

- Each commit from `origin/main` to `HEAD` has a good signature, `%G?` of `G`, by the key that
  `gpg.ssh.allowedSignersFile` lists for the commit's author address. A GPG key's user id holds
  that address instead.
- The index matches `HEAD`, with nothing staged and no conflict. A merge, a cherry-pick or a
  checkout of a path stages another's changes.
- The gate code matches `HEAD` in the work tree, with no file of it untracked, as `git apply`
  stages nothing.

The gate code is `GNUmakefile`, `makefile`, `Makefile`, `*.mk`, `tools`, `.cache`, `.gitignore`
and `.claude/lint-gates`, as git pathspecs. Add your own in `.claude/lint-gates`.

`origin/main` itself is taken as vouched for, so require signed commits in its branch rules. A git
config key would not do: worktrees share their clone's config, so it would vouch for an outside
pull request fetched into a worktree too. Set git to sign, in your user config:

```sh
git config --global gpg.format ssh
git config --global user.signingKey ~/.ssh/id_ed25519.pub
git config --global commit.gpgSign true
git config --global gpg.ssh.allowedSignersFile ~/.config/git/allowed_signers
```

The allowed signers file lists your address and key on a line: `you@example.com ssh-ed25519 ...`.

The check reads what git records, so it lets two cases through:

- A commit made here carries the maintainer's signature, whether Claude, a rebase or a cherry-pick
  made it. An outside change committed here as the maintainer's own passes: read it first.
- An unstaged change to a file outside the gate code goes unseen, and so does a file git ignores.
  So outside code may run where `git apply` or `git stash apply` writes it to a file the gates
  load. Read an outside pull request at its own commits, never as a diff applied to a tree.

### .claude/lint-gates

`.claude/lint-gates` adds a pathspec a line to the gate code. A `#` starts a comment, to the end
of its line. The hooks read the file from `HEAD`, so an uncommitted edit never shrinks the list.
An edit of it stops the gates, as of any other gate file, until a commit takes it.

List each file beyond the defaults that the gates run or load as code. Such are the pins of the
tools a gate installs, a linter's config that names plugins, and the modules a tool imports.

```text
# The pins of the Python tools, and ansible's settings, which name its plugins.
.github/lint-requirements.txt
ansible.cfg
*.py
```

The hooks check the defaults and the file's lines apart. So an exclude, such as `:!Makefile`,
narrows the file's own lines alone, and a file of excludes alone covers every other path.

### A notice that no gate ran

A tree the maintainer does not vouch for gets a line, shown to you rather than Claude, once a
session:

```text
lint: no gate ran in /home/you/repo, as the index differs from HEAD.
```

The gates run again once its cause is gone:

| Cause                                 | What to do                                      |
| ------------------------------------- | ----------------------------------------------- |
| `refs/remotes/origin/main is missing` | Fetch `origin`, which has a branch `main`       |
| `commit ... lacks a good signature`   | Sign it, or list its author's key as a signer   |
| `the index differs from HEAD`         | Commit the staged change, or unstage it         |
| `the gate file ... differs from HEAD` | Read the change, then commit it or undo it      |
| `the gate file ... is untracked`      | Read the file, then commit, ignore or delete it |

A tree whose makefiles name neither target gets no notice.

### Opt out

- A repository: leave the two targets out, or set `"lint@zadykian": false` under
  `enabledPlugins` in its `.claude/settings.json`.
- One person: the same key in `.claude/settings.local.json`, or in the user's settings.
- A kind of file: `lint-file` passes over the kinds it lists no gate for.

## split-file

[`split-file`][split-file] splits a source file over the line cap into files by responsibility.
Its package or module, its API and its behaviour stay as they are, so callers and tests change
nothing. Claude uses it when a size check reports a source file over its cap, or you run
`/lint:split-file FILE`.

The skill holds no language's facts. The repository's CLAUDE.md or `.claude/rules/` names them:

- what each language needs: the package or module clause a new file takes, and the directives,
  build constraints or preambles that go with its declarations;
- the formatters, and how a file drops its unused imports;
- the linters and the limits their configs set, such as a line's length, a function's length or
  its complexity;
- how to build, and how to run the tests of one package or module alone;
- the files that list others, such as a layout or a rule of where a test goes, which a split
  changes too.

## banned-terms

[`banned-terms`][banned-terms] keeps vague names, fillers and history words out of new code and
prose: the names of files, types, functions and variables, and comments, docs, commit messages and
pull requests. The history words keep to files alone, outside decision records and changelogs,
which tell history by design. It renames nothing unasked. Claude uses it as it works on the files
that `writing` covers, or you run `/lint:banned-terms`.

The list holds in every repository, which adds no term of its own and allows none of the list. In
CI, the [`banned-terms` action][bt-action] warns on these terms in what a pull request adds.

[split-file]: ../skills/split-file/SKILL.md
[banned-terms]: ../skills/banned-terms/SKILL.md
[bt-action]: ../actions/banned-terms
