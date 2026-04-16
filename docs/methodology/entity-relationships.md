---
title: "Entity Relationships: How the 11 Types Connect"
type: knowledge
status: active
created: 2026-04-16
tags: [methodology, entities, architecture]
---

# Entity Relationships: How the 11 Types Connect

The 11 entity types form an interconnected system. Understanding how they relate is key to building effectively.

---

## The Connection Map

```
COMMANDS ──trigger──> AGENTS ──use──> SKILLS
    |                    |               |
    v                    v               v
WORKFLOWS            read from        produce
    |               KNOWLEDGE         OUTPUTS
    |                    ^               |
    v                enriched by      stored in
  query              MEMORY           PROJECTS
   DATA

RULES govern everything (auto-loaded, always active)
TOOLS provide capabilities to agents (run_query, web_search, etc.)
```

---

## Relationship Details

### Commands --> Agents / Workflows

Slash commands are the primary trigger mechanism. `/morning` activates the Morning Briefer agent. `/research` activates the research workflow. Commands live in `.claude/commands/` and route to the right entity.

### Agents --> Skills

Agents invoke skills as reusable techniques during execution. A strategy agent might use the "MECE Analysis" skill. A research agent might use the "Source Evaluation" skill. Skills are shared across agents.

### Agents --> Knowledge (Knowledge-First Rule)

Before producing output, agents read relevant knowledge files. This is enforced by the Knowledge-First Rule in CLAUDE.md. Content requests read `brand-voice.md`. Strategy requests read `about-me.md` and `company.md`. The more complete your knowledge, the better the output.

### Agents --> Outputs

Agents produce outputs: content pieces, documents, reports, analysis. Outputs are stored in `outputs/` with lineage tracking (which agent, which workflow, which knowledge was used).

### Workflows --> Agents

Workflows orchestrate multiple agents in steps. Step 1 might run a researcher agent, step 2 a writer agent, step 3 a reviewer agent. Each step passes data to the next via inputs/outputs.

### Workflows --> Data

Briefing workflows query data catalogs via BigQuery. The catalog defines what metrics exist and how they aggregate. The workflow's SQL queries use these definitions.

### Memory --> Knowledge

Learnings extracted from memory get promoted to knowledge when they're proven patterns. A session log might reveal that a particular writing approach works well. That learning becomes a knowledge file update.

### Rules --> Everything

Rules in `.claude/rules/` are auto-loaded and always active. They govern output quality (style/), authority levels (governance/), domain constraints (domains/), safety guardrails (safety/), and StarMynd schema compliance (starmynd/).

### Tools --> Agents

Tools provide agents with capabilities. The `run_query` tool lets agents query BigQuery. The `web_search` tool lets them search the internet. Tool definitions are server-side; `tools/` contains reference documentation.

### Projects --> Everything

Projects scope work and reference all other entity types. A project might involve building agents, creating workflows, populating knowledge, and producing outputs.

---

## Data Flow: How Information Moves

```
External Input (research, data, feedback)
        |
        v
Knowledge (external/inbox/ > evaluated/ > synthesis/)
        |
        v
Agent reads knowledge, processes request
        |
        v
Output produced (content/, documents/, reports/)
        |
        v
Memory captured (session log with decisions and learnings)
        |
        v
Learning extracted and scored
        |
        v
Knowledge updated (internal/ or outputs/ improved)
        |
        v
Next session starts with richer context
```

This is the compound loop. Each cycle makes the system smarter.

---

## The Three Layers

**CONFIGURE** (set up, then benefit):
- Knowledge provides context
- Data provides metrics and visuals
- Rules provide guardrails

**EXECUTE** (the engine):
- Commands trigger actions
- Agents do the work
- Workflows orchestrate multi-step processes
- Skills enhance agent capabilities
- Tools provide integrations

**COMPOUND** (grows over time):
- Outputs accumulate
- Memory captures patterns
- Projects track progress

Configure feeds Execute. Execute produces Compound. Compound enriches Configure. The cycle repeats.

---

See also: [When to Use What](when-to-use-what.md) for choosing entity types, [The 11-Entity Philosophy](the-11-entity-philosophy.md) for design rationale.
