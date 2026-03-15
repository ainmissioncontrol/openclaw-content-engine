#!/usr/bin/env bash
# Ghost CMS Adapter — Create post via Ghost Admin API
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: GHOST_URL, GHOST_ADMIN_KEY in .env

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

INPUT=$(cat)

# Ghost Admin API key format: {id}:{secret}
KEY_ID=$(echo "$GHOST_ADMIN_KEY" | cut -d: -f1)
KEY_SECRET=$(echo "$GHOST_ADMIN_KEY" | cut -d: -f2)

# Generate JWT for Ghost Admin API
IAT=$(date +%s)
EXP=$((IAT + 300))
HEADER=$(echo -n '{"alg":"HS256","typ":"JWT","kid":"'"${KEY_ID}"'"}' | base64 -w0 | tr '+/' '-_' | tr -d '=')
PAYLOAD=$(echo -n '{"iat":'"${IAT}"',"exp":'"${EXP}"',"aud":"/admin/"}' | base64 -w0 | tr '+/' '-_' | tr -d '=')
SIGNATURE=$(echo -n "${HEADER}.${PAYLOAD}" | openssl dgst -sha256 -hmac "$(echo -n "$KEY_SECRET" | xxd -r -p)" -binary | base64 -w0 | tr '+/' '-_' | tr -d '=')
TOKEN="${HEADER}.${PAYLOAD}.${SIGNATURE}"

TITLE=$(echo "$INPUT" | jq -r '.title')
SLUG=$(echo "$INPUT" | jq -r '.slug')
CONTENT=$(echo "$INPUT" | jq -r '.content')
EXCERPT=$(echo "$INPUT" | jq -r '.excerpt // ""')
META_DESC=$(echo "$INPUT" | jq -r '.meta_description // ""')
STATUS=$(echo "$INPUT" | jq -r '.status // "published"')
TAGS=$(echo "$INPUT" | jq -c '[.tags[]? | {name: .}]')
IMAGE_URL=$(echo "$INPUT" | jq -r '.featured_image_url // ""')

POST_DATA=$(jq -n \
  --arg title "$TITLE" \
  --arg slug "$SLUG" \
  --arg html "$CONTENT" \
  --arg excerpt "$EXCERPT" \
  --arg meta "$META_DESC" \
  --arg status "$STATUS" \
  --argjson tags "$TAGS" \
  --arg image "$IMAGE_URL" \
  '{
    posts: [{
      title: $title,
      slug: $slug,
      html: $html,
      custom_excerpt: $excerpt,
      meta_description: $meta,
      status: $status,
      tags: $tags,
      feature_image: $image
    }]
  }')

RESPONSE=$(curl -s -w "\n%{http_code}" \
  -X POST "${GHOST_URL}/ghost/api/admin/posts/" \
  -H "Authorization: Ghost ${TOKEN}" \
  -H "Content-Type: application/json" \
  -d "$POST_DATA")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  POST_ID=$(echo "$BODY" | jq -r '.posts[0].id')
  POST_URL=$(echo "$BODY" | jq -r '.posts[0].url')
  echo "{\"success\":true,\"id\":\"${POST_ID}\",\"url\":\"${POST_URL}\",\"platform\":\"ghost\"}"
else
  ERROR=$(echo "$BODY" | jq -r '.errors[0].message // "Unknown error"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"ghost\"}" >&2
  exit 1
fi
