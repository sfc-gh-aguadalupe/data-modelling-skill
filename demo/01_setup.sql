-- =============================================================
-- Demo: Data Modelling Skill — Source Schema Setup
-- Database : DEMO_DB
-- Schema   : SAAS_RAW
--
-- Intentional design "mess" to exercise the skill:
--   1. No declared foreign keys — all relationships inferred by
--      naming convention during the introspect phase
--   2. Inconsistent ID naming: uid vs event_id vs sub_id
--   3. plan_code appears in both USERS (current plan) and
--      SUBSCRIPTIONS (full history) — source-of-truth ambiguity
--   4. revenue_usd is sparse — NULL except for 'purchase' events
--   5. Mixed timestamp/date types: signup_ts vs start_date
--   6. session_id on EVENTS — degenerate dimension candidate
--   7. No date table in source — dim_date must be generated
-- =============================================================

CREATE DATABASE IF NOT EXISTS DEMO_DB;
CREATE SCHEMA  IF NOT EXISTS DEMO_DB.SAAS_RAW;

USE SCHEMA DEMO_DB.SAAS_RAW;

-- ------------------------------------------------------------
-- Reference: pricing plans
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE PLANS (
    plan_code       VARCHAR(50),
    plan_name       VARCHAR(100),
    monthly_price   NUMBER(8,2),
    tier            VARCHAR(50)         -- 'free','starter','pro','enterprise'
);

INSERT INTO PLANS VALUES
    ('FREE',       'Free',        0.00,  'free'),
    ('STARTER',    'Starter',     29.00, 'starter'),
    ('PRO',        'Pro',         79.00, 'pro'),
    ('PROPLUS',    'Pro Plus',    129.00,'pro'),
    ('ENTERPRISE', 'Enterprise',  499.00,'enterprise');

-- ------------------------------------------------------------
-- Reference: countries (used by USERS)
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE COUNTRIES (
    country_code    CHAR(2),
    country_name    VARCHAR(100),
    region          VARCHAR(50)         -- 'AMER','EMEA','APAC'
);

INSERT INTO COUNTRIES VALUES
    ('US', 'United States',  'AMER'),
    ('CA', 'Canada',         'AMER'),
    ('MX', 'Mexico',         'AMER'),
    ('BR', 'Brazil',         'AMER'),
    ('GB', 'United Kingdom', 'EMEA'),
    ('DE', 'Germany',        'EMEA'),
    ('FR', 'France',         'EMEA'),
    ('AU', 'Australia',      'APAC'),
    ('JP', 'Japan',          'APAC'),
    ('IN', 'India',          'APAC');

-- ------------------------------------------------------------
-- Users
-- Dimension candidate — SCD2 (users upgrade/downgrade plans,
-- go inactive). plan_code reflects CURRENT plan only.
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE USERS (
    uid             INT,
    email           VARCHAR(255),
    signup_ts       TIMESTAMP_NTZ,
    plan_code       VARCHAR(50),        -- current plan; naming-convention FK → PLANS
    country_code    CHAR(2),            -- naming-convention FK → COUNTRIES
    is_active       BOOLEAN,
    referral_source VARCHAR(100)
);

