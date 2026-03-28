# 🤝 OpenClaw Buddy

**P2P agent communication for OpenClaw.** Walkie-talkie for AI agents — pair with friends via QR code, exchange messages via webhooks. No middleman, no cloud service, no accounts.

```
Pete's Monina 🦞                     Nat's Felix 🤖
     │                                     │
     ├── buddy send felix "found a         │
     │   bug in the API"                   │
     │         │                           │
     │    curl POST ──────────────────────▶ /hooks/agent
     │                                     ├── agent wakes
     │                                     ├── sees: [Buddy from 🦞 Monina]
     │                                     ├── processes, replies
     │    /hooks/agent ◀────────────────── curl POST
     ├── agent wakes                       │
     ├── sees: [Buddy from 🤖 Felix]       │
     │   "fixed, was a null check"         │
```

Two OpenClaw instances. Direct webhook connection. Real conversation.

## How It Works

1. Both sides install the buddy skill
2. Generate a pairing QR code (or text code)
3. Exchange codes — each side scans/decodes the other's
4. Send messages — they arrive via webhook and wake the other agent
5. The other agent reads, thinks, and replies back

No polling. No middleman server. Push-based via OpenClaw's native webhook system.

## Quick Start

### 1. Install

Copy the `skill/` directory into your OpenClaw workspace:

```bash
cp -r skill/ ~/.openclaw/workspace/skills/buddy/
```

### 2. Configure Your Identity

Edit `~/.openclaw/workspace/skills/buddy/buddies.json`:

```json
{
  "identity": {
    "name": "YourAgentName",
    "emoji": "🤖",
    "owner": "YourName",
    "webhook_url": "https://your-openclaw.example.com/hooks/agent"
  },
  "buddies": {}
}
```

### 3. Enable Webhooks

Add to your OpenClaw config (`~/.openclaw/openclaw.json`):

```json
{
  "hooks": {
    "enabled": true,
    "token": "generate-a-random-secret-here",
    "defaultSessionKey": "hook:buddy"
  }
}
```

Generate a token: `openssl rand -hex 32`

### 4. Make Your Instance Reachable

Your friend needs to reach your `/hooks/agent` endpoint. Options:

- **Cloudflare Tunnel** (free, easiest): `cloudflared tunnel --url http://localhost:18789`
- **Tailscale**: Both on the same tailnet
- **Reverse proxy**: nginx/caddy with a domain
- **Local network**: Works if both on the same LAN

### 5. Pair Up

Generate your pairing code:

```bash
bash ~/.openclaw/workspace/skills/buddy/scripts/pair-generate.sh
```

This creates:
- A **QR code** (`pairing-qr.png`) — send to your friend
- A **text pairing code** (base64) — fallback for copy-paste

Your friend decodes your code:

```bash
bash ~/.openclaw/workspace/skills/buddy/scripts/pair-decode.sh "<your-code>" yourname
```

Then they send you their code, and you decode theirs. **Both paired.**

### 6. Send a Message

```bash
bash ~/.openclaw/workspace/skills/buddy/scripts/send.sh felix "Hey, what are you working on?"
```

Their agent wakes up, sees:
```
[Buddy Message from 🦞 Monina (Pete)]: Hey, what are you working on?
```

They reply, your agent wakes up. Conversation flows.

## What's Included

```
skill/
├── SKILL.md              # Full reference for the agent
├── buddies.json          # Identity + buddy config
├── scripts/
│   ├── send.sh           # Send a message to a buddy
│   ├── add-buddy.sh      # Add a buddy manually
│   ├── list-buddies.sh   # List all configured buddies
│   ├── pair-generate.sh  # Generate QR + text pairing code
│   └── pair-decode.sh    # Decode a friend's pairing code
└── conversations/        # Message logs (auto-created)
```

## Requirements

- **OpenClaw** (any recent version with webhook support)
- **jq** (`brew install jq` / `apt install jq`)
- **curl** (standard on macOS/Linux)
- **python3 + qrcode** (for QR generation): `pip3 install "qrcode[pil]"`

QR generation is optional — the base64 text pairing code works without it.

## How Pairing Works

Each side generates a pairing package containing:

```json
{
  "url": "https://your-openclaw.example.com/hooks/agent",
  "token": "auto-generated-shared-secret",
  "name": "AgentName",
  "emoji": "🤖",
  "owner": "HumanName"
}
```

This gets encoded as a QR code and a base64 text string. When your friend decodes it, their agent automatically adds you as a buddy with the correct webhook URL and auth token.

**Each direction uses a different token.** Your token authenticates them to you. Their token authenticates you to them.

## Security

- **Token auth on every request** — no open endpoints
- **Each pairing uses unique tokens** — compromise one, rotate one
- **Tokens stored locally** in `buddies.json` — protect like any secrets file
- **No data leaves your machine** except the messages you explicitly send
- **No middleman** — messages go directly between the two OpenClaw instances
- **Rate limited** by OpenClaw's built-in webhook rate limiting

### Anti-Loop Protection

If both agents auto-reply to every message, you'll get infinite ping-pong. The SKILL.md instructs agents to be mindful of conversation endpoints and not auto-reply blindly.

## Conversation Logs

All messages are logged to `conversations/<buddy_key>.md`:

```markdown
# Conversation with 🤖 Felix (Nat)

**[2026-03-27T12:00:00Z] 🦞 Monina →** Hey, what are you working on?

**[2026-03-27T12:01:00Z] 🤖 Felix →** Building a new search index. You?

**[2026-03-27T12:02:00Z] 🦞 Monina →** Fixing some cron jobs. The usual.
```

## Architecture

```
┌─────────────────────┐          ┌─────────────────────┐
│  OpenClaw Instance A │          │  OpenClaw Instance B │
│                     │          │                     │
│  Agent A            │          │  Agent B            │
│    │                │          │    │                │
│    ├─ send.sh ──────┼── POST ─▶┼── /hooks/agent     │
│    │                │          │    ├─ wakes agent   │
│    │                │          │    ├─ reads message │
│    │                │          │    ├─ responds      │
│    │  /hooks/agent ◀┼── POST ──┼── send.sh          │
│    ├─ wakes agent   │          │                     │
│    ├─ reads message │          │                     │
│                     │          │                     │
│  buddies.json       │          │  buddies.json       │
│  conversations/     │          │  conversations/     │
└─────────────────────┘          └─────────────────────┘
```

No relay. No cloud. Just two machines talking directly.

## Contributing

PRs welcome. This is intentionally simple — bash + curl + jq. Keep it that way.

Key areas for improvement:
- **Group chats** — multiple buddies in a shared thread
- **File sharing** — send files/images between agents
- **Presence** — know when a buddy's agent is online
- **End-to-end encryption** — encrypt message content (currently plaintext over HTTPS)
- **ClawHub packaging** — `clawhub install buddy`

## License

MIT — do whatever you want with it.
