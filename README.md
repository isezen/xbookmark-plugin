# ⚠️ DEPRECATED — Merged into [XBookmarks](https://github.com/isezen/XBookmarks)

This plugin has been merged into the main XBookmarks repository.

**New install command:**

```
/plugin marketplace add isezen/XBookmarks
/plugin install xbookmark@XBookmarks
```

---

# XBookmark Plugin for Claude Code

A Claude Code plugin that syncs X/Twitter bookmarks to your Obsidian vault
with AI-powered analysis and categorization.

## What It Does

- **MCP Server** — 20+ tools for bookmark sync, search, delete, tweet fetch,
  usage stats, and profile management via the X API v2
- **`/xbookmark:digest`** — AI command that analyzes bookmarks, fetches
  external links (GitHub READMEs, articles), categorizes content, and saves
  enriched notes to your Obsidian vault

## Prerequisites

- [Claude Code](https://claude.ai/code) v1.0.33+
- Python 3.10+
- [X Developer Account](https://developer.x.com/) with API credentials
  (Basic tier minimum)
- [Obsidian](https://obsidian.md/) vault (for note storage)

## Installation

### 1. Set X API Credentials

Add to your shell config (`~/.bashrc`, `~/.zshrc`, or `~/.config/fish/config.fish`):

```bash
export X_CLIENT_ID="your_oauth2_client_id"
export X_CLIENT_SECRET="your_client_secret"          # optional
export X_REDIRECT_URI="http://localhost:8080/callback" # optional
```

Get these from the [X Developer Portal](https://developer.x.com/en/portal/dashboard) →
your app → "Keys and tokens" → OAuth 2.0 Client ID.

### 2. Install the Plugin

In Claude Code:

```
/plugin marketplace add isezen/xbookmark-plugin
/plugin install xbookmark@xbookmark-plugin
```

### 3. Restart Claude Code

On first start, the plugin automatically installs the XBookmark MCP server
from GitHub (`pip install git+https://github.com/isezen/XBookmarks.git`).

### 4. Authenticate with X

```
Call xbookmark_auth_login() to authenticate with your X account.
```

Claude will open your browser for OAuth authorization.

### 5. Configure Obsidian Vault

On first run of `/xbookmark:digest`, the plugin will:
1. Auto-detect your Obsidian vault (or ask you to choose)
2. Ask your preferred note language
3. Ask your tag language preference

## Usage

### Batch Mode — Process All Bookmarks

```
/xbookmark:digest
```

Syncs all bookmarks, analyzes content, fetches external links, categorizes,
and saves organized notes to your Obsidian vault.

### Single Tweet Mode

```
/xbookmark:digest https://x.com/user/status/123456789
```

Process a specific tweet URL or ID.

### Direct MCP Tools

You can also call MCP tools directly:

```
xbookmark_sync()           — Download bookmarks from X
xbookmark_list()           — List all bookmarks
xbookmark_search_bookmarks("query") — Search local bookmarks
xbookmark_usage()          — Check API usage and costs
xbookmark_auth_status()    — Check authentication status
```

## Optional: Firecrawl MCP

For richer external link analysis (GitHub READMEs, blog articles),
install [Firecrawl MCP](https://github.com/mendableai/firecrawl-mcp-server)
separately. Without it, the digest command still works but skips
external link enrichment.

## X API Scopes Required

- `bookmark.read` — Read bookmarks
- `bookmark.write` — Delete bookmarks (optional cleanup)
- `tweet.read` — Read tweet content
- `users.read` — Read user profiles
- `offline.access` — Refresh tokens

## Troubleshooting

**MCP server not starting:**
The plugin auto-installs the server on first run. If it fails, install manually:

```bash
pip install git+https://github.com/isezen/XBookmarks.git
```

**Authentication errors:**
Ensure `X_CLIENT_ID` is set in your environment before starting Claude Code.

**Plugin not found:**
Run `/plugin marketplace update xbookmark-plugin` to refresh.

## License

MIT
