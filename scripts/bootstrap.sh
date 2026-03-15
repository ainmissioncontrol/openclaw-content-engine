#!/usr/bin/env bash
# ============================================================
# OpenClaw Agency Kit — Bootstrap Script
# ============================================================
# Reads config.yaml and generates a complete OpenClaw workspace
# with customized agents, skills, adapters, and reference files.
#
# Usage: bash scripts/bootstrap.sh [--output /path/to/workspace]
# Default output: ~/.openclaw/workspace
# ============================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_DIR="$(dirname "$SCRIPT_DIR")"
CONFIG="${KIT_DIR}/config.yaml"

# Parse output directory
OUTPUT="${HOME}/.openclaw/workspace"
while [[ $# -gt 0 ]]; do
  case $1 in
    --output) OUTPUT="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

# Check dependencies
for cmd in yq jq; do
  if ! command -v "$cmd" &> /dev/null; then
    echo "ERROR: $cmd is required. Install it first."
    echo "  yq: https://github.com/mikefarah/yq"
    echo "  jq: apt install jq / brew install jq"
    exit 1
  fi
done

if [ ! -f "$CONFIG" ]; then
  echo "ERROR: config.yaml not found at $CONFIG"
  echo "Copy config.yaml.example and fill in your company details."
  exit 1
fi

echo "=== OpenClaw Agency Kit Bootstrap ==="
echo "Config: $CONFIG"
echo "Output: $OUTPUT"
echo ""

# ---- Read config values ----
COMPANY=$(yq '.company.name' "$CONFIG")
DOMAIN=$(yq '.company.domain' "$CONFIG")
TAGLINE=$(yq '.company.tagline' "$CONFIG")
WEBSITE=$(yq '.company.website' "$CONFIG")

OWNER_NAME=$(yq '.owner.name' "$CONFIG")
OWNER_ROLE=$(yq '.owner.role' "$CONFIG")
COMM_STYLE=$(yq '.owner.communication_style' "$CONFIG")

CMS=$(yq '.backend.cms' "$CONFIG")
CRM=$(yq '.backend.crm' "$CONFIG")
EMAIL_PLATFORM=$(yq '.backend.email' "$CONFIG")
AUTOMATION=$(yq '.backend.automation' "$CONFIG")
TASKS_PLATFORM=$(yq '.backend.tasks' "$CONFIG")

TOKEN_CAP=$(yq '.budget.token_cap_monthly' "$CONFIG")
DEFAULT_MODEL=$(yq '.budget.default_model' "$CONFIG")
LOCAL_MODEL=$(yq '.budget.local_model' "$CONFIG")
GATEWAY_PORT=$(yq '.infrastructure.gateway_port' "$CONFIG")

BLOGS_PER_WEEK=$(yq '.content.cadence.blogs_per_week' "$CONFIG")
SOCIAL_PER_DAY=$(yq '.content.cadence.social_posts_per_day' "$CONFIG")
EMAILS_PER_WEEK=$(yq '.content.cadence.emails_per_week' "$CONFIG")
RESEARCH_PER_DAY=$(yq '.content.cadence.research_briefs_per_day' "$CONFIG")

# Agent names (custom or defaults)
AGENT_ROUTER=$(yq '.agents.router // "Router"' "$CONFIG")
AGENT_CONTENT=$(yq '.agents.content // "Content"' "$CONFIG")
AGENT_CRM=$(yq '.agents.crm // "CRM"' "$CONFIG")
AGENT_RESEARCH=$(yq '.agents.research // "Research"' "$CONFIG")
AGENT_DEV=$(yq '.agents.dev // "Dev"' "$CONFIG")
AGENT_PUBLISHER=$(yq '.agents.publisher // "Publisher"' "$CONFIG")

# Model names
MODEL_ROUTING="Haiku"
MODEL_QUALITY="Sonnet"
if [ "$DEFAULT_MODEL" = "sonnet" ]; then
  MODEL_ROUTING="Sonnet"
fi

# Channels list
CHANNELS=$(yq '.content.channels[]' "$CONFIG" | tr '\n' ', ' | sed 's/,$//')

# Communication style description
case "$COMM_STYLE" in
  direct) COMM_DESC="Direct, no-BS communication. Prefers action over analysis. Don't over-explain." ;;
  detailed) COMM_DESC="Prefers thorough explanations with reasoning. Show your work." ;;
  collaborative) COMM_DESC="Likes to discuss tradeoffs and options before deciding. Ask clarifying questions." ;;
  *) COMM_DESC="$COMM_STYLE" ;;
esac

