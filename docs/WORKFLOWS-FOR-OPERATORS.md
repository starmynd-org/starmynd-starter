# Workflows for Operators

> How Scentbird workflows are structured, what they do, and how to change them safely.

## Table of Contents

1. [What is a workflow](#1-what-is-a-workflow)
2. [YAML Schema](#2-yaml-schema)
3. [The Four Scentbird Workflows](#3-the-four-scentbird-workflows)
4. [Modify Safely](#4-modify-safely)
5. [Pitfalls](#5-pitfalls)
6. [Where to Go From Here](#6-where-to-go-from-here)

---

## 1. What is a workflow

A workflow is a YAML file that declares an ordered sequence of AI agent steps. The engine parses the file, validates the schema, and runs the steps in order. Each step is typically one agent prompt, a parallel fan-out with a synthesis stage, or a synthesis of earlier step outputs. Steps get variable values at run time and reference prior step outputs with `{{...}}` placeholders.

The engine lives in `Repos/starmynd-app/src/lib/workflows/`:

| File | Role |
|------|------|
| `yaml-parser.ts` | Converts YAML to internal format |
| `yaml-validator.ts` | Schema validator and type shapes |
| `interpolation.ts` | Variable substitution inside prompts |
| `step-executor.ts` | Runtime: retries, timeouts, conditions |
| `step-templates.ts` | Builder-side starter step shapes |

Workflow YAML files live at `Repos/starmynd-app/data/workflows/`. Expect to read YAML, edit YAML, and run validation commands. You do not need to touch TypeScript unless you are changing the engine itself.

---

## 2. YAML Schema

This is the reference for what fields exist, what values are legal, and how references resolve. For the validator errors, see the consolidated list at the end of this section.

### 2.1 Top-level fields

| Field         | Required | Type                             | Notes                                                                                                                                                           |
|---------------|----------|----------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `name`        | yes      | non-empty string                 | Display title. Maps to internal `title`.                                                                                                                        |
| `steps`       | yes      | non-empty array                  | Ordered list of steps. At least one.                                                                                                                            |
| `version`     | no       | string                           | Free-form version label (e.g. `"1.0"`, `"1.0.0"`). Defaults to `"1.0.0"`. Stored in `metadata.version`.                                                         |
| `description` | no       | string                           | Long-form summary. YAML block scalars (`>` or `\|`) are fine.                                                                                                   |
| `tags`        | no       | array of strings                 | Filtering and discovery. Stored on the internal workflow record.                                                                                                |
| `schedule`    | no       | string                           | Free-form schedule hint (typically cron). Stored on `metadata.schedule`. The validator does NOT parse cron syntax.                                              |
| `variables`   | no       | map of variable definitions      | Workflow-level defaults and descriptions for run-time inputs. See section 2.4.                                                                                  |

What is NOT a top-level field, even if you see it elsewhere:

- No top-level `id`. Internal ID is assigned at record creation.
- No top-level `inputs`, `outputs`, `artifacts`, or `metadata` block. Artifacts come from steps calling `create_artifact` at runtime. Variables serve the "inputs" role.
- No top-level `trigger` block. Workflows are triggered by the API (`POST /api/workflows/{id}/runs`), scheduled jobs, or the UI.
- No top-level `timeout`. Per-step timeout is `timeout_ms`. Workflow defaults live in the runtime.

### 2.2 Step schema: common fields

Each entry in `steps` is one unit of work. The shape depends on `type`, but these fields are shared across all types:

| Field           | Required        | Type                                                                      | Notes                                                                                                                                                                                                  |
|-----------------|-----------------|---------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `name`          | yes             | non-empty string                                                          | Must be unique within the workflow. Referenced by synthesis `inputs` and `condition.depends_on`.                                                                                                        |
| `type`          | no              | `agent` \| `parallel` \| `synthesis`                                      | Defaults to `agent`. `webhook_output` exists internally (`step-templates.ts`) but the validator only accepts the three listed.                                                                          |
| `prompt`        | depends on type | string                                                                    | Required for `type: agent`. Optional for `parallel` (branches have their own) and `synthesis` (default merge prompt if absent).                                                                         |
| `model`         | no              | string                                                                    | Optional model override at step level.                                                                                                                                                                  |
| `temperature`   | no              | number, 0.0 to 1.0                                                        | Rejected outside `[0, 1]` or if not a number.                                                                                                                                                           |
| `tools`         | no              | array of strings                                                          | Tool names (e.g. `run_sql_query`, `search_knowledge`, `create_artifact`). Validator does not check names; the tool router resolves at runtime. Always list explicitly (see Pitfall P4).               |
| `output_format` | no              | `markdown` \| `json` \| `html` \| `text`                                  | Hint to the agent for output shape.                                                                                                                                                                     |
| `delegation`    | no              | `auto` \| `notify` \| `approve` \| `suggest` \| `veto`                    | Maps to internal delegation level 0..4. Defaults to `auto` (0).                                                                                                                                         |
| `on_error`      | no              | `fail` \| `skip` \| `retry` \| `human_review`                             | Error recovery. Defaults to `fail`. See 2.2.4.                                                                                                                                                          |
| `timeout_ms`    | no              | number (milliseconds)                                                     | Per-step timeout override. Runtime default is 600000 ms (`DEFAULT_STEP_TIMEOUT_MS`).                                                                                                                    |
| `condition`     | no              | object: `{ depends_on, match?, not_match? }`                              | Conditional execution. See 2.2.5.                                                                                                                                                                       |

#### 2.2.1 Type `agent`

The default. Single-agent step. Requires `prompt`.

```yaml
- name: data-pull
  type: agent
  prompt: |
    Run the following SQL and return results as JSON ...
  tools:
    - run_sql_query
  output_format: json
  on_error: fail
```

#### 2.2.2 Type `parallel`

Runs multiple sub-agents concurrently, then optionally synthesizes their outputs.

Extra fields:

| Field       | Required | Type                                       | Notes                                                                                                            |
|-------------|----------|--------------------------------------------|------------------------------------------------------------------------------------------------------------------|
| `branches`  | yes      | array of branch objects (min 1)            | Each branch runs as its own agent.                                                                                |
| `synthesis` | no       | object: `{ strategy?, prompt? }`           | How to combine branch outputs. `strategy` is `concatenate` or `synthesize`. `prompt` customizes merge.           |

Branch shape:

| Field         | Required | Type     | Notes                                                                                          |
|---------------|----------|----------|------------------------------------------------------------------------------------------------|
| `name`        | yes      | string   | Label for this branch.                                                                         |
| `prompt`      | yes      | string   | Agent prompt for this branch.                                                                  |
| `tools`       | no       | array    | Tools available to this branch. Always specify explicitly (Pitfall P4).                        |
| `model`       | no       | string   | Per-branch model override.                                                                     |
| `temperature` | no       | number   | Per-branch override. Validator does not re-check bounds on branch-level temperature.           |

```yaml
- name: analysis
  type: parallel
  branches:
    - name: channel-analyst
      prompt: |
        Analyse channel_performance ...
      tools:
        - run_sql_query
    - name: product-analyst
      prompt: |
        Analyse category_margins ...
      tools:
        - run_sql_query
  synthesis:
    strategy: synthesize
    prompt: >
      Merge the analyses into one coherent report body.
```

#### 2.2.3 Type `synthesis`

Combines outputs of earlier steps into one result.

Extra fields:

| Field      | Required | Type                          | Notes                                                                                                 |
|------------|----------|-------------------------------|-------------------------------------------------------------------------------------------------------|
| `inputs`   | yes      | non-empty array of step names | Each name must match an earlier step. Forward references are rejected.                                |
| `strategy` | no       | `concatenate` \| `synthesize` | `concatenate` joins outputs. `synthesize` calls an agent using the step's `prompt` to merge them.    |
| `prompt`   | no       | string                        | Custom merge instructions when `strategy: synthesize`.                                                |

```yaml
- name: executive-summary
  type: synthesis
  inputs:
    - data-pull
    - analysis
  strategy: synthesize
  prompt: |
    You are an executive advisor. Combine the data and the analyst reports ...
```

Note: `vote` was a synthesis strategy in V2 and was removed in V3. The validator rejects it. See Pitfall P6.

#### 2.2.4 `on_error` semantics

Values: `fail`, `skip`, `retry`, `human_review`. Runtime behavior:

- `fail` (default): a step error terminates the run. Remaining steps do not run.
- `skip`: the step is marked failed, but the run continues.
- `retry`: runtime retries up to `DEFAULT_MAX_RETRIES = 3`. After three failures the run fails.
- `human_review`: run pauses. UI offers resume and skip.

#### 2.2.5 Conditional execution

```yaml
condition:
  depends_on: previous-step-name   # required, must be an earlier step name
  match: "ALERT"                   # optional substring match (case-insensitive)
  not_match: "OK"                  # optional; accepted but not read at runtime today
```

Validator rules:

- `depends_on` is required, must be a string, and must reference a step that appears earlier. Forward references produce `references an undefined or later step`.

Runtime rules (`evaluateCondition` in `step-executor.ts`):

- If `match` is absent or empty, the step is skipped only when the referenced step produced no output.
- If `match` is present, the step runs only when the referenced output contains `match` as a case-insensitive substring. Otherwise the step is skipped with `Condition not met: step N output did not contain "..."`.
- `not_match` is parsed and stored, but not currently evaluated. Treat it as not yet wired.

### 2.3 Variables and interpolation

#### 2.3.1 `variables` block

Two shapes are accepted per entry.

String shorthand (the string becomes the default):

```yaml
variables:
  brand_name: "Scentbird"
```

Object form:

```yaml
variables:
  lookback_days:
    default: "30"
    description: Number of days to look back for the analysis window
  workspace_id:
    default: "4662aac6-9465-4a92-aeb8-287eaa203e24"
    description: Lavley workspace UUID
```

Fields on the object form:

- `default` (string): value used when the caller does not supply one. Values are strings at the YAML layer.
- `description` (optional string): human-readable note, surfaced in the UI.

At run time, variables are supplied via the API:

```http
POST /api/workflows/{workflow_entity_id}/runs
{
  "variables": {
    "lookback_days": "30",
    "workspace_id": "<uuid>"
  }
}
```

#### 2.3.2 `{{...}}` placeholder syntax

From `interpolation.ts`: placeholders are `{{variable_name}}` where `variable_name` matches `[a-zA-Z_][a-zA-Z0-9_]*`. Whitespace inside the braces is ignored, so `{{ brand_name }}` and `{{brand_name}}` are equivalent.

Two categories of variables are available inside a step prompt:

1. Workflow-level variables from `variables`, keyed by name. Example: `{{brand_name}}` or `{{lookback_days}}`.
2. Prior step outputs, keyed by zero-based step index: `{{step_0_output}}`, `{{step_1_output}}`.

The dotted alias `{{steps.N.output}}` is normalized to `{{step_N_output}}` before substitution. The Scentbird sequences use the dotted form.

Resolution rules:

- Workflow variables are available from step 0 onward. Step outputs are available only from the step AFTER the one that produced them.
- Missing or null variables leave the placeholder in place. No empty-string fallback. The literal text `{{unknown}}` stays in the prompt.
- Step output values are stringified: strings pass through, objects with a `text` field use that field, everything else is `JSON.stringify`-ed. Outputs over 4000 characters are truncated with a trailing `[Output truncated from N chars]` note. See Pitfall P2.

Security note: interpolation is applied only to prompt content and to top-level strings of webhook payload templates. It is NOT applied to webhook URLs, webhook headers, or auth configuration. This is intentional, to prevent injection into security-sensitive fields.

#### 2.3.3 Interpolation example

```yaml
variables:
  brand_name:
    default: "Scentbird"
  product_context:
    default: ""

steps:
  - name: Context Assembly
    type: agent
    prompt: |
      Search the knowledge base for the brand "{{brand_name}}".
      Product context: {{product_context}}

  - name: Email 1
    type: agent
    prompt: |
      Context from prior step:
      {{steps.0.output}}

      Write Email 1 for {{brand_name}} ...
```

### 2.4 Minimal valid workflow

The smallest file that parses and validates:

```yaml
name: Hello World
steps:
  - name: greet
    prompt: |
      Say hello and return a one-line greeting.
```

Single step, default `type: agent`, default `on_error: fail`, no variables.

### 2.5 Validator errors (consolidated)

Top-level:

1. `Workflow must be a YAML object`
2. `Missing required field: name`
3. `Missing or empty required field: steps (must have at least one step)`
4. `Field "version" must be a string`
5. `Field "description" must be a string`
6. `Field "tags" must be an array of strings` (does not currently check per-entry type)
7. `Field "schedule" must be a string`
8. `Field "variables" must be a map of variable definitions`

Per step (prefix `steps[i]`):

9. `missing required field "name"`
10. `duplicate step name "X"`
11. `invalid type "X"` (allowed: `agent`, `parallel`, `synthesis`)
12. `agent step requires a "prompt" field`
13. `invalid delegation "X"` (allowed: `auto`, `notify`, `approve`, `suggest`, `veto`)
14. `invalid on_error "X"` (allowed: `fail`, `skip`, `retry`, `human_review`)
15. `temperature must be a number between 0.0 and 1.0`
16. `invalid output_format "X"` (allowed: `markdown`, `json`, `html`, `text`)

Parallel steps:

17. `parallel step requires at least one branch`
18. `steps[i].branches[j]: missing required field "name"`
19. `steps[i].branches[j]: missing required field "prompt"`
20. `steps[i].synthesis: invalid strategy "X"` (allowed: `concatenate`, `synthesize`)

Synthesis steps:

21. `synthesis step requires at least one input`
22. `input "X" references an undefined or later step`
23. `invalid strategy "X"` (allowed: `concatenate`, `synthesize`)

Conditions:

24. `steps[i].condition: missing required field "depends_on"`
25. `steps[i].condition: depends_on "X" references an undefined or later step`

What the validator does NOT check:

- Whether tool names in `tools` resolve to real tools.
- Whether variable names referenced in prompts (`{{foo}}`) are declared in `variables`. Unresolved placeholders pass through literally.
- Whether `schedule` is a valid cron expression.
- Whether `not_match` is set on a condition (accepted, unused at runtime).
- Whether `model` names are valid.

Whenever the list above is your first stop, the second stop is section 4 (Modify Safely) for the local tooling that runs the validator.

---

## 3. The Four Scentbird Workflows

Four email-sequence workflows live at `Repos/starmynd-app/data/workflows/`. Each one has the same top-level shape: `name`, `description`, `version: "1.0"`, `tags`, `variables`, `steps`. The five `scentbird-klaviyo-*.yaml` briefing workflows are out of scope for this section.

### 3.1 Shared conventions

- **Same three input variables**, with defaults that differ only on `segment_id`: `brand_name` (empty default), `segment_id` (per-sequence default), `product_context` (empty default).
- **Step 0 is Context Assembly.** `type: agent`, `output_format: json`, `on_error: fail`. Tools: `search_knowledge`, `recall_memories`. Produces a JSON brief with five sections: `brand_voice`, `design_tokens`, `segment`, `strategy`, `compliance`.
- **Steps 1 through 5 are HTML email generators.** Each calls `create_artifact`. Every content step references `{{steps.0.output}}` and nothing else. Steps 1 through 5 do not feed each other. Star topology anchored on Step 0.
- **Step 5 is always the plain-text email.** It drops `search_knowledge` from the tool list, keeping only `create_artifact`.
- **`on_error`:** Step 0 is `fail`. Steps 1 through 5 are `retry`. No retry count or backoff is specified; the engine default applies.
- **Baked-in HTML rules** in every content prompt: inline CSS, `role="presentation"` table layout, preheader text different from subject, alt text on every image, 600px max width, footer with address and unsubscribe, explicit "do not use em dashes" instruction.
- **A/B subject line variants** under 50 characters in every content step.

### 3.2 post-purchase-email-sequence

**Purpose.** Reduce buyer's remorse, reinforce the purchase decision, set up the next purchase or review. Retention, not acquisition.

**Trigger.** Not defined in YAML. Invoked externally with variables populated. `segment_id` defaults to `new_customer`.

**Inputs.**

- `brand_name` (string).
- `segment_id` (string, default `new_customer`). Pulls segment profile, primary angle, CTA link, avoid words.
- `product_context` (string, optional). Free text about the specific product or order.
- Implicit: `search_knowledge` must resolve brand assets, segment config, post-purchase strategy docs. `recall_memories` on Step 0 surfaces prior runs.

**Steps.**

1. **Step 0: Context Assembly.** Searches for brand voice, design tokens, segment details, "post-purchase email strategy", "psychological progression email sequence". Produces the JSON brief. Raw JSON, no markdown fences.
2. **Step 1: Email 1 Reduce Anxiety** (Day 0). Reduce buyer's remorse. No selling. Components: Header, Hero (reassurance), Body Text (practical tips), Feature Block (what to expect), Footer. Artifact: `{{brand_name}} Post-Purchase Email 1: Reduce Anxiety`.
3. **Step 2: Email 2 Social Proof** (Day 2). Components: Header, Body Text, Social Proof Block (2-3 reviews), CTA Section (share your experience), Footer.
4. **Step 3: Email 3 Remove Friction** (Day 4). Components: Header, Hero (education), Feature Block (3 tips), Body Text (FAQ), CTA Section (get help), Footer.
5. **Step 4: Email 4 Reciprocity** (Day 7). 80/20 give-to-ask ratio. Components: Header, Body Text (value + check-in), Feature Block (bonus content), CTA Section (soft ask), Footer.
6. **Step 5: Email 5 Loss Aversion (Plain Text)** (Day 10). Tools: `create_artifact` only. Minimal HTML wrapper, 600px centered table, 16px body text at line-height 1.6 in #333333. CTA is "reply to this email".

**Artifacts.** One Step 0 JSON brief (not persisted as an artifact). Five HTML artifacts via `create_artifact`, with subject line A/B variants and preheader text.

**Quirks.**

- No `schedule` or `delay` fields. "Day 0, Day 2, Day 4, Day 7, Day 10" lives only in prompt text. The workflow runs all five steps back to back. Scheduling is the caller's problem.
- Step 5 drops `search_knowledge`. Plain text composes from the Step 0 brief only. If Step 0 missed something, Step 5 cannot recover.
- Step 1 is the only content step with a hard "Do NOT sell anything" rule (in all caps).
- `product_context` is referenced in Step 0 but not in any content step. Order details flow only through the brief.

### 3.3 welcome-email-sequence

**Purpose.** Deliver the signup promise, educate, build trust, push the first conversion, leave a low-pressure personal nudge. Onboarding and first-purchase conversion.

**Trigger.** Not defined in YAML. `segment_id` defaults to `new_subscriber`.

**Inputs.** Same three variables. Same KB dependencies. Same Step 0 tools.

**Steps.**

1. **Step 0: Context Assembly.** Identical shape. Searches for "welcome email strategy" and "onboarding email sequence".
2. **Step 1: Email 1 Deliver Promise** (Immediate, within minutes of signup). Components: Header, Hero (welcome + value preview), Body Text (what to expect), CTA Section (get started), Footer.
3. **Step 2: Email 2 Product Education** (Day 1). Components: Header, Body Text (intro), Feature Block (3 quick tips), CTA Section (try it now), Footer.
4. **Step 3: Email 3 Social Proof + Trust** (Day 3). Components: Header, Body Text (intro), Social Proof Block (2-3 testimonials), Stats Block (key metrics), CTA Section (join the community), Footer. Stats Block appears here but not in post-purchase Email 2.
5. **Step 4: Email 4 First Conversion Push** (Day 5). Prompt explicitly: "This is the first email where selling is the primary goal." Components: Header, Hero (offer), Body Text (value proposition), Stats Block (social proof numbers), CTA Section (claim offer), Footer.
6. **Step 5: Email 5 Soft Nudge (Plain Text)** (Day 7). Same plain-text rules as post-purchase Step 5. CTA is a simple reply or low-friction action.

**Artifacts.** One Step 0 JSON brief. Five HTML artifacts.

**Quirks.**

- Cadence (Immediate, Day 1, Day 3, Day 5, Day 7) lives only in prompt text.
- HTML rules section is slightly shorter than post-purchase. Several rules are compressed into a single line. Content-equivalent, but a line-for-line diff will show differences.
- Step 4 is the first and only welcome email that names selling as the primary goal.
- Step 5 uses `Soft Nudge`, not `Loss Aversion`. The framing is gentler even though the structure is identical.
- `product_context` unused outside Step 0, same as post-purchase.

### 3.4 winback-email-sequence

**Purpose.** Re-engage lapsed customers across three weeks, starting warm and escalating to a final goodbye. Churn salvage.

**Trigger.** Not defined in YAML. `segment_id` defaults to `lapsed_customer`. `product_context` is described as "last purchased product or category" but still optional.

**Inputs.** Same three variables. Same Step 0 tools.

**Steps.**

1. **Step 0: Context Assembly.** Searches for "winback email strategy" and "re-engagement email sequence".
2. **Step 1: Email 1 Recognition** (Day 0). Components: Header, Hero (we miss you), Body Text (personal reconnection), CTA Section (come see what is new), Footer. Explicit "no selling yet" rule.
3. **Step 2: Email 2 FOMO** (Day 3). Components: Header, Body Text, Feature Block (new products/features), Social Proof Block (what others love), CTA Section (see what is new), Footer. The only email across all four sequences that combines Feature Block and Social Proof Block.
4. **Step 3: Email 3 Special Offer** (Day 7). Components: Header, Hero (offer), Body Text (why this offer), Stats Block (savings/value), CTA Section (claim offer), Footer.
5. **Step 4: Email 4 Urgency** (Day 14). Explicit: honest urgency only, no fake countdown timers. Components: Header, Hero (last chance), Body Text (offer reminder + deadline), CTA Section (use before it expires), Footer.
6. **Step 5: Email 5 Final Goodbye (Plain Text)** (Day 21). Explicit: acknowledge this is the last email, respect their decision. CTA is a simple link back.

**Artifacts.** One Step 0 JSON brief. Five HTML artifacts.

**Quirks.**

- Cadence spans 21 days in prompt text. Longest of the four by calendar time.
- The offer in Step 3 is referenced by Step 4 as a reminder, but Step 4 only gets `{{steps.0.output}}`. The model reconstructs consistent offer wording from the Step 0 brief both times. Risk: offer text drift between Email 3 and Email 4 on the same run.
- Step 5 explicitly says "this is the last email". Callers scheduling downstream sequences should not contradict the goodbye framing.
- Step 1 has an explicit "Make them feel valued, not guilted" rule, the only sequence where the emotional frame is called out so directly.
- Step 2 is the only email whose prompt says "Keep it aspirational, not guilt-tripping".

### 3.5 abandon-cart-email-sequence

**Purpose.** Recover a lost order after cart abandonment. Conversion recovery over roughly five days.

**Trigger.** Not defined in YAML. `segment_id` defaults to `cart_abandoner`. `product_context` is described as "cart contents or product category".

**Inputs.** Same three variables. Same Step 0 tools.

**Steps.**

1. **Step 0: Context Assembly.** Searches for "cart abandonment email strategy" and "recovery email sequence".
2. **Step 1: Email 1 Helpful Nudge** (1 hour after abandonment). Fastest first-touch of any sequence. Components: Header, Body Text (friendly reminder), Feature Block (cart items preview), CTA Section (return to cart), Footer. Prompt says to show cart contents using `product_context`.
3. **Step 2: Email 2 Social Proof** (Day 1). Components: Header, Body Text, Social Proof Block (product reviews), CTA Section (complete your order), Footer. References specific products in the cart.
4. **Step 3: Email 3 Friction Removal** (Day 2). Components: Header, Body Text, Feature Block (FAQ/guarantees), CTA Section (complete with confidence), Footer.
5. **Step 4: Email 4 Urgency + Incentive** (Day 3). The only sequence where urgency and incentive combine in one email. Components: Header, Hero (offer), Body Text (incentive details), Stats Block (scarcity), CTA Section (complete order + save), Footer.
6. **Step 5: Email 5 Final Reminder (Plain Text)** (Day 5). Offer to help if something went wrong, reply-to CTA, acknowledge cart expiration.

**Artifacts.** One Step 0 JSON brief. Five HTML artifacts.

**Quirks.**

- Cadence compressed: 1 hour, Day 1, Day 2, Day 3, Day 5. Tightest of the four. If the workflow engine does not delay between steps, all five fire immediately on invocation.
- Step 1 and Step 2 reference actual cart contents via `product_context`, but the YAML does not show how cart contents get into the prompt beyond that free-text variable. If the caller passes a product ID or SKU list, the email agent has no tool to hydrate it into product names, images, or prices. `search_knowledge` finds brand assets, not a product catalog.
- Step 4 combines urgency and incentive. Winback keeps them separate (Steps 3 and 4). Easy to miss if you reuse abandon-cart as a template.
- Step 5 CTA is "reply to this email". Make sure the send-from address is a monitored inbox, not no-reply.
- Step 1 runs "1 hour after abandonment" per prompt text. No other sequence fires under a day. The mismatch between YAML prompt text and actual scheduling is most dangerous here.

### 3.6 How the four compare

| Dimension | Post-Purchase | Welcome | Winback | Abandon Cart |
|-----------|---------------|---------|---------|--------------|
| Span | Day 0 to Day 10 | Immediate to Day 7 | Day 0 to Day 21 | 1 hour to Day 5 |
| Default `segment_id` | `new_customer` | `new_subscriber` | `lapsed_customer` | `cart_abandoner` |
| First "sell" email | Email 4 (soft) | Email 4 (explicit) | Email 3 (offer), Email 4 (urgency) | Email 1 onward |
| Plain-text tone | Loss aversion | Soft nudge | Final goodbye | Final reminder |
| Urgency + incentive | Separate or absent | Absent | Separate (Steps 3 and 4) | Combined (Step 4) |
| Stats Block used? | No | Yes (Emails 3 and 4) | Yes (Email 3) | Yes (Email 4) |
| `product_context` used beyond Step 0? | No | No | No | Yes (Email 1 in particular) |

- **Timing span and pacing** are the biggest practical difference. None of these cadences are in the YAML. They live only in prompt text and are the caller's responsibility.
- **Default `segment_id`s** must exist in the brand config that `search_knowledge` hits, or Step 0 returns an incomplete brief.
- **Selling intent ramp.** Post-purchase holds off until Email 4 and keeps it soft. Welcome names Email 4 as the first selling email. Winback layers offer then urgency as two steps. Abandon cart combines urgency and incentive because buying intent is already high.
- **Final plain-text tone.** Post-purchase hints at loss. Welcome is light. Winback is terminal. Abandon cart is practical.
- **Component palette.** Shared names: Header, Hero, Body Text, Feature Block, Social Proof Block, Stats Block, CTA Section, Footer. Winback Email 2 is the only email that stacks Feature and Social Proof. Stats Block shows up in welcome Emails 3 and 4, winback Email 3, and abandon-cart Email 4, never in post-purchase.

---

## 4. Modify Safely

This section describes how to edit a workflow YAML without breaking production. For field definitions, go back to section 2. For incidents that motivated these rules, jump to section 5.

### 4.1 Copy first, never edit in place

If you are tweaking an existing workflow, copy it, rename it, edit the copy. Keep the original as a rollback.

```bash
cd Repos/starmynd-app
cp data/workflows/scentbird-klaviyo-weekly-briefing.yaml \
   data/workflows/scentbird-klaviyo-weekly-briefing.DRAFT.yaml
```

Edit the `.DRAFT.yaml`. When it passes validation and looks right, rename over the original in one commit. A single `git revert` puts you back.

Also bump the `version:` field when behavior changes. Version strings live in `metadata.version` and show up in the UI. They are the only way someone reading a run later can tell which edit was live.

### 4.2 Validate before you save

Use the real parser and validator (`yaml-parser.ts`, `yaml-validator.ts`). Valid YAML does not mean valid workflow.

Run the parser test suite:

```bash
cd Repos/starmynd-app
npx vitest run src/lib/workflows/__tests__/yaml-workflow.test.ts
npx vitest run src/lib/workflows/__tests__/interpolation.test.ts
npx vitest run src/lib/workflows/__tests__/stress-tests.test.ts
```

For a one-shot validation of a single YAML file, write a scratch node script:

```ts
// scripts/scratch-validate-workflow.ts
import { readFileSync } from 'fs';
import { parseWorkflowYaml } from '@/lib/workflows/yaml-parser';

const src = readFileSync(process.argv[2], 'utf8');
const wf = parseWorkflowYaml(src);
console.log('OK:', wf.title, 'steps=', wf.metadata.steps.length);
```

Run it:

```bash
npx tsx scripts/scratch-validate-workflow.ts data/workflows/your-file.yaml
```

If parsing fails, the thrown error lists every validation miss. Fix all of them before committing. The error strings map directly to the list in section 2.5.

### 4.3 Always typecheck

Per SWARM-RULES.md Rule 7 and starmynd-app CLAUDE.md, run typecheck before every commit.

```bash
cd Repos/starmynd-app
npx tsc --noEmit
```

YAML changes alone will not break TypeScript, but if you touched anything under `src/lib/workflows/` or `src/lib/orchestration/` it can. Do not commit through typecheck errors.

### 4.4 Dry-run pattern: scratch workspace first

There is no automated dry-run mode. The safe equivalent:

1. Pick a test workspace (not `scentbird`, not a billable client).
2. Create or update the workflow there first.
3. Click Run. Watch the run detail page. Steps emit `run_started`, `step_started`, `step_completed`, `step_failed`, `run_completed` events via SSE.
4. Open the artifact the run produced. Read it top to bottom.
5. Only after the test workspace run looks clean, promote to production.

If the workflow writes to BigQuery via `run_bq_query`, add `LIMIT 10` to every query during the dry run. Remove before promoting.

### 4.5 Pin prior step output during iteration

When you are iterating on step 4 of a 5-step workflow, you do not want to re-run steps 0 through 3. They cost money and time.

The engine supports pinning. The `workflow_run_steps.pinned` column and the `isPinnedStepReusable()` check in `step-executor.ts` mean a step with `pinned=true` and cached `output_data` is reused.

1. Run the workflow once end to end.
2. In the run detail UI, pin the steps whose output you want to keep.
3. Unpin the step you are editing.
4. Re-run. Only the unpinned step executes; pinned ones inject cached output.

This is the intended dev-iteration workflow per the CAVEAT block in `step-executor.ts` lines 61 to 65.

### 4.6 Migrations and timestamps

Workflow-related migrations live in `Repos/starmynd-app/supabase/migrations/`. Recent ones:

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
  1. `ls supabase/migrations/ | tail -5` to see the highest used.
  2. If the highest is `20260416200001`, the next in the same range is `20260416200002`.
  3. If you are in a fresh range (say `20260425100000..20260425199999`), start at `20260425100001`.
- Every new table MUST include RLS in the same migration file with policies for all CRUD operations plus a `TO service_role` bypass. This is starmynd-app Rule DA-01 and is enforced by `npm run lint:security:migrations`.

Workflow YAMLs themselves are NOT migrations. They are seed data loaded from `data/workflows/` at app boot or via a separate import path. You can edit YAMLs without a migration. If you add a new column to `workflow_runs` or `workflow_run_steps` to support a new field, that is a migration.

### 4.7 Rollout: branch, PR, merge, deploy

Per SWARM-RULES.md Rule 1:

```bash
cd Repos/starmynd-app
git checkout master && git pull
git checkout -b swarm/your-change-slug
```

Make the edit, commit, push, open a PR against master.

Cross-repo impact:

- `starmynd-app` deploys to Vercel on merge to master. The workflow is live within roughly 60 seconds after deploy completes.
- Supabase migrations run via CI or manual `supabase db push` against the production project. Confirm with the Supabase deploy owner before assuming a migration is live.
- There is no separate deploy for workflow YAMLs. They ship inside the Vercel build.
- `starmynd-reporting` is a linked workspace. If your workflow touches reporting packages, run `pnpm build` in `Repos/starmynd-reporting/` first. See starmynd-app CLAUDE.md lines 58 to 72.

### 4.8 Vercel route configuration

Two routes care about workflow execution:

- `src/app/api/workflows/[id]/run/route.ts`: `export const maxDuration = 800;`
- `src/app/api/chat/sessions/[sessionId]/messages/route.ts`: `export const maxDuration = 800;`

Both were bumped to 800 seconds in commits `b29dd00`, `ded2859`, `4f9ae2e`, `d3e794f`. If you add a new route that runs a workflow, set `maxDuration = 800` on it too. Without it, Vercel kills the function at the plan default (15 to 60 seconds depending on tier) and the workflow hangs mid-step.

### 4.9 Rate limits to respect

| Surface | Limit | How it surfaces | Mitigation |
|---------|-------|-----------------|-----------|
| Klaviyo | ~10 to 75 req/s per endpoint | Shared error handler at `src/lib/tools/adapters/shared-error-handler.ts`: "Rate limited by Klaviyo. Try again in N seconds." | Reduce fan-out in the step, add backoff. |
| BigQuery concurrency | 100 interactive queries per project | Query failure | Keep parallel branches well below. |
| BigQuery scan | $5 per TB scanned | Cost (Klaviyo incident: $2.27k) | Always add a date filter and LIMIT on exploratory queries. See Pitfall P8. |
| Claude API | Per-account tier | 429 on step output injection at 4000+ chars, fixed in `1b54b36` | Truncate upstream or reduce parallelism. |
| In-app rate limit | `RATE_LIMIT_TIERS` in `src/lib/middleware/rate-limit.ts` | API 429 | Per-user per-tier. UI-triggered runs go through this. |
| Knowledge-script bucket | 50 tokens per 60 seconds | Script backoff | Separate from workflow execution; if the workflow calls these scripts, know they are already throttled. |

### 4.10 Sub-agent timeouts

Workflow parallel steps spawn subagents. The timeout chain:

| Layer | Default | Source |
|-------|---------|--------|
| Subagent | 300,000 ms (300 s) | `src/lib/orchestration/subagent-runner.ts:14` (`DEFAULT_SUBAGENT_TIMEOUT_MS`) |
| Step | 600,000 ms (600 s) | `src/lib/workflows/step-executor.ts:171` (`DEFAULT_STEP_TIMEOUT_MS`) |
| Concurrency step | 300,000 ms | `src/lib/orchestration/types.ts:71-72` |
| Workflow | 600,000 ms default, `timeout_seconds` field overrides | Chat tool adapter and in-memory WorkflowRun both default to 800 s per commits `ded2859` and `4f9ae2e` |
| Vercel route | 800 s | section 4.8 |

Per-step override in YAML:

```yaml
- name: Heavy Research Step
  type: agent
  timeout_ms: 900000   # 15 minutes
  prompt: ...
```

The `timeout_ms` field maps to internal `timeoutMs` per `yaml-parser.ts:117-119`. Added in commit `4e3106e`.

**What happens on timeout.** A `StepTimeoutError` is thrown. The step is marked `failed` (not `timed_out`, intentionally, per step-executor.ts lines 175 to 186). The existing `on_error` recovery path applies: `fail` stops the run, `retry` retries, `skip` moves on, `human_review` parks it.

**Known limitation.** The in-flight LLM fetch is NOT aborted on timeout. There is no AbortController threaded into AgentLoop. The provider connection keeps running in the Node background until the provider closes it. Accepted for Workflow Engine V3. See Pitfall P9.

If a run is timing out repeatedly:

1. Look at which step is timing out in the run detail page.
2. If it is a parallel step with many branches, reduce the branches.
3. If the step's prompt is injecting step N output over 4000 chars, truncate upstream.
4. Add a per-step `timeout_ms: 900000` override if the step genuinely needs longer.
5. Check subagent logs in console for "Subagent timed out after Nms".

### 4.11 Pre-merge checklist

- [ ] Copy-first pattern followed; original file intact until final rename.
- [ ] `version:` bumped in the edited YAML.
- [ ] `npx vitest run src/lib/workflows/__tests__/` passes.
- [ ] `npx tsc --noEmit` clean.
- [ ] `npm run lint:security` clean (if you touched migrations).
- [ ] Workflow ran end-to-end in a non-production workspace.
- [ ] Artifact from the test run was reviewed line by line.
- [ ] All `tools:` lists are explicit, no inherited defaults (see P4).
- [ ] All `on_error:` values are set.
- [ ] All `inputs:` arrays on synthesis steps match current step names.
- [ ] No raw JSON over 4000 chars injected via `{{}}` (see P2).
- [ ] No em dashes anywhere.
- [ ] Branch follows `swarm/your-slug` pattern, PR opened against master.
- [ ] COMMANDER.md updated (Start, Blocker if any, Done on merge).

---

## 5. Pitfalls

These have actually broken this codebase. Each has a commit SHA. Read them before editing.

### P1: `{{steps.N.output}}` placeholders silently did nothing

**What went wrong.** YAML templates wrote `{{steps.0.output}}`. The interpolation regex matched word characters only (no dots), so every dotted reference was skipped silently. Research-phase subagents got empty prompts and failed.

**Why.** Internal naming is `step_N_output` (underscores). YAML-facing name was `steps.N.output` (dots). Two conventions, no bridge.

**How to avoid.** Use `{{step_N_output}}` (works today), or trust `normalizeStepRefs()` added in `fbab587` to bridge the dotted form. If you add a new placeholder format, test against `src/lib/workflows/__tests__/interpolation.test.ts` first.

Fix commit: `fbab587` fix(workflow): resolve research phase subagent failures + state transition bug.

### P2: Step output over 4000 chars triggered Claude 429 downstream

**What went wrong.** Step 0 produced about 5000 tokens of JSON. The full payload was interpolated into step 3's prompt. Step 3 hit Claude API 429.

**Why.** No cap on interpolation size.

**How to avoid.** Step outputs are now truncated at 4000 chars in `1b54b36`. Do not raise the cap. If you need to pass a large payload, write it to an artifact in step N and reference the artifact by ID in step N+1 instead of splatting JSON through `{{}}`.

Fix commit: `1b54b36` fix(workflow): truncate step output context + clear subagent timeout.

### P3: Dangling setTimeout kept the event loop alive for 75 seconds after all subagents failed

**What went wrong.** When every subagent failed quickly, the parent timeout `setTimeout` was not cleared. The Node event loop stayed busy for the full timeout duration doing nothing.

**Why.** `Promise.race` settled but no one called `clearTimeout`.

**How to avoid.** Already fixed in `1b54b36`. If you add a new `Promise.race` with a timeout in the orchestration layer, clear the timer in a `finally` block.

### P4: YAML branches without `tools:` inherited ALL workspace tools

**What went wrong.** A subagent branch defined in YAML without a `tools:` field got every tool registered for the workspace. If a workspace had destructive tools registered, a read-only analysis branch could reach them.

**Why.** The fallback was "no tools listed means no restriction", which meant "all tools." It should have been "no tools means no tools."

**How to avoid.** Always specify `tools:` on every branch, even if it is an empty list. Do not rely on the default. Fixed in `fbab587`.

### P5: Retry recovery attempted invalid `failed -> pending` state transition

**What went wrong.** A step with `on_error: retry` tried to transition from `failed` back to `pending` so the executor would run it again. The state machine rejected that as invalid, so the retry never happened.

**Why.** Only `failed -> running` is a valid retry transition.

**How to avoid.** Fixed in `fbab587`. If you write new state-machine transitions, read `src/lib/workflows/state-machine.ts` first and add a unit test.

### P6: Synthesis strategy `vote` was removed but some YAML still used it

**What went wrong.** The `vote` strategy existed in V2, was removed in V3. Some `workflow_runs` rows persisted with legacy strategy values. The result aggregator switch crashed on unknown strategy.

**Why.** No defensive default case in the switch.

**How to avoid.** Use only `concatenate` or `synthesize` in YAML. `VALID_STRATEGY` in `yaml-validator.ts:74` is the allowed set. Commit `d92c05c` added a defensive `default: concatenate` fallback plus warning logs, but do not rely on it. Write valid YAML.

### P7: Default workflow timeout was 300s in the API route but 600s in the executor

**What went wrong.** API route said "give up after 300s." Step executor said "you have 600s per step." Six-step email workflows ran for 400s, completed 5 steps, then the API route killed the connection.

**Why.** Two defaults in two files, not synced.

**How to avoid.** Commit `d985344` aligned both to 600s. Then `b29dd00`, `ded2859`, `4f9ae2e` bumped to 800s to accommodate chat tool adapter runs. If you introduce a new timeout constant, search for every occurrence of the old one and update them together. Symptom to watch for: a run hits a specific step count, then dies without an error message.

### P8: Klaviyo workflow queries an unpartitioned BigQuery table

**What went wrong.** Not a workflow bug per se, but relevant: the Klaviyo ETL cost incident on 2026-04-20 accumulated $2.27k in BigQuery bills because `raw_klaviyo.events` was unpartitioned (929 GB, 521M rows) and MERGEs were unfiltered. 21,042 MERGEs at $5/TB = $1,650.

**Why.** Missing partition on the target table plus no WHERE clause on the incoming MERGE. Every MERGE scanned the entire table.

**How to avoid.** When a Klaviyo workflow step says `FROM raw_klaviyo.events`, always add `WHERE date >= DATE_SUB(CURRENT_DATE(), INTERVAL 7 DAY)` or equivalent. The five Scentbird-Klaviyo briefing YAMLs in `data/workflows/` all query `starmynd-scentbird.gold_klaviyo.kyn_email_channel_performance`, which is the gold layer (pre-aggregated, partitioned). They do this correctly. If you write a workflow reading the raw layer, do not skip the date filter.

### P9: AbortController is not threaded into AgentLoop, so timeouts do not stop the LLM call

**What went wrong.** A step times out, the state machine marks it failed, but the underlying HTTP fetch to the LLM provider keeps running and keeps costing money.

**Why.** By design for V3. Threading AbortController through AgentLoop is tracked in `docs/fix-design.md` "Open Questions" item 1.

**How to avoid.** Know that timeout does not equal free. If you set a 900s timeout on an expensive step, you may still pay for a 1500s LLM generation in the background. Reduce retry fan-out. Consider shorter timeouts if cost matters more than completion.

### P10: No em dashes (SWARM-RULES Rule 13)

If you generate any content from a workflow (artifacts, reports, emails), no em dashes. Agents scatter them everywhere and it looks wrong in client-facing output. Use commas, periods, colons, or restructure.

### P11: Branch, PR, merge. Update COMMANDER (SWARM-RULES Rules 1 and 5)

Workflow YAML changes are commits like any other. `swarm/your-slug` branch, PR, merge. Do not hotfix directly on master. Update `Repos/swarms/commander/COMMANDER.md` when you start, block, and complete. Skipping this causes parallel swarms to collide on the same file.

### P12: Audit before you port (SWARM-RULES Rule 16 Gate 1 and Rule 19)

If you are duplicating a workflow from another client, verify every field, every table, and every column before editing. Client A's `kyn_email_channel_performance` view may not have the same columns as Client B's. Wave 0 audit caught 3 to 5 brief-vs-reality discrepancies on every swarm that ran it. Skipping this step cost rework time in VO-002 and SYS-002.

### P13: Anti-patterns visible in the YAMLs themselves

Read the Scentbird YAMLs before writing new ones. Patterns to copy:

- Every step declares `on_error`: `fail`, `skip`, or `retry`. Never omit.
- Every step declares `output_format` (`markdown`, `json`, `html`, `text`). Downstream synthesis steps depend on it.
- Every step declares `tools:` explicitly, even if only one tool is needed. Never inherit (see P4).
- Synthesis steps list `inputs:` explicitly, naming prior step names verbatim. If you rename a step, update every `inputs:` entry.
- Queries include `SAFE_DIVIDE` everywhere you divide. Zero-denominator crashes are real.
- Queries include `HAVING SUM(sent) >= 100` or similar to filter out noise.
- Every briefing prompt includes the caveats block: Apple Mail Privacy Protection inflates opens, delivered data unavailable, last-touch attribution. Do not drop these when you edit.

Things NOT to do, visible as anti-patterns elsewhere in the ecosystem:

- Do not hardcode workspace IDs in prompts. Use `{{workspace_name}}` and variables.
- Do not put API keys or tokens in the YAML. Credentials resolve via the workspace credential store, per commit `7cec221` (API key credential fallback for Klaviyo and other non-OAuth sources).
- Do not reference `starmynd-scentbird.*` directly unless you are editing a Scentbird-only workflow. Use the workspace-scoped resolver.
- Do not use `output_format: json` and then write free-form prose in the prompt. Downstream parsers break. Either use `json` and produce valid JSON, or use `markdown` and accept free-form.

---

## 6. Where to Go From Here

For field-by-field questions about the schema, come back to section 2. For incident history with commit SHAs, section 5. For the pre-merge checklist, section 4.11. For runtime internals, the authoritative files are `src/lib/workflows/yaml-parser.ts`, `yaml-validator.ts`, `interpolation.ts`, and `step-executor.ts` in `Repos/starmynd-app/`. The parser test suite at `src/lib/workflows/__tests__/` is the shortest path to understanding edge cases: read `yaml-workflow.test.ts` first, then `interpolation.test.ts`. If you hit a situation this guide does not cover (novel YAML field, unexplained runtime behavior, conflicting rate limits), escalate per `.claude/rules/governance/escalation.md`: state the situation, present two options with trade-offs, recommend one, wait for a decision before proceeding.
