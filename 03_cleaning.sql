-- =====================================================================
-- 03_cleaning.sql  |  Profile the raw data, then clean it into typed tables
-- Problems deliberately present in the raw data:
--   1. Duplicate customer rows and duplicate claim rows
--   2. City names in mixed case / with extra spaces (MUMBAI, " pune ")
--   3. Claim status in mixed case / trailing spaces (settled, SETTLED )
--   4. Blank gender values
--   5. Blank approved_amount / settlement_date for pending claims (must become NULL)
-- =====================================================================
USE insurance_claims;

-- ---------- STEP 1: PROFILE (look before you clean) ----------
-- 1a. Duplicate customers
SELECT customer_id, COUNT(*) AS copies
FROM stg_customers GROUP BY customer_id HAVING COUNT(*) > 1 LIMIT 10;

-- 1b. Messy city spellings (same city appearing as several values)
SELECT city, COUNT(*) AS n FROM stg_customers GROUP BY city ORDER BY LOWER(TRIM(city)), city;

-- 1c. Messy status values
SELECT CONCAT('[', status, ']') AS raw_status, COUNT(*) AS n FROM stg_claims GROUP BY status;

-- 1d. Blank gender
SELECT COUNT(*) AS blank_gender FROM stg_customers WHERE TRIM(gender) = '';

-- 1e. Duplicate claims
SELECT claim_id, COUNT(*) AS copies
FROM stg_claims GROUP BY claim_id HAVING COUNT(*) > 1 LIMIT 10;

-- ---------- STEP 2: CLEAN + LOAD ----------
DELETE FROM claims;
DELETE FROM policies;
DELETE FROM customers;

-- Customers: dedupe with ROW_NUMBER(), standardise city, fill blank gender, cast types
INSERT INTO customers (customer_id, customer_name, gender, age, city, state, join_date)
SELECT customer_id,
       TRIM(customer_name),
       COALESCE(NULLIF(TRIM(gender), ''), 'Unknown'),
       CAST(age AS SIGNED),
       CONCAT(UPPER(SUBSTR(TRIM(city), 1, 1)), LOWER(SUBSTR(TRIM(city), 2))),
       TRIM(state),
       join_date
FROM (
    SELECT s.*, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY customer_id) AS rn
    FROM stg_customers s
) t
WHERE rn = 1;

-- Policies: already unique, just cast to proper types
INSERT INTO policies (policy_id, customer_id, policy_type, start_date, end_date, sum_insured, annual_premium, channel)
SELECT policy_id, customer_id, TRIM(policy_type), start_date, end_date,
       CAST(sum_insured AS DECIMAL(14,2)), CAST(annual_premium AS DECIMAL(12,2)), TRIM(channel)
FROM stg_policies;

-- Claims: dedupe, standardise status, turn blanks into real NULLs, cast types
INSERT INTO claims (claim_id, policy_id, claim_date, claim_type, claimed_amount, approved_amount,
                    status, settlement_date, rejection_reason)
SELECT claim_id, policy_id, claim_date, TRIM(claim_type),
       CAST(claimed_amount AS DECIMAL(14,2)),
       CASE WHEN NULLIF(TRIM(approved_amount), '') IS NULL THEN NULL
            ELSE CAST(approved_amount AS DECIMAL(14,2)) END,
       CONCAT(UPPER(SUBSTR(TRIM(status), 1, 1)), LOWER(SUBSTR(TRIM(status), 2))),
       NULLIF(TRIM(settlement_date), ''),
       NULLIF(TRIM(rejection_reason), '')
FROM (
    SELECT s.*, ROW_NUMBER() OVER (PARTITION BY claim_id ORDER BY claim_id) AS rn
    FROM stg_claims s
) t
WHERE rn = 1;

-- ---------- STEP 3: VALIDATE ----------
-- Expect: customers 5000, policies 7213, claims 2004, no orphans, 3 statuses, 12 cities
SELECT 'customers' AS tbl, COUNT(*) AS n FROM customers
UNION ALL SELECT 'policies', COUNT(*) FROM policies
UNION ALL SELECT 'claims',   COUNT(*) FROM claims;

SELECT status, COUNT(*) AS n FROM claims GROUP BY status;
SELECT city, COUNT(*) AS n FROM customers GROUP BY city ORDER BY n DESC;

-- Orphan check: claims whose policy does not exist (expect 0 rows)
SELECT c.claim_id FROM claims c LEFT JOIN policies p ON p.policy_id = c.policy_id WHERE p.policy_id IS NULL;

-- Logic check: Settled claims must have an approved amount and date (expect 0)
SELECT COUNT(*) AS bad_settled FROM claims
WHERE status = 'Settled' AND (approved_amount IS NULL OR settlement_date IS NULL);
