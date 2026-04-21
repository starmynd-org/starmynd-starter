# Workflow YAML Schema Reference

This draft documents the YAML workflow format that the StarMynd workflow engine reads. The authoritative sources are:

- `src/lib/workflows/yaml-parser.ts` (parser that converts YAML to internal format)
- `src/lib/workflows/yaml-validator.ts` (schema validator and type shapes)
- `src/lib/workflows/interpolation.ts` (variable substitution inside prompts)
- `src/lib/workflows/step-executor.ts` (runtime behavior: retries, timeouts, conditions)
- `src/lib/workflows/step-templates.ts` (builder-side starter step shapes)

Audience is an operator who can read YAML and wants to know what fields exist, what values are legal, and how references resolve.

---

## 1. What a workflow YAML is

A workflow YAML file is a declarative definition of an ordered sequence of AI agent steps. The parser reads the file, validates it against a fixed schema, and emits an internal workflow entity with metadata that the runtime executes step by step. Each step is typically a single AI agent prompt, a parallel fan-out of agents with a synthesis stage, or a synthesis of earlier step outputs. Steps receive variable values supplied at run time and can reference prior step outputs through a `{{...}}` placeholder syntax.

---

## 2. Top-level fields

The validator (`validateWorkflowYaml` in `yaml-validator.ts`) reads the following top-level keys. Any key not listed here is ignored. The parser (`parseWorkflowYaml`) uses the same set.

| Field         | Required | Type                             | Notes                                                                                                                                                                       |
|---------------|----------|----------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `name`        | yes      | non-empty string                 | Display title of the workflow. Maps to internal `title`.                                                                                                                   |
| `steps`       | yes      | non-empty array                  | Ordered list of steps. Must contain at least one step.                                                                                                                     |
| `version`     | no       | string                           | Free-form version label (e.g. `"1.0"`, `"1.0.0"`). Defaults to `"1.0.0"` if omitted. Stored in `metadata.version`.                                                          |
| `description` | no       | string                           | Long-form summary of what the workflow does. YAML block scalars (`>` or `\|`) are welcome.                                                                                 |
| `tags`        | no       | array of strings                 | Used for filtering and discovery. Stored on the internal workflow record.                                                                                                   |
| `schedule`    | no       | string                           | Free-form schedule hint (typically a cron expression). The parser stores it on `metadata.schedule` but the validator does not parse cron syntax.                            |
| `variables`   | no       | map of variable definitions      | Workflow-level defaults and descriptions for values passed in at run time. See section 4.                                                                                   |

Notes on what is NOT a top-level field even if you see it in docs or IDEs:

- There is no top-level `id`. The internal workflow ID is assigned when the record is created; the YAML uses `name` to title the workflow.
- There is no top-level `inputs`, `outputs`, `artifacts`, or `metadata` block. Artifacts are produced by steps calling the `create_artifact` tool at runtime, not declared in YAML. Variables serve the role of "inputs".
- There is no top-level `trigger` block. Workflows are triggered by the API (`POST /api/workflows/{id}/runs`), by scheduled jobs, or by the UI. The YAML itself does not declare a trigger.
- There is no top-level `timeout`. Per-step timeout is declared on each step (`timeout_ms`). Workflow-level timeout defaults (600 s) are set in the runtime.

### 2.1 Top-level validator errors

The following errors come from `validateWorkflowYaml` when top-level fields are wrong.

- `Workflow must be a YAML object`: the parsed YAML is not an object (e.g. empty file, a list at the root).
- `Missing required field: name`: `name` is missing, empty, or not a string.
- `Missing or empty required field: steps (must have at least one step)`: `steps` is missing, not an array, or an empty array. When this fires the validator stops and returns immediately, so step-level errors are not reported until `steps` is populated.
- `Field "version" must be a string`: `version` exists but is not a string.
- `Field "description" must be a string`: `description` exists but is not a string.
- `Field "tags" must be an array of strings`: `tags` exists but is not an array. The validator does not currently check that each entry is a string.
- `Field "schedule" must be a string`: `schedule` exists but is not a string.
- `Field "variables" must be a map of variable definitions`: `variables` is set but is not an object (for example an array).

