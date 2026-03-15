#!/usr/bin/env bash
# HubSpot CRM Adapter — Contact management via HubSpot API v3
# Input: JSON on stdin (see adapters/interface.md)
# Output: JSON on stdout
# Requires: HUBSPOT_API_KEY in .env

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../../.env"

INPUT=$(cat)
ACTION=$(echo "$INPUT" | jq -r '.action')
BASE_URL="https://api.hubapi.com"

case "$ACTION" in
  create)
    PROPERTIES=$(echo "$INPUT" | jq '{
      properties: {
        email: .contact.email,
        firstname: .contact.first_name,
        lastname: .contact.last_name,
        company: .contact.custom_fields.company,
        jobtitle: .contact.custom_fields.role
      }
    }')

    RESPONSE=$(curl -s -w "\n%{http_code}" \
      -X POST "${BASE_URL}/crm/v3/objects/contacts" \
      -H "Authorization: Bearer ${HUBSPOT_API_KEY}" \
      -H "Content-Type: application/json" \
      -d "$PROPERTIES")
    ;;

  update)
    CONTACT_ID=$(echo "$INPUT" | jq -r '.contact.id')
    PROPERTIES=$(echo "$INPUT" | jq '{
      properties: {
        email: .contact.email,
        firstname: .contact.first_name,
        lastname: .contact.last_name
      }
    }')

    RESPONSE=$(curl -s -w "\n%{http_code}" \
      -X PATCH "${BASE_URL}/crm/v3/objects/contacts/${CONTACT_ID}" \
      -H "Authorization: Bearer ${HUBSPOT_API_KEY}" \
      -H "Content-Type: application/json" \
      -d "$PROPERTIES")
    ;;

  *)
    echo "{\"success\":false,\"error\":\"Unknown action: ${ACTION}\",\"platform\":\"hubspot\"}" >&2
    exit 1
    ;;
esac

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -n -1)

if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
  CONTACT_ID=$(echo "$BODY" | jq -r '.id // "unknown"')
  echo "{\"success\":true,\"id\":\"${CONTACT_ID}\",\"platform\":\"hubspot\"}"
else
  ERROR=$(echo "$BODY" | jq -r '.message // "Unknown error"')
  echo "{\"success\":false,\"error\":\"${HTTP_CODE} — ${ERROR}\",\"platform\":\"hubspot\"}" >&2
  exit 1
fi
