# Safe-Modification Guide + Pitfalls

Audience: an operator about to edit a workflow YAML in `Repos/starmynd-app/data/workflows/`.

This file covers two things:

1. How to change a workflow without breaking production.
2. Pitfalls that have already hit this codebase, with commit SHAs.

---

## PART 1: Safe-Modification Guide

### 1.1 Copy First. Never Edit In Place.

If you are tweaking an existing workflow, copy it, rename it, and edit the copy. Keep the original as a rollback.

```bash
cd Repos/starmynd-app
cp data/workflows/scentbird-klaviyo-weekly-briefing.yaml \
   data/workflows/scentbird-klaviyo-weekly-briefing.DRAFT.yaml
```

Edit the `.DRAFT.yaml`. When it passes validation and looks right, rename over the original in one commit. That way a single `git revert` puts you back.

Also bump the `version:` field inside the file when the behavior changes. Version strings are stored in `metadata.version` and show up in the UI. They are the only way someone reading a run later can tell which edit was live.

### 1.2 Validate Before You Save

There is a real YAML parser at `src/lib/workflows/yaml-parser.ts` and a validator at `src/lib/workflows/yaml-validator.ts`. Use them. Do not assume "it's valid YAML" means "it's a valid workflow."

The fastest local check: run the parser test suite. It will catch schema drift.

```bash
cd Repos/starmynd-app
npx vitest run src/lib/workflows/__tests__/yaml-workflow.test.ts
npx vitest run src/lib/workflows/__tests__/interpolation.test.ts
npx vitest run src/lib/workflows/__tests__/stress-tests.test.ts
```

If you want a one-shot validation of a single YAML file, write a scratch node script:

```ts
// scripts/scratch-validate-workflow.ts
import { readFileSync } from 'fs';
import { parseWorkflowYaml } from '@/lib/workflows/yaml-parser';

const src = readFileSync(process.argv[2], 'utf8');
const wf = parseWorkflowYaml(src);
console.log('OK:', wf.title, 'steps=', wf.metadata.steps.length);
```

Then run:

```bash
npx tsx scripts/scratch-validate-workflow.ts data/workflows/your-file.yaml
```

If parsing fails the thrown error lists every validation miss. Fix them all before committing.

### 1.3 Always Typecheck

Per SWARM-RULES.md Rule 7 and starmynd-app CLAUDE.md, run typecheck before every commit.

```bash
cd Repos/starmynd-app
npx tsc --noEmit
```

YAML changes alone will not break TypeScript, but if you touched anything under `src/lib/workflows/` or `src/lib/orchestration/` it will. Do not commit through typecheck errors.

### 1.4 Dry-Run Pattern: Run in a Scratch Workspace First

There is no automated dry-run mode. The safe equivalent is: run the edited workflow in a non-production workspace, watch the SSE stream, and inspect the artifact before promoting.

Steps:

1. In the app, pick a test workspace (not `scentbird`, not a billable client).
2. Create or update the workflow there first.
3. Click Run. Watch the run detail page. Every step publishes `run_started`, `step_started`, `step_completed`, `step_failed`, `run_completed` events via SSE.
4. Open the artifact the run produced. Read it top to bottom.
5. Only after the test workspace run looks clean, promote to the production workspace.

If the workflow writes to BigQuery via `run_bq_query`, add a `LIMIT 10` to every query during the dry run. Remove the limits before promoting.

### 1.5 Rate-Limited Editing: Pin Prior Step Output During Iteration

When you are iterating on step 4 of a 5-step workflow, you do not want to re-run steps 0 through 3 every time. They cost money and time.

The engine supports pinning. The `workflow_run_steps.pinned` column and the `isPinnedStepReusable()` check in `step-executor.ts` mean a step with `pinned=true` and cached `output_data` is reused. During iteration:

1. Run the workflow once end to end.
2. In the run detail UI, pin the steps whose output you want to keep.
3. Unpin the step you are editing.
4. Re-run. Only the unpinned step executes; the pinned ones inject cached output.

This is the intended dev-iteration workflow per the CAVEAT block in `step-executor.ts` lines 61 to 65.

### 1.6 Migrations and Timestamps

