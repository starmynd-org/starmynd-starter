---
title: "POST /api/cli/pull"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, api, pull]
---

# POST /api/cli/pull

Download full workspace state as JSON. Used by `starmynd pull`.

## Request

```
POST /api/cli/pull
Authorization: Bearer <token>
Content-Type: application/json
X-StarMynd-CLI: true
X-Workspace-ID: <workspace-uuid>
```

**Body (optional):**
```json
{
  "only": ["agent", "workflow"],
  "include_archived": false
}
```

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `only` | string[] | all types | Filter by entity type (agent, workflow, skill, rule, knowledge) |
| `include_archived` | boolean | false | Include archived entities |

## Response

```json
{
  "workspace_id": "uuid",
  "workspace_slug": "my-workspace",
  "pulled_at": "2026-04-16T10:00:00.000Z",
  "entities": [
    {
      "id": "uuid",
      "type": "agent",
      "slug": "morning-briefer",
      "title": "Morning Briefer",
      "description": "Daily priority briefing agent",
      "content": "Agent instructions...",
      "tags": ["starter", "daily"],
      "metadata": {},
      "status": "active",
      "components": [
        {
          "id": "uuid",
          "component_type": "persona",
          "title": "Persona",
          "content": "You are a morning briefing specialist...",
          "sort_order": 0,
          "include_in_prompt": true
        }
      ],
      "updated_at": "2026-04-16T09:00:00.000Z"
    }
  ],
  "namespaces": [
    {
      "id": "uuid",
      "name": "Agent Playbooks",
      "slug": "agent-playbooks",
      "description": "Reusable techniques for agents",
      "visibility": "workspace",
      "default_render_mode": "text",
      "node_count": 45
    }
  ],
  "governance": {
    "budget_configs": [],
    "model_roles": [],
    "model_role_assignments": []
  }
}
```

## Rate Limit

Read tier: 100 requests/min

## Auth

Requires valid JWT. All authenticated workspace members can pull.

---

# GET /api/cli/diff

Return entity hashes for local diff comparison. Used by `starmynd diff`.

## Request

```
GET /api/cli/diff
Authorization: Bearer <token>
X-StarMynd-CLI: true
X-Workspace-ID: <workspace-uuid>
```

No body.

## Response

```json
{
  "workspace_id": "uuid",
  "entries": [
    {
      "id": "uuid",
      "type": "agent",
      "slug": "morning-briefer",
      "hash": "a1b2c3d4e5f6g7h8",
      "updated_at": "2026-04-16T09:00:00.000Z"
    }
  ],
  "generated_at": "2026-04-16T10:00:00.000Z"
}
```

**Hash computation:** SHA256 of JSON payload containing type, slug, title, description, content, tags, metadata, status. Truncated to 16 hex characters.

**Ordering:** Entries sorted by type, then slug.

## Rate Limit

Read tier: 100 requests/min
