---
title: "Example: Brand Voice Knowledge Base"
type: knowledge
status: active
created: 2026-04-16
tags: [examples, knowledge, brand-voice]
slug: example-brand-voice-readme
---

# Example: Brand Voice Knowledge Base

## What This Demonstrates

How to build a text knowledge base from scratch. This is the simplest example, showing the foundational pattern: fill in knowledge files that agents read automatically before producing content.

## Entity Map

| File | Type | Purpose |
|------|------|---------|
| `knowledge/brand-voice.md` | Knowledge (strategy) | Tone, vocabulary, writing rules |
| `knowledge/ideal-customer.md` | Knowledge (strategy) | Target audience profile |
| `knowledge/core-offer.md` | Knowledge (strategy) | What you sell and why it matters |

## How to Use

1. Copy these template files into your `knowledge/outputs/` directory
2. Fill in each section with your actual brand information (replace the bracketed placeholders)
3. Push to StarMynd: `starmynd push knowledge/outputs/`
4. Agents will automatically read these files before producing content (Knowledge-First Rule)

## The Knowledge-First Rule

In CLAUDE.md, the routing table tells Claude Code which knowledge files to read based on request type:

| Request | Reads |
|---------|-------|
| Content, writing, social | brand-voice.md + about-me.md |
| Marketing, brand, messaging | brand-voice.md + ideal-customer.md + core-offer.md |
| Sales, offers, pricing | core-offer.md |

The more complete your knowledge files, the better every agent's output. An agent with brand voice knowledge writes in your voice. Without it, it writes generically.

## Filling In the Templates

Each file has bracketed placeholders like `[Your company's mission]`. Replace these with your actual content. If you prefer, ask the Knowledge Builder to interview you: "Help me fill in my brand voice."