Workflow-related migrations live in `Repos/starmynd-app/supabase/migrations/`. The workflow-touching ones include:

- `20260314400004_create_workflow_runs.sql`
- `20260314400005_create_workflow_run_steps.sql`
- `20260413100001_add_workflow_run_steps_pinned.sql`
- `20260413100003_workflow_run_steps_artifact.sql`
- `20260415200002_scentbird_pipeline_workflows.sql`
- `20260416200001_scentbird_briefing_workflows.sql`

Timestamp rules, per SWARM-RULES.md Rule 8 and starmynd-app CLAUDE.md line 56:

- Never edit an existing migration. Create a new one with the next timestamp.
- Format: `YYYYMMDDHHMMSS_descriptive_name.sql`.
- Use the timestamp range from your swarm's `migration_range` frontmatter field. If you do not have one, the Commander assigns one before you launch. Arbitrary timestamps collide with other swarms working in parallel.
- To pick a non-colliding timestamp in your range:
  1. `ls supabase/migrations/ | tail -5` to see the highest used timestamp.
  2. If the highest is `20260416200001`, your next one in the same range is `20260416200002`.
  3. If you are in a fresh range (say `20260425100000..20260425199999`), start at `20260425100001`.
- Every new table MUST include RLS in the same migration file with policies for all CRUD operations plus a `TO service_role` bypass. This is starmynd-app Rule DA-01 and is enforced by `npm run lint:security:migrations`.

Workflow YAMLs themselves are NOT migrations. They are seed data loaded from `data/workflows/` at app boot or via a separate import path. You can edit YAMLs without a migration. But if you add a new column to `workflow_runs` or `workflow_run_steps` to support a new field, that is a migration.

### 1.7 Rollout: Branch, PR, Merge, Deploy

Per SWARM-RULES.md Rule 1:

```bash
cd Repos/starmynd-app
git checkout master && git pull
git checkout -b swarm/your-change-slug
```

Make the edit. Commit. Push. Open a PR against master.

Cross-repo impact:

- `starmynd-app` deploys to Vercel on merge to master. The workflow is live within roughly 60 seconds after the deploy completes.
- Supabase migrations run via CI or manual `supabase db push` against the production project. Confirm with the person who owns Supabase deploy before assuming a migration is live.
- There is no separate deploy for workflow YAMLs. They ship inside the Vercel build.
- `starmynd-reporting` is a linked workspace. If your workflow touches reporting packages, run `pnpm build` in `Repos/starmynd-reporting/` first. See starmynd-app CLAUDE.md lines 58 to 72.

### 1.8 Vercel Route Configuration

Two routes care about workflow execution:

- `src/app/api/workflows/[id]/run/route.ts`: `export const maxDuration = 800;`
- `src/app/api/chat/sessions/[sessionId]/messages/route.ts`: `export const maxDuration = 800;`

Both were bumped to 800 seconds in commits `b29dd00`, `ded2859`, `4f9ae2e`, and `d3e794f`. If you add a new route that runs a workflow, set `maxDuration = 800` on it too. Without it, Vercel kills the function at the plan default (15 to 60 seconds depending on tier) and your workflow hangs mid-step.

### 1.9 Rate Limits to Respect

**Klaviyo.** Klaviyo enforces per-endpoint burst and steady limits. See `data/clients/drift/klaviyo-verification.md` line 53. The allowed range is roughly 10 to 75 requests per second depending on endpoint (per `swarms/completed/2026-03-15-knowledge-graph-v2-action-playbooks/wave-2-domain-playbooks/ER-05-data-pipeline-failure.md` line 105). A 429 from Klaviyo surfaces through the shared error handler at `src/lib/tools/adapters/shared-error-handler.ts` as "Rate limited by Klaviyo. Try again in N seconds." If you see this in a run, either reduce the fan-out in your step or add backoff.

**BigQuery.** Project-level quotas apply. The concurrent-query quota is 100 interactive queries per project. A workflow with 5 parallel branches each running 2 BQ queries stays well inside the limit. A 20-branch parallel step hitting BQ does not. The per-query byte-scan cap is $5 per terabyte scanned; the Klaviyo cost incident (2026-04-20) showed what happens when an unpartitioned table meets an unfiltered MERGE loop. Always include a date filter and LIMIT on exploratory queries.

