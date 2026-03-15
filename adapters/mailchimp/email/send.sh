#!/usr/bin/env bash
# Mailchimp Email Adapter — Send campaigns via Marketing API v3
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: MAILCHIMP_API_KEY, MAILCHIMP_AUDIENCE_ID, MAILCHIMP_SERVER in .env

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

INPUT=$(cat)
ACTION=$(echo "$INPUT" | jq -r '.action')
BASE_URL="https://${MAILCHIMP_SERVER}.api.mailchimp.com/3.0"

SUBJECT=$(echo "$INPUT" | jq -r '.subject')
PREVIEW=$(echo "$INPUT" | jq -r '.preview_text // ""')
HTML=$(echo "$INPUT" | jq -r '.html_body')

# Step 1: Create campaign
CAMPAIGN_DATA=$(jq -n \
  --arg subject "$SUBJECT" \
  --arg preview "$PREVIEW" \
  --arg list_id "$MAILCHIMP_AUDIENCE_ID" \
  '{
    type: "regular",
    recipients: { list_id: $list_id },
    settings: {
      subject_line: $subject,
      preview_text: $preview,
      from_name: "'"${FROM_NAME:-$COMPANY_NAME}"'",
      reply_to: "'"${REPLY_TO:-noreply@example.com}"'"
    }
  }')

RESPONSE=$(curl -s -w "\n%{http_code}" \
  -X POST "${BASE_URL}/campaigns" \
  -u "anystring:${MAILCHIMP_API_KEY}" \
  -H "Content-Type: application/json" \
  -d "$CAMPAIGN_DATA")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -lt 200 ] || [ "$HTTP_CODE" -ge 300 ]; then
  ERROR=$(echo "$BODY" | jq -r '.detail // "Failed to create campaign"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"mailchimp\"}" >&2
  exit 1
fi

CAMPAIGN_ID=$(echo "$BODY" | jq -r '.id')

# Step 2: Set content
curl -s \
  -X PUT "${BASE_URL}/campaigns/${CAMPAIGN_ID}/content" \
  -u "anystring:${MAILCHIMP_API_KEY}" \
  -H "Content-Type: application/json" \
  -d "$(jq -n --arg html "$HTML" '{html: $html}')" > /dev/null

# Step 3: Send or schedule
case "$ACTION" in
  send)
    curl -s \
      -X POST "${BASE_URL}/campaigns/${CAMPAIGN_ID}/actions/send" \
      -u "anystring:${MAILCHIMP_API_KEY}" > /dev/null
    ;;
  schedule)
    SEND_AT=$(echo "$INPUT" | jq -r '.send_at')
    curl -s \
      -X POST "${BASE_URL}/campaigns/${CAMPAIGN_ID}/actions/schedule" \
      -u "anystring:${MAILCHIMP_API_KEY}" \
      -H "Content-Type: application/json" \
      -d "$(jq -n --arg t "$SEND_AT" '{schedule_time: $t}')" > /dev/null
    ;;
  draft)
    # Already created as draft
    ;;
esac

echo "{\"success\":true,\"id\":\"${CAMPAIGN_ID}\",\"platform\":\"mailchimp\"}"
