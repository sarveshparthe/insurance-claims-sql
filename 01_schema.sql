-- =====================================================================
-- 01_schema.sql  |  Insurance Claims Analysis (MySQL 8.0+)
-- Creates the database, 3 staging tables (raw, all text) and 3 clean tables.
-- =====================================================================
CREATE DATABASE IF NOT EXISTS insurance_claims;
USE insurance_claims;

DROP TABLE IF EXISTS claims;
DROP TABLE IF EXISTS policies;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS stg_claims;
DROP TABLE IF EXISTS stg_policies;
DROP TABLE IF EXISTS stg_customers;

-- ---------- STAGING (raw data lands here exactly as in the CSV) ----------
CREATE TABLE stg_customers (
    customer_id   VARCHAR(20),
    customer_name VARCHAR(100),
    gender        VARCHAR(20),
    age           VARCHAR(10),
    city          VARCHAR(50),
    state         VARCHAR(50),
    join_date     VARCHAR(20)
);

CREATE TABLE stg_policies (
    policy_id      VARCHAR(20),
    customer_id    VARCHAR(20),
    policy_type    VARCHAR(30),
    start_date     VARCHAR(20),
    end_date       VARCHAR(20),
    sum_insured    VARCHAR(20),
    annual_premium VARCHAR(20),
    channel        VARCHAR(30)
);

CREATE TABLE stg_claims (
    claim_id         VARCHAR(20),
    policy_id        VARCHAR(20),
    claim_date       VARCHAR(20),
    claim_type       VARCHAR(50),
    claimed_amount   VARCHAR(20),
    approved_amount  VARCHAR(20),
    status           VARCHAR(20),
    settlement_date  VARCHAR(20),
    rejection_reason VARCHAR(50)
);

-- ---------- CLEAN TABLES (typed, with keys) ----------
CREATE TABLE customers (
    customer_id   VARCHAR(20) PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    gender        VARCHAR(10)  NOT NULL,
    age           INT          NOT NULL,
    city          VARCHAR(50)  NOT NULL,
    state         VARCHAR(50)  NOT NULL,
    join_date     DATE         NOT NULL
);

CREATE TABLE policies (
    policy_id      VARCHAR(20) PRIMARY KEY,
    customer_id    VARCHAR(20) NOT NULL,
    policy_type    VARCHAR(30) NOT NULL,
    start_date     DATE        NOT NULL,
    end_date       DATE        NOT NULL,
    sum_insured    DECIMAL(14,2) NOT NULL,
    annual_premium DECIMAL(12,2) NOT NULL,
    channel        VARCHAR(30) NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE claims (
    claim_id         VARCHAR(20) PRIMARY KEY,
    policy_id        VARCHAR(20) NOT NULL,
    claim_date       DATE        NOT NULL,
    claim_type       VARCHAR(50) NOT NULL,
    claimed_amount   DECIMAL(14,2) NOT NULL,
    approved_amount  DECIMAL(14,2),          -- NULL while claim is Pending
    status           VARCHAR(20) NOT NULL,   -- Settled / Rejected / Pending
    settlement_date  DATE,                   -- NULL while claim is Pending
    rejection_reason VARCHAR(50),            -- only for Rejected
    FOREIGN KEY (policy_id) REFERENCES policies(policy_id)
);

CREATE INDEX idx_policies_customer ON policies(customer_id);
CREATE INDEX idx_claims_policy     ON claims(policy_id);
CREATE INDEX idx_claims_date       ON claims(claim_date);
