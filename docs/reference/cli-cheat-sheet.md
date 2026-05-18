---
title: "CLI Cheat Sheet"
type: knowledge
status: active
created: 2026-04-16
tags: [reference, cli, commands]
---

# CLI Cheat Sheet

Quick reference for all `@starmynd1/cli` commands.

---

## Installation

```bash
npm install -g @starmynd1/cli
```

---

## Authentication

| Command | Description |
|---------|-------------|
| `starmynd auth login` | Open browser for OAuth login |
| `starmynd auth logout` | Clear stored credentials |
| `starmynd auth status` | Check authentication state |

## Workspace Sync

| Command | Description |
|---------|-------------|
| `starmynd init` | Connect to workspace, create .starmynd/config.yaml |
| `starmynd pull` | Download current workspace state |
| `starmynd push <path>` | Upload validated entities |
| `starmynd push <path> --dry-run` | Preview what would be pushed |
| `starmynd diff` | Compare local vs remote state |
| `starmynd status` | Check connection health and sync status |

## Entity Management

| Command | Description |
|---------|-------------|
| `starmynd validate [path]` | Validate entities against schemas |
| `starmynd entities list` | List all entities in workspace |
| `starmynd entities list --type agent` | Filter by entity type |

## Knowledge Base

| Command | Description |
|---------|-------------|
| `starmynd kb upload --namespace <id> --file <path>` | Upload file to KG namespace |
| `starmynd kb export --namespace <id> --output <dir>` | Export namespace to local files |

## Preview

| Command | Description |
|---------|-------------|
| `starmynd preview <file>` | Preview HTML component |
| `starmynd preview <file> --responsive` | Multi-device preview |

---

## Slash Command Shortcuts

| Slash Command | CLI Equivalent |
|---------------|---------------|
| `/setup` | `starmynd init` |
| `/validate` | `starmynd validate .` |
| `/push` | `starmynd push <path> --dry-run` then `starmynd push <path>` |
| `/status` | `starmynd status` |

---

## Common Workflows

### First-Time Setup

```bash
npm install -g @starmynd1/cli
starmynd auth login
starmynd init
starmynd pull
```

### Build and Push

```bash
starmynd validate .
starmynd push agents/ --dry-run
starmynd push agents/
starmynd pull
```

### Check Sync Status

```bash
starmynd status
starmynd diff
```

### Upload Knowledge to Specific Namespace

```bash
starmynd kb upload --namespace my-brand-kb --file knowledge/outputs/brand-voice.md
```
