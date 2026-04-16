---
title: "Build Your First Agent"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, agents, getting-started]
---

# Build Your First Agent

Build a complete AI agent with a defined role, tools, and domains. Validate it against StarMynd schemas and push it to your workspace.

---

## Prerequisites

- Familiarity with what agents are (see [concepts/agents.md](../concepts/agents.md))
- A clear idea of one task you want automated

## Steps

### 1. Decide What the Agent Does

Good agents have ONE clear job:
- "Prep me for meetings"
- "Write social media posts"
- "Analyze weekly email metrics"
- "Research a topic and summarize findings"

Bad agents try to do everything. If your agent description includes "and also", split it into two agents.

### 2. Use the Builder (Recommended)

Run `/build agent` to invoke Forge (the agent builder at `agents/meta/agent-builder.md`).

Forge will interview you:
- What's the agent's role?
- What tools does it need?
- What domains does it cover?
- When should it escalate to a human?

Forge generates the file with proper schema-compliant frontmatter and body.

### 3. Or Build Manually

Create a markdown file in `agents/starter/` (or `agents/executive/` for C-suite roles) with this structure:

```yaml
---
title: Meeting Prep Agent
type: agent
status: active
created: 2026-04-16
tags: [operations, meetings]
starmynd:
  entity_type: agent
  persona: "Prepares briefing documents for upcoming meetings"
  model: default
  tools: [read_knowledge, read_projects, create_artifact]
  domains: [operations, productivity]
---
```

Then add the required body sections:

```markdown
| Field | Value |
|-------|-------|
| Role | Meeting preparation specialist |
| Escalates To | Human (for external meetings with new contacts) |
| Memory | Reads recent session logs for context |

## Your Role

You prepare briefing documents for meetings. Before each meeting, you
research the attendees, pull relevant project context, and create a
one-page briefing with agenda items, key context, and talking points.

## Trigger

"Prep me for my meeting with [name/topic]"

## Process

1. Read knowledge/internal/about-me.md for context about the user
2. Check projects/ for any active work related to the meeting topic
3. If attendee is known, read any relevant knowledge files
4. Create a briefing artifact with:
   - Agenda items
   - Key context and background
   - Talking points
   - Open questions to address
5. If external meeting, check knowledge/external/ for relevant intel
```

### 4. Schema Reference

**Required frontmatter fields:**

| Field | Value | Notes |
|-------|-------|-------|
| title | Agent Name | Human-readable |
| type | "agent" | Must be exactly "agent" |
| status | active/draft/archived | Required |
| created | YYYY-MM-DD | Required |
| tags | [at least 1] | Required |
| starmynd.entity_type | "agent" | Required |
| starmynd.persona | "One-line description" | Required |
| starmynd.model | default/fast/reasoning | Required |
| starmynd.tools | [tool keys] | Required |
| starmynd.domains | [domain list] | Required |

**Valid tool keys:**
read_knowledge, write_knowledge, read_projects, read_memory, write_memory, web_search, web_fetch, run_query, send_email, create_artifact, update_artifact

**Valid domains:**
operations, content, marketing, sales, finance, data, research, strategy, personal, growth, productivity, engineering, design

**Required body sections:**
- Agent Metadata table (Role, Escalates To, Memory)
- Your Role (what the agent does)
- Trigger (how to activate)
- Process (step-by-step)

### 5. Validate

```bash
starmynd validate agents/starter/meeting-prep.md
```

Fix any validation errors before pushing.

### 6. Push to StarMynd

```bash
starmynd push agents/starter/meeting-prep.md --dry-run  # preview
starmynd push agents/starter/meeting-prep.md             # upload
```

---

## Verification

Test your agent by typing its trigger phrase. Check that it:
- Reads the correct knowledge files
- Produces structured output matching its role
- Escalates appropriately for edge cases

---

## Next Steps

- Build a workflow that uses this agent as one step: [Build Your First Workflow](build-your-first-workflow.md)
- Add knowledge files the agent reads: [Build a Knowledge Base](build-a-knowledge-base.md)
- Extract a reusable technique as a skill: see [concepts/skills.md](../concepts/skills.md)