---

## 3. Step schema

Each entry in the `steps` array describes one unit of work. The shape depends on `type`, but the shared fields are the same.

### 3.1 Common step fields (all types)

| Field           | Required        | Type                                                                      | Notes                                                                                                                                                                                                  |
|-----------------|-----------------|---------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `name`          | yes             | non-empty string                                                          | Must be unique within the workflow. Used by synthesis `inputs` and by `condition.depends_on` to reference this step.                                                                                   |
| `type`          | no              | `agent` \| `parallel` \| `synthesis`                                      | Defaults to `agent` if omitted. `webhook_output` exists as an internal step type (see `step-templates.ts`) but the YAML validator today only accepts the three listed.                                  |
| `prompt`        | depends on type | string                                                                    | Required for `type: agent`. Optional for `parallel` (each branch has its own prompt) and for `synthesis` (default merge prompt is used when absent).                                                    |
| `model`         | no              | string                                                                    | Optional model override at the step level. Passed through into step config.                                                                                                                            |
| `temperature`   | no              | number, 0.0 to 1.0                                                        | Rejected if outside `[0, 1]` or not a number.                                                                                                                                                          |
| `tools`         | no              | array of strings                                                          | Names of tools the agent can use for this step (for example `run_sql_query`, `search_knowledge`, `create_artifact`). Validator does not check the names; the tool router resolves them at runtime.      |
| `output_format` | no              | `markdown` \| `json` \| `html` \| `text`                                  | Hint to the agent for its output shape. Stored in step config.                                                                                                                                         |
| `delegation`    | no              | `auto` \| `notify` \| `approve` \| `suggest` \| `veto`                    | Maps to internal delegation level 0..4. Defaults to `auto` (level 0).                                                                                                                                  |
| `on_error`      | no              | `fail` \| `skip` \| `retry` \| `human_review`                             | Error recovery strategy. Defaults to `fail`. See section 3.5.                                                                                                                                          |
| `timeout_ms`    | no              | number (milliseconds)                                                     | Per-step timeout override. Stored as `timeoutMs` in step config. The runtime default is 600000 ms (`DEFAULT_STEP_TIMEOUT_MS` in `step-executor.ts`).                                                    |
| `condition`     | no              | object: `{ depends_on, match?, not_match? }`                              | Conditional execution. See section 3.6.                                                                                                                                                                |

### 3.2 Type `agent`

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

### 3.3 Type `parallel`

Runs multiple sub-agents concurrently, then optionally synthesizes their outputs.

Additional fields:

| Field       | Required | Type                                       | Notes                                                                                                             |
|-------------|----------|--------------------------------------------|-------------------------------------------------------------------------------------------------------------------|
| `branches`  | yes      | array of branch objects (min 1)            | Each branch runs as its own agent. See branch shape below.                                                         |
| `synthesis` | no       | object: `{ strategy?, prompt? }`           | Describes how to combine branch outputs. `strategy` is `concatenate` or `synthesize`. `prompt` customizes merge. |

Branch shape (`WorkflowYamlBranch`):

| Field         | Required | Type     | Notes                                                        |
|---------------|----------|----------|--------------------------------------------------------------|
| `name`        | yes      | string   | Label for this branch.                                       |
| `prompt`      | yes      | string   | The agent prompt for this branch.                            |
| `tools`       | no       | array    | Tools available to this branch.                              |
| `model`       | no       | string   | Per-branch model override.                                   |
| `temperature` | no       | number   | Per-branch temperature override. Validator does not re-check bounds on branch-level temperature. |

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

### 3.4 Type `synthesis`

Combines outputs of earlier steps into one result. The step references prior steps by name.

Additional fields:

| Field      | Required | Type                          | Notes                                                                                                     |
|------------|----------|-------------------------------|-----------------------------------------------------------------------------------------------------------|
| `inputs`   | yes      | non-empty array of step names | Each name must match an earlier step in the workflow. Forward references are rejected.                    |
| `strategy` | no       | `concatenate` \| `synthesize` | `concatenate` simply joins outputs. `synthesize` calls an agent using the step's `prompt` to merge them. |
| `prompt`   | no       | string                        | Custom merge instructions when `strategy: synthesize`. Stored as the synthesis step's content.            |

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

