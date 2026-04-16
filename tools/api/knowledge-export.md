---
title: "GET /api/knowledge/export"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, api, knowledge, export]
---

# GET /api/knowledge/export

Export a namespace as a ZIP file. Used by `starmynd kb pull`.

## Request

```
GET /api/knowledge/export?namespace_id=<uuid>
Authorization: Bearer <token>
X-StarMynd-CLI: true
```

**Query Parameters:**

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| `namespace_id` | UUID | yes | Namespace to export |

## Response

**Headers:**
```
Content-Type: application/zip
Content-Disposition: attachment; filename="namespace-slug-export.zip"
```

**Body:** Binary ZIP file

### ZIP Contents

**Visual nodes** (render_mode = visual, or html_content present):
- Exported as `.html` files
- Filename: slugified title, max 80 chars

**Text nodes:**
- Exported as `.md` files with YAML frontmatter:

```markdown
---
title: "Article Title"
node_type: fact
id: uuid
tags: [tag1, tag2]
domain: marketing
source_url: https://example.com
created_at: 2026-04-16T10:00:00Z
updated_at: 2026-04-16T10:00:00Z
---

Node content here...
```

### Slug Rules for Filenames

- Lowercase
- Alphanumeric with hyphens
- Max 80 characters
- Non-alphanumeric characters replaced with hyphens
- Leading/trailing hyphens removed

## Rate Limit

Read tier: 100 requests/min

## Auth

All authenticated workspace members can export.

## Error Handling

| Status | Cause |
|--------|-------|
| 400 | Missing or invalid namespace_id |
| 404 | Namespace not found or not in workspace |
| 401 | Not authenticated |
