# Todo

Quick view of active tasks across all projects.

## Steps

1. Scan `projects/` for all project directories (skip _template)
2. Read TASKS.md from each project
3. Collect all "To Do" and "In Progress" items
4. Present a unified list grouped by project:

```
ACTIVE TASKS
============

[Project A]
- [ ] Task 1 (to do)
- [~] Task 2 (in progress)

[Project B]
- [ ] Task 3 (to do)

Total: X to do, Y in progress
```
