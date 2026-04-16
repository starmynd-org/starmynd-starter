---
title: "starmynd create / list / get / validate / preview / init / status"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, cli, entities]
---

# starmynd create / list / get / validate / preview / init / status

Entity CRUD, validation, preview, workspace init, and status commands.

## create

Create a new entity from a YAML or markdown file.

```bash
starmynd create agent --from agents/starter/morning-briefer.md
starmynd create workflow --from workflows/production/content-pipeline.yaml
starmynd create skill --from skills/research/deep-dive.md
starmynd create knowledge --from knowledge/internal/about-me.md
starmynd create rule --from rules/quality-standards.md
```

**Arguments:**
- `<type>` (required): Entity type (agent, workflow, skill, rule, knowledge)

**Flags:**
- `--from <path>` (required): YAML or markdown file to create from

**What it does:**
1. Parses the file (YAML frontmatter for .md, direct parse for .yaml)
2. Sets the entity type to the specified type argument
3. Validates locally against schema rules
4. Pushes to StarMynd via `POST /api/cli/push`

This is a convenience wrapper around `push` for single-entity creation.

## list

List entities by type.

```bash
starmynd list agents
starmynd list workflows
starmynd list skills
starmynd list knowledge
starmynd list rules
starmynd list catalogs

# Filter by status
starmynd list agents --status active
starmynd list workflows --status draft
```

**Arguments:**
- `<type>` (required): Plural entity type (agents, workflows, skills, rules, knowledge, catalogs)

**Flags:**
- `--status <status>` (optional): Filter by status (active, draft, archived)

**Output:**
```
agents (12):

  morning-briefer - Morning Briefer [active]
    Your daily priority briefing agent
    tags: starter, daily

  researcher - Deep Researcher [active]
    tags: starter, research
```

## get

Get a single entity by type and slug, output as YAML or JSON.

```bash
# YAML output (default)
starmynd get agent morning-briefer

# JSON output
starmynd get workflow daily-briefing --format json
```

**Arguments:**
- `<type>` (required): Entity type (agent, workflow, skill, rule, knowledge)
- `<name>` (required): Entity slug

**Flags:**
- `--format <format>` (optional): Output format, yaml or json (default: yaml)

## validate

Validate local entity files against StarMynd schemas.

```bash
# Validate everything in current directory
starmynd validate

# Validate specific file or directory
starmynd validate agents/
starmynd validate agents/starter/morning-briefer.md

# Also check against remote API schemas
starmynd validate agents/ --remote
```

**Arguments:**
- `[path]` (optional): File or directory to validate (default: current directory)

**Flags:**
- `--remote`: Also validate against the remote API (not just local schemas)

**What it does:**
1. Scans for .yaml, .yml, .md files
2. Parses each file (reports parse errors for malformed frontmatter)
3. Validates against local schema rules (slug, title, type, status, tags, components)
4. If `--remote`, sends to `POST /api/cli/validate` for server-side validation
5. Reports all errors with field-level detail

**Validation rules:**
- `slug`: lowercase alphanumeric, hyphens/underscores, starts with letter/number, max 128 chars
- `title`: required, max 255 chars
- `type`: one of agent, workflow, skill, rule, knowledge
- `status`: one of active, draft, archived, disabled (default: active)
- `tags`: max 50 tags, each max 64 chars
- `content`: max 500,000 chars
- `components.component_type`: one of persona, soul, instructions, technique, patterns, context, guidelines, policy, checklist, output_format, quality_standards, examples, sql_queries, custom
- `components.content`: required for each component

**Output (success):**
```
All 15 file(s) are valid.
```

**Output (errors):**
```
Validation failed: 3 error(s)

Parse errors:
  agents/broken.md: No YAML frontmatter found

Schema errors:
  agent/morning-briefer: slug - Slug must be lowercase alphanumeric
  workflow/pipeline: components[0].component_type - Invalid component_type
```

## preview

Preview an HTML component in the browser.

```bash
starmynd preview data/html-library/email/hero-section.html
starmynd preview data/html-library/email/hero-section.html --responsive
```

**Arguments:**
- `<file>` (required): HTML file to preview

**Flags:**
- `--responsive`: Show at 600px (desktop) and 375px (mobile) side by side

## init

Initialize a StarMynd workspace connection.

```bash
# Interactive (prompts for slug + API key)
starmynd init

# Non-interactive
starmynd init --slug my-workspace --api-key sk-your-key

# Custom endpoint
starmynd init --slug my-workspace --endpoint https://staging.starmynd.com
```

**Flags:**
- `--slug <slug>` (optional): Workspace slug (prompted if not provided)
- `--api-key <key>` (optional): API key (prompted if not provided, Enter for OAuth)
- `--endpoint <url>` (optional): API endpoint (default: https://app.starmynd.com)

**What it does:**
1. Prompts for workspace slug and API key (if not provided via flags)
2. Verifies API key against `/api/cli/auth/status`
3. Saves credentials to `~/.starmynd/credentials.json`
4. Creates `.starmynd/config.yaml` with workspace details
5. Runs an initial `starmynd pull` to populate `.starmynd/GUIDE.md`
6. Shows the welcome screen

**After init, your workspace has:**
```
.starmynd/
  config.yaml    # workspace_id, workspace_slug, api_endpoint, last_pull
  GUIDE.md       # Auto-generated entity summary
  agents/        # Pulled entity YAML files
  workflows/
  namespaces/
  governance/
```

## status

Show workspace connection health and entity counts.

```bash
starmynd status
```

**Output:**
```
StarMynd Workspace Status
------------------------------

Connection
  API ...... https://app.starmynd.com .... OK
  Auth ..... OAuth (you@example.com) .... valid

Cache
  Last pull: 2026-04-16T10:00:00Z (2h ago)

Entities
  Agents .............. 12
  Workflows ........... 5
  Skills .............. 8
  Rules ............... 3
  Knowledge ........... 3 namespaces (1,200 nodes)

Run 'starmynd diff' for local changes.
```

**Checks:**
- API reachability (calls pull with empty filter)
- Auth status (API key or OAuth token validity, expiry)
- Cache freshness (time since last pull, yellow if > 24h)
- Remote entity counts by type and namespace node totals

## Error Handling

| Error | Cause | Fix |
|-------|-------|-----|
| "Not found: type/slug" | Entity doesn't exist | Check slug spelling, run `starmynd list` |
| "Workspace slug is required" | No slug provided to init | Provide slug via flag or interactive prompt |
| "Invalid API key" | Key is wrong or expired | Generate new key in Settings > API Keys |
| "Pull failed" | Auth or network issue | Check `starmynd auth status` |