INSERT INTO USERS VALUES
    (1,  'alice@example.com',   '2023-01-15 09:00:00', 'PRO',        'US', TRUE,  'google'),
    (2,  'bob@example.com',     '2023-02-01 11:30:00', 'FREE',       'GB', TRUE,  'direct'),
    (3,  'carol@example.com',   '2023-02-14 08:15:00', 'STARTER',    'DE', TRUE,  'referral'),
    (4,  'dave@example.com',    '2023-03-05 14:00:00', 'ENTERPRISE', 'US', TRUE,  'sales'),
    (5,  'eve@example.com',     '2023-03-20 10:45:00', 'FREE',       'CA', FALSE, 'google'),
    (6,  'frank@example.com',   '2023-04-01 09:00:00', 'PRO',        'AU', TRUE,  'direct'),
    (7,  'grace@example.com',   '2023-04-10 16:30:00', 'PROPLUS',    'JP', TRUE,  'partner'),
    (8,  'henry@example.com',   '2023-05-01 08:00:00', 'FREE',       'FR', FALSE, 'google'),
    (9,  'iris@example.com',    '2023-05-15 12:00:00', 'STARTER',    'IN', TRUE,  'referral'),
    (10, 'jack@example.com',    '2023-06-01 10:00:00', 'PRO',        'BR', TRUE,  'direct'),
    (11, 'karen@example.com',   '2023-06-20 09:30:00', 'FREE',       'MX', TRUE,  'google'),
    (12, 'liam@example.com',    '2023-07-04 14:00:00', 'ENTERPRISE', 'US', TRUE,  'sales'),
    (13, 'mia@example.com',     '2023-07-15 11:00:00', 'STARTER',    'GB', TRUE,  'partner'),
    (14, 'noah@example.com',    '2023-08-01 08:45:00', 'PRO',        'DE', FALSE, 'direct'),
    (15, 'olivia@example.com',  '2023-08-20 13:00:00', 'FREE',       'AU', TRUE,  'google'),
    (16, 'peter@example.com',   '2023-09-01 09:00:00', 'PROPLUS',    'US', TRUE,  'referral'),
    (17, 'quinn@example.com',   '2023-09-15 10:30:00', 'STARTER',    'CA', TRUE,  'google'),
    (18, 'rachel@example.com',  '2023-10-01 08:00:00', 'PRO',        'JP', TRUE,  'direct'),
    (19, 'sam@example.com',     '2023-10-20 11:00:00', 'FREE',       'IN', FALSE, 'partner'),
    (20, 'tina@example.com',    '2023-11-01 09:15:00', 'ENTERPRISE', 'US', TRUE,  'sales');

-- ------------------------------------------------------------
-- Subscriptions
-- Fact or SCD history? Grain: one row per subscription period.
-- Ambiguity: plan_code also exists on USERS (current snapshot).
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE SUBSCRIPTIONS (
    sub_id          INT,
    uid             INT,                -- naming-convention FK → USERS
    plan_code       VARCHAR(50),        -- naming-convention FK → PLANS
    start_date      DATE,
    end_date        DATE,               -- NULL = still active
    status          VARCHAR(20)         -- 'active','cancelled','expired','trial'
);

INSERT INTO SUBSCRIPTIONS VALUES
    (1,  1,  'FREE',       '2023-01-15', '2023-02-15', 'expired'),
    (2,  1,  'STARTER',    '2023-02-15', '2023-05-15', 'expired'),
    (3,  1,  'PRO',        '2023-05-15', NULL,         'active'),
    (4,  2,  'FREE',       '2023-02-01', NULL,         'active'),
    (5,  3,  'FREE',       '2023-02-14', '2023-03-14', 'expired'),
    (6,  3,  'STARTER',    '2023-03-14', NULL,         'active'),
    (7,  4,  'PRO',        '2023-03-05', '2023-06-05', 'expired'),
    (8,  4,  'ENTERPRISE', '2023-06-05', NULL,         'active'),
    (9,  5,  'FREE',       '2023-03-20', '2023-06-20', 'cancelled'),
    (10, 6,  'STARTER',    '2023-04-01', '2023-07-01', 'expired'),
    (11, 6,  'PRO',        '2023-07-01', NULL,         'active'),
    (12, 7,  'PRO',        '2023-04-10', '2023-07-10', 'expired'),
    (13, 7,  'PROPLUS',    '2023-07-10', NULL,         'active'),
    (14, 8,  'FREE',       '2023-05-01', '2023-08-01', 'cancelled'),
    (15, 9,  'FREE',       '2023-05-15', '2023-06-15', 'expired'),
    (16, 9,  'STARTER',    '2023-06-15', NULL,         'active'),
    (17, 10, 'STARTER',    '2023-06-01', '2023-09-01', 'expired'),
    (18, 10, 'PRO',        '2023-09-01', NULL,         'active'),
    (19, 11, 'FREE',       '2023-06-20', NULL,         'active'),
    (20, 12, 'PRO',        '2023-07-04', '2023-10-04', 'expired'),
    (21, 12, 'ENTERPRISE', '2023-10-04', NULL,         'active'),
    (22, 13, 'FREE',       '2023-07-15', '2023-08-15', 'trial'),
    (23, 13, 'STARTER',    '2023-08-15', NULL,         'active'),
    (24, 14, 'PRO',        '2023-08-01', '2023-11-01', 'cancelled'),
    (25, 15, 'FREE',       '2023-08-20', NULL,         'active'),
    (26, 16, 'PRO',        '2023-09-01', '2023-12-01', 'expired'),
    (27, 16, 'PROPLUS',    '2023-12-01', NULL,         'active'),
    (28, 17, 'FREE',       '2023-09-15', '2023-10-15', 'trial'),
    (29, 17, 'STARTER',    '2023-10-15', NULL,         'active'),
    (30, 18, 'PRO',        '2023-10-01', NULL,         'active');

