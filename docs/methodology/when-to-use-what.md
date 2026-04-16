---
title: "When to Use What: Entity Decision Trees"
type: knowledge
status: active
created: 2026-04-16
tags: [methodology, decision-trees, entities]
---

# When to Use What: Entity Decision Trees

The 11-entity system gives every concern its own namespace. These decision trees help you (and Claude Code) pick the right entity type for any task.

---

## Decision Tree 1: "I want to automate something"

```
"I want to automate something"
  |
  +-- Is it a single task with a clear role?
  |     --> AGENT (agents/)
  |
  +-- Is it multiple steps in sequence or parallel?
  |     --> WORKFLOW (workflows/)
  |
  +-- Is it a reusable technique any agent can use?
  |     --> SKILL (skills/)
  |
  +-- Is it a recurring data analysis that produces a report?
  |     --> BRIEFING WORKFLOW (workflows/operations/)
  |
  +-- Is it reference material agents should read before working?
  |     --> KNOWLEDGE (knowledge/)
  |
  +-- Is it a reusable HTML visual component?
  |     --> VISUAL KB (data/html-library/)
  |
  +-- Is it a metric or dimension definition?
  |     --> DATA CATALOG (data/catalogs/)
  |
  +-- Is it a trigger word for quick activation?
        --> COMMAND (.claude/commands/)
```

---

## Decision Tree 2: "I want to store information"

```
"I want to store information"
  |
  +-- Business context, brand, strategy?
  |     --> knowledge/internal/
  |
  +-- Research from external sources?
  |     --> knowledge/external/
  |
  +-- Strategic pillars (brand voice, ICP, offer)?
  |     --> knowledge/outputs/
  |
  +-- Reusable HTML component (email section, report block)?
  |     --> data/html-library/
  |
  +-- Metric definitions and driver trees?
  |     --> data/catalogs/
  |
  +-- Goals and benchmarks?
  |     --> data/targets/
  |
  +-- Learned pattern from a session?
        --> memory/learnings/
```

---

## Decision Tree 3: "I want to query data"

```
"I want to query data"
  |
  +-- Ad-hoc question about metrics?
  |     --> Agent with run_query tool
  |
  +-- Recurring weekly/monthly report?
  |     --> Briefing workflow (scheduled)
  |
  +-- Interactive metric exploration?
  |     --> KYN dashboard (via StarMynd app)
  |
  +-- Metric decomposition (why did X change)?
        --> Driver tree in data catalog
```

---

## Decision Tree 4: "I want to build content"

```
"I want to build content"
  |
  +-- One-off piece (blog, email, document)?
  |     --> Writer agent directly
  |
  +-- Repeatable pipeline (research > draft > review > publish)?
  |     --> Production workflow (workflows/production/)
  |
  +-- Brand voice or style reference for the writer?
  |     --> Knowledge file (knowledge/outputs/)
  |
  +-- HTML email template with reusable components?
        --> Visual KB component (data/html-library/) + Template builder
```

---

## Quick Reference Table

| If you're thinking... | Build a... | Location |
|----------------------|------------|----------|
| "I need someone to do this task" | Agent | `agents/` |
| "This is a multi-step process" | Workflow | `workflows/` |
| "Multiple agents need this technique" | Skill | `skills/` |
| "I want a weekly report on X" | Briefing workflow | `workflows/operations/` |
| "Agents need to know about X" | Knowledge file | `knowledge/` |
| "I need a reusable HTML block" | Visual KB component | `data/html-library/` |
| "I need to define metrics" | Data catalog | `data/catalogs/` |
| "I want a quick trigger word" | Command | `.claude/commands/` |
| "I need to set goals/targets" | Target file | `data/targets/` |
| "I want to remember something" | Memory entry | `memory/learnings/` |
| "I need to enforce a rule" | Rule | `.claude/rules/` |
| "I want to scope a project" | Project | `projects/` |

---

## The Grey Areas

These are the most common sources of confusion. Use these rules to disambiguate.

### Agent vs Workflow

If it has **one step**, it's an agent. If it has **sequential steps with data flowing between them**, it's a workflow. A "content writer" is an agent. A "content pipeline" (research, write, review, publish) is a workflow.

### Knowledge vs Memory

**Knowledge** is reference material you curate and maintain. It's read before producing output.
**Memory** is automatically captured: session logs, extracted learnings. It's written after work is done.

Knowledge is input. Memory is output.

### Skill vs Agent

A **skill** is a technique (like "MECE analysis" or "stakeholder mapping"). An **agent** is a worker with a role (like "strategist" or "writer"). Agents USE skills. If three agents all need the same technique, extract it as a skill.

### Visual KB vs Knowledge

If it's **HTML that gets rendered** (email sections, report templates, dashboard cards), it's visual KB in `data/html-library/`. If it's **text that gets read** (brand voice, strategy docs, SOPs), it's knowledge in `knowledge/`.

### Data Catalog vs Knowledge

**Catalogs** define metrics with structured fields: format, polarity, aggregation, driver trees. They power dashboards and briefings.
**Knowledge** describes things in prose: strategy, context, analysis. It powers agent reasoning.

"Revenue is $45K this month" belongs in a briefing output. "Revenue is defined as gross sales minus returns, aggregated daily" belongs in a catalog.

### Briefing vs Workflow

A **briefing** is a specific type of workflow: trigger is scheduled, steps query data, output is an analysis report. All briefings are workflows. Not all workflows are briefings.

### Command vs Agent

A **command** is a trigger word (like `/morning`). An **agent** is the worker that runs when triggered. Commands activate agents. They live in different places: commands in `.claude/commands/`, agents in `agents/`.

---

## Still Not Sure?

Ask yourself these three questions:

1. **Does it DO something or STORE something?**
   - Does something: Agent, Workflow, Skill, Command
   - Stores something: Knowledge, Data, Memory, Output

2. **Does it upload to StarMynd?**
   - Yes: Agent, Workflow, Skill, Knowledge, Data (catalog + html-library + targets)
   - No: Command, Rule, Tool, Output, Memory

3. **Is it used once or reused?**
   - Once: Output, Memory session log
   - Reused: everything else

See also: [Entity Relationships](entity-relationships.md) for how entities connect.
