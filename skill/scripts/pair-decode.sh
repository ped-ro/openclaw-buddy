#!/usr/bin/env bash
# pair-decode.sh — Decode a base64 pairing code and add as buddy
# Usage: pair-decode.sh <pairing_code> <buddy_key>
#   pairing_code: Base64-encoded pairing JSON (fallback for when QR isn't available)
#   buddy_key: Short key name for this buddy (e.g., "felix", "claude")

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if [[ -z "${1:-}" || -z "${2:-}" ]]; then
  echo "Usage: pair-decode.sh <pairing_code> <buddy_key>" >&2
  exit 1
fi

PAIR_CODE="$1"
BUDDY_KEY="$2"

# Decode
PAIR_JSON=$(echo "$PAIR_CODE" | base64 -d 2>/dev/null)
if [[ -z "$PAIR_JSON" ]]; then
  echo "ERROR: Failed to decode pairing code" >&2
  exit 1
fi

# Extract fields
URL=$(echo "$PAIR_JSON" | jq -r '.url // empty')
TOKEN=$(echo "$PAIR_JSON" | jq -r '.token // empty')
NAME=$(echo "$PAIR_JSON" | jq -r '.name // empty')
EMOJI=$(echo "$PAIR_JSON" | jq -r '.emoji // "🤖"')
OWNER=$(echo "$PAIR_JSON" | jq -r '.owner // empty')

if [[ -z "$URL" || -z "$TOKEN" || -z "$NAME" ]]; then
  echo "ERROR: Invalid pairing data — missing url, token, or name" >&2
  echo "Decoded: $PAIR_JSON" >&2
  exit 1
fi

echo "Decoded pairing info:"
echo "  Name:  $EMOJI $NAME ($OWNER)"
echo "  URL:   $URL"
echo "  Token: ${TOKEN:0:8}..."
echo ""

# Add buddy
"$SKILL_DIR/scripts/add-buddy.sh" "$BUDDY_KEY" "$NAME" "$EMOJI" "$OWNER" "$URL" "$TOKEN"

echo ""
echo "✅ $EMOJI $NAME added as buddy '$BUDDY_KEY'"
echo "You can now send messages: scripts/send.sh $BUDDY_KEY \"hello!\""
