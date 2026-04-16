---
title: "Data Catalogs"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, data-catalogs]
---

# Data Catalogs

## What It Is

Data catalogs are JSON definitions of what can be measured: metrics, dimensions, driver trees, and targets. They live in `data/` with three sub-types:
- `data/catalogs/` : metric and dimension definitions
- `data/html-library/` : visual KB components (covered in [Knowledge Graphs](knowledge-graphs.md))
- `data/targets/` : goals and benchmarks linked to catalogs

Catalogs power KYN dashboards (interactive metric exploration) and briefing workflows (scheduled reports).

## When to Use

- You have data to analyze and need consistent metric definitions
- You want driver tree decomposition (Revenue = Orders x AOV)
- You're building briefing workflows that query data
- You need to set measurable goals with targets

## Key Components

**Metrics:** What to measure. Each has: key, label, format (number/currency/percent/duration), polarity (positive_good/negative_good/neutral), aggregation (sum/avg/min/max/count/last).

**Dimensions:** How to slice. Each has: key, label, type (categorical/temporal/numeric), optional enum values.

**Driver trees:** How metrics decompose hierarchically. Shows relationships like: Revenue = Orders x AOV, where Orders = Sessions x Conversion Rate.

**Targets:** Goals linked to catalog metrics. Separate JSON file with period (daily/weekly/monthly) and direction (above/below/between).

## Common Mistakes

- Metrics without descriptions (other agents can't understand what they measure)
- Inconsistent aggregation: using "sum" for a ratio metric like conversion rate
- No driver tree: flat list of metrics with no relationships
- Mixing metric definitions with prose explanations (use knowledge for prose)

## Example

An email marketing catalog with metrics (sent, opens, clicks, revenue, click_rate), dimensions (date, campaign, type), and a driver tree showing the email funnel from sent to revenue.

## Related Entities

- [Briefings](briefings.md) query catalog-defined metrics
- [Knowledge](knowledge-graphs.md) complements catalogs: catalogs define WHAT to measure, knowledge explains WHY
- [Outputs](outputs.md) include reports generated from catalog data
