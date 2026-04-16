---
title: "Build Your First Workflow"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, workflows, getting-started]
---

# Build Your First Workflow

Build a multi-step pipeline that orchestrates agents in sequence. Each step passes data to the next with error handling.

---

## Prerequisites

- At least one agent built (see [Build Your First Agent](build-your-first-agent.md))
- A process with 2+ steps that different agents handle

## Steps

### 1. Identify a Multi-Step Process

Good workflows have clear sequential steps with data flowing between them:
- Content pipeline: research > write > review > publish
- Briefing: pull data > analyze > synthesize report
- Onboarding: interview user > create knowledge files > build first agent

If it's a single task, use an agent instead.

### 2. Use the Builder (Recommended)

Run `/build workflow` to invoke Architect (the workflow builder at `agents/meta/workflow-builder.md`).

Architect will:
- Ask what process you want to automate
- Design the steps and agent assignments
- Define data flow between steps
- Generate the validated YAML

### 3. Or Build Manually

Create a file in the appropriate sub-directory:
- `workflows/production/` for outputs (content, reports, emails)
- `workflows/operations/` for recurring processes (briefings, health checks)
- `workflows/improvement/` for self-optimizing cycles

```yaml
---
title: Content Creation Pipeline
type: workflow
status: active
created: 2026-04-16
tags: [content, production]
starmynd:
  entity_type: workflow
  trigger: manual
  schedule: null
  variables:
    - name: topic
      description: "What to write about"
    - name: format
      description: "blog, social, email, or script"
  steps:
    - name: research-topic
      agent: researcher
      action: "Research the topic and gather key facts, stats, and angles"
      timeout_minutes: 10
      inputs: [topic]
      outputs: [research_brief]
      on_failure: stop
    - name: write-draft
      agent: writer
      action: "Write first draft using research brief and brand voice"
      timeout_minutes: 15
      inputs: [research_brief, format]
      outputs: [draft]
      on_failure: stop
    - name: review-quality
      agent: editor
      action: "Review draft for brand voice, accuracy, and quality"
      timeout_minutes: 10
      inputs: [draft]
      outputs: [reviewed_draft, feedback]
      on_failure: skip
    - name: finalize
      agent: writer
      action: "Apply feedback and produce final version"
      timeout_minutes: 10
      inputs: [reviewed_draft, feedback]
      outputs: [final_content]
      on_failure: stop
---

## Overview

4-step content creation pipeline. Takes a topic and format, produces
a reviewed final piece.

## Step Details

### 1. Research Topic
Researcher agent gathers facts, statistics, and angles from web and
knowledge files. Outputs a structured research brief.

### 2. Write Draft
Writer agent reads brand voice knowledge and the research brief,
produces a first draft in the requested format.

### 3. Review Quality
Editor agent checks brand compliance, accuracy, and quality. On
failure, the pipeline continues (review is optional but recommended).

### 4. Finalize
Writer agent applies editor feedback and produces the final version.
Output saved to outputs/content/.
```

### 4. Schema Reference

**Trigger types:**
- `manual` : user activates explicitly
- `scheduled` : runs on cron schedule (requires `schedule` field)
- `webhook` : triggered by external event
- `event` : triggered by internal system event

**Step fields:**

| Field | Required | Notes |
|-------|----------|-------|
| name | Yes | kebab-case identifier |
| agent | Yes | agent file name (without path/extension) |
| action | Yes | what the step does |
| timeout_minutes | Yes | max execution time |
| inputs | No | data this step receives |
| outputs | No | data this step produces |
| on_failure | Yes | stop, skip, or retry |
| parallel_group | No | steps in same group run concurrently |

**Step types:**
- `agent` : runs a specific agent (default)
- `synthesis` : combines outputs from multiple previous steps
- `conditional` : branches based on data from a previous step

### 5. Validate and Push

```bash
starmynd validate workflows/production/content-pipeline.md
starmynd push workflows/production/content-pipeline.md
```

---

## Verification

Test by running the workflow manually and checking:
- Each step executes in order
- Data flows correctly between steps
- on_failure behavior works (skip vs stop)
- Final output is produced

---

## Next Steps

- Build a scheduled briefing workflow: [Build a Briefing](build-a-briefing.md)
- Add knowledge that workflow agents read: [Build a Knowledge Base](build-a-knowledge-base.md)
- See complete workflow example: [Email Production Pipeline](../examples/email-production-pipeline/)
