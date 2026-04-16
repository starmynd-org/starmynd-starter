---
title: "POST /api/knowledge/upload"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, api, knowledge, upload]
---

# POST /api/knowledge/upload

Bulk upload knowledge graph nodes. Used by `starmynd kb upload` and `starmynd kb upload-dir`.

## Request

```
POST /api/knowledge/upload
Authorization: Bearer <token>
Content-Type: application/json
X-StarMynd-CLI: true
X-Workspace-ID: <workspace-uuid>
```

**Body:**
```json
{
  "namespace_id": "uuid",
  "nodes": [
    {
      "title": "Hero Section",
      "content": "A hero section for email campaigns",
      "node_type": "visual",
      "namespace_id": "uuid",
      "tags": ["email", "hero"],
      "domain": "marketing",
      "html_content": "<div class='hero'>...</div>",
      "component_type": "section",
      "render_mode": "visual",
      "source_type": "cli_upload",
      "source_url": "data/html-library/email/hero-section.html",
      "confidence": 1.0
    }
  ]
}
```

### Node Fields

| Field | Type | Required | Constraints |
|-------|------|----------|-------------|
| `title` | string | yes | Max 500 chars |
| `content` | string | yes | Max 500,000 chars. For visual nodes, this is a description. |
| `node_type` | string | no | text, visual, fact, concept, playbook, source, strategy |
| `namespace_id` | string | no | UUID. Overrides batch-level namespace_id. |
| `tags` | string[] | no | Filtering tags |
| `domain` | string | no | Knowledge domain |
| `html_content` | string | no | HTML body for visual nodes |
| `component_type` | string | no | section, template, module, snippet, custom |
| `render_mode` | string | no | text or visual |
| `source_type` | string | no | cli_upload, ingestion, manual |
| `source_url` | string | no | Original file path or URL |
| `confidence` | number | no | 0.0 to 1.0 |

### Limits

- Max 100 nodes per batch
- Title: max 500 chars
- Content: max 500,000 chars

## Response

```json
{
  "created": 5,
  "errors": [
    {
      "index": 3,
      "title": "Bad Node",
      "message": "Title is required"
    }
  ]
}
```

**Status codes:**
- 201: All nodes created
- 200: Partial success (some created, some errored)
- 400: All nodes failed

## Processing

For each node:
1. Validate title (required, 500 char max)
2. Validate content (required, 500K char max)
3. Validate node_type, source_type, render_mode, component_type against allowed values
4. Validate per-node namespace (if different from batch default)
5. Generate embedding via AI model
6. Insert into knowledge_nodes table with all fields

Embeddings are generated server-side. No client-side embedding needed.

## Rate Limit

Write tier: 30 requests/min

## Auth

Requires valid JWT with owner, admin, or member role.
