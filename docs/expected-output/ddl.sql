-- =============================================================
-- Generated DDL — DEMO_DB.DIMENSIONAL
-- Produced by the document phase of $data-modelling
--
-- Conventions:
--   - Surrogate keys: <table_short>_key INT NOT NULL PRIMARY KEY
--   - Natural keys retained with COMMENT 'Source: ...'
--   - SCD2 dimensions: effective_from, effective_to, is_current
--   - All tables: _loaded_at TIMESTAMP_NTZ audit column
--   - FK REFERENCES declared but unenforced in Snowflake
-- =============================================================

CREATE SCHEMA IF NOT EXISTS DEMO_DB.DIMENSIONAL;

-- ============================================================
-- Dimension: dim_date (generated — not in source)
-- SCD Type : 0 (fixed, dates never change)
-- ============================================================
CREATE OR REPLACE TABLE DEMO_DB.DIMENSIONAL.dim_date (
    date_key        INT               NOT NULL PRIMARY KEY,
    full_date       DATE              NOT NULL,
    year            INT,
    quarter         INT,
    month_num       INT,
    month_name      VARCHAR(20),
    week_of_year    INT,
    day_of_month    INT,
    day_name        VARCHAR(20),
    is_weekend      BOOLEAN           DEFAULT FALSE,
    _loaded_at      TIMESTAMP_NTZ     DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================
-- Dimension: dim_geography
-- Source   : SAAS_RAW.COUNTRIES
-- SCD Type : 0 (country definitions are fixed)
-- ============================================================
CREATE OR REPLACE TABLE DEMO_DB.DIMENSIONAL.dim_geography (
    geography_key   INT               NOT NULL PRIMARY KEY,
    country_code    CHAR(2)                    COMMENT 'Source: countries.country_code',
    country_name    VARCHAR(100),
    region          VARCHAR(50),               -- 'AMER', 'EMEA', 'APAC'
    _loaded_at      TIMESTAMP_NTZ     DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================
-- Dimension: dim_plan
-- Source   : SAAS_RAW.PLANS
-- SCD Type : 1 (overwrite — pricing changes are intentional)
-- ============================================================
CREATE OR REPLACE TABLE DEMO_DB.DIMENSIONAL.dim_plan (
    plan_key        INT               NOT NULL PRIMARY KEY,
    plan_code       VARCHAR(50)                COMMENT 'Source: plans.plan_code',
    plan_name       VARCHAR(100),
    monthly_price   NUMBER(8,2),
    tier            VARCHAR(50),
    _loaded_at      TIMESTAMP_NTZ     DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================
-- Dimension: dim_user
-- Source   : SAAS_RAW.USERS + SAAS_RAW.SUBSCRIPTIONS
-- SCD Type : 2 (track plan changes and active/inactive history)
-- Note     : geography_key FK denormalises country onto the user
--            row for convenience; FACT_EVENTS also carries it
--            directly for queries that bypass dim_user.
-- ============================================================
CREATE OR REPLACE TABLE DEMO_DB.DIMENSIONAL.dim_user (
    user_key        INT               NOT NULL PRIMARY KEY,
    uid             INT                        COMMENT 'Source: users.uid',
    email           VARCHAR(255),
    referral_source VARCHAR(100),
    geography_key   INT               NOT NULL REFERENCES DEMO_DB.DIMENSIONAL.dim_geography(geography_key),
    effective_from  DATE              NOT NULL,
    effective_to    DATE,                      -- NULL = current record
    is_current      BOOLEAN           DEFAULT TRUE,
    _loaded_at      TIMESTAMP_NTZ     DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================
-- Fact: fact_events
-- Source   : SAAS_RAW.EVENTS
-- Grain    : One row per user event
-- Measures : revenue_usd (sparse — NULL for non-purchase events)
-- Note     : session_id kept as degenerate dimension on the row
-- ============================================================
CREATE OR REPLACE TABLE DEMO_DB.DIMENSIONAL.fact_events (
    event_key       INT               NOT NULL PRIMARY KEY,
    date_key        INT               NOT NULL REFERENCES DEMO_DB.DIMENSIONAL.dim_date(date_key),
    user_key        INT               NOT NULL REFERENCES DEMO_DB.DIMENSIONAL.dim_user(user_key),
    plan_key        INT                        REFERENCES DEMO_DB.DIMENSIONAL.dim_plan(plan_key),
    geography_key   INT               NOT NULL REFERENCES DEMO_DB.DIMENSIONAL.dim_geography(geography_key),
    event_type      VARCHAR(50)                COMMENT 'page_view | click | signup | purchase | cancel',
    session_id      VARCHAR(100)               COMMENT 'Degenerate dimension — source session identifier',
    revenue_usd     NUMBER(10,2)               COMMENT 'Populated only when event_type = purchase',
    _source_event_id VARCHAR(100)              COMMENT 'Source: events.event_id',
    _loaded_at      TIMESTAMP_NTZ     DEFAULT CURRENT_TIMESTAMP()
);

-- ============================================================
-- Fact: fact_subscriptions
-- Source   : SAAS_RAW.SUBSCRIPTIONS
-- Grain    : One row per subscription period (user × plan × start_date)
-- Type     : Accumulating snapshot — end_date_key updated on close
-- ============================================================
CREATE OR REPLACE TABLE DEMO_DB.DIMENSIONAL.fact_subscriptions (
    subscription_key    INT           NOT NULL PRIMARY KEY,
    user_key            INT           NOT NULL REFERENCES DEMO_DB.DIMENSIONAL.dim_user(user_key),
    plan_key            INT           NOT NULL REFERENCES DEMO_DB.DIMENSIONAL.dim_plan(plan_key),
    start_date_key      INT           NOT NULL REFERENCES DEMO_DB.DIMENSIONAL.dim_date(date_key),
    end_date_key        INT                    REFERENCES DEMO_DB.DIMENSIONAL.dim_date(date_key),
    status              VARCHAR(20)            COMMENT 'active | cancelled | expired | trial',
    _source_sub_id      VARCHAR(100)           COMMENT 'Source: subscriptions.sub_id',
    _loaded_at          TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);
