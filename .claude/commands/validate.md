# Validate StarMynd Entities

Check all local entities against StarMynd schemas. Report errors with file path and specific issue.

## Steps

### Step 1: Load Schemas

Read `.claude/rules/starmynd/entity-schemas.md` for required fields per entity type.
Read `.claude/rules/starmynd/conformance.md` for must-follow patterns.
Read `.claude/rules/starmynd/naming.md` for naming conventions.

### Step 2: Validate Agents

Scan `agents/` for all .md files (excluding REGISTRY.md and CLAUDE.md). For each:
- Check YAML frontmatter has `title`, `type`, `status`, `created`, `tags`
- Check `starmynd` block exists with `entity_type`, `persona`, `model`, `tools`, `domains`
- Check `tools` values are from the approved list
- Check `domains` values are from the approved list
- Check body includes required sections: Agent Metadata, Your Role, Trigger, Process
- Check file is under 300 lines
- Check file name follows naming conventions

### Step 3: Validate Workflows

Scan `workflows/` for all .md files. For each:
- Check frontmatter and `starmynd` block
- Check `steps` array exists with at least 1 step
- Each step has: `name`, `agent`, `action`, `timeout_minutes`, `on_failure`
- Step names are unique and kebab-case
- Referenced agents exist in `agents/`
- If `trigger: scheduled`, check `schedule` is set

### Step 4: Validate Skills

Scan `skills/` for all .md files. For each:
- Check frontmatter and `starmynd` block
- Check `entity_type` is "playbook", `node_type` is "playbook", `render_mode` is "text"
- Check `namespace` is set
- Check body includes: When to Use, Technique, Examples

### Step 5: Validate HTML Components

Scan `data/html-library/` for all .html files. For each:
- Check HTML comment frontmatter exists with all required fields
- Check `component_type` is valid
- Check `render_mode` is "visual"
- Extract all `{{TOKEN}}` patterns from HTML body
- Verify every token appears in `placeholders` list
- Verify every `placeholders` item appears in HTML body
- Check CSS is inline

### Step 6: Validate Data Catalogs

Scan `data/catalogs/` for all .json files. For each:
- Check required fields: `catalog_id`, `name`, `description`, `namespace`
- Check `metrics` array has at least 1 metric
- Each metric has: `key`, `label`, `format`, `polarity`, `aggregation`, `description`
- Check `format` is valid (number, currency, percent, duration)
- Check metric keys are snake_case

### Step 7: Validate Targets

Scan `data/targets/` for all .json files. For each:
- Check required fields: `target_id`, `name`, `catalog_id`, `period`, `targets`
- Check `catalog_id` references an existing catalog
- Each target metric has: `metric_key`, `value`, `direction`
- Check referenced `metric_key` exists in linked catalog

### Step 8: Report

Present results as a validation report:

```
VALIDATION REPORT
=================

Agents:      X valid, Y errors
Workflows:   X valid, Y errors
Skills:      X valid, Y errors
HTML:        X valid, Y errors
Catalogs:    X valid, Y errors
Targets:     X valid, Y errors

ERRORS:
- agents/starter/writer.md: missing starmynd.tools
- data/html-library/email/hero.html: placeholder {{CTA_COLOR}} not in placeholders list

TOTAL: X entities valid, Y errors found
```

If no errors: "All entities valid. Ready to push with `/push`."
If errors: List each error with file path and specific fix needed.
