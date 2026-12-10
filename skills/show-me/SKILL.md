---
name: show-me
description: >-
  Show the topic at hand in small views of its shape: pseudocode, a call tree, a file tree, a
  Mermaid diagram, a diff or one HTML page. Use when the user asks to be shown a topic.
disable-model-invocation: true
---

# Show me

Help the user see the topic of the conversation. Skip the preamble, and keep the prose short.
Pick the smallest view that makes the point.

## The views

Logic or an algorithm, as pseudocode:

```text
on(save)
  if content is unchanged
    return cached result
  write new content
  return fresh result
```

Control flow at run time, as a call tree:

```text
submitForm
  createSession
    persistPrompt
    launchAgent
  navigateToSession
```

Packages, as a tree of the types each owns, with the interfaces and dependencies that matter:

```text
session/            (internal/session)
  Store             interface: Load, Save
  Service           uses Store and events.Bus
events/             (internal/events)
  Bus               publishes session events
```

What each file owns, or a broad refactor, as a shallow file tree:

```text
src/
├── commands/       # parses user actions
├── sessions/       # owns session state
└── transport/      # sends API requests
```

How parts talk, or how control or data flows, in Mermaid:

```mermaid
sequenceDiagram
    participant User
    participant UI
    participant Server
    User->>UI: choose command
    UI->>Server: send request
    Server-->>UI: stream result
```

## A change

Where the point is what changes in a shape that exists, show a `diff` of that shape. The diff
takes the view's form, as a package tree here:

```diff
 session/
   Store             interface: Load, Save
   Service           uses Store and events.Bus
+  Cache             wraps Store, keyed by session ID
 events/
   Bus               publishes session events
+  Replay            resends a session's events
```

A file tree, a call tree or pseudocode takes a diff the same way:

```diff
 src/
 ├── commands/
+│   └── show.go         # expands the command
 ├── sessions/
-└── transport.go
+└── transport/
+    ├── client.go
+    └── stream.go
```

Show the whole block instead where most of the shape is new, or where the user needs a shape to
copy. Show it too where a diff would hide who owns what, or in which order:

```go
func Expand(command string) string {
	name := strings.TrimPrefix(command, "/")
	return fmt.Sprintf("use the %s skill", name)
}
```

## One HTML page

A UI, a layout, a comparison of states, or a concept too dense for Mermaid takes one focused HTML
page. Make it a diagram, an infographic or a short deck, whichever fits the point. Match the
product's colors, type, spacing and components, and use real labels and data. Make it work on a
desktop and a phone.

Write it to the session's scratch directory, as `show-me-{topic}.html`. Show it with what the
session offers, such as a tool that publishes or opens a page. Where none exists, give its absolute
path.

## Guidance

- Place each view beside the short text it supports.
- Keep only the calls, files, types, states and boundaries that answer the user's question, or
  that frame the options of the point under discussion.
- Use one view, or a few, and seldom every one: don't overwhelm the user.
