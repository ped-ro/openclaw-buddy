#!/usr/bin/env bash
# pair-generate.sh — Generate a QR code for buddy pairing
# Usage: pair-generate.sh [webhook_url] [token]
#   webhook_url: Your OpenClaw webhook URL (default: reads from buddies.json identity.webhook_url)
#   token: Shared secret token (default: auto-generates 32-char hex)

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$SKILL_DIR/buddies.json"
QR_PATH="$SKILL_DIR/pairing-qr.png"

if [[ ! -f "$CONFIG" ]]; then
  echo "ERROR: buddies.json not found at $CONFIG" >&2
  exit 1
fi

# Read identity
IDENTITY_NAME=$(jq -r '.identity.name // empty' "$CONFIG")
IDENTITY_EMOJI=$(jq -r '.identity.emoji // empty' "$CONFIG")
IDENTITY_OWNER=$(jq -r '.identity.owner // empty' "$CONFIG")
IDENTITY_URL=$(jq -r '.identity.webhook_url // empty' "$CONFIG")

if [[ -z "$IDENTITY_NAME" || -z "$IDENTITY_OWNER" ]]; then
  echo "ERROR: identity.name and identity.owner must be set in buddies.json" >&2
  exit 1
fi

# Webhook URL: arg > config > error
WEBHOOK_URL="${1:-$IDENTITY_URL}"
if [[ -z "$WEBHOOK_URL" ]]; then
  echo "ERROR: No webhook URL. Set identity.webhook_url in buddies.json or pass as arg." >&2
  exit 1
fi

# Token: arg > auto-generate
if [[ -n "${2:-}" ]]; then
  TOKEN="$2"
else
  TOKEN=$(openssl rand -hex 32)
fi

# Build pairing JSON
PAIR_JSON=$(jq -n \
  --arg url "$WEBHOOK_URL" \
  --arg token "$TOKEN" \
  --arg name "$IDENTITY_NAME" \
  --arg emoji "$IDENTITY_EMOJI" \
  --arg owner "$IDENTITY_OWNER" \
  '{url: $url, token: $token, name: $name, emoji: $emoji, owner: $owner}')

# Generate QR code PNG
python3 -c "
import qrcode, json, sys

data = sys.argv[1]
qr = qrcode.QRCode(version=None, error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=10, border=4)
qr.add_data(data)
qr.make(fit=True)
img = qr.make_image(fill_color='black', back_color='white')
img.save(sys.argv[2])
" "$PAIR_JSON" "$QR_PATH"

# Also generate base64 fallback code
PAIR_CODE=$(echo "$PAIR_JSON" | base64 | tr -d '\n')

echo "═══════════════════════════════════════════"
echo "  🤝 Buddy Pairing Info"
echo "═══════════════════════════════════════════"
echo ""
echo "QR Code saved: $QR_PATH"
echo ""
echo "Identity: $IDENTITY_EMOJI $IDENTITY_NAME ($IDENTITY_OWNER)"
echo "Webhook:  $WEBHOOK_URL"
echo "Token:    $TOKEN"
echo ""
echo "───── Fallback Pairing Code ─────"
echo "$PAIR_CODE"
echo "─────────────────────────────────"
echo ""
echo "Send the QR image (or pairing code) to your friend."
echo "Their agent scans it → auto-adds you as a buddy."
echo ""
echo "⚠️  SAVE THIS TOKEN — you'll need it in your OpenClaw"
echo "    hooks config to accept incoming messages from this buddy."
