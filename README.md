# Olist E-commerce Product Analysis

**Why do 97% of customers never come back?** An end-to-end product analysis of ~99,000 orders from Olist, a Brazilian e-commerce marketplace, using SQL (PostgreSQL) and Tableau.

**Tools:** PostgreSQL 18 · SQL (CTEs, window functions, cohorts, RFM) · DBeaver · Tableau Public
**Interactive dashboard:** _[add your Tableau Public link here]_

---

## Key findings

| # | Finding | Number |
|---|---|---|
| 1 | Almost nobody returns | Only **3.0%** of 93,358 customers placed a second order |
| 2 | One-time high spenders hold the revenue | High-value one-time buyers = **68%** of revenue |
| 3 | Peaks break delivery | Late deliveries jump from 3–5% to **12.4%** (Nov 2017) and **19%** (Mar 2018) |
| 4 | Late orders destroy reviews | **4.29** stars on time vs **2.27** late |
| 5 | The carrier is the bottleneck | Carrier leg = **9.3 of ~12** delivery days; CE, BA, RJ worst at 12–14% late |

## Recommendations

1. **Second-purchase programme.** Send a personalised offer ~30 days after delivery (the median gap to a 2nd order is 29 days), targeting the 35,000 high-value one-time buyers. *Metric: 90-day repeat rate per cohort (today ~2%), A/B tested against a holdout.*
2. **Peak-season and regional logistics.** Add carrier capacity before Black Friday and Q1, and regional carriers or stock for RJ, BA and CE. *Metric: monthly and state late %, average review score.*
3. **Accurate delivery promises.** Orders arrive ~12 days early on average, so estimates are padded and likely cost conversions. Tighten them region by region. *Metric: checkout conversion, keeping late % under ~7%.*

## Analysis, phase by phase

| Phase | Question | SQL file |
|---|---|---|
| Setup | Load 9 raw CSVs into a relational database | [`00_create_tables_and_load_data.sql`](sql/00_create_tables_and_load_data.sql) |
| 1. Business overview | How big is the business, and is it growing? | [`01_business_overview.sql`](sql/01_business_overview.sql) |
| 2. Funnel and delivery | Where do orders drop off or slow down? | [`02_order_funnel_and_delivery.sql`](sql/02_order_funnel_and_delivery.sql) |
| 3. Retention and segments | Do customers come back, and who drives revenue? | [`03_retention_and_customer_segments.sql`](sql/03_retention_and_customer_segments.sql) |
| 4. Delivery vs reviews | Does a late delivery hurt reviews and repeat purchase? | [`04_delivery_experience_vs_reviews.sql`](sql/04_delivery_experience_vs_reviews.sql) |

Each SQL file starts with a header listing its business question, what it does, the key findings and the SQL techniques used.

**SQL techniques shown:** multi-table joins · CTEs · window functions (`LAG`, `ROW_NUMBER`, `NTILE`, `SUM() OVER`) · `PERCENTILE_CONT` · cohort retention · RFM segmentation · funnel analysis · date arithmetic · conditional aggregation.

## Dashboard

![Olist e-commerce dashboard](dashboard_data/olist_dashboard.png)

Four views: monthly orders vs late %, late deliveries by state (map), review score by delivery delay, and revenue share by customer segment.

## How to reproduce

1. Download the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) from Kaggle and unzip the CSVs into a `data/` folder in this repo.
2. Create the database and load it (from the repo folder):
   ```bash
   createdb olist
   psql -d olist -f sql/00_create_tables_and_load_data.sql
   ```
3. Run any phase, for example `psql -d olist -P pager=off -f sql/02_order_funnel_and_delivery.sql`, or open the files in DBeaver.

## Definitions and limitations

- **Customer** = `customer_unique_id` (one person can have several `customer_id` values). **Late** = delivered on a later day than the estimated date shown to the buyer.
- Data covers Sept 2016 – Oct 2018; recent cohorts have had less time to return, so their return rates are understated.
- 30.5% of second orders happen the same day (likely split baskets), so true repeat behaviour is probably even lower than 3%.
- Review scores and lateness are correlated, not proven causal.
# Olist E-commerce Product Analysis

