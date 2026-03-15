#!/usr/bin/env bash
# GoHighLevel CRM Adapter — Contact management via GHL API v2
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: GHL_API_KEY, GHL_LOCATION_ID in .env
# IMPORTANT: GHL API v2 requires Version: 2021-07-28 header

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

INPUT=$(cat)
ACTION=$(echo "$INPUT" | jq -r '.action')
BASE_URL="https://services.leadconnectorhq.com"

case "$ACTION" in
  create)
    CONTACT=$(echo "$INPUT" | jq '{
      email: .contact.email,
      firstName: .contact.first_name,
      lastName: .contact.last_name,
      tags: .contact.tags,
      customFields: [.contact.custom_fields | to_entries[] | {key: .key, field_value: .value}]
    }')

    RESPONSE=$(curl -s -w "\n%{http_code}" \
      -X POST "${BASE_URL}/contacts/" \
      -H "Authorization: Bearer ${GHL_API_KEY}" \
      -H "Version: 2021-07-28" \
      -H "Content-Type: application/json" \
      -d "$CONTACT")
    ;;

  update)
    CONTACT_ID=$(echo "$INPUT" | jq -r '.contact.id')
    CONTACT=$(echo "$INPUT" | jq '{
      email: .contact.email,
      firstName: .contact.first_name,
      lastName: .contact.last_name,
      tags: .contact.tags
    }')

    RESPONSE=$(curl -s -w "\n%{http_code}" \
      -X PUT "${BASE_URL}/contacts/${CONTACT_ID}" \
      -H "Authorization: Bearer ${GHL_API_KEY}" \
      -H "Version: 2021-07-28" \
      -H "Content-Type: application/json" \
      -d "$CONTACT")
    ;;

  *)
    echo "{\"success\":false,\"error\":\"Unknown action: ${ACTION}\",\"platform\":\"ghl\"}" >&2
    exit 1
    ;;
esac

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  CONTACT_ID=$(echo "$BODY" | jq -r '.contact.id // .id // "unknown"')
  echo "{\"success\":true,\"id\":\"${CONTACT_ID}\",\"platform\":\"ghl\"}"
else
  ERROR=$(echo "$BODY" | jq -r '.message // "Unknown error"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"ghl\"}" >&2
  exit 1
fi
