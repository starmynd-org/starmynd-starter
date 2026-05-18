# Push to StarMynd

Upload validated local entities to your StarMynd workspace using the StarMynd CLI.

## Prerequisites

- StarMynd CLI installed: `npm install -g @starmynd1/cli`
- Authenticated: `starmynd auth status` shows valid credentials (run `/setup` if not)
- All entities pass validation (run `/validate` first)

## Steps

### Step 1: Check Connection

Run `starmynd status` via shell to verify workspace connection. If the CLI reports "NO AUTH" or "UNREACHABLE", tell the user to run `/setup` first.

If `.starmynd/config.yaml` does not exist, tell the user: "No workspace connected. Run `/setup` to connect."

### Step 2: Run Validation

Run `starmynd validate .` via shell. If any errors are reported, stop and show them. The user must fix validation errors before pushing.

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

### Step 4: Dry Run Preview

Run `starmynd push <path> --dry-run` via shell for each directory that has pushable entities. Show the user the combined dry-run output:

```
DRY RUN PREVIEW
================

Agents (4):
  agent/morning-briefer - Morning Briefer
  agent/writer - Content Writer
  agent/researcher - Deep Researcher
  agent/evening-reviewer - Evening Reviewer

HTML Components (3):
  Upload via: starmynd kb upload-dir --namespace <id> --directory data/html-library/

Total: X entities to push
```

### Step 5: Confirm

Ask the user: "Push these entities to StarMynd? (yes/no)"

This is a T3 action (Recommend Only). Do not push without explicit confirmation.

### Step 6: Execute Push

Run the actual CLI commands via shell:

```bash
# Push entities
starmynd push agents/
starmynd push workflows/
starmynd push skills/

# Push KB nodes (requires namespace ID)
starmynd kb upload-dir --namespace <id> --directory data/html-library/
starmynd kb upload-dir --namespace <id> --directory knowledge/internal/
```

For specific files: `starmynd push agents/starter/morning-briefer.md`

### Step 7: Report Results

Show the CLI output (created/updated/error counts). If errors occurred, show the specific error messages and suggest fixes.

After successful push, suggest: "Run `starmynd pull` to sync your local .starmynd/ state."

## Reference

Full CLI docs: `tools/cli/sync.md`
API docs: `tools/api/push-endpoint.md`
