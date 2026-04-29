---
name: data-modelling-document
description: "Generate Mermaid ERDs, DDL statements, and markdown documentation for a dimensional data model. Optionally writes documentation back to Atlan via MCP."
parent_skill: data-modelling
---

# Document: ERD, DDL & Documentation

## When to Load

Loaded by `data-modelling/SKILL.md` after design approval, or directly when user has an approved model and wants to generate artefacts.

## Prerequisites

- Approved dimensional model (fact + dim tables with column mapping)
- Source schema known (for source ERD, if requested)
- Output directory agreed (default: `./data-model/`)

## Workflow

### Step 1: Confirm Output Preferences

**Ask** (if not already known):

```
1. Output directory for generated files? (default: ./data-model/)
2. Include source ERD alongside target ERD? (yes/no)
3. Target Snowflake database and schema for DDL?
   (e.g. ANALYTICS.DIMENSIONAL)
4. Write descriptions back to Atlan via MCP? (yes/no)
```

### Step 2: Generate Mermaid ERDs

**Source ERD** (if requested) — use findings from introspect phase.

**Target ERD** — reflect the approved dimensional model. Example pattern:

```
erDiagram
    FACT_SALES {
        int     sales_key    PK
        int     date_key     FK
        int     customer_key FK
        int     product_key  FK
        decimal revenue
        int     quantity
    }
    DIM_DATE {
        int    date_key  PK
        date   full_date
        int    year
        int    quarter
        string month_name
    }
    DIM_CUSTOMER {
        int    customer_key  PK
        int    customer_id
        string customer_name
        string region
    }
    DIM_PRODUCT {
        int    product_key PK
        int    product_id
        string product_name
        string category
    }
    FACT_SALES }o--|| DIM_DATE     : "date_key"
    FACT_SALES }o--|| DIM_CUSTOMER : "customer_key"
    FACT_SALES }o--|| DIM_PRODUCT  : "product_key"
```

Adapt to the actual approved model. Write to `<output_dir>/erd-target.md`.

### Step 3: Generate DDL

For each table, generate `CREATE OR REPLACE TABLE` statements. Standard conventions:

- Surrogate keys: `<table_short>_key INT NOT NULL PRIMARY KEY`
- Natural/source key retained as a separate column with `COMMENT 'Source: ...'`
- SCD2 dimensions include `effective_from DATE`, `effective_to DATE`, `is_current BOOLEAN`
- All tables include `_loaded_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()` audit column
- Declare FK references (unenforced in Snowflake, but documents intent)

Example pattern:

```sql
-- ============================================================
-- Dimension: dim_customer
-- ============================================================
CREATE OR REPLACE TABLE <DB>.<SCHEMA>.dim_customer (
    customer_key    INT           NOT NULL PRIMARY KEY,
    customer_id     INT                    COMMENT 'Source: customers.customer_id',
    customer_name   VARCHAR(255),
    email           VARCHAR(255),
    region          VARCHAR(100),
    effective_from  DATE,
    effective_to    DATE,
    is_current      BOOLEAN       DEFAULT TRUE,
    _loaded_at      TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================
-- Fact: fact_sales
-- ============================================================
CREATE OR REPLACE TABLE <DB>.<SCHEMA>.fact_sales (
    sales_key       INT           NOT NULL PRIMARY KEY,
    date_key        INT           NOT NULL REFERENCES <DB>.<SCHEMA>.dim_date(date_key),
    customer_key    INT           NOT NULL REFERENCES <DB>.<SCHEMA>.dim_customer(customer_key),
    product_key     INT           NOT NULL REFERENCES <DB>.<SCHEMA>.dim_product(product_key),
    revenue         NUMBER(18,2),
    quantity        INT,
    _source_id      VARCHAR(100)           COMMENT 'Grain: source order line ID',
    _loaded_at      TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);
```

Write all DDL to `<output_dir>/ddl.sql`.

### Step 4: Write Markdown Documentation

Generate `<output_dir>/README.md` using this structure:

```markdown
# Data Model: <Business Process>

## Overview

<Business process description and purpose>

**Grain:** <one row per ...>
**Primary consumers:** <teams / use cases>
**Target schema:** <DB.SCHEMA>

## ERD

[embed Mermaid target ERD here]

## Tables

### fact_<name>

| Column | Type | Description |
|--------|------|-------------|
| ...    | ...  | ...         |

**Measures:** <list>
**Grain:** <description>

### dim_<name>

| Column | Type | Description |
|--------|------|-------------|
| ...    | ...  | ...         |

**SCD Type:** <1 / 2 / 0>

## Source Mapping

| Source Table | Source Column | Target Table | Target Column | Notes |
|-------------|--------------|-------------|--------------|-------|
| ...         | ...          | ...         | ...          | ...   |

## Design Decisions

<Key choices made: grain rationale, SCD type selections, degenerate dims, conformed dims, etc.>
```

### Step 5: Atlan Write-Back (Optional)

If Atlan MCP is configured and user approved in Step 1:

**For each generated table:**
1. Use Atlan MCP `update_assets_tool` to set:
   - Asset description (from README overview)
   - Column descriptions (from DDL COMMENTs and markdown table)
   - Certification status: `VERIFIED` (or `DRAFT` if model is provisional)
   - Owner / steward if provided by user

**For new business terms defined during design:**
2. Use `create_glossary_terms` for any net-new terms (e.g. "Revenue", "Active Customer")
3. Link glossary terms to relevant columns via `update_assets_tool`

**⚠️ STOP**: Show a summary of all Atlan changes before writing. Wait for explicit approval.

## Stopping Points

- ✋ Step 1: Output preferences confirmed
- ✋ Step 5: Atlan update summary approved (if applicable)

## Output

Files written to `<output_dir>/`:
- `README.md` — full model documentation with embedded ERDs
- `ddl.sql` — `CREATE OR REPLACE TABLE` statements for all fact + dim tables
- `erd-target.md` — standalone Mermaid ERD file
- (Optional) Atlan catalog updated with descriptions, glossary links, certification
