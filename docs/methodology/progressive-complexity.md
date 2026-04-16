---
title: "Progressive Complexity: From Day 1 to Power User"
type: knowledge
status: active
created: 2026-04-16
tags: [methodology, onboarding, progressive]
---

# Progressive Complexity: From Day 1 to Power User

You don't need to understand all 11 entity types on Day 1. The system is designed to deliver value immediately and grow with you.

---

## Day 1 (5 Minutes)

**What you do:**
1. Fill in `knowledge/internal/about-me.md` (or let the Knowledge Builder interview you)
2. Run `/morning` to get your first daily briefing
3. You now have a working system with personalized context

**What's happening behind the scenes:** The Morning Briefer agent reads your about-me knowledge, checks for any active projects, and gives you a prioritized start to your day. One knowledge file powers one agent. Instant value.

**Entities used:** Knowledge (1 file), Agent (morning briefer), Command (/morning)

---

## Week 1

**What you do:**
1. Build your first agent with `/build agent` (Forge interviews you, generates the file)
2. Fill in more knowledge: `business/company.md`, `preferences/writing-style.md`
3. Connect to StarMynd with `/setup`, then push your first entity with `/push`
4. Try `/research [topic]` to use the research pipeline
5. Create your first project with `/project create [name]`

**What's happening:** You're populating the CONFIGURE layer. More knowledge files mean smarter agent responses. Every piece of context you add makes every agent better.

**New entities introduced:** Agent (your custom one), Project, Tool (CLI connection)

---

## Month 1

**What you do:**
1. Build production workflows: content pipeline, research pipeline
2. Create your HTML component library in `data/html-library/`
3. Connect data sources via catalogs in `data/catalogs/`
4. Build your first briefing workflow for a recurring weekly report
5. Extract your first skill from a successful agent pattern
6. Set targets for key metrics in `data/targets/`

**What's happening:** The EXECUTE layer is running. Agents read knowledge, follow workflows, use skills. Data flows from BigQuery through briefing workflows into report outputs.

**New entities introduced:** Workflow, Skill, Data (catalog + html-library + targets)

---

## Power User (Month 3+)

**What you do:**
1. Create custom commands for your specific triggers
2. Build self-improving workflows (review learnings, update knowledge automatically)
3. Use driver trees for metric decomposition (why did revenue change?)
4. Build visual KB libraries for branded email and report templates
5. Create domain-specific rules for new business areas

**What's happening:** The COMPOUND layer is working. Outputs accumulate. Memory captures patterns. Learnings get promoted to knowledge. The system compounds.

**All 11 entities active.** The system is self-reinforcing.

---

## The Compound Effect

Each session makes the next one better:

```
More knowledge --> Smarter agents --> Better outputs
        ^                                  |
        |                                  v
   Updated knowledge <-- Extracted learnings <-- Session memory
```

This is the difference between using ChatGPT and running an AI command center. ChatGPT starts from zero every time. Your StarMynd workspace starts from everything you've built.

- The Morning Briefer knows more about you each week
- The Writer matches your voice after reading your style preferences
- The Analyst uses your metric definitions and driver trees
- The Researcher knows what topics you've already covered

The system doesn't just do tasks. It learns your business.

---

## What to Build When

| Stage | Focus On | Skip For Now |
|-------|----------|--------------|
| Day 1 | Knowledge (about-me), Commands (/morning) | Workflows, Data, Skills |
| Week 1 | First agent, more knowledge, StarMynd connection | Complex workflows, HTML library |
| Month 1 | Workflows, data catalogs, skills, visual KB | Self-improving loops, custom rules |
| Power User | Everything: compound loop, custom commands, driver trees | Nothing: the full system is yours |

---

See also: [When to Use What](when-to-use-what.md) for entity selection, [StarMynd vs Local](starmynd-vs-local.md) for what to push.
