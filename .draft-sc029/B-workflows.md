# SC-029 Wave-1 Agent B Draft: Scentbird Email Workflows Deep-Dive

Audience: Dominic (operator). You will read these YAMLs and eventually tweak them.
Status: draft for Wave 2 consolidation. Doc-only.

Scope: the four email-sequence workflow YAMLs at `Repos/starmynd-app/data/workflows/`.
Out of scope: the five `scentbird-klaviyo-*.yaml` workflows.

Conventions shared by all four workflows:

- Each YAML has the same top-level shape: `name`, `description`, `version: "1.0"`, `tags`, `variables`, `steps`.
- Each has 3 input variables with the same names and defaults vary only on `segment_id`: `brand_name` (empty string default), `segment_id` (per-sequence default), `product_context` (empty string default).
- Each runs Step 0 as a JSON "Context Assembly" agent step that searches the knowledge base, then Steps 1 through 5 as agent steps that each call `create_artifact` and return one HTML email.
- Every content step references the Step 0 output via `{{steps.0.output}}`. There is no other inter-step wiring. Steps 1 through 5 do not feed each other.
- Step 0 has `on_error: fail`. Steps 1 through 5 have `on_error: retry`. No retry count or backoff is specified in the YAML, so retry behavior is whatever the workflow engine defaults to.
- Step 5 in every sequence is the "plain text" email. It intentionally drops `search_knowledge` from its tool list and keeps only `create_artifact`. The other four content steps keep both tools.
- Every content-step prompt bakes in the same HTML rules: inline CSS, `role="presentation"` table layout, preheader text that differs from the subject, alt text on every image, 600px max width, footer with address and unsubscribe, and an explicit "do not use em dashes" instruction.
- Every content step asks for A/B subject line variants under 50 characters.

---

## 1. post-purchase-email-sequence

### Purpose

Run a five-email drip after a customer purchase to reduce buyer's remorse, reinforce the purchase decision, and set up the next purchase or review. Retention, not acquisition.

### Trigger

Not defined in the YAML. The workflow is invoked externally with the three variables populated. `segment_id` defaults to `new_customer`. The trigger mechanism (Klaviyo flow, manual run, API call) lives outside this file.

### Inputs

- `brand_name` (string). Example: "Scentbird". Used to look up brand voice, design tokens, segment info in the knowledge base.
- `segment_id` (string, default `new_customer`). Used to pull segment profile, primary angle, CTA link, avoid words.
- `product_context` (string, optional). Free text about the specific product or order.
- Implicit: the `search_knowledge` tool must be able to resolve brand assets, segment config, and post-purchase strategy docs in the KB.
- Implicit: the `recall_memories` tool on Step 0 (surfaces prior runs or prior brand context).

### Step-by-step

1. **Step 0: Context Assembly** (`type: agent`, `output_format: json`, `on_error: fail`). Tools: `search_knowledge`, `recall_memories`. Searches for brand voice, design tokens, segment details, "post-purchase email strategy", and "psychological progression email sequence". Compiles a JSON brief with five sections: `brand_voice`, `design_tokens`, `segment`, `strategy`, `compliance`. Output is raw JSON with no markdown fences. This output is the context brief every downstream step consumes.
2. **Step 1: Email 1 Reduce Anxiety** (`on_error: retry`, Day 0). Tools: `create_artifact`, `search_knowledge`. Reads `{{steps.0.output}}`. Psychological job: reduce buyer's remorse. No selling. Components: Header, Hero (reassurance headline), Body Text (practical tips), Feature Block (what to expect), Footer. Output: one HTML artifact titled `{{brand_name}} Post-Purchase Email 1: Reduce Anxiety`.
3. **Step 2: Email 2 Social Proof** (Day 2). Same tools. Components: Header, Body Text, Social Proof Block (2-3 reviews), CTA Section (share your experience), Footer. Output: HTML artifact titled `... Email 2: Social Proof`.
4. **Step 3: Email 3 Remove Friction** (Day 4). Components: Header, Hero (education headline), Feature Block (3 tips), Body Text (FAQ), CTA Section (get help), Footer. Output: HTML artifact `... Email 3: Remove Friction`.
5. **Step 4: Email 4 Reciprocity** (Day 7). Prompt spells out an 80/20 give-to-ask ratio. Components: Header, Body Text (value + check-in), Feature Block (bonus content), CTA Section (soft ask), Footer. Output: HTML artifact `... Email 4: Reciprocity`.
6. **Step 5: Email 5 Loss Aversion Plain Text** (Day 10). Tools: `create_artifact` only. No design blocks, no hero, no colored buttons. Minimal HTML wrapper, 600px centered table, 16px body text at line-height 1.6 in #333333. CTA is "reply to this email". Subject is personal and plain. Output: HTML artifact `... Email 5: Loss Aversion (Plain Text)`.

