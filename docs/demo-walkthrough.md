# Demo Walkthrough — Data Modelling Skill

Audience: Data architects  
Duration: ~30 minutes  
Scenario: "Our product team dumps raw SaaS app data into Snowflake. Help me turn it into something analysts can actually query."

---

## Prerequisites

- Cortex Code installed and running
- Active Snowflake connection (`cortex connections list` to verify)
- Skill installed (`cortex skill list` should show `data-modelling`)
- Run `demo/01_setup.sql` against your Snowflake account to create `DEMO_DB.SAAS_RAW`

---

## Step 1 — Verify the source data (2 min)

Before activating the skill, show the audience what you're starting with. Run these in
Cortex Code or Snowsight:

```sql
SHOW TABLES IN SCHEMA DEMO_DB.SAAS_RAW;
SELECT COUNT(*) FROM DEMO_DB.SAAS_RAW.EVENTS;
SELECT * FROM DEMO_DB.SAAS_RAW.EVENTS LIMIT 5;
```

**Talking points:**
- "This is what a Fivetran or Airbyte dump looks like — five tables, no foreign keys declared, inconsistent naming"
- Point out `revenue_usd` being NULL for most rows — "real data is messy like this"
- Point out `plan_code` appearing on both `USERS` and `SUBSCRIPTIONS` — "which is the source of truth?"

---

## Step 2 — Activate the skill (1 min)

```
$data-modelling
```

The skill will ask:
1. What is the source schema?  → **`DEMO_DB.SAAS_RAW`**
2. What would you like to do?  → **Option a — Full end-to-end**
3. Do you have Atlan via MCP?  → **No** (or Yes if you have it configured)

---

## Step 3 — Introspect phase (5–8 min)

The skill queries `INFORMATION_SCHEMA` automatically. Watch it:
- Pull column inventory and row counts
- Attempt FK detection via declared constraints (finds none — intentional)
- Fall back to naming convention inference and surface the matches

**What to highlight for the audience:**

| Skill output | Talking point |
|---|---|
| No declared FKs found | "Most operational DBs don't bother — the skill handles this" |
| `uid` inferred as FK to USERS | "Naming convention: `uid` on EVENTS → USERS.uid" |
| `plan_code` matched in 3 tables | "Ambiguity surfaced — the skill flags it for you to resolve" |
| Source Mermaid ERD appears | "In 30 seconds we have a diagram of a schema we'd never seen before" |

The skill will **stop and ask you to confirm the relationships** before proceeding.

**Suggested response:**
> "The relationships look correct. For `plan_code` — treat `SUBSCRIPTIONS.plan_code` as the
> source of truth for history, and `USERS.plan_code` as the current snapshot only."

---

## Step 4 — Design phase (8–10 min)

The skill asks for business context. Use these answers:

| Question | Suggested answer |
|---|---|
| Business process? | "SaaS product analytics — user behaviour and subscription revenue" |
| Primary consumers? | "Product team wants funnel metrics; Finance wants MRR by plan and region" |
| Grain of fact table? | "One row per event for EVENTS; one row per subscription period for SUBSCRIPTIONS" |
| Known dimensions? | "Date, user, plan, geography" |
| Naming conventions? | "dim_ / fact_ prefixes, surrogate keys as `<table>_key`, SCD2 for users" |

**What to highlight:**

| Skill output | Talking point |
|---|---|
| Proposes two fact tables | "It recognised SUBSCRIPTIONS is a different grain to EVENTS" |
| DIM_USER as SCD2 | "It picked up that users change plans — history matters for cohort analysis" |
| DIM_PLAN as SCD1 | "Plan attributes change rarely and overwriting is fine — SCD1 is the right call" |
| session_id as degenerate dim | "No attributes beyond the ID — putting it in its own table adds a join for no gain" |
| dim_date generated from scratch | "There's no date table in source — the skill generates the standard one" |

The skill will **stop and show the full star schema proposal** for your approval.

**Suggested response:**
> "Looks good. One change — add `geography_key` directly onto `FACT_EVENTS` as well as
> `DIM_USER`, so analysts can aggregate by region without joining through the user dimension."

Watch it incorporate the feedback and re-present the model. This is the key live moment —
show that the iteration loop is conversational, not a form.

---

## Step 5 — Document phase (5 min)

When asked for output preferences:

| Question | Answer |
|---|---|
| Output directory? | `./data-model/` (default) |
| Include source ERD? | Yes |
| Target schema for DDL? | `DEMO_DB.DIMENSIONAL` |
| Write to Atlan? | Yes / No |

The skill generates three files. Open them live:

```
./data-model/
  ├── README.md       ← full model documentation
  ├── ddl.sql         ← CREATE OR REPLACE TABLE statements
  └── erd-target.md   ← Mermaid star schema diagram
```

**Talking points:**
- Open `ddl.sql` — show surrogate keys, SCD2 columns, `_loaded_at` audit column, unenforced FK REFERENCES
- Open `README.md` — show the source mapping table and design decisions section
- "Everything the skill generated is in plain text files — version-controllable, reviewable in a PR, no proprietary tooling"

---

## Step 6 — Compare with expected output (2 min)

Cross-reference what the skill produced against `docs/expected-output/`:

```
docs/expected-output/
  ├── erd-source.md   ← what introspect should produce
  ├── erd-target.md   ← what the star schema should look like
  ├── ddl.sql         ← reference DDL with all conventions
  └── README.md       ← reference documentation
```

This is useful to show the audience that the skill produces consistent, reviewable output
across different sessions — not a different answer every time.

---

## Wrap-up talking points

- **Time saved:** A senior data architect typically takes 2–4 hours to do this manually for a 5-table schema. The skill does it in under 30 minutes including discussion.
- **Consistency:** Every model produced follows the same naming conventions, SCD patterns, and documentation structure.
- **Iteration speed:** Business requirements change. Re-running the design phase with updated context takes minutes, not a full redesign session.
- **MCP extensions:** With Atlan MCP, the generated documentation is written directly into the data catalog. With GitHub MCP, the DDL and ERDs are committed to a PR automatically.

---

## Teardown

Run `demo/02_teardown.sql` to drop `DEMO_DB` and reset for the next session.
