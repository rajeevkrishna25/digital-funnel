# Digital Funnel & KPI Analysis

Analysis of 12,330 e-commerce sessions to find which visitors and traffic sources convert and where a digital team should focus. Full findings are in [READOUT.md](READOUT.md).

## Stack
Python, pandas, DuckDB (SQL), matplotlib, statsmodels

## Data
UCI Online Shoppers Purchasing Intention dataset (not committed). Place the CSV at `data/online_shoppers_intention.csv`.

## KPIs
| KPI | Formula |
|---|---|
| Conversion rate | converted sessions / total sessions |
| Product engagement | share of sessions with ProductRelated > 0 |
| Avg page value | mean PageValues |
| Avg bounce rate | mean BounceRates |
| Avg exit rate | mean ExitRates |
| Revenue-session share | segment's purchases / all purchases |

## Method
1. Data quality checks: row counts, nulls, duplicates (queries.sql Q1, Q2, Q9)
2. SQL analysis with CTEs and window functions (queries.sql Q3 to Q8)
3. Two-proportion z-test with confidence interval for new vs returning visitors (analysis.py)
4. Charts in the charts folder

## Caveats
- 125 exact duplicate rows (1%); conclusions are unchanged after removing them (new 24.93%, returning 14.09%).
- A true funnel was not possible: 370 purchases had zero page value, so I used a value-page split instead.
- BounceRates and ExitRates are page-level averages, not session flags.
- Observational data: findings are associations, not causes.
- Segments under 100 sessions are excluded from rankings; the "Other" visitor type (85 sessions) is too small for conclusions.

## How to run
    pip install duckdb pandas matplotlib statsmodels
    duckdb shopping.duckdb   # then: .read queries.sql
    python3 analysis.py

## AI usage
Claude was used to speed up boilerplate and chart code; I wrote and verified the queries and conclusions.
