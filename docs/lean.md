# lean

The `lean` plugin cuts the tokens and the time of long sessions that fan out subagents and
workflows. Its rules are generic. Each of its numbers comes from 4 weeks of transcripts, a price,
or a documented default, and its settings were checked on Claude Code 2.1.312.

## cost

[`cost`][cost] reports what sessions cost, from their transcripts. Run it by hand, as
`/lean:cost [SESSION...]`, to measure a baseline before a change, and the change after. It needs
`jq`.

Claude Code deletes a transcript after 30 days by default, so a baseline of weeks needs
`cleanupPeriodDays` raised. A repository names nothing for it.

## The agents

Five agents, each at a fixed model and effort, so that a role a cheaper model does well runs on
it. A session or a workflow names one as `lean:NAME`:

- `scout` finds code and facts, and changes nothing.
- `runner` runs builds, tests and CI waits, and returns the failures.
- `checker` verifies a batch of findings, and returns a verdict for each.
- `implementer` carries out a written spec, and commits each step once its tests pass.
- `expert` takes what needs judgment: an analysis, a design left open, research, or a judge's call.

### Why each limit

- **`scout` and `runner` compact at 100k.** They run Haiku 5.5, which bills a request at 5x once
  its prompt passes 100k tokens, and 100k is the setting's floor.
- **The others compact at 200k.** A call costs the same up to 200k, then about 1.8x a doubling.
  Workflow agents ran 126k at the median and 275k at the 90th percentile, so 200k trims the tail.
- **Turns.** Each sits near the role's calls in the logs. Explorers took 5–13 calls, so `scout`
  gets 20. A median verifier made 26, so `checker` gets 40. Workflow agents made 78 at the 90th
  percentile, so `implementer` gets 80. A build, a test run and a CI wait fit in `runner`'s 30.
- **`expert` hands off at 100.** The 10 dearest agents were open-ended implementers, at 160–250
  calls and 550–720k tokens of context. A turn limit stops an agent mid-step with no report, so
  `expert` writes a handoff at each phase's end. At its limit, spawn a fresh `expert` on the
  handoff, rather than resume the large context.
- **No CLAUDE.md for `scout` and `runner`.** The brief holds what they need, and a repository's
  CLAUDE.md would fill a context that compacts at 100k.
- **The 1-hour cache for `runner` alone.** It waits, and a wait past 5 minutes turns the next read
  into a write. A 1-hour write costs 2 against 1.25, and writes were 34% of cost, so the others
  keep the 5-minute cache.
- **A report of 300 words.** Hand-backs ran 10k chars at the median, and each later call of the
  parent carries them. 300 words is a fifth of that.

### A repository's own code search

`scout` needs no semantic index: a trial of one saved no tokens, and cost much to run. A
repository may still name a code search of its own in its CLAUDE.md, for the brief to pass on.
Three rules then hold:

- one semantic index for the repository, not two;
- the tool runs under a `timeout`, and `scout` falls back to `rg` on any failure. Its health check
  proves an index exists, not a daemon alone. In the logs, a mandated explorer found no index in 3
  runs of 3, and the parent grepped anyway;
- no tip added to each tool call, as each later call carries it again.

## delegate

[`delegate`][delegate] sets when to hand work to a subagent, to which `lean` agent, how to brief
it, and how to read the result. Claude uses it as it spawns a subagent.

- **A lookup of 3 calls inline.** Three calls of a main session at its 252k median read about 38k
  units at the cache price. A spawn's first call writes 36–43k tokens of prefix, about 50k units.
- **5–10 findings to a `checker`.** They share its 36–43k prefix. Past 10, it nears its 200k
  compaction.
- **Half the cores at once.** Each agent runs builds and tests on the same machine, so 4 agents on
  an 8-core one.
- **A queue kept by hand.** Past `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`, the Agent tool refuses a
  spawn and queues none.
- **2 or 3 findings to a fixer.** Of 8 fix lanes of 4–6 findings, with tests and gates, 5 ran past
  100 turns and handed back nothing.
- **No `git config` write.** One write in a scratch worktree made hundreds of commits under a
  throwaway identity, some merged, and the history had to be rewritten.
- **An audit after a build.** A fresh auditor read every item of a plan against the code, and found
  8 gaps in 49 items that the agents' reports called complete.

## fan-out

[`fan-out`][fan-out] sizes review by risk, and has a Workflow script tier its agents and keep its
results small. Claude uses it as it writes a Workflow script, or plans a review with several
agents. Half of all workflow agents verified something, and no script named a model, so each ran
the top model.

Its hook runs before the Workflow tool. It denies a script with an `agent()` call whose options
name none of `agentType`, `model` and `effort`, and its reason names the forms it accepts. Its
limits:

- It needs `jq`. It allows where `jq` is missing, its input does not parse, or a script file is
  unreadable. It passes a saved workflow, by `name`, as it has no script to read.
- It allows options that are a variable, or an object literal with a spread, as they may hold the
  keys.
- It denies a call wrongly where a key is quoted, as `'model': 'haiku'`, which counts as a string.
- It misses a call where a key is set to nothing, as `model: undefined`, or where the script
  builds `agent(` in a string or calls the function by another name. A `${}` of a template literal
  that holds a quote can skew the rest of the script.

