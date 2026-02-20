---
description: Analyze, enrich, and save X bookmarks to Obsidian
allowed-tools: Read, Write, Glob, Grep, Bash, WebFetch, AskUserQuestion, mcp__xbookmark__xbookmark_vault_info, mcp__xbookmark__xbookmark_set_config, mcp__xbookmark__xbookmark_usage, mcp__xbookmark__xbookmark_sync_all, mcp__xbookmark__xbookmark_delete_all, mcp__xbookmark__xbookmark_get_unprocessed, mcp__xbookmark__xbookmark_mark_processed, mcp__xbookmark__xbookmark_search_catalog, mcp__xbookmark__xbookmark_list_profiles, mcp__xbookmark__xbookmark_auth_status, mcp__firecrawl__firecrawl_scrape
---

# XBookmark Digest

Analyze bookmarks, enrich with external content, and save as organized notes to the Obsidian vault.

## Important: File Operations

All file read/write operations use the filesystem directly.
Do NOT use Obsidian MCP. Only use Read, Write, Glob tools.

### Resolve Vault Paths (first step, every run)

1. Call `xbookmark_vault_info()`
2. If `error` is NULL — use the returned paths:
   - `vault_path` — Obsidian vault root
   - `xbookmarks_path` — XBookmarks directory
   - `bookmarks_json_path` — full path to bookmarks.json
   - `index_json_path` — full path to index.json
   - `taxonomy_json_path` — `{xbookmarks_path}/taxonomy.json`
   - `catalog_json_path` — `{xbookmarks_path}/catalog.json`
   - `output_language` — configured note language (empty = not set yet)
   - `tags_in_english` — whether tags should be in English
   - Note paths: `{xbookmarks_path}/{category_folder}/{slug}.md`
   - Image paths: `{xbookmarks_path}/{category_folder}/images/`
3. If `error` is NOT NULL — **Initial Setup**:
   a. Call `xbookmark_set_config()` with no parameters (auto-detect)
   b. If one vault found, it is selected automatically
   c. If multiple vaults found, list them and let the user choose,
      then call `xbookmark_set_config(chosen_path)`
   d. If no vaults found, ask user: "What is your Obsidian vault path?"
   e. Call `xbookmark_vault_info()` again and continue

### Language Setup (first run only)

If `output_language` is empty (not configured yet):

1. Ask user with AskUserQuestion:
   - "What language should I use for note content and headings?"
     (e.g., English, Turkish, German, etc.)
2. Ask user with AskUserQuestion:
   - "Should tags be in English (e.g., `#ai`, `#agent`) or in the same language
     as the note content?"
3. Save preferences:
   `xbookmark_set_config(output_language="<lang>", tags_in_english=<bool>)`

After setup, use these values for all note generation.

### API Pricing Setup (first run only)

If `api_pricing` values are at defaults or haven't been verified recently:

1. Fetch the current X API pay-per-use pricing from the official docs:
   - Use `WebFetch` on `https://developer.x.com/en/portal/products`
     or search for "X API pricing per request" via `firecrawl_scrape`
   - Look for per-unit costs: post read, user read, DM event read
2. If current prices differ from stored values, update config:
   ```
   xbookmark_set_config(api_pricing={
     "post_read": <price>,
     "user_read": <price>,
     "dm_event_read": <price>
   })
   ```
3. Default prices (as of 2025): $0.005/post read, $0.01/user read,
   $0.01/DM event read. Use these if the pricing page cannot be fetched.

This enables `xbookmark_usage()` to compute estimated costs in the summary.

## Mode Selection

- `$ARGUMENTS` is non-empty — **Single tweet mode**: process given URL/ID only.
- `$ARGUMENTS` is empty — **Batch mode**: process all unprocessed bookmarks.

---

## Single Tweet Mode ($ARGUMENTS = URL or ID)

1. Check if tweet_id exists in bookmarks.json
2. If found, read from there; otherwise fetch via `xbookmark_get_tweet("$ARGUMENTS")`
3. Proceed to **Analysis & Enrichment** steps below
4. Save note with Write, update `index.json` and `taxonomy.json`

## Batch Mode ($ARGUMENTS empty)

### Step 1: Sync

1. `xbookmark_list_profiles()` — check auth status
2. `xbookmark_sync_all()` — download bookmarks from all accounts → bookmarks.json
3. Report results: how many tweets downloaded, how many skipped

### Step 2: Load Taxonomy (once)

1. Read `{taxonomy_json_path}` with Read (create empty structure if missing)
2. Memorize existing categories, tags, and their relationships
3. Use this information for consistent tagging when processing new tweets

