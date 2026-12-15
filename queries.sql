.mode markdown
-- Digital Funnel & KPI Analysis | Dataset: UCI Online Shoppers Purchasing Intention
-- Run: duckdb shopping.duckdb, then .read queries.sql

CREATE OR REPLACE TABLE sessions AS
SELECT * FROM read_csv_auto('data/online_shoppers_intention.csv');

-- Q1: Row count, conversions, duplicates
SELECT COUNT(*) AS total_rows,
       COUNT(*) FILTER (WHERE Revenue) AS converted,
       (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM sessions)) AS distinct_rows
FROM sessions;

-- Q2: Nulls per key column
SELECT COUNT(*) FILTER (WHERE VisitorType IS NULL) AS null_visitor,
       COUNT(*) FILTER (WHERE Month IS NULL) AS null_month,
       COUNT(*) FILTER (WHERE TrafficType IS NULL) AS null_traffic
FROM sessions;

-- Q3: Conversion by whether the session reached a value page (PageValues > 0)
SELECT PageValues > 0 AS reached_value_page,
       COUNT(*) AS sessions,
       COUNT(*) FILTER (WHERE Revenue) AS purchases,
       ROUND(100.0 * AVG(Revenue::INT), 2) AS conv_pct,
       ROUND(100.0 * COUNT(*) FILTER (WHERE Revenue)
             / (SELECT COUNT(*) FILTER (WHERE Revenue) FROM sessions), 2) AS share_of_all_purchases
FROM sessions GROUP BY 1;

-- Q4: KPIs by visitor type
SELECT VisitorType, COUNT(*) AS sessions,
       ROUND(100.0 * AVG(Revenue::INT), 2) AS conv_pct,
       ROUND(AVG(PageValues), 2) AS avg_page_value,
       ROUND(AVG(BounceRates), 4) AS avg_bounce
FROM sessions GROUP BY 1 ORDER BY sessions DESC;

-- Q5: Conversion by month, in calendar order
SELECT Month, COUNT(*) AS sessions,
       ROUND(100.0 * AVG(Revenue::INT), 2) AS conv_pct
FROM sessions
GROUP BY 1
ORDER BY CASE Month WHEN 'Feb' THEN 2 WHEN 'Mar' THEN 3 WHEN 'May' THEN 5
  WHEN 'June' THEN 6 WHEN 'Jul' THEN 7 WHEN 'Aug' THEN 8 WHEN 'Sep' THEN 9
  WHEN 'Oct' THEN 10 WHEN 'Nov' THEN 11 WHEN 'Dec' THEN 12 END;

-- Q6: Traffic source ranking (min 100 sessions) with window functions
WITH t AS (
  SELECT TrafficType, COUNT(*) AS sessions,
         COUNT(*) FILTER (WHERE Revenue) AS converted
  FROM sessions GROUP BY 1 HAVING COUNT(*) >= 100)
SELECT TrafficType, sessions,
       ROUND(100.0 * converted / sessions, 2) AS conv_pct,
       ROUND(100.0 * converted / SUM(converted) OVER (), 2) AS share_of_conversions_among_listed,
       RANK() OVER (ORDER BY 1.0 * converted / sessions DESC) AS conv_rank
FROM t ORDER BY conv_rank;

-- Q7: Engagement quartiles by product-page time
WITH q AS (
  SELECT *, NTILE(4) OVER (ORDER BY ProductRelated_Duration) AS engagement_quartile
  FROM sessions)
SELECT engagement_quartile, COUNT(*) AS sessions,
       ROUND(100.0 * AVG(Revenue::INT), 2) AS conv_pct
FROM q GROUP BY 1 ORDER BY 1;

-- Q8: Confounding check: does the new vs returning gap hold within traffic types?
SELECT TrafficType, VisitorType, COUNT(*) AS sessions,
       ROUND(100.0 * AVG(Revenue::INT), 2) AS conv_pct
FROM sessions WHERE TrafficType IN (1,2,3,4)
GROUP BY 1,2 HAVING COUNT(*) >= 50 ORDER BY 1,2;

-- Q9: Sensitivity check on duplicate rows
CREATE OR REPLACE TABLE sessions_dedup AS SELECT DISTINCT * FROM sessions;
SELECT VisitorType, COUNT(*) AS sessions,
       ROUND(100.0 * AVG(Revenue::INT), 2) AS conv_pct
FROM sessions_dedup GROUP BY 1 ORDER BY sessions DESC;