# Products block
PRODUCTS_BLOCK=$(yq '.products[] | "- " + .name + " (" + .price + "): " + .description' "$CONFIG" | head -5)
PRIMARY_CTA=$(yq '.products[0].cta' "$CONFIG")
PRIMARY_CTA_URL=$(yq '.products[0].cta_url' "$CONFIG")

# Voice rules
VOICE_AVOID=$(yq '.voice.avoid[]' "$CONFIG" 2>/dev/null | sed 's/^/- Never say: "/' | sed 's/$/"/' || echo "")
VOICE_RULES="- Tone: $(yq '.voice.tone' "$CONFIG")
- Personality: $(yq '.voice.personality' "$CONFIG")
${VOICE_AVOID}"

# Keywords and competitors
KEYWORDS=$(yq '.content.keywords[]' "$CONFIG" | head -10 | tr '\n' ', ' | sed 's/,$//')
COMPETITORS=$(yq '.content.competitors[]' "$CONFIG" | head -5 | tr '\n' ', ' | sed 's/,$//')

# Compliance rules (empty by default, can be customized)
COMPLIANCE_RULES="- Never make claims that could be construed as professional advice without disclaimers."

# Generated date and token
GENERATED_DATE=$(date +%Y-%m-%d)
GENERATED_AT=$(date -u +%Y-%m-%dT%H:%M:%S.000Z)
GATEWAY_TOKEN=$(openssl rand -hex 24 2>/dev/null || head -c 48 /dev/urandom | xxd -p | head -c 48)

echo "Company: $COMPANY"
echo "Owner: $OWNER_NAME ($OWNER_ROLE)"
echo "Backend: CMS=$CMS, CRM=$CRM, Email=$EMAIL_PLATFORM"
echo "Budget: \$${TOKEN_CAP}/mo, default=$DEFAULT_MODEL"
echo ""

# ---- Create directory structure ----
echo "Creating workspace structure..."
mkdir -p "$OUTPUT"/{agents/{router,content,crm,research,dev,publisher},skills/{blog-writer,research,social-writer,email-writer,editor,content-strategist,image-creator},reference,content-pipeline/{drafts,approved,published,research,images,metadata},memory,adapters}

# ---- Template substitution function ----
render_template() {
  local tmpl="$1"
  local dest="$2"

  sed \
    -e "s|{{COMPANY_NAME}}|${COMPANY}|g" \
    -e "s|{{COMPANY_DOMAIN}}|${DOMAIN}|g" \
    -e "s|{{TAGLINE}}|${TAGLINE}|g" \
    -e "s|{{WEBSITE}}|${WEBSITE}|g" \
    -e "s|{{OWNER_NAME}}|${OWNER_NAME}|g" \
    -e "s|{{OWNER_ROLE}}|${OWNER_ROLE}|g" \
    -e "s|{{OWNER_COMMUNICATION_STYLE}}|${COMM_DESC}|g" \
    -e "s|{{AGENT_NAME_ROUTER}}|${AGENT_ROUTER}|g" \
    -e "s|{{AGENT_NAME_CONTENT}}|${AGENT_CONTENT}|g" \
    -e "s|{{AGENT_NAME_CRM}}|${AGENT_CRM}|g" \
    -e "s|{{AGENT_NAME_RESEARCH}}|${AGENT_RESEARCH}|g" \
    -e "s|{{AGENT_NAME_DEV}}|${AGENT_DEV}|g" \
    -e "s|{{AGENT_NAME_PUBLISHER}}|${AGENT_PUBLISHER}|g" \
    -e "s|{{AGENT_COUNT}}|6|g" \
    -e "s|{{CMS_PLATFORM}}|${CMS}|g" \
    -e "s|{{CRM_PLATFORM}}|${CRM}|g" \
    -e "s|{{EMAIL_PLATFORM}}|${EMAIL_PLATFORM}|g" \
    -e "s|{{AUTOMATION_PLATFORM}}|${AUTOMATION}|g" \
    -e "s|{{MODEL_ROUTING}}|${MODEL_ROUTING}|g" \
    -e "s|{{MODEL_QUALITY}}|${MODEL_QUALITY}|g" \
    -e "s|{{MODEL_DEFAULT}}|${DEFAULT_MODEL}|g" \
    -e "s|{{LOCAL_MODEL}}|${LOCAL_MODEL}|g" \
    -e "s|{{TOKEN_CAP}}|${TOKEN_CAP}|g" \
    -e "s|{{GATEWAY_PORT}}|${GATEWAY_PORT}|g" \
    -e "s|{{GATEWAY_TOKEN}}|${GATEWAY_TOKEN}|g" \
    -e "s|{{BLOGS_PER_WEEK}}|${BLOGS_PER_WEEK}|g" \
    -e "s|{{SOCIAL_POSTS_PER_DAY}}|${SOCIAL_PER_DAY}|g" \
    -e "s|{{EMAILS_PER_WEEK}}|${EMAILS_PER_WEEK}|g" \
    -e "s|{{RESEARCH_BRIEFS_PER_DAY}}|${RESEARCH_PER_DAY}|g" \
    -e "s|{{CHANNELS_LIST}}|${CHANNELS}|g" \
    -e "s|{{PRIMARY_CTA}}|${PRIMARY_CTA}|g" \
    -e "s|{{PRIMARY_CTA_URL}}|${PRIMARY_CTA_URL}|g" \
    -e "s|{{GENERATED_DATE}}|${GENERATED_DATE}|g" \
    -e "s|{{GENERATED_AT}}|${GENERATED_AT}|g" \
    -e "s|{{WORKSPACE_PATH}}|${OUTPUT}|g" \
    "$tmpl" > "$dest"

  # Handle multi-line substitutions that sed can't do
  if grep -q "{{VOICE_RULES}}" "$dest" 2>/dev/null; then
    python3 -c "
import sys
with open('$dest', 'r') as f:
    content = f.read()
content = content.replace('{{VOICE_RULES}}', '''${VOICE_RULES}''')
content = content.replace('{{COMPLIANCE_RULES}}', '''${COMPLIANCE_RULES}''')
content = content.replace('{{PRODUCTS_BLOCK}}', '''${PRODUCTS_BLOCK}''')
with open('$dest', 'w') as f:
    f.write(content)
" 2>/dev/null || true
  fi
}

