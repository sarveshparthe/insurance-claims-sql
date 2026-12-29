-- =====================================================================
-- 04_analysis_queries.sql  |  Business questions answered in SQL (MySQL 8.0+)
-- Each query: the business question, the SQL, and what skill it shows.
-- Run them one by one and write your own 1-2 line insight under each.
-- =====================================================================
USE insurance_claims;

-- Q1. What does the business look like at a glance? (KPI summary)
-- Skills: scalar subqueries, SUM, COUNT
SELECT
    (SELECT COUNT(*) FROM customers)                                   AS customers,
    (SELECT COUNT(*) FROM policies)                                    AS policies,
    (SELECT SUM(annual_premium) FROM policies)                         AS total_premium,
    (SELECT COUNT(*) FROM claims)                                      AS total_claims,
    (SELECT SUM(approved_amount) FROM claims WHERE status = 'Settled') AS total_claims_paid;

-- Q2. Which policy types have the highest claim frequency?
-- Skills: LEFT JOIN, COUNT(DISTINCT), percentage calculation
SELECT p.policy_type,
       COUNT(DISTINCT p.policy_id)                                          AS policies,
       COUNT(c.claim_id)                                                    AS claims,
       ROUND(COUNT(c.claim_id) * 100.0 / COUNT(DISTINCT p.policy_id), 2)    AS claim_frequency_pct
FROM policies p
LEFT JOIN claims c ON c.policy_id = p.policy_id
GROUP BY p.policy_type
ORDER BY claim_frequency_pct DESC;

-- Q3. On settled claims, how much of the claimed amount do we actually pay? (settlement ratio)
-- Skills: JOIN, WHERE, aggregates, ratio
SELECT p.policy_type,
       SUM(c.claimed_amount)  AS claimed,
       SUM(c.approved_amount) AS approved,
       ROUND(SUM(c.approved_amount) * 100.0 / SUM(c.claimed_amount), 2) AS settlement_ratio_pct
FROM claims c
JOIN policies p ON p.policy_id = c.policy_id
WHERE c.status = 'Settled'
GROUP BY p.policy_type
ORDER BY settlement_ratio_pct;

-- Q4a. What share of DECIDED claims (settled + rejected) is rejected, by policy type?
-- Skills: conditional aggregation (CASE inside SUM/COUNT)
SELECT p.policy_type,
       SUM(CASE WHEN c.status = 'Rejected' THEN 1 ELSE 0 END)                       AS rejected,
       COUNT(CASE WHEN c.status IN ('Settled', 'Rejected') THEN 1 END)             AS decided,
       ROUND(SUM(CASE WHEN c.status = 'Rejected' THEN 1 ELSE 0 END) * 100.0
             / COUNT(CASE WHEN c.status IN ('Settled', 'Rejected') THEN 1 END), 2) AS rejection_rate_pct
FROM claims c
JOIN policies p ON p.policy_id = c.policy_id
GROUP BY p.policy_type
ORDER BY rejection_rate_pct DESC;

-- Q4b. Why are claims rejected? (share of each reason)
-- Skills: window function over an aggregate -> SUM(COUNT(*)) OVER ()
SELECT rejection_reason,
       COUNT(*) AS rejected_claims,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_rejections
FROM claims
WHERE status = 'Rejected'
GROUP BY rejection_reason
ORDER BY rejected_claims DESC;

-- Q5. Which distribution channel is the most profitable? (claims paid vs premium collected)
-- Skills: CTEs, avoiding join fan-out by aggregating separately first
WITH prem AS (
    SELECT channel, SUM(annual_premium) AS premium
    FROM policies
    GROUP BY channel
),
paid AS (
    SELECT p.channel, SUM(c.approved_amount) AS claims_paid
    FROM claims c
    JOIN policies p ON p.policy_id = c.policy_id
    WHERE c.status = 'Settled'
    GROUP BY p.channel
)
SELECT prem.channel, prem.premium, paid.claims_paid,
       ROUND(paid.claims_paid * 100.0 / prem.premium, 2) AS loss_ratio_pct
FROM prem
JOIN paid ON paid.channel = prem.channel
ORDER BY loss_ratio_pct DESC;

-- Q6. How are claim volumes trending month by month? (with month-on-month change)
-- Skills: DATE_FORMAT, CTE, LAG()
WITH monthly AS (
    SELECT DATE_FORMAT(claim_date, '%Y-%m') AS ym,
           COUNT(*)                          AS claims,
           SUM(claimed_amount)               AS claimed_amount
    FROM claims
    GROUP BY DATE_FORMAT(claim_date, '%Y-%m')
)
SELECT ym, claims, claimed_amount,
       LAG(claims) OVER (ORDER BY ym) AS prev_month_claims,
       ROUND((claims - LAG(claims) OVER (ORDER BY ym)) * 100.0
             / LAG(claims) OVER (ORDER BY ym), 2) AS mom_change_pct
FROM monthly
ORDER BY ym;

