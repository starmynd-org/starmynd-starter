---
title: "starmynd auth"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, cli, auth]
---

# starmynd auth

Manage authentication with your StarMynd workspace.

## Commands

### auth login

Authenticate with StarMynd via API key or OAuth.

```bash
# OAuth login (opens browser)
starmynd auth login

# API key login
starmynd auth login --api-key sk-your-api-key
```

**Flags:**
- `--api-key <key>`: Use an API key instead of browser-based OAuth

**OAuth flow:** Opens your browser to StarMynd's authorization page. A local server on port 19275 receives the callback. The token is stored in `~/.starmynd/credentials.json` with 600 permissions. Times out after 2 minutes if no callback received.

**API key flow:** Verifies the key against `/api/cli/auth/status`, then stores credentials.

**After login:** Displays a welcome screen showing workspace name, entity counts, and available commands.

### auth status

Show current authentication status.

```bash
starmynd auth status
```

**Output:**
```
Authentication Status
  Email:     you@example.com
  Workspace: my-workspace (uuid-here)
  Auth type: OAuth
  Expires:   2026-05-16T00:00:00Z (valid)
```

### auth switch-workspace

Switch to a different workspace without re-authenticating.

```bash
starmynd auth switch-workspace other-workspace
```

Verifies workspace access with your current credentials before switching.

### auth logout

Remove stored credentials.

```bash
starmynd auth logout
```

Deletes `~/.starmynd/credentials.json`.

## Credential Storage

| File | Location | Contents |
|------|----------|----------|
| `credentials.json` | `~/.starmynd/` | API key or OAuth token, workspace ID/slug, email |

The file has 600 permissions (owner read/write only). Never commit this file.

## Error Handling

| Error | Cause | Fix |
|-------|-------|-----|
| "Invalid API key" | Key is wrong or expired | Generate a new key in Settings > API Keys |
| "OAuth login timed out" | Browser didn't complete flow in 2 minutes | Try again, ensure browser opens |
| "Cannot access workspace" | No membership in target workspace | Check permissions in StarMynd |