**Note:** No need to read catalog.json in full.
Use `xbookmark_search_catalog(query, ...)` tool for merge decisions.

### Step 3: Batch Loop

Process unprocessed bookmarks in batches of **10** to avoid context overflow.
Each batch is a self-contained unit with its own checkpoint.

```
BATCH_SIZE = 10
batch_number = 0

LOOP:
  1. batch_number += 1
  2. result = xbookmark_get_unprocessed(limit=BATCH_SIZE)
  3. if result.count == 0 → EXIT LOOP (all done)
  4. Report: "Batch {batch_number}: {result.count} bookmark
     ({result.total_bookmarks - result.total_processed} remaining)"
  5. For each bookmark in result.bookmarks:
     → Apply Step 4 (Analysis & Enrichment)
     → Apply Step 5 (Save to Filesystem) — but SKIP metadata updates
  6. CHECKPOINT (after all bookmarks in this batch):
     a. xbookmark_mark_processed([...all tweet_ids in this batch...])
     b. Update taxonomy.json (counts, tags, sync_history)
     c. Update catalog.json (add/update entries for this batch)
  7. Report batch summary: notes created, categories used
  8. GO TO LOOP
```

**Why batches?**
- Prevents context window overflow (50+ bookmarks = too large)
- Each batch checkpoint ensures no data loss on session interruption
- Previously completed batches are already marked processed
- Taxonomy stays fresh across batches (updated at each checkpoint)

#### Category vs. Tag

**Category** = hierarchical folder path. Ordered and nested.
Each markdown file belongs to exactly one category path and is saved in that folder.
Example: `tools/ai-agents` → `{xbookmarks_path}/tools/ai-agents/my-note.md`

**Tag** = unordered metadata. A markdown file can have multiple tags.
In frontmatter: `tags: [ai, agent, automation]`.
Tags describe content properties, not folder location.

Example:
- Category: `tools/ai-agents` (folder path, singular)
- Tags: `[ai, agent, n8n, workflow, automation]` (multiple, unordered)

#### taxonomy.json Structure

Located at `{xbookmarks_path}/taxonomy.json`.
The `folder` fields are relative to `{xbookmarks_path}`.

```json
{
  "categories": {
    "ai-agents": {
      "folder": "tools/ai-agents",
      "description": "Autonomous AI agents, frameworks",
      "tags": ["ai", "agent", "automation", "llm"],
      "note_count": 5
    }
  },
  "tags": {
    "ai": {"count": 12, "related": ["llm", "agent", "ml"]},
    "python": {"count": 8, "related": ["library", "framework"]}
  },
  "sync_history": [
    {
      "date": "2026-02-19T00:07:02+00:00",
      "synced": 99,
      "processed": 67,
      "notes_created": 83,
      "profiles": ["pentafenol"]
    }
  ],
  "last_processed": "2026-02-19",
  "total_tweets_processed": 67,
  "total_notes_created": 83
}
```

**Path calculation:** `{xbookmarks_path}` + `/` + `folder` value.
Example: `{xbookmarks_path}/tools/ai-agents/` — full directory path.

