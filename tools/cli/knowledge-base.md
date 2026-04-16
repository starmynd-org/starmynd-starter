---
title: "starmynd kb"
type: knowledge
status: active
created: 2026-04-16
tags: [tools, cli, knowledge]
---

# starmynd kb

Knowledge base operations: upload, bulk upload, export, preview, diff, and list.

## kb upload

Upload a single file as a knowledge node.

```bash
starmynd kb upload --namespace <id> --file <path>
```

**Flags:**
- `--namespace <id>` (required): Namespace UUID to upload into
- `--file <path>` (required): File to upload (.md, .html, .txt)

**File parsing:**
- `.md` files: extracts YAML frontmatter for title, node_type, tags, domain. Body becomes content. Render mode: text.
- `.html` files: checks for YAML comment at top (`<!-- yaml -->`) for metadata. HTML body becomes `html_content`. Render mode: visual.
- `.txt` files: filename becomes title, file content becomes content. Render mode: text.

**Output:**
```
Uploaded: My Knowledge Article (text)
```

## kb upload-dir

Bulk upload a directory of files as knowledge nodes.

```bash
starmynd kb upload-dir --namespace <id> --directory <dir>
```

**Flags:**
- `--namespace <id>` (required): Namespace UUID
- `--directory <dir>` (required): Directory containing .md, .html, .htm, .txt files

**Batch processing:** Files are uploaded in batches of 100. Each batch shows progress:
```
Found 250 file(s) to upload.
Batch 1/3 (100 files)... done (100 created)
Batch 2/3 (100 files)... done (98 created, 2 errors)
Batch 3/3 (50 files)... done (50 created)

Done: 248 created, 2 errors
```

**Rate limit:** 30 requests/min per batch (write tier)

## kb pull

Export a namespace as a ZIP and extract locally.

```bash
# Export to default ./kb-export/
starmynd kb pull --namespace <id>

# Export to custom directory
starmynd kb pull --namespace <id> --output ./my-export
```

**Flags:**
- `--namespace <id>` (required): Namespace UUID to export
- `--output <dir>` (optional): Output directory (default: `./kb-export`)

**What it does:**
1. Calls `GET /api/knowledge/export?namespace_id=<id>` to download ZIP
2. Extracts to output directory (requires `unzip` command)
3. If `unzip` not available, keeps the .zip file

**Exported format:**
- Visual nodes: `.html` files
- Text nodes: `.md` files with YAML frontmatter (title, node_type, id, tags, domain, dates)

## kb preview

Preview an HTML knowledge file in the browser.

```bash
# Simple preview
starmynd kb preview --file data/html-library/email/hero-section.html

# Responsive preview (600px + 375px side by side)
starmynd kb preview --file data/html-library/email/hero-section.html --responsive
```

**Flags:**
- `--file <path>` (required): HTML file to preview
- `--responsive`: Show desktop (600px) and mobile (375px) side-by-side

Writes a temporary HTML file to `/tmp/starmynd-preview/` and opens it in the default browser.

## kb diff

Compare local KB files against a remote namespace.

```bash
starmynd kb diff --namespace <id> --directory ./knowledge/internal/
```

**Flags:**
- `--namespace <id>` (required): Namespace UUID to compare against
- `--directory <dir>` (required): Local directory containing KB files

**Output:**
```
New locally (3):
  + new-article
  + another-article

Modified (1):
  ~ updated-article

Remote only (2):
  - deleted-article
  - old-article

Summary: 3 new, 1 modified, 2 remote-only, 10 unchanged
```

Uses SHA256 hashing to compare file content against remote node hashes.

## kb list

List nodes in a namespace.

```bash
starmynd kb list --namespace <id>
```

**Flags:**
- `--namespace <id>` (required): Namespace UUID

**Output:**
```
Knowledge nodes (15):

  hero-section - Hero Section [active]
    tags: email, hero, promotional
  product-card - Product Card [active]
    tags: email, product
```

## Finding Namespace IDs

Namespace UUIDs are shown in:
- `.starmynd/namespaces/_index.yaml` (after `starmynd pull`)
- `.starmynd/GUIDE.md` (after `starmynd pull`)
- StarMynd web UI under Knowledge > Namespaces

## Error Handling

| Error | Cause | Fix |
|-------|-------|-----|
| "File not found" | Path is wrong | Check file/directory path |
| "Directory not found" | Upload-dir path is wrong | Check directory exists |
| "No uploadable files" | No .md/.html/.txt in directory | Add files to directory |
| "Upload failed" | Server validation error | Check title/content requirements |