All five content steps run against `{{steps.0.output}}`. None reads from any other step.

### Artifacts produced

- One JSON context brief from Step 0. Not captured as an artifact, but available to downstream steps as step output.
- Five HTML artifacts via `create_artifact` calls, one per email, with titles templated from `brand_name`.
- Each artifact contains the generated HTML body, subject line A/B variants, and preheader text.

### Known quirks and gotchas

- No `schedule` or `delay` fields in the YAML. The "Day 0, Day 2, Day 4, Day 7, Day 10" cadence is written only in the prompt text. The workflow runs all five steps back to back when invoked. Scheduling is the caller's problem.
- Step 5 drops the `search_knowledge` tool. Plain-text content is composed from the Step 0 brief only, without a fresh KB hit. If Step 0 missed something, Step 5 cannot recover.
- `on_error: retry` on all content steps with no retry policy specified. Watch for runaway retries if the model emits malformed HTML.
- The `## Component Assembly` block in each prompt lists components as a comma-separated sentence, not a structured list. Any component schema validation has to be text-matching, not list parsing.
- Every step prompt repeats the "do not use em dashes" rule. This is redundant but intentional: each agent step runs fresh, so the rule must live in every prompt.
- The anxiety step says "Do NOT sell anything in this email" in all caps. That is the only content step with a hard no-sell rule.
- `product_context` is referenced in Step 0 but not in any of the five email steps. If the caller passes specific order details, those details flow only through the Step 0 brief.

---

## 2. welcome-email-sequence

### Purpose

Run a five-email drip after a new subscriber signs up to deliver the signup promise, educate, build trust, push the first conversion, and leave a low-pressure personal nudge. Onboarding and first-purchase conversion.

### Trigger

Not defined in the YAML. Invoked with variables populated externally. `segment_id` defaults to `new_subscriber`.

### Inputs

Same three variables as the post-purchase sequence (`brand_name`, `segment_id`, `product_context`). Same KB dependencies. Same Step 0 tools (`search_knowledge`, `recall_memories`).

### Step-by-step

1. **Step 0: Context Assembly**. Identical shape to post-purchase: JSON brief with `brand_voice`, `design_tokens`, `segment`, `strategy`, `compliance`. Searches for "welcome email strategy" and "onboarding email sequence" instead of post-purchase terms.
2. **Step 1: Email 1 Deliver Promise** (Immediate, within minutes of signup). Components: Header, Hero (welcome headline + value preview), Body Text (what to expect), CTA Section (get started), Footer. Output: HTML artifact `... Welcome Email 1: Deliver Promise`.
3. **Step 2: Email 2 Product Education** (Day 1). Components: Header, Body Text (intro), Feature Block (3 quick tips), CTA Section (try it now), Footer. Output: `... Welcome Email 2: Product Education`.
4. **Step 3: Email 3 Social Proof + Trust** (Day 3). Components: Header, Body Text (intro), Social Proof Block (2-3 testimonials), Stats Block (key metrics), CTA Section (join the community), Footer. Output: `... Welcome Email 3: Social Proof + Trust`. Note: Stats Block appears here but not in post-purchase Email 2 social proof.
5. **Step 4: Email 4 First Conversion Push** (Day 5). Prompt explicitly says "This is the first email where selling is the primary goal." Components: Header, Hero (offer headline), Body Text (value proposition), Stats Block (social proof numbers), CTA Section (claim offer), Footer. Output: `... Welcome Email 4: First Conversion Push`.
6. **Step 5: Email 5 Soft Nudge Plain Text** (Day 7). Same plain-text rules as post-purchase Step 5. CTA is a simple reply or low-friction action. Output: `... Welcome Email 5: Soft Nudge (Plain Text)`.

### Artifacts produced

- One Step 0 JSON brief (not persisted as an artifact).
- Five HTML artifacts via `create_artifact`.

### Known quirks and gotchas

