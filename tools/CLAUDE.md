---
title: "StarMynd CLI Tools"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, cli, reference]
slug: tools-claude-md
---

# StarMynd CLI Tools

These are the tools available via the StarMynd CLI (`@starmynd1/cli`).

The CLI is the primary interface for syncing your local workspace with StarMynd. All entity management (agents, workflows, skills, knowledge) flows through these commands.

## CLI Commands

| Command | Docs | Purpose |
|---------|------|---------|
| `starmynd auth` | [cli/auth.md](cli/auth.md) | Login, logout, status, switch workspace |
| `starmynd pull` | [cli/sync.md](cli/sync.md) | Download workspace state to .starmynd/ |
| `starmynd push` | [cli/sync.md](cli/sync.md) | Upload local entities to StarMynd |
| `starmynd diff` | [cli/sync.md](cli/sync.md) | Compare local vs remote entity hashes |
| `starmynd kb` | [cli/knowledge-base.md](cli/knowledge-base.md) | Upload, export, preview, diff KB nodes |
| `starmynd create` | [cli/entities.md](cli/entities.md) | Create entity from YAML/markdown file |
| `starmynd list` | [cli/entities.md](cli/entities.md) | List entities by type |
| `starmynd get` | [cli/entities.md](cli/entities.md) | Get single entity as YAML/JSON |
| `starmynd validate` | [cli/entities.md](cli/entities.md) | Validate files against schemas |
| `starmynd preview` | [cli/entities.md](cli/entities.md) | Preview HTML component in browser |
| `starmynd init` | [cli/entities.md](cli/entities.md) | Initialize workspace connection |
| `starmynd status` | [cli/entities.md](cli/entities.md) | Connection health and entity counts |

## API Endpoints

| Endpoint | Docs | Purpose |
|----------|------|---------|
| `POST /api/cli/pull` | [api/pull-endpoint.md](api/pull-endpoint.md) | Full workspace state serialization |
| `POST /api/cli/push` | [api/push-endpoint.md](api/push-endpoint.md) | Batch entity create/update |
| `POST /api/cli/validate` | [api/push-endpoint.md](api/push-endpoint.md) | Schema validation without writing |
| `GET /api/cli/diff` | [api/pull-endpoint.md](api/pull-endpoint.md) | Entity hash comparison |
| `POST /api/knowledge/upload` | [api/knowledge-upload.md](api/knowledge-upload.md) | Bulk KB node creation |
| `GET /api/knowledge/export` | [api/knowledge-export.md](api/knowledge-export.md) | Namespace ZIP export |

## Workspace Configuration

| File | Purpose |
|------|---------|
| `~/.starmynd/credentials.json` | Global auth credentials (API key or OAuth token) |
| `.starmynd/config.yaml` | Local workspace connection (slug, endpoint, last pull) |
| `.starmynd/GUIDE.md` | Auto-generated workspace state (regenerated on pull) |
| [connections.json](connections.json) | Data connection config template |

## Quick Start

```bash
npm install -g @starmynd1/cli
starmynd init                    # Connect to workspace
starmynd pull                    # Download workspace state
starmynd validate agents/        # Validate local files
starmynd push agents/            # Upload to StarMynd
starmynd status                  # Check connection health
```
