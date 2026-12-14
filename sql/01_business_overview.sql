-- ======================================================================
-- Phase 1 - Business overview: growth, order value, categories
-- ======================================================================
-- Business question: How big is the business, and is it growing?
--
-- What this script does:
--   - Order status split, monthly orders and revenue
--   - Month-over-month growth with LAG()
--   - Average and median order value, top 10 categories
--   - How many orders each customer places
--
-- Key findings:
--   - Monthly delivered orders grew from 750 (Jan 2017) to 7,288 (Nov 2017, Black Friday), then flat at 6-7K in 2018
--   - Average order R$160.99, median R$105.29
--   - No category dominates: the largest (health & beauty) is 9.3% of item revenue
--
-- SQL skills: GROUP BY, DATE_TRUNC, LAG(), joins, CTEs, PERCENTILE_CONT
-- Database: PostgreSQL (tested on 18). Run in psql or DBeaver against the olist database.
-- ======================================================================

-- Q1. How are orders split by status?
SELECT order_status,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- Q2. Monthly orders and revenue (delivered orders only)
SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
       COUNT(DISTINCT o.order_id)                            AS orders,
       ROUND(SUM(oi.price + oi.freight_value), 0)            AS revenue
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY 1;

-- Q3. Month-over-month growth (window function: LAG)
WITH monthly AS (
    SELECT DATE_TRUNC('month', order_purchase_timestamp)::date AS month,
           COUNT(*) AS orders
    FROM orders
    WHERE order_status = 'delivered'
    GROUP BY 1
)
SELECT month,
       orders,
       LAG(orders) OVER (ORDER BY month) AS prev_month,
       ROUND(100.0 * (orders - LAG(orders) OVER (ORDER BY month))
             / NULLIF(LAG(orders) OVER (ORDER BY month), 0), 1) AS mom_growth_pct
FROM monthly
ORDER BY month;

-- Q4. Average and median order value (all orders with a payment)
SELECT COUNT(*) AS orders,
       ROUND(AVG(order_total), 2) AS avg_order_value,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY order_total))::numeric, 2) AS median_order_value
FROM (
    SELECT order_id, SUM(payment_value) AS order_total
    FROM payments
    GROUP BY order_id
) t;

-- Q5. Top 10 categories by revenue (item price, English names)
SELECT COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category,
       COUNT(DISTINCT oi.order_id) AS orders,
       ROUND(SUM(oi.price), 0)     AS revenue,
       ROUND(100.0 * SUM(oi.price) / SUM(SUM(oi.price)) OVER (), 1) AS pct_revenue
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
LEFT JOIN category_translation ct ON ct.product_category_name = p.product_category_name
GROUP BY 1
ORDER BY revenue DESC
LIMIT 10;

-- Q6. How many customers ever came back? (the KEY insight for Phase 3)
SELECT orders_per_customer,
       COUNT(*) AS customers
FROM (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS orders_per_customer
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) t
GROUP BY orders_per_customer
ORDER BY orders_per_customer;