**Why do 97% of customers never come back?** An end-to-end product analysis of ~99,000 orders from Olist, a Brazilian e-commerce marketplace, using SQL (PostgreSQL) and Tableau.

**Tools:** PostgreSQL 18 · SQL (CTEs, window functions, cohorts, RFM) · DBeaver · Tableau Public
**Interactive dashboard:** _[add your Tableau Public link here]_

---

## Key findings

| # | Finding | Number |
|---|---|---|
| 1 | Almost nobody returns | Only **3.0%** of 93,358 customers placed a second order |
| 2 | One-time high spenders hold the revenue | High-value one-time buyers = **68%** of revenue |
| 3 | Peaks break delivery | Late deliveries jump from 3–5% to **12.4%** (Nov 2017) and **19%** (Mar 2018) |
| 4 | Late orders destroy reviews | **4.29** stars on time vs **2.27** late |
| 5 | The carrier is the bottleneck | Carrier leg = **9.3 of ~12** delivery days; CE, BA, RJ worst at 12–14% late |

## Recommendations

1. **Second-purchase programme.** Send a personalised offer ~30 days after delivery (the median gap to a 2nd order is 29 days), targeting the 35,000 high-value one-time buyers. *Metric: 90-day repeat rate per cohort (today ~2%), A/B tested against a holdout.*
2. **Peak-season and regional logistics.** Add carrier capacity before Black Friday and Q1, and regional carriers or stock for RJ, BA and CE. *Metric: monthly and state late %, average review score.*
3. **Accurate delivery promises.** Orders arrive ~12 days early on average, so estimates are padded and likely cost conversions. Tighten them region by region. *Metric: checkout conversion, keeping late % under ~7%.*

## Analysis, phase by phase

| Phase | Question | SQL file |
|---|---|---|
| Setup | Load 9 raw CSVs into a relational database | [`00_create_tables_and_load_data.sql`](sql/00_create_tables_and_load_data.sql) |
| 1. Business overview | How big is the business, and is it growing? | [`01_business_overview.sql`](sql/01_business_overview.sql) |
| 2. Funnel and delivery | Where do orders drop off or slow down? | [`02_order_funnel_and_delivery.sql`](sql/02_order_funnel_and_delivery.sql) |
| 3. Retention and segments | Do customers come back, and who drives revenue? | [`03_retention_and_customer_segments.sql`](sql/03_retention_and_customer_segments.sql) |
| 4. Delivery vs reviews | Does a late delivery hurt reviews and repeat purchase? | [`04_delivery_experience_vs_reviews.sql`](sql/04_delivery_experience_vs_reviews.sql) |

Each SQL file starts with a header listing its business question, what it does, the key findings and the SQL techniques used.

**SQL techniques shown:** multi-table joins · CTEs · window functions (`LAG`, `ROW_NUMBER`, `NTILE`, `SUM() OVER`) · `PERCENTILE_CONT` · cohort retention · RFM segmentation · funnel analysis · date arithmetic · conditional aggregation.

## Dashboard

Four views: monthly orders vs late %, late deliveries by state (map), review score by delivery delay, revenue share by customer segment. The summary data behind them is in [`dashboard_data/`](dashboard_data/).

## How to reproduce

1. Download the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) from Kaggle and unzip the CSVs into a `data/` folder in this repo.
2. Create the database and load it (from the repo folder):
   ```bash
   createdb olist
   psql -d olist -f sql/00_create_tables_and_load_data.sql
   ```
3. Run any phase, for example `psql -d olist -P pager=off -f sql/02_order_funnel_and_delivery.sql`, or open the files in DBeaver.

## Definitions and limitations

- **Customer** = `customer_unique_id` (one person can have several `customer_id` values). **Late** = delivered on a later day than the estimated date shown to the buyer.
- Data covers Sept 2016 – Oct 2018; recent cohorts have had less time to return, so their return rates are understated.
- 30.5% of second orders happen the same day (likely split baskets), so true repeat behaviour is probably even lower than 3%.
- Review scores and lateness are correlated, not proven causal.
