# Validate StarMynd Entities

Check all local entities against StarMynd schemas using the CLI validator.

## Steps

### Step 1: Run CLI Validation

Run `starmynd validate .` via shell. This scans all .yaml, .yml, and .md files in the workspace and validates against the StarMynd schema rules:

- `slug`: lowercase alphanumeric with hyphens/underscores, max 128 chars
- `title`: required, max 255 chars
- `type`: one of agent, workflow, skill, rule, knowledge
- `status`: one of active, draft, archived, disabled
- `tags`: max 50 tags, each max 64 chars
- `content`: max 500,000 chars
- `components`: valid component_type and non-empty content

If the CLI reports all files valid, move to Step 2 for deeper checks.
If errors are found, report them immediately with file paths and specific fixes.

### Step 2: Extended Local Validation

The CLI checks schema basics. Additionally validate these StarMynd-specific rules by reading the files directly:

**Agents** (scan `agents/` for .md files, excluding REGISTRY.md):
- Check `starmynd` block exists with `entity_type`, `persona`, `model`, `tools`, `domains`
- Check body includes required sections: Agent Metadata, Your Role, Trigger, Process
- Check file is under 300 lines

**Workflows** (scan `workflows/` for .md files):
- Check `starmynd.steps` array has at least 1 step
- Each step has: `name`, `agent`, `action`, `timeout_minutes`, `on_failure`
- Referenced agents exist in `agents/`

**Skills** (scan `skills/` for .md files):
- Check `starmynd.entity_type` is "playbook", `node_type` is "playbook", `render_mode` is "text"
- Check body includes: When to Use, Technique, Examples sections

**HTML Components** (scan `data/html-library/` for .html files):
- Check HTML comment frontmatter exists
- Check every `{{TOKEN}}` in the HTML appears in `placeholders` list and vice versa
- Check CSS is inline

**Catalogs** (scan `data/catalogs/` for .json files):
- Check `catalog_id`, `name`, `metrics` array
- Each metric has: `key`, `label`, `format`, `polarity`, `aggregation`

**Targets** (scan `data/targets/` for .json files):
- Check `catalog_id` references an existing catalog
- Each target metric references an existing metric key

### Step 3: Optional Remote Validation

If the user wants extra confidence, run `starmynd validate . --remote` via shell. This sends entities to the StarMynd API for server-side validation.

### Step 4: Report

Present results:

```
VALIDATION REPORT
=================

CLI Schema:   X files checked, Y errors
Agents:       X valid, Y errors
Workflows:    X valid, Y errors
Skills:       X valid, Y errors
HTML:         X valid, Y errors
Catalogs:     X valid, Y errors
Targets:      X valid, Y errors

ERRORS:
- agents/starter/writer.md: missing starmynd.tools
- data/html-library/email/hero.html: placeholder {{CTA_COLOR}} not in placeholders list

TOTAL: X entities valid, Y errors found
```

If no errors: "All entities valid. Ready to push with `/push`."
If errors: List each error with file path, field, and specific fix needed.

## Reference

Full CLI docs: `tools/cli/entities.md`
Schema rules: `.claude/rules/starmynd/entity-schemas.md`
Conformance rules: `.claude/rules/starmynd/conformance.md`
