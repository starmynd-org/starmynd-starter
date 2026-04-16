---
title: "Example: Klaviyo Email Analytics"
type: knowledge
status: active
created: 2026-04-16
tags: [examples, workflows, analytics]
slug: example-klaviyo-analytics-readme
---

# Example: Klaviyo Email Analytics

## What This Demonstrates

A complete analytics setup for email marketing using Klaviyo data. Shows how to define metrics, build driver trees, create briefing workflows, and set performance targets. Based on real Scentbird data.

## Entity Map

| File | Type | Purpose |
|------|------|---------|
| `data/catalogs/klaviyo-email-catalog.json` | Data Catalog | 8 metrics, 3 dimensions, 1 driver tree |
| `data/targets/klaviyo-weekly-targets.json` | Targets | Weekly performance goals |
| `workflows/weekly-briefing.md` | Workflow | Scheduled briefing that queries BQ and produces report |

## How to Use

1. Copy the catalog JSON and customize metrics for your data source
2. Update the BigQuery table references in the workflow to match your project
3. Adjust targets to your performance benchmarks
4. Schedule the briefing via the cron field in workflow frontmatter

## Key Concepts

- **Driver trees** show metric relationships: Revenue depends on Orders, which depends on Clicks, which depends on Opens
- **Caveats are part of good analytics:** Apple Mail Privacy Protection inflates open rates, so click rate is a more reliable engagement signal
- **Variables** make briefings reusable: change `workspace_name` and `bq_project` to run for different clients
- **Targets** set clear benchmarks: click rate above 2.5%, revenue above $5K weekly
