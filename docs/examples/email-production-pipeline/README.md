---
title: "Example: Email Production Pipeline"
type: knowledge
status: active
created: 2026-04-16
tags: [examples, workflows, email]
slug: example-email-pipeline-readme
---

# Example: Email Production Pipeline

## What This Demonstrates

A complete email production system for a fragrance brand (Drift by Scentbird). This example shows 5 entity types working together in a real production pipeline.

**Entities used:**
- **Agents (2):** Email copywriter and HTML assembler
- **Workflow (1):** 4-step production pipeline
- **Knowledge (2):** Brand voice guide and product catalog

## The Pipeline

1. **Research audience:** Agent reads knowledge about the target segment and recent campaign data
2. **Write copy:** Email copywriter produces subject line, preheader, and body sections using brand voice knowledge
3. **Assemble HTML:** HTML assembler picks visual components from `data/html-library/`, fills placeholder tokens with copy
4. **QA review:** Quality agent checks links, rendering, brand compliance, and deliverability

## How to Use This Example

1. Copy these files into your own workspace and customize
2. Replace Drift brand context with your own in `knowledge/`
3. Update product information in `knowledge/product-catalog.md`
4. Adjust the workflow steps to match your review process
5. Build your own HTML components in `data/html-library/`

## Entity Map

| File | Type | Purpose |
|------|------|---------|
| `agents/email-copywriter.md` | Agent | Writes email copy matching brand voice |
| `agents/html-assembler.md` | Agent | Assembles HTML from components + copy |
| `workflows/email-pipeline.md` | Workflow | Orchestrates the 4-step pipeline |
| `knowledge/brand-voice.md` | Knowledge | Drift's tone, vocabulary, visual language |
| `knowledge/product-catalog.md` | Knowledge | Product range for the copywriter |

## Key Concepts Demonstrated

- **Knowledge-First Rule:** Agents read brand voice before writing
- **Visual KB integration:** HTML assembler uses components from `data/html-library/`
- **Placeholder tokens:** Copy maps to `{{TOKEN_NAME}}` in HTML components
- **Workflow data flow:** Each step's output feeds the next step's input
- **Error handling:** Research step uses `on_failure: skip` (optional enrichment), copy step uses `on_failure: stop` (critical)
