---
title: "Frontmatter Specification"
type: knowledge
status: active
created: 2026-04-16
tags: [reference, frontmatter, yaml]
---

# Frontmatter Specification

Quick reference for required fields per entity type.

---

## Markdown Entities (YAML Frontmatter)

| Field | Agent | Workflow | Skill | Knowledge |
|-------|-------|----------|-------|-----------|
| title | Required | Required | Required | Required |
| type | "agent" | "workflow" | "skill" | "knowledge" |
| status | Required | Required | Required | Required |
| created | Required | Required | Required | Required |
| tags | Required (1+) | Required (1+) | Required (1+) | Required (1+) |
| starmynd.entity_type | "agent" | "workflow" | "playbook" | "knowledge" |
| starmynd.persona | Required | - | - | - |
| starmynd.model | Required | - | - | - |
| starmynd.tools | Required | - | - | - |
| starmynd.domains | Required | - | - | - |
| starmynd.trigger | - | Required | - | - |
| starmynd.schedule | - | If scheduled | - | - |
| starmynd.steps | - | Required (1+) | - | - |
| starmynd.namespace | - | - | Required | Required |
| starmynd.node_type | - | - | "playbook" | Required |
| starmynd.render_mode | - | - | "text" | "text" |
| starmynd.applicable_to | - | - | Optional | - |

---

## HTML Entities (YAML in HTML Comment)

| Field | Visual KB Component |
|-------|-------------------|
| title | Required |
| component_type | Required: section, template, module, snippet |
| render_mode | "visual" |
| namespace | Required |
| tags | Required (1+) |
| placeholders | Required: list of all {{TOKEN}} names |

---

## JSON Entities (No Frontmatter)

Catalogs and targets use JSON structure directly. See [yaml-schemas.md](yaml-schemas.md) for complete JSON schemas.

---

## Status Values

All markdown entities: `active`, `draft`, `archived`

---

## Common Validation Failures

1. **Missing required field:** title, type, or starmynd block not present
2. **Invalid status:** must be active, draft, or archived
3. **Empty tags:** must have at least 1 tag
4. **Invalid tool key:** check the valid keys list in agent schema
5. **No steps in workflow:** steps array is empty
6. **Scheduled workflow without schedule:** trigger is "scheduled" but no cron string
7. **Unmatched placeholders:** HTML token not in placeholders list, or vice versa
8. **Invalid metric format:** must be number, currency, percent, or duration
9. **Invalid polarity:** must be positive_good, negative_good, or neutral
10. **Missing catalog_id in targets:** targets must link to an existing catalog
