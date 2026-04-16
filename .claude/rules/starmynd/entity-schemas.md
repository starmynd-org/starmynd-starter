# StarMynd Entity Schemas

Required fields for every entity type that can be pushed to StarMynd. All entities use YAML frontmatter. These schemas are validated by `/validate` before any push.

## Agent Schema

Every agent file must include a `starmynd` block in frontmatter:

```yaml
---
title: Agent Name                    # Required
type: agent                          # Required, must be "agent"
status: active                       # Required: active, draft, archived
created: 2026-04-16                  # Required: YYYY-MM-DD
tags: [category, domain]             # Required: at least 1 tag
starmynd:
  entity_type: agent                 # Required: "agent"
  persona: "One-line description"    # Required: what this agent is/does
  model: default                     # Required: default, fast, or reasoning
  tools: [tool_name, tool_name]      # Required: list of tool keys the agent can use
  domains: [domain1, domain2]        # Required: business domains this agent covers
---
```

**Required sections in body:**
- Agent Metadata table (Role, Escalates To, Memory)
- Your Role (what the agent does)
- Trigger (how to activate)
- Process (step-by-step)

**Valid tool keys:** read_knowledge, write_knowledge, read_projects, read_memory, write_memory, web_search, web_fetch, run_query, send_email, create_artifact, update_artifact

**Valid domains:** operations, content, marketing, sales, finance, data, research, strategy, personal, growth, productivity, engineering, design

## Workflow Schema

```yaml
---
title: Workflow Name                 # Required
type: workflow                       # Required, must be "workflow"
status: active                       # Required
created: 2026-04-16                  # Required
tags: [category]                     # Required
starmynd:
  entity_type: workflow              # Required: "workflow"
  trigger: manual                    # Required: manual, scheduled, webhook, event
  schedule: null                     # Required if trigger is "scheduled" (cron string)
  variables: []                      # Optional: input variables the workflow accepts
  steps:                             # Required: at least 1 step
    - name: step-name                # Required: kebab-case identifier
      agent: agent-file-name         # Required: which agent runs this step
      action: description            # Required: what the step does
      timeout_minutes: 10            # Required: max execution time
      inputs: []                     # Optional: data this step receives
      outputs: []                    # Optional: data this step produces
      on_failure: stop               # Required: stop, skip, or retry
---
```

**Step sequencing:** Steps execute in order unless `parallel_group` is specified. Steps in the same `parallel_group` run concurrently.

## Skill Schema (KG Playbook Node)

```yaml
---
title: Skill Name                    # Required
type: skill                          # Required, must be "skill"
status: active                       # Required
created: 2026-04-16                  # Required
tags: [category]                     # Required
starmynd:
  entity_type: playbook              # Required: "playbook"
  namespace: agent-playbooks         # Required: target KG namespace
  node_type: playbook                # Required: "playbook"
  render_mode: text                  # Required: "text"
  applicable_to: [agent-name]        # Optional: which agents can use this skill
---
```

**Required sections in body:**
- When to Use (conditions that trigger this skill)
- Technique (the actual method/process)
- Examples (at least 1 example of the skill in action)

## Knowledge Schema (Text KB Node)

```yaml
---
title: Knowledge Title               # Required
type: knowledge                      # Required, must be "knowledge"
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

## Visual KB Component Schema (HTML)

HTML files use YAML in an HTML comment at the top of the file:

```html
<!--
title: Component Name                # Required
component_type: section              # Required: section, template, module, snippet
render_mode: visual                  # Required: "visual"
namespace: namespace-slug            # Required: target KG namespace
tags: [category, use-case]           # Required
placeholders: [TOKEN_1, TOKEN_2]     # Required: list of all {{TOKEN}} names used
-->
```

**Placeholder rules:**
- Use `{{TOKEN_NAME}}` syntax (double curly braces, UPPER_SNAKE_CASE)
- Every `{{TOKEN}}` in the HTML must appear in the `placeholders` list
- Every item in `placeholders` must appear at least once in the HTML

**Valid component_type values:**
- `section`: A reusable block within a larger template (e.g., hero section, product card)
- `template`: A complete, standalone layout (e.g., full email template, report page)
- `module`: A functional group of sections (e.g., product grid with 3 cards)
- `snippet`: A small, inline element (e.g., a button, a badge, a stat card)

## Data Catalog Schema (JSON)

```json
{
  "catalog_id": "unique-slug",          // Required: kebab-case identifier
  "name": "Human Readable Name",       // Required
  "description": "What this catalog covers",  // Required
  "namespace": "workspace-default",     // Required: target namespace
  "metrics": [                          // Required: at least 1 metric
    {
      "key": "metric_key",             // Required: snake_case
      "label": "Metric Label",         // Required
      "format": "currency",            // Required: number, currency, percent, duration
      "polarity": "positive_good",     // Required: positive_good, negative_good, neutral
      "aggregation": "sum",            // Required: sum, avg, min, max, count, last
      "description": "What this metric measures"  // Required
    }
  ],
  "dimensions": [                       // Optional
    {
      "key": "dim_key",                // Required: snake_case
      "label": "Dimension Label",      // Required
      "type": "categorical",           // Required: categorical, temporal, numeric
      "values": []                     // Optional: enum values for categorical
    }
  ]
}
```

## Target Schema (JSON)

```json
{
  "target_id": "unique-slug",          // Required
  "name": "Target Name",              // Required
  "catalog_id": "linked-catalog",      // Required: which catalog this targets
  "period": "monthly",                 // Required: daily, weekly, monthly, quarterly, annual
  "targets": [                         // Required: at least 1
    {
      "metric_key": "revenue",         // Required: must exist in linked catalog
      "value": 100000,                 // Required: target value
      "direction": "above"             // Required: above, below, between
    }
  ]
}
```
