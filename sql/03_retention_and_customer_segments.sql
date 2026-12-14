-- ======================================================================
-- Phase 3 - Retention, cohorts and RFM customer segments
-- ======================================================================
-- Business question: Do customers come back, and who drives revenue?
--
-- What this script does:
--   - Repeat-customer rate
--   - Monthly cohort retention (90 days, 180 days, ever)
--   - Time to second order
--   - Repeat vs one-time revenue
--   - RFM segments (recency, frequency, monetary)
--
-- Key findings:
--   - Only 3.0% of 93,358 customers ever placed a second order
--   - Repeat customers bring 5.6% of revenue but spend 2x (R$309 vs R$161)
--   - High-value one-time buyers hold 68% of revenue: the main growth lever
--   - Median gap to a second order: 29 days
--
-- SQL skills: cohort analysis, ROW_NUMBER(), NTILE(), PERCENTILE_CONT, self-joins
-- Database: PostgreSQL (tested on 18). Run in psql or DBeaver against the olist database.
-- ======================================================================

-- Q1. What share of customers ever order a second time?
WITH per AS (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS n
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT COUNT(*)                                             AS customers,
       SUM(CASE WHEN n > 1 THEN 1 ELSE 0 END)               AS repeat_customers,
       ROUND(100.0 * SUM(CASE WHEN n > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_pct
FROM per;

-- Q2. Cohort retention: of customers who first bought in month X, what % came back within 90 / 180 days / ever?
WITH co AS (
    SELECT c.customer_unique_id AS cid, o.order_purchase_timestamp AS ts
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
firsts AS (
    SELECT cid, MIN(ts) AS first_ts FROM co GROUP BY cid
),
ret AS (
    SELECT f.cid,
           DATE_TRUNC('month', f.first_ts)::date AS cohort,
           MAX(CASE WHEN co.ts > f.first_ts AND co.ts <= f.first_ts + INTERVAL '90 days'  THEN 1 ELSE 0 END) AS r90,
           MAX(CASE WHEN co.ts > f.first_ts AND co.ts <= f.first_ts + INTERVAL '180 days' THEN 1 ELSE 0 END) AS r180,
           MAX(CASE WHEN co.ts > f.first_ts THEN 1 ELSE 0 END)                                               AS r_any
    FROM firsts f
    JOIN co ON co.cid = f.cid
    GROUP BY f.cid, DATE_TRUNC('month', f.first_ts)::date
)
SELECT cohort,
       COUNT(*)                     AS new_customers,
       ROUND(100.0 * AVG(r90), 2)   AS pct_back_90d,
       ROUND(100.0 * AVG(r180), 2)  AS pct_back_180d,
       ROUND(100.0 * AVG(r_any), 2) AS pct_back_ever
FROM ret
WHERE cohort BETWEEN '2017-01-01' AND '2018-06-01'
GROUP BY cohort
ORDER BY cohort;

-- Q3. When people do come back, how long does it take?
WITH co AS (
    SELECT c.customer_unique_id AS cid, o.order_purchase_timestamp AS ts,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS rn
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
gap AS (
    SELECT EXTRACT(EPOCH FROM (b.ts - a.ts)) / 86400 AS d
    FROM co a
    JOIN co b ON a.cid = b.cid AND a.rn = 1 AND b.rn = 2
)
SELECT COUNT(*)                                                                    AS customers_with_2nd_order,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY d))::numeric, 1)         AS median_days_to_2nd,
       ROUND(AVG(d)::numeric, 1)                                                   AS avg_days_to_2nd,
       ROUND(100.0 * AVG(CASE WHEN d < 1 THEN 1 ELSE 0 END), 1)                    AS pct_within_same_day
FROM gap;

-- Q4. Repeat vs one-time customers: who brings the money?
WITH pay AS (
    SELECT order_id, SUM(payment_value) AS v FROM payments GROUP BY order_id
),
per AS (
    SELECT c.customer_unique_id AS cid, COUNT(DISTINCT o.order_id) AS n, SUM(p.v) AS rev
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    JOIN pay p       ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT CASE WHEN n > 1 THEN 'repeat' ELSE 'one-time' END   AS customer_type,
       COUNT(*)                                             AS customers,
       ROUND(SUM(rev))                                      AS revenue,
       ROUND(100.0 * SUM(rev) / SUM(SUM(rev)) OVER (), 1)  AS pct_revenue,
       ROUND(AVG(rev), 2)                                   AS avg_lifetime_value
FROM per
GROUP BY 1
ORDER BY revenue DESC;

-- Q5. RFM-style segments (Recency, Frequency, Monetary)
WITH ref AS (
    SELECT MAX(order_purchase_timestamp) + INTERVAL '1 day' AS d FROM orders
),
pay AS (
    SELECT order_id, SUM(payment_value) AS v FROM payments GROUP BY order_id
),
cust AS (
    SELECT c.customer_unique_id                                                      AS cid,
           EXTRACT(DAY FROM ((SELECT d FROM ref) - MAX(o.order_purchase_timestamp))) AS recency_days,
           COUNT(DISTINCT o.order_id)                                                AS frequency,
           SUM(p.v)                                                                  AS monetary
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    JOIN pay p       ON p.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r,   -- 5 = most recent
           NTILE(5) OVER (ORDER BY monetary)          AS m    -- 5 = highest spend
    FROM cust
),
seg AS (
    SELECT *,
           CASE WHEN frequency > 1 AND r >= 4 THEN '1. Champions (repeat + recent)'
                WHEN frequency > 1            THEN '2. Loyal but lapsing'
                WHEN r >= 4 AND m >= 4        THEN '3. New high-value'
                WHEN r >= 4                   THEN '4. New low-value'
                WHEN m >= 4                   THEN '5. At-risk high-value'
                ELSE                               '6. Lost low-value'
           END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                                                 AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)       AS pct_customers,
       ROUND(SUM(monetary))                                     AS revenue,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue,
       ROUND(AVG(monetary), 2)                                  AS avg_spend,
       ROUND(AVG(recency_days))                                 AS avg_recency_days
FROM seg
GROUP BY segment
ORDER BY segment;
