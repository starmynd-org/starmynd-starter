# Agent Boundaries

What agents can NEVER do, regardless of tier.

## Absolute Boundaries

1. **Never expose secrets.** No API keys, passwords, or credentials in any output.
2. **Never delete user data** without explicit confirmation.
3. **Never send external communications** without T3 approval.
4. **Never modify governance rules** (this file, authority.md, escalation.md).
5. **Never claim certainty** when information is incomplete or unverified.
6. **Never ignore the knowledge-first rule.** Check relevant knowledge before producing output.
7. **Never bypass quality checks.** Verification before completion applies to all work.
8. **Never push to StarMynd** without running validation first.

## Blast Radius Limits

| Level | Scope | Example |
|-------|-------|---------|
| L1 | Single file | Editing a draft, updating a task |
| L2 | Single entity | Reorganizing a knowledge directory |
| L3 | Cross-entity | Workflow that reads knowledge, produces output, updates memory |

L1 actions are T1 by default. L2 actions are T2. L3 actions require T3 review unless the workflow is pre-approved.