### 3.5 `on_error` semantics

Values accepted by the validator are `fail`, `skip`, `retry`, `human_review`. Runtime behavior from `step-executor.ts`:

- `fail` (default): a step error terminates the run. Remaining steps are not executed.
- `skip`: the step is marked failed but the run continues with the next step.
- `retry`: the runtime retries up to `DEFAULT_MAX_RETRIES = 3` attempts. After the third failure the run fails.
- `human_review`: the run is paused for human intervention. The UI offers resume and skip actions.

### 3.6 Conditional execution (`condition`)

Condition block shape (`WorkflowYamlCondition`):

```yaml
condition:
  depends_on: previous-step-name   # required, must be an earlier step name
  match: "ALERT"                   # optional substring match (case-insensitive)
  not_match: "OK"                  # optional field in the YAML schema
```

Validator rules:

- `depends_on` is required and must be a string.
- `depends_on` must reference a step that appears earlier in the workflow. A forward reference produces `references an undefined or later step`.

Runtime rules (from `evaluateCondition` in `step-executor.ts`):

- If `match` is absent or empty, the step is skipped only when the referenced step produced no output (empty string after coercion).
- If `match` is present, the step runs only when the referenced output contains `match` as a case-insensitive substring. Otherwise the step is skipped with the reason `Condition not met: step N output did not contain "..."`.
- `not_match` is accepted and stored by the parser but is not currently read by `evaluateCondition`. Treat it as forward-declared and not yet wired.

### 3.7 Step-level validator errors

Listed in order of appearance in `validateWorkflowYaml`. `steps[i]` is replaced with the step's index.

- `steps[i]: missing required field "name"`: step name is missing, empty, or not a string. The rest of the step's validation is skipped.
- `steps[i]: duplicate step name "X"`: two steps share the same `name`. Names must be unique because synthesis and conditions reference them.
- `steps[i]: invalid type "X". Must be: agent, parallel, synthesis`: `type` is not one of the three accepted values.
- `steps[i] ("X"): agent step requires a "prompt" field`: `type: agent` without a `prompt`.
- `steps[i]: invalid delegation "X". Must be: auto, notify, approve, suggest, veto`.
- `steps[i]: invalid on_error "X". Must be: fail, skip, retry, human_review`.
- `steps[i]: temperature must be a number between 0.0 and 1.0`.
- `steps[i]: invalid output_format "X". Must be: markdown, json, html, text`.
- `steps[i] ("X"): parallel step requires at least one branch`: `type: parallel` with missing or empty `branches`.
- `steps[i].branches[j]: missing required field "name"`: a branch without a name.
- `steps[i].branches[j]: missing required field "prompt"`: a branch without a prompt.
- `steps[i].synthesis: invalid strategy "X"`: the embedded synthesis block's `strategy` is not `concatenate` or `synthesize`.
- `steps[i] ("X"): synthesis step requires at least one input`.
- `steps[i]: input "X" references an undefined or later step`: a synthesis `inputs` entry does not match an earlier step.
- `steps[i]: invalid strategy "X"`: synthesis step `strategy` is not `concatenate` or `synthesize`.
- `steps[i].condition: missing required field "depends_on"`.
- `steps[i].condition: depends_on "X" references an undefined or later step`.

Note: `vote` used to be a synthesis strategy in V2 and was removed in V3. The validator rejects it today.

---

## 4. Variables and interpolation

### 4.1 `variables` block

The top-level `variables` map declares run-time inputs. Two shapes are accepted per entry:

String shorthand (the string becomes the default):

```yaml
variables:
  brand_name: "Scentbird"
```

Object form (`WorkflowYamlVariable`):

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

- `default` (string): the value used when the caller does not supply one. Values are treated as strings at the YAML layer.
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

### 4.2 `{{...}}` placeholder syntax

