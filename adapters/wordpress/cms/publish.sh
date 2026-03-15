#!/usr/bin/env bash
# WordPress CMS Adapter — Publish blog post via WP REST API v2
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: WP_URL, WP_USERNAME, WP_APP_PASSWORD in .env

set -euo pipefail

# Load credentials
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

# Read input
INPUT=$(cat)

# Extract fields
TITLE=$(echo "$INPUT" | jq -r '.title')
SLUG=$(echo "$INPUT" | jq -r '.slug')
CONTENT=$(echo "$INPUT" | jq -r '.content')
EXCERPT=$(echo "$INPUT" | jq -r '.excerpt // ""')
STATUS=$(echo "$INPUT" | jq -r '.status // "publish"')
TAGS=$(echo "$INPUT" | jq -r '.tags // [] | join(",")')
CATEGORY=$(echo "$INPUT" | jq -r '.category // ""')
META_DESC=$(echo "$INPUT" | jq -r '.meta_description // ""')

# Build post data
POST_DATA=$(jq -n \
  --arg title "$TITLE" \
  --arg slug "$SLUG" \
  --arg content "$CONTENT" \
  --arg excerpt "$EXCERPT" \
  --arg status "$STATUS" \
  '{
    title: $title,
    slug: $slug,
    content: $content,
    excerpt: $excerpt,
    status: $status
  }')

# Create post
RESPONSE=$(curl -s -w "\n%{http_code}" \
  -X POST "${WP_URL}/wp-json/wp/v2/posts" \
  -H "Content-Type: application/json" \
  -u "${WP_USERNAME}:${WP_APP_PASSWORD}" \
  -d "$POST_DATA")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  POST_ID=$(echo "$BODY" | jq -r '.id')
  POST_URL=$(echo "$BODY" | jq -r '.link')
  echo "{\"success\":true,\"id\":\"${POST_ID}\",\"url\":\"${POST_URL}\",\"platform\":\"wordpress\"}"
else
  ERROR=$(echo "$BODY" | jq -r '.message // "Unknown error"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"wordpress\"}" >&2
  exit 1
fi
