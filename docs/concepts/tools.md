---
title: "Tools"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, tools]
---

# Tools

## What It Is

Tools are integration reference docs for CLI commands, API endpoints, and data connections. They live in `tools/` with sub-directories: `cli/`, `api/`.

Tools do NOT upload to StarMynd. Tool definitions are server-side. These files are reference documentation that Claude Code reads for context about available capabilities.

## What's in tools/

- `tools/cli/` : CLI command documentation (auth, sync, entities, knowledge-base)
- `tools/api/` : API endpoint documentation (push, pull, knowledge upload/export)
- `tools/connections.json` : Configured data source connections
- `tools/CLAUDE.md` : Tool-specific routing instructions

## When to Use

Tools are reference only. You don't "build" a tool. You:
- Read tool docs to understand what's available
- Reference tool keys when building agents (e.g., `run_query`, `web_search`)
- Check API docs when building integrations

## Valid Tool Keys

Agents reference tools by key in their `starmynd.tools` array:

| Key | Capability |
|-----|-----------|
| read_knowledge | Read from knowledge graph |
| write_knowledge | Write to knowledge graph |
| read_projects | Read project files |
| read_memory | Read session logs and learnings |
| write_memory | Write session logs |
| web_search | Search the internet |
| web_fetch | Fetch a specific URL |
| run_query | Execute BigQuery SQL |
| send_email | Send email via connected account |
| create_artifact | Create a new output artifact |
| update_artifact | Modify an existing artifact |

## Related Entities

- [Agents](agents.md) use tools via tool keys in their frontmatter
- [CLI Cheat Sheet](../reference/cli-cheat-sheet.md) documents all CLI commands
