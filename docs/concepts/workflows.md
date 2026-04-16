---
title: "Workflows"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, workflows]
---

# Workflows

## What It Is

Workflows are multi-step pipelines that orchestrate agents in sequence or parallel. Each step has inputs, outputs, a timeout, and error handling. They live in `workflows/` with sub-directories for three categories.

## When to Use

- A process has multiple steps handled by different agents
- Data needs to flow between steps (research output feeds into writing)
- You need error handling per step (stop, skip, or retry)
- A process should be repeatable and consistent

## Three Categories

| Category | Location | Purpose | Example |
|----------|----------|---------|---------|
| Production | `workflows/production/` | Produces external outputs | Content pipeline, email production |
| Operations | `workflows/operations/` | Runs recurring processes | Weekly briefings, health checks |
| Improvement | `workflows/improvement/` | Self-optimizing cycles | Review learnings, update knowledge |

## Anatomy of a Good Workflow

- **Clear trigger type:** manual, scheduled, webhook, or event
- **Defined steps** with inputs and outputs at each stage
- **Appropriate timeouts:** don't let a step run forever
- **Error handling per step:** stop (critical), skip (optional), retry (transient)
- **Variables** for reusability across clients or contexts

## Common Mistakes

- Single-step workflow: just use an agent directly
- No error handling: one failure kills the entire pipeline
- Steps that don't pass data: each step works in isolation, no benefit to being a workflow
- No timeout: steps can run indefinitely
- Hardcoded values: should use variables for anything client-specific

## Example

**Content Pipeline** with 4 steps: researcher gathers facts, writer drafts using research + brand voice, editor reviews quality, writer applies feedback. Each step's output feeds the next.

## Related Entities

- [Agents](agents.md) execute individual workflow steps
- [Skills](skills.md) are used by agents within workflow steps
- [Briefings](briefings.md) are scheduled workflows that query data
- [Data Catalogs](data-catalogs.md) define metrics that briefing workflows query
