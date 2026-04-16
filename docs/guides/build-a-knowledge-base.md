---
title: "Build a Knowledge Base (Text KB)"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, knowledge]
---

# Build a Knowledge Base (Text KB)

Build text knowledge files that agents read automatically before producing output. The more knowledge you add, the smarter every agent becomes.

---

## Prerequisites

- Understanding of the Knowledge-First Rule (CLAUDE.md routes requests to knowledge files)

## The Three Sub-Types

Knowledge lives in three sub-directories, each serving a different purpose:

| Sub-directory | Contains | Example Files |
|---------------|----------|---------------|
| `knowledge/internal/` | About you, your business, your preferences | about-me.md, business/company.md, preferences/writing-style.md |
| `knowledge/external/` | Research from external sources | inbox/ (new), evaluated/ (vetted), synthesis/ (combined) |
| `knowledge/outputs/` | Strategic pillars: brand voice, ICP, strategy | brand-voice.md, ideal-customer.md, core-offer.md |

## Steps

### 1. Start with About-Me

Fill in `knowledge/internal/about-me.md`. This is the most impactful single file. Every agent reads it for context.

You can fill it manually or run the Knowledge Builder: ask "Help me fill in my about-me" and it will interview you.

Include: your name, role, business context, what you're working on, how you prefer to communicate.

### 2. Add Business Context

Fill in `knowledge/internal/business/company.md`:
- What your business does
- Who your customers are
- Key products or services
- Current stage and goals

### 3. Add Preferences

Fill in `knowledge/internal/preferences/writing-style.md`:
- Tone (formal, casual, technical)
- Vocabulary preferences
- Formatting rules
- Do/don't rules for output

### 4. Build Strategic Pillars

These go in `knowledge/outputs/` and represent refined, strategic documents:

- `brand-voice.md` : how your brand speaks
- `ideal-customer.md` : who you serve
- `core-offer.md` : what you sell and why it matters
- `strategy.md` : current strategic direction

### 5. Use Proper Frontmatter

Every knowledge file needs the StarMynd schema:

```yaml
---
title: Brand Voice Guide
type: knowledge
status: active
created: 2026-04-16
tags: [brand, content, strategy]
starmynd:
  entity_type: knowledge
  namespace: workspace-default
  node_type: strategy
  render_mode: text
---
```

**Node types:**
- `fact` : specific data points or truths about your business
- `concept` : explanations of ideas, frameworks, or approaches
- `playbook` : step-by-step procedures (similar to skills)
- `source` : evaluated external research with citations
- `strategy` : strategic direction, pillars, positioning

### 6. How the Knowledge-First Rule Works

In CLAUDE.md, the routing table tells Claude Code which files to read:

| Request Type | Reads First |
|-------------|------------|
| Content, writing, social | about-me.md, writing-style.md, brand-voice.md |
| Marketing, brand, messaging | brand-voice.md, ideal-customer.md, core-offer.md |
| Business context, strategy | about-me.md, company.md, strategy.md |
| Data, metrics, analysis | data/catalogs/ |

More complete knowledge files = better agent output. Agents check for missing knowledge and suggest filling it in.

### 7. Push to StarMynd

Knowledge files become KG text nodes in the specified namespace:

```bash
starmynd validate knowledge/
starmynd push knowledge/ --dry-run
starmynd push knowledge/
```

---

## Verification

After filling in knowledge files, test by asking an agent to produce content. Compare output before and after populating knowledge. The difference should be obvious.

---

## Next Steps

- Build a visual library for HTML components: [Build a Visual Library](build-a-visual-library.md)
- Use the Librarian to refine knowledge in StarMynd: [The Librarian Pattern](the-librarian-pattern.md)
- See a complete KB example: [Brand Voice KB](../examples/brand-voice-kb/)
