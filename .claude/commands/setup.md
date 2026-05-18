# StarMynd Workspace Setup

Connect this local workspace to your StarMynd account using the StarMynd CLI.

## Steps

### Step 1: Check Prerequisites

Check if the StarMynd CLI is installed by running `starmynd --version` via shell.

If not installed, tell the user:
```
Install the StarMynd CLI first:
  npm install -g @starmynd1/cli
```

Check if `.starmynd/config.yaml` already exists. If it does, read it and show current connection status by running `starmynd status`.

### Step 2: Run starmynd init

Run `starmynd init` via shell. This handles the interactive setup:

1. Prompts for workspace slug
2. Prompts for API key (or Enter for OAuth browser flow)
3. Verifies credentials against the API
4. Creates `.starmynd/config.yaml` with workspace details
5. Runs an initial pull to populate `.starmynd/GUIDE.md`
6. Shows the welcome screen

If the user already has their slug and API key ready, they can skip prompts:
```bash
starmynd init --slug my-workspace --api-key sk-their-key
```

If the user doesn't have an API key yet, explain:
- Log into StarMynd at https://app.starmynd.com
- Go to Settings > API Keys
- Click "Create API Key"
- Copy the key (it's only shown once)

Or they can use OAuth (just press Enter when prompted for API key), which opens a browser flow.

### Step 3: Verify Connection

After init completes, run `starmynd status` via shell to confirm:
- API is reachable
- Auth is valid
- Workspace is connected

### Step 4: Pull Workspace State

If init didn't auto-pull, run `starmynd pull` via shell to populate the local `.starmynd/` directory with entity YAML files and regenerate `GUIDE.md`.

### Step 5: Done

Confirm setup is complete. Show the user what's now available:

```
Setup complete. Your workspace is connected.

.starmynd/config.yaml  - Workspace connection (gitignored)
.starmynd/GUIDE.md     - Workspace entity summary

Next steps:
  /validate    - Check local entities against StarMynd schemas
  /push        - Upload entities to your workspace
  /build agent - Create your first StarMynd-conformant agent
  /status      - Check workspace health anytime
```

## Reference

CLI init docs: `tools/cli/entities.md` (init section)
CLI auth docs: `tools/cli/auth.md`
