# StarMynd Conformance Rules

Must-follow patterns that ensure entities work correctly in StarMynd. These rules are enforced by `/validate` and checked by all meta builders.

## Universal Rules

1. **Every entity must have YAML frontmatter** with `title`, `type`, `status`, `created`, `tags`.
2. **Uploadable entities must have a `starmynd` block** in frontmatter with all required fields for that entity type (see `entity-schemas.md`).
3. **No secrets in entity files.** API keys, passwords, and credentials must never appear in any file that could be pushed. Use environment variables or `.starmynd/config.yaml` (which is gitignored).
4. **File hygiene limits apply.** Max 300 lines per file. Max 20 files per directory. Split if exceeded.
5. **Naming conventions apply.** See `naming.md` for file names, identifiers, tags.

## Agent Rules

- Every agent must have a `persona` (one-line description of who/what the agent is)
- Every agent must declare its `tools` (what it can access)
- Every agent must declare its `domains` (what business areas it covers)
- Every agent body must include: Agent Metadata table, Your Role, Trigger, Process sections
- Agents that produce external-facing output must be T3 (Recommend Only) for publication

## Workflow Rules

- Every workflow must define at least one `step`
- Every step must have: `name`, `agent`, `action`, `timeout_minutes`, `on_failure`
- Step names must be unique within a workflow (kebab-case)
- The `agent` field must reference an existing agent file name (without .md extension)
- Workflows with `trigger: scheduled` must include a valid `schedule` (cron expression)

## Skill Rules

- Skills become KG playbook nodes when pushed
- Every skill must specify a `namespace` for its target knowledge base
- Every skill body must include: When to Use, Technique, Examples sections
- Skills should be reusable: avoid hardcoding specific agent names or file paths

## Knowledge Rules

- Knowledge files must specify `namespace` and `node_type`
- Valid `node_type` values: `fact`, `concept`, `playbook`, `source`, `strategy`
- Knowledge marked for upload should be stable (not work-in-progress)
- Use `status: draft` for WIP knowledge that shouldn't be pushed yet

## HTML Component Rules

- All HTML components must use the placeholder token system: `{{TOKEN_NAME}}`
- Every placeholder in the HTML must be listed in the `placeholders` YAML field
- Every placeholder in the YAML must appear at least once in the HTML
- HTML must be self-contained (inline CSS, no external stylesheet references)
- HTML must include responsive considerations (max-width, viewport-relative units)
- Component type must be one of: `section`, `template`, `module`, `snippet`
- Components should follow the workspace design system (colors, fonts, spacing)

## Data Catalog Rules

- `catalog_id` must be unique across all catalogs in the workspace
- Every metric must have `key`, `label`, `format`, `polarity`, `aggregation`, `description`
- Metric keys must be `snake_case`
- Format must be one of: `number`, `currency`, `percent`, `duration`
- Polarity must be one of: `positive_good`, `negative_good`, `neutral`

## Target Rules

- Every target must reference a valid `catalog_id`
- Every target metric must reference a valid `metric_key` from the linked catalog
- Direction must be one of: `above`, `below`, `between`

## Validation Checklist

Before pushing any entity, confirm:

- [ ] Frontmatter is valid YAML with all required fields
- [ ] `starmynd` block has all required fields for the entity type
- [ ] File name follows naming conventions
- [ ] File is in the correct directory
- [ ] No secrets or credentials in the file
- [ ] File is under 300 lines
- [ ] For HTML: all placeholders are declared and used
- [ ] For workflows: all referenced agents exist
- [ ] For targets: linked catalog exists
