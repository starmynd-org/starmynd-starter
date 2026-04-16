# StarMynd Naming Conventions

Consistent naming ensures entities resolve correctly when pushed to StarMynd.

## File Names

- **All files:** lowercase with hyphens: `morning-briefer.md`, not `MorningBriefer.md`
- **Date-prefixed:** use `YYYY-MM-DD_` for time-series files: `2026-04-16_daily-report.md`
- **No spaces or special characters** in file names

## Entity Identifiers

- **Agents:** file name becomes the agent ID (e.g., `morning-briefer.md` becomes `morning-briefer`)
- **Workflows:** file name becomes the workflow ID
- **Skills:** file name becomes the playbook node slug
- **Catalogs:** `catalog_id` field in JSON (kebab-case)
- **Targets:** `target_id` field in JSON (kebab-case)
- **Knowledge:** title in frontmatter becomes the node title, file name becomes the slug

## Frontmatter Conventions

- `title`: Title Case for display names
- `tags`: lowercase, singular form: `[email, marketing]` not `[Emails, Marketing]`
- `status`: one of `active`, `draft`, `archived`, `deprecated`
- `type`: lowercase entity type: `agent`, `workflow`, `skill`, `knowledge`

## StarMynd Block Conventions

- `entity_type`: lowercase, singular: `agent`, `workflow`, `playbook`, `knowledge`
- `namespace`: kebab-case: `email-marketing-tactics`, not `Email Marketing Tactics`
- `domains`: lowercase from the approved domain list (see entity-schemas.md)
- `tools`: exact tool key names from the approved list (see entity-schemas.md)
- `model`: one of `default`, `fast`, `reasoning`

## HTML Component Names

- File name describes the component: `hero-section.html`, `product-card.html`
- Placeholder tokens: `UPPER_SNAKE_CASE` inside `{{` and `}}`
- CSS class names: kebab-case: `.hero-section`, `.kpi-card`

## Directory Placement

| Entity Type | Place In |
|-------------|----------|
| Agents | `agents/{category}/` where category = starter, meta, executive, content, data, etc. |
| Workflows | `workflows/{type}/` where type = production, operations, improvement |
| Skills | `skills/{domain}/` where domain = writing, analysis, research, process, meta |
| Knowledge (internal) | `knowledge/internal/{category}/` |
| Knowledge (external) | `knowledge/external/{stage}/` where stage = inbox, evaluated, synthesis |
| Knowledge (outputs) | `knowledge/outputs/` |
| Data catalogs | `data/catalogs/` |
| HTML components | `data/html-library/{category}/` where category = email, reports, dashboards |
| Data targets | `data/targets/` |
