# StarMynd Workspace Setup

Connect this local workspace to your StarMynd account.

## Steps

### Step 1: Check Current State

Read `.starmynd/config.example.yaml` to understand the configuration format.
Check if `.starmynd/config.yaml` already exists. If it does, read it and show current connection status.

### Step 2: Gather Credentials

Ask the user:
1. **Workspace slug**: What is your StarMynd workspace slug? (found in Settings > General)
2. **API key**: What is your StarMynd API key? (found in Settings > API Keys)

If the user doesn't have an API key yet, explain:
- Log into StarMynd
- Go to Settings > API Keys
- Click "Create API Key"
- Copy the key (it's only shown once)

### Step 3: Create Config

Create `.starmynd/config.yaml` with the user's values:

```yaml
workspace:
  slug: "[user's slug]"
  id: ""

auth:
  method: "api-key"
  api_key: "[user's key]"

sync:
  auto_validate: true
  default_namespace: ""
  exclude:
    - "outputs/"
    - "memory/"
    - ".claude/"
```

Remind the user: This file is gitignored. Their API key is safe.

### Step 4: Verify Connection

Tell the user to run `starmynd auth status` to verify the connection.

### Step 5: Pull Workspace State

Suggest running `starmynd pull` to populate `.starmynd/GUIDE.md` with their workspace state.

### Step 6: Done

Confirm setup is complete. Suggest next steps:
- `/validate` to check local entities
- `/push` to upload entities to StarMynd
- `/build agent` to create their first StarMynd-conformant agent