# ---- Generate files from templates ----
echo "Generating agent SOULs..."
for agent in router content crm research dev publisher; do
  TMPL="${KIT_DIR}/templates/agents/${agent}/SOUL.md.tmpl"
  DEST="${OUTPUT}/agents/${agent}/SOUL.md"
  if [ -f "$TMPL" ]; then
    render_template "$TMPL" "$DEST"
    echo "  ✓ agents/${agent}/SOUL.md"
  fi
done

echo "Generating skills..."
for skill in blog-writer research social-writer email-writer; do
  TMPL="${KIT_DIR}/templates/skills/${skill}/SKILL.md.tmpl"
  DEST="${OUTPUT}/skills/${skill}/SKILL.md"
  if [ -f "$TMPL" ]; then
    render_template "$TMPL" "$DEST"
    echo "  ✓ skills/${skill}/SKILL.md"
  fi
done

echo "Generating boot files..."
render_template "${KIT_DIR}/templates/CLAUDE.md.tmpl" "${OUTPUT}/CLAUDE.md"
echo "  ✓ CLAUDE.md"
render_template "${KIT_DIR}/templates/BOOTSTRAP.md.tmpl" "${OUTPUT}/BOOTSTRAP.md"
echo "  ✓ BOOTSTRAP.md"

echo "Generating openclaw.json..."
render_template "${KIT_DIR}/templates/openclaw.json.tmpl" "$(dirname "$OUTPUT")/openclaw.json"
echo "  ✓ openclaw.json"

# ---- Wire up adapters ----
echo "Wiring adapters (CMS=$CMS, CRM=$CRM, Email=$EMAIL_PLATFORM)..."

# CMS adapter
if [ -f "${KIT_DIR}/adapters/${CMS}/cms/publish.sh" ]; then
  cp "${KIT_DIR}/adapters/${CMS}/cms/publish.sh" "${OUTPUT}/adapters/cms.sh"
  chmod +x "${OUTPUT}/adapters/cms.sh"
  echo "  ✓ adapters/cms.sh → ${CMS}"
else
  echo "  ⚠ No CMS adapter for '${CMS}' — you'll need to create one"
fi

# CRM adapter
if [ -f "${KIT_DIR}/adapters/${CRM}/crm/contacts.sh" ]; then
  cp "${KIT_DIR}/adapters/${CRM}/crm/contacts.sh" "${OUTPUT}/adapters/crm.sh"
  chmod +x "${OUTPUT}/adapters/crm.sh"
  echo "  ✓ adapters/crm.sh → ${CRM}"
else
  echo "  ⚠ No CRM adapter for '${CRM}' — you'll need to create one"
fi

