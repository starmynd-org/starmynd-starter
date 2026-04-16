---
title: "Skills"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, skills]
---

# Skills

## What It Is

Skills are reusable techniques that any agent can invoke. They capture proven patterns and make them shareable across the system. When pushed to StarMynd, skills become KG playbook nodes that agents can discover and use.

Skills live in `skills/` with sub-directories: `analysis/`, `research/`, `writing/`, `process/`, `meta/`.

## When to Use

- You notice multiple agents doing the same thing
- A technique is valuable across domains (not specific to one agent)
- You've done something successfully and want to make it repeatable
- An approach has been validated and should be standardized

## Anatomy of a Good Skill

- **Clear "When to Use" conditions:** specific scenarios that trigger this technique
- **Step-by-step technique:** the actual method, detailed enough to follow
- **At least one example:** showing the skill applied to a real scenario
- **General enough to reuse** but specific enough to be actionable

## Common Mistakes

- Only one agent uses it: just put the technique in the agent's process
- Too abstract: "Think carefully about the problem" (not actionable)
- Too specific: "Analyze Klaviyo data for Scentbird" (not reusable)
- No examples: technique is theoretical, hard to apply

## Example

**MECE Analysis** skill: when facing any complex problem, break it into mutually exclusive, collectively exhaustive categories. Includes: when to use (complex problem decomposition), technique (identify categories, verify no overlaps, verify completeness), example (market segmentation).

Used by: strategy agents, research agents, data analysts.

## Related Entities

- [Agents](agents.md) invoke skills as techniques during execution
- [Knowledge](knowledge-graphs.md) becomes playbook nodes in KG when skills are pushed
