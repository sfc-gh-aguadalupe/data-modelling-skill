---
name: data-modelling-design
description: "Propose a dimensional data model (star schema) from source tables. Identifies fact and dimension tables, defines grain, maps source columns, and captures business logic."
parent_skill: data-modelling
---

# Design: Dimensional Model Proposal

## When to Load

Loaded by `data-modelling/SKILL.md` after introspection, or directly when user has a source schema and wants to design a dimensional model.

## Prerequisites

- Source schema understood (from introspect phase or user description)
- Business context from user (gathered in Step 1 below)

## Workflow

### Step 1: Gather Business Context

**Ask** the user:

```
To design the right dimensional model I need to understand the business:

1. What business process does this model support?
   (e.g. "sales transactions", "web events", "inventory movements")

2. Who are the primary consumers and what questions should it answer?
   (e.g. "sales team want revenue by region, product, and month")

3. What is the grain of the fact table — the most atomic event being recorded?
   (e.g. "one row per order line item", "one row per daily store snapshot")
   If unsure, I can suggest one based on the source tables.

4. Are there any known dimensions or hierarchies?
   (e.g. date, customer, product, geography, employee)

5. Any naming conventions or modelling standards to follow?
   (e.g. dim_ / fact_ prefixes, surrogate key naming, SCD type preferences)
```

**⚠️ STOP**: Confirm business context before proposing model.

### Step 2: Classify Source Tables

Using source schema knowledge, classify each table:

**Fact table indicators:**
- High row count, transactional in nature
- Contains numeric measures (amounts, quantities, durations, counts)
- Has multiple FK columns pointing to descriptive tables
- Represents an event or measurement at a specific grain

**Dimension table indicators:**
- Lower cardinality, primarily descriptive attributes
- Contains names, labels, categories, hierarchies, dates
- Often referenced by multiple fact tables
- Examples: customer, product, date, geography, employee, status

**Degenerate dimensions:** Identifiers that live on the fact row with no separate dimension table (e.g. `order_number`, `invoice_id`, `ticket_ref`).

**Junk dimensions:** Groupings of low-cardinality flags/indicators that don't belong to a natural dimension.

### Step 3: Define the Dimensional Model

Propose the model in this format:

```
Proposed Star Schema: <Business Process Name>

FACT TABLE: fact_<business_process>
  Grain:    <one row per ...>
  Measures: <column list with types>
  FK keys:  <key → dimension>

DIMENSION TABLES:
  dim_date        date_key, full_date, year, quarter, month, week, day_of_week
  dim_<name>      <surrogate key>, <natural key>, <attributes>
  ...

CONFORMED DIMENSIONS (reusable across subject areas):
  <list any that apply — e.g. dim_date, dim_customer if shared>

SOURCE → TARGET MAPPING:
  <source_table.column> → <fact/dim_table.column>  [transformation note if any]
```

**⚠️ STOP**: Present proposal. Ask user to confirm, adjust grain, add/remove dimensions, rename columns, or change SCD type.

### Step 4: Iterate

Apply user feedback. Common adjustments:
- Splitting a wide source table into a fact + multiple dims
- Promoting a degenerate dimension to a full dimension table
- Deciding SCD type: Type 1 (overwrite), Type 2 (full history), Type 0 (fixed)
- Adding a date dimension if missing from source (generate standard dim_date)
- Identifying conformed dimensions shared with other subject areas

Repeat **⚠️ STOP** after each iteration until the user explicitly approves the model.

## Stopping Points

- ✋ Step 1: Business context confirmed
- ✋ Step 3: Model proposal approved (may iterate multiple times)

## Output

Approved dimensional model including:
- Fact table(s): grain, measures, FK keys
- Dimension tables: attributes, SCD type
- Source → target column mapping with transformation notes
- List of conformed dimensions

## Next

If full workflow → **Load** `document/SKILL.md`