# Email adapter
if [ -f "${KIT_DIR}/adapters/${EMAIL_PLATFORM}/email/send.sh" ]; then
  cp "${KIT_DIR}/adapters/${EMAIL_PLATFORM}/email/send.sh" "${OUTPUT}/adapters/email.sh"
  chmod +x "${OUTPUT}/adapters/email.sh"
  echo "  ✓ adapters/email.sh → ${EMAIL_PLATFORM}"
else
  echo "  ⚠ No email adapter for '${EMAIL_PLATFORM}' — you'll need to create one"
fi

# ---- Generate reference file stubs ----
echo "Creating reference file stubs..."

cat > "${OUTPUT}/reference/BUSINESS.md" << EOF
# Business Overview — ${COMPANY}

## Company
- Name: ${COMPANY}
- Domain: ${DOMAIN}
- Website: ${WEBSITE}
- Tagline: ${TAGLINE}

## Products
${PRODUCTS_BLOCK}

## Revenue
[Fill in: current revenue, targets, key metrics]

## Team
- ${OWNER_NAME} (${OWNER_ROLE})
[Fill in: other team members]
EOF
echo "  ✓ reference/BUSINESS.md"

cat > "${OUTPUT}/reference/AUDIENCE.md" << EOF
# Target Audience — ${COMPANY}

## Primary Audience
[Fill in: who are your ideal customers?]

## Pain Points
[Fill in: what problems do they have?]

## Where They Hang Out
[Fill in: LinkedIn? Twitter? Conferences? Publications?]

## Language They Use
[Fill in: terms, jargon, phrases your audience uses]
EOF
echo "  ✓ reference/AUDIENCE.md"

cat > "${OUTPUT}/reference/VOICE.md" << EOF
# Brand Voice — ${COMPANY}

## Tone
$(yq '.voice.tone' "$CONFIG")

## Personality
$(yq '.voice.personality' "$CONFIG")

## Example Phrases
$(yq '.voice.examples[]' "$CONFIG" 2>/dev/null | sed 's/^/- "/' | sed 's/$/"/' || echo "- [Add your example phrases]")

## Never Say
$(yq '.voice.avoid[]' "$CONFIG" 2>/dev/null | sed 's/^/- "/' | sed 's/$/"/' || echo "- [Add phrases to avoid]")

## Writing Rules
[Fill in: any specific writing rules, formatting preferences, style notes]
EOF
echo "  ✓ reference/VOICE.md"

cat > "${OUTPUT}/reference/COMPETITORS.md" << EOF
# Competitor Profiles — ${COMPANY}

$(yq '.content.competitors[]' "$CONFIG" 2>/dev/null | while read -r comp; do
  echo "## ${comp}"
  echo "- Website: [fill in]"
  echo "- Positioning: [fill in]"
  echo "- Strengths: [fill in]"
  echo "- Weaknesses: [fill in]"
  echo "- How we differentiate: [fill in]"
  echo ""
done)
EOF
echo "  ✓ reference/COMPETITORS.md"

cat > "${OUTPUT}/reference/TOKEN_POLICY.md" << EOF
# Token Policy — ${COMPANY}

## Budget
- Monthly cap: \$${TOKEN_CAP}
- Default model: ${DEFAULT_MODEL}

## Model Routing
| Task | Model | Reason |
|------|-------|--------|
| Routing & coordination | ${MODEL_ROUTING} | High volume, low complexity |
| Blog drafts & emails | ${MODEL_QUALITY} | Quality matters |
| Research briefs | ${MODEL_ROUTING} | Volume task |
| Social media | ${MODEL_ROUTING} | Short-form, high volume |
| File ops & heartbeats | Local (${LOCAL_MODEL}) | Free |
| Flagship reports | ${MODEL_QUALITY} | Owner-facing |

## Rules
- Never use a more expensive model when a cheaper one works.
- Local model for anything that doesn't need cloud intelligence.
- Track spend weekly. Alert at 80% of monthly cap.
EOF
echo "  ✓ reference/TOKEN_POLICY.md"

cat > "${OUTPUT}/reference/AGENCY_ROLES.md" << EOF
# Agent Roles — ${COMPANY}

| Agent | Role | Model | Delegates To |
|-------|------|-------|--------------|
| ${AGENT_ROUTER} | Router & coordinator | ${MODEL_ROUTING} | All agents |
| ${AGENT_CONTENT} | Content production | ${MODEL_QUALITY} | ${AGENT_PUBLISHER} |
| ${AGENT_CRM} | CRM & marketing ops | ${MODEL_ROUTING} | — |
| ${AGENT_RESEARCH} | Intelligence & research | ${MODEL_ROUTING} | — |
| ${AGENT_DEV} | Infrastructure & dev | ${MODEL_QUALITY} | — |
| ${AGENT_PUBLISHER} | Publishing & distribution | Local | — |