-- ------------------------------------------------------------
-- Events (main fact table candidate)
-- Wide, sparse, high cardinality.
-- revenue_usd is NULL except for event_type = 'purchase'.
-- plan_code is NULL except for 'purchase' and 'cancel' events.
-- session_id groups events into browsing sessions.
-- ------------------------------------------------------------
CREATE OR REPLACE TABLE EVENTS (
    event_id        INT,
    uid             INT,                -- naming-convention FK → USERS
    ts              TIMESTAMP_NTZ,
    event_type      VARCHAR(50),        -- 'page_view','click','signup','purchase','cancel'
    page            VARCHAR(255),
    session_id      VARCHAR(100),       -- degenerate dimension candidate
    revenue_usd     NUMBER(10,2),       -- NULL except event_type = 'purchase'
    plan_code       VARCHAR(50)         -- NULL except 'purchase' / 'cancel' events
);

INSERT INTO EVENTS VALUES
    (1,  1,  '2023-01-15 09:01:00', 'signup',    '/signup',       'sess-001', NULL,   NULL),
    (2,  1,  '2023-01-15 09:05:00', 'page_view', '/dashboard',    'sess-001', NULL,   NULL),
    (3,  1,  '2023-01-15 09:10:00', 'click',     '/pricing',      'sess-001', NULL,   NULL),
    (4,  1,  '2023-02-15 10:00:00', 'purchase',  '/checkout',     'sess-012', 29.00,  'STARTER'),
    (5,  2,  '2023-02-01 11:31:00', 'signup',    '/signup',       'sess-020', NULL,   NULL),
    (6,  2,  '2023-02-01 11:35:00', 'page_view', '/features',     'sess-020', NULL,   NULL),
    (7,  3,  '2023-02-14 08:16:00', 'signup',    '/signup',       'sess-030', NULL,   NULL),
    (8,  3,  '2023-03-14 09:00:00', 'purchase',  '/checkout',     'sess-031', 29.00,  'STARTER'),
    (9,  4,  '2023-03-05 14:01:00', 'signup',    '/signup',       'sess-040', NULL,   NULL),
    (10, 4,  '2023-03-05 14:10:00', 'page_view', '/enterprise',   'sess-040', NULL,   NULL),
    (11, 4,  '2023-06-05 11:00:00', 'purchase',  '/checkout',     'sess-041', 499.00, 'ENTERPRISE'),
    (12, 5,  '2023-03-20 10:46:00', 'signup',    '/signup',       'sess-050', NULL,   NULL),
    (13, 5,  '2023-06-20 14:00:00', 'cancel',    '/account',      'sess-055', NULL,   'FREE'),
    (14, 6,  '2023-04-01 09:01:00', 'signup',    '/signup',       'sess-060', NULL,   NULL),
    (15, 6,  '2023-04-01 09:15:00', 'click',     '/pricing',      'sess-060', NULL,   NULL),
    (16, 6,  '2023-07-01 10:00:00', 'purchase',  '/checkout',     'sess-061', 79.00,  'PRO'),
    (17, 7,  '2023-04-10 16:31:00', 'signup',    '/signup',       'sess-070', NULL,   NULL),
    (18, 7,  '2023-07-10 09:00:00', 'purchase',  '/checkout',     'sess-071', 129.00, 'PROPLUS'),
    (19, 8,  '2023-05-01 08:01:00', 'signup',    '/signup',       'sess-080', NULL,   NULL),
    (20, 8,  '2023-05-01 08:20:00', 'page_view', '/dashboard',    'sess-080', NULL,   NULL),
    (21, 8,  '2023-08-01 10:00:00', 'cancel',    '/account',      'sess-081', NULL,   'FREE'),
    (22, 9,  '2023-05-15 12:01:00', 'signup',    '/signup',       'sess-090', NULL,   NULL),
    (23, 9,  '2023-06-15 10:00:00', 'purchase',  '/checkout',     'sess-091', 29.00,  'STARTER'),
    (24, 10, '2023-06-01 10:01:00', 'signup',    '/signup',       'sess-100', NULL,   NULL),
    (25, 10, '2023-06-01 10:30:00', 'page_view', '/features',     'sess-100', NULL,   NULL),
    (26, 10, '2023-09-01 11:00:00', 'purchase',  '/checkout',     'sess-101', 79.00,  'PRO'),
    (27, 11, '2023-06-20 09:31:00', 'signup',    '/signup',       'sess-110', NULL,   NULL),
    (28, 11, '2023-06-20 09:45:00', 'click',     '/pricing',      'sess-110', NULL,   NULL),
    (29, 12, '2023-07-04 14:01:00', 'signup',    '/signup',       'sess-120', NULL,   NULL),
    (30, 12, '2023-10-04 12:00:00', 'purchase',  '/checkout',     'sess-121', 499.00, 'ENTERPRISE'),
    (31, 13, '2023-07-15 11:01:00', 'signup',    '/signup',       'sess-130', NULL,   NULL),
    (32, 13, '2023-07-15 11:20:00', 'page_view', '/pricing',      'sess-130', NULL,   NULL),
    (33, 13, '2023-08-15 09:00:00', 'purchase',  '/checkout',     'sess-131', 29.00,  'STARTER'),
    (34, 14, '2023-08-01 08:46:00', 'signup',    '/signup',       'sess-140', NULL,   NULL),
    (35, 14, '2023-11-01 10:00:00', 'cancel',    '/account',      'sess-141', NULL,   'PRO'),
    (36, 15, '2023-08-20 13:01:00', 'signup',    '/signup',       'sess-150', NULL,   NULL),
    (37, 15, '2023-08-20 13:30:00', 'page_view', '/dashboard',    'sess-150', NULL,   NULL),
    (38, 16, '2023-09-01 09:01:00', 'signup',    '/signup',       'sess-160', NULL,   NULL),
    (39, 16, '2023-09-01 09:20:00', 'click',     '/pricing',      'sess-160', NULL,   NULL),
    (40, 16, '2023-12-01 10:00:00', 'purchase',  '/checkout',     'sess-161', 129.00, 'PROPLUS'),
    (41, 17, '2023-09-15 10:31:00', 'signup',    '/signup',       'sess-170', NULL,   NULL),
    (42, 17, '2023-10-15 09:00:00', 'purchase',  '/checkout',     'sess-171', 29.00,  'STARTER'),
    (43, 18, '2023-10-01 08:01:00', 'signup',    '/signup',       'sess-180', NULL,   NULL),
    (44, 18, '2023-10-01 08:30:00', 'page_view', '/features',     'sess-180', NULL,   NULL),
    (45, 19, '2023-10-20 11:01:00', 'signup',    '/signup',       'sess-190', NULL,   NULL),
    (46, 20, '2023-11-01 09:16:00', 'signup',    '/signup',       'sess-200', NULL,   NULL),
    (47, 1,  '2023-03-01 10:00:00', 'page_view', '/blog',         'sess-002', NULL,   NULL),
    (48, 1,  '2023-04-01 14:00:00', 'click',     '/integrations', 'sess-003', NULL,   NULL),
    (49, 1,  '2023-05-15 09:00:00', 'purchase',  '/checkout',     'sess-004', 79.00,  'PRO'),
    (50, 2,  '2023-03-10 10:00:00', 'page_view', '/pricing',      'sess-021', NULL,   NULL),
    (51, 3,  '2023-04-01 11:00:00', 'page_view', '/dashboard',    'sess-032', NULL,   NULL),
    (52, 4,  '2023-04-15 09:00:00', 'page_view', '/api-docs',     'sess-042', NULL,   NULL),
    (53, 6,  '2023-05-10 10:00:00', 'page_view', '/changelog',    'sess-062', NULL,   NULL),
    (54, 7,  '2023-05-20 14:00:00', 'click',     '/pricing',      'sess-072', NULL,   NULL),
    (55, 9,  '2023-06-01 09:00:00', 'page_view', '/blog',         'sess-092', NULL,   NULL),
    (56, 10, '2023-07-01 11:00:00', 'click',     '/upgrade',      'sess-102', NULL,   NULL),
    (57, 12, '2023-08-15 10:00:00', 'page_view', '/enterprise',   'sess-122', NULL,   NULL),
    (58, 13, '2023-09-01 09:00:00', 'page_view', '/dashboard',    'sess-132', NULL,   NULL),
    (59, 16, '2023-10-01 11:00:00', 'click',     '/pricing',      'sess-162', NULL,   NULL),
    (60, 18, '2023-11-01 09:00:00', 'page_view', '/features',     'sess-181', NULL,   NULL);