**OpenAI and Anthropic.** The workflow engine uses whichever provider resolves per step. Rate limit tier depends on the account. A visible symptom: subagent step output injection at 4000+ chars triggered a Claude API 429 on step 3 of a 5-step run, fixed in commit `1b54b36` by truncating step output to 4000 chars before interpolation. If you see 429s under load, either reduce parallelism (fewer branches per parallel step) or shorten the prompt injection.

**In-app rate limit.** `src/lib/middleware/rate-limit.ts` is an in-memory sliding-window limiter applied to API routes. Workflow runs triggered from the UI go through the normal API auth path and are rate-limited per user per tier. `RATE_LIMIT_TIERS` in that file is the source of truth.

**Token bucket for knowledge scripts.** `scripts/knowledge/utils/rate-limiter.ts` defaults to 50 tokens per 60 seconds (50 calls per minute). This is separate from workflow execution. If your workflow calls into one of those scripts, know that it is already throttled.

### 1.10 Sub-Agent Timeouts

Workflow parallel steps spawn subagents. The timeout chain is:

- Default subagent timeout: 300,000 ms (300 s). Source: `src/lib/orchestration/subagent-runner.ts:14` (`DEFAULT_SUBAGENT_TIMEOUT_MS = 300_000`).
- Default step timeout: 600,000 ms (600 s). Source: `src/lib/workflows/step-executor.ts:171` (`DEFAULT_STEP_TIMEOUT_MS = 600_000`).
- Default concurrency step timeout: 300,000 ms. Source: `src/lib/orchestration/types.ts:71-72`.
- Default workflow timeout: 600,000 ms, but the run row's `timeout_seconds` field overrides it. Chat tool adapter and in-memory WorkflowRun both default to 800 s per commits `ded2859` and `4f9ae2e`.
- Vercel route cap: 800 seconds.

Per-step override in YAML:

```yaml
- name: Heavy Research Step
  type: agent
  timeout_ms: 900000   # 15 minutes
  prompt: ...
```

The `timeout_ms` YAML field maps to internal `timeoutMs` per `yaml-parser.ts:117-119`. Added in commit `4e3106e`.

**What happens on timeout.** A `StepTimeoutError` is thrown. The step is marked `failed` (not `timed_out`, intentionally, per step-executor.ts lines 175 to 186). The existing `on_error` recovery path applies: `fail` stops the run, `retry` retries it, `skip` moves on, `human_review` parks it.

**Known limitation.** The in-flight LLM fetch is NOT aborted on timeout. There is no AbortController threaded into AgentLoop. The provider connection keeps running in the Node background until the provider closes it. This is accepted for Workflow Engine V3. Do not assume a timeout frees the compute. See step-executor.ts lines 182 to 186.

**If a run is timing out repeatedly:**

1. Look at which step is timing out in the run detail page.
2. If it is a parallel step with many branches, reduce the branches.
3. If the step's prompt is injecting step N output over 4000 chars, truncate upstream.
4. Add a per-step `timeout_ms: 900000` override if the step genuinely needs longer.
5. Check subagent logs in console for "Subagent timed out after Nms".

---

## PART 2: Pitfalls

These are things that have actually broken this codebase. Each one has a commit SHA. Read them before editing.

### P1: `{{steps.N.output}}` placeholders silently did nothing

**What went wrong.** YAML templates wrote `{{steps.0.output}}` to inject prior step output. The interpolation regex only matched word characters with no dots, so every dotted reference was skipped silently. Research-phase subagents got empty prompts and failed.

**Why.** The internal naming is `step_N_output` (underscores) but the YAML-facing name was `steps.N.output` (dots). Two naming conventions, no bridge.

**How to avoid.** Either use `{{step_N_output}}` (underscore, works today), or trust `normalizeStepRefs()` added in commit `fbab587` to bridge the old form. If you write a new placeholder format, test it against `src/lib/workflows/__tests__/interpolation.test.ts` first.

Fix commit: `fbab587` fix(workflow): resolve research phase subagent failures + state transition bug.

### P2: Step output over 4000 chars triggered Claude 429 downstream

