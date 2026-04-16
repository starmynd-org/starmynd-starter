---
title: "Memory"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, memory]
---

# Memory

## What It Is

Memory captures session logs and scored learnings, building institutional knowledge over time. It lives in `memory/` with sub-directories: `sessions/`, `learnings/`.

Memory does NOT upload to StarMynd. It's local institutional knowledge that enriches future sessions.

## Two Sub-Types

### Sessions (`memory/sessions/`)
Date-stamped logs of significant work sessions. Each log includes:
- Goal of the session
- Key decisions made
- Files created or changed
- Token/cost data
- Next steps for continuity

### Learnings (`memory/learnings/`)
Scored patterns extracted from sessions. Each learning captures:
- What worked (or didn't)
- Why it worked
- Confidence score
- When to apply this pattern

## When to Log

**Log a session when:**
- Significant work was completed (outputs produced)
- Important decisions were made that should be remembered
- Debugging revealed a root cause worth documenting
- A new pattern was discovered

**Don't log when:**
- Trivial tasks (quick questions, minor edits)
- Routine work with no new insights
- The session produced nothing notable

## The Compound Loop

Memory enriches knowledge over time:

```
Session produces output
    |
    v
Session logged with decisions and learnings
    |
    v
Learning extracted and scored
    |
    v
If pattern is proven, promote to knowledge
    |
    v
Next session starts with richer context
```

Example: A session reveals that a particular email subject line pattern gets 2x open rates. This gets logged as a session. The pattern is extracted as a learning with high confidence. After repeated success, it gets promoted to the brand voice knowledge file.

## Common Mistakes

- Logging everything (information overload, nothing stands out)
- Not scoring learnings (can't distinguish proven patterns from one-offs)
- Not promoting learnings to knowledge (the compound loop breaks)
- Vague entries ("did some work today") instead of specific decisions and outcomes

## Related Entities

- [Knowledge](knowledge-graphs.md) receives promoted learnings
- [Skills](skills.md) can be extracted from successful patterns in memory
- [Outputs](outputs.md) trigger session logging
