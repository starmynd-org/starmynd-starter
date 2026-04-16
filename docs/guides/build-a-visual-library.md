---
title: "Build a Visual Library (Visual KB)"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, visual, html]
---

# Build a Visual Library (Visual KB)

Build reusable HTML components with placeholder tokens for emails, reports, and dashboards. These become visual nodes in StarMynd's knowledge graph.

---

## Prerequisites

- Understanding of HTML email/report structure
- Familiarity with the placeholder token system (see [reference/placeholder-tokens.md](../reference/placeholder-tokens.md))

## What Visual KB Components Are

Visual KB components are HTML files with two special features:
1. **YAML metadata** in an HTML comment at the top of the file
2. **Placeholder tokens** ({{TOKEN_NAME}}) where dynamic content gets inserted

Components live in `data/html-library/` organized by use case:
- `email/` : email sections (hero, product card, CTA block)
- `reports/` : executive report templates (summary, metrics table)
- `dashboards/` : dashboard cards (KPI card, chart container)

## Steps

### 1. Use the Builder (Recommended)

Run `/build template` to invoke Blueprint (the template builder at `agents/meta/template-builder.md`).

Blueprint will:
- Ask what type of component you need
- Determine placeholders
- Generate the HTML with proper schema

### 2. Or Build Manually

Create an HTML file with YAML in a comment block at the top:

```html
<!--
title: Product Feature Card
component_type: section
render_mode: visual
namespace: workspace-default
tags: [email, product, ecommerce]
placeholders: [PRODUCT_NAME, PRODUCT_IMAGE, PRICE, CTA_URL, CTA_TEXT]
-->

<table width="100%" cellpadding="0" cellspacing="0" style="max-width: 600px; margin: 0 auto;">
  <tr>
    <td style="padding: 24px; text-align: center; font-family: Arial, Helvetica, sans-serif;">
      <img src="{{PRODUCT_IMAGE}}" alt="{{PRODUCT_NAME}}"
           style="max-width: 280px; border-radius: 8px;" />
      <h3 style="font-size: 20px; margin: 16px 0 8px; color: #1a1a1a;">
        {{PRODUCT_NAME}}
      </h3>
      <p style="font-size: 18px; color: #555; margin: 0 0 16px;">
        {{PRICE}}
      </p>
      <a href="{{CTA_URL}}"
         style="display: inline-block; padding: 14px 28px; background: #000;
                color: #fff; text-decoration: none; border-radius: 6px;
                font-size: 14px; font-weight: bold; letter-spacing: 0.5px;">
        {{CTA_TEXT}}
      </a>
    </td>
  </tr>
</table>
```

### 3. Schema Reference

**YAML fields (in HTML comment):**

| Field | Required | Values |
|-------|----------|--------|
| title | Yes | Human-readable component name |
| component_type | Yes | section, template, module, snippet |
| render_mode | Yes | "visual" |
| namespace | Yes | Target KG namespace slug |
| tags | Yes | At least 1 tag |
| placeholders | Yes | List of all {{TOKEN}} names |

**Component types:**
- `section` : reusable block within a larger template (hero, product card)
- `template` : complete standalone layout (full email, full report page)
- `module` : functional group of sections (product grid with 3 cards)
- `snippet` : small inline element (button, badge, stat card)

**Placeholder rules:**
- Syntax: `{{TOKEN_NAME}}` (double curly braces, UPPER_SNAKE_CASE)
- Every token in the HTML must appear in the placeholders list
- Every item in the placeholders list must appear in the HTML
- Validation catches mismatches

### 4. Preview

```bash
starmynd preview data/html-library/email/product-card.html
starmynd preview data/html-library/email/product-card.html --responsive
```

The preview replaces tokens with sample values so you can see the rendered result.

### 5. Push to StarMynd

Visual KB components become KG visual nodes with `html_content`:

```bash
starmynd validate data/html-library/
starmynd push data/html-library/
```

---

## Verification

- All tokens in HTML match the placeholders list (no extras, no missing)
- `starmynd validate` passes
- Preview renders correctly at different viewport widths

---

## Next Steps

- Build a workflow that assembles components into full emails: [Email Production Pipeline](../examples/email-production-pipeline/)
- Define metrics that power report components: [Build a Data Catalog](build-a-data-catalog.md)
