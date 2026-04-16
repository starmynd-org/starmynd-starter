---
title: "Placeholder Token System"
type: knowledge
status: active
created: 2026-04-16
tags: [reference, templates, tokens]
---

# Placeholder Token System

The `{{TOKEN}}` system for HTML visual KB components.

---

## Syntax Rules

- **Format:** `{{TOKEN_NAME}}`
- Double curly braces, UPPER_SNAKE_CASE inside
- Every token in the HTML must be listed in the `placeholders` array in the YAML comment
- Every token in the `placeholders` array must appear at least once in the HTML
- `starmynd validate` checks token consistency automatically

---

## Common Tokens by Component Type

### Email Components

| Token | Purpose |
|-------|---------|
| `{{SUBJECT_LINE}}` | Email subject line |
| `{{PREHEADER}}` | Preview text in inbox |
| `{{HERO_IMAGE}}` | Main hero image URL |
| `{{HEADLINE}}` | Primary headline text |
| `{{BODY_COPY}}` | Main body text |
| `{{CTA_TEXT}}` | Button text |
| `{{CTA_URL}}` | Button destination URL |
| `{{PRODUCT_NAME}}` | Product display name |
| `{{PRODUCT_IMAGE}}` | Product image URL |
| `{{PRICE}}` | Product price |
| `{{BRAND_COLOR}}` | Primary brand color (hex) |
| `{{LOGO_URL}}` | Brand logo image URL |

### Report Components

| Token | Purpose |
|-------|---------|
| `{{REPORT_TITLE}}` | Report title |
| `{{PERIOD}}` | Date range or period label |
| `{{METRIC_VALUE}}` | Primary metric value |
| `{{CHANGE_PERCENT}}` | Period-over-period change |
| `{{CHART_DATA}}` | Serialized chart data |

### Dashboard Components

| Token | Purpose |
|-------|---------|
| `{{KPI_LABEL}}` | KPI display name |
| `{{KPI_VALUE}}` | Current KPI value |
| `{{KPI_TREND}}` | Trend direction (up/down/flat) |
| `{{KPI_CHANGE}}` | Change value or percentage |

---

## Preview

Preview HTML components with placeholder values filled in:

```bash
starmynd preview data/html-library/email/hero-section.html
starmynd preview data/html-library/email/hero-section.html --responsive
```

The preview command replaces tokens with sample values so you can see the rendered output across device sizes.

---

## Example

```html
<!--
title: Product Feature Card
component_type: section
render_mode: visual
namespace: workspace-default
tags: [email, product, ecommerce]
placeholders: [PRODUCT_NAME, PRODUCT_IMAGE, PRICE, CTA_URL, CTA_TEXT]
-->

<table width="100%" cellpadding="0" cellspacing="0">
  <tr>
    <td style="padding: 20px; text-align: center;">
      <img src="{{PRODUCT_IMAGE}}" alt="{{PRODUCT_NAME}}" style="max-width: 280px;" />
      <h3 style="font-family: Arial, sans-serif; font-size: 18px;">{{PRODUCT_NAME}}</h3>
      <p style="font-family: Arial, sans-serif; font-size: 16px; color: #333;">{{PRICE}}</p>
      <a href="{{CTA_URL}}" style="display: inline-block; padding: 12px 24px;
         background: #000; color: #fff; text-decoration: none;">{{CTA_TEXT}}</a>
    </td>
  </tr>
</table>
```

Note: every `{{TOKEN}}` in the HTML (PRODUCT_NAME, PRODUCT_IMAGE, PRICE, CTA_URL, CTA_TEXT) matches the `placeholders` list in the comment. Validation confirms this match.
