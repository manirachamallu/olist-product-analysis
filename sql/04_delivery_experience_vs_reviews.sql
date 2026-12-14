-- ======================================================================
-- Phase 4 - Delivery experience vs reviews and repeat purchase
-- ======================================================================
-- Business question: Does a late delivery hurt reviews and the chance of buying again?
--
-- What this script does:
--   - Review score for late vs on-time orders
--   - Review score by how early or late the order arrived
--   - Lowest-rated categories
--   - Return rate by first-order review and first-order lateness
--
-- Key findings:
--   - On-time orders average 4.29 stars, late orders 2.27
--   - 4+ days late: 68-80% of reviews are 1-2 stars
--   - Late first order -> 2.59% come back vs 3.03% on time (about 15% fewer)
--
-- SQL skills: multi-table joins, CASE bucketing, window functions, group comparison
-- Database: PostgreSQL (tested on 18). Run in psql or DBeaver against the olist database.
-- ======================================================================

-- Q1. Review score: late vs on-time orders
WITH dlv AS (
    SELECT order_id,
           order_delivered_customer_date::date - order_estimated_delivery_date::date AS days_late
    FROM orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
),
rv AS (
    SELECT order_id, AVG(review_score) AS score FROM reviews GROUP BY order_id
)
SELECT CASE WHEN d.days_late > 0 THEN 'late' ELSE 'on time / early' END AS delivery,
       COUNT(*)                                                 AS orders,
       ROUND(AVG(r.score), 2)                                   AS avg_review,
       ROUND(100.0 * AVG(CASE WHEN r.score <= 2 THEN 1 ELSE 0 END), 1) AS pct_1_2_star,
       ROUND(100.0 * AVG(CASE WHEN r.score = 5  THEN 1 ELSE 0 END), 1) AS pct_5_star
FROM dlv d
JOIN rv r ON r.order_id = d.order_id
GROUP BY 1
ORDER BY 1;

-- Q2. The more late, the worse? Review score by how early / late the delivery was
WITH dlv AS (
    SELECT order_id,
           order_delivered_customer_date::date - order_estimated_delivery_date::date AS days_late
    FROM orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
),
rv AS (
    SELECT order_id, AVG(review_score) AS score FROM reviews GROUP BY order_id
)
SELECT CASE WHEN d.days_late <= -15 THEN '1. 15+ days early'
            WHEN d.days_late <= -8  THEN '2. 8-14 days early'
            WHEN d.days_late <= 0   THEN '3. 0-7 days early'
            WHEN d.days_late <= 3   THEN '4. 1-3 days late'
            WHEN d.days_late <= 7   THEN '5. 4-7 days late'
            WHEN d.days_late <= 14  THEN '6. 8-14 days late'
            ELSE                         '7. 15+ days late'
       END                                                      AS delivery_bucket,
       COUNT(*)                                                 AS orders,
       ROUND(AVG(r.score), 2)                                   AS avg_review,
       ROUND(100.0 * AVG(CASE WHEN r.score <= 2 THEN 1 ELSE 0 END), 1) AS pct_1_2_star
FROM dlv d
JOIN rv r ON r.order_id = d.order_id
GROUP BY 1
ORDER BY 1;

-- Q3. Lowest-rated categories (500+ reviewed orders) and their late rate
WITH dlv AS (
    SELECT order_id,
           order_delivered_customer_date::date - order_estimated_delivery_date::date AS days_late
    FROM orders
    WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
),
rv AS (
    SELECT order_id, AVG(review_score) AS score FROM reviews GROUP BY order_id
),
oc AS (
    SELECT DISTINCT oi.order_id,
           COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category
    FROM order_items oi
    JOIN products p ON p.product_id = oi.product_id
    LEFT JOIN category_translation ct ON ct.product_category_name = p.product_category_name
)
SELECT oc.category,
       COUNT(*)                                                  AS orders,
       ROUND(AVG(r.score), 2)                                    AS avg_review,
       ROUND(100.0 * AVG(CASE WHEN d.days_late > 0 THEN 1 ELSE 0 END), 1) AS late_pct
FROM oc
JOIN rv  r ON r.order_id = oc.order_id
JOIN dlv d ON d.order_id = oc.order_id
GROUP BY oc.category
HAVING COUNT(*) >= 500
ORDER BY avg_review ASC
LIMIT 10;

-- Q4. Does a bad FIRST experience stop people coming back? (by first-order review)
WITH co AS (
    SELECT c.customer_unique_id AS cid, o.order_id,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS rn,
           COUNT(*)     OVER (PARTITION BY c.customer_unique_id)                                     AS n
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
rv AS (
    SELECT order_id, AVG(review_score) AS score FROM reviews GROUP BY order_id
)
SELECT CASE WHEN r.score >= 4 THEN '1. happy (4-5 stars)'
            WHEN r.score >= 3 THEN '2. neutral (3 stars)'
            ELSE                   '3. unhappy (1-2 stars)'
       END                                                   AS first_order_review,
       COUNT(*)                                              AS customers,
       ROUND(100.0 * AVG(CASE WHEN co.n > 1 THEN 1 ELSE 0 END), 2) AS pct_came_back
FROM co
JOIN rv r ON r.order_id = co.order_id
WHERE co.rn = 1
GROUP BY 1
ORDER BY 1;

-- Q5. Does a LATE first order stop people coming back?
WITH co AS (
    SELECT c.customer_unique_id AS cid, o.order_id,
           o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date AS days_late,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS rn,
           COUNT(*)     OVER (PARTITION BY c.customer_unique_id)                                     AS n
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
)
SELECT CASE WHEN days_late > 0 THEN 'first order late' ELSE 'first order on time' END AS first_order,
       COUNT(*)                                                  AS customers,
       ROUND(100.0 * AVG(CASE WHEN n > 1 THEN 1 ELSE 0 END), 2)  AS pct_came_back
FROM co
WHERE rn = 1
GROUP BY 1
ORDER BY 1;
