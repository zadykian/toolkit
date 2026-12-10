# design

The `design` plugin sharpens a design before code is written. It interviews you to test a plan,
keeps a glossary and decision records as the talk goes, and shows a topic's shape. Install the
bundle `design@zadykian` as [the README](../README.md#install) shows. Its skills are one-time
forks that follow no upstream, as [License](../README.md#license) says.

The skills name each other, so a skill installed alone needs those it names:

- `grill-with-docs` needs `grill-me` and `domain-modeling`;
- `tdd` needs `codebase-design`;
- `improve-codebase-architecture` needs `codebase-design`, `grill-me` and `domain-modeling`.

`grill-me`, `codebase-design` and `improve-codebase-architecture` defer to the lean bundle's
`delegate`, and `codebase-design` to its `fan-out` too. `tdd` defers to the flow bundle's
`commits`, and `grill-me` to its `issue`.

## grill-me

[`grill-me`][grill-me] interviews you about a plan, a decision or an idea, in rounds, until both of
you understand it. Claude looks facts up itself, and asks you only for decisions. Run it as
`/design:grill-me`, or ask Claude to grill you.

The repository's CLAUDE.md names where its notes on the design live.

## grill-with-docs

[`grill-with-docs`][grill-with-docs] interviews you as `grill-me` does, and keeps the domain model
as `domain-modeling` does while it goes. Run it by hand, as `/design:grill-with-docs`.

The repository's CLAUDE.md names the paths of its glossary and its decision records.

## domain-modeling

[`domain-modeling`][domain-modeling] builds and sharpens the project's domain model. It challenges
each term against the glossary, and offers a decision record where a decision is hard to reverse,
surprising and a real trade-off. Claude uses it as it discusses a codebase's terms, or edits a
glossary or a decision record.

The repository's CLAUDE.md names the paths of its glossary and its decision records.

## codebase-design

[`codebase-design`][codebase-design] gives one vocabulary for the shape of code, around the rule
that a deep module hides much behind a small interface. Claude uses it as it designs a module's
interface, places a seam, or makes code easier to test.

The repository's CLAUDE.md names the path of its glossary and its test command.

## show-me

[`show-me`][show-me] shows the topic of the conversation in the smallest view that makes the
point, such as pseudocode, a call tree, a Mermaid diagram or one HTML page. Run it by hand, as
`/design:show-me`. It needs no other skill, and a repository names nothing for it.

## tdd

[`tdd`][tdd] builds a feature or fixes a bug test-first, in red-green slices at seams you agree.
Claude uses it when you ask to work test-first.

The repository's CLAUDE.md names:

- the paths of its glossary and its decision records;
- its test command;
- the services its tests run, which that command starts and removes.

## improve-codebase-architecture

[`improve-codebase-architecture`][improve] scans for shallow modules to deepen, and writes the
candidates as a report. Once you pick one, it grills you through it. Run it by hand, as
`/design:improve-codebase-architecture`.

The repository's CLAUDE.md names the paths of its glossary and its decision records.

[grill-me]: ../skills/grill-me/SKILL.md
[grill-with-docs]: ../skills/grill-with-docs/SKILL.md
[domain-modeling]: ../skills/domain-modeling/SKILL.md
[codebase-design]: ../skills/codebase-design/SKILL.md
[show-me]: ../skills/show-me/SKILL.md
[tdd]: ../skills/tdd/SKILL.md
[improve]: ../skills/improve-codebase-architecture/SKILL.md
