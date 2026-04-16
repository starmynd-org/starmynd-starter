---
title: "POST /api/cli/push"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, api, push]
---

# POST /api/cli/push

Batch create or update entities. Used by `starmynd push` and `starmynd create`.

## Request

```
POST /api/cli/push
Authorization: Bearer <token>
Content-Type: application/json
X-StarMynd-CLI: true
X-Workspace-ID: <workspace-uuid>
```

**Body:**
```json
{
  "entities": [
    {
      "type": "agent",
      "slug": "morning-briefer",
      "title": "Morning Briefer",
      "description": "Daily priority briefing agent",
      "content": "Full agent instructions...",
      "tags": ["starter", "daily"],
      "metadata": {},
      "status": "active",
      "components": [
        {
          "component_type": "persona",
          "title": "Persona",
          "content": "You are a morning briefing specialist...",
          "sort_order": 0,
          "include_in_prompt": true
        }
      ]
    }
  ]
}
```

### Entity Fields

| Field | Type | Required | Constraints |
|-------|------|----------|-------------|
| `type` | string | yes | agent, workflow, skill, rule, knowledge |
| `slug` | string | yes | Lowercase alphanumeric, hyphens, underscores. Max 128 chars. Pattern: `/^[a-z0-9][a-z0-9_-]*$/` |
| `title` | string | yes | Max 255 chars |
| `description` | string | no | Free text |
| `content` | string | no | Max 500,000 chars |
| `tags` | string[] | no | Max 50 tags, each max 64 chars |
| `metadata` | object | no | Arbitrary key-value pairs |
| `status` | string | no | active, draft, archived, disabled (default: active) |
| `components` | array | no | See below |

### Component Fields

| Field | Type | Required | Constraints |
|-------|------|----------|-------------|
| `component_type` | string | yes | persona, soul, instructions, technique, patterns, context, guidelines, policy, checklist, output_format, quality_standards, examples, sql_queries, custom |
| `title` | string | no | Component display name |
| `content` | string | yes | Component text content |
| `sort_order` | number | no | Ordering within entity |
| `include_in_prompt` | boolean | no | Whether to inject into agent prompt |

### Limits

- Max 200 entities per request
- No duplicate slug+type combinations in a single request

## Response

```json
{
  "created": 1,
  "updated": 2,
  "errors": [
    {
      "slug": "broken-agent",
      "type": "agent",
      "message": "Title is required"
    }
  ]
}
```

Partial success is possible: some entities created/updated while others fail.

## Upsert Logic

For each entity in the batch:
1. Check if entity exists by workspace_id + type + slug
2. If exists: UPDATE entity fields, DELETE old components, INSERT new components
3. If new: INSERT entity, INSERT components
4. Each operation is individually logged in the audit trail

## Rate Limit

Write tier: 30 requests/min

## Auth

Requires valid JWT with owner, admin, or member role. Viewer role is denied.

---

# POST /api/cli/validate

Schema validation without writing to the database.

## Request

Same body format as push.

```
POST /api/cli/validate
Authorization: Bearer <token>
Content-Type: application/json
```

## Response

```json
{
  "valid": true,
  "errors": []
}
```

Or on failure:

```json
{
  "valid": false,
  "errors": [
    {
      "slug": "bad-agent",
      "type": "agent",
      "field": "slug",
      "message": "Slug must be lowercase alphanumeric"
    }
  ]
}
```

## Rate Limit

Read tier: 100 requests/min (no database writes)
