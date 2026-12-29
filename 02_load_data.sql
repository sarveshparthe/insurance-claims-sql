-- =====================================================================
-- 02_load_data.sql  |  Load the CSV files into the STAGING tables
-- Run from the project folder so the relative paths work.
--
-- Option A (command line):
--     mysql --local-infile=1 -u root -p < 02_load_data.sql
--   If you get "Loading local data is disabled", run once:
--     SET GLOBAL local_infile = 1;
--
-- Option B (MySQL Workbench, no commands needed):
--   Right-click each stg_ table > Table Data Import Wizard > pick the CSV in /data.
--   (customers_raw.csv -> stg_customers, policies.csv -> stg_policies,
--    claims_raw.csv -> stg_claims)
-- =====================================================================
USE insurance_claims;

TRUNCATE TABLE stg_customers;
TRUNCATE TABLE stg_policies;
TRUNCATE TABLE stg_claims;

LOAD DATA LOCAL INFILE 'data/customers_raw.csv'
INTO TABLE stg_customers
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'data/policies.csv'
INTO TABLE stg_policies
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'data/claims_raw.csv'
INTO TABLE stg_claims
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Quick check: expect 5060 / 7213 / 2094 rows (raw, includes duplicates)
SELECT 'stg_customers' AS tbl, COUNT(*) AS row_count FROM stg_customers
UNION ALL SELECT 'stg_policies', COUNT(*) FROM stg_policies
UNION ALL SELECT 'stg_claims',   COUNT(*) FROM stg_claims;
