---
title: "Knowledge Graphs"
type: knowledge
status: active
created: 2026-04-16
tags: [concepts, knowledge-graphs]
---

# Knowledge Graphs

## What It Is

The knowledge system has two types of knowledge bases that feed context to agents and store institutional knowledge.

**Text KB:** Markdown files containing facts, concepts, strategies, playbooks, and source evaluations. Located in `knowledge/` with three sub-directories:
- `internal/` : about you, your business, your preferences
- `external/` : research pipeline (inbox > evaluated > synthesis)
- `outputs/` : strategic pillars (brand voice, ICP, strategy, core offer)

**Visual KB:** HTML components with placeholder tokens for emails, reports, and dashboards. Located in `data/html-library/` with sub-directories:
- `email/` : email sections and templates
- `reports/` : executive report templates
- `dashboards/` : dashboard card templates

Each KB exists within a namespace in StarMynd's knowledge graph. The Librarian (a chatbot per namespace) helps build and refine content.

## When to Use

**Text KB for:**
- Business context agents need before producing output
- Brand voice, writing style, and tone guidelines
- Research findings and evaluated sources
- Strategy documents and SOPs
- Product information and competitive intel

**Visual KB for:**
- Reusable HTML email sections (hero, product card, CTA block)
- Report templates with placeholder tokens
- Dashboard card layouts
- Any HTML that gets rendered, not just read

## Node Types

**Text KB node types:** fact, concept, playbook, source, strategy

**Visual KB component types:** section, template, module, snippet

## The Librarian Pattern

Each namespace has a Librarian chatbot in StarMynd. Build structure locally with Claude Code (bulk creation), push to StarMynd, then use the Librarian for refinement and exploration. See [The Librarian Pattern](../guides/the-librarian-pattern.md).

## Common Mistakes

- Dumping unstructured text (organize by type and sub-directory)
- Mixing internal and external knowledge in the same folder
- Not using namespaces (everything in one flat namespace)
- Knowledge files with no frontmatter (won't validate for push)

## Related Entities

- [Agents](agents.md) read knowledge before producing output (Knowledge-First Rule)
- [Skills](skills.md) become playbook nodes in the KG
- [Data Catalogs](data-catalogs.md) complement knowledge: catalogs define WHAT to measure, knowledge explains WHY
