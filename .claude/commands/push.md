# Push to StarMynd

Upload validated local entities to your StarMynd workspace.

## Prerequisites

- `.starmynd/config.yaml` must exist with valid credentials (run `/setup` first)
- All entities must pass validation (run `/validate` first)

## Steps

### Step 1: Check Connection

Read `.starmynd/config.yaml`. Verify workspace slug and API key are set.
If not configured, tell the user to run `/setup` first.

### Step 2: Run Validation

Run the `/validate` process. If any errors exist, stop and tell the user to fix them first.

### Step 3: Identify Pushable Entities

Scan all uploadable directories for files with a `starmynd` frontmatter block:
- `agents/` (become workflow entities)
- `workflows/` (become workflow definitions)
- `skills/` (become KG playbook nodes)
- `knowledge/internal/` and `knowledge/outputs/` (become KG text nodes)
- `data/catalogs/` (become dataset catalogs)
- `data/html-library/` (become KG visual nodes)
- `data/targets/` (become target configs)

Files without a `starmynd` block are skipped (local-only).

### Step 4: Show Push Plan

Present what would be pushed:

```
PUSH PLAN
=========

Agents (4):
  agents/starter/morning-briefer.md -> workflow entity
  agents/starter/writer.md -> workflow entity
  agents/starter/researcher.md -> workflow entity
  agents/starter/evening-reviewer.md -> workflow entity

Skills (0): none with starmynd block

HTML Components (3):
  data/html-library/email/hero-section.html -> visual KB node (email-design-library)
  data/html-library/email/product-card.html -> visual KB node (email-design-library)
  data/html-library/reports/executive-summary.html -> visual KB node (report-templates)

Catalogs (1):
  data/catalogs/example-catalog.json -> dataset catalog

Total: X entities to push
```

### Step 5: Confirm

Ask the user: "Push X entities to workspace [slug]? (yes/no)"

This is a T3 action (Recommend Only). Do not push without explicit confirmation.

### Step 6: Execute Push

Tell the user to run: `starmynd push`

Or for specific directories: `starmynd push agents/` or `starmynd push data/html-library/`

### Step 7: Report Results

After push, summarize what was uploaded and any errors encountered.