**What went wrong.** Step 0 produced about 5000 tokens of JSON. That full payload was interpolated into step 3's prompt. Step 3 hit Claude API 429 rate limit.

**Why.** No cap on interpolation size.

**How to avoid.** Step outputs injected into downstream steps are now truncated at 4000 chars in commit `1b54b36`. Do not try to move the cap up. If you need to pass a large payload, write it to an artifact in step N and reference the artifact by ID in step N+1 rather than splatting JSON through `{{}}`.

Fix commit: `1b54b36` fix(workflow): truncate step output context + clear subagent timeout.

### P3: Dangling `setTimeout` kept the event loop alive for 75 seconds after all subagents failed

**What went wrong.** When every subagent failed quickly, the parent timeout setTimeout was not cleared. The Node event loop stayed busy for the full timeout duration doing nothing.

**Why.** `Promise.race` settled but no one called `clearTimeout`.

**How to avoid.** Already fixed in commit `1b54b36`. If you add a new Promise.race with a timeout in the orchestration layer, clear the timer in a `finally` block.

### P4: YAML branches without `tools:` inherited ALL workspace tools

**What went wrong.** A subagent branch defined in YAML without a `tools:` field was given every tool registered for the workspace. If a workspace had destructive tools registered, a read-only analysis branch had access to them.

**Why.** The fallback was "no tools listed means no restriction," which meant "all tools." It should have been "no tools listed means no tools."

**How to avoid.** Always specify `tools:` on every branch, even if it is an empty list. Do not rely on the default. Fixed in commit `fbab587`.

### P5: Retry recovery attempted invalid `failed -> pending` state transition

**What went wrong.** A step with `on_error: retry` tried to transition from `failed` back to `pending` so the executor would run it again. The state machine rejected that transition as invalid, so the retry never happened.

**Why.** Only `failed -> running` is a valid retry transition.

**How to avoid.** Fixed in `fbab587`. If you write new state-machine transitions, read `src/lib/workflows/state-machine.ts` first and add a unit test.

### P6: Synthesis strategy `vote` was removed but some YAML still used it

**What went wrong.** The `vote` strategy existed in V2, was removed in V3, and some workflow_runs rows persisted with legacy strategy values. The result aggregator switch crashed on unknown strategy.

**Why.** No defensive default case in the switch statement.

**How to avoid.** Use only `concatenate` or `synthesize` in YAML. `VALID_STRATEGY` in `yaml-validator.ts:74` is the allowed set. Commit `d92c05c` added a defensive `default: concatenate` fallback in the aggregator plus warning logs, but do not rely on the fallback. Write valid YAML.

### P7: Default workflow timeout was 300s in the API route but 600s in the executor

**What went wrong.** The API route said "give up after 300s." The step executor said "you have 600s per step." Six-step email workflows ran for 400s, completed 5 steps, then the API route killed the connection.

**Why.** Two defaults in two files, not synced.

**How to avoid.** Commit `d985344` aligned both to 600s. Then `b29dd00`, `ded2859`, `4f9ae2e` bumped to 800s to accommodate chat tool adapter runs. If you introduce a new timeout constant, search for every occurrence of the old one and update them together. Symptom to watch for: a run hits a specific number of steps then dies without an error message in the logs.

### P8: Klaviyo workflow queries an unpartitioned BigQuery table

**What went wrong.** Not a workflow bug per se, but relevant: the Klaviyo ETL cost incident on 2026-04-20 accumulated $2.27k in BigQuery bills because `raw_klaviyo.events` was unpartitioned (929 GB, 521M rows) and MERGEs were unfiltered. 21,042 MERGEs at $5/TB = $1,650.

**Why.** Missing partition on the target table plus no WHERE clause on the incoming MERGE. Every MERGE scanned the entire table.

**How to avoid.** When a Klaviyo workflow step says `FROM raw_klaviyo.events`, always add a `WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL 7 DAY)` or equivalent. The five Scentbird-Klaviyo workflow YAMLs in `data/workflows/` all query `starmynd-scentbird.gold_klaviyo.kyn_email_channel_performance` which is the gold layer (pre-aggregated, partitioned). They do this correctly. If you write a workflow that reads the raw layer, do not skip the date filter.

