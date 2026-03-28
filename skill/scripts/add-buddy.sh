#!/usr/bin/env bash
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$SKILL_DIR/buddies.json"
CONVOS="$SKILL_DIR/conversations"

usage() {
  echo "Usage: add-buddy.sh <key> <name> <emoji> <owner> <webhook_url> <webhook_token>"
  echo ""
  echo "  key           - short identifier (e.g. felix)"
  echo "  name          - display name (e.g. Felix)"
  echo "  emoji         - emoji identifier (e.g. 🤖)"
  echo "  owner         - buddy's human (e.g. Nat)"
  echo "  webhook_url   - their OpenClaw webhook endpoint"
  echo "  webhook_token - shared secret token"
  exit 1
}

[[ $# -lt 6 ]] && usage

KEY="$1"
NAME="$2"
EMOJI="$3"
OWNER="$4"
WEBHOOK_URL="$5"
WEBHOOK_TOKEN="$6"

# Validate config exists
if [[ ! -f "$CONFIG" ]]; then
  echo "ERROR: buddies.json not found at $CONFIG" >&2
  echo "Create it first with identity info." >&2
  exit 1
fi

ADDED_AT=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Add buddy using jq
UPDATED=$(jq \
  --arg k "$KEY" \
  --arg name "$NAME" \
  --arg emoji "$EMOJI" \
  --arg owner "$OWNER" \
  --arg url "$WEBHOOK_URL" \
  --arg token "$WEBHOOK_TOKEN" \
  --arg at "$ADDED_AT" \
  '.buddies[$k] = {name: $name, emoji: $emoji, owner: $owner, webhook_url: $url, webhook_token: $token, added_at: $at}' \
  "$CONFIG")

echo "$UPDATED" > "$CONFIG"

# Create conversation file
mkdir -p "$CONVOS"
CONVO_FILE="$CONVOS/${KEY}.md"
if [[ ! -f "$CONVO_FILE" ]]; then
  cat > "$CONVO_FILE" <<EOF
# Conversation with ${EMOJI} ${NAME} (${OWNER})

*Buddy added: ${ADDED_AT}*

---

EOF
fi

echo "✓ Added buddy '${KEY}': ${EMOJI} ${NAME} (${OWNER})"
echo "  Webhook: ${WEBHOOK_URL}"
echo "  Conversation log: ${CONVO_FILE}"
