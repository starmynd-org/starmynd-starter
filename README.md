# StarMynd Starter Workspace

**Build your AI workforce locally. Push it to StarMynd when ready.**

This is a template repository for local development with Claude Code. It mirrors StarMynd's 11-entity architecture so you can design agents, workflows, knowledge bases, and HTML component libraries locally, then upload them to your StarMynd workspace.

---

## Get Started in 3 Steps

### Step 1: Open in Claude Code

```bash
git clone https://github.com/starmynd-org/starmynd-starter my-workspace
cd my-workspace
claude
```

Claude reads `CLAUDE.md` automatically and knows the entire system.

### Step 2: Run Your First Briefing

```
/morning
```

You get a daily briefing with priorities, quick wins, and a suggested schedule. Even before personalization, this works.

### Step 3: Tell Claude About Yourself

```
Help me fill in knowledge/internal/about-me.md
```

Claude interviews you. 5 minutes of questions, and every agent in the system knows who you are, what you do, and what you care about.

**That's it. You're running.**

---

## Connect to StarMynd (Optional)

If you have a StarMynd workspace, connect it:

```
/setup
```

This walks you through connecting your workspace via API key. Once connected:

- `/validate` checks all local entities against StarMynd schemas
- `/push` uploads validated entities to your workspace
- `/build` creates new entities that conform to StarMynd formats

You can work entirely locally without connecting. StarMynd adds cloud execution, dashboards, and team collaboration.

---

## What You Have

| What | Where | Think of it as... |
|------|-------|-------------------|
| **Agents** | `agents/` | AI employees with specific roles |
| **Workflows** | `workflows/` | Multi-step processes that coordinate agents |
| **Skills** | `skills/` | Techniques that make agents better |
| **Knowledge** | `knowledge/` | Your business context (the secret sauce) |
| **Data** | `data/` | Metrics, HTML component library, targets |
| **Commands** | `.claude/commands/` | Slash commands that trigger everything |
| **Rules** | `.claude/rules/` | Quality, voice, security, and StarMynd schema rules |
| **Outputs** | `outputs/` | Everything produced (stays local) |
| **Memory** | `memory/` | Session logs and learnings (stays local) |
| **Projects** | `projects/` | Scoped work with plans and tasks |
| **Tools** | `tools/` | Integration reference docs |

---

## The HTML Component Library

`data/html-library/` is your **Visual Knowledge Base**. Build reusable HTML components that agents assemble into polished outputs.

```
data/html-library/
├── email/           # Email sections: hero, product cards, CTAs, footers
├── reports/         # Executive briefing templates, KPI layouts
└── dashboards/      # Dashboard cards, chart containers, comparison tables
```

Each HTML file uses **placeholder tokens** that agents swap at render time:

```html
<!-- YAML frontmatter in HTML comment -->
<!--
title: Hero Section
component_type: section
render_mode: visual
namespace: email-design-library
tags: [email, hero, promotional]
placeholders: [HEADLINE, SUBHEADLINE, CTA_TEXT, CTA_URL, HERO_IMAGE_URL]
-->
<div class="hero-section">
  <img src="{{HERO_IMAGE_URL}}" alt="Hero" />
  <h1>{{HEADLINE}}</h1>
  <p>{{SUBHEADLINE}}</p>
  <a href="{{CTA_URL}}" class="btn">{{CTA_TEXT}}</a>
</div>
```

When pushed to StarMynd, these become Visual KB nodes in your knowledge graph.

---

## Your Daily Rhythm

| When | Command | What Happens |
|------|---------|--------------|
| Morning | `/morning` | Priorities, quick wins, day plan |
| During the day | Talk to Claude | Ask for help, delegate work, create content |
| Evening | `/evening` | Capture wins, review learnings, plan tomorrow |

---

## Building Your Own

| What to Build | Command | Builder |
|--------------|---------|---------|
| New AI employee | `/build agent` | Forge interviews you, validates against StarMynd schema |
| New multi-step process | `/build workflow` | Architect designs the pipeline with step definitions |
| New technique for agents | `/build skill` | Anvil extracts and formats as KG playbook node |
| New HTML component | `/build template` | Blueprint designs with placeholder tokens |
| New slash command | `/build command` | Relay wires up the trigger |

All builders validate output against StarMynd schemas automatically.

---

## Fill In Your Knowledge

Agents without context produce generic output. Agents with your context produce work that sounds like you.

**Start here (5 minutes each):**

| File | What It Does | Impact |
|------|-------------|--------|
| `knowledge/internal/about-me.md` | Who you are, your goals | Everything gets personalized |
| `knowledge/internal/preferences/writing-style.md` | Your voice, tone, formatting | All content matches your style |

**Then these (when ready):**

| File | What It Does | Impact |
|------|-------------|--------|
| `knowledge/internal/business/company.md` | Your business, what you sell | Business agents get smart |
| `knowledge/internal/frameworks/icp.md` | Your ideal customer profile | Marketing agents target correctly |
| `knowledge/outputs/brand-voice.md` | Your brand messaging | Consistent voice across everything |

---

## Folder Structure

```
starmynd-starter/
├── CLAUDE.md                    # System brain (auto-loaded)
├── README.md                    # This file
├── .starmynd/                   # StarMynd connection config
├── .claude/
│   ├── commands/                # Slash commands (/morning, /build, /push, etc.)
│   └── rules/
│       ├── style/               # Output quality, tone
│       ├── governance/          # Decision authority tiers
│       ├── domains/             # Per-domain rules
│       ├── safety/              # Security and file hygiene
│       └── starmynd/            # StarMynd schemas, naming, upload rules
├── agents/                      # AI workers
│   ├── starter/                 # Day 1 agents
│   ├── meta/                    # Builders (Forge, Architect, Anvil, Blueprint, Relay)
│   └── executive/               # C-suite agents
├── workflows/                   # Multi-agent pipelines
├── skills/                      # Agent techniques
├── knowledge/                   # Your context
│   ├── internal/                # About you, your business
│   ├── external/                # Research pipeline
│   └── outputs/                 # Strategic pillars
├── data/
│   ├── catalogs/                # Metric + dimension definitions
│   ├── html-library/            # Visual KB: email, reports, dashboards
│   └── targets/                 # Goals and benchmarks
├── tools/                       # Integration reference docs
├── outputs/                     # Produced work (local only)
├── memory/                      # Session logs (local only)
└── projects/                    # Scoped work containers
```

---

## FAQ

**Do I need a StarMynd account?**
No. You can use this entirely locally with Claude Code. StarMynd adds cloud execution, team collaboration, and dashboards.

**What's the HTML component library?**
Pre-built, reusable HTML templates with placeholder tokens. Agents assemble them into polished emails, reports, and dashboards. When pushed to StarMynd, they become Visual KB nodes.

**Can I break anything?**
No. Everything is files. If something goes wrong, undo with git. Nothing connects to external services until you run `/setup`.

**How is this different from the AI Impact Skool starter repo?**
This is the StarMynd-specific version. It adds StarMynd schema validation, the push/pull workflow, the HTML component library, and conformance rules that ensure everything you build works in StarMynd.

---

*Build locally. Push to StarMynd. Deploy your AI workforce.*
