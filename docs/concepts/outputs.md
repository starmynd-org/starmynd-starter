---
title: "Outputs"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, outputs]
---

# Outputs

## What It Is

Outputs are everything the system produces: content pieces, documents, reports, analysis. They live in `outputs/` with sub-directories: `content/`, `documents/`, `reports/`.

Outputs do NOT upload to StarMynd. They're local production artifacts that you own and control.

## When to Use

Store everything produced by agents and workflows:
- Blog posts, social media content, scripts in `outputs/content/`
- Proposals, briefs, plans in `outputs/documents/`
- Analysis reports, briefings, dashboards in `outputs/reports/`

## Lineage

Good outputs have lineage tracking: which agent produced them, from which workflow, using which knowledge files. This makes outputs:
- **Traceable:** you can see exactly how something was created
- **Reproducible:** rerun the same workflow to get an updated version
- **Auditable:** understand what inputs led to what outputs

## The Feedback Loop

Outputs feed back into the system:
- A report finding might update a strategy knowledge file
- A content piece might reveal a writing pattern worth capturing as a skill
- A research output might become evaluated knowledge

This is part of the compound loop: Execute produces Compound, Compound enriches Configure.

## Common Mistakes

- No lineage tracking (can't trace how something was created)
- Outputs not organized by type (everything in one flat folder)
- Never reviewing outputs (missing the feedback loop opportunity)

## Related Entities

- [Agents](agents.md) produce outputs
- [Workflows](workflows.md) orchestrate output production
- [Memory](memory.md) captures session logs about output creation
- [Knowledge](knowledge-graphs.md) gets enriched by output insights
