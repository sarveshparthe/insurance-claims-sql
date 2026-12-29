# Study Material: SQL for the Insurance Claims Project

## Part 1: Learning path (do in this order, ~7 days, 2-3 hrs/day)
| Day | Topic | Practice target |
|---|---|---|
| 1 | SELECT, WHERE, ORDER BY, LIMIT, DISTINCT, AND/OR/IN/BETWEEN/LIKE, NULL handling (IS NULL, COALESCE, NULLIF) | 15 easy problems |
| 2 | Aggregates (COUNT, SUM, AVG, MIN, MAX), GROUP BY, HAVING; difference between WHERE and HAVING | 15 problems |
| 3 | Joins: INNER, LEFT, anti-join (LEFT JOIN ... IS NULL), self join; join fan-out and why it inflates sums | 15 problems |
| 4 | CASE WHEN, conditional aggregation, subqueries, CTEs, string and date functions | 15 problems |
| 5 | Window functions: ROW_NUMBER, RANK, DENSE_RANK, LAG/LEAD, running totals, PARTITION BY | 15 problems |
| 6 | Set up MySQL, run `01` to `03` scripts, understand every line of the cleaning script | project |
| 7 | Run all 13 queries, write insights, push to GitHub | project |

## Part 2: Free resources
- **SQLBolt**: short interactive lessons for basics.
- **Mode SQL Tutorial** (basic to advanced, including window functions).
- **W3Schools SQL** and the **MySQL 8.0 Reference Manual**: for function syntax look-ups.
- **LeetCode "SQL 50"** study plan, **HackerRank SQL**, **StrataScratch** (free tier): daily practice.
- Search YouTube for "MySQL window functions explained" and "SQL joins explained visually".

## Part 3: Concepts the project uses, explained
**Staging vs clean tables.** Raw data lands in a staging table where everything is text, so a bad value never breaks the load. You clean and convert on the way into typed tables. This is how real ETL works.

**Deduplication with ROW_NUMBER().**
```sql
ROW_NUMBER() OVER (PARTITION BY claim_id ORDER BY claim_id) AS rn   -- 1,2,3 within each claim_id
-- keep rn = 1 -> one row per claim
```

**Why aggregate before joining (Q5).** Joining policies to claims repeats each policy's premium once per claim, so `SUM(premium)` would be inflated. Aggregate each side first in CTEs, then join the results.

**WHERE vs HAVING.** WHERE filters rows before grouping; HAVING filters groups after aggregation.

**RANK vs DENSE_RANK vs ROW_NUMBER.** For values 100, 100, 90: ROW_NUMBER gives 1,2,3; RANK gives 1,1,3; DENSE_RANK gives 1,1,2.

**LEFT JOIN anti-join (Q12).** `LEFT JOIN ... WHERE right.id IS NULL` returns rows with no match, e.g. policies with no claims.

**NULL traps.** `NULL = NULL` is not true; use `IS NULL`. `COUNT(col)` skips NULLs but `COUNT(*)` does not. `AVG` ignores NULLs.

## Part 4: Insurance terms in plain words
- **Policy / premium / sum insured:** the contract / what the customer pays per year / the maximum the insurer will pay.
- **Claim:** a request to the insurer to pay for a loss. **Settled** = paid, **Rejected** = refused, **Pending** = not yet decided.
- **Claim frequency:** how often policies produce claims. **Loss ratio:** claims paid divided by premium.
- **TAT (turnaround time):** days taken to settle. Regulators and customers care about this.
- **Channels:** Agent, Online, Bancassurance (sold through banks), Broker.

## Part 5: Interview questions on this project
1. **Walk me through the project.** (Use the 2-minute pitch below.)
2. **How did you find duplicates and remove them?** GROUP BY + HAVING COUNT(*) > 1 to find them; ROW_NUMBER() OVER (PARTITION BY id) and keep rn = 1 to remove them.
3. **Why did you use staging tables?** To load raw data safely as text, keep an untouched copy, and clean in a repeatable script.
4. **Why is rejection rate calculated on settled + rejected only?** Pending claims have no decision yet, so including them would understate the rate.
5. **How would you find the top 3 cities per product?** DENSE_RANK() with PARTITION BY policy_type, then filter rank <= 3 in an outer query (Q7).
6. **What is the difference between a CTE and a subquery?** A CTE is a named, reusable, more readable temporary result; functionally similar for simple cases.
7. **Your loss ratio looks low or high; what would you check?** Join fan-out, whether premium is earned or written, pending claims reserves, the time window used.
8. **What would you do with 100 million rows?** Index join and filter columns, avoid functions on indexed columns in WHERE, pre-aggregate into summary tables, check the EXPLAIN plan.

## Part 6: Your 2-minute project pitch (fill in your own numbers)
"I built an SQL project on an insurance claims dataset with customers, policies and claims. The raw data had duplicates, inconsistent city and status values and blanks, so I loaded it into staging tables, profiled the issues and cleaned it with ROW_NUMBER, TRIM and NULLIF into typed tables with keys. Then I answered 13 business questions: claim frequency by product, settlement ratio, rejection rate and reasons, loss ratio by channel, monthly trends with month-on-month change using LAG, top cities per product with DENSE_RANK, and claim turnaround time. For example, I found that **[your finding with a number]**, which suggests **[your recommendation]**. I used CTEs and window functions throughout, and I'm now visualising the results in Power BI."

## Part 7: How to put it on GitHub
1. Create a repo named `insurance-claims-sql-analysis`.
2. Upload the whole folder; keep the README as the front page.
3. Add one or two result screenshots and your Key insights section.
4. Put the repo link on the resume and LinkedIn.
