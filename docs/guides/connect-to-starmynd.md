---
title: "Connect to StarMynd"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, cli, sync]
---

# Connect to StarMynd

The complete workflow: install the CLI, authenticate, initialize your workspace, and push your first entities.

---

## Prerequisites

- Node.js installed (for npm)
- A StarMynd account

## Steps

### 1. Install the CLI

```bash
npm install -g @starmynd1/cli
```

Verify installation:
```bash
starmynd --version
```

### 2. Authenticate

```bash
starmynd auth login
```

This opens your browser for OAuth authentication. After completing login, your credentials are stored locally.

Check auth status anytime:
```bash
starmynd auth status
```

### 3. Initialize Your Workspace

From your starter repo root:

```bash
starmynd init
```

This creates `.starmynd/config.yaml` with your workspace connection details. The config file is gitignored (contains workspace-specific info).

### 4. Pull Current State

```bash
starmynd pull
```

This downloads your workspace's current state into `.starmynd/GUIDE.md`, giving you a local reference of what exists in StarMynd.

### 5. Build Entities Locally

Create and edit your agents, workflows, knowledge, and data files locally using Claude Code. See the guides for each entity type.

### 6. Validate

Before pushing, validate all entities against StarMynd schemas:

```bash
starmynd validate .           # validate everything
starmynd validate agents/     # validate just agents
starmynd validate path/to/file.md  # validate a single file
```

Fix any validation errors before proceeding.

### 7. Dry Run

Preview what would be pushed without actually pushing:

```bash
starmynd push agents/ --dry-run
```

Review the output to confirm the right files are being sent.

### 8. Push

Upload validated entities to StarMynd:

```bash
starmynd push agents/
starmynd push knowledge/
starmynd push data/
```

Or push everything at once:
```bash
starmynd push .
```

### 9. Verify

Confirm the push worked:

```bash
starmynd status   # check connection health
starmynd diff     # compare local vs remote
starmynd pull     # refresh local state
```

---

## Slash Command Shortcuts

These Claude Code commands map to CLI operations:

| Command | What It Runs |
|---------|-------------|
| `/setup` | `starmynd init` |
| `/validate` | `starmynd validate .` |
| `/push` | `starmynd push <path> --dry-run` then `starmynd push <path>` |
| `/status` | `starmynd status` |

---

## Troubleshooting

### Auth expired
```bash
starmynd auth login   # re-authenticate
```

### Validation errors
Common causes:
- Missing required frontmatter field (title, type, starmynd block)
- Invalid status value (must be: active, draft, archived)
- Empty tags array (need at least 1)
- Invalid tool key in agent definition
- Workflow with no steps defined
- HTML component with mismatched placeholders

### Schema mismatch
If your local entities use an older schema version:
```bash
starmynd pull   # get latest schemas
starmynd validate .   # re-validate against current schemas
```

### Sync conflicts
If local and remote differ:
```bash
starmynd diff   # see what changed
# Then choose: push (local wins) or pull (remote wins)
```

---

## Next Steps

- Push your first agent: [Build Your First Agent](build-your-first-agent.md)
- Understand what uploads vs stays local: [StarMynd vs Local](../methodology/starmynd-vs-local.md)
- See all CLI commands: [CLI Cheat Sheet](../reference/cli-cheat-sheet.md)