### Why each rule

- **A trial for a claim of behaviour.** In one review, checkers confirmed 34 of 36 findings by
  reading, and trials corrected the text of 6.
- **About 1.5k lines to an expert, 60 calls to a unit.** Two docs areas of 3k lines ended with no
  report, and two agents past 110 calls ended mid-work.
- **A report in the schema.** The harness refused agents' Write of reports, and a verifier given an
  id and a path alone judged findings without their text, so its verdicts were void.
- **A scratch merge of the lanes.** It caught a build break and a file past its cap, which no lane
  saw alone.
- **The failing job's log.** In two reviews of a landing pull request, the one high finding came
  from the CI log, and no reviewer raised it.
- **A sweep of sibling sites.** The widest finding of one round, a form that the code refuses, came
  from reading a rule while checking another finding.
- **No full reasoning.** Four checkers asked for it were all refused by a safeguard, and a rerun
  that asked for a verdict and its evidence ran clean.

## context

[`context`][context] keeps a long session's context small, and Claude applies it unasked. Calls
above 200k tokens of context made 45% of cost, 28 of 39 main sessions never compacted, and tool
output held 22%.

### Settings

A plugin sets no `env`, effort or compaction, so set them in `~/.claude/settings.json`, or in a
repository's `.claude/settings.json`:

```json
{
  "env": {
    "CLAUDE_CODE_SUBAGENT_MODEL": "sonnet",
    "CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS": "4",
    "CLAUDE_CODE_WORKFLOW_MAX_CONCURRENT_AGENTS": "4"
  },
  "autoCompactWindow": 300000,
  "bashOutputMaxChars": 12000,
  "outputStyle": "Concise",
  "cleanupPeriodDays": 90
}
```

- `CLAUDE_CODE_SUBAGENT_MODEL`: an agent with no model of its own runs Sonnet, not the main model.
- `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`: the Agent tool's agents at once, 20 by default. A
  session with `ultracode` on skips this cap.
- `CLAUDE_CODE_WORKFLOW_MAX_CONCURRENT_AGENTS`: a workflow run's agents at once, 16 by default. A
  workflow run queues the rest, where the Agent tool refuses them.
- Set each of the two caps to half of `nproc`, shown as 4 for 8 cores, as each agent runs builds
  and tests on the same machine. The pools are separate, so a session that runs both runs up to
  their sum.
- `autoCompactWindow`: a 1M-window model compacts near 967k. The 27 compactions in the logs started
  from 328k at the median, and 18 were by hand. Main sessions ran 252k at the median and 481k at
  the 90th percentile, so 300k does what users did by hand, a little sooner. A lower value
  compacts more often, and the 25 calls after each re-read about 22k tokens of files.
- `bashOutputMaxChars`: 30,000 by default, in a range of 4,000–128,000. Bash results ran 1.4k
  chars at the median and 8.2k at the 90th percentile. So 12k keeps 9 results in 10 whole, and
  the rest go to a file that Claude reads by range. Results of 20k chars or more held 17% of
  result chars.
- `outputStyle`: the built-in Concise leads with the result, a small gain at 15% of cost.
- `cleanupPeriodDays`: 90 days hold a 4-week baseline, a 2-week trial and a re-run, at about 5 GB
  of transcripts for two repositories.
- Effort: set the main session to `xhigh` once with `/effort xhigh`, and each agent keeps its own.
  Leave `CLAUDE_CODE_EFFORT_LEVEL` unset, as it overrides each agent's effort.

### Compact instructions

Add this section to the repository's CLAUDE.md, and compaction follows it:

```markdown
# Compact instructions

Keep the decisions and their reasons, `file:line` pointers, the open questions and the next step.
Drop file contents and command output.
```

### Why each rule

- **A final report of 1,500 chars, a plan of 400 words.** One repository's final messages ran about
  1k chars at the median, and its plans ran to 8–10k chars.
- **At most 2 memory files.** Sessions opened 3–6 as they started, 12–38k chars, mostly unrelated
  to the task.
- **A checkpoint before a wait past the cache.** A call after 5 minutes of idle turns a cache read
  into a write, so the checkpoint lets the session compact in place of a re-read of files.

## wait

[`wait`][wait] waits on work without holding the turn or the cache. Claude uses it as it starts a
build, a test run or a CI run, or is about to poll. 1,567 foreground polls waited 1,594 minutes,
and cost about 7% with their reads.

Its hook runs before the Bash tool. It denies a foreground command that polls, such as a loop with
`sleep` or `gh run watch`, unless a `timeout` of 240 s or less bounds it. Its reason names the
forms it accepts. It needs `jq`, and allows where `jq` is missing or its input does not parse. The
test is a pattern on the command, so a poll in a script file, or one built by another command,
passes.

A poll prints a line on its command's failure, as one that hid its errors watched a pull request
for 30 minutes and reported nothing.

[cost]: ../skills/cost/SKILL.md
[delegate]: ../skills/delegate/SKILL.md
[fan-out]: ../skills/fan-out/SKILL.md
[context]: ../skills/context/SKILL.md
[wait]: ../skills/wait/SKILL.md
