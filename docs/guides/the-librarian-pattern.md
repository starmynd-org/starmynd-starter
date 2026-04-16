---
title: "The Librarian Pattern"
type: knowledge
status: active
created: 2026-04-16
tags: [guides, knowledge-graphs, patterns]
---

# The Librarian Pattern

Use the knowledge graph's built-in chat interface to build, edit, and explore content within each namespace.

---

## What the Librarian Is

The Librarian is a chatbot that lives inside each KG namespace in StarMynd. Every namespace (text KB or visual KB) has its own Librarian with full context about that namespace's content.

You can chat with the Librarian to:
- Create new nodes (ask "Add a node about X")
- Edit existing content (ask "Update the brand voice section on tone")
- Ask questions (ask "What do we know about competitor pricing?")
- Find gaps (ask "What topics are missing from this KB?")
- Explore relationships (ask "How does our pricing connect to our ICP?")

---

## The Pattern: Build Locally, Refine in StarMynd

The Librarian and Claude Code serve different strengths:

| Capability | Claude Code (Local) | Librarian (StarMynd) |
|------------|--------------------|--------------------|
| Bulk creation | Excellent: create 20 files at once | Slow: one node at a time |
| Schema compliance | Validates frontmatter automatically | Handles schema internally |
| File organization | Full control over folder structure | Works within namespace structure |
| Iterative refinement | Good but context-limited | Excellent: full namespace context |
| Relationship discovery | Manual: you decide connections | Automatic: suggests connections |
| Gap analysis | Requires scanning files | Built-in: knows what's missing |

**Best workflow:**
1. **Build structure locally** with Claude Code (bulk creation, proper schemas)
2. **Push to StarMynd** (`starmynd push knowledge/`)
3. **Use the Librarian** for ongoing maintenance, refinement, and exploration

---

## Two KB Types

### Text KB
Markdown nodes organized by namespace. The Librarian can:
- Draft new knowledge nodes from your descriptions
- Rewrite content to match a consistent style
- Cross-reference nodes and suggest connections
- Identify stale or conflicting information

### Visual KB
HTML components with placeholder tokens. The Librarian can:
- Describe components in natural language
- Help design new component structures
- Suggest which components to use for a given email type
- Review placeholder token consistency

---

## When to Use the Librarian vs Claude Code

**Use Claude Code when:**
- Creating many files at once (initial KB setup)
- Building from templates or examples
- Need file system control (folders, naming, organization)
- Working offline or without StarMynd connection

**Use the Librarian when:**
- Refining existing content iteratively
- Exploring what knowledge already exists
- Finding gaps in coverage
- Building connections between nodes
- Getting suggestions for what to add next

---

## Getting Started

1. Build your initial knowledge files locally (see [Build a Knowledge Base](build-a-knowledge-base.md))
2. Push them to StarMynd: `starmynd push knowledge/`
3. Open the KG section in StarMynd
4. Select the namespace you want to work with
5. Start chatting with the Librarian

The Librarian already knows everything in that namespace. Ask it anything.

---

## Next Steps

- Build your knowledge base first: [Build a Knowledge Base](build-a-knowledge-base.md)
- Build visual components: [Build a Visual Library](build-a-visual-library.md)
- See a complete KB example: [Brand Voice KB](../examples/brand-voice-kb/)
