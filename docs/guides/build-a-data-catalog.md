---
title: "Build a Data Catalog"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, data-catalogs]
---

# Build a Data Catalog

Define metrics, dimensions, and driver trees as structured JSON. Catalogs power KYN dashboards and briefing workflows.

---

## Prerequisites

- A data source with measurable metrics
- Understanding of how you want to slice and decompose the data

## What Catalogs Do

Catalogs answer: "What can be measured, and how?"

- **Metrics** define what to measure (revenue, orders, click rate)
- **Dimensions** define how to slice (by date, channel, campaign)
- **Driver trees** define how metrics decompose (Revenue = Orders x AOV)

## Steps

### 1. Create the JSON File

Add a new file in `data/catalogs/`:

```json
{
  "catalog_id": "ecommerce-performance",
  "name": "E-Commerce Performance",
  "description": "Core e-commerce metrics for revenue and conversion analysis",
  "namespace": "workspace-default",
  "metrics": [
    {
      "key": "revenue",
      "label": "Revenue",
      "format": "currency",
      "polarity": "positive_good",
      "aggregation": "sum",
      "description": "Total gross revenue from all orders"
    },
    {
      "key": "orders",
      "label": "Orders",
      "format": "number",
      "polarity": "positive_good",
      "aggregation": "sum",
      "description": "Total number of orders placed"
    },
    {
      "key": "aov",
      "label": "Average Order Value",
      "format": "currency",
      "polarity": "positive_good",
      "aggregation": "avg",
      "description": "Average revenue per order"
    },
    {
      "key": "conversion_rate",
      "label": "Conversion Rate",
      "format": "percent",
      "polarity": "positive_good",
      "aggregation": "avg",
      "description": "Percentage of sessions that result in an order"
    }
  ],
  "dimensions": [
    {
      "key": "date",
      "label": "Date",
      "type": "temporal"
    },
    {
      "key": "channel",
      "label": "Marketing Channel",
      "type": "categorical",
      "values": ["organic", "paid_search", "paid_social", "email", "direct", "referral"]
    }
  ]
}
```

### 2. Define Metrics

Each metric needs:

| Field | Required | Options |
|-------|----------|---------|
| key | Yes | snake_case identifier |
| label | Yes | Human-readable name |
| format | Yes | number, currency, percent, duration |
| polarity | Yes | positive_good, negative_good, neutral |
| aggregation | Yes | sum, avg, min, max, count, last |
| description | Yes | What this metric measures |

**Format** determines display: currency adds $, percent adds %, duration formats as time.

**Polarity** determines color coding: positive_good means "up is green." For metrics like bounce rate, use negative_good ("down is green").

**Aggregation** defines how to combine values: sum for additive metrics (revenue), avg for ratios (conversion rate).

### 3. Define Dimensions

Dimensions define how to slice metrics:

| Field | Required | Options |
|-------|----------|---------|
| key | Yes | snake_case identifier |
| label | Yes | Human-readable name |
| type | Yes | categorical, temporal, numeric |
| values | No | Enum values for categorical |

### 4. Add Driver Trees (Optional)

Driver trees show how metrics decompose hierarchically:

```json
{
  "driver_trees": [
    {
      "id": "revenue-decomposition",
      "name": "Revenue Decomposition",
      "description": "How revenue breaks down into component metrics",
      "nodes": [
        { "metric_key": "revenue", "children": ["orders", "aov"] },
        { "metric_key": "orders", "children": ["sessions", "conversion_rate"] }
      ]
    }
  ]
}
```

This defines: Revenue = Orders x AOV, and Orders = Sessions x Conversion Rate.

### 5. Set Targets (Optional)

Create a separate file in `data/targets/` linked to your catalog:

```json
{
  "target_id": "ecommerce-monthly",
  "name": "Monthly E-Commerce Targets",
  "catalog_id": "ecommerce-performance",
  "period": "monthly",
  "targets": [
    { "metric_key": "revenue", "value": 50000, "direction": "above" },
    { "metric_key": "conversion_rate", "value": 3.0, "direction": "above" },
    { "metric_key": "aov", "value": 45, "direction": "above" }
  ]
}
```

### 6. Validate and Push

```bash
starmynd validate data/catalogs/
starmynd push data/catalogs/
starmynd push data/targets/
```

---

## Verification

- All metric keys are unique within the catalog
- Driver tree references valid metric keys
- Targets reference valid metric keys from the linked catalog
- `starmynd validate` passes

---

## Next Steps

- Build a briefing that queries these metrics: [Build a Briefing](build-a-briefing.md)
- See a complete analytics example: [Klaviyo Analytics](../examples/klaviyo-analytics/)
