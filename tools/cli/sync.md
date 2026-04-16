---
title: "starmynd pull / push / diff"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, cli, sync]
---

# starmynd pull / push / diff

Sync local workspace state with StarMynd.

## pull

Download your full workspace state to `.starmynd/`.

```bash
# Pull everything
starmynd pull

# Pull only specific entity types
starmynd pull --only agents,workflows
```

**Flags:**
- `--only <types>`: Comma-separated entity types to pull (agent, workflow, skill, rule, knowledge)

**What it does:**
1. Calls `POST /api/cli/pull` with optional type filter
2. Writes entities to `.starmynd/{type}s/{slug}.yaml`
3. Writes namespace index to `.starmynd/namespaces/_index.yaml`
4. Writes governance config to `.starmynd/governance/config.yaml`
5. Regenerates `.starmynd/GUIDE.md` with entity summary
6. Updates `.starmynd/config.yaml` with `last_pull` timestamp

**Output:**
```
Pull complete
  Workspace: my-workspace
  agents: 12
  workflows: 5
  skills: 8
  namespaces: 3
  GUIDE.md: regenerated
```

**Local directory structure after pull:**
```
.starmynd/
  config.yaml         # Connection config (updated)
  GUIDE.md             # Workspace summary (regenerated)
  agents/              # Entity YAML files
    morning-briefer.yaml
    researcher.yaml
  workflows/
    daily-briefing.yaml
  skills/
    research-technique.yaml
  namespaces/
    _index.yaml        # Namespace listing
  governance/
    config.yaml        # Budget, model roles
```

## push

Upload local entity files to StarMynd.

```bash
# Push a single file
starmynd push agents/starter/morning-briefer.md

# Push a directory
starmynd push agents/

# Dry run (show what would change)
starmynd push agents/ --dry-run
```

**Arguments:**
- `<path>` (required): File or directory to push

**Flags:**
- `--dry-run`: Show what would be pushed without actually pushing

**What it does:**
1. Scans the path for `.yaml`, `.yml`, and `.md` files
2. Parses each file (YAML frontmatter for .md, direct parse for .yaml)
3. Runs client-side validation (slug, title, type, components)
4. If `--dry-run`, prints the plan and exits
5. Calls `POST /api/cli/push` with all entities
6. Reports created/updated/error counts

**Dry run output:**
```
Dry run: the following entities would be pushed:

  agent/morning-briefer - Morning Briefer
    2 component(s)
  agent/researcher - Deep Researcher

2 entity(ies). Run without --dry-run to push.
```

**Push output:**
```
Push complete
  Created: 1
  Updated: 1
  Errors: 0
```

**File format for push:** Files must have either:
- YAML frontmatter with `type`, `slug`, `title` fields (for .md files)
- Direct YAML with `type`, `slug`, `title` fields (for .yaml files)

**Validation rules (client-side):**
- `slug`: required, lowercase alphanumeric with hyphens/underscores, max 128 chars
- `title`: required, max 255 chars
- `type`: one of agent, workflow, skill, rule, knowledge
- `status`: one of active, draft, archived, disabled
- `tags`: max 50 tags, each max 64 chars
- `content`: max 500,000 chars
- `components`: each needs `component_type` from approved list and `content`

**Rate limit:** 30 requests/min (write tier)

## diff

Compare local entity hashes against the remote workspace.

```bash
starmynd diff
```

**What it does:**
1. Calls `GET /api/cli/diff` for remote entity hashes (SHA256, truncated to 16 chars)
2. Scans `.starmynd/` for local entity YAML files
3. Computes local hashes and compares

**Output:**
```
New locally (1):
  + agent:new-agent

Modified (2):
  ~ agent:morning-briefer
  ~ workflow:daily-briefing

Remote only (1):
  - skill:old-technique

Summary: 1 new, 2 modified, 1 remote-only, 8 unchanged
```

If everything matches: `Local and remote are in sync.`

**Requires:** `.starmynd/` directory from a prior `starmynd pull`.

## Typical Workflow

```bash
starmynd pull                     # Get latest remote state
# ... edit local files ...
starmynd diff                     # See what changed
starmynd push agents/ --dry-run   # Preview push
starmynd push agents/             # Execute push
```

## Error Handling

| Error | Cause | Fix |
|-------|-------|-----|
| "No entity files found" | Path has no .yaml/.yml/.md files | Check the path |
| "Validation failed" | Entity doesn't meet schema | Fix the reported field errors |
| "Not authenticated" | No valid credentials | Run `starmynd auth login` |
| "No .starmynd/ directory" | Never pulled | Run `starmynd pull` first |