- Cadence (Immediate, Day 1, Day 3, Day 5, Day 7) exists only in prompt text, same as post-purchase. No scheduler config in the YAML.
- HTML rules section is slightly shorter than the post-purchase version: it compresses several rules into a single line ("Do not use em dashes. Include footer with address and unsubscribe link.") while post-purchase spells them out. Content-equivalent, but if someone edits one YAML expecting line-for-line parity, they will find differences.
- Step 4 is the first and only welcome email that names selling as the primary goal. Steps 1-3 say to deliver value, not sell.
- Step 5 uses the `Soft Nudge` label, not `Loss Aversion`. The psychology framing is gentler than post-purchase Step 5 even though the structure is identical.
- `product_context` is unused outside of Step 0, same limitation as post-purchase.
- Step 0 has `on_error: fail`, which means if KB lookups fail on a welcome run, nothing downstream fires. This is the correct behavior but worth knowing.

---

## 3. winback-email-sequence

### Purpose

Run a five-email drip to re-engage lapsed customers across three weeks, starting warm and escalating to a final goodbye. Retention and churn salvage.

### Trigger

Not defined in the YAML. Invoked externally. `segment_id` defaults to `lapsed_customer`. `product_context` is described as "last purchased product or category" rather than "specific product or order context", but the variable is still optional.

### Inputs

Same three variables. Step 0 tools are the same.

### Step-by-step

1. **Step 0: Context Assembly**. Same JSON schema. Searches for "winback email strategy" and "re-engagement email sequence".
2. **Step 1: Email 1 Recognition** (Day 0). Components: Header, Hero (we miss you headline), Body Text (personal reconnection), CTA Section (come see what is new), Footer. Explicit "no selling yet" rule. Output: `... Winback Email 1: Recognition`.
3. **Step 2: Email 2 FOMO** (Day 3). Components: Header, Body Text, Feature Block (new products/features), Social Proof Block (what others love), CTA Section (see what is new), Footer. This is the only email across all four sequences that combines Feature Block and Social Proof Block in the same email. Output: `... Winback Email 2: FOMO`.
4. **Step 3: Email 3 Special Offer** (Day 7). Components: Header, Hero (offer headline), Body Text (why this offer), Stats Block (savings/value), CTA Section (claim your offer), Footer. Output: `... Winback Email 3: Special Offer`.
5. **Step 4: Email 4 Urgency** (Day 14). Prompt is explicit about honest urgency only, no fake countdown timers. Components: Header, Hero (last chance headline), Body Text (offer reminder + deadline), CTA Section (use before it expires), Footer. Output: `... Winback Email 4: Urgency`.
6. **Step 5: Email 5 Final Goodbye Plain Text** (Day 21). Same plain-text structure. CTA is a simple link back. Prompt is explicit: acknowledge this is the last email, respect their decision. Output: `... Winback Email 5: Final Goodbye (Plain Text)`.

### Artifacts produced

- One Step 0 JSON brief.
- Five HTML artifacts via `create_artifact`.

### Known quirks and gotchas

- Cadence spans 21 days in prompt text. Longest of the four sequences by calendar time. Again, no scheduler in the YAML.
- The offer in Step 3 is referenced by Step 4 as a reminder, but Step 4 does not actually receive Step 3 output. Step 4 only gets `{{steps.0.output}}`. The model has to reconstruct consistent offer wording from the Step 0 brief both times. Risk: offer text may drift between email 3 and email 4 on the same run.
- Step 5 explicitly says "this is the last email" in the prompt. Make sure the caller does not schedule downstream sequences that contradict the goodbye framing.
- Step 1 has an explicit "Make them feel valued, not guilted" rule. The only sequence where the emotional frame is called out so directly.
- Step 2 FOMO is the only email across the four sequences whose prompt says "Keep it aspirational, not guilt-tripping". Winback is easy to get wrong tonally, and the prompt tries to steer around that.

---

## 4. abandon-cart-email-sequence

### Purpose

Run a five-email drip after a cart abandonment to recover the lost order. Conversion recovery over roughly five days.

### Trigger

Not defined in the YAML. Invoked externally. `segment_id` defaults to `cart_abandoner`. `product_context` is described as "cart contents or product category".

### Inputs

Same three variables. Step 0 tools are the same.

### Step-by-step

