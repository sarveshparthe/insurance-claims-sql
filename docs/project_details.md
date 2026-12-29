# Project Details: Insurance Claims Analysis

## 1. Business context
A general insurer's claims and underwriting teams want to understand claim behaviour:
which products claim most, how much is paid, why claims get rejected, how fast they are
settled, and which sales channels are profitable. As the analyst, you receive raw extracts
from three systems and must turn them into reliable answers using SQL.

## 2. Objectives
1. Build a clean, reliable analysis database from messy raw extracts.
2. Measure core insurance KPIs: claim frequency, settlement ratio, rejection rate, loss ratio, turnaround time (TAT).
3. Identify where the business should act (rejection drivers, slow claim types, risky segments).

## 3. Data (synthetic)
| Table | Grain (one row = ) | Key columns |
|---|---|---|
| customers | one customer | customer_id, age, gender, city, state, join_date |
| policies | one policy (a customer can hold 1-3) | policy_id, customer_id, policy_type, start/end date, sum_insured, annual_premium, channel |
| claims | one claim on a policy | claim_id, policy_id, claim_date, claim_type, claimed_amount, approved_amount, status, settlement_date, rejection_reason |

Relationships: `customers 1 --- * policies 1 --- * claims`
Period covered: policies and claims from Jan 2023 to Dec 2025 (data cut-off 31-Dec-2025).

### Data dictionary (key fields)
- **policy_type:** Motor, Health, Travel, Home
- **channel:** Agent, Online, Bancassurance, Broker
- **status:** Settled (paid), Rejected (not paid), Pending (open)
- **approved_amount:** what the insurer actually pays; NULL while pending, 0 if rejected

## 4. Metrics used (know these definitions for interviews)
- **Claim frequency** = number of claims / number of policies
- **Settlement ratio** = approved amount / claimed amount (on settled claims)
- **Rejection rate** = rejected claims / (settled + rejected claims). Pending are excluded because they have no decision yet.
- **Loss ratio** (simplified) = claims paid / premium collected. Real insurers use *earned* premium and include reserves; mention this if asked.
- **TAT** = settlement date minus claim date

## 5. Approach
1. **Schema design:** staging tables (all text) keep the raw data untouched; clean tables have proper types, primary keys and foreign keys.
2. **Profiling:** query the raw data to find problems before fixing anything.
3. **Cleaning:** dedupe with `ROW_NUMBER()`, standardise text with `TRIM/UPPER/LOWER/SUBSTR`, convert blanks with `NULLIF`, cast types.
4. **Validation:** row counts, orphan check, business-rule check (settled claims must have an amount and date).
5. **Analysis:** 13 queries, each tied to a business question and a SQL skill (see comments in `04_analysis_queries.sql`).
6. **Insights:** 3-5 findings, each with a number and a recommended action.

## 6. SQL skills demonstrated
| Skill | Where |
|---|---|
| Joins (INNER, LEFT, multi-table), anti-join | Q2, Q3, Q7, Q9, Q10, Q12 |
| Aggregations, GROUP BY, HAVING-style filters | Q1-Q5, Q9 |
| Conditional aggregation (CASE inside SUM/COUNT) | Q4a, Q8 |
| CTEs | Q5, Q6, Q7, Q9, Q11 |
| Window functions: LAG, DENSE_RANK, running SUM, SUM() OVER () | Q4b, Q6, Q7, Q11 |
| Date functions: DATE_FORMAT, DATEDIFF | Q6, Q8, Q11, Q13 |
| Data cleaning: ROW_NUMBER dedupe, NULLIF, COALESCE, TRIM, casting | 03_cleaning.sql |

## 7. Deliverables checklist (what makes it a good portfolio project)
- [ ] GitHub repo with the structure in the README
- [ ] Your own insight written under every query (or at least the 6 you like most)
- [ ] 3-5 "Key insights" in the README with numbers and recommended actions
- [ ] One screenshot of a result (e.g. Q6 trend) in the README
- [ ] A 2-minute explanation you can say out loud (see study_material.md)

## 8. Ideas to extend it (optional, impressive)
- Export Q2, Q4, Q6 results to CSV and visualise them in Power BI (this feeds straight into his next project).
- Add a `calendar` table and redo Q6 with it.
- Create a VIEW `v_claims_enriched` joining all three tables and rewrite 3 queries on top of it.
- Add a stored procedure that returns the KPI summary for a given policy type.
