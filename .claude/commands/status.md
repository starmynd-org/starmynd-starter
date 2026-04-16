# Workspace Status

Show the current state of your StarMynd workspace connection, cache, and entities.

## Steps

### Step 1: Run CLI Status

Run `starmynd status` via shell. This checks:
- API reachability
- Authentication status (valid/expired/missing)
- Cache freshness (time since last pull)
- Remote entity counts (agents, workflows, skills, rules, knowledge namespaces)

### Step 2: Local State

Additionally report:
- Whether `.starmynd/config.yaml` exists
- Last pull timestamp from config
- Number of local entity files with `starmynd` blocks (pushable count)
- Whether there are unpushed local changes (run `starmynd diff` if connected)

### Step 3: Recommendations

Based on the status, suggest actions:

| Condition | Suggestion |
|-----------|------------|
| No config | Run `/setup` to connect |
| Auth expired | Run `starmynd auth login` to re-authenticate |
| Never pulled | Run `starmynd pull` to get workspace state |
| Pull is stale (> 24h) | Run `starmynd pull` to refresh |
| Local changes detected | Run `/push` to sync changes |
| No pushable entities | Run `/build` to create your first entity |

### Step 4: Summary

Present a concise status card:

```
WORKSPACE STATUS
================

Connection:  OK (https://app.starmynd.com)
Auth:        Valid (OAuth, you@example.com)
Last Pull:   2h ago
Local Files: 12 pushable entities
Sync:        3 modified, 1 new (run /push to sync)
```

## Reference

CLI status docs: `tools/cli/entities.md` (status section)