**The agent uses this file to:**
- Know existing categories and folders — don't reinvent them
- Ensure tag consistency (don't use different tags for the same topic)
- Use related tags to route tweets to the correct group
- Detect tweets to merge (same category + similar tags via catalog search)
- Check existing categories before creating new ones
- Create nested subcategories when needed
  (e.g., `tools/ai-agents/`, `tools/dev/python/`)
  When creating subfolders, set the `folder` field in taxonomy.json accordingly

### Step 4: Analysis & Enrichment (per bookmark)

Apply the following steps for each bookmark in the current batch.

#### bookmarks.json Data Structure

Each bookmark entry contains these fields:

```json
{
  "tweet_id": "...",
  "text": "tweet text with expanded URLs",
  "author_id": "...",
  "author_username": "...",
  "author_name": "...",
  "created_at": "ISO 8601",
  "url": "https://x.com/.../status/...",
  "conversation_id": "...",
  "entities": [{"type": "url", "text": "...", "url": "expanded URL", "short_url": "t.co/..."}],
  "media": [{"type": "photo|video", "url": "...", "preview_image_url": "..."}],
  "thread": [{"text": "...", "entities": [...], "media": [...]}],
  "quoted_tweet": {"tweet_id": "...", "text": "...", "author_*": "...", "entities": [...], "media": [...]} | null,
  "source_profiles": ["default"],
  "synced_at": "ISO 8601"
}
```

**Important:** The `text` field already contains expanded URLs (not t.co).
Media URLs and quote tweet URLs have been extracted from text.

#### 4a. Content Analysis

- Read the `text` field — main tweet text (URLs already expanded)
- If `thread` array is non-empty, analyze the full thread
- If `quoted_tweet` exists, analyze the quoted tweet as well
- Analyze images in the `media` array (see **4a-img** step below)

**NOTE:** All tweet content is available in bookmarks.json.
There is NO need to fetch tweets via get_tweet.

#### 4a-img. Image Analysis and Saving

If the tweet has images in the `media` array, download, analyze, and link to note:

**Download and Save:**

1. For each `type: "photo"` in the `media` array, get the `url` field
2. Determine the save folder:
   - Note path: `{xbookmarks_path}/{category_folder}/{slug}.md`
   - Image folder: `{xbookmarks_path}/{category_folder}/images/`
3. Create `images/` folder if it doesn't exist (Bash: `mkdir -p`)
4. Download the image (Bash: `curl -sL -o "{image_path}" "{image_url}"`)
   - Filename: content-relevant slug + sequence number
   - Example: `droidclaw-architecture-1.png`, `fastapi-benchmark-2.jpg`
   - Extension: extract from URL (usually `.jpg` or `.png`)
5. For video (`type: "video"`) only download `preview_image_url` if available

**Analysis:**

6. Read the downloaded image with Read and analyze its content:
   - Screenshots → extract text/code/UI information
   - Diagrams → summarize the structure
   - Infographics → list data points
   - Code screenshots → transcribe code as text
   - Other → write image description
7. Add image description to the note's key points section

**Markdown Link in Note:**

8. Add a relative markdown image link in the note:
   - `![description](images/{image_filename})`
   - Example: `![Architecture diagram](images/droidclaw-architecture-1.png)`

**IMPORTANT:** Analyze every image — the tweet's actual content is
sometimes in the image, not the text (screenshots, code, diagrams, etc.).

#### 4b. External Link Analysis

Detect and research **non-X URLs** in the tweet text and entities:

| URL Type | Action |
|----------|--------|
| GitHub repo | Fetch README via `firecrawl_scrape`, summarize the project |
| Article/blog | Fetch content via `firecrawl_scrape`, summarize |
| Documentation | Fetch relevant pages via `firecrawl_scrape` |
| Other | Save URL as reference |

SKIP X-internal URLs (x.com, twitter.com) — content is already
available in `quoted_tweet` or `thread` fields.

#### 4c. Determine Category & Tags (refer to taxonomy.json)

**Category determination (folder path):**
1. Review existing categories in `taxonomy.json`
2. If tweet content fits an existing category, use it
3. If not, create a new category (and add to taxonomy)
4. Category = nested folder path. Example: `tools/ocr-document`
   File is saved as `{xbookmarks_path}/tools/ocr-document/{slug}.md`

**Tag determination (unordered metadata):**
5. When selecting tags, consult `taxonomy.json["tags"]`:
   - Use existing tags when available (consistency)
   - Use `related` info to select the right tags
   - Select 3-5 tags
6. Tags are NOT categories. Notes in different categories can share
   the same tags

**Tag language:** If `tags_in_english` is true, write all tag values in English
(e.g., `ai`, `agent`, `python`). If false, write tags in the configured
`output_language` (e.g., `yapay-zeka`, `ajan`).

**Priority:**
7. Assign a priority score: 5=urgent action, 3=important, 1=reference

#### 4d. Merge Decision

Some tweets cover the same topic. Check for merging:

1. Search for similar notes with `xbookmark_search_catalog(query, category=...)`
   - Use the tweet's keywords as the query
   - Use the determined category as the category filter
2. Is there an existing note with the same category + similar tags?
3. If yes and content is related → append to existing note
4. If no → create a new note

When merging, add the new tweet reference to the existing note's
sources section.

### Step 5: Save to Filesystem

#### File Naming

- Filename is a slug derived from tweet content: `{slug}.md`
- Example: `droidclaw-ai-agent.md`, `fastapi-best-practices.md`
- Slug: lowercase, hyphens instead of spaces, no special characters
- If multiple tweets were merged, choose a meaningful common title

#### Save Process

1. Generate note content (per template below)
2. Write to `{xbookmarks_path}/{category_folder}/{slug}.md`
3. Update `index.json`:
   - Call `xbookmark_mark_processed([list_of_processed_tweet_ids])`
   - Dedup is automatic, atomic write guaranteed
   - **In batch mode:** call once per batch at checkpoint (Step 3.6a)
   - **In single tweet mode:** call immediately after the tweet is processed
4. Update `taxonomy.json`:
   - Add new category to `categories` if created
   - Update tag counts (`count`)
   - Update `related` relationships if new ones discovered
   - Update `note_count` values
   - Add new entry to `sync_history` array
   - Update `last_processed`, `total_tweets_processed`, `total_notes_created`
5. Update `catalog.json`:
   - Read `{catalog_json_path}` with Read (assume `[]` if missing)
   - Add or update an entry for each new/updated note
   - Write the updated JSON with Write

#### index.json Structure

```json
{
  "processed": [
    "2023723512712827299",
    "2023456789012345678"
  ]
}
```

Only a list of processed tweet_ids. Nothing else.

#### catalog.json Structure

Located at `{xbookmarks_path}/catalog.json`.
Contains one entry per note. Agent searches this for reference lookups.

```json
[
  {
    "file": "tools/ai-agents/droidclaw-ai-agent.md",
    "title": "DroidClaw - AI Agent for Android",
    "summary": "Tool that turns old Android phones into autonomous AI agents.",
    "category": "ai-agents",
    "tags": ["ai", "agent", "android", "automation"],
    "urls": ["https://github.com/user/droidclaw"],
    "priority": 3,
    "source_tweets": ["2023723512712827299"]
  }
]
```

Fields:
- `file`: file path relative to `{xbookmarks_path}`
- `title`: note title
- `summary`: 1-2 sentence summary
- `category`: category key from taxonomy.json
- `tags`: tag list
- `urls`: external URLs (GitHub, articles, etc.)
- `priority`: 1-5 (1=reference, 3=important, 5=urgent)
- `source_tweets`: source tweet IDs

#### Note Template

Write all note content (title, headings, body text) in `{output_language}`.
Frontmatter keys remain in English. Tag values depend on `tags_in_english` setting.

```markdown
---
tags: [{tags, unordered}]
category: "{category_folder_path}"
priority: {priority}
---

# {Title Derived From Content}

## {Summary}
{2-3 sentence summary}

## {Key Points}
- {Point 1}
- {Point 2}

## {Actions}
- [ ] {Action items, if any}

## {Sources}
- [{author_username} - {short description}]({tweet_url}) ({date})
- {External link descriptions and URLs}
- [[Wikilink]] to related notes
```

Section headings like "Summary", "Key Points", "Actions", "Sources" must be
written in `{output_language}`. For example, in Turkish: "Ozet", "Onemli Noktalar",
"Aksiyonlar", "Kaynaklar".

**Note:** If multiple tweets were merged, each tweet is listed as a
separate line in the sources section.

### Step 6: Summary Report and Cleanup Offer

After the batch loop completes (all unprocessed bookmarks processed),
present to the user:

1. **Summary report:**
   - Total tweets processed (across all batches)
   - Number of batches completed
   - Distribution by category
   - Notes created / updated
   - High-priority action items
   - Cross-references created

2. **Cleanup offer:**
   - "Processing complete. Would you like me to delete the bookmarks from X?"
   - If user confirms → call `xbookmark_delete_all()`
   - If user declines → do not delete, finish

## Rules

- **CRITICAL:** All note and image files are saved under `{xbookmarks_path}/`,
  NOT the vault root. `xbookmarks_path` comes from `xbookmark_vault_info()`
  and varies based on the `xbookmarks_folder` config (default: `XBookmarks`).
  The `folder` values in taxonomy.json are relative to `{xbookmarks_path}`.
  Example: `{xbookmarks_path}/tools/ai-agents/my-note.md`
- Write all note content in `{output_language}` (from config)
- Write tags in English if `tags_in_english` is true, otherwise in `{output_language}`
- Regardless of the source tweet's language, produce output in `{output_language}`
- Tweets can be standalone notes or merged when related
- Trust bookmarks.json for tweet data — do not make extra API calls
- Only fetch external links (GitHub, articles, etc.) via web tools
- Refer to taxonomy.json for category and tag selection — ensure consistency
- Update catalog.json after each note save (add or update entry)
- Skip tweets that produce errors — continue with the rest
- NEVER delete X bookmarks without user confirmation
- Do NOT use Obsidian MCP tools — use only filesystem tools (Read/Write/Glob)
- **Batch discipline:** Always process in batches of 10. After each batch,
  checkpoint (mark_processed + update metadata) before fetching the next batch.
  This prevents data loss on session interruption.
