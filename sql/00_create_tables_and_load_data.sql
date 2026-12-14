-- ======================================================================
-- Database setup: 8 tables and CSV load
-- ======================================================================
-- Business question: Get the raw Olist CSVs into a relational database we can query.
--
-- What this script does:
--   - Creates 8 tables with primary and foreign keys
--   - Loads the Kaggle CSVs with \copy (run from the repo folder, CSVs in data/)
--   - Runs row-count and date-range sanity checks
--
-- Key findings:
--   - 99,441 orders, 99,441 customer records, 112,650 order items
--   - Orders placed Sept 2016 - Oct 2018
--
-- SQL skills: DDL, constraints, \copy, sanity checks
-- Database: PostgreSQL (tested on 18). Run in psql or DBeaver against the olist database.
-- ======================================================================

-- ---------- 1. TABLES ----------
DROP TABLE IF EXISTS customers, orders, order_items, payments, reviews, products, sellers, category_translation CASCADE;

CREATE TABLE customers (
    customer_id              TEXT PRIMARY KEY,
    customer_unique_id       TEXT,          -- real person (one person can have many customer_ids)
    customer_zip_code_prefix TEXT,
    customer_city            TEXT,
    customer_state           TEXT
);

CREATE TABLE orders (
    order_id                      TEXT PRIMARY KEY,
    customer_id                   TEXT REFERENCES customers(customer_id),
    order_status                  TEXT,
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE TABLE products (
    product_id                 TEXT PRIMARY KEY,
    product_category_name      TEXT,
    product_name_lenght        INT,   -- typo is in the original dataset
    product_description_lenght INT,
    product_photos_qty         INT,
    product_weight_g           INT,
    product_length_cm          INT,
    product_height_cm          INT,
    product_width_cm           INT
);

CREATE TABLE sellers (
    seller_id              TEXT PRIMARY KEY,
    seller_zip_code_prefix TEXT,
    seller_city            TEXT,
    seller_state           TEXT
);

CREATE TABLE order_items (
    order_id            TEXT REFERENCES orders(order_id),
    order_item_id       INT,
    product_id          TEXT REFERENCES products(product_id),
    seller_id           TEXT REFERENCES sellers(seller_id),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE payments (
    order_id             TEXT REFERENCES orders(order_id),
    payment_sequential   INT,
    payment_type         TEXT,
    payment_installments INT,
    payment_value        NUMERIC(10,2)
);

CREATE TABLE reviews (
    review_id               TEXT,          -- NOT unique in the raw data, so no primary key
    order_id                TEXT REFERENCES orders(order_id),
    review_score            INT,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

CREATE TABLE category_translation (
    product_category_name         TEXT PRIMARY KEY,
    product_category_name_english TEXT
);

-- ---------- 2. LOAD CSVs (run in psql) ----------
-- Order matters because of foreign keys
\copy customers            FROM 'data/olist_customers_dataset.csv'      CSV HEADER
\copy orders               FROM 'data/olist_orders_dataset.csv'         CSV HEADER
\copy products             FROM 'data/olist_products_dataset.csv'       CSV HEADER
\copy sellers              FROM 'data/olist_sellers_dataset.csv'        CSV HEADER
\copy order_items          FROM 'data/olist_order_items_dataset.csv'    CSV HEADER
\copy payments             FROM 'data/olist_order_payments_dataset.csv' CSV HEADER
\copy reviews              FROM 'data/olist_order_reviews_dataset.csv'  CSV HEADER
\copy category_translation FROM 'data/product_category_name_translation.csv' CSV HEADER ENCODING 'UTF8'

-- ---------- 3. SANITY CHECKS ----------
-- Expected roughly: customers 99,441 | orders 99,441 | order_items 112,650
SELECT 'customers' AS tbl, COUNT(*) FROM customers
UNION ALL SELECT 'orders',      COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments',    COUNT(*) FROM payments
UNION ALL SELECT 'reviews',     COUNT(*) FROM reviews
UNION ALL SELECT 'products',    COUNT(*) FROM products
UNION ALL SELECT 'sellers',     COUNT(*) FROM sellers;

-- Date range of the data
SELECT MIN(order_purchase_timestamp), MAX(order_purchase_timestamp) FROM orders;
