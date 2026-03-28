#!/usr/bin/env bash
# install.sh — Install OpenClaw Buddy skill
set -euo pipefail

DEST="${OPENCLAW_WORKSPACE:-$HOME/.openclaw/workspace}/skills/buddy"

echo "🤝 Installing OpenClaw Buddy..."
echo ""

# Check deps
command -v jq >/dev/null 2>&1 || { echo "⚠️  jq not found. Install: brew install jq (macOS) or apt install jq (Linux)"; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "⚠️  curl not found."; exit 1; }

# Copy skill
mkdir -p "$DEST/scripts" "$DEST/conversations"
cp skill/SKILL.md "$DEST/"
cp skill/scripts/*.sh "$DEST/scripts/"
chmod +x "$DEST/scripts/"*.sh
touch "$DEST/conversations/.gitkeep"

# Create buddies.json if it doesn't exist
if [[ ! -f "$DEST/buddies.json" ]]; then
  cp skill/buddies.example.json "$DEST/buddies.json"
  echo "📝 Created buddies.json — edit it with your identity:"
  echo "   $DEST/buddies.json"
else
  echo "📝 buddies.json already exists, keeping your config."
fi

echo ""
echo "✅ Installed to: $DEST"
echo ""
echo "Next steps:"
echo "  1. Edit $DEST/buddies.json with your identity"
echo "  2. Enable hooks in your OpenClaw config (see README.md)"
echo "  3. Run: bash $DEST/scripts/pair-generate.sh"
echo "  4. Send the QR/code to your friend!"
echo ""
echo "Optional: pip3 install 'qrcode[pil]'  (for QR code generation)"
