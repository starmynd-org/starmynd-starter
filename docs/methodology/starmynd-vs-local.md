---
title: "StarMynd vs Local: What Uploads and What Stays"
type: knowledge
status: active
created: 2026-04-16
tags: [methodology, comparison, architecture]
---

# StarMynd vs Local: What Uploads and What Stays

Your local workspace is the **development environment**. StarMynd is the **production platform**. You build and test locally with Claude Code, then push validated entities to StarMynd where they become live.

Think of it like git: local repo for development, remote for production.

---

## What Uploads to StarMynd

| Entity | Becomes in StarMynd | Why It Uploads |
|--------|---------------------|----------------|
| Agents | Workflow entities with agent prompts | Agents run on StarMynd's infrastructure |
| Workflows | Workflow YAML definitions | Workflows execute in the StarMynd runtime |
| Skills | KG playbook nodes | Skills become searchable in the knowledge graph |
| Knowledge (text) | KG text nodes in specified namespace | Knowledge feeds the AI assistant in StarMynd |
| Data catalogs | Dataset catalog JSONs | Catalogs power KYN dashboards and analysis |
| Data HTML library | KG visual nodes with html_content | Components render in StarMynd's preview and email builder |
| Data targets | Target/benchmark configs | Targets drive alerts and goal tracking |

---

## What Stays Local

| Entity | Why It Stays | Where It's Used |
|--------|-------------|-----------------|
| Commands | Local slash triggers for Claude Code | `.claude/commands/` |
| Rules | Local governance; StarMynd has its own rule system | `.claude/rules/` |
| Tools | Reference docs only; tool definitions are server-side | `tools/` |
| Outputs | Local production artifacts you own and control | `outputs/` |
| Memory | Local session logs and institutional knowledge | `memory/` |

---

## Partial Upload: Projects

Project metadata uploads (name, description, status). Local planning files (PLAN.md, TASKS.md, STATUS.md) stay local. StarMynd shows project status in the dashboard, but granular planning remains in your workspace.

---

## The Push Workflow

1. **Build** entities locally (agents, workflows, knowledge, data)
2. **Validate:** `starmynd validate .` checks all schemas
3. **Dry run:** `starmynd push path/ --dry-run` previews what would change
4. **Push:** `starmynd push path/` uploads validated entities
5. **Verify:** `starmynd pull` refreshes local state, `starmynd diff` confirms sync

Or use the slash command shortcuts:
- `/validate` runs `starmynd validate .`
- `/push` runs dry-run first, then push

---

## When to Push

Push after:
- Building or significantly updating an entity
- Testing locally and confirming the entity works correctly
- Before sharing with team members who use StarMynd directly
- After filling in knowledge files that agents in StarMynd should read

No push needed for:
- Outputs (local artifacts)
- Memory (session logs)
- Commands (Claude Code specific)
- Rules (local governance)
- Tools (reference docs)

---

## Common Questions

**Q: If I edit a knowledge file locally, does StarMynd auto-update?**
No. You must push explicitly. Local edits stay local until you `starmynd push`.

**Q: If someone edits in StarMynd's UI, do I get those changes?**
Run `starmynd pull` to download the latest state. Use `starmynd diff` to see what changed.

**Q: Can I work entirely locally without StarMynd?**
Yes. The local workspace is fully functional with Claude Code. StarMynd adds: web UI, team collaboration, KYN dashboards, Librarian chat, scheduled workflows, and visual KB rendering.

**Q: What happens if local and remote conflict?**
`starmynd diff` shows the differences. You choose which version to keep. Push overwrites remote with local. Pull overwrites local with remote.

---

See also: [Connect to StarMynd](../guides/connect-to-starmynd.md) for the setup guide, [CLI Cheat Sheet](../reference/cli-cheat-sheet.md) for commands.
