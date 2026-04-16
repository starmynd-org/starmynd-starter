---
title: "The 11-Entity Philosophy: Why This Architecture"
type: knowledge
status: active
created: 2026-04-16
tags: [methodology, entities, philosophy]
---

# The 11-Entity Philosophy: Why This Architecture

The StarMynd workspace uses exactly 11 entity types. Not 5. Not 20. This document explains why.

---

## The Three Categories

```
CONFIGURE                    EXECUTE                     COMPOUND
(set up, then benefit)       (the engine)                (grows over time)

  Knowledge (context)          Commands (triggers)         Outputs (produced work)
  Data (metrics + visuals)     Agents (workers)            Memory (learned insights)
  Rules (guardrails)           Workflows (pipelines)       Projects (scoped work)
                               Skills (techniques)
                               Tools (integrations)
```

Each entity type answers one question a business operator asks:

1. "Who does this?" --> **Agent**
2. "What's the process?" --> **Workflow**
3. "What does the agent need to know?" --> **Knowledge**
4. "How do I measure it?" --> **Data**
5. "What are the rules?" --> **Rules**
6. "How do I trigger it?" --> **Command**
7. "What reusable techniques exist?" --> **Skill**
8. "What integrations are available?" --> **Tool**
9. "What did we produce?" --> **Output**
10. "What did we learn?" --> **Memory**
11. "What's the project scope?" --> **Project**

---

## Why Not Fewer?

**The 5-entity system** (Agent, Workflow, Knowledge, Memory, Output):

This is the most common simplification, and it breaks down quickly:

- **Commands disappear.** Where do trigger words live? Mixed into agent files? Then how does Claude Code know what to route where?
- **Skills get absorbed into agents.** No reusability. When three agents need the same technique, you copy-paste it into each agent file.
- **Data has no home.** Metric definitions, HTML components, and targets all get dumped into "Knowledge." A JSON catalog and a brand voice document are fundamentally different things.
- **Rules get mixed in.** Governance, safety, and style constraints mixed with knowledge content. No clear enforcement boundary.
- **Tools are invisible.** No reference docs for integrations. Agents just "know" what tools exist.

The result: a "knowledge" folder containing everything from brand voice to metric definitions to HTML templates to governance rules. Routing becomes guesswork.

---

## Why Not More?

We considered several expansions:

- **Splitting agents** into "workers" and "meta-builders" (2 types instead of 1). Rejected: meta-builders are just agents with a specific role. Sub-directories (`agents/meta/`) handle this.
- **Splitting knowledge** into 5+ types (facts, concepts, strategies, sources, playbooks). Rejected: the `node_type` field in frontmatter handles this without multiplying folders.
- **Splitting workflows** into "production" and "operations" as separate entity types. Rejected: they share the same schema. Sub-directories handle specialization.
- **Adding "Templates" as a 12th type.** Rejected: HTML templates are visual KB components (data/html-library/). Workflow templates are just example workflows.

Every expansion was solvable with sub-directories or frontmatter fields. Adding a new top-level entity type should only happen when the concern is fundamentally different in schema, lifecycle, and routing.

---

## The Design Principles

**1. One entity per concern.** Each type has its own folder, its own schema, its own routing rules. No ambiguity about where something belongs.

**2. Sub-directories for specialization.** Agents have `starter/`, `meta/`, `executive/`. Workflows have `production/`, `operations/`, `improvement/`. Knowledge has `internal/`, `external/`, `outputs/`. This keeps the top level clean while allowing rich organization.

**3. Upload boundary is clear.** Some entities upload to StarMynd (agents, workflows, skills, knowledge, data). Others stay local (commands, rules, tools, outputs, memory). This boundary is per-type, never per-file.

**4. The compound loop works.** Configure (knowledge, data, rules) feeds Execute (agents, workflows). Execute produces Compound (outputs, memory). Compound enriches Configure. The system gets smarter with use.

---

## Battle-Tested

This architecture was compared against 6 competing frameworks with 475K+ combined GitHub stars (including Auto-GPT, CrewAI, LangChain agents, and others). The 11-entity system held up because:

- It separates concerns that other frameworks collapse (skills vs agents, knowledge vs memory, commands vs workflows)
- It has a clear upload boundary (other frameworks don't distinguish local vs remote)
- It supports both AI-native entities (agents, skills) and traditional business entities (data catalogs, projects)
- It scales from a solo operator (Day 1: fill about-me, run /morning) to a full AI workforce (Month 3: 20 agents, 10 workflows, 5 data catalogs)

---

See also: [Entity Relationships](entity-relationships.md) for how they connect, [Progressive Complexity](progressive-complexity.md) for the learning path.
