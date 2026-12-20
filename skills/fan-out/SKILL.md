---
name: fan-out
description: >-
  Size review by risk, tier a workflow's agents, and keep its results small. Use when writing a
  Workflow script, or when planning to review, verify or fix a change with several agents.
---

# Fan-out

Each agent of a workflow costs a prefix of 36-43k tokens, so spend one only where it finds
something a command would not.

## Review by risk

- Docs, a mechanical change, or one under 50 lines: a deterministic check, such as tests,
  linters or `git range-diff`, and no reviewer.
- Any other change: one combined reviewer.
- Security, concurrency or infrastructure: one reviewer a lens.
- Cut the area of one `lean:expert` at about 1.5k lines to read, as it reads that much in its 100
  turns.
- Review pinned commits, never a branch's live worktree, which other sessions move. Add one
  detached worktree a branch, as `git worktree add --detach DIR SHA`, and give the agents its path
  and SHA.
- In a review of a landing pull request, read its failing CI job's log yourself, as it can hold a
  finding that no reviewer raises.

## Verify, then fix once

- Verify findings of medium severity or above, 5-10 to a checker, as a checker nears its
  compaction past 10.
- A claim of what a run or a sequence of steps does goes to a `lean:expert`, told to show it by a
  trial. Checkers verify the rest by reading.
- Merge the duplicates across the parts of one change before verification. Give each lens an id
  prefix of its own, as a verdict map keyed by id drops one of two that share an id.
- A verify brief names the issue that each change closes as its spec. A choice the issue states is
  settled, and only the part of a finding that it leaves open stands.
- Check the brief's list of known findings against the code, as a wrong entry voids a finding.
- The verdict's schema has a field for the fix, so that a verifier that rejects a suggested fix
  says why.
- After the verifiers, read the rule that each finding rests on at every sibling site yourself.
  Each agent verifies one finding, and misses the sites beside it.
- Escalate to `lean:expert` only where checkers disagree or the severity is high.
- Record the low findings, and fix none unasked. Fix the findings that the user names and nothing
  beside them, in a commit of their own.
- Fix once, then run the narrowest tests and linters that cover the fix, such as its package,
  module or test filter. CI runs the full suite. No model verifies the fix again.
- In a chain of changes, such as a stack or a workflow's lanes, each change runs its narrowest
  tests too. A full build, the whole suite and slow runs go once, at the tip of the last change.
- Before landing parallel fix lanes, merge them all on a scratch branch and run the gates. One lane
  can remove a function that another calls, or push a file past its cap.

## The script

- Each `agent()` names its role's agent, as `agentType: 'lean:checker'`, whose own model and effort
  apply. One with no agent type sets `model` and `effort`, or it takes the session's. The
  lean plugin's hook denies a call with none of the three.
- An agent given `effort` alone runs on the default subagent model, not the session's. Its brief
  tells it to name the model it runs as in its commits' `Co-Authored-By` trailer.
- An agent keeps the model of its spawn. To change it, stop the run and launch the rest with the
  model set.
- `lean:scout` and `lean:checker` write nothing. An agent that must write a file has no agent type,
  and sets `model` and `effort`.
- Give siblings the same prompt prefix, with what differs last, so they share the cache.
- A prompt passes paths and ids, never a bundle of earlier results. Each agent returns a schema
  with length caps. A verifier gets each claim's text, capped, not its id and a path alone.
- Ask an agent for a verdict and its evidence as `path:line`, never for its full reasoning, which a
  safeguard can refuse.
- The script has no filesystem, and the harness can refuse an agent's Write of a report. So an
  agent returns its full result in its schema, and the run's `journal.jsonl` keeps each result
  whole. The script returns a digest under 4k chars, as the notification of a run is cut near 8k,
  and the session reads the rest from the journal.
- Keep a unit under about 60 tool calls. Split a broad stage, such as a spec over many findings, or
  give it to an agent with no type, told to write its output early and append to it.
- An agent that hits its turn limit returns `""`, with no mark. Treat `""` as a truncation, and
  record it. Judge a unit by what is on disk, its branches, files and commits, not by its digest.
- An agent runs its commands in the foreground, in bounded pieces, and makes its result its last
  call. A command sent to the background ends the agent's turn, and the result never comes.
- Run a long loop, such as repeat runs or a soak, from the main session with `run_in_background`.
  A stage that reads it checks the count of runs, as a run that never ran reads as no failure.
- Wrap each `agent()` call in `try` and `catch`, and read the report of a stage that died after
  writing it. A stage that builds takes a result computed before, so that a lost result redoes no
  work.
- Where every agent of a batch fails or returns empty, stop the run. Read one agent's transcript
  tail for the API error before changing the script, and escalate none of the batch.
- The Workflow tool refuses a `scriptPath` under `~/.claude/projects`. Keep the script in the run's
  state folder, and pass a copy in the session's scratchpad.

## A run

- End a run within about 2 hours, with its state in a file. Before each serial unit, check that the
  base has not moved.
- A relaunch skips the units already done. Check a unit's `git log` before running it again.
- A re-run keeps the earlier verdicts, and checks only the hunks changed since. After a review,
  compare each branch's tip with its pinned SHA, and review the new hunks alone.
- A POST that creates, such as a pull request's review, can answer 502 or 504 and still create.
  List the reviews before a retry, or the review posts twice.

## After a restart

A restart ends the run and keeps its commits.

1. Run `git log --oneline BASE..HEAD` and `git status --porcelain` in each worktree, and check for
   a rebase in progress. They hold the state, not the agents' reports.
2. Read the run's journal, `journal.jsonl` in its transcript directory. Its started and result
   records join on `agentId`.
3. Resume the run with `Workflow({scriptPath, resumeFromRunId})`. It replays each unchanged
   `agent()` call from a cache keyed on its prompt and options, so an edited prompt reruns its item
   alone.
4. The edited prompts carry the corrected facts, not the old brief. An agent whose work is
   committed gets a prompt to audit and finish: verify, finish what is missing, and never amend.
   A prompt to build over its own commits duplicates them.
5. Read each uncommitted diff. A reviewer killed mid-change leaves broken code, so revert it. A
   fixer killed mid-edit leaves a partial change that holds, so finish it.
6. The shell's directory resets, so each command names its worktree.
