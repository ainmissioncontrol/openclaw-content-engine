#!/usr/bin/env bash
# Supabase CMS Adapter — Insert blog post into Supabase table
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: SUPABASE_URL, SUPABASE_SERVICE_KEY in .env

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

INPUT=$(cat)

TITLE=$(echo "$INPUT" | jq -r '.title')
SLUG=$(echo "$INPUT" | jq -r '.slug')
CONTENT=$(echo "$INPUT" | jq -r '.content')
EXCERPT=$(echo "$INPUT" | jq -r '.excerpt // ""')
META_DESC=$(echo "$INPUT" | jq -r '.meta_description // ""')
TAGS=$(echo "$INPUT" | jq -c '.tags // []')
CATEGORY=$(echo "$INPUT" | jq -r '.category // ""')
STATUS=$(echo "$INPUT" | jq -r '.status // "published"')
IMAGE_URL=$(echo "$INPUT" | jq -r '.featured_image_url // ""')

ROW_DATA=$(jq -n \
  --arg title "$TITLE" \
  --arg slug "$SLUG" \
  --arg content "$CONTENT" \
  --arg excerpt "$EXCERPT" \
  --arg meta_description "$META_DESC" \
  --argjson tags "$TAGS" \
  --arg category "$CATEGORY" \
  --arg status "$STATUS" \
  --arg featured_image "$IMAGE_URL" \
  '{
    title: $title,
    slug: $slug,
    content: $content,
    excerpt: $excerpt,
    meta_description: $meta_description,
    tags: $tags,
    category: $category,
    status: $status,
    featured_image: $featured_image,
    published_at: (now | todate)
  }')

RESPONSE=$(curl -s -w "\n%{http_code}" \
  -X POST "${SUPABASE_URL}/rest/v1/blog_posts" \
  -H "apikey: ${SUPABASE_SERVICE_KEY}" \
  -H "Authorization: Bearer ${SUPABASE_SERVICE_KEY}" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "$ROW_DATA")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  POST_ID=$(echo "$BODY" | jq -r '.[0].id // .id // "unknown"')
  echo "{\"success\":true,\"id\":\"${POST_ID}\",\"url\":\"${SUPABASE_URL}\",\"platform\":\"supabase\"}"
else
  ERROR=$(echo "$BODY" | jq -r '.message // .error // "Unknown error"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"supabase\"}" >&2
  exit 1
fi