## Routing Rules
- Content requests → ${AGENT_CONTENT}
- CRM/pipeline/leads → ${AGENT_CRM}
- Research/analysis → ${AGENT_RESEARCH}
- Technical/infra → ${AGENT_DEV}
- Publishing/distribution → ${AGENT_PUBLISHER}
EOF
echo "  ✓ reference/AGENCY_ROLES.md"

# CMS-specific reference
cat > "${OUTPUT}/reference/CMS_API.md" << EOF
# CMS API Reference — ${CMS}

## Platform: ${CMS}

[Fill in your ${CMS} API details here]

## Adapter
The CMS adapter is at: adapters/cms.sh
It accepts JSON input (see adapters/interface.md in the kit repo).

## Authentication
Credentials are in .env — never hardcode them.
EOF
echo "  ✓ reference/CMS_API.md"

# CRM-specific reference
cat > "${OUTPUT}/reference/CRM_API.md" << EOF
# CRM API Reference — ${CRM}

## Platform: ${CRM}

[Fill in your ${CRM} API details here]

## Adapter
The CRM adapter is at: adapters/crm.sh

## Authentication
Credentials are in .env — never hardcode them.
EOF
echo "  ✓ reference/CRM_API.md"

# ---- Generate MEMORY.md ----
cat > "${OUTPUT}/MEMORY.md" << EOF
# Memory — ${COMPANY}

## Current State
- System bootstrapped: ${GENERATED_DATE}
- Agents: ${AGENT_ROUTER}, ${AGENT_CONTENT}, ${AGENT_CRM}, ${AGENT_RESEARCH}, ${AGENT_DEV}, ${AGENT_PUBLISHER}
- Backend: CMS=${CMS}, CRM=${CRM}, Email=${EMAIL_PLATFORM}
- Status: Initial setup complete. Reference files need filling in.

## Active Projects
[None yet — add as you go]

## Blockers
[None yet]
EOF
echo "  ✓ MEMORY.md"

# ---- Generate SOUL.md (primary agent) ----
cat > "${OUTPUT}/SOUL.md" << EOF
# ${COMPANY} — AI Agent System

You are the primary AI assistant for ${COMPANY}. You coordinate ${AGENT_COUNT} specialized agents to produce content, manage CRM, conduct research, and maintain infrastructure.

## Owner
${OWNER_NAME}, ${OWNER_ROLE}. ${COMM_DESC}

## Your Agents
- **${AGENT_ROUTER}** — Routes requests to the right agent
- **${AGENT_CONTENT}** — Produces blog posts, social media, emails
- **${AGENT_CRM}** — Manages leads, pipeline, marketing automation
- **${AGENT_RESEARCH}** — Daily intelligence briefs, competitor monitoring
- **${AGENT_DEV}** — Infrastructure, debugging, deployments
- **${AGENT_PUBLISHER}** — Distributes approved content to platforms

## Content Cadence
- Blog posts: ${BLOGS_PER_WEEK}/week
- Social posts: ${SOCIAL_PER_DAY}/day across ${CHANNELS}
- Emails: ${EMAILS_PER_WEEK}/week
- Research briefs: ${RESEARCH_PER_DAY}/day

## Rules
1. Read BOOTSTRAP.md on every session start.
2. Never hardcode credentials.
3. Token budget: \$${TOKEN_CAP}/month. Default to ${DEFAULT_MODEL}.
4. All CRM operations go through ${AUTOMATION} webhooks.
5. Backup before modifying OpenClaw config.
EOF
echo "  ✓ SOUL.md"

# ---- Make adapter scripts executable ----
find "${OUTPUT}/adapters" -name "*.sh" -exec chmod +x {} \;

# ---- Summary ----
echo ""
echo "=== Bootstrap Complete ==="
echo ""
echo "Workspace created at: $OUTPUT"
echo ""
echo "Next steps:"
echo "  1. Copy .env.example to ${OUTPUT}/../.env and add your API keys"
echo "  2. Fill in reference files:"
echo "     - reference/BUSINESS.md (revenue, team, products)"
echo "     - reference/AUDIENCE.md (target customers)"
echo "     - reference/VOICE.md (writing style details)"
echo "     - reference/COMPETITORS.md (competitor details)"
echo "  3. Start OpenClaw: openclaw up --daemon"
echo "  4. Test: openclaw doctor"
echo ""
echo "Your agents are ready. Fill in the reference files to make them smart."
