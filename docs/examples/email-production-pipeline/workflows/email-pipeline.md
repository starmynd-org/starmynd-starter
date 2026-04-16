---
title: Drift Email Production Pipeline
type: workflow
status: active
created: 2026-04-16
tags: [email, production, drift]
starmynd:
  entity_type: workflow
  trigger: manual
  schedule: null
  variables:
    - name: campaign_type
      description: "Type of email: welcome, promotional, educational, retention"
    - name: product_focus
      description: "Specific product or collection to feature (optional)"
    - name: audience_segment
      description: "Target segment: all, new_subscribers, vip, lapsed"
  steps:
    - name: research-audience
      agent: researcher
      action: "Research the target audience segment and recent campaign performance for context"
      timeout_minutes: 8
      inputs: [audience_segment, campaign_type]
      outputs: [audience_brief, recent_performance]
      on_failure: skip
    - name: write-copy
      agent: email-copywriter
      action: "Write email copy using brand voice, product knowledge, and audience research"
      timeout_minutes: 12
      inputs: [audience_brief, campaign_type, product_focus]
      outputs: [email_copy]
      on_failure: stop
    - name: assemble-html
      agent: html-assembler
      action: "Select HTML components and assemble production email with copy"
      timeout_minutes: 10
      inputs: [email_copy, product_focus]
      outputs: [assembled_html]
      on_failure: stop
    - name: qa-review
      agent: editor
      action: "Review assembled email for brand compliance, link integrity, and rendering"
      timeout_minutes: 8
      inputs: [assembled_html, email_copy]
      outputs: [qa_report, approved_html]
      on_failure: stop
---

## Overview

End-to-end email production pipeline for Drift fragrance brand. Takes a campaign brief and produces a reviewed, assembled HTML email ready for sending via Klaviyo.

## Steps

### 1. Research Audience (Optional)

Pulls context about the target segment. Reviews recent campaign metrics to identify what's working and what angles to avoid. On failure, the pipeline continues with default context. This step enriches but isn't required.

### 2. Write Copy

The email copywriter reads brand voice knowledge and product catalog, then produces structured copy: subject line, preheader, hero headline, body copy, CTA text, and optional PS section.

### 3. Assemble HTML

The HTML assembler selects components from the visual library (`data/html-library/email/`), maps copy sections to placeholder tokens, composes the full email HTML, and adds UTM tracking parameters.

### 4. QA Review

Checks brand compliance (tone, vocabulary, visual rules per brand-voice.md), verifies all links resolve, confirms no unresolved `{{TOKEN}}` placeholders remain, and flags any email client rendering concerns. Produces a QA report and the approved HTML.

## Output

Final approved HTML saved to `outputs/content/email-{date}-{campaign_type}.html` with QA report alongside.