From `interpolation.ts`, the engine supports one interpolation pattern: `{{variable_name}}` where `variable_name` matches `[a-zA-Z_][a-zA-Z0-9_]*`. Whitespace inside the braces is allowed and ignored: `{{ brand_name }}` is equivalent to `{{brand_name}}`.

Two categories of variables are available inside a step prompt:

1. Workflow-level variables from the `variables` block, keyed by their declared name. Example: `{{brand_name}}` or `{{lookback_days}}`.
2. Prior step outputs, keyed by step index: `{{step_0_output}}`, `{{step_1_output}}`, and so on, zero-indexed in declaration order.

The engine also accepts a dotted alias for step outputs: `{{steps.N.output}}` is normalized to `{{step_N_output}}` before substitution. In the Scentbird sequences this is the form used in prompts, for example `{{steps.0.output}}`.

Resolution rules:

- Variables are available from the first step onward for workflow variables, and only from the step AFTER they were produced for step outputs. A step cannot reference its own output or a later step's output.
- Missing or null variables leave the placeholder in place. There is no "empty string" fallback; the literal text `{{unknown}}` is preserved in the prompt.
- Step output values are stringified. Strings pass through, objects with a `text` field use that field, everything else is run through `JSON.stringify`. Outputs longer than 4000 characters are truncated with a trailing note `[Output truncated from N chars]`.

Scope boundary (security): interpolation is applied only to prompt content and to the top-level strings of webhook payload templates. It is NOT applied to webhook URLs, webhook headers, or auth configuration. This is intentional, to prevent variable injection into security-sensitive fields.

### 4.3 Example of interpolation in practice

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

---

## 5. Validation rules: full list

These are the errors the validator raises, consolidated for quick reference.

Top-level:

1. `Workflow must be a YAML object`
2. `Missing required field: name`
3. `Missing or empty required field: steps (must have at least one step)`
4. `Field "version" must be a string`
5. `Field "description" must be a string`
6. `Field "tags" must be an array of strings`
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
- Whether variable names referenced in prompts (`{{foo}}`) are declared in `variables`. Unresolved placeholders pass through and appear literally in the prompt.
- Whether `schedule` is a valid cron expression.
- Whether `not_match` is set on a condition (it is accepted but unused at runtime).
- Whether `model` names are valid.

---

## 6. Minimal valid workflow

The smallest workflow that parses and validates:

```yaml
name: Hello World
steps:
  - name: greet
    prompt: |
      Say hello and return a one-line greeting.
```

This single-step workflow has the default `type: agent`, the default `on_error: fail`, and no variables. It runs the prompt through an agent and returns the output.

---

## 7. Annotated real example: `post-purchase-email-sequence.yaml`

This is one of the Scentbird email-sequence workflows. Annotations follow each block.

```yaml
name: Post-Purchase Email Sequence
description: >
  5-email post-purchase sequence using psychological progression.
  Each email serves a distinct psychological job: anxiety reduction,
  social proof, friction removal, reciprocity, and loss aversion.
version: "1.0"
tags: [email, post-purchase, sequence, retention]
```

Top-level metadata. `name` is required, `description` is a YAML block scalar (folded with `>`), `version` is a free-form string, and `tags` is an array used for discovery. No `schedule` is set, so this workflow is triggered manually or via API.

```yaml
variables:
  brand_name:
    default: ""
    description: "The brand name (e.g., Scentbird, Drift)"
  segment_id:
    default: "new_customer"
    description: "Target segment ID from the brand config"
  product_context:
    default: ""
    description: "Optional: specific product or order context"
```

Three variables with object-form declarations. `brand_name` has an empty default so callers MUST supply it at run time for the output to make sense. `segment_id` defaults to `"new_customer"`. All three are referenced in Step 0 as `{{brand_name}}`, `{{segment_id}}`, and `{{product_context}}`.

```yaml
steps:
  - name: Context Assembly
    type: agent
    output_format: json
    on_error: fail
    tools:
      - search_knowledge
      - recall_memories
    prompt: |
      You are a brand strategist assembling context for a post-purchase email sequence.

      Search the knowledge base for the brand "{{brand_name}}" to get:
      ...
```

