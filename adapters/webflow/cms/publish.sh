#!/usr/bin/env bash
# Webflow CMS Adapter — Create item in Webflow CMS collection
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: WEBFLOW_API_TOKEN, WEBFLOW_COLLECTION_ID in .env

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

INPUT=$(cat)

TITLE=$(echo "$INPUT" | jq -r '.title')
SLUG=$(echo "$INPUT" | jq -r '.slug')
CONTENT=$(echo "$INPUT" | jq -r '.content')
EXCERPT=$(echo "$INPUT" | jq -r '.excerpt // ""')
META_DESC=$(echo "$INPUT" | jq -r '.meta_description // ""')
IMAGE_URL=$(echo "$INPUT" | jq -r '.featured_image_url // ""')

ITEM_DATA=$(jq -n \
  --arg name "$TITLE" \
  --arg slug "$SLUG" \
  --arg content "$CONTENT" \
  --arg excerpt "$EXCERPT" \
  --arg meta_desc "$META_DESC" \
  --arg image "$IMAGE_URL" \
  '{
    isArchived: false,
    isDraft: false,
    fieldData: {
      name: $name,
      slug: $slug,
      "post-body": $content,
      "post-summary": $excerpt,
      "meta-description": $meta_desc,
      "main-image": { url: $image }
    }
  }')

RESPONSE=$(curl -s -w "\n%{http_code}" \
  -X POST "https://api.webflow.com/v2/collections/${WEBFLOW_COLLECTION_ID}/items" \
  -H "Authorization: Bearer ${WEBFLOW_API_TOKEN}" \
  -H "Content-Type: application/json" \
  -d "$ITEM_DATA")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  ITEM_ID=$(echo "$BODY" | jq -r '.id')
  echo "{\"success\":true,\"id\":\"${ITEM_ID}\",\"url\":\"webflow\",\"platform\":\"webflow\"}"
else
  ERROR=$(echo "$BODY" | jq -r '.message // "Unknown error"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"webflow\"}" >&2
  exit 1
fi
