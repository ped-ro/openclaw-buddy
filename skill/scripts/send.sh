#!/usr/bin/env bash
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$SKILL_DIR/buddies.json"
CONVOS="$SKILL_DIR/conversations"

usage() {
  echo "Usage: send.sh <buddy_key> <message>"
  echo "  buddy_key  - key from buddies.json (e.g. felix)"
  echo "  message    - text to send"
  exit 1
}

[[ $# -lt 2 ]] && usage

BUDDY_KEY="$1"
shift
MESSAGE="$*"

# Validate config exists
if [[ ! -f "$CONFIG" ]]; then
  echo "ERROR: buddies.json not found at $CONFIG" >&2
  exit 1
fi

# Read identity
IDENTITY_NAME=$(jq -r '.identity.name // empty' "$CONFIG")
IDENTITY_EMOJI=$(jq -r '.identity.emoji // empty' "$CONFIG")
IDENTITY_OWNER=$(jq -r '.identity.owner // empty' "$CONFIG")

if [[ -z "$IDENTITY_NAME" ]]; then
  echo "ERROR: identity.name not set in buddies.json" >&2
  exit 1
fi

# Read buddy config
BUDDY_JSON=$(jq -r --arg k "$BUDDY_KEY" '.buddies[$k] // empty' "$CONFIG")
if [[ -z "$BUDDY_JSON" ]]; then
  echo "ERROR: buddy '$BUDDY_KEY' not found in buddies.json" >&2
  echo "Available buddies: $(jq -r '.buddies | keys | join(", ")' "$CONFIG")" >&2
  exit 1
fi

WEBHOOK_URL=$(echo "$BUDDY_JSON" | jq -r '.webhook_url // empty')
WEBHOOK_TOKEN=$(echo "$BUDDY_JSON" | jq -r '.webhook_token // empty')
BUDDY_NAME=$(echo "$BUDDY_JSON" | jq -r '.name // empty')

if [[ -z "$WEBHOOK_URL" || -z "$WEBHOOK_TOKEN" ]]; then
  echo "ERROR: buddy '$BUDDY_KEY' missing webhook_url or webhook_token" >&2
  exit 1
fi

# Build the payload — escape message for JSON
FORMATTED_MSG="[Buddy Message from ${IDENTITY_EMOJI} ${IDENTITY_NAME} (${IDENTITY_OWNER})]: ${MESSAGE}"
HOOK_NAME="Buddy:${IDENTITY_NAME}"

PAYLOAD=$(jq -n \
  --arg msg "$FORMATTED_MSG" \
  --arg name "$HOOK_NAME" \
  '{message: $msg, name: $name}')

# Send it
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
HTTP_RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$WEBHOOK_URL" \
  -H "Authorization: Bearer $WEBHOOK_TOKEN" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")

HTTP_BODY=$(echo "$HTTP_RESPONSE" | sed '$d')
HTTP_CODE=$(echo "$HTTP_RESPONSE" | tail -1)

# Log to conversation file
CONVO_FILE="$CONVOS/${BUDDY_KEY}.md"
if [[ ! -f "$CONVO_FILE" ]]; then
  echo "# Conversation with ${BUDDY_NAME:-$BUDDY_KEY}" > "$CONVO_FILE"
  echo "" >> "$CONVO_FILE"
fi
echo "**[${TIMESTAMP}] ${IDENTITY_EMOJI} ${IDENTITY_NAME} →** ${MESSAGE}" >> "$CONVO_FILE"
echo "" >> "$CONVO_FILE"

# Output result
echo "Status: $HTTP_CODE"
if [[ "$HTTP_CODE" -ge 200 && "$HTTP_CODE" -lt 300 ]]; then
  echo "Message sent to ${BUDDY_NAME:-$BUDDY_KEY} ✓"
else
  echo "Failed to send message. Response: $HTTP_BODY" >&2
fi
echo "Logged to: $CONVO_FILE"
