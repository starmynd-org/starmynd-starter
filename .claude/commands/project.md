# Project Management

Create, list, or check status of projects.

## Usage

- `/project create [name]` - Create a new project
- `/project status` - Status across all projects
- `/project list` - List all projects

## Create

1. Create directory `projects/[name]/`
2. Copy templates from `projects/_template/`:
   - PLAN.md (goals, scope, milestones)
   - TASKS.md (todo, in progress, done)
   - STATUS.md (summary, progress, next steps)
3. Update dates and project name in each file
4. Offer to help fill in the PLAN.md

## Status

1. Scan `projects/` for all project directories (skip _template)
2. Read STATUS.md from each
3. Present a summary table:
   - Project name
   - Status (on track / at risk / blocked)
   - Task progress (X/Y done)
   - Next action

## List

1. Scan `projects/` for all project directories
2. Read PLAN.md from each
3. List project names with their goals
