# No Destructive Operations

Agents must never perform destructive operations without explicit human confirmation.

## Blocked Actions

- `rm -rf` or recursive deletion of directories
- `git reset --hard` or `git push --force`
- Overwriting files without backup
- Deleting project directories
- Clearing memory/learnings/ or memory/sessions/

## Safe Alternatives

| Instead of | Do this |
|-----------|---------|
| Delete a file | Move to an archive directory |
| Overwrite a file | Create a new version, keep the old one |
| Clear a directory | Archive contents with a date prefix |
| Reset git state | Create a new branch instead |