### P9: AbortController is not threaded into AgentLoop, so timeouts do not stop the LLM call

**What went wrong.** A step times out, the state machine marks it failed, but the underlying HTTP fetch to the LLM provider keeps running and keeps costing money.

**Why.** By design, for V3. Threading AbortController through AgentLoop is tracked in `docs/fix-design.md` "Open Questions" item 1.

**How to avoid.** Know that timeout does not equal free. If you set a 900s timeout on an expensive step, you may still pay for a 1500s LLM generation in the background. Reduce retry fan-out. Consider shorter timeouts if cost matters more than completion.

### P10: SWARM-RULES Rule 13: No em dashes

If you generate any content from a workflow (artifacts, reports, emails), no em dashes. This rule exists because the agents otherwise scatter them everywhere and it looks wrong in client-facing reports. Use commas, periods, colons, or restructure the sentence.

### P11: SWARM-RULES Rule 1 and Rule 5: Never commit to master, always update COMMANDER

Workflow YAML changes are commits like any other. `swarm/your-slug` branch, PR, merge. Do not hotfix directly on master. Update `Repos/swarms/commander/COMMANDER.md` when you start, block, and complete. If you skip this, parallel swarms collide on the same file.

### P12: SWARM-RULES Rule 16 Gate 1 and Rule 19: Audit before you port

If you are duplicating a workflow from another client, verify every field, every table, and every column before editing. Client A's `kyn_email_channel_performance` view may not have the same columns as client B's. Wave 0 audit caught 3 to 5 brief-vs-reality discrepancies on every swarm that ran it. Skipping this step cost rework time in VO-002 and SYS-002.

### P13: Anti-patterns visible in the YAMLs themselves

Read the Scentbird YAMLs before writing new ones. Things they already do right, which you should copy:

- Every step declares `on_error: fail | skip | retry`. Never omit.
- Every step declares `output_format` (`markdown`, `json`, `html`, `text`). Downstream synthesis steps depend on the format.
- Every step declares `tools:` explicitly, even if only one tool is needed. Never inherit.
- Synthesis steps list `inputs:` explicitly, naming the prior step names verbatim. If you rename a step, update every `inputs:` entry.
- Queries include `SAFE_DIVIDE` everywhere you divide. Zero-denominator crashes are real.
- Queries include `HAVING SUM(sent) >= 100` or similar to filter out noise.
- Every briefing prompt includes the caveats block: Apple Mail Privacy Protection inflates opens, delivered data unavailable, last-touch attribution. Do not drop these when you edit.

Things NOT to do, visible as anti-patterns elsewhere in the ecosystem:

- Do not hardcode workspace IDs in prompts. Use `{{workspace_name}}` and variables.
- Do not put API keys or tokens in the YAML file. Credentials resolve via the workspace credential store, per commit `7cec221` (API key credential fallback for Klaviyo and other non-OAuth sources).
- Do not reference `starmynd-scentbird.*` directly unless you are editing a Scentbird-only workflow. Use the workspace-scoped resolver.
- Do not use `output_format: json` and then write free-form prose in the prompt. Downstream parsers break. Either use `json` and produce valid JSON, or use `markdown` and accept free-form.

---

## Quick Checklist Before You Merge

- [ ] Copy-first pattern followed, original file intact until final rename.
- [ ] `version:` bumped in the edited YAML.
- [ ] `npx vitest run src/lib/workflows/__tests__/` passes.
- [ ] `npx tsc --noEmit` clean.
- [ ] `npm run lint:security` clean (if you touched migrations).
- [ ] Workflow ran end-to-end in a non-production workspace.
- [ ] Artifact from the test run was reviewed line by line.
- [ ] All `tools:` lists are explicit, no inherited defaults.
- [ ] All `on_error:` values are set.
- [ ] All `inputs:` arrays on synthesis steps match current step names.
- [ ] No raw JSON over 4000 chars injected via `{{}}`.
- [ ] No em dashes anywhere.
- [ ] Branch follows `swarm/your-slug` pattern, PR opened against master.
- [ ] COMMANDER.md updated (Start, Blocker if any, Done on merge).
