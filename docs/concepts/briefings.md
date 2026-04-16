---
title: "Briefings"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, briefings]
---

# Briefings

## What It Is

Briefings are scheduled workflows that query data sources and produce analysis artifacts. A briefing is a workflow with three specific traits: trigger is scheduled, steps use data query tools, and the output is an executive report.

They live in `workflows/operations/` alongside other recurring processes.

## When to Use

- You want a recurring report (weekly performance, monthly review)
- You need automated data analysis on a schedule
- You want to monitor health metrics or KPIs
- Any analysis that should happen without manual triggering

## The Standard Pattern

```
Pull current metrics
    |
    v
Compare to prior period (WoW, MoM)
    |
    v
Identify top/bottom performers
    |
    v
Synthesize executive summary with recommendations
```

## Anatomy of a Good Briefing

- **Comparison period:** always compare (this week vs last week, this month vs last month)
- **Actionable recommendations:** not just numbers, but what to do about them
- **Caveats noted:** data quality issues, known limitations (e.g., Apple MPP inflates open rates)
- **Variables for reusability:** workspace_name, bq_project, lookback_days
- **Formatted output:** structured report, not raw data dumps

## Common Mistakes

- Raw data dump with no analysis (just numbers, no insight)
- No comparison period (can't tell if metrics are good or bad without context)
- No recommendations (tells you what happened but not what to do)
- Hardcoded client names (can't reuse for other workspaces)

## The Synthesis Step

The final step is key. It takes all the data from previous steps and produces:
- Executive summary (2-3 sentences with the main takeaway)
- Comparison table (current vs prior with change arrows)
- Top performers (why they worked)
- Underperformers (opportunities to improve)
- 3 actionable recommendations

## Example

A Klaviyo Weekly Performance Briefing: runs Monday 9am, queries 7 days of email metrics from BigQuery, compares WoW, ranks campaigns by revenue and engagement, produces an executive briefing. See [Klaviyo Analytics example](../examples/klaviyo-analytics/).

## Related Entities

- [Workflows](workflows.md) are the parent type (briefings are a specific workflow pattern)
- [Data Catalogs](data-catalogs.md) define the metrics briefings query
- [Outputs](outputs.md) store the generated reports
