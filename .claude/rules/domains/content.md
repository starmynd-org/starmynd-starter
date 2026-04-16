# Content Domain Rules

Rules for all content production work.

## Before Writing

1. Read `knowledge/outputs/brand-voice.md` and `knowledge/outputs/ideal-customer.md`
2. Check if a relevant skill exists in `skills/writing/`
3. Check if a workflow exists in `workflows/production/`

## Quality Standards

- Every piece must match brand voice (check knowledge/outputs/)
- Include a clear call to action
- Target the ideal customer profile, not a generic audience
- Verify all claims and statistics

## HTML Component Usage

When producing HTML content (emails, reports):
1. Check `data/html-library/` for existing components first
2. Assemble from existing components when possible
3. Use placeholder token syntax `{{TOKEN_NAME}}` for dynamic content
4. Validate against StarMynd visual KB schema before saving

## Output Requirements

- Save to `outputs/content/` with full lineage frontmatter
- Log session in `memory/sessions/`
