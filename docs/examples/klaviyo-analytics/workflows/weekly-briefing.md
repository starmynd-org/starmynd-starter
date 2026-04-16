---
title: Klaviyo Weekly Performance Briefing
type: workflow
status: active
created: 2026-04-16
tags: [klaviyo, briefing, weekly, email-marketing]
starmynd:
  entity_type: workflow
  trigger: scheduled
  schedule: "0 9 * * 1"
  variables:
    - name: workspace_name
      description: "Client/workspace name for report headers"
    - name: bq_project
      description: "BigQuery project ID (e.g., starmynd-clientname)"
    - name: lookback_days
      description: "Number of days to analyze (default 7)"
  steps:
    - name: pull-current-metrics
      agent: data-analyst
      action: "Query BigQuery for current and prior period email metrics"
      timeout_minutes: 5
      inputs: [bq_project, lookback_days]
      outputs: [current_period, prior_period]
      on_failure: stop
    - name: campaign-rankings
      agent: data-analyst
      action: "Identify top 5 and bottom 5 campaigns by revenue and engagement"
      timeout_minutes: 5
      inputs: [bq_project, lookback_days]
      outputs: [top_campaigns, bottom_campaigns, total_campaigns]
      on_failure: skip
    - name: executive-summary
      agent: strategist
      action: "Synthesize all data into weekly executive briefing with actionable recommendations"
      timeout_minutes: 10
      inputs: [current_period, prior_period, top_campaigns, bottom_campaigns]
      outputs: [briefing_report]
      on_failure: stop
---

## Overview

Weekly email marketing performance briefing. Runs every Monday at 9am. Queries the last 7 days of Klaviyo data from BigQuery, compares week-over-week, identifies top/bottom campaigns, and generates an executive summary.

## Step Details

### 1. Pull Current Metrics

Queries aggregate metrics across current and prior 7-day periods:

```sql
-- Current period
SELECT
  SUM(sent) AS total_sent,
  SUM(opens) AS total_opens,
  SUM(clicks) AS total_clicks,
  SUM(revenue) AS total_revenue,
  SUM(orders) AS total_orders,
  SAFE_DIVIDE(SUM(opens), SUM(sent)) AS avg_open_rate,
  SAFE_DIVIDE(SUM(clicks), SUM(sent)) AS avg_click_rate,
  SAFE_DIVIDE(SUM(revenue), SUM(sent)) AS revenue_per_send,
  MIN(date) AS period_start,
  MAX(date) AS period_end
FROM `{{bq_project}}.gold_klaviyo.kyn_email_channel_performance`
WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL {{lookback_days}} DAY)
```

Same query offset by one period for WoW comparison.

### 2. Campaign Rankings

Identifies top and bottom performers (minimum 100 sends):

```sql
SELECT
  campaign,
  klaviyo_type AS type,
  SUM(sent) AS total_sent,
  SUM(clicks) AS total_clicks,
  SUM(revenue) AS total_revenue,
  SAFE_DIVIDE(SUM(clicks), SUM(sent)) AS click_rate
FROM `{{bq_project}}.gold_klaviyo.kyn_email_channel_performance`
WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL {{lookback_days}} DAY)
  AND campaign IS NOT NULL
GROUP BY campaign, klaviyo_type
HAVING SUM(sent) >= 100
ORDER BY total_revenue DESC
```

### 3. Executive Summary

Synthesizes all data into a formatted briefing:
- WoW comparison table with change arrows (up/down for >5% change)
- Top 5 campaigns by revenue with key metrics
- Bottom 5 by engagement (improvement opportunities)
- 3 actionable recommendations based on the data

## Caveats

- Open rates are inflated by Apple Mail Privacy Protection. Click rate is the primary engagement signal.
- Revenue attribution uses Klaviyo's last-touch model with a 5-day window.
- "Delivered" data may be unavailable. Rate calculations use "sent" as denominator.

## Output

Briefing saved to `outputs/reports/klaviyo-weekly-{date}.md`
