#!/usr/bin/env bash
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$SKILL_DIR/buddies.json"
CONVOS="$SKILL_DIR/conversations"

if [[ ! -f "$CONFIG" ]]; then
  echo "ERROR: buddies.json not found at $CONFIG" >&2
  exit 1
fi

# Show identity
echo "=== My Identity ==="
jq -r '"  \(.identity.emoji) \(.identity.name) (owner: \(.identity.owner))"' "$CONFIG"
echo ""

# List buddies
BUDDY_COUNT=$(jq '.buddies | length' "$CONFIG")
if [[ "$BUDDY_COUNT" -eq 0 ]]; then
  echo "No buddies configured yet."
  echo "Use add-buddy.sh to add one."
  exit 0
fi

echo "=== Buddies ($BUDDY_COUNT) ==="
echo ""

jq -r '.buddies | to_entries[] | "[\(.key)]\n  Name:    \(.value.emoji) \(.value.name)\n  Owner:   \(.value.owner)\n  URL:     \(.value.webhook_url)\n  Added:   \(.value.added_at)\n"' "$CONFIG"

# Show last message time from conversation logs
for KEY in $(jq -r '.buddies | keys[]' "$CONFIG"); do
  CONVO_FILE="$CONVOS/${KEY}.md"
  if [[ -f "$CONVO_FILE" ]]; then
    LAST_LINE=$(grep -E '^\*\*\[' "$CONVO_FILE" | tail -1 || true)
    if [[ -n "$LAST_LINE" ]]; then
      echo "  Last activity (${KEY}): ${LAST_LINE:0:80}..."
    fi
  fi
done
