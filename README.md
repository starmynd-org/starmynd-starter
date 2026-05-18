---
title: "StarMynd Starter Workspace"
type: knowledge
status: active
created: 2026-04-16
tags: [readme, getting-started]
slug: readme
---

# StarMynd Starter Workspace

**Build your AI workforce locally. Push it to StarMynd when ready.**

This is a template repository for local development with Claude Code. It mirrors StarMynd's 11-entity architecture so you can design agents, workflows, knowledge bases, and HTML component libraries locally, then upload them to your StarMynd workspace.

---

## Get Started (Under 2 Minutes)

**Prerequisites:** [Node.js 18+](https://nodejs.org) and [Claude Code](https://claude.ai/code) installed.

### 1. Clone and install the CLI

```bash
git clone https://github.com/starmynd-org/starmynd-starter my-workspace
cd my-workspace
npm install -g @starmynd1/cli
```

### 2. Connect your workspace

```bash
starmynd init
```

Follow the prompts: enter your workspace slug and API key (from Settings > API Keys in StarMynd). This creates `.starmynd/config.yaml` and pulls your workspace state.

### 3. Open in Claude Code

```bash
claude
```

Claude reads `CLAUDE.md` automatically and knows the entire system.

### 4. Build something

```
/build agent
```

Forge interviews you, validates against StarMynd schemas, and produces a CLI-compatible agent file.

### 5. Validate and push

```
/validate
/push
```

Or directly via CLI:
```bash
starmynd validate agents/
starmynd push agents/
```

**That's it. You're running.**

---

## CLI Quick Reference

| Command | Purpose |
|---------|---------|
| `starmynd init` | Connect to your workspace |
| `starmynd status` | Check connection health |
| `starmynd pull` | Download workspace state |
| `starmynd push <path>` | Upload entities |
| `starmynd push <path> --dry-run` | Preview what would be pushed |
| `starmynd diff` | Compare local vs remote |
| `starmynd validate [path]` | Validate against schemas |
| `starmynd list agents` | List remote entities |
| `starmynd get agent <slug>` | Get entity details |
| `starmynd create agent --from <file>` | Create entity from file |
| `starmynd kb upload --namespace <id> --file <path>` | Upload KB node |
| `starmynd kb upload-dir --namespace <id> --directory <dir>` | Bulk upload KB |
| `starmynd kb pull --namespace <id>` | Export namespace as ZIP |
| `starmynd kb preview --file <path>` | Preview HTML in browser |
| `starmynd preview <file> --responsive` | Responsive HTML preview |
| `starmynd auth login` | Authenticate (OAuth or API key) |
| `starmynd auth status` | Check auth state |

Full CLI docs: `tools/cli/`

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
| **Tools** | `tools/` | CLI and API reference docs |
| **Outputs** | `outputs/` | Everything produced (stays local) |
| **Memory** | `memory/` | Session logs and learnings (stays local) |
| **Projects** | `projects/` | Scoped work with plans and tasks |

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

Preview locally: `starmynd preview data/html-library/email/hero-section.html --responsive`
Upload to StarMynd: `starmynd kb upload-dir --namespace <id> --directory data/html-library/`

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

All builders validate output against StarMynd schemas and produce CLI-compatible files that `starmynd push` accepts.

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

## Working Without StarMynd

You can use this workspace entirely locally. No StarMynd account needed.

- All agents, workflows, skills, and knowledge work in Claude Code
- Commands like `/morning`, `/evening`, `/build`, `/research` work offline
- StarMynd adds: cloud execution, team collaboration, dashboards, and the visual KB browser

---

## Folder Structure

```
starmynd-starter/
├── CLAUDE.md                    # System brain (auto-loaded)
├── README.md                    # This file
├── .starmynd/                   # StarMynd connection config
│   ├── config.yaml              # Connection (gitignored, created by starmynd init)
│   ├── config.example.yaml      # Template
│   └── GUIDE.md                 # Auto-generated workspace state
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
├── tools/                       # CLI and API reference docs
│   ├── cli/                     # CLI command documentation
│   ├── api/                     # API endpoint documentation
│   └── connections.json         # Data connection config template
├── outputs/                     # Produced work (local only)
├── memory/                      # Session logs (local only)
└── projects/                    # Scoped work containers
```

---

## FAQ

**Do I need a StarMynd account?**
No. You can use this entirely locally with Claude Code. StarMynd adds cloud execution, team collaboration, and dashboards.

**How do I install the CLI?**
`npm install -g @starmynd1/cli`. Then `starmynd init` to connect.

**What's the HTML component library?**
Pre-built, reusable HTML templates with placeholder tokens. Agents assemble them into polished emails, reports, and dashboards. When pushed to StarMynd, they become Visual KB nodes. Preview with `starmynd preview <file> --responsive`.

**Can I break anything?**
No. Everything is files. If something goes wrong, undo with git. Nothing connects to external services until you run `starmynd init`.

**How do I push to StarMynd?**
`starmynd validate .` to check, then `starmynd push <path>` to upload. Or use `/validate` and `/push` in Claude Code.

---

*Build locally. Push to StarMynd. Deploy your AI workforce.*
