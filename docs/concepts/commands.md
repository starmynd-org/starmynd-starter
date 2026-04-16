---
title: "Commands"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, commands]
---

# Commands

## What It Is

Slash commands are trigger words that live in `.claude/commands/` and activate agents, workflows, or direct actions. They're the primary way users interact with the system.

Commands do NOT upload to StarMynd. They're local triggers for Claude Code.

## When to Use

- You want a quick, memorable trigger for a common action
- A vague request needs routing to the right entity
- You want to enforce the 1% Rule (if any built-in path might apply, use it)

## Built-In Commands

| Command | What It Does |
|---------|-------------|
| `/morning` | Daily briefing from Morning Briefer |
| `/evening` | End-of-day review and tomorrow prep |
| `/build [type]` | Invoke meta builders (agent, workflow, skill, template, command) |
| `/push` | Validate and push entities to StarMynd |
| `/validate` | Check all entities against schemas |
| `/setup` | Connect to StarMynd workspace |
| `/status` | Check workspace health |
| `/research [topic]` | Deep research pipeline |
| `/write [topic]` | Content creation |
| `/guide` | System help |
| `/project create/status` | Project management |
| `/todo` | Active tasks quick view |
| `/coach` | Personal coaching |
| `/cos` | Chief of Staff prioritization |

## Building New Commands

Use Relay (command builder) via `/build command`. Relay determines routing, generates the command file with proper structure, and includes a dry-run test.

## Common Mistakes

- Command that duplicates agent functionality (just trigger the agent directly)
- Unclear routing (command doesn't map to a specific agent or workflow)
- Command that tries to do too many things (split into multiple commands)

## Related Entities

- [Agents](agents.md) are triggered by commands
- [Workflows](workflows.md) are triggered by commands
