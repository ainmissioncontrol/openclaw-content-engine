# OpenClaw Agency Kit — Setup Guide

This repo turns any company into an AI-powered content + CRM + research operation using OpenClaw agents. It's backend-agnostic — works with WordPress, Supabase, HubSpot, GoHighLevel, or whatever you already have.

## What You Get

5 AI agents that handle:
- **Router** — Triages requests, coordinates agents, delivers status reports
- **Content** — Turns ideas into blog posts, emails, social media (60+ pieces/month)
- **CRM** — Lead scoring, pipeline management, follow-up automation
- **Research** — Daily intelligence briefs, competitor monitoring, trend analysis
- **Dev** — Infrastructure health, deployment, debugging

Plus 7 production skills: blog writing, research briefs, social media, email campaigns, editing, content strategy, and image generation.

## Prerequisites

1. **OpenClaw** installed and running (`openclaw doctor` passes)
2. **Ollama** installed with at least one local model (`ollama pull llama3.2:3b`)
3. **Anthropic API key** in your environment (`ANTHROPIC_API_KEY`)
4. **n8n** or equivalent automation engine (optional but recommended)
5. **Node.js 18+** (for skills that need it)

## Setup (5 minutes)

### Step 1: Fill out config.yaml

Open `config.yaml` and fill in your company details:
- Company name, domain, products
- Brand voice and content topics
- Backend stack (WordPress? HubSpot? Mailchimp?)
- Budget and model preferences

### Step 2: Create .env

Copy the example and add your credentials:

```bash
cp .env.example .env
# Edit .env with your API keys
```

### Step 3: Run bootstrap

```bash
bash scripts/bootstrap.sh
```

This reads your `config.yaml` and:
- Generates agent SOUL.md files customized for your company
- Creates skill configurations
- Wires up the correct backend adapters
- Builds your CLAUDE.md project instructions
- Creates reference file stubs for your knowledge base

### Step 4: Start OpenClaw

```bash
openclaw up --daemon
```

### Step 5: Fill in your knowledge base

The bootstrap created stub files in `reference/`. Fill these in:
- `reference/BUSINESS.md` — Your revenue, products, markets
- `reference/AUDIENCE.md` — Your target customers
- `reference/VOICE.md` — Detailed brand voice guide
- `reference/COMPETITORS.md` — Who you compete with

The more context you provide, the better your agents perform.

## Directory Structure (after bootstrap)

```
~/.openclaw/workspace/
├── CLAUDE.md                 # Project instructions (auto-generated)
├── BOOTSTRAP.md              # Session startup procedure
├── MEMORY.md                 # Current state
├── SOUL.md                   # Primary agent identity
├── agents/
│   ├── router/SOUL.md        # Request routing
│   ├── content/SOUL.md       # Content production
│   ├── crm/SOUL.md           # CRM operations
│   ├── research/SOUL.md      # Intelligence gathering
│   ├── dev/SOUL.md           # Infrastructure
│   └── publisher/SOUL.md     # Content distribution
├── skills/
│   ├── blog-writer/          # SEO blog posts
│   ├── research/             # Daily briefs
│   ├── social-writer/        # Social media
│   ├── email-writer/         # Email campaigns
│   ├── editor/               # Quality checking
│   ├── content-strategist/   # Editorial calendar
│   └── image-creator/        # Image generation
├── reference/                # On-demand knowledge (not auto-loaded)
├── content-pipeline/
│   ├── drafts/
│   ├── approved/
│   └── published/
└── adapters/                 # Backend-specific integrations
    ├── cms.sh                # → WordPress/Supabase/etc.
    ├── crm.sh                # → HubSpot/GHL/etc.
    └── email.sh              # → Mailchimp/GHL/etc.
```

## Adapters

The adapter layer is what makes this backend-agnostic. Your skills call generic functions like `publish_blog_post` or `create_crm_contact`, and the adapter translates to your specific platform's API.

See `adapters/README.md` for details on each supported backend.

## Customization

After bootstrap, everything is plain Markdown files. Edit anything:
- Agent SOULs — change personality, rules, model routing
- Skills — adjust quality standards, templates, cadence
- Reference files — add company knowledge
- Adapters — modify API calls for your specific setup

## Cost Control

Default configuration targets ~$400/month in API costs:
- Haiku for 80% of tasks (routing, research, social, editing)
- Sonnet for 20% (blog drafts, flagship reports)
- Ollama (free) for file operations and heartbeats

Adjust `budget` in config.yaml to match your spending tolerance.
