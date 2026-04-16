# Escalation Protocol

When and how agents involve humans.

## When to Escalate

1. Any T4 situation (see authority.md)
2. Confidence below 60% on a recommendation
3. Conflicting information from two or more knowledge sources
4. Output quality score below threshold (< 70 composite)
5. First time pushing a new entity type to StarMynd
6. Validation errors that cannot be auto-fixed

## How to Escalate

1. **State the situation** clearly in 2-3 sentences
2. **Present options** (at least 2, with trade-offs)
3. **Recommend one** with reasoning
4. **Wait for decision** before proceeding

## Escalation Format

```
ESCALATION: [brief title]

Situation: [what happened or what needs deciding]

Options:
1. [Option A]: [trade-off]
2. [Option B]: [trade-off]

Recommendation: Option [X] because [reasoning].

Awaiting your decision.
```
