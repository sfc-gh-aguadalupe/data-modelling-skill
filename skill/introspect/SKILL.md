---
name: data-modelling-introspect
description: "Introspect Snowflake source schema, extract column metadata, and infer table relationships using declared constraints and column naming conventions."
parent_skill: data-modelling
---

# Introspect: Schema Discovery & Relationship Inference

## When to Load

Loaded by `data-modelling/SKILL.md` Step 2, or directly when user wants to explore a source schema.

## Prerequisites

- Source schema identified: `DB.SCHEMA`
- Active Snowflake connection

## Workflow

### Step 1: Extract Column Inventory

Replace `<DB>` and `<SCHEMA>` with the user's values throughout. Execute:

```sql
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE,
    ORDINAL_POSITION
FROM <DB>.INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = '<SCHEMA>'
ORDER BY TABLE_NAME, ORDINAL_POSITION;
```

Get row counts to understand cardinality:

```sql
SELECT TABLE_NAME, ROW_COUNT
FROM <DB>.INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = '<SCHEMA>'
  AND TABLE_TYPE = 'BASE TABLE'
ORDER BY ROW_COUNT DESC;
```

### Step 2: Extract Declared Constraints

Snowflake allows FK/PK declarations even without enforcement. These are high-confidence relationships:

```sql
SELECT
    tc.TABLE_NAME,
    kcu.COLUMN_NAME,
    tc.CONSTRAINT_TYPE,
    ccu.TABLE_NAME  AS REF_TABLE,
    ccu.COLUMN_NAME AS REF_COLUMN
FROM <DB>.INFORMATION_SCHEMA.TABLE_CONSTRAINTS tc
JOIN <DB>.INFORMATION_SCHEMA.KEY_COLUMN_USAGE kcu
    ON tc.CONSTRAINT_NAME = kcu.CONSTRAINT_NAME
    AND tc.TABLE_SCHEMA   = kcu.TABLE_SCHEMA
LEFT JOIN <DB>.INFORMATION_SCHEMA.CONSTRAINT_COLUMN_USAGE ccu
    ON tc.CONSTRAINT_NAME = ccu.CONSTRAINT_NAME
    AND tc.TABLE_SCHEMA   = ccu.TABLE_SCHEMA
WHERE tc.TABLE_SCHEMA = '<SCHEMA>'
  AND tc.CONSTRAINT_TYPE IN ('PRIMARY KEY', 'FOREIGN KEY')
ORDER BY tc.TABLE_NAME, tc.CONSTRAINT_TYPE;
```

### Step 3: Infer Relationships by Naming Convention

For schemas with no declared FKs, infer by column name patterns (medium confidence):

```sql
SELECT
    c1.TABLE_NAME  AS source_table,
    c1.COLUMN_NAME AS source_column,
    c2.TABLE_NAME  AS target_table,
    c2.COLUMN_NAME AS target_column,
    'naming_convention' AS method
FROM <DB>.INFORMATION_SCHEMA.COLUMNS c1
JOIN <DB>.INFORMATION_SCHEMA.COLUMNS c2
    ON  c1.TABLE_SCHEMA = c2.TABLE_SCHEMA
    AND c1.TABLE_NAME  <> c2.TABLE_NAME
    AND (
        -- customer_id -> customers.customer_id or customers.id
        c1.COLUMN_NAME = LOWER(c2.TABLE_NAME) || '_id'
        OR c1.COLUMN_NAME = LOWER(RTRIM(c2.TABLE_NAME, 'S')) || '_id'
        OR (c1.COLUMN_NAME LIKE '%\_id'  ESCAPE '\' AND REPLACE(c1.COLUMN_NAME, '_id',  '') = LOWER(c2.TABLE_NAME))
        OR (c1.COLUMN_NAME LIKE '%\_key' ESCAPE '\' AND REPLACE(c1.COLUMN_NAME, '_key', '') = LOWER(c2.TABLE_NAME))
    )
WHERE c1.TABLE_SCHEMA = '<SCHEMA>'
ORDER BY c1.TABLE_NAME, c1.COLUMN_NAME;
```

**Merge results**: Combine declared constraints (high confidence) with naming inference (medium confidence). Flag conflicts or ambiguities for user review.

### Step 4: Atlan Enrichment (Optional)

Check whether Atlan MCP is available:

```bash
cortex mcp list
```

**If `atlan` appears in the output**, proceed with enrichment for each table discovered in Step 1:

```
Use Atlan MCP tool: search_assets
- Search by table name within the source schema
- Extract: description, business glossary terms, owners, certification status
- Note any existing lineage already mapped in Atlan
```

Surface Atlan context alongside schema findings to enrich the design phase.

**If `atlan` is NOT in the output**, skip this step silently and continue to Step 5. Do not prompt the user about Atlan unless they mentioned it in the router step.

### Step 5: Present Findings & Source ERD

Summarise to the user:
- Table inventory (name, row count, column count)
- Inferred relationships with confidence level (declared / naming convention)
- Any ambiguous or conflicting relationships to resolve

Generate a **source ERD** in Mermaid reflecting the discovered schema:

```
erDiagram
    ORDERS {
        int    order_id    PK
        int    customer_id FK
        date   order_date
        decimal total_amount
    }
    CUSTOMERS {
        int    customer_id PK
        string name
        string email
    }
    ORDERS }o--|| CUSTOMERS : "customer_id"
```

**⚠️ STOP**: Present findings. Ask the user to confirm, correct, or add relationships before proceeding.

## Stopping Points

- ✋ Step 5: Inferred relationships confirmed by user

## Output

- Column inventory per table
- Inferred relationships with confidence level
- Source Mermaid ERD
- (Optional) Atlan business context per table

## Next

If full workflow → **Load** `design/SKILL.md`
