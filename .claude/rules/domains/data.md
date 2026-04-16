# Data Domain Rules

Rules for data analysis, metrics, and dashboards.

## Data Integrity

- Never modify source data
- Document all transformations
- Use `data/catalogs/` for metric definitions
- Validate data before analysis (null checks, range checks, outlier detection)

## Catalog Standards

Every metric in a catalog must define:
- `key`: Unique metric identifier
- `label`: Human-readable name
- `format`: number, currency, percent, or duration
- `polarity`: positive_good, negative_good, or neutral
- `aggregation`: sum, avg, min, max, count, or last

## Reporting Standards

- Start every report with an executive summary
- Use tables and charts, not prose, for data presentation
- Compare against targets when available (`data/targets/`)
- State sample size, time range, and any filters applied

## HTML Report Templates

When producing visual reports:
1. Check `data/html-library/reports/` for existing templates
2. Use placeholder tokens for dynamic data
3. Include responsive CSS for mobile viewing
