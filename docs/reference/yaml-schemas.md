---
title: "YAML Schema Reference"
type: knowledge
status: active
created: 2026-04-16
tags: [reference, yaml, schemas]
---

# YAML Schema Reference

Complete schemas for every entity type that can be pushed to StarMynd. These schemas are enforced by `starmynd validate`.

---

## Agent Schema

```yaml
---
title: Agent Name                    # Required: human-readable name
type: agent                          # Required: must be "agent"
status: active                       # Required: active, draft, or archived
created: 2026-04-16                  # Required: YYYY-MM-DD
tags: [category, domain]             # Required: at least 1 tag
starmynd:
  entity_type: agent                 # Required: "agent"
  persona: "One-line description"    # Required: what this agent is/does
  model: default                     # Required: default, fast, or reasoning
  tools: [tool_name]                 # Required: list of tool keys
  domains: [domain1]                 # Required: business domains
---
```

**Required body sections:**
- Agent Metadata table (Role, Escalates To, Memory)
- Your Role (what the agent does)
- Trigger (how to activate)
- Process (step-by-step)

**Valid tool keys:** read_knowledge, write_knowledge, read_projects, read_memory, write_memory, web_search, web_fetch, run_query, send_email, create_artifact, update_artifact

**Valid domains:** operations, content, marketing, sales, finance, data, research, strategy, personal, growth, productivity, engineering, design

---

## Workflow Schema

```yaml
---
title: Workflow Name                 # Required
type: workflow                       # Required: "workflow"
status: active                       # Required
created: 2026-04-16                  # Required
tags: [category]                     # Required
starmynd:
  entity_type: workflow              # Required: "workflow"
  trigger: manual                    # Required: manual, scheduled, webhook, event
  schedule: null                     # Required if trigger is "scheduled" (cron string)
  variables: []                      # Optional: input variables
  steps:                             # Required: at least 1 step
    - name: step-name                # Required: kebab-case identifier
      agent: agent-file-name         # Required: which agent runs this
      action: description            # Required: what the step does
      timeout_minutes: 10            # Required: max execution time
      inputs: []                     # Optional: data this step receives
      outputs: []                    # Optional: data this step produces
      on_failure: stop               # Required: stop, skip, or retry
      parallel_group: null           # Optional: same group = concurrent
---
```

**Step sequencing:** Steps execute in order unless `parallel_group` is specified. Steps in the same group run concurrently.

---

## Skill Schema (KG Playbook Node)

```yaml
---
title: Skill Name                    # Required
type: skill                          # Required: "skill"
status: active                       # Required
created: 2026-04-16                  # Required
tags: [category]                     # Required
starmynd:
  entity_type: playbook              # Required: "playbook"
  namespace: agent-playbooks         # Required: target KG namespace
  node_type: playbook                # Required: "playbook"
  render_mode: text                  # Required: "text"
  applicable_to: [agent-name]        # Optional: which agents can use this
---
```

**Required body sections:** When to Use, Technique, Examples (at least 1)

---

## Knowledge Schema (Text KB Node)

```yaml
---
title: Knowledge Title               # Required
type: knowledge                      # Required: "knowledge"
status: active                       # Required
created: 2026-04-16                  # Required
tags: [topic, domain]                # Required
starmynd:
  entity_type: knowledge             # Required: "knowledge"
  namespace: namespace-slug          # Required: target KG namespace
  node_type: fact                    # Required: fact, concept, playbook, source, strategy
  render_mode: text                  # Required: "text"
---
```

---

## Visual KB Component Schema (HTML)

HTML files use YAML in an HTML comment at the top:

```html
<!--
title: Component Name                # Required
component_type: section              # Required: section, template, module, snippet
render_mode: visual                  # Required: "visual"
namespace: namespace-slug            # Required: target KG namespace
tags: [category, use-case]           # Required
placeholders: [TOKEN_1, TOKEN_2]     # Required: all {{TOKEN}} names used
-->
```

**Placeholder rules:**
- Syntax: `{{TOKEN_NAME}}` (double curly braces, UPPER_SNAKE_CASE)
- Every token in HTML must appear in the placeholders list
- Every item in placeholders must appear at least once in the HTML

**Component types:** section (block within a layout), template (complete standalone layout), module (functional group of sections), snippet (small inline element)

---

## Data Catalog Schema (JSON)

```json
{
  "catalog_id": "unique-slug",
  "name": "Human Readable Name",
  "description": "What this catalog covers",
  "namespace": "workspace-default",
  "metrics": [
    {
      "key": "metric_key",
      "label": "Metric Label",
      "format": "currency",
      "polarity": "positive_good",
      "aggregation": "sum",
      "description": "What this metric measures"
    }
  ],
  "dimensions": [
    {
      "key": "dim_key",
      "label": "Dimension Label",
      "type": "categorical",
      "values": []
    }
  ]
}
```

**Format options:** number, currency, percent, duration
**Polarity options:** positive_good, negative_good, neutral
**Aggregation options:** sum, avg, min, max, count, last
**Dimension types:** categorical, temporal, numeric

---

## Target Schema (JSON)

```json
{
  "target_id": "unique-slug",
  "name": "Target Name",
  "catalog_id": "linked-catalog",
  "period": "monthly",
  "targets": [
    {
      "metric_key": "revenue",
      "value": 100000,
      "direction": "above"
    }
  ]
}
```

**Period options:** daily, weekly, monthly, quarterly, annual
**Direction options:** above, below, between
