# StarMynd Upload Rules

What can be uploaded to StarMynd, what stays local, and how to use the push workflow.

## Uploadable Entities

These entities are pushed to your StarMynd workspace via `starmynd push` or `/push`:

| Entity | Source Directory | Becomes in StarMynd | Requires |
|--------|-----------------|---------------------|----------|
| Agents | `agents/` | Workflow entities with agent prompts | Valid `starmynd` frontmatter block |
| Workflows | `workflows/` | Workflow definitions | Valid `starmynd` block with steps |
| Skills | `skills/` | KG playbook nodes | Valid `starmynd` block with namespace |
| Knowledge (internal) | `knowledge/internal/` | KG text nodes | Valid `starmynd` block with namespace |
| Knowledge (outputs) | `knowledge/outputs/` | KG text nodes | Valid `starmynd` block with namespace |
| Data catalogs | `data/catalogs/` | Dataset catalog JSON | Valid catalog schema |
| HTML components | `data/html-library/` | KG visual nodes | Valid HTML comment frontmatter |
| Data targets | `data/targets/` | Target/benchmark configs | Valid target schema |

## Local-Only Entities (Never Uploaded)

| Entity | Directory | Why It Stays Local |
|--------|-----------|-------------------|
| Commands | `.claude/commands/` | Claude Code specific, not portable |
| Rules | `.claude/rules/` | Local governance; StarMynd has its own |
| Tools | `tools/` | Reference docs only; tool defs are server-side |
| Outputs | `outputs/` | Production artifacts, not source entities |
| Memory | `memory/` | Session logs, personal to this machine |
| Knowledge (external) | `knowledge/external/` | Research pipeline, ephemeral by nature |
| Projects | `projects/` | Local planning; only metadata optionally uploads |

## Push Workflow

### Before Pushing

1. **Validate first.** Always run `/validate` before `/push`. Fix all errors.
2. **Check namespace.** Ensure `starmynd.namespace` in frontmatter matches a real namespace in your workspace.
3. **Review changes.** Use `starmynd diff` to see what would change before pushing.

### Push Scope

- `starmynd push agents/` pushes all agents
- `starmynd push agents/starter/writer.md` pushes a single file
- `starmynd push --dry-run agents/` shows what would change without pushing

### What Happens on Push

1. Entity is validated against its schema (see `entity-schemas.md`)
2. If valid, entity is serialized and sent to the StarMynd API
3. StarMynd upserts the entity (creates or updates based on ID)
4. Push result is logged with timestamp

### Conflict Resolution

- **Local wins by default.** Push overwrites remote state.
- **To check remote first:** run `starmynd diff` before pushing.
- **To get remote state:** run `starmynd pull` to sync remote to local.

## Entities That Don't Need starmynd Block

Files without a `starmynd` frontmatter block are treated as local-only, even if they're in an uploadable directory. This lets you keep draft or work-in-progress files alongside uploadable ones without accidentally pushing them.

To mark a file as ready for upload, add the `starmynd` block to its frontmatter.