Step 0 is an `agent` step. Key choices:

- `output_format: json` tells the engine the agent is expected to return JSON. This is passed into step config so the UI can parse the output accordingly.
- `on_error: fail` (the default, stated explicitly here) means any failure in this step ends the run. Since every later step depends on this output, that is correct.
- `tools` lists two knowledge tools the agent can call. The validator does not check these names; the tool router resolves them at runtime.
- The prompt interpolates `{{brand_name}}`, `{{segment_id}}`, and `{{product_context}}` from the variables block.
- The step has no `model` or `temperature` override, so the workflow default model is used.

```yaml
  - name: "Email 1: Reduce Anxiety"
    type: agent
    output_format: html
    on_error: retry
    tools:
      - create_artifact
      - search_knowledge
    prompt: |
      Generate Email 1 of the post-purchase sequence.

      ## Context from prior step
      {{steps.0.output}}

      ## Psychological Job: REDUCE ANXIETY
      ...
```

Step 1 references the output of Step 0 using `{{steps.0.output}}`. Note the zero-indexing: the first step is index 0. The engine normalizes this to `{{step_0_output}}` before substituting. Other choices:

- `output_format: html` signals the agent should emit HTML, which the `create_artifact` tool writes out as an artifact.
- `on_error: retry` means transient failures are retried up to three times before the run fails.
- The step name is quoted because it contains a colon, which is a YAML syntactical character.

```yaml
  - name: "Email 2: Social Proof"
    type: agent
    output_format: html
    on_error: retry
    tools:
      - create_artifact
      - search_knowledge
    prompt: |
      Generate Email 2 of the post-purchase sequence.

      ## Context from prior step
      {{steps.0.output}}
      ...
```

Steps 2 through 5 repeat the same pattern: each references `{{steps.0.output}}` (the context brief) rather than the previous email. This is deliberate: each email is generated independently from the shared context, not chained off the previous email. A more conventional chain would be `{{steps.{N-1}.output}}`, but the designer chose a star topology anchored on Step 0.

```yaml
  - name: "Email 5: Loss Aversion (Plain Text)"
    type: agent
    output_format: html
    on_error: retry
    tools:
      - create_artifact
    prompt: |
      Generate Email 5 of the post-purchase sequence.

      ## Context from prior step
      {{steps.0.output}}

      ## IMPORTANT: This is a PLAIN TEXT email.
      ...
```

Step 5 is the last agent step. It drops `search_knowledge` from the tool list because the plain-text email does not need design-token lookups. The prompt still flows from the Step 0 context brief through `{{steps.0.output}}`.

Overall shape of this workflow:

- One "context assembly" step that searches the knowledge base and produces a JSON brief.
- Five independent email-generation steps, each interpolating the same brief and writing an HTML artifact.
- No `parallel` or `synthesis` step types are used. Every email is sequential in the YAML but independent in its inputs.

---

## 8. Where the YAML shows up in the runtime

This section is not part of the schema but answers a frequent operator question: what happens after parsing?

1. `parseWorkflowYaml` validates then converts the YAML into an `InternalWorkflow` with `title`, `description`, `tags`, and a `metadata` object.
2. `metadata` holds `version`, optional `schedule`, the expanded `steps` array, and optional `variables`.
3. Each step is stored with `title`, `content` (the `prompt`), `step_type` (`agent`, `parallel_agents`, or `synthesis`, note the underscore conversion), `delegation_level` (numeric), `error_recovery`, and `sort_order`. Extras like `model`, `temperature`, `tools`, `output_format`, `timeoutMs`, `agents` (for parallel), `inputStepIndices` (for synthesis), and `condition` are stored on `step_config`.
4. At run time, the `StepExecutor` reads these rows, interpolates variables and prior step outputs, and invokes the agent loop for each step. Condition evaluation, retries, and timeouts are applied as described above.

Operators editing YAML should remember that field renames happen at the parser boundary (for example `type: parallel` becomes `step_type: parallel_agents` internally), so searches in the database may need to use the internal names.