1. **Step 0: Context Assembly**. Same JSON schema. Searches for "cart abandonment email strategy" and "recovery email sequence".
2. **Step 1: Email 1 Helpful Nudge** (1 hour after abandonment). Fastest first-touch of any of the four sequences. Components: Header, Body Text (friendly reminder), Feature Block (cart items preview), CTA Section (return to cart), Footer. Prompt says to show cart contents if possible, using `product_context`. Output: `... Abandon Cart Email 1: Helpful Nudge`.
3. **Step 2: Email 2 Social Proof** (Day 1). Components: Header, Body Text, Social Proof Block (product reviews), CTA Section (complete your order), Footer. Prompt references the specific products in the cart. Output: `... Abandon Cart Email 2: Social Proof`.
4. **Step 3: Email 3 Friction Removal** (Day 2). Components: Header, Body Text, Feature Block (FAQ/guarantees), CTA Section (complete with confidence), Footer. Output: `... Abandon Cart Email 3: Friction Removal`.
5. **Step 4: Email 4 Urgency + Incentive** (Day 3). Only sequence where urgency and an incentive are combined into the same email. Components: Header, Hero (offer headline), Body Text (incentive details), Stats Block (scarcity signals), CTA Section (complete order + save), Footer. Output: `... Abandon Cart Email 4: Urgency + Incentive`.
6. **Step 5: Email 5 Final Reminder Plain Text** (Day 5). Same plain-text structure. Offer to help if something went wrong, reply-to CTA, acknowledge cart expiration. Output: `... Abandon Cart Email 5: Final Reminder (Plain Text)`.

### Artifacts produced

- One Step 0 JSON brief.
- Five HTML artifacts via `create_artifact`.

### Known quirks and gotchas

- Cadence is compressed: 1 hour, Day 1, Day 2, Day 3, Day 5. Tightest of the four sequences. If the workflow engine does not delay between steps, all five will fire immediately on invocation.
- Step 1 and Step 2 both reference the actual cart contents (via `product_context`), but the YAML does not show how cart contents get into the prompt beyond the free-text `product_context` variable. If the caller passes a product ID or SKU list, the email agent has no tool to hydrate that into product names, images, or prices. `search_knowledge` can find brand assets but is not a product catalog.
- Step 4 combines urgency and incentive in one email. In the winback sequence these are two separate emails (Steps 3 and 4). If an operator is reusing abandon-cart as a template for something else, that merged step is easy to miss.
- Step 5 CTA is "reply to this email". Make sure the send-from address is a real monitored inbox, not a no-reply.
- Step 1 runs "1 hour after abandonment" per the prompt. No other sequence fires under a day. The mismatch between YAML prompt text and actual scheduling is most dangerous here: a caller who reads "1 hour" and assumes the workflow handles the delay will be wrong.

---

## What differs between the four

- **Timing span and pacing.** Abandon cart is tightest (1 hour to Day 5). Post-purchase is medium (Day 0 to Day 10). Welcome is similar (Immediate to Day 7). Winback is longest (Day 0 to Day 21). None of these schedules are in the YAML. They live only in prompt text and are the caller's responsibility.
- **Default segment_id.** Post-purchase `new_customer`, welcome `new_subscriber`, winback `lapsed_customer`, abandon-cart `cart_abandoner`. These segment IDs must exist in the brand config that `search_knowledge` hits or Step 0 will return an incomplete brief.
- **Selling intent ramp.** Post-purchase holds off selling until Email 4 (Reciprocity) and keeps it soft. Welcome names Email 4 as the first "selling is the primary goal" email. Winback layers offer (Email 3) then urgency (Email 4) as two separate steps. Abandon cart combines urgency and incentive into one step (Email 4) because the buying intent is already high.
- **Tone on the final plain-text email.** Post-purchase "Loss Aversion" hints at what they are missing. Welcome "Soft Nudge" is light touch. Winback "Final Goodbye" is explicitly terminal. Abandon cart "Final Reminder" is practical and offers help. All four drop `search_knowledge` from the tool list and share the same minimal HTML wrapper.
- **Component palette.** The same component names recur across sequences: Header, Hero, Body Text, Feature Block, Social Proof Block, Stats Block, CTA Section, Footer. Winback Email 2 is the only email that stacks a Feature Block and a Social Proof Block in the same email. Stats Block shows up in welcome Email 3 and 4, winback Email 3, and abandon-cart Email 4, never in post-purchase.
- **Where `product_context` actually gets used.** In all four YAMLs, `product_context` is consumed by Step 0 and baked into the brief. Only abandon-cart's content-step prompts (Step 1 in particular) explicitly mention using cart contents in the email body. The other three sequences assume the brief is enough.
