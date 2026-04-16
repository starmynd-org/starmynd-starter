---
title: "Build a Briefing"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, briefings, workflows]
---

# Build a Briefing

Build a scheduled analysis workflow that queries data, compares periods, and produces an executive report.

---

## Prerequisites

- A data source with queryable metrics (BigQuery, or other)
- A data catalog defining the metrics (see [Build a Data Catalog](build-a-data-catalog.md))

## What a Briefing Is

A briefing is a workflow with three characteristics:
1. **Trigger is scheduled** (runs on a cron schedule)
2. **Steps query data** (using the `run_bq_query` tool or similar)
3. **Output is an analysis report** (with comparison, trends, and recommendations)

The standard pattern:
```
Pull current metrics --> Compare to prior period --> Identify top/bottom performers --> Synthesize executive summary
```

## Steps

### 1. Define What Data to Query

Start with your data catalog. Which metrics matter for this briefing? Which dimensions should you slice by? What comparison period makes sense (WoW, MoM)?

### 2. Build the Workflow

Create a file in `workflows/operations/`:

```yaml
---
title: Weekly Performance Briefing
type: workflow
status: active
created: 2026-04-16
tags: [briefing, weekly, analytics]
starmynd:
  entity_type: workflow
  trigger: scheduled
  schedule: "0 9 * * 1"
  variables:
    - name: workspace_name
      description: "Client name for report headers"
    - name: bq_project
      description: "BigQuery project ID"
    - name: lookback_days
      description: "Days to analyze (default 7)"
  steps:
    - name: pull-metrics
      agent: data-analyst
      action: "Query current and prior period metrics from BigQuery"
      timeout_minutes: 5
      inputs: [bq_project, lookback_days]
      outputs: [current_period, prior_period]
      on_failure: stop
    - name: campaign-rankings
      agent: data-analyst
      action: "Identify top and bottom performing segments"
      timeout_minutes: 5
      inputs: [bq_project, lookback_days]
      outputs: [top_performers, bottom_performers]
      on_failure: skip
    - name: executive-summary
      agent: strategist
      action: "Synthesize all data into executive briefing with recommendations"
      timeout_minutes: 10
      inputs: [current_period, prior_period, top_performers, bottom_performers]
      outputs: [briefing_report]
      on_failure: stop
---
```

### 3. Write the SQL for Data Steps

Each data step includes SQL in the agent prompt:

```sql
-- Current period (last 7 days)
SELECT
  SUM(sent) AS total_sent,
  SUM(clicks) AS total_clicks,
  SUM(revenue) AS total_revenue,
  SAFE_DIVIDE(SUM(clicks), SUM(sent)) AS click_rate,
  MIN(date) AS period_start,
  MAX(date) AS period_end
FROM `{{bq_project}}.gold_klaviyo.email_performance`
WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL {{lookback_days}} DAY)
```

Run the same query offset by one period for comparison.

### 4. Design the Synthesis Step

The synthesis step is where the analyst's expertise lives. It combines all data into a formatted report with:

- **Executive summary:** 2-3 sentence overview with the key takeaway
- **Comparison table:** Current vs prior period with change arrows
- **Top performers:** Best campaigns/segments and why
- **Underperformers:** Opportunities to improve
- **Recommendations:** 3 actionable items based on the data
- **Caveats:** Data quality notes (e.g., Apple MPP inflates open rates)

### 5. Set the Schedule

Cron format in the `schedule` field:
- `"0 9 * * 1"` : Monday at 9am
- `"0 8 * * *"` : Daily at 8am
- `"0 9 1 * *"` : First of month at 9am

### 6. Use Variables for Reusability

Variables make one briefing template serve multiple clients. Change `workspace_name` and `bq_project` to run the same analysis for different data sources.

### 7. Validate and Push

```bash
starmynd validate workflows/operations/weekly-briefing.md
starmynd push workflows/operations/weekly-briefing.md
```

---

## Verification

Run the briefing manually first. Check:
- SQL queries return data
- Comparison math is correct (not comparing wrong periods)
- Synthesis step produces actionable recommendations, not just numbers
- Output is saved to `outputs/reports/`

---

## Next Steps

- Define the metrics your briefing queries: [Build a Data Catalog](build-a-data-catalog.md)
- See a complete briefing example: [Klaviyo Analytics](../examples/klaviyo-analytics/)
- Set performance targets: see the targets schema in [YAML Schemas](../reference/yaml-schemas.md)
