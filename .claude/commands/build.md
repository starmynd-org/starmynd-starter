# Build

Create a new entity using the appropriate meta builder.

## Usage

`/build [type]` where type is one of: agent, workflow, skill, template, command, capability

## Routing

| Type | Builder | File |
|------|---------|------|
| agent | Forge | `agents/meta/agent-builder.md` |
| workflow | Architect | `agents/meta/workflow-builder.md` |
| skill | Anvil | `agents/meta/skill-builder.md` |
| template | Blueprint | `agents/meta/template-builder.md` |
| command | Relay | `agents/meta/command-builder.md` |
| capability | Capability Packager | `agents/meta/capability-packager.md` |
| knowledge | Knowledge Builder | `agents/meta/knowledge-builder.md` |

## Steps

1. Identify the requested type from the user's input
2. Read the corresponding meta builder agent file
3. Follow that builder's process (discovery interview, validation, generation)
4. All builders except Relay validate output against StarMynd schemas
5. Save the new entity to the correct directory
6. Suggest running `/validate` to confirm conformance

If the user doesn't specify a type, ask: "What would you like to build? (agent, workflow, skill, template, command, capability)"
