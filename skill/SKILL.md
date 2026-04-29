---
name: data-modelling
description: "Design dimensional data models from Snowflake source tables. Generates Mermaid ERDs, infers table relationships (FK/naming patterns), proposes star schemas (facts, dimensions, grain), and produces DDL + markdown documentation. Optionally integrates with Atlan data catalog via MCP. Use when: designing a data model, creating ERD diagrams, dimensional modelling, star schema design, data warehouse design, identifying fact and dimension tables, documenting data models, source to dimensional mapping, model from raw tables."
---

# Data Modelling

## Intent Detection

| Intent | Triggers | Action |
|--------|----------|--------|
| **Full workflow** | "design a model", "help me model this", "end to end", "source to dimensional" | Run Steps 1→2→3 in sequence |
| **Introspect only** | "explore schema", "show relationships", "analyse source", "what's in this schema" | Load `introspect/SKILL.md` |
| **Design only** | "propose dimensions", "design fact table", "star schema", "I already know the schema" | Load `design/SKILL.md` |
| **Document only** | "generate ERD", "create docs", "write documentation", "generate DDL" | Load `document/SKILL.md` |

## Workflow

### Step 1: Clarify Intent & Source

**Ask** the user:

```
1. What is the source schema? (e.g. MY_DB.RAW_SCHEMA)
2. What would you like to do?
   a) Full end-to-end: introspect → design → document
   b) Explore the source schema and infer relationships only
   c) I have a schema in mind — help me design the dimensional model
   d) I have a design ready — just generate ERDs and documentation
3. (Optional) Do you have Atlan configured via MCP for catalog enrichment/write-back?
```

**⚠️ STOP**: Confirm source schema and intent before proceeding.

### Step 2: Route

- **Option a** → Load `introspect/SKILL.md`, then `design/SKILL.md`, then `document/SKILL.md`
- **Option b** → Load `introspect/SKILL.md`
- **Option c** → Load `design/SKILL.md`
- **Option d** → Load `document/SKILL.md`

## Stopping Points

- ✋ Step 1: Source schema and intent confirmed

## Output

Depending on route:
- Source schema Mermaid ERD
- Dimensional model proposal (fact + dimension tables)
- Target Mermaid ERD
- DDL statements (`ddl.sql`)
- Markdown documentation (`README.md`)
- (Optional) Atlan catalog updates
