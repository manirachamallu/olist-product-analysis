-- ======================================================================
-- Phase 2 - Order funnel and delivery performance
-- ======================================================================
-- Business question: Where do orders drop off or slow down between purchase and delivery?
--
-- What this script does:
--   - Funnel: purchased -> approved -> shipped -> delivered
--   - Time spent in each stage
--   - Late deliveries vs the promised date: overall, by month, by state
--   - Canceled / unavailable orders by month
--
-- Key findings:
--   - 97.0% of orders are delivered; the carrier leg takes 9.3 of ~12 days
--   - 6.8% arrive late overall, but 12.4% in Nov 2017 and 19% in Mar 2018
--   - Worst states: CE 13.8%, BA 12.2%, RJ 12.1% late (SP 4.5%)
--   - Orders arrive ~12 days before the promised date: estimates are padded
--
-- SQL skills: funnel analysis, date arithmetic, CASE WHEN aggregation, HAVING
-- Database: PostgreSQL (tested on 18). Run in psql or DBeaver against the olist database.
-- ======================================================================

-- Q1. The funnel: purchased -> approved -> handed to carrier -> delivered
WITH f AS (
    SELECT COUNT(*)                             AS purchased,
           COUNT(order_approved_at)             AS approved,
           COUNT(order_delivered_carrier_date)  AS shipped,
           COUNT(order_delivered_customer_date) AS delivered
    FROM orders
)
SELECT 'purchased' AS stage, purchased AS orders, 100.0 AS pct_of_purchased FROM f
UNION ALL SELECT 'approved',  approved,  ROUND(100.0 * approved  / purchased, 2) FROM f
UNION ALL SELECT 'shipped',   shipped,   ROUND(100.0 * shipped   / purchased, 2) FROM f
UNION ALL SELECT 'delivered', delivered, ROUND(100.0 * delivered / purchased, 2) FROM f;

-- Q2. How long does each stage take? (delivered orders only)
SELECT ROUND(AVG(EXTRACT(EPOCH FROM (order_approved_at            - order_purchase_timestamp))     / 3600)::numeric, 1) AS hrs_purchase_to_approve,
       ROUND(AVG(EXTRACT(EPOCH FROM (order_delivered_carrier_date - order_approved_at))            / 86400)::numeric, 1) AS days_approve_to_carrier,
       ROUND(AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date - order_delivered_carrier_date)) / 86400)::numeric, 1) AS days_carrier_to_customer,
       ROUND(AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp))    / 86400)::numeric, 1) AS days_total
FROM orders
WHERE order_status = 'delivered'
  AND order_approved_at IS NOT NULL
  AND order_delivered_carrier_date IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL;

-- Q3. How often is delivery late vs the promised date?
SELECT COUNT(*) AS delivered_orders,
       SUM(CASE WHEN order_delivered_customer_date::date > order_estimated_delivery_date::date THEN 1 ELSE 0 END) AS late_orders,
       ROUND(100.0 * SUM(CASE WHEN order_delivered_customer_date::date > order_estimated_delivery_date::date THEN 1 ELSE 0 END) / COUNT(*), 2) AS late_pct,
       ROUND(AVG(order_estimated_delivery_date::date - order_delivered_customer_date::date), 1) AS avg_days_early
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL;

-- Q4. Late-delivery rate by month (does it spike in busy months like Nov 2017?)
SELECT DATE_TRUNC('month', order_purchase_timestamp)::date AS month,
       COUNT(*) AS delivered_orders,
       ROUND(100.0 * SUM(CASE WHEN order_delivered_customer_date::date > order_estimated_delivery_date::date THEN 1 ELSE 0 END) / COUNT(*), 1) AS late_pct
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
  AND order_purchase_timestamp >= '2017-01-01'
GROUP BY 1
ORDER BY 1;

-- Q5. Which customer states suffer most? (states with 1,000+ delivered orders)
SELECT c.customer_state,
       COUNT(*) AS delivered_orders,
       ROUND(AVG(o.order_delivered_customer_date::date - o.order_purchase_timestamp::date), 1) AS avg_delivery_days,
       ROUND(100.0 * SUM(CASE WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date THEN 1 ELSE 0 END) / COUNT(*), 1) AS late_pct
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 1000
ORDER BY late_pct DESC;

-- Q6. Orders that never made it: canceled / unavailable by month
SELECT DATE_TRUNC('month', order_purchase_timestamp)::date AS month,
       COUNT(*) AS total_orders,
       SUM(CASE WHEN order_status IN ('canceled','unavailable') THEN 1 ELSE 0 END) AS lost_orders,
       ROUND(100.0 * SUM(CASE WHEN order_status IN ('canceled','unavailable') THEN 1 ELSE 0 END) / COUNT(*), 2) AS lost_pct
FROM orders
WHERE order_purchase_timestamp >= '2017-01-01' AND order_purchase_timestamp < '2018-09-01'
GROUP BY 1
ORDER BY 1;
