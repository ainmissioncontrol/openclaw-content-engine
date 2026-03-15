#!/usr/bin/env bash
# GHL Email Adapter — Send email via GoHighLevel campaigns
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: GHL_API_KEY, GHL_LOCATION_ID in .env
# IMPORTANT: GHL API v2 requires Version: 2021-07-28 header

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

INPUT=$(cat)
BASE_URL="https://services.leadconnectorhq.com"

SUBJECT=$(echo "$INPUT" | jq -r '.subject')
HTML=$(echo "$INPUT" | jq -r '.html_body')
AUDIENCE=$(echo "$INPUT" | jq -r '.audience // "all"')

# GHL uses workflow triggers for email campaigns
# This creates a one-off email action
EMAIL_DATA=$(jq -n \
  --arg subject "$SUBJECT" \
  --arg html "$HTML" \
  --arg location "$GHL_LOCATION_ID" \
  '{
    type: "email",
    locationId: $location,
    subject: $subject,
    htmlBody: $html
  }')

RESPONSE=$(curl -s -w "\n%{http_code}" \
  -X POST "${BASE_URL}/campaigns/email" \
  -H "Authorization: Bearer ${GHL_API_KEY}" \
  -H "Version: 2021-07-28" \
  -H "Content-Type: application/json" \
  -d "$EMAIL_DATA")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  CAMPAIGN_ID=$(echo "$BODY" | jq -r '.id // "sent"')
  echo "{\"success\":true,\"id\":\"${CAMPAIGN_ID}\",\"platform\":\"ghl\"}"
else
  ERROR=$(echo "$BODY" | jq -r '.message // "Unknown error"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"ghl\"}" >&2
  exit 1
fi
