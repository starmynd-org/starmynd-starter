---
title: "Agents"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, agents]
---

# Agents

## What It Is

Agents are autonomous AI workers with defined roles, tools, and domains. Each agent has ONE clear job: write emails, analyze data, prep for meetings, conduct research. They live in `agents/` with sub-directories: `starter/` (day 1 agents), `meta/` (builders that create other entities), and `executive/` (C-suite roles).

## When to Use

- You have a single task with a clear, defined role
- The task needs specific tools (query data, search web, create artifacts)
- The scope is well-defined (not "do everything")
- You want a reusable worker you can trigger repeatedly

## Anatomy of a Good Agent

- **Clear persona:** one sentence that captures the role ("Prepares briefing documents for upcoming meetings")
- **Specific tools:** list only what the agent needs (not "all tools")
- **Defined trigger:** how to activate ("Prep me for my meeting with...")
- **Step-by-step process:** numbered steps the agent follows
- **Escalation path:** when to hand off to a human

## Common Mistakes

- Too broad: "General assistant that handles everything" (split into focused agents)
- No tools listed: agent can't do anything useful
- No trigger defined: unclear how to activate
- Multiple jobs: if the description includes "and also," make two agents
- No escalation: agent tries to handle situations beyond its scope

## Example

The **Morning Briefer** (`agents/starter/morning-briefer.md`): reads `knowledge/internal/about-me.md` and active projects, produces a daily priority list with calendar context. Trigger: `/morning`.

## Related Entities

- [Workflows](workflows.md) orchestrate multiple agents in steps
- [Skills](skills.md) are reusable techniques agents invoke
- [Commands](commands.md) trigger agents via slash commands
- [Knowledge](knowledge-graphs.md) is read by agents before producing output

## Meta Agents

Special agents that build other entities:
- **Forge** (`agents/meta/agent-builder.md`): builds agents
- **Architect** (`agents/meta/workflow-builder.md`): builds workflows
- **Anvil** (`agents/meta/skill-builder.md`): builds skills
- **Blueprint** (`agents/meta/template-builder.md`): builds HTML components
- **Relay** (`agents/meta/command-builder.md`): builds commands
- **Knowledge Builder** (`agents/meta/knowledge-builder.md`): interviews you to fill knowledge

Invoke them with `/build [type]`.
