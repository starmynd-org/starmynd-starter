---
title: "Rules"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, rules]
---

# Rules

## What It Is

Rules are auto-loaded governance files in `.claude/rules/` that are always active during every session. They set boundaries, quality standards, and domain-specific constraints. Claude Code loads them automatically from the rules directory.

Rules do NOT upload to StarMynd (local governance; StarMynd has its own rule system).

## Categories

| Category | Location | Purpose |
|----------|----------|---------|
| Style | `.claude/rules/style/` | Output quality, tone, formatting |
| Governance | `.claude/rules/governance/` | Authority tiers T1-T4 |
| Domains | `.claude/rules/domains/` | Per-domain constraints |
| Safety | `.claude/rules/safety/` | No secrets, no destructive, file hygiene |
| StarMynd | `.claude/rules/starmynd/` | Entity schemas, naming, upload rules, conformance |

## Governance Tiers

| Tier | Authority | Examples |
|------|-----------|---------|
| T1 Autonomous | Act freely | Formatting, research, drafting, knowledge maintenance |
| T2 Constrained | Act within rules | Content publication (follow brand rules), reporting |
| T3 Recommend Only | Propose, don't act | External communication, financial decisions, strategy |
| T4 Escalate | Stop and ask | Rule violations, novel situations, conflicting priorities |

## When to Use

Rules are set-and-forget governance. You create them once, and they apply to every session. Use rules for:
- Quality standards that should always apply
- Safety constraints that must never be violated
- Domain-specific restrictions (e.g., finance requires human approval)
- StarMynd schema compliance

## Common Mistakes

- Rules that conflict with each other (check for contradictions)
- Overly specific rules (if it only applies in one scenario, it's not a rule)
- Rules that should be knowledge (strategy docs belong in knowledge, not rules)
- Vague rules ("be careful") with no actionable guidance

## Related Entities

Rules govern all other entity types. They're the foundation layer.
