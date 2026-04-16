# File Hygiene Rules

Enforced limits to keep the codebase agent-friendly.

## File Size Limit: 300 Lines

No single file should exceed 300 lines. If a file grows beyond this:
1. Split into logical sections
2. Use a parent file that references the parts
3. Move detailed content to subdirectories

## Directory Size Limit: 20 Files

No single directory should contain more than 20 files (excluding CLAUDE.md and .gitkeep). If a directory exceeds this:
1. Create subdirectories by category
2. Move files into the appropriate subdirectory
3. Update the parent CLAUDE.md to reflect the new structure

## Frontmatter Required

Every .md file should have YAML frontmatter with at minimum:
- `title`: What this file is
- `type`: Which entity type it belongs to
- `status`: active, draft, archived, or deprecated
- `created`: Date created (YYYY-MM-DD)
- `tags`: Searchable topic tags

## Naming Conventions

- Lowercase with hyphens: `weekly-report.md`, not `WeeklyReport.md`
- Descriptive names: `persuasive-writing.md`, not `skill-047.md`
- Date prefix for time-series: `2026-04-16_content-factory.md`