-- Q7. Top 3 cities by claimed amount within each policy type
-- Skills: multi-table JOIN, DENSE_RANK() with PARTITION BY, top-N-per-group pattern
WITH city_totals AS (
    SELECT p.policy_type, cu.city, SUM(c.claimed_amount) AS total_claimed
    FROM claims c
    JOIN policies  p  ON p.policy_id   = c.policy_id
    JOIN customers cu ON cu.customer_id = p.customer_id
    GROUP BY p.policy_type, cu.city
),
ranked AS (
    SELECT policy_type, city, total_claimed,
           DENSE_RANK() OVER (PARTITION BY policy_type ORDER BY total_claimed DESC) AS rnk
    FROM city_totals
)
SELECT policy_type, rnk, city, total_claimed
FROM ranked
WHERE rnk <= 3
ORDER BY policy_type, rnk;

-- Q8. How fast do we settle claims? Average turnaround time (TAT) and % settled within 30 days
-- Skills: DATEDIFF, conditional aggregation
SELECT claim_type,
       COUNT(*)                                                  AS settled_claims,
       ROUND(AVG(DATEDIFF(settlement_date, claim_date)), 1)      AS avg_tat_days,
       ROUND(SUM(CASE WHEN DATEDIFF(settlement_date, claim_date) <= 30 THEN 1 ELSE 0 END)
             * 100.0 / COUNT(*), 2)                              AS pct_within_30_days
FROM claims
WHERE status = 'Settled'
GROUP BY claim_type
ORDER BY avg_tat_days DESC;

-- Q9. Who are the repeat claimants? (customers with 2 or more claims)
-- Skills: CTE, 3-table JOIN, HAVING-style filtering
WITH customer_claims AS (
    SELECT cu.customer_id, cu.customer_name, cu.city,
           COUNT(*)              AS claim_count,
           SUM(c.claimed_amount) AS total_claimed
    FROM claims c
    JOIN policies  p  ON p.policy_id   = c.policy_id
    JOIN customers cu ON cu.customer_id = p.customer_id
    GROUP BY cu.customer_id, cu.customer_name, cu.city
)
SELECT *
FROM customer_claims
WHERE claim_count >= 2
ORDER BY claim_count DESC, total_claimed DESC
LIMIT 20;

-- Q10. Does claim behaviour change with age? (age bands)
-- Skills: CASE for bucketing, LEFT JOIN chain, GROUP BY on an expression
SELECT CASE WHEN cu.age < 30 THEN '1. 21-29'
            WHEN cu.age < 40 THEN '2. 30-39'
            WHEN cu.age < 50 THEN '3. 40-49'
            WHEN cu.age < 60 THEN '4. 50-59'
            ELSE '5. 60+' END                                           AS age_band,
       COUNT(DISTINCT p.policy_id)                                      AS policies,
       COUNT(c.claim_id)                                                AS claims,
       ROUND(COUNT(c.claim_id) * 100.0 / COUNT(DISTINCT p.policy_id), 2) AS claim_frequency_pct,
       ROUND(AVG(c.claimed_amount), 0)                                  AS avg_claim_amount
FROM customers cu
JOIN policies p       ON p.customer_id = cu.customer_id
LEFT JOIN claims c    ON c.policy_id   = p.policy_id
GROUP BY CASE WHEN cu.age < 30 THEN '1. 21-29'
              WHEN cu.age < 40 THEN '2. 30-39'
              WHEN cu.age < 50 THEN '3. 40-49'
              WHEN cu.age < 60 THEN '4. 50-59'
              ELSE '5. 60+' END
ORDER BY age_band;

-- Q11. How much have we paid out cumulatively, month by month?
-- Skills: running total with SUM() OVER (ORDER BY ...)
WITH monthly_paid AS (
    SELECT DATE_FORMAT(settlement_date, '%Y-%m') AS ym, SUM(approved_amount) AS paid
    FROM claims
    WHERE status = 'Settled'
    GROUP BY DATE_FORMAT(settlement_date, '%Y-%m')
)
SELECT ym, paid, SUM(paid) OVER (ORDER BY ym) AS cumulative_paid
FROM monthly_paid
ORDER BY ym;

-- Q12. How many policies never had a claim? (anti-join)
-- Skills: LEFT JOIN ... WHERE right_side IS NULL
SELECT p.policy_type,
       COUNT(*) AS policies_without_claims
FROM policies p
LEFT JOIN claims c ON c.policy_id = p.policy_id
WHERE c.claim_id IS NULL
GROUP BY p.policy_type
ORDER BY policies_without_claims DESC;

-- Q13. Which pending claims are ageing beyond 90 days? (as of 31-Dec-2025, the data cut-off)
-- Skills: DATEDIFF with a fixed reference date, filtering, sorting
SELECT claim_id, policy_id, claim_type, claimed_amount, claim_date,
       DATEDIFF('2025-12-31', claim_date) AS days_pending
FROM claims
WHERE status = 'Pending'
  AND DATEDIFF('2025-12-31', claim_date) > 90
ORDER BY days_pending DESC
LIMIT 20;
